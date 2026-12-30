class_name GunMotion
extends RefCounted
## When everything happens while someone reloads a gun or strikes with it. GunModel turns
## this into places for the parts and hands, so that your own view, teammates and the
## mirror all show the same thing.
##
## Times in a reload are shares of it, from 0 to 1. A track is a list of moves in order,
## each [from, until, what it reaches]. Everything is back at rest by 1.

## load is where the new ammunition is: 0 in the gun, 1 just clear of it, 2 at the belt.
## first is where it starts. open is how far a cylinder or a pair of barrels is swung out.
## left and right are what each hand goes to. drop is when the old ammunition falls out.
## unseen are the times when the ammunition is out of sight, in a pouch or in the gun.
## raised is when the gun comes up to be loaded and goes back down. knocks are jolts, as
## when a magazine is slapped home. pull is when a bolt starts back, is all the way back,
## and has shot forwards again.
##
## With rounds left, the old magazine is kept: it goes to the belt and a full one comes up.
const SWAP := {
	left = [[0.02, 0.12, &"fetch"], [0.79, 0.93, &"support"]],
	first = 0.0, load = [[0.15, 0.23, 1.0], [0.23, 0.38, 2.0], [0.43, 0.59, 1.0], [0.63, 0.72, 0.0]],
	unseen = [[0.38, 0.43]], knocks = [[0.15, -0.5], [0.715, 1.0]], raised = [0.0, 0.13, 0.82, 0.99],
}
## With none left, it is let fall while the hand is already on its way to the next, and
## then the bolt has to be worked.
const DROP := {
	left = [[0.02, 0.2, &"fetch"], [0.58, 0.69, &"rack"], [0.84, 0.95, &"support"]],
	first = 2.0, load = [[0.22, 0.42, 1.0], [0.46, 0.55, 0.0]],
	unseen = [[0.0, 0.2]], drop = 0.07, knocks = [[0.545, 1.0], [0.82, 0.7]], raised = [0.0, 0.12, 0.85, 0.99],
	pull = [0.73, 0.79, 0.82],
}
## The same with a bolt on the right, which that hand leaves the grip for.
const DROP_RIGHT := {
	left = [[0.02, 0.2, &"fetch"], [0.58, 0.69, &"support"]], right = [[0.58, 0.69, &"rack"], [0.84, 0.94, &"grip"]],
	first = 2.0, load = [[0.22, 0.42, 1.0], [0.46, 0.55, 0.0]],
	unseen = [[0.0, 0.2]], drop = 0.07, knocks = [[0.545, 1.0], [0.82, 0.7]], raised = [0.0, 0.12, 0.85, 0.99],
	pull = [0.73, 0.79, 0.82],
}
## The same with nothing to work by hand.
const DROP_ONLY := {
	left = [[0.02, 0.28, &"fetch"], [0.75, 0.92, &"support"]],
	first = 2.0, load = [[0.33, 0.55, 1.0], [0.6, 0.69, 0.0]],
	unseen = [[0.0, 0.28]], drop = 0.07, knocks = [[0.685, 1.0]], raised = [0.0, 0.12, 0.82, 0.99],
}
## A handful of shells, thumbed in one after another between the times in cycles.
const SHELLS := {
	left = [[0.01, 0.13, &"fetch"], [0.8, 0.89, &"support"]],
	first = 2.0, load = [[0.14, 0.25, 1.0]], cycles = [0.25, 0.78],
	unseen = [[0.0, 0.13], [0.78, 1.0]], knocks = [], raised = [0.0, 0.13, 0.86, 1.0],
	pull = [0.9, 0.94, 0.98],
}
## A revolver: swing the cylinder out, tip out the empties, drop in a full set, close it.
const CYLINDER := {
	left = [[0.01, 0.09, &"swing"], [0.26, 0.42, &"fetch"], [0.73, 0.8, &"swing"], [0.88, 0.97, &"support"]],
	open = [[0.1, 0.17, 1.0], [0.81, 0.87, 0.0]], tip = [[0.16, 0.23, 1.0], [0.3, 0.42, 0.0]],
	first = 2.0, load = [[0.44, 0.59, 1.0], [0.63, 0.69, 0.0]],
	unseen = [[0.0, 0.42], [0.74, 1.0]], drop = 0.23, knocks = [[0.23, -0.8], [0.685, 0.6], [0.865, 0.8]], raised = [0.0, 0.1, 0.86, 0.99],
}
## A gun that breaks open: the empties fly out, two fresh ones go in, and it snaps shut.
const BREAK := {
	left = [[0.0, 0.03, &"swing"], [0.19, 0.36, &"fetch"], [0.68, 0.76, &"swing"], [0.86, 0.9, &"support"]],
	open = [[0.05, 0.15, 1.0], [0.78, 0.84, 0.0]],
	first = 2.0, load = [[0.38, 0.54, 1.0], [0.58, 0.65, 0.0]],
	unseen = [[0.0, 0.36], [0.76, 1.0]], drop = 0.14, knocks = [[0.145, -0.8], [0.645, 0.5], [0.835, 1.0]], raised = [0.0, 0.12, 0.84, 0.99],
}

## How a strike goes, in seconds: drawn back, landed, carried through, and back at rest,
## which is before the next one can start.
const DRAWN := 0.08
const LANDS := 0.14
const FOLLOWS := 0.2
const STRIKE_TIME := 0.55

