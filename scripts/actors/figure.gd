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
## Share of each stride that a foot spends on the ground, when walking and when running.
## Below a half, both feet are off the ground at times.
const PLANTED := 0.62
const PLANTED_RUNNING := 0.34
## Share of a step that is in front of the hips when the foot lands. The rest trails.
const AHEAD := 0.42
## From the ankle to the ball of the foot, which it rolls over.
const BALL := 0.16
## Moving further than this in one frame is a jump, not a step.
const JUMP := 1.0
const GUN_HOLD := Vector3(0.1, -0.1, -0.33)
## How far everything above the legs comes down to crouch.
const CROUCH_DROP := 0.4
## Where a player keeps ammunition, on the left hip.
const BELT := Vector3(-0.2, 0.93, -0.1)
## Which way the right elbow points as a pistol comes down: in, not out like a wing.
const WHIPPING_ELBOW := Vector3(-0.53, -0.46, 0.35)
const PISTOL_HOLD := Vector3(0.02, 0.03, -0.56)

var arms: Arms
var head: MeshInstance3D
## True once its head has been shot open.
var is_split := false
var _outfit: Dictionary
var _pieces: Dictionary[StringName, MeshInstance3D] = {}
## Everything is posed at full size in here, and scaled as one.
var _frame := Node3D.new()
var _last := Vector3.INF
## Smoothed movement over the ground, in the figure's own space.
var _pace := Vector3.ZERO
var _stride := 0.0
## Length of steps, against normal.
var _step := 1.0
## The leg that is dragged, or -1.
var _lame := -1
var _time := 0.0
## How far the chest is turned to bring the left shoulder forward.
var _turn := INF
## Where the hands last reached for, left first.
var _reached: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## Which way each elbow points, and how far its hand is rolled inwards.
var _elbows: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var _rolls: Array[float] = [0.0, 0.0]
## Where the feet last stood, left first.
var _footing: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
## The special pose on top of walking, how much of it shows, and the walk beneath it.
var _pose := {}
var _posed := 0.0
var _plain := {}
## Metres it still stands in the ground.
var _sunk := 0.0


static func create(outfit: Dictionary, size := 1.0, lost_arm := -1) -> Figure:
	var figure := Figure.new()
	figure._build(outfit, size, lost_arm)
	return figure


func _build(outfit: Dictionary, size: float, lost_arm: int) -> void:
	_frame.scale = Vector3.ONE * size
	_frame.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_frame)
	_outfit = outfit
	var meshes := Outfits.pieces(outfit)
	for piece: StringName in [&"hips", &"chest", &"head", &"thigh_l", &"thigh_r", &"shin_l", &"shin_r", &"foot_l", &"foot_r"]:
		var node := MeshInstance3D.new()
		node.name = piece
		node.mesh = meshes[String(piece)]
		_frame.add_child(node)
		_pieces[piece] = node
	head = _pieces[&"head"]
	arms = Arms.create(outfit, false, lost_arm)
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
	_stride = fposmod(_stride + _pace.length() * delta * _planted() / _step_length(), 1.0)


## How far a foot on the ground is left behind before it lifts. In a whole stride the
## figure covers this over _planted, which is what sets how quickly it steps.
func _step_length() -> float:
	return clampf(0.3 + _pace.length() * 0.27, 0.3, 0.85) * _step


## How much it runs, from 0 for walking to 1.
func _running() -> float:
	return clampf((_pace.length() - 1.8) / 2.4, 0.0, 1.0)


func _planted() -> float:
	return lerpf(PLANTED, PLANTED_RUNNING, _running() * (1.0 if _lame == -1 else 0.55))


## How high the body rides: highest over a straight leg when walking, and in mid-air when
## running. From -1 to 1, twice a stride.
func _bounce() -> float:
	var planted := _planted()
	return cos((_stride - lerpf(planted / 2.0, (planted + 0.5) / 2.0, _running())) * TAU * 2.0)


