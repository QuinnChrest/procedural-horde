class_name Zombie
extends CharacterBody3D
## Chases the nearest standing player, pulling boards off any window in the way.
## The host simulates it; other peers only follow the positions they are sent.

const REACH := 1.25
const WINDUP := 0.35
const ATTACK_INTERVAL := 1.1
const TEAR_INTERVAL := 1.2
const REPATH_INTERVAL := 0.35
## The visible head must stay inside the capsule.
const HEAD_HEIGHT := 1.31
## Keeps a stooping figure's head below the top of the capsule.
const SIZE := 0.92
## Starts clawing at this distance from a player.
const CLAW_RANGE := 1.9
## How long it takes to dig itself out of the ground. It can be shot meanwhile.
const RISE_TIME := 1.4
const RADIUS := 0.3
## A round cannot end while a zombie is lost, so one that gets nowhere for this
## long is sent back to a window.
const STUCK_TIME := 8.0
## About how high the middle of the head is when standing.
const STANDING_HEAD := 1.45
## Metres before and past an open window between which a body is in its frame. By the
## end it is clear of the posts, but someone inside with their back to the wall is not in it.
const FRAME_FROM := -0.45
const FRAME_TO := 0.42
## Zombies climb in one at a time, at least this far apart.
const FRAME_GAP := 0.7
const CLIMB_PACE := 0.7
## Metres past a window upstairs, so before it, at which the way up starts and ends.
const RAMP_FOOT := -5.2
const RAMP_TOP := -1.0
## How far apart they climb it, over the ground.
const RAMP_GAP := 0.9
## How far to the sides of the middle of a ledge there is room.
const LEDGE := 0.4

var zombie_id := 0
var hp := 100.0
var speed := 1.5
## The open window it is climbing through, or -1.
var frame := -1
## The window upstairs that it is on the way up to, or -1.
var ramp := -1
var _match: GameMatch
var _path: Array[Vector2i] = []
var _repath := 0.0
var _cooldown := 0.0
var _windup := 0.0
## Seconds into the swing being shown, or negative. The host sends it with positions.
var swing := -1.0
var _arm := Arms.RIGHT
var _anchor := Vector3.ZERO
var _idle := 0.0
var _remote := Vector4.ZERO
var _body: Figure
## How far into clawing at someone it looks. Only for show.
var _attack := 0.0
## Seconds since it began to come out of the ground, or negative.
var _rising := -1.0
## How much of the climbing pose shows.
var _climbing := 0.0
## Metres past the window, for that pose.
var _climb_along := 0.0
var _collider := CollisionShape3D.new()


func setup(game_match: GameMatch, id: int) -> void:
	_match = game_match
	zombie_id = id
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = Layers.ZOMBIES
	collision_mask = Layers.WORLD | Layers.WINDOW_BOARDS
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = 1.6
	_collider.shape = capsule
	_collider.position.y = 0.82
	add_child(_collider)
	_body = Figure.create(Outfits.zombie(id), SIZE, Outfits.lost_arm(id))
	add_child(_body)


func place(at: Vector3) -> void:
	global_position = at
	_anchor = at
	_remote = Vector4(at.x, at.y, at.z, rotation.y)
	_idle = 0.0
	_path.clear()
	frame = -1
	ramp = -1
	_rising = -1.0
	_climbing = 0.0
	reset_physics_interpolation()


## Puts it in the ground at a point, to dig itself out there, facing the way it will go.
func rise_from(at: Vector3, towards: Vector3) -> void:
	rotation.y = atan2(at.x - towards.x, at.z - towards.z)
	place(at)
	_rising = 0.0
	_show(0.0)


func is_rising() -> bool:
	return _rising >= 0.0


## True while too little of it is out of the ground to fall over.
func is_buried() -> bool:
	return is_rising() and _rising < RISE_TIME * 0.7


