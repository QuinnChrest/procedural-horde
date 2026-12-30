class_name Arms
extends Node3D
## A pair of arms. They bend at the elbow to put the hands where they are wanted,
## such as on a gun. Used by whole bodies, and alone for your own view.
##
## Lists of two hold the left arm first, then the right.

const LEFT := 0
const RIGHT := 1
const REACH := Outfits.UPPER_ARM + Outfits.FOREARM

## How far each wrist is bent away from straight, in radians: x forwards or back, y
## sideways. For tests.
var bends: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## How far each shoulder had to move for its hand to reach. For tests.
var stretch: Array[float] = [0.0, 0.0]
var hands: Array[MeshInstance3D] = []
## The arm that ends in a stump, or -1. Its lower pieces still move, but are hidden.
var lost := -1
var _outfit: Dictionary
var _in_hand := false
var _uppers: Array[MeshInstance3D] = []
var _lowers: Array[MeshInstance3D] = []
var _open: Array[ArrayMesh] = []
## What each hand is closed around, as in GunDesigns.HANDLING. Empty when open.
var _grips: Array[Dictionary] = [{}, {}]


## in_hand is for your own view: never pokes into walls or casts shadows.
static func create(outfit: Dictionary, in_hand := false, lost_arm := -1) -> Arms:
	var arms := Arms.new()
	arms.lost = lost_arm
	arms._outfit = outfit
	arms._in_hand = in_hand
	arms.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pieces := Outfits.pieces(outfit)
	for end: String in ["_l", "_r"]:
		arms._uppers.append(arms._add(pieces["upper_arm" + end]))
		arms._lowers.append(arms._add(pieces["forearm" + end]))
		arms.hands.append(arms._add(pieces["hand" + end]))
		arms._open.append(pieces["hand" + end])
	if lost_arm != -1:
		arms._uppers[lost_arm].mesh = pieces["stump" + ["_l", "_r"][lost_arm]]
		arms._lowers[lost_arm].visible = false
		arms.hands[lost_arm].visible = false
	return arms


