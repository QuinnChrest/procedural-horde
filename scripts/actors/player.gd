class_name Player
extends CharacterBody3D
## A player's body. The host moves everyone from their latest command. The owning
## peer also moves its own body straight away, then nudges it towards the host's
## answer, so walking feels instant on any connection.

const WALK := 4.0
const SPRINT := 6.0
const CRAWL := 0.9
const EYE := 1.6
const DOWNED_EYE := 0.5
const RADIUS := 0.3
const USE_RANGE := 2.6
const REVIVE_RANGE := 2.2
const MOUSE_SENSITIVITY := 0.0022
const SNAP_DISTANCE := 1.5
const HISTORY := 120
## Turns your own gun slightly inwards, towards the crosshair.
const TOE_IN := 0.05
const TEAMMATE_HOLD := Vector3(0.2, 1.25, -0.28)

var peer_id := 1
var command := PlayerCommand.new()
var camera: Camera3D
## [kind, id] of the thing under the crosshair, or empty.
var use_target := []
## When set, plays instead of the keyboard and mouse. For tests.
var bot: Bot
var _match: GameMatch
var _held_target := []
var _model: Node3D
## Seen in your own hands, or in a teammate's.
var _gun: GunModel
var _torch: SpotLight3D
var _remote_position := Vector3.ZERO
## Own positions by command sequence, to compare with the host's answers.
var _history: Dictionary[int, Vector3] = {}


func setup(game_match: GameMatch, id: int) -> void:
	_match = game_match
	peer_id = id
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = Layers.PLAYERS
	collision_mask = Layers.WORLD | Layers.ZOMBIES | Layers.WINDOW_FRAME
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = 1.7
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.87
	add_child(collider)


func _ready() -> void:
	_remote_position = global_position
	if is_local():
		_add_camera()
		return
	_model = Node3D.new()
	add_child(_model)
	var shirt := Color.from_hsv(fposmod(peer_id * 0.37, 1.0), 0.6, 0.7)
	Shapes.box(_model, Vector3(0.5, 0.7, 0.28), Vector3(0, 1.1, 0), shirt)
	Shapes.box(_model, Vector3(0.42, 0.75, 0.24), Vector3(0, 0.38, 0), Color(0.2, 0.22, 0.28))
	Shapes.box(_model, Vector3(0.28, 0.28, 0.28), Vector3(0, 1.62, 0), Color(0.85, 0.65, 0.5))
	var tag := Shapes.label(self, state().name, Vector3(0, 2.1, 0))
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func is_local() -> bool:
	return peer_id == multiplayer.get_unique_id()


func state() -> PlayerState:
	return _match.state.players[peer_id]


func eye_position() -> Vector3:
	return global_position + Vector3.UP * (EYE if state().is_up() else DOWNED_EYE)


