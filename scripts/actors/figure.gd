class_name Figure
extends Node3D
## A whole character, standing on this node's origin and facing -Z. It only shows
## things; it never decides anything. Its owner calls one of the pose functions each
## frame, and it holds its last pose when they stop, as a corpse does.
##
## Walking is worked out from how far the figure really moves, so it looks the same on
## every peer without extra network messages.

const HIP := Vector3(0.088, -0.045, 0)
const WAIST := 0.05
const NECK := 0.49
const SHOULDER := Vector3(0.192, 0.395, 0)
const LEG := Outfits.THIGH + Outfits.SHIN
## Share of each step that a foot spends on the ground.
const PLANTED := 0.6
## Moving further than this in one frame is a jump, not a step.
const JUMP := 1.0
const GUN_HOLD := Vector3(0.1, -0.1, -0.33)
const PISTOL_HOLD := Vector3(0.02, 0.03, -0.56)

var arms: Arms
var head: MeshInstance3D
var _pieces: Dictionary[StringName, MeshInstance3D] = {}
## Everything is posed at full size in here, and scaled as one.
var _frame := Node3D.new()
var _last := Vector3.INF
## Smoothed movement over the ground, in the figure's own space.
var _pace := Vector3.ZERO
var _stride := 0.0
## Length of steps, against normal.
var _step := 1.0
var _time := 0.0
## How far the chest is turned to bring the left shoulder forward.
var _turn := INF
## Where the hands last reached for, left first.
var _reached: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


static func create(outfit: Dictionary, size := 1.0) -> Figure:
	var figure := Figure.new()
	figure._build(outfit, size)
	return figure


func _build(outfit: Dictionary, size: float) -> void:
	_frame.scale = Vector3.ONE * size
	_frame.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_frame)
	var meshes := Outfits.pieces(outfit)
	for piece: StringName in [&"hips", &"chest", &"head", &"thigh_l", &"thigh_r", &"shin_l", &"shin_r", &"foot_l", &"foot_r"]:
		var node := MeshInstance3D.new()
		node.name = piece
		node.mesh = meshes[String(piece)]
		_frame.add_child(node)
		_pieces[piece] = node
	head = _pieces[&"head"]
	arms = Arms.create(outfit)
	_frame.add_child(arms)


## Follows the figure over the ground, to keep the feet in step with it.
func _follow(delta: float) -> void:
	_time += delta
	var here := get_global_transform_interpolated().origin
	var moved := here - _last if _last != Vector3.INF else Vector3.ZERO
	_last = here
	moved.y = 0.0
	if moved.length() > JUMP or delta <= 0.0:
		return
	var size := _frame.scale.x
	var pace := global_basis.orthonormalized().inverse() * moved / delta / size
	_pace = _pace.lerp(pace, 1.0 - exp(-12.0 * delta))
	_stride = fposmod(_stride + _pace.length() * delta * PLANTED / _step_length(), 1.0)


func _step_length() -> float:
	return clampf(0.28 + _pace.length() * 0.13, 0.28, 0.66) * _step


## Puts the hips in place and the feet on the ground under them.
func _stand(hips: Transform3D, lift: float, drag := 0.0, wide := 0.0) -> void:
	_pieces[&"hips"].transform = hips
	var moving := clampf(_pace.length() / 0.6, 0.0, 1.0)
	var heading := _pace.normalized()
	for side in 2:
		var end: String = ["_l", "_r"][side]
		var way := -1.0 if side == 0 else 1.0
		var turn := fposmod(_stride + 0.5 * side, 1.0)
		var along: float
		var rise := 0.0
		if turn < PLANTED:
			along = 0.5 - turn / PLANTED
		else:
			var swing := (turn - PLANTED) / (1.0 - PLANTED)
			along = smoothstep(0.0, 1.0, swing) - 0.5
			rise = sin(swing * PI)
		# The dragged foot is the right one. It trails behind, turned out.
		var dragged := drag * moving if side == 1 else 0.0
		var high := lift * (1.0 - dragged)
		var foot := Vector3((HIP.x + 0.015 + wide) * way, Outfits.ANKLE + rise * high * moving, 0.02 + 0.03 * way + 0.07 * dragged)
		foot += heading * along * _step_length() * moving
		var root := hips * (HIP * Vector3(way, 1, 1))
		# Rather lift a trailing heel than leave the leg short.
		var flat := Vector2(foot.x - root.x, foot.z - root.z).length()
		foot.y = maxf(foot.y, root.y - sqrt(maxf(LEG * LEG * 0.995 - flat * flat, 0.01)))
		var knee := Vector3(0.12 * way, 0, -1)
		var leg := Arms.solve(root, foot, Outfits.THIGH, Outfits.SHIN, knee)
		_pieces["thigh" + end].transform = leg[0]
		_pieces["shin" + end].transform = leg[1]
		var tip := (foot.y - Outfits.ANKLE) * -2.2 * signf(foot.z - root.z)
		_pieces["foot" + end].transform = Transform3D(Basis.from_euler(Vector3(clampf(tip, -0.7, 0.5), -0.12 * way - 0.6 * dragged, 0)), foot)