## Share of the way through the sound leg's swing, when the lame one takes the weight.
func _limp() -> float:
	return clampf((fposmod(_stride + 0.5 * (1 - _lame), 1.0) - _planted()) / (1.0 - _planted()), 0.0, 1.0)


## Puts the hips in place and the feet on the ground under them.
## split puts the left foot further forward and the right one back.
func _stand(hips: Transform3D, lift: float, wide := 0.0, split := 0.0) -> void:
	_pieces[&"hips"].transform = hips
	var moving := clampf(_pace.length() / 0.6, 0.0, 1.0)
	var running := _running()
	var planted := _planted()
	var step := _step_length()
	var heading := _pace.normalized()
	for side in 2:
		var end: String = ["_l", "_r"][side]
		var way := -1.0 if side == 0 else 1.0
		var turn := fposmod(_stride + 0.5 * side, 1.0)
		var along: float
		var rise := 0.0
		# How much the foot is rolling over its toes, and how far they point up.
		var roll := 1.0
		var toes := 0.0
		var spot := Vector3((HIP.x + 0.015 + wide) * way, Outfits.ANKLE, 0.02 + (0.03 + split) * way)
		var is_lame := side == _lame
		if is_lame:
			# Never comes past the body. It takes the weight for as long as the other foot
			# is in the air, and is then pulled along the ground after it.
			var limp := _limp()
			var pull := fposmod(turn + 0.5, 1.0) / planted
			along = -(limp if limp > 0.0 else 1.0 - smoothstep(0.0, 1.0, pull)) * minf((1.0 - planted) / planted, 0.45 / step)
			spot += Vector3(0.05 * way, 0.012 * moving, 0.15)
		elif turn < planted:
			var gone := turn / planted
			along = AHEAD - gone
			toes = 0.22 * (1.0 - smoothstep(0.0, 0.22, gone))
			roll = smoothstep(0.35, 0.6, gone)
			rise = (0.05 + 0.05 * running) * smoothstep(0.6, 1.0, gone)
		else:
			var swing := (turn - planted) / (1.0 - planted)
			along = smoothstep(0.0, 1.0, swing) - 1.0 + AHEAD
			# Kicks up behind when running.
			rise = (0.05 + 0.05 * running) * (1.0 - swing) + lift * (1.0 + 1.6 * running) * sin(PI * pow(swing, 0.8))
			roll = 1.0 - smoothstep(0.1, 0.75, swing)
			toes = 0.22 * smoothstep(0.5, 1.0, swing)
		var foot := spot + Vector3.UP * rise * moving + heading * along * step * moving
		var root := hips * (HIP * Vector3(way, 1, 1))
		# Rather lift a trailing heel than leave the leg short.
		var flat := Vector2(foot.x - root.x, foot.z - root.z).length()
		foot.y = maxf(foot.y, root.y - sqrt(maxf(LEG * LEG * 0.995 - flat * flat, 0.01)))
		var knee := Vector3((0.5 if is_lame else 0.12) * way, 0, -1)
		var leg := Arms.solve(root, foot, Outfits.THIGH, Outfits.SHIN, knee)
		_pieces["thigh" + end].transform = leg[0]
		_pieces["shin" + end].transform = leg[1]
		# The ball of the foot stays down as the heel comes up.
		var tip := toes * moving - asin(clampf((foot.y - Outfits.ANKLE) / BALL, 0.0, 0.95)) * roll
		_footing[side] = Transform3D(Basis.from_euler(Vector3(tip, (-0.95 if is_lame else -0.12) * way, 0.25 * way if is_lame else 0.0)), foot)
		_pieces["foot" + end].transform = _footing[side]


func _shoulder(chest: Transform3D, side: int) -> Vector3:
	return chest * (SHOULDER * Vector3(-1.0 if side == Arms.LEFT else 1.0, 1, 1))


# --- Zombies ---

