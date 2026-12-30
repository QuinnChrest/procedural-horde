class_name Player
extends CharacterBody3D
## A player's body. The host moves everyone from their latest command. The owning
## peer also moves its own body straight away, then nudges it towards the host's
## answer, so walking feels instant on any connection.

const WALK := 4.0
const SPRINT := 6.0
const CROUCHED := 2.0
const CRAWL := 0.9
const EYE := 1.6
const CROUCHED_EYE := EYE - Figure.CROUCH_DROP
## Seconds to crouch down or stand up.
const CROUCH_TIME := 0.22
const DOWNED_EYE := 0.5
const RADIUS := 0.3
const USE_RANGE := 2.6
const REVIVE_RANGE := 2.2
const SNAP_DISTANCE := 1.5
const HISTORY := 120
## Turns your own gun slightly inwards, towards the crosshair.
const TOE_IN := 0.05
## Your own shoulders and elbows, as seen from the camera. Left first.
const SHOULDERS: Array[Vector3] = [Vector3(-0.12, -0.33, -0.08), Vector3(0.17, -0.42, 0.14)]
const ELBOWS: Array[Vector3] = [Vector3(-0.8, -1, 0), Vector3(0.5, -1, 0.2)]
## How far they move, as your body turns, to reload and to strike with a butt or a pistol.
const LOADING_BY: Array[Vector3] = [Vector3(-0.2, -0.16, 0.3), Vector3.ZERO]
## Which way your left elbow points then.
const LOADING_ELBOW := Vector3(-1.8, -2.12, -0.2)
const WHIPPING_BY: Array[Vector3] = [Vector3.ZERO, Vector3(0.06, 0.02, -0.06)]
const STRIKING_BY: Array[Vector3] = [Vector3(-0.03, 0.03, 0.05), Vector3(-0.03, 0.09, -0.44)]
## How your own gun is held while running: down and across the body.
const LOWERED_BY := Vector3(-0.03, -0.1, 0.03)
const LOWERED_TURN := Vector3(-0.4, 0.35, 0.5)
## Metres to a step, and how much longer it gets for every metre a second.
const STEP := 0.9
const STEP_REACH := 0.2
## How far your gun sways when walking, in metres and radians, and how many times
## further when running.
const SWAY := Vector3(0.014, 0.009, 0.0)
const SWAY_TURN := Vector3(0.012, 0.014, 0.022)
const RUNNING_SWAY := 2.6
## The same for your head. It only moves and tips. It never turns away from where you
## aim, so shots still land on the crosshair.
const HEAD_SWAY := Vector2(0.008, 0.011)
const HEAD_TIP := 0.003
## Half the depth of a body, which lies on the ground when downed.
const LYING_HEIGHT := 0.13

var peer_id := 1
var command := PlayerCommand.new()
var camera: Camera3D
## [kind, id] of the thing under the crosshair, or empty.
var use_target := []
## When set, plays instead of the keyboard and mouse. For tests.
var bot: Bot
var _match: GameMatch
var _held_target := []
var _model: Figure
## Your own arms, in front of the camera.
var _arms: Arms
## Your body and gun as mirrors show them. Only made where there is a mirror.
var _reflection: Figure
var _reflected_gun: GunModel
## Seen in your own hands, or in a teammate's.
var _gun: GunModel
var _torch: SpotLight3D
var _remote_position := Vector3.ZERO
## Client only: whether the host says this teammate is running.
var _remote_running := false
var _remote_crouching := false
## How far down it is crouched, from 0 to 1, and the same a tick ago.
var _crouch := 0.0
var _last_crouch := 0.0
var _tag: Label3D
## True when the trigger was pulled before the gun was back up.
var _is_shot_waiting := false
## Where it is in a stride, as an angle: a full turn is two steps.
var _beat := 0.0
## How much it sways: 0 standing, 1 walking, and more when running.
var _effort := 0.0
var _speed := 0.0
var _last_seen := Vector3.INF
## How far your view has sunk to the ground, being downed.
var _fallen := 0.0
var _since_strike := INF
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
	_model = Figure.create(outfit())
	# Posed every frame along with the gun, so nothing in it may lag behind.
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_model)
	_tag = Shapes.label(self, state().name, Vector3(0, 2.1, 0))
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func is_local() -> bool:
	return peer_id == multiplayer.get_unique_id()


func state() -> PlayerState:
	return _match.state.players[peer_id]


func outfit() -> Dictionary:
	return Outfits.player(_match.config.names.keys().find(peer_id))