func _shoulder(chest: Transform3D, side: int) -> Vector3:
	return chest * (SHOULDER * Vector3(-1.0 if side == Arms.LEFT else 1.0, 1, 1))


# --- Zombies ---

## The ways zombies walk. A zombie's id picks one, so every peer sees the same. There are
## five so that, with six outfits, every outfit turns up with every walk.
##
## step: length of its steps, against normal. lift: how high feet come. drag: how much
## less the right foot does. wide: how far apart they are. sway: how much the body turns
## and rolls. lurch: metres the hips swing over each foot. stoop: radians forwards.
## loll: how far the head hangs to one side. hang: for each arm, 1 to let it hang and
## 0 to hold it out. loose: how far a hanging arm swings.
const WALKER := {name = "Walker", step = 1.1, lift = 0.1, drag = 0.0, wide = 0.0, sway = 0.55, lurch = 0.01, stoop = -0.1, loll = 0.03, hang = [1.0, 1.0], loose = 0.2}
const SHAMBLER := {name = "Shambler", step = 0.8, lift = 0.05, drag = 0.0, wide = 0.015, sway = 1.2, lurch = 0.018, stoop = -0.21, loll = 0.13, hang = [0.0, 0.0], loose = 0.05}
const DRAGGER := {name = "Dragger", step = 0.9, lift = 0.09, drag = 1.0, wide = 0.01, sway = 1.0, lurch = 0.02, stoop = -0.18, loll = -0.13, hang = [0.0, 1.0], loose = 0.04}
const STAGGERER := {name = "Staggerer", step = 0.85, lift = 0.08, drag = 0.3, wide = 0.06, sway = 1.7, lurch = 0.05, stoop = -0.15, loll = 0.1, hang = [1.0, 1.0], loose = 0.1}
const GAITS: Array[Dictionary] = [SHAMBLER, WALKER, DRAGGER, WALKER, STAGGERER]

## Seconds into a swing: when the arm is highest, when it lands, when it has swept past,
## and when the zombie is ready again. It lands exactly when the host deals the damage.
const SWING_RAISED := 0.2
const SWING_LANDS := Zombie.WINDUP
const SWING_PAST := Zombie.WINDUP + 0.13
const SWING_ENDS := Zombie.WINDUP + 0.45