## The ways zombies walk. A zombie's id picks one, so every peer sees the same. There are
## five so that, with six outfits, every outfit turns up with every walk.
##
## step: length of its steps, against normal. lift: how high feet come. drags: whether one
## leg is lame. wide: how far apart the feet are. sway: how much the body turns and rolls.
## lurch: metres the hips swing over each foot. weave: how far it reels to either side, out
## of time with its steps. stoop: radians forwards. loll: how far the head hangs to one
## side. hang: for each arm, 1 to let it hang and 0 to hold it out. loose: how far a
## hanging arm swings. One that drags its left leg swaps its arms and loll over.
const WALKER := {name = "Walker", step = 1.05, lift = 0.07, drags = false, wide = 0.0, sway = 0.7, lurch = 0.012, weave = 0.0, stoop = -0.1, loll = 0.03, hang = [1.0, 1.0], loose = 0.2}
const SHAMBLER := {name = "Shambler", step = 0.78, lift = 0.025, drags = false, wide = 0.015, sway = 1.0, lurch = 0.02, weave = 0.15, stoop = -0.21, loll = 0.13, hang = [0.0, 0.0], loose = 0.05}
const DRAGGER := {name = "Dragger", step = 0.95, lift = 0.07, drags = true, wide = 0.0, sway = 0.5, lurch = 0.0, weave = 0.0, stoop = -0.18, loll = -0.13, hang = [0.0, 1.0], loose = 0.04}
const LURCHER := {name = "Lurcher", step = 0.9, lift = 0.05, drags = false, wide = 0.05, sway = 1.7, lurch = 0.05, weave = 0.2, stoop = -0.24, loll = -0.1, hang = [1.0, 0.45], loose = 0.12}
const STAGGERER := {name = "Staggerer", step = 0.85, lift = 0.08, drags = false, wide = 0.05, sway = 1.3, lurch = 0.035, weave = 1.0, stoop = -0.12, loll = 0.1, hang = [1.0, 1.0], loose = 0.14}
const GAITS: Array[Dictionary] = [SHAMBLER, WALKER, DRAGGER, LURCHER, STAGGERER]