func eye_position() -> Vector3:
	return global_position + Vector3.UP * (lerpf(EYE, CROUCHED_EYE, smoothstep(0.0, 1.0, _crouch)) if state().is_up() else DOWNED_EYE)


func is_crouching() -> bool:
	if not state().is_up() or _match.state.is_over():
		return false
	return command.crouch if is_local() or _match.is_host() else _remote_crouching


## How far down it is on the screen, between ticks. It eases in and out.
func _crouch_seen() -> float:
	return smoothstep(0.0, 1.0, lerpf(_last_crouch, _crouch, Engine.get_physics_interpolation_fraction()))


## Running is only ever forwards, whichever keys are held, and never crouched.
func is_running() -> bool:
	if is_crouching() or not state().is_up() or _match.state.is_over():
		return false
	if not is_local() and not _match.is_host():
		return _remote_running
	return command.sprint and command.move.y < 0.0


## False while running, and until the gun is back up afterwards.
func is_gun_ready() -> bool:
	return not is_running() and state().lowered == 0.0


func teleport(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO
	_remote_position = to
	_history.clear()
	reset_physics_interpolation()


# --- Movement ---

func _physics_process(delta: float) -> void:
	_last_crouch = _crouch
	_crouch = move_toward(_crouch, 1.0 if is_crouching() else 0.0, delta / CROUCH_TIME)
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
			speed = (SPRINT if is_running() else CROUCHED if is_crouching() else WALK) * state().move_speed()
		PlayerState.Life.DOWNED:
			speed = CRAWL
	if _match.state.is_over():
		speed = 0.0
	var wish := Basis(Vector3.UP, command.yaw) * Vector3(command.move.x, 0, command.move.y) * speed
	velocity = velocity.move_toward(wish, 45 * delta)
	velocity.y = 0.0
	move_and_slide()
	_keep_out_of_walls()
	# The floor decides, so that bumping into a horde never lifts anyone off it.
	global_position.y = _match.layout.floor_at(global_position)


## A horde pressing from all sides pushes a body a little into the wall behind it each tick,
## and at last through it. So the walls have the last word.
func _keep_out_of_walls() -> void:
	var everything := collision_mask
	collision_mask &= ~Layers.ZOMBIES
	move_and_collide(Vector3.ZERO, false, 0.001, true)
	collision_mask = everything


func _follow_host(delta: float) -> void:
	if global_position.distance_to(_remote_position) > SNAP_DISTANCE:
		teleport(_remote_position)
	global_position = global_position.lerp(_remote_position, 1.0 - exp(-15.0 * delta))
	rotation.y = lerp_angle(rotation.y, command.yaw, 1.0 - exp(-15.0 * delta))


## Client only. The host says where this body was after the given command.
func apply_host_position(pos: Vector3, yaw: float, pitch: float, sequence: int, running: bool, crouching: bool) -> void:
	if not is_local():
		_remote_position = pos
		command.yaw = yaw
		command.pitch = pitch
		_remote_running = running
		_remote_crouching = crouching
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
		command.set_from(move, command.yaw, command.pitch, Input.is_action_pressed(&"sprint"), command.crouch and state().is_up())
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			hold_trigger(Input.is_action_pressed(&"shoot"), Input.is_action_just_pressed(&"shoot"))
	_match.send_command(command)
	use_target = _find_use_target()
	if not _held_target.is_empty() and use_target != _held_target:
		release_use()


## Called every tick. A click just after running shoots as soon as the gun is up.
func hold_trigger(is_held: bool, just_pressed: bool) -> void:
	if not is_gun_ready():
		_is_shot_waiting = just_pressed or (_is_shot_waiting and (is_held or not is_running()))
		return
	# A quick click, or a turn of the wheel, can be over before this looks.
	if is_held or just_pressed or _is_shot_waiting:
		_match.pull_trigger(just_pressed or _is_shot_waiting)
	_is_shot_waiting = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_local() or bot != null or event.is_echo():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# In screen pixels, so aiming feels the same whatever the size of the window.
		var turn := ViewSettings.turn(event.screen_relative)
		command.set_from(command.move, command.yaw + turn.x, command.pitch + turn.y, command.sprint, command.crouch)
	elif event.is_action_pressed(&"use"):
		press_use()
	elif event.is_action_released(&"use"):
		release_use()
	elif event.is_action_pressed(&"crouch"):
		# Stays down until pressed again. Not from behind the pause menu.
		if state().is_up() and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not _match.show_hud):
			command.crouch = not command.crouch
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
			from, from - command.aim_basis().z * USE_RANGE, Layers.WORLD | Layers.FLOORS | Layers.INTERACT)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.collider.get_meta(&"use", []) if not hit.is_empty() else []