## True when hit here is hit in the head.
func is_head(point: Vector3) -> bool:
	if not is_rising() and _climbing == 0.0:
		return point.y - global_position.y > HEAD_HEIGHT
	return (point - head_point()).dot(global_basis * _body.spine()) > HEAD_HEIGHT - STANDING_HEAD


func head_point() -> Vector3:
	return global_transform * _body.head_middle()


## Shows a swing, with the other arm than last time.
func start_swing(at: float) -> void:
	swing = at
	_arm = 1 - _arm


func set_remote(pos: Vector3, yaw: float, host_swing := -1.0) -> void:
	# Only a new swing matters. One already showing runs by itself, and the end of one
	# that arrives late must not start it again.
	if host_swing >= 0.0 and host_swing < WINDUP and (swing < 0.0 or host_swing < swing - 0.25):
		start_swing(host_swing)
	# Until it is out, only an update from before it was moved could place it elsewhere.
	if not is_rising() and global_position.distance_to(pos) > 4.0:
		place(pos)
	_remote = Vector4(pos.x, pos.y, pos.z, yaw)


## Hands the visible body to a short falling animation when this zombie dies.
func release_body() -> Node3D:
	remove_child(_body)
	return _body


## Host only. Returns true when this blow kills.
func take_damage(amount: float) -> bool:
	if hp <= 0.0:
		return false
	hp -= amount
	return hp <= 0.0


func _process(delta: float) -> void:
	var target := _match.nearest_standing_player(global_position)
	var near := target != null and target.global_position.distance_to(global_position) < CLAW_RANGE
	_attack = move_toward(_attack, 1.0 if near else 0.0, delta * 4.0)
	if swing >= 0.0:
		swing += delta
		if swing > Figure.SWING_ENDS:
			swing = -1.0
	if is_rising():
		_rising += delta
		if _rising >= RISE_TIME:
			_rising = -1.0
			_anchor = global_position
	_show(delta)


func _show(delta: float) -> void:
	_body.shamble(delta, zombie_id, _attack, swing, _arm)
	if is_rising():
		_body.rise(_rising / RISE_TIME)
	else:
		_show_climb(delta)
	_fit_capsule()


## Every peer sees the climb from where the zombie is, so it needs no messages.
func _show_climb(delta: float) -> void:
	var here := get_global_transform_interpolated().origin
	var goal := 0.0
	if frame != -1:
		_climb_along = _match.window_offset(frame, here).x
		goal = clampf((_climb_along - FRAME_FROM) / 0.12, 0.0, 1.0) * clampf((FRAME_TO + 0.08 - _climb_along) / 0.12, 0.0, 1.0)
	_climbing = move_toward(_climbing, goal, delta * 9.0)
	if _climbing > 0.0:
		_body.climb(_climb_along, zombie_id, _climbing)


## Keeps what bullets can hit on the body, however it is bent.
func _fit_capsule() -> void:
	var fit := Transform3D(Basis.IDENTITY, Vector3(0, 0.82, 0))
	if is_rising() or _climbing > 0.0:
		var up := _body.spine()
		var bent := Transform3D(Basis(Quaternion(Vector3.UP, up)), _body.head_middle() + up * (0.82 - STANDING_HEAD))
		fit = bent if is_rising() else fit.interpolate_with(bent, _climbing)
	_collider.transform = fit


func _physics_process(delta: float) -> void:
	frame = _match.frame_at(global_position)
	ramp = _match.ramp_at(global_position) if global_position.y > 0.0 and global_position.y < MapLayout.STOREY - 0.01 else -1
	if _match.is_host():
		if not is_rising() and not _match.state.is_over():
			_think(delta)
	elif not is_rising():
		var weight := 1.0 - exp(-14.0 * delta)
		global_position = global_position.lerp(Vector3(_remote.x, _remote.y, _remote.z), weight)
		rotation.y = lerp_angle(rotation.y, _remote.w, weight)