## The base of the head may move this far about a point, sideways, up and down, and back
## and forth. The hips give way to keep it there, so that however a body leans, its head
## stays where shots at it count as headshots.
const NECK_AT := Vector3(0, 1.462, 0.012)
const NECK_ROOM := Vector3(0.05, 0.016, 0.03)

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
	_lame = -1
	if gait.drags:
		_lame = Arms.RIGHT if posmod(habit / GAITS.size(), 2) == 0 else Arms.LEFT
	if arm == arms.lost:
		arm = 1 - arm
	_posed = 0.0
	_sunk = 0.0
	_frame.position.y = 0.0
	_follow(delta)
	var beat := _stride * TAU
	var moving := clampf(_pace.length() / 0.6, 0.0, 1.0)
	var fast := _running()
	# All of the walk's leaning settles to attack.
	var calm := moving * (1.0 - 0.6 * near)
	# The hips turn with the leading leg, and the chest against them.
	var wind: float = cos(beat) * gait.sway * calm
	# Leans over whichever foot is down.
	var lean: float = sin(beat) * gait.sway * calm
	var over: float = -sin(beat) * gait.lurch * calm
	# Two slow swings that do not match, so that it never reels the same way twice.
	var reel: float = (sin(_time * 1.9 + habit) + sin(_time * 3.1 + habit * 2.0) * 0.6) * gait.weave * calm
	var idle_sway := sin(_time * 1.3 + habit) * 0.03
	var dip := 0.0
	var haul := 0.0
	var bad := 0.0
	if _lame != -1:
		bad = 1.0 if _lame == Arms.RIGHT else -1.0
		# Drops onto the lame leg, then throws itself over the good one to haul it along.
		var drop := sin(_limp() * PI)
		haul = sin(clampf(fposmod(_stride + 0.5 * (1 - _lame), 1.0) / _planted(), 0.0, 1.0) * PI)
		dip = 0.035 * drop * calm
		over += bad * (0.025 * drop - 0.05 * haul) * calm
		lean += bad * (1.6 * haul - 1.2 * drop) * calm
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
	var hips := Transform3D(Basis.from_euler(Vector3(-0.08, idle_sway - wind * 0.13 - bad * 0.22 * calm + twist * 0.35, -lean * 0.05 + bad * 0.07 * haul * calm)),
			Vector3(over + reel * 0.03, 0.915 - dip + _bounce() * (0.014 + 0.012 * fast) * moving, 0.09 + 0.02 * raised - 0.03 * lunge))
	var stoop: float = lerpf(gait.stoop - 0.08 * fast, -0.21, near) + 0.1 * raised - 0.04 * lunge - dip * 1.5
	var back := Basis(Vector3.UP, twist) * Basis.from_euler(Vector3(stoop, wind * 0.15 - idle_sway * 1.4 - bad * 0.1 * calm, lean * 0.09 + reel * 0.08 - idle_sway * 0.7))
	var neck := hips * Vector3(0, WAIST, 0) + back * Vector3(0, NECK, 0)
	hips.origin += neck.clamp(NECK_AT - NECK_ROOM, NECK_AT + NECK_ROOM) - neck
	_stand(hips, gait.lift, gait.wide)
	var chest := Transform3D(back, hips * Vector3(0, WAIST, 0))
	_pieces[&"chest"].transform = chest
	# Looks ahead whatever the back does, with the head lolling to one side.
	var is_swapped := _lame == Arms.LEFT
	var loll: float = gait.loll * (-1.0 if is_swapped else 1.0) + lean * 0.03 - reel * 0.04 + idle_sway * 0.5
	head.transform = Transform3D(Basis.from_euler(Vector3(0.02, sin(_time * 0.9 + habit) * 0.12, loll)), chest * Vector3(0, NECK, 0))
	for side in 2:
		var way := -1.0 if side == Arms.LEFT else 1.0
		var shoulder := _shoulder(chest, side)
		var phase := beat + side * PI
		var out := Vector3(0.15 * way, 1.2 + 0.05 * sin(phase) + 0.07 * way * (1.0 if habit % 2 == 0 else -1.0), -0.6)
		# Or it hangs until there is something to grab, swinging against the leg on its
		# side, and bent when hurrying.
		var hang: float = gait.hang[1 - side if is_swapped else side]
		var swung := cos(phase - 0.3) * moving
		var loose := Vector3(0.25 * way + chest.basis.y.x * -0.25, 0.86 + 0.16 * fast - 0.05 * swung, -0.07 - 0.16 * fast + gait.loose * (1.0 + 0.5 * fast) * swung)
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
		_elbows[side] = elbow
		_rolls[side] = idle * 1.75
		arms.reach(side, shoulder, out, elbow, _rolls[side])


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


# --- Climbing in and out of the ground ---

## Each moment of a climb through a window, by metres past it. The lists are:
## hips: height, distance back and tilt; chest: tilt; hands: height and how far ahead;
## near and far: the first and second foot over, by height, distance back and tilt. Hands
## and feet with a third or fourth number of 1 are measured from the window, to hold its sill.
const CLIMB: Array[Dictionary] = [
	{at = -0.5, hips = Vector3(0.88, 0.12, -0.15), chest = -0.4, hands = Vector3(0.74, 0.0, 1.0), near = Vector3(0.08, 0.05, 0.0), far = Vector3(0.08, 0.12, 0.0)},
	{at = -0.32, hips = Vector3(0.95, 0.14, -0.3), chest = -0.75, hands = Vector3(0.74, -0.02, 1.0), near = Vector3(0.62, 0.0, 0.2), far = Vector3(0.1, 0.2, -0.3)},
	{at = -0.12, hips = Vector3(1.1, 0.12, -0.5), chest = -1.1, hands = Vector3(0.74, -0.04, 1.0), near = Vector3(0.8, -0.12, 0.1), far = Vector3(0.24, 0.45, -0.8)},
	{at = 0.06, hips = Vector3(1.12, 0.06, -0.5), chest = -1.2, hands = Vector3(0.62, -0.62, 0.0), near = Vector3(0.45, -0.3, 0.1), far = Vector3(0.8, 0.5, -1.2)},
	{at = 0.24, hips = Vector3(0.92, 0.04, -0.35), chest = -1.0, hands = Vector3(0.5, -0.6, 0.0), near = Vector3(0.08, -0.16, 0.0), far = Vector3(0.82, 0.3, -0.8)},
	{at = 0.42, hips = Vector3(0.82, 0.08, -0.2), chest = -0.7, hands = Vector3(0.7, -0.5, 0.0), near = Vector3(0.08, 0.02, 0.0), far = Vector3(0.3, 0.16, -0.5)},
]
## Deep enough to hide a figure with its arms up.
const GRAVE := 1.95