# --- Presentation ---

func _add_camera() -> void:
	camera = Camera3D.new()
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = ViewSettings.fov
	camera.add_to_group(ViewSettings.CAMERAS)
	camera.near = 0.05
	camera.cull_mask &= ~Layers.REFLECTION
	add_child(camera)
	_torch = SpotLight3D.new()
	_torch.spot_range = 20
	_torch.spot_angle = 32
	_torch.light_energy = 1.2
	_torch.shadow_enabled = true
	_torch.position = Vector3(-0.15, -0.1, 0)
	camera.add_child(_torch)
	_arms = Arms.create(outfit(), true)
	camera.add_child(_arms)
	_place_camera(1.0)
	camera.make_current()


## Players who are out watch through a teammate's eyes.
func watched() -> Player:
	var viewed := self
	if state().life == PlayerState.Life.OUT:
		for player: Player in _match.players.values():
			if player.state().is_up():
				viewed = player
	return viewed


func _place_camera(smoothing: float) -> void:
	var viewed := watched()
	var origin := viewed.get_global_transform_interpolated().origin
	# Kept apart from the camera, which also bobs.
	_fallen = lerpf(_fallen, 0.0 if viewed.state().is_up() else 1.0, smoothing)
	var eye := lerpf(lerpf(EYE, CROUCHED_EYE, viewed._crouch_seen()), DOWNED_EYE, _fallen)
	var aim := viewed.command.aim_basis()
	var effort := viewed._effort
	var bob := aim.x * sin(viewed._beat) * HEAD_SWAY.x + Vector3.UP * cos(viewed._beat * 2.0) * HEAD_SWAY.y
	camera.global_transform = Transform3D(aim * Basis(Vector3.BACK, -sin(viewed._beat) * HEAD_TIP * effort),
			origin + Vector3.UP * eye + bob * effort)


## Steps follow how far the body really moves, as their sounds do.
func _stride_on(delta: float) -> void:
	var here := get_global_transform_interpolated().origin
	var moved := here.distance_to(_last_seen) if _last_seen != Vector3.INF else 0.0
	_last_seen = here
	if delta <= 0.0 or moved > Figure.JUMP:
		return
	_speed = lerpf(_speed, moved / delta, 1.0 - exp(-12.0 * delta))
	_beat = fposmod(_beat + moved / (STEP + STEP_REACH * _speed) * PI, TAU)
	var goal := clampf(_speed / WALK, 0.0, 1.0) * lerpf(1.0, RUNNING_SWAY, state().lowered) if state().is_up() else 0.0
	_effort = lerpf(_effort, goal, 1.0 - exp(-10.0 * delta))


func _process(delta: float) -> void:
	_since_strike += delta
	_stride_on(delta)
	_hold_gun(delta)
	if camera != null:
		_place_camera(minf(delta * 10.0, 1.0))
		if _reflection != null:
			_pose_reflection(delta)
	elif _model != null:
		_model.visible = state().life != PlayerState.Life.OUT
		var viewer := _match.local_player()
		_model.head.visible = viewer == null or viewer.watched() != self
		var is_down := state().life == PlayerState.Life.DOWNED
		var weight := minf(delta * 8.0, 1.0)
		_model.rotation.x = lerpf(_model.rotation.x, -PI / 2 if is_down else 0.0, weight)
		_tag.position.y = 2.1 - Figure.CROUCH_DROP * _crouch_seen()
		_model.position = _model.position.lerp(Vector3(0, LYING_HEIGHT, 0.8) if is_down else Vector3.ZERO, weight)
		if is_down:
			_model.crawl(delta)
		else:
			_model.aim(delta, _gun, command.pitch, _crouch_seen())


func _hold_gun(delta: float) -> void:
	_gun = _carry(_gun, camera if is_local() else _model, is_local(), delta)
	if _arms != null:
		_arms.visible = _gun.visible
		_arms.hold(_gun, _gun.transform, own_shoulders(_gun), own_elbows(_gun))