## Walks in the way that habit picks from GAITS. near goes from 0 to 1 as it gets close enough to raise both arms. swing is the
## seconds since it began to swing at someone, or negative, with the given arm.
func shamble(delta: float, habit: int, near: float, swing := -1.0, arm := Arms.RIGHT) -> void:
	var gait := GAITS[posmod(habit, GAITS.size())]
	_step = gait.step
	_follow(delta)
	var beat := _stride * TAU
	var moving := clampf(_pace.length() / 0.6, 0.0, 1.0)
	var fast := clampf((_pace.length() - 2.2) / 2.0, 0.0, 1.0)
	var sway: float = sin(beat) * 0.07 * moving * gait.sway + sin(_time * 1.3 + habit) * 0.03
	# Over whichever foot is down, and dipping onto the dragged leg. Both settle to attack.
	var over: float = -sin(beat) * gait.lurch * moving * (1.0 - 0.6 * near)
	var dip: float = maxf(-sin(beat), 0.0) * 0.008 * gait.drag * moving * (1.0 - near)
	# How far the swing is drawn back, landed and swept past. They cross-fade.
	var raised := 0.0
	var landed := 0.0
	var past := 0.0
	if swing >= 0.0 and swing < SWING_ENDS:
		raised = smoothstep(0.0, SWING_RAISED, swing) * (1.0 - _snap(SWING_RAISED, SWING_LANDS, swing))
		landed = _snap(SWING_RAISED, SWING_LANDS, swing) * (1.0 - smoothstep(SWING_LANDS, SWING_PAST, swing))
		past = smoothstep(SWING_LANDS, SWING_PAST, swing) * (1.0 - smoothstep(SWING_PAST, SWING_ENDS, swing))
	var hitting := -1.0 if arm == Arms.LEFT else 1.0
	# The whole body turns away with the arm, then throws its weight behind it.
	var twist := (-0.55 * raised + 0.5 * landed + 0.65 * past) * hitting
	var lunge := landed + past * 0.7
	var hips := Transform3D(Basis.from_euler(Vector3(-0.08, sway + twist * 0.35, sway * 0.6)), Vector3(over, 0.915 - dip + cos(beat * 2.0) * 0.008 * moving, 0.09 + 0.02 * raised - 0.03 * lunge))
	_stand(hips, gait.lift, gait.drag, gait.wide)
	var stoop: float = lerpf(gait.stoop, -0.21, near) + 0.1 * raised - 0.04 * lunge
	var chest := Transform3D(Basis(Vector3.UP, twist) * Basis.from_euler(Vector3(stoop, -sway * 1.4, -sway * 0.7 + over * 1.5)), hips * Vector3(0, WAIST, 0))
	_pieces[&"chest"].transform = chest
	# Looks ahead whatever the back does, with the head lolling to one side.
	var loll: float = gait.loll + sway * 0.5
	head.transform = Transform3D(Basis.from_euler(Vector3(0.02, sin(_time * 0.9 + habit) * 0.12, loll)), chest * Vector3(0, NECK, 0))
	for side in 2:
		var way := -1.0 if side == Arms.LEFT else 1.0
		var shoulder := _shoulder(chest, side)
		var phase := beat + side * PI
		var out := Vector3(0.15 * way, 1.2 + 0.05 * sin(phase) + 0.07 * way * (1.0 if habit % 2 == 0 else -1.0), -0.6)
		# Or it hangs until there is something to grab, swinging against the leg on its
		# side, and bent when hurrying.
		var hang: float = gait.hang[side]
		var back := cos(phase - 0.3) * moving
		var loose := Vector3(0.25 * way, 0.86 + 0.16 * fast - 0.05 * back, -0.07 - 0.16 * fast + gait.loose * back)
		out = out.lerp(loose, hang)
		# Between swings the hands only hover, ready.
		out = out.lerp(Vector3(0.2 * way, 1.24 + 0.02 * sin(_time * 2.0 + side), -0.42), near)
		var idle := hang * (1.0 - near)
		if side == arm:
			idle *= 1.0 - clampf(raised + landed + past, 0.0, 1.0)
		var elbow := Vector3(0.7 * way, -1, 0.2).lerp(Vector3(0.35 * way, -0.2, 1), idle)
		if side == arm:
			out = _arc(shoulder, out, Vector3(0.46 * way, 1.68, 0.06), raised)
			out = _arc(shoulder, out, Vector3(0.02 * way, 1.3, -0.72), landed)
			out = _arc(shoulder, out, Vector3(-0.3 * way, 0.86, -0.42), past)
			elbow = elbow.lerp(Vector3(way, 0.1, 0.3), raised)
		else:
			# The other hand grabs for hold, and is pulled in as the blow lands.
			out = out.lerp(Vector3(0.18 * way, 1.2, -0.55), raised)
			out = out.lerp(Vector3(0.26 * way, 1.05, -0.22), lunge)
		_reached[side] = out
		arms.reach(side, shoulder, out, elbow, idle * 1.75)


## Speeds up all the way, like a blow. smoothstep would slow down before it lands.
static func _snap(from: float, to: float, value: float) -> float:
	var t := clampf((value - from) / (to - from), 0.0, 1.0)
	return t * t


## Moves a hand between two points by swinging it around the shoulder.
static func _arc(shoulder: Vector3, from: Vector3, to: Vector3, amount: float) -> Vector3:
	var a := from - shoulder
	var b := to - shoulder
	if amount <= 0.0:
		return from
	return shoulder + a.normalized().slerp(b.normalized(), amount) * lerpf(a.length(), b.length(), amount)


## Lets the arms drop to the ground as a dead zombie falls on its back, from 0 to 1.
func go_limp(amount: float) -> void:
	var chest := _pieces[&"chest"].transform
	for side in 2:
		var way := -1.0 if side == Arms.LEFT else 1.0
		var shoulder := _shoulder(chest, side)
		var rest := Vector3(0.55 * way, shoulder.y - 0.12 + 0.3 * way * signf(_reached[0].y - _reached[1].y), 0.1)
		arms.reach(side, shoulder, _reached[side].lerp(rest, amount), Vector3(0.7 * way, -1, 0.2))