## Shows a climb over a window sill, after shamble. along is how many metres past the window
## the figure is, and amount how much of the climb shows. habit picks which leg goes first.
func climb(along: float, habit: int, amount: float) -> void:
	var size := _frame.scale.x
	var i := 0
	while i < CLIMB.size() - 2 and CLIMB[i + 1].at < along:
		i += 1
	var a := CLIMB[i]
	var b := CLIMB[i + 1]
	var t := smoothstep(a.at, b.at, along)
	var hips: Vector3 = a.hips.lerp(b.hips, t)
	var hands: Vector3 = a.hands.lerp(b.hands, t)
	var feet: Array[Vector3] = [a.near.lerp(b.near, t), a.far.lerp(b.far, t)]
	if habit % 2 == 1:
		feet.reverse()
	var pose := {
		hips = Transform3D(Basis(Vector3.RIGHT, hips.z), Vector3(0, hips.x, hips.y)),
		chest = lerpf(a.chest, b.chest, t), hands = [], feet = [],
	}
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		pose.hands.append(Vector3(0.24 * way, hands.x, hands.y + hands.z * along / size))
		pose.feet.append(Transform3D(Basis.from_euler(Vector3(feet[side].z, -0.12 * way, 0)), Vector3(0.13 * way, feet[side].x, feet[side].y)))
	_show_pose(pose, amount)


## Shows a figure digging itself out of the ground, after shamble. progress goes from 0,
## all buried, to 1, standing. Hands come first, then push down to heave the body up.
func rise(progress: float) -> void:
	var size := _frame.scale.x
	var depth := lerpf(GRAVE, 1.35, smoothstep(0.0, 0.22, progress))
	depth = lerpf(depth, 0.62, smoothstep(0.28, 0.66, progress))
	depth = lerpf(depth, 0.0, smoothstep(0.66, 0.97, progress))
	_sunk = depth * size
	_frame.position.y = -_sunk
	var clawing := smoothstep(0.12, 0.3, progress)
	var heave := sin(progress * TAU * 3.0)
	var pose := {
		hips = Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0, 0.9, 0.06)),
		chest = lerpf(-0.12, -0.6, clawing), hands = [], feet = [],
	}
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var up := Vector3(0.2 * way, 1.9 + 0.05 * heave * way, -0.12)
		# Flat on the ground beside the hole, which sinks past as the body comes up.
		var down := Vector3(0.36 * way, depth + 0.06, -0.42 + 0.06 * heave * way)
		pose.hands.append(up.lerp(down, clawing))
		pose.feet.append(Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.12 * way, 0.14 + 0.1 * maxf(heave * way, 0.0), 0.1)))
	_show_pose(pose, 1.0 - smoothstep(0.7, 1.0, progress))


## Blends a special pose over the walk that shamble just showed.
func _show_pose(pose: Dictionary, amount: float) -> void:
	_plain = {hips = _pieces[&"hips"].transform, chest = _pieces[&"chest"].basis, head = head.basis, feet = _footing.duplicate(), hands = _reached.duplicate()}
	_pose = pose
	_posed = amount
	_blend_pose(amount)