## Shows whatever this player is holding now, however they came by it. Returns the
## gun, which is a new one after a change. in_view is for the gun in front of your eyes.
func _carry(gun: GunModel, holder: Node3D, in_view: bool, delta: float) -> GunModel:
	var held: StringName = state().weapon().id
	# Up again to reload it or to strike with it.
	var down := smoothstep(0.0, 1.0, state().lowered)
	if gun != null:
		down *= 1.0 - gun.busy()
	var low := 0.0 if in_view else _crouch_seen()
	var pitch := lerpf(Figure.gun_pitch(gun, command.pitch) if gun != null else command.pitch, Figure.RUNNING_PITCH, down)
	var rest: Vector3 = own_hold(held, down) if in_view else Figure.gun_rest(GunDesigns.HANDLING[held], pitch) + Vector3.DOWN * (Figure.RUNNING_DROP * down + Figure.CROUCH_DROP * low)
	rest += sway(_beat) * _effort
	if gun == null or gun.id != held:
		if gun != null:
			gun.queue_free()
		gun = GunModel.create(held, in_view)
		holder.add_child(gun)
		# Comes up from below, as if just drawn.
		gun.rest = rest + Vector3.DOWN * 0.25
		gun.rest_turn = Vector3(-0.6, 0, 0)
	gun.visible = state().is_up()
	var action := state().action
	var is_reloading: bool = action.get("kind") == &"reload"
	if is_reloading:
		gun.is_dry = state().weapon().mag <= 0
		gun.reload_time = action.duration
	gun.drive(clampf(action.progress / action.duration, 0.0, 1.0) if is_reloading else -1.0, delta)
	gun.striking = _since_strike if _since_strike < GunMotion.STRIKE_TIME else -1.0
	var turn := own_turn(down) if in_view else Vector3(pitch, 0, 0)
	if in_view:
		turn += sway_turn(_beat) * _effort
	else:
		gun.belt = Figure.BELT + Vector3.DOWN * Figure.CROUCH_DROP * low
	gun.rest = gun.rest.lerp(rest, minf(delta * 14.0, 1.0))
	gun.rest_turn = gun.rest_turn.lerp(turn, minf(delta * 12.0, 1.0))
	# Only what lies beneath is smoothed. A blow must stay as quick as it is.
	gun.place(gun.rest, gun.rest_turn)
	return gun


static func own_shoulders(gun: GunModel) -> Array[Vector3]:
	var blow := minf(GunMotion.strike(gun.striking).dot(Vector3(0.3, 1.0, 1.0)), 1.0)
	var result: Array[Vector3] = []
	for side in 2:
		result.append(SHOULDERS[side] + LOADING_BY[side] * gun.loading() + (WHIPPING_BY if gun.is_pistol() else STRIKING_BY)[side] * blow)
	return result


static func own_elbows(gun: GunModel) -> Array[Vector3]:
	return [ELBOWS[0].lerp(LOADING_ELBOW, gun.loading()), ELBOWS[1]]


## Where your own gun is held, and how it is turned, with it down by this much.
static func own_hold(gun: StringName, down: float) -> Vector3:
	return GunDesigns.HANDLING[gun].hold + LOWERED_BY * down


static func own_turn(down: float) -> Vector3:
	return Vector3(0, TOE_IN, 0) + LOWERED_TURN * down


## A figure of eight: across once and down twice in every two steps.
static func sway(beat: float) -> Vector3:
	return Vector3(sin(beat), cos(beat * 2.0), 0) * SWAY


static func sway_turn(beat: float) -> Vector3:
	return Vector3(cos(beat * 2.0), -sin(beat), -sin(beat)) * SWAY_TURN


## Gives you a body that only mirrors show, posed as teammates see you.
func show_in_mirrors() -> void:
	_reflection = Figure.create(outfit())
	_reflection.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_reflection)
	_only_in_mirrors(_reflection)


func _pose_reflection(delta: float) -> void:
	var before := _reflected_gun
	_reflected_gun = _carry(_reflected_gun, _reflection, false, delta)
	if _reflected_gun != before:
		_only_in_mirrors(_reflected_gun)
	_reflection.aim(delta, _reflected_gun, command.pitch, _crouch_seen())


static func _only_in_mirrors(node: Node3D) -> void:
	for piece: VisualInstance3D in node.find_children("*", "VisualInstance3D", true, false):
		piece.layers = Layers.REFLECTION


func show_shot() -> void:
	for gun: GunModel in [_gun, _reflected_gun]:
		if gun != null:
			gun.fire()
			gun.rest += Vector3(0, 0.1, 1.0) * gun.handling.kick
			gun.rest_turn.x += gun.handling.climb


## Hits out with the gun: its butt, or a pistol in the fist.
func strike() -> void:
	_since_strike = 0.0


## Where the light of a shot comes from.
func muzzle_position() -> Vector3:
	return _gun.to_global(_gun.muzzle) if _gun != null else eye_position() - command.aim_basis().z * 0.7