func _add(mesh: ArrayMesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	if _in_hand:
		piece.material_override = BodyShaper.material(true)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.layers = Layers.OWN_VIEW
	add_child(piece)
	return piece


## Puts both hands on the gun, given where it is in this node's space. The left hand
## leaves its place to fetch ammunition while the gun reloads. The gun must have been
## put in its place, since that is where it measures the way to the belt from.
func hold(gun: GunModel, at: Transform3D, shoulders: Array[Vector3], elbows: Array[Vector3]) -> void:
	var places: Array[Transform3D] = []
	for side in 2:
		# From one place to the next, taking the shape of whichever is nearer.
		var grasps := gun.grasps(side)
		var shape: Dictionary = gun.hand_grip(grasps[0][0])
		for grasp: Array in grasps:
			if grasp[1] > 0.5:
				shape = gun.hand_grip(grasp[0])
		_close(side, shape)
		var place := at * gun.hand_place(grasps[0][0])
		var grip := gun.hand_grip(grasps[0][0])
		for i in range(1, grasps.size()):
			var next: StringName = grasps[i][0]
			place = _between(side, place, grip, at * gun.hand_place(next), gun.hand_grip(next), grasps[i][1])
			grip = _grips[side]
		places.append(place)
	for side in 2:
		hands[side].transform = places[side]
		var joint := Outfits.wrist(side, _grips[side])
		var at_wrist: Vector3 = places[side] * joint.at
		# The elbow goes where it leaves the wrist straightest, but prefers to hang.
		var best: Vector3 = at_wrist + (places[side].basis * joint.along).normalized() * Outfits.FOREARM
		var towards := (best - shoulders[side]).normalized() + elbows[side].normalized() * 0.3
		_bend(side, shoulders[side], at_wrist, towards, true)
		bends[side] = _wrist_bend(places[side].basis.inverse() * _lowers[side].basis.y, joint.along)


## Places a hand on its way between two grips. The hand changes shape halfway,
## so it is placed by its wrist, or the whole arm would jump.
func _between(side: int, from: Transform3D, from_grip: Dictionary, to: Transform3D, to_grip: Dictionary, amount: float) -> Transform3D:
	var a := Outfits.wrist(side, from_grip)
	var b := Outfits.wrist(side, to_grip)
	var own := Outfits.wrist(side, _grips[side])
	var along: Vector3 = (from.basis * a.along).normalized().slerp((to.basis * b.along).normalized(), amount)
	var place := from.interpolate_with(to, amount)
	var turn := Basis(Quaternion((place.basis * own.along).normalized(), along)) * place.basis
	var at_wrist := (from * (a.at as Vector3)).lerp(to * (b.at as Vector3), amount)
	return Transform3D(turn, at_wrist - turn * own.at)


func _close(side: int, grip: Dictionary) -> void:
	if not is_same(_grips[side], grip):
		_grips[side] = grip
		hands[side].mesh = Outfits.closed_hand(_outfit, side, grip, side == RIGHT, _in_hand)


## Where the forearm meets a closed hand, in the hand's own space.
func wrist(side: int) -> Vector3:
	return Outfits.wrist(side, _grips[side]).at


## Measured from the hand's own straight line, so a forearm that hangs steeply does not
## make a forward or backward bend look bigger than it is.
static func _wrist_bend(forearm: Vector3, straight: Vector3) -> Vector2:
	var across := Vector3.UP.cross(straight).normalized()
	var ahead := forearm.dot(straight)
	var over := forearm.dot(across)
	return Vector2(atan2(over, ahead), atan2(forearm.dot(straight.cross(across)), Vector2(over, ahead).length()))


## Reaches for a point with an open hand, palm away from the elbow. turn rolls the hand
## inwards from there, in radians, as when an arm hangs with its palm to the thigh.
func reach(side: int, shoulder: Vector3, target: Vector3, elbow: Vector3, turn := 0.0) -> void:
	if not _grips[side].is_empty():
		_grips[side] = {}
		hands[side].mesh = _open[side]
	_bend(side, shoulder, target, elbow, false)
	var arm := _lowers[side].transform
	hands[side].transform = Transform3D(arm.basis * Basis(Vector3.UP, turn if side == RIGHT else -turn), arm * Vector3(0, -Outfits.FOREARM, 0))


func _bend(side: int, shoulder: Vector3, target: Vector3, elbow: Vector3, must_reach: bool) -> void:
	var short := maxf(shoulder.distance_to(target) - REACH * 0.995, 0.0) if must_reach else 0.0
	stretch[side] = short
	shoulder = shoulder.move_toward(target, short)
	var limb := solve(shoulder, target, Outfits.UPPER_ARM, Outfits.FOREARM, elbow)
	_uppers[side].transform = limb[0]
	_lowers[side].transform = limb[1]


## Bends a limb of two pieces from its root to a target, with the joint towards the
## given direction. Returns where the two pieces go. Too far away gives a straight limb.
static func solve(root: Vector3, target: Vector3, upper: float, lower: float, towards: Vector3) -> Array[Transform3D]:
	var along := target - root
	var length := clampf(along.length(), absf(upper - lower) + 0.01, upper + lower - 0.001)
	along = along.normalized() if along.length_squared() > 1e-8 else Vector3.DOWN
	var out := towards - along * towards.dot(along)
	out = out.normalized() if out.length_squared() > 1e-6 else along.cross(Vector3.RIGHT).normalized()
	var cosine := clampf((upper * upper + length * length - lower * lower) / (2.0 * upper * length), -1.0, 1.0)
	var joint := root + along * upper * cosine + out * upper * sqrt(1.0 - cosine * cosine)
	return [_hang(root, joint, out), _hang(joint, root + along * length, out)]


## A piece hanging from one point down to another. Its front, -Z, faces the joint's way.
static func _hang(from: Vector3, to: Vector3, front: Vector3) -> Transform3D:
	var up := (from - to).normalized()
	var back := -(front - up * front.dot(up)).normalized()
	return Transform3D(Basis(up.cross(back), up, back), from)