func _blend_pose(amount: float) -> void:
	var hips: Transform3D = _plain.hips.interpolate_with(_pose.hips, amount)
	_pieces[&"hips"].transform = hips
	var chest := Transform3D((_plain.chest as Basis).slerp(Basis(Vector3.RIGHT, _pose.chest), amount), hips * Vector3(0, WAIST, 0))
	_pieces[&"chest"].transform = chest
	# The neck can only bend back so far.
	head.transform = Transform3D((_plain.head as Basis).slerp(Basis(Vector3.RIGHT, _pose.chest * 0.45), amount), chest * Vector3(0, NECK, 0))
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var end: String = ["_l", "_r"][side]
		var root := hips * (HIP * Vector3(way, 1, 1))
		var foot: Transform3D = _plain.feet[side].interpolate_with(_pose.feet[side], amount)
		var leg := Arms.solve(root, foot.origin, Outfits.THIGH, Outfits.SHIN, Vector3(lerpf(0.12, 0.5, amount) * way, 0.25 * amount, -1))
		_pieces["thigh" + end].transform = leg[0]
		_pieces["shin" + end].transform = leg[1]
		# A foot out of reach stays on its leg.
		_footing[side] = Transform3D(foot.basis, leg[1] * Vector3(0, -Outfits.SHIN, 0))
		_pieces["foot" + end].transform = _footing[side]
		_reached[side] = (_plain.hands[side] as Vector3).lerp(_pose.hands[side], amount)
		arms.reach(side, _shoulder(chest, side), _reached[side], _elbows[side].lerp(Vector3(0.9 * way, 0.1, 0.4), amount), _rolls[side] * (1.0 - amount))


## The middle of the head, in this node's space.
func head_middle() -> Vector3:
	return _frame.transform * (head.transform * head.mesh.get_aabb().get_center())


## A line up through the body to the middle of its head, in this node's space.
func spine() -> Vector3:
	var feet := _frame.transform * ((_footing[0].origin + _footing[1].origin) / 2.0)
	return (head_middle() - feet).normalized()


## Seconds for a head to come apart, and how far each half then leans out.
const SPLIT_TIME := 0.16
const SPLIT_LEAN := 0.95
## Where the halves hang on, at the base of the skull.
const SPLIT_HINGE := Vector3(0.012, 0.03, 0.0)


## Shot open: the head comes apart down the middle, and stays so. For zombies only.
func split_head() -> void:
	var meshes := Outfits.pieces(_outfit)
	head.mesh = meshes.head_stump
	is_split = true
	var tween := create_tween().set_parallel()
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var hinge := Node3D.new()
		hinge.position = SPLIT_HINGE * Vector3(way, 1, 1)
		head.add_child(hinge)
		var part := MeshInstance3D.new()
		part.mesh = meshes[["head_l", "head_r"][side]]
		part.position = -hinge.position
		hinge.add_child(part)
		tween.tween_property(hinge, ^"rotation:z", -SPLIT_LEAN * way, SPLIT_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	head.add_child(_burst())


## Bits thrown up out of the head. They fall for a moment and are gone.
static func _burst() -> CPUParticles3D:
	var bits := CPUParticles3D.new()
	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.022, 0.016, 0.026)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = 0.5
	chunk.material = look
	bits.mesh = chunk
	bits.position = Vector3(0, 0.15, 0)
	bits.amount = 22
	bits.lifetime = 0.7
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.local_coords = false
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.05
	bits.direction = Vector3.UP
	bits.spread = 65.0
	bits.initial_velocity_min = 0.7
	bits.initial_velocity_max = 2.4
	bits.angular_velocity_min = -500.0
	bits.angular_velocity_max = 500.0
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.4
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = [0.0, 0.6, 0.85]
	colors.colors = [Outfits.FLESH, Outfits.BRAIN, Outfits.BONE]
	bits.color_initial_ramp = colors
	bits.emitting = true
	return bits


