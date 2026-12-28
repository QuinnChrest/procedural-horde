class_name Zombie
extends CharacterBody3D
## Chases the nearest standing player, pulling boards off any window in the way.
## The host simulates it; other peers only follow the positions they are sent.

const REACH := 1.25
const WINDUP := 0.35
const ATTACK_INTERVAL := 1.1
const TEAR_INTERVAL := 1.2
const REPATH_INTERVAL := 0.35
## The visible head must stay inside the capsule, which cannot be taller and
## still climb through a window.
const HEAD_HEIGHT := 1.31
## Keeps a stooping figure's head below the top of the capsule.
const SIZE := 0.92
## Starts clawing at this distance from a player.
const CLAW_RANGE := 1.9
const CLIMB_HEIGHT := 0.4
const RADIUS := 0.3
## A round cannot end while a zombie is lost, so one that gets nowhere for this
## long is sent back to a window.
const STUCK_TIME := 8.0

var zombie_id := 0
var hp := 100.0
var speed := 1.5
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
	_body = Figure.create(Outfits.zombie(id), SIZE)
	add_child(_body)


func place(at: Vector3) -> void:
	global_position = at
	_anchor = at
	_remote = Vector4(at.x, at.y, at.z, rotation.y)
	_idle = 0.0
	_path.clear()
	reset_physics_interpolation()


## Shows a swing, with the other arm than last time.
func start_swing(at: float) -> void:
	swing = at
	_arm = 1 - _arm


func set_remote(pos: Vector3, yaw: float, host_swing := -1.0) -> void:
	# Only a new swing matters. One already showing runs by itself, and the end of one
	# that arrives late must not start it again.
	if host_swing >= 0.0 and host_swing < WINDUP and (swing < 0.0 or host_swing < swing - 0.25):
		start_swing(host_swing)
	if global_position.distance_to(pos) > 4.0:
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
	_body.shamble(delta, zombie_id, _attack, swing, _arm)


func _physics_process(delta: float) -> void:
	if _match.is_host():
		if not _match.state.is_over():
			_think(delta)
	else:
		var weight := 1.0 - exp(-14.0 * delta)
		global_position = global_position.lerp(Vector3(_remote.x, _remote.y, _remote.z), weight)
		rotation.y = lerp_angle(rotation.y, _remote.w, weight)
	var climb := CLIMB_HEIGHT if _match.window_near(global_position) != -1 else 0.0
	_body.position.y = move_toward(_body.position.y, climb, 3.0 * delta)
	_collider.position.y = 0.82 + _body.position.y


func _think(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_repath -= delta
	var target := _match.nearest_standing_player(global_position)
	if target == null:
		return
	var to_target := target.global_position - global_position
	to_target.y = 0
	var steer := Vector3.ZERO
	if _windup > 0.0:
		_windup -= delta
		_face(to_target)
		if _windup <= 0.0 and to_target.length() < REACH * 1.25 and _can_touch(target):
			_match.state.damage_player(target.peer_id, _match.state.zombie_damage())
		_idle = 0.0
	elif to_target.length() <= REACH and _can_touch(target):
		_face(to_target)
		if _cooldown == 0.0:
			_cooldown = ATTACK_INTERVAL
			_windup = WINDUP
			start_swing(0.0)
		_idle = 0.0
	else:
		steer = _walk(target.global_position)
	steer += _match.crowd_push(self)
	velocity = steer.limit_length(1.0) * speed
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0
	_watch_for_stuck(delta)


func _can_touch(target: Player) -> bool:
	return _match.nav.can_touch(global_position, target.global_position, _match.is_edge_boarded)


func _walk(goal: Vector3) -> Vector3:
	var here := MapLayout.world_to_cell(global_position)
	if _match.layout.room_at(here) != MapLayout.OUTSIDE and _match.nav.is_clear(global_position, goal, RADIUS):
		_path.clear()
		_face(goal - global_position)
		return _direction_to(goal)
	if _path.is_empty() or _repath <= 0.0:
		_path = _match.nav.find_path(here, MapLayout.world_to_cell(goal))
		_repath = REPATH_INTERVAL
		# Skip ahead to the furthest corner that can be walked to directly.
		while _path.size() > 1 and _match.nav.is_clear(global_position, MapLayout.cell_center(_path[1]), RADIUS):
			_path.remove_at(0)
	if _path.is_empty():
		return Vector3.ZERO
	# A player hugging a machine stands in a cell that paths cannot enter, so the
	# last step goes straight at them.
	if _path.size() == 1 and _match.nav.can_touch(global_position, goal, _match.is_edge_boarded):
		_face(goal - global_position)
		return _direction_to(goal)
	if _path[0] == here and _path.size() > 1:
		var step := _path[1] - here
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
		if sideways.length() > 0.2 and _match.layout.kind_between(here, _path[1]) != MapLayout.Edge.OPEN:
			return (sideways * 4.0).limit_length(1.0)
		if MapLayout.cell_center(_path[1]).distance_to(global_position) < 0.3:
			_path.remove_at(0)
		return (forward + sideways * 3.0).limit_length(0.7 if window != -1 else 1.0)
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