func _think(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_repath -= delta
	var target := _match.nearest_standing_player(global_position)
	if target == null:
		return
	if ramp != -1:
		_climb_up(delta)
		_watch_for_stuck(delta)
		return
	var to_target := target.global_position - global_position
	to_target.y = 0
	var steer := Vector3.ZERO
	if _windup > 0.0:
		_windup -= delta
		if frame == -1:
			_face(to_target)
		if _windup <= 0.0 and to_target.length() < REACH * 1.25 and _can_touch(target):
			_match.state.damage_player(target.peer_id, _match.state.zombie_damage())
		_idle = 0.0
	elif frame == -1 and to_target.length() <= REACH and _can_touch(target):
		_face(to_target)
		if _cooldown == 0.0:
			_cooldown = ATTACK_INTERVAL
			_windup = WINDUP
			start_swing(0.0)
		_idle = 0.0
	elif frame == -1:
		var next := _next_ramp()
		if next != -1:
			var foot := _match.ramp_point(next, RAMP_FOOT)
			if _match.is_ramp_taken(next, self):
				_idle = 0.0
			elif _flat_distance(foot) < 0.12:
				# From here on _climb_up takes over.
				global_position = foot + Vector3.UP * 0.01
				return
		steer = _walk(target.global_position)
	if frame != -1:
		_climb_in(delta)
		_watch_for_stuck(delta)
		return
	steer += _match.crowd_push(self)
	velocity = steer.limit_length(1.0) * speed
	velocity.y = 0.0
	move_and_slide()
	global_position.y = _match.layout.floor_at(global_position)
	_stay_on_ledge()
	_watch_for_stuck(delta)


## Straight through the window, whatever is beyond it. Nothing may turn or push a body
## while it is between the posts, or it would catch on them.
func _climb_in(delta: float) -> void:
	var window := _match.layout.windows[frame]
	var inward := Vector3(window.inside.x - window.outside.x, 0, window.inside.y - window.outside.y)
	_face(inward)
	if _match.is_frame_taken(frame, self):
		_idle = 0.0
		return
	var pace := speed * CLIMB_PACE * delta
	var offset := _match.window_offset(frame, global_position)
	var aside := Vector3(-inward.z, 0, inward.x)
	global_position += aside * (move_toward(offset.y, 0.0, pace) - offset.y)
	if absf(offset.y) < 0.3:
		global_position += inward * pace
	# The way on starts from inside, not from where it planned to climb in.
	_path.clear()


## The window whose way up is next on its way, once it is close, or -1.
func _next_ramp() -> int:
	if _path.is_empty() or global_position.y > 0.0:
		return -1
	var id := _match.ramp_at(MapLayout.cell_center(_path[0]))
	var is_next: bool = id != -1 and _path.size() > 1 and _path[1] == _match.layout.windows[id].outside
	return id if is_next and _flat_distance(_match.ramp_point(id, RAMP_FOOT)) < 4.0 else -1


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


## Up the slope, behind whoever is ahead. The way in starts from the ledge at the top.
func _climb_up(delta: float) -> void:
	var window := _match.layout.windows[ramp]
	_face(Vector3(window.inside.x - window.outside.x, 0, window.inside.y - window.outside.y))
	_path.clear()
	if _match.is_ramp_taken(ramp, self):
		_idle = 0.0
		return
	var slope := Vector2(RAMP_TOP - RAMP_FOOT, MapLayout.STOREY)
	var pace := speed * CLIMB_PACE * delta * slope.x / slope.length()
	global_position = _match.ramp_point(ramp, minf(_match.window_offset(ramp, global_position).x + pace, RAMP_TOP))


## Nothing may push a body off a ledge.
func _stay_on_ledge() -> void:
	var id := _match.ramp_at(global_position)
	if id == -1 or global_position.y < MapLayout.STOREY / 2:
		return
	var window := _match.layout.windows[id]
	var inward := Vector3(window.inside.x - window.outside.x, 0, window.inside.y - window.outside.y)
	var offset := _match.window_offset(id, global_position)
	global_position += inward * (maxf(offset.x, RAMP_TOP) - offset.x)
	global_position += Vector3(-inward.z, 0, inward.x) * (clampf(offset.y, -LEDGE, LEDGE) - offset.y)


func _can_touch(target: Player) -> bool:
	return _match.nav.can_touch(global_position, target.global_position, _match.is_edge_boarded)


func _walk(goal: Vector3) -> Vector3:
	var layout := _match.layout
	var here := layout.cell_at(global_position)
	if layout.room_at(here) != MapLayout.OUTSIDE and _match.nav.is_clear(global_position, goal, RADIUS):
		_path.clear()
		_face(goal - global_position)
		return _direction_to(goal)
	if _path.is_empty() or _repath <= 0.0:
		_path = _match.nav.find_path(here, _match.nav.open_cell_at(goal))
		_repath = REPATH_INTERVAL
		# Skip ahead to the furthest corner that can be walked to directly.
		while _path.size() > 1 and _match.nav.is_clear(global_position, layout.stand_point(_path[1]), RADIUS):
			_path.remove_at(0)
	if _path.is_empty():
		return Vector3.ZERO
	# A player hugging a machine stands in a cell that paths cannot enter, so the
	# last step goes straight at them.
	if _path.size() == 1 and _match.nav.can_touch(global_position, goal, _match.is_edge_boarded):
		_face(goal - global_position)
		return _direction_to(goal)
	if _path[0] == here and _next_ramp() != -1:
		var foot := _match.ramp_point(_next_ramp(), RAMP_FOOT)
		_face(MapLayout.cell_center(here) - foot)
		return _direction_to(foot)
	if _path[0] == here and _path.size() > 1:
		var step := MapLayout.flat(_path[1]) - MapLayout.flat(here)
		var window := _match.window_on(MapLayout.edge_between(here, _path[1]))
		var forward := Vector3(step.x, 0, step.y)
		var sideways := MapLayout.cell_center(here) - global_position
		sideways -= forward * sideways.dot(forward)
		sideways.y = 0
		_face(forward)
		if window != -1 and _match.state.windows[window] > 0:
			if swing < 0.0 and _cooldown <= WINDUP:
				# In time to land as the board comes off.
				start_swing(0.0)
			if _cooldown == 0.0:
				_cooldown = TEAR_INTERVAL
				_match.state.tear_board(window)
			_idle = 0.0
			return (forward * 0.3 + sideways).limit_length(1.0)
		if sideways.length() > 0.2 and (layout.is_stair(here) or layout.kind_between(here, _path[1]) != MapLayout.Edge.OPEN):
			return (sideways * 4.0).limit_length(1.0)
		if window != -1 and _match.is_frame_taken(window, self):
			_idle = 0.0
			return Vector3.ZERO
		if layout.stand_point(_path[1]).distance_to(global_position) < 0.3:
			_path.remove_at(0)
		return (forward + sideways * 3.0).limit_length(CLIMB_PACE if window != -1 else 1.0)
	var point := MapLayout.cell_center(_path[0])
	if _path.size() > 1 and Vector2(point.x - global_position.x, point.z - global_position.z).length() < 0.25:
		_path.remove_at(0)
		_repath = 0.0
	_face(point - global_position)
	return _direction_to(point)


func _direction_to(point: Vector3) -> Vector3:
	var offset := point - global_position
	offset.y = 0
	return offset.normalized() if offset.length() > 0.05 else Vector3.ZERO


func _face(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 0.15)


func _watch_for_stuck(delta: float) -> void:
	_idle += delta
	if global_position.distance_to(_anchor) > 0.8:
		_anchor = global_position
		_idle = 0.0
	elif _idle > STUCK_TIME:
		_match.relocate(self)