## Lets the arms drop to the ground as a dead zombie falls on its back, from 0 to 1.
func go_limp(amount: float) -> void:
	_frame.position.y = -_sunk * (1.0 - amount)
	if _posed > 0.0:
		_blend_pose(_posed * (1.0 - amount))
	var chest := _pieces[&"chest"].transform
	for side in 2:
		var way := -1.0 if side == Arms.LEFT else 1.0
		var shoulder := _shoulder(chest, side)
		var rest := Vector3(0.55 * way, shoulder.y - 0.12 + 0.3 * way * signf(_reached[0].y - _reached[1].y), 0.1)
		arms.reach(side, shoulder, _reached[side].lerp(rest, amount), Vector3(0.7 * way, -1, 0.2))


# --- Players ---

## Upright with a gun in both hands. The gun must be a child of this figure, and is
## already where it should be.
func aim(delta: float, gun: GunModel, pitch: float, crouch := 0.0) -> void:
	_step = 1.0 - 0.25 * crouch
	_follow(delta)
	var beat := _stride * TAU
	var moving := clampf(_pace.length() / 1.0, 0.0, 1.0)
	var fast := clampf((_pace.length() - 4.0) / 2.0, 0.0, 1.0)
	var bob := _bounce() * 0.018 * moving + sin(_time * 1.8) * 0.004
	var hips := Transform3D(Basis.from_euler(Vector3(-0.06 * moving - 0.25 * crouch, -0.3 - cos(beat) * 0.08 * moving, 0)), Vector3(0, 0.895 - 0.02 * moving + bob - CROUCH_DROP * crouch, 0.02 + 0.06 * crouch))
	_stand(hips, 0.08 - 0.03 * crouch, 0.05 * crouch, 0.13 * crouch)
	# The left shoulder leads, to bring that hand to the front of the gun.
	# With a pistol both arms reach out alike.
	var turn := -0.08 if gun.handling.has("pistol") else -0.62
	_turn = turn if _turn == INF or delta <= 0.0 else lerpf(_turn, turn, 1.0 - exp(-10.0 * delta))
	# The whole body goes into a blow, bringing the right shoulder round to the front.
	var blow := GunMotion.strike(gun.striking)
	var twist := blow.dot(Vector3(-0.2, 0.55, 0.65) if gun.is_pistol() else Vector3(-0.2, 0.95, 1.1))
	var stoop := blow.dot(Vector3(0.06, -0.16, -0.2)) - 0.05 * gun.loading()
	var chest := Transform3D(Basis.from_euler(Vector3(-0.1 - 0.12 * fast - 0.05 * crouch + stoop + gun_pitch(gun, pitch) * 0.45, _turn + twist, 0)), hips * Vector3(0, WAIST, 0))
	_pieces[&"chest"].transform = chest
	# Looks down at what the hands are doing to reload.
	var look := lerpf(clampf(pitch * 0.8, -0.8, 0.7), -0.5, gun.loading() * 0.85)
	head.transform = Transform3D(Basis.from_euler(Vector3(look, 0.12 * gun.loading(), -0.05)), chest * Vector3(0, NECK, 0))
	var shoulders: Array[Vector3] = [_shoulder(chest, 0), _shoulder(chest, 1)]
	var elbow := Vector3(0.75, -1, 0.35)
	if gun.is_pistol():
		elbow = elbow.lerp(WHIPPING_ELBOW, minf(blow.y + blow.z, 1.0))
	arms.hold(gun, gun.transform, shoulders, [Vector3(-0.45, -1, 0.1), elbow])


## How far up or down the gun points. It is brought back towards level to reload or strike.
static func gun_pitch(gun: GunModel, pitch: float) -> float:
	return pitch * (1.0 - 0.75 * gun.busy())


## How far up or down a gun points while running, wherever its owner looks, and how much
## lower than usual it is held.
const RUNNING_PITCH := -0.6
const RUNNING_DROP := 0.08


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