# --- Players ---

## Upright with a gun in both hands. The gun must be a child of this figure, and is
## already where it should be.
func aim(delta: float, gun: GunModel, pitch: float) -> void:
	_follow(delta)
	var beat := _stride * TAU
	var moving := clampf(_pace.length() / 1.0, 0.0, 1.0)
	var fast := clampf((_pace.length() - 4.0) / 2.0, 0.0, 1.0)
	var bob := cos(beat * 2.0) * 0.018 * moving + sin(_time * 1.8) * 0.004
	var hips := Transform3D(Basis.from_euler(Vector3(-0.06 * moving, -0.3 + sin(beat) * 0.08 * moving, 0)), Vector3(0, 0.895 - 0.02 * moving + bob, 0.02))
	_stand(hips, 0.14)
	# The left shoulder leads, to bring that hand to the front of the gun.
	# With a pistol both arms reach out alike.
	var turn := -0.08 if gun.handling.has("pistol") else -0.62
	_turn = turn if _turn == INF or delta <= 0.0 else lerpf(_turn, turn, 1.0 - exp(-10.0 * delta))
	var chest := Transform3D(Basis.from_euler(Vector3(-0.1 - 0.12 * fast + gun_pitch(gun, pitch) * 0.45, _turn, 0)), hips * Vector3(0, WAIST, 0))
	_pieces[&"chest"].transform = chest
	head.transform = Transform3D(Basis.from_euler(Vector3(clampf(pitch * 0.8, -0.8, 0.7), 0, -0.05)), chest * Vector3(0, NECK, 0))
	var shoulders: Array[Vector3] = [_shoulder(chest, 0), _shoulder(chest, 1)]
	arms.hold(gun, gun.transform, shoulders, [Vector3(-0.45, -1, 0.1), Vector3(0.75, -1, 0.35)])


## How far up or down the gun points. It is brought back towards level to reload.
static func gun_pitch(gun: GunModel, pitch: float) -> float:
	return pitch * (1.0 - 0.75 * gun.tilt_amount())


## Where a gun is held when looking up or down by this much.
static func gun_rest(handling: Dictionary, pitch: float) -> Vector3:
	# Pulled in and down when looking up, which is hard for the leading arm to reach.
	var up := maxf(pitch, 0.0)
	# Looking down, it is lifted towards the middle, and held further out when steep.
	# Together these keep both wrists within what real ones can do.
	var down := maxf(-pitch, 0.0)
	return Vector3(-0.045 * down, 1.36 - 0.15 * up + 0.06 * down, 0.13 * up - 0.3 * maxf(down - 0.8, 0.0)) + Basis(Vector3.RIGHT, pitch) * (PISTOL_HOLD if handling.has("pistol") else GUN_HOLD)


## Face down and dragging along. The owner lays the figure on its front.
func crawl(delta: float) -> void:
	_time += delta
	var hips := Transform3D(Basis.IDENTITY, Vector3(0, 0.88, 0))
	var beat := _time * 2.2
	_pieces[&"hips"].transform = hips
	var chest := Transform3D(Basis.from_euler(Vector3(0.18, 0, sin(beat) * 0.06)), hips * Vector3(0, WAIST, 0))
	_pieces[&"chest"].transform = chest
	head.transform = Transform3D(Basis.from_euler(Vector3(0.75, 0, 0)), chest * Vector3(0, NECK, 0))
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var pull := sin(beat + side * PI)
		var root := hips * (HIP * Vector3(way, 1, 1))
		var leg := Arms.solve(root, root + Vector3(0.1 * way, -0.76 + maxf(pull, 0.0) * 0.1, 0), Outfits.THIGH, Outfits.SHIN, Vector3(way, 0, -0.2))
		var end: String = ["_l", "_r"][side]
		_pieces["thigh" + end].transform = leg[0]
		_pieces["shin" + end].transform = leg[1]
		_pieces["foot" + end].transform = leg[1] * Transform3D(Basis(Vector3.RIGHT, -1.0), Vector3(0, -Outfits.SHIN, 0))
		arms.reach(side, _shoulder(chest, side), Vector3(0.24 * way, 1.66 + pull * 0.12, -0.08), Vector3(way, 0.1, 0))