## Where a gun goes in a strike, from where it is held, and how it turns: drawn back,
## landed, and carried through. Shouldered guns swing their butt round to the front.
## Pistols come down from above on the point of the grip and the barrel.
const BUTT_OWN := [[Vector3(-0.02, 0.0, 0.08), Vector3(0.25, 0.35, 0.15)], [Vector3(-0.45, 0.11, -0.17), Vector3(-0.12, 1.85, -0.03)], [Vector3(-0.47, 0.1, -0.13), Vector3(-0.12, 1.88, -0.03)]]
const BUTT_SEEN := [[Vector3(0.05, -0.05, 0.08), Vector3(0.3, 0.3, 0.1)], [Vector3(-0.43, 0.12, -0.25), Vector3(0.0, 1.78, -0.88)], [Vector3(-0.47, 0.11, -0.23), Vector3(0.0, 1.86, -0.88)]]
const WHIP_OWN := [[Vector3(0.08, 0.16, 0.08), Vector3(0.9, -0.2, -0.35)], [Vector3(-0.13, 0.05, -0.14), Vector3(-0.1, 0.45, 0.55)], [Vector3(-0.24, -0.08, -0.1), Vector3(-0.3, 0.6, 0.6)]]
const WHIP_SEEN := [[Vector3(0.18, 0.26, 0.26), Vector3(0.9, -0.2, -0.2)], [Vector3(-0.09, -0.02, -0.02), Vector3(0.33, 0.34, 0.58)], [Vector3(-0.12, -0.44, 0.01), Vector3(-0.25, 0.66, 0.66)]]


## The reload for a gun, which depends on whether it was fired until empty.
static func plan(handling: Dictionary, is_dry: bool) -> Dictionary:
	match handling.reload.kind:
		&"shells":
			return SHELLS
		&"cylinder":
			return CYLINDER
		&"break":
			return BREAK
	if not is_dry:
		return SWAP
	if not handling.has("rack"):
		return DROP_ONLY
	return DROP_RIGHT if handling.rack.hand == &"right" else DROP


## Where a track of numbers has got to.
static func along(track: Array, first: float, time: float) -> float:
	var value := first
	for move: Array in track:
		if time <= move[0]:
			break
		value = lerpf(value, move[2], smoothstep(move[0], move[1], time))
	return value


## How far the ammunition is from the gun, as load above. times is how many shells go in.
static func load_at(plan: Dictionary, time: float, times: int) -> float:
	if not plan.has("cycles") or time < plan.cycles[0]:
		return along(plan.load, plan.first, time)
	var turn := inverse_lerp(plan.cycles[0], plan.cycles[1], time) * times
	if turn >= times - 0.5:
		return 1.0 - smoothstep(0.0, 0.5, turn - times + 1.0)
	var part := fposmod(turn, 1.0)
	return 1.0 - smoothstep(0.0, 0.5, part) + smoothstep(0.6, 1.0, part)


static func is_load_seen(plan: Dictionary, time: float, times: int) -> bool:
	for gap: Array in plan.unseen:
		if time >= gap[0] and time < gap[1]:
			return false
	if plan.has("cycles") and time >= plan.cycles[0]:
		# The next one is only shown once it is between finger and thumb.
		return fposmod(inverse_lerp(plan.cycles[0], plan.cycles[1], time) * times, 1.0) < 0.5
	return true


## How far a bolt is held back by hand.
static func pulled(plan: Dictionary, time: float) -> float:
	if not plan.has("pull"):
		return 0.0
	return smoothstep(plan.pull[0], plan.pull[1], time) - smoothstep(plan.pull[1] + 0.005, plan.pull[2], time)


static func raised(plan: Dictionary, time: float) -> float:
	return smoothstep(plan.raised[0], plan.raised[1], time) - smoothstep(plan.raised[2], plan.raised[3], time)


## How far the gun is turned for its bolt to be reached.
static func racking(plan: Dictionary, time: float) -> float:
	if not plan.has("pull") or plan.has("cycles"):
		return 0.0
	return smoothstep(0.56, plan.pull[0], time) - smoothstep(plan.pull[2], 0.95, time)


## How far the gun is knocked about, up being positive. seconds is how long the reload takes.
static func knock(plan: Dictionary, time: float, seconds: float) -> float:
	var total := 0.0
	for jolt: Array in plan.knocks:
		var since: float = (time - jolt[0]) * seconds
		if since > 0.0:
			total += jolt[1] * sin(minf(since * 22.0, PI * 2.0)) * exp(-since * 9.0)
	return total * raised(plan, time)


# --- Strikes ---

## How much each moment of a strike shows: drawn back, landed and carried through. What is
## left over is the gun at rest.
static func strike(since: float) -> Vector3:
	if since < 0.0 or since >= STRIKE_TIME:
		return Vector3.ZERO
	if since < DRAWN:
		return Vector3(smoothstep(0.0, DRAWN, since), 0, 0)
	if since < LANDS:
		# Speeds up all the way, like a blow.
		var t := (since - DRAWN) / (LANDS - DRAWN)
		return Vector3(1.0 - t * t, t * t, 0)
	if since < FOLLOWS:
		var t := smoothstep(LANDS, FOLLOWS, since)
		return Vector3(0, 1.0 - t, t)
	return Vector3(0, 0, 1.0 - smoothstep(FOLLOWS, STRIKE_TIME, since))


## How far a gun is moved and turned by a strike.
static func strike_pose(is_pistol: bool, in_view: bool, since: float) -> Dictionary:
	var shares := strike(since)
	var poses: Array = (WHIP_OWN if in_view else WHIP_SEEN) if is_pistol else (BUTT_OWN if in_view else BUTT_SEEN)
	var result := {move = Vector3.ZERO, turn = Vector3.ZERO}
	for i in 3:
		result.move += poses[i][0] * shares[i]
		result.turn += poses[i][1] * shares[i]
	return result