func teleport(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO
	_remote_position = to
	_history.clear()
	reset_physics_interpolation()


# --- Movement ---

func _physics_process(delta: float) -> void:
	if is_local():
		_gather_input()
		_simulate(delta)
		_history[command.sequence] = global_position
		_history.erase(command.sequence - HISTORY)
	elif _match.is_host():
		_simulate(delta)
	else:
		_follow_host(delta)


func _simulate(delta: float) -> void:
	rotation.y = command.yaw
	var speed := 0.0
	match state().life:
		PlayerState.Life.UP:
			speed = (SPRINT if command.sprint and command.move.y < 0.0 else WALK) * state().move_speed()
		PlayerState.Life.DOWNED:
			speed = CRAWL
	if _match.state.is_over():
		speed = 0.0
	var wish := Basis(Vector3.UP, command.yaw) * Vector3(command.move.x, 0, command.move.y) * speed
	velocity = velocity.move_toward(wish, 45 * delta)
	velocity.y = 0.0
	move_and_slide()
	# Maps are flat, and bumping into a horde must not lift anyone off the floor.
	global_position.y = 0.0


func _follow_host(delta: float) -> void:
	if global_position.distance_to(_remote_position) > SNAP_DISTANCE:
		teleport(_remote_position)
	global_position = global_position.lerp(_remote_position, 1.0 - exp(-15.0 * delta))
	rotation.y = lerp_angle(rotation.y, command.yaw, 1.0 - exp(-15.0 * delta))


## Client only. The host says where this body was after the given command.
func apply_host_position(pos: Vector3, yaw: float, pitch: float, sequence: int) -> void:
	if not is_local():
		_remote_position = pos
		command.yaw = yaw
		command.pitch = pitch
		return
	if not _history.has(sequence):
		return
	var error := pos - _history[sequence]
	if error.length() > SNAP_DISTANCE:
		teleport(pos)
		return
	var nudge := error * 0.15
	global_position += nudge
	for key in _history:
		_history[key] += nudge


# --- Local input ---

func _gather_input() -> void:
	command.sequence += 1
	if bot != null:
		bot.think(self, _match)
	else:
		var move := Vector2.ZERO
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not _match.show_hud:
			move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		command.set_from(move, command.yaw, command.pitch, Input.is_action_pressed(&"sprint"))
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed(&"shoot"):
			_match.pull_trigger(Input.is_action_just_pressed(&"shoot"))
	_match.send_command(command)
	use_target = _find_use_target()
	if not _held_target.is_empty() and use_target != _held_target:
		release_use()


func _unhandled_input(event: InputEvent) -> void:
	if not is_local() or bot != null or event.is_echo():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		command.set_from(command.move, command.yaw - event.relative.x * MOUSE_SENSITIVITY,
				command.pitch - event.relative.y * MOUSE_SENSITIVITY, command.sprint)
	elif event.is_action_pressed(&"use"):
		press_use()
	elif event.is_action_released(&"use"):
		release_use()
	elif event.is_action_pressed(&"reload"):
		_match.request(&"reload")
	elif event.is_action_pressed(&"melee"):
		_match.swing()
	elif event.is_action_pressed(&"slot_1"):
		_match.request(&"slot", 0)
	elif event.is_action_pressed(&"slot_2"):
		_match.request(&"slot", 1)
	elif event.is_action_pressed(&"swap"):
		_match.request(&"slot", 1 - state().slot)
	elif event.is_action_pressed(&"flashlight"):
		_torch.visible = not _torch.visible


func press_use() -> void:
	if use_target.is_empty():
		return
	match use_target[0]:
		&"door":
			_match.request(&"door", use_target[1])
		&"station":
			_match.request(&"station", use_target[1])
		&"window":
			_held_target = use_target
			_match.request(&"repair", use_target[1])
		&"player":
			_held_target = use_target
			_match.request(&"revive", use_target[1])


func release_use() -> void:
	if not _held_target.is_empty():
		_held_target = []
		_match.request(&"cancel")


func _find_use_target() -> Array:
	if not state().is_up():
		return []
	for id in _match.players:
		var friend := _match.state.players[id]
		if id != peer_id and friend.life == PlayerState.Life.DOWNED \
				and _match.players[id].global_position.distance_to(global_position) < REVIVE_RANGE:
			return [&"player", id]
	var from := eye_position()
	var query := PhysicsRayQueryParameters3D.create(
			from, from - command.aim_basis().z * USE_RANGE, Layers.WORLD | Layers.INTERACT)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.collider.get_meta(&"use", []) if not hit.is_empty() else []


# --- Presentation ---

func _add_camera() -> void:
	camera = Camera3D.new()
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = 80
	camera.near = 0.05
	add_child(camera)
	_torch = SpotLight3D.new()
	_torch.spot_range = 20
	_torch.spot_angle = 32
	_torch.light_energy = 1.2
	_torch.shadow_enabled = true
	_torch.position = Vector3(-0.15, -0.1, 0)
	camera.add_child(_torch)
	_place_camera(1.0)
	camera.make_current()


## Players who are out watch through a teammate's eyes.
func _place_camera(smoothing: float) -> void:
	var viewed := self
	if state().life == PlayerState.Life.OUT:
		for player: Player in _match.players.values():
			if player.state().is_up():
				viewed = player
	var eye := EYE if viewed.state().is_up() else DOWNED_EYE
	var origin := viewed.get_global_transform_interpolated().origin
	var height := lerpf(camera.global_position.y - origin.y, eye, smoothing)
	camera.global_transform = Transform3D(viewed.command.aim_basis(), origin + Vector3.UP * height)


func _process(delta: float) -> void:
	_hold_gun(delta)
	if camera != null:
		_place_camera(minf(delta * 10.0, 1.0))
	elif _model != null:
		_model.visible = state().life != PlayerState.Life.OUT
		var fall := -1.4 if state().life == PlayerState.Life.DOWNED else 0.0
		_model.rotation.x = lerpf(_model.rotation.x, fall, minf(delta * 8.0, 1.0))


## Shows whatever this player is holding now, however they came by it.
func _hold_gun(delta: float) -> void:
	var held: StringName = state().weapon().id
	var rest: Vector3 = GunDesigns.HANDLING[held].hold if is_local() else TEAMMATE_HOLD
	if _gun == null or _gun.id != held:
		if _gun != null:
			_gun.queue_free()
		_gun = GunModel.create(held, is_local())
		(camera if is_local() else _model).add_child(_gun)
		# Comes up from below, as if just drawn.
		_gun.position = rest + Vector3.DOWN * 0.25
		_gun.rotation.x = -0.6
	_gun.visible = state().is_up()
	var action := state().action
	_gun.reloading = clampf(action.progress / action.duration, 0.0, 1.0) if action.get("kind") == &"reload" else -1.0
	var turn := Vector3(0, TOE_IN, 0) if is_local() else Vector3(command.pitch, 0, 0)
	if is_local():
		turn += _gun.handling.reload.tilt * _gun.tilt_amount()
	_gun.position = _gun.position.lerp(rest, minf(delta * 14.0, 1.0))
	_gun.rotation = _gun.rotation.lerp(turn, minf(delta * 12.0, 1.0))


func show_shot() -> void:
	if _gun != null:
		_gun.fire()
		_gun.position += Vector3(0, 0.1, 1.0) * _gun.handling.kick
		_gun.rotation.x += _gun.handling.climb


func jab_gun() -> void:
	if _gun != null:
		_gun.position += Vector3(0, -0.036, -0.21)


## Where the light of a shot comes from.
func muzzle_position() -> Vector3:
	return _gun.to_global(_gun.muzzle) if _gun != null else eye_position() - command.aim_basis().z * 0.7
