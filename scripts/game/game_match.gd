class_name GameMatch
extends Node3D
## Runs one attempt at a map and carries messages between peers.
##
## The host (peer 1) owns the GameState and the zombies. Peers send requests and
## movement input; the host checks them against the rules and sends out what
## changed. A solo game is a host with no other peers, so it uses the same path.
##
## config is {seed, date, daily, names}, sent by the host when the run starts.
## Only daily runs count for the leaderboards.
## Adding practice = true gives the gun range instead of a map.
## Peers never work the date out for themselves: their clocks may disagree.

signal finished
signal notice_shown(text: String)
signal hit_shown(killed: bool, headshot: bool)
signal shot_fired(id: int)
signal trigger_clicked
signal swung
signal zombie_killed(at: Vector3)
signal zombie_rose(at: Vector3)

const SNAPSHOT_INTERVAL := 0.05
const CLOCK_INTERVAL := 0.5
const LOAD_TIMEOUT := 15.0
const RANGE := 60.0
const MELEE_RANGE := 2.1
## Metres that a window on another floor than the player counts as further away.
const OTHER_FLOOR := 8.0
const HEADSHOT_MULTIPLIER := 2.0
## Share of its damage a bullet keeps for each zombie it has gone through.
const PIERCED := 0.75
## How far a peer's view of a zombie may trail the host's when judging a shot.
const HIT_TOLERANCE := 1.6

var show_hud := true
## Null when show_hud is off.
var hud: Hud
var config := {}
var layout: MapLayout
var state: GameState
var nav: NavGrid
var builder: MapBuilder
var players: Dictionary[int, Player] = {}
var zombies: Dictionary[int, Zombie] = {}
## Zombies sent back to a window for getting nowhere. Should stay near zero.
var relocations := 0
var _window_by_edge: Dictionary[Vector3i, int] = {}
## The windows upstairs.
var _upper_windows: Array[int] = []
var _ready_peers: Dictionary[int, bool] = {}
var _waited := 0.0
var _is_finished := false
var _next_zombie_id := 1
var _to_spawn := 0
## The latest round whose zombies have been queued.
var _spawned_round := 0
var _spawn_timer := 0.0
var _snapshot_timer := 0.0
var _clock_timer := 0.0


func setup(new_config: Dictionary) -> void:
	config = new_config
	layout = GunRange.plan() if is_practice() else MapGenerator.generate(config.seed)
	state = GameState.new(layout)
	state.is_practice = is_practice()
	state.rng.randomize()
	nav = NavGrid.new(layout)
	for i in layout.windows.size():
		_window_by_edge[layout.windows[i].edge] = i
		if MapLayout.is_upstairs(layout.windows[i].outside):
			_upper_windows.append(i)
	for id: int in config.names:
		state.add_player(id, config.names[id])


func _ready() -> void:
	Controls.register()
	Outfits.prepare()
	builder = GunRange.new() if is_practice() else MapBuilder.new()
	add_child(builder)
	builder.setup(state)
	for id in state.players:
		_add_player(id)
	if is_practice():
		local_player().show_in_mirrors()
	state.door_opened.connect(nav.open_door)
	state.player_left.connect(_remove_player)
	state.round_changed.connect(_on_round_changed)
	var sounds := MatchSounds.new()
	sounds.name = "Sounds"
	add_child(sounds)
	sounds.setup(self)
	if show_hud:
		hud = Hud.new()
		add_child(hud)
		hud.setup(self)
	if is_host():
		_connect_host()
		_ready_peers[1] = true
	else:
		_receive_ready.rpc_id(1, layout.fingerprint())


func _connect_host() -> void:
	state.is_obstructed = _is_window_obstructed
	state.player_changed.connect(func(id: int) -> void: _sync_player.rpc(id, state.players[id].to_dict()))
	state.player_left.connect(func(id: int) -> void: _sync_player_left.rpc(id))
	state.player_returned.connect(func(id: int) -> void: players[id].teleport(_spawn_point(id)))
	state.window_changed.connect(func(id: int) -> void: _sync_window.rpc(id, state.windows[id]))
	state.door_opened.connect(func(id: int) -> void: _sync_door.rpc(id))
	state.box_changed.connect(func() -> void: _sync_box.rpc(state.box))
	state.notice.connect(func(id: int, text: String) -> void: _show_notice.rpc_id(id, text))
	multiplayer.peer_disconnected.connect(state.remove_player)


func _add_player(id: int) -> void:
	var player := Player.new()
	player.name = "Player%d" % id
	player.setup(self, id)
	player.position = _spawn_point(id)
	players[id] = player
	add_child(player)


## Spreads players around the spawn cell so their bodies do not overlap.
func _spawn_point(id: int) -> Vector3:
	var angle := state.players.keys().find(id) * TAU / 4.0
	return MapLayout.cell_center(layout.spawn_cell) + Vector3(cos(angle), 0, sin(angle)) * 0.6


func _remove_player(id: int) -> void:
	_ready_peers.erase(id)
	if players.has(id):
		# Out of the tree at once: its rules data is already gone.
		remove_child(players[id])
		players[id].queue_free()
		players.erase(id)


# --- Queries ---

func is_practice() -> bool:
	return config.get("practice", false)


func is_host() -> bool:
	return multiplayer.is_server()


func local_id() -> int:
	return multiplayer.get_unique_id()


func local_player() -> Player:
	return players.get(local_id())


func is_everyone_ready() -> bool:
	return not is_host() or _ready_peers.size() >= state.players.size()


func nearest_standing_player(from: Vector3) -> Player:
	var best: Player = null
	for id in players:
		if state.players[id].is_up():
			var player := players[id]
			if best == null or from.distance_squared_to(player.global_position) < from.distance_squared_to(best.global_position):
				best = player
	return best


## Id of the window on this edge, or -1.
func window_on(edge: Vector3i) -> int:
	return _window_by_edge.get(edge, -1)


func is_edge_boarded(edge: Vector3i) -> bool:
	var id := window_on(edge)
	return id != -1 and state.windows[id] > 0


## Id of the window this point is inside, or -1.
func window_near(point: Vector3) -> int:
	for i in layout.windows.size():
		var center := MapLayout.edge_center(layout.windows[i].edge)
		if absf(center.y - point.y) < MapLayout.STOREY / 2 and Vector2(center.x - point.x, center.z - point.z).length() < 0.55:
			return i
	return -1


## Where a point is from a window: x is metres past it, going in, and y metres to one side.
func window_offset(id: int, point: Vector3) -> Vector2:
	var window := layout.windows[id]
	var inward: Vector2i = window.inside - window.outside
	var offset := point - MapLayout.edge_center(window.edge)
	return Vector2(offset.x * inward.x + offset.z * inward.y, offset.z * inward.x - offset.x * inward.y)


## Id of the open window whose frame a body at this point is in, or -1.
func frame_at(point: Vector3) -> int:
	for id in layout.windows.size():
		# Someone may be walking about over or under it.
		if absf(MapLayout.edge_center(layout.windows[id].edge).y - point.y) > MapLayout.STOREY / 2:
			continue
		var offset := window_offset(id, point)
		if offset.x > Zombie.FRAME_FROM and offset.x < Zombie.FRAME_TO and absf(offset.y) < 0.65:
			return id if state.windows[id] == 0 else -1
	return -1


## True when another zombie is just ahead in this window, so there is no room yet.
func is_frame_taken(id: int, zombie: Zombie) -> bool:
	var along := window_offset(id, zombie.global_position).x
	for other: Zombie in zombies.values():
		if other == zombie or other.frame != id:
			continue
		var ahead := window_offset(id, other.global_position).x - along
		if ahead < Zombie.FRAME_GAP and (ahead > 0.0 or (ahead == 0.0 and other.zombie_id < zombie.zombie_id)):
			return true
	return false


## Id of the window upstairs whose way up or ledge is at this point, at any height, or -1.
func ramp_at(point: Vector3) -> int:
	for id in _upper_windows:
		var offset := window_offset(id, point)
		if offset.x > Zombie.RAMP_FOOT - 0.1 and offset.x < 0.0 and absf(offset.y) < 0.75:
			return id
	return -1


## The place on the way up to a window that is this many metres past it, so before it.
func ramp_point(id: int, along: float) -> Vector3:
	var window := layout.windows[id]
	var inward := Vector3(window.inside.x - window.outside.x, 0, window.inside.y - window.outside.y)
	var at := MapLayout.edge_center(window.edge) + inward * along
	at.y = MapLayout.STOREY * clampf(inverse_lerp(Zombie.RAMP_FOOT, Zombie.RAMP_TOP, along), 0.0, 1.0)
	return at


## True when another zombie is so close ahead on the way up that there is no room yet.
func is_ramp_taken(id: int, zombie: Zombie) -> bool:
	var along := window_offset(id, zombie.global_position).x
	for other: Zombie in zombies.values():
		var at := other.global_position
		if other == zombie or at.y <= 0.0 or ramp_at(at) != id:
			continue
		var ahead := window_offset(id, at).x - along
		if ahead < Zombie.RAMP_GAP and (ahead > 0.0 or zombie.global_position.y <= 0.0 or (ahead == 0.0 and other.zombie_id < zombie.zombie_id)):
			return true
	return false


func _is_window_obstructed(id: int) -> bool:
	# Zombies outside cannot pass while boards remain, so repairs can continue.
	if state.windows[id] > 0:
		return false
	for zombie: Zombie in zombies.values():
		if window_near(zombie.global_position) == id:
			return true
	return false


## Keeps zombies from stacking up inside one another.
func crowd_push(zombie: Zombie) -> Vector3:
	var push := Vector3.ZERO
	for other: Zombie in zombies.values():
		var offset := zombie.global_position - other.global_position
		if absf(offset.y) > MapLayout.STOREY / 2:
			continue
		offset.y = 0
		var distance := offset.length()
		if other != zombie and distance < 0.65:
			var away := offset / distance if distance > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, zombie.zombie_id)
			push += away * (0.65 - distance) * 1.5
	return push


# --- Host simulation ---

func _physics_process(delta: float) -> void:
	for id in players:
		state.players[id].is_running = players[id].is_running()
	if not is_host():
		state.predict(delta)
		return
	if not is_everyone_ready():
		_wait_for_peers(delta)
		return
	for id in players:
		state.players[id].position = players[id].global_position
	state.tick(delta)
	if state.phase == GameState.Phase.ROUND:
		_spawn_wave(delta)
	_clock_timer -= delta
	if _clock_timer <= 0.0:
		_clock_timer = CLOCK_INTERVAL
		_send_round()
	_snapshot_timer -= delta
	if _snapshot_timer <= 0.0:
		_snapshot_timer = SNAPSHOT_INTERVAL
		_send_snapshot()


## Holds the first round until everyone has loaded, but not forever.
func _wait_for_peers(delta: float) -> void:
	_waited += delta
	if _waited > LOAD_TIMEOUT:
		for id: int in state.players.keys():
			if not _ready_peers.has(id):
				multiplayer.multiplayer_peer.disconnect_peer(id)
				state.remove_player(id)


func _on_round_changed() -> void:
	if is_host():
		if state.phase == GameState.Phase.ROUND and _spawned_round != state.round_number:
			_spawned_round = state.round_number
			_to_spawn = state.zombies_left
			_spawn_timer = 0.0
		_send_round()
	# The host repeats its updates, but a run only ends once.
	if state.is_over() and not _is_finished:
		_is_finished = true
		finished.emit()


func _send_round() -> void:
	_sync_round.rpc(state.phase, state.round_number, state.time_left, state.zombies_left)


func _spawn_wave(delta: float) -> void:
	_spawn_timer -= delta
	if _to_spawn > 0 and _spawn_timer <= 0.0 and zombies.size() < state.max_alive():
		_to_spawn -= 1
		_spawn_timer = GameState.spawn_interval(state.round_number)
		spawn_zombie(_pick_window())


## A random window near a random standing player, in the rooms opened so far. Those on
## the player's own floor count as nearer.
func _pick_window() -> int:
	var open := layout.open_rooms(state.doors_open)
	var options := range(layout.windows.size()).filter(func(i: int) -> bool: return open.has(layout.windows[i].room))
	var standing := players.values().filter(func(p: Player) -> bool: return p.state().is_up())
	if not standing.is_empty():
		var from: Vector3 = standing[state.rng.randi_range(0, standing.size() - 1)].global_position
		var distance := func(i: int) -> float:
			var at := MapLayout.edge_center(layout.windows[i].edge)
			return from.distance_to(at) + (OTHER_FLOOR if absf(from.y - at.y) > MapLayout.STOREY / 2 else 0.0)
		options.sort_custom(func(a: int, b: int) -> bool: return distance.call(a) < distance.call(b))
		options = options.slice(0, 4)
	return options[state.rng.randi_range(0, options.size() - 1)]


func _window_spawn(window: int) -> Vector3:
	var jitter := Vector3(state.rng.randf_range(-0.5, 0.5), 0, state.rng.randf_range(-0.5, 0.5))
	return MapLayout.cell_center(layout.windows[window].spawn) + jitter


func spawn_zombie(window: int) -> Zombie:
	var id := _next_zombie_id
	var at := _window_spawn(window)
	_add_zombie.rpc(id, at)
	var zombie := zombies[id]
	zombie.hp = GameState.zombie_hp(state.round_number)
	zombie.speed = GameState.zombie_speed(state.round_number, state.rng.randf())
	return zombie


func relocate(zombie: Zombie) -> void:
	relocations += 1
	_rise_zombie.rpc(zombie.zombie_id, _window_spawn(_pick_window()))


func _damage_zombie(id: int, zombie: Zombie, amount: float, headshot: bool, melee: bool) -> void:
	var killed := zombie.take_damage(amount)
	state.score_hit(id, killed, headshot, melee)
	_show_hit.rpc_id(id, killed, headshot)
	if killed:
		_kill_zombie.rpc(zombie.zombie_id, headshot)
		state.zombie_died()


# --- Attacks: aimed by the shooter, judged by the host ---

## Called while the trigger is held. Each peer aims at what it sees, so shots
## land where they looked like they would; the host then checks they are fair.
func pull_trigger(just_pressed: bool) -> void:
	var player := local_player()
	var weapon := player.state().weapon()
	var stats: Dictionary = Shop.WEAPONS[weapon.id]
	if not player.is_gun_ready():
		return
	if not (stats.auto or just_pressed) or player.state().cooldown > 0.0 or not state.can_act(local_id()):
		return
	if weapon.mag <= 0 or player.state().action.get("kind") == &"reload":
		if weapon.mag <= 0:
			if just_pressed:
				trigger_clicked.emit()
			request(&"reload")
		return
	var hits := []
	var ends := PackedVector3Array()
	for i in stats.pellets:
		var tilt := Vector2(randfn(0.0, stats.spread), randfn(0.0, stats.spread))
		var direction := player.command.aim_basis() * Vector3(tilt.x, tilt.y, -1).normalized()
		ends.append(_trace(player, direction, RANGE, hits, Shop.pierce(weapon.id)))
	if not is_host():
		# Predict the cost now; the host's own count arrives shortly after.
		state.try_fire(local_id())
	_receive_shot.rpc_id(1, player.command.yaw, player.command.pitch, hits)
	_show_shot(local_id(), ends)


func swing() -> void:
	var player := local_player()
	if player.state().cooldown > 0.0 or not state.can_act(local_id()):
		return
	var hits := []
	_trace(player, -player.command.aim_basis().z, MELEE_RANGE, hits)
	player.strike()
	swung.emit()
	if not is_host():
		state.try_melee(local_id())
	_receive_swing.rpc_id(1, player.command.yaw, player.command.pitch, hits)


## Appends [zombie id, headshot] to hits, nearest first, and returns where the ray stopped.
## It goes through all but the last of as many zombies as pierce says.
func _trace(player: Player, direction: Vector3, reach: float, hits: Array, pierce := 1) -> Vector3:
	var from := player.eye_position()
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * reach, Layers.WORLD | Layers.FLOORS | Layers.ZOMBIES)
	var passed: Array[RID] = []
	while true:
		var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			break
		if not hit.collider is Zombie:
			return hit.position
		var zombie: Zombie = hit.collider
		hits.append([zombie.zombie_id, zombie.is_head(hit.position)])
		passed.append(hit.rid)
		if passed.size() >= pierce:
			return hit.position
		query.exclude = passed
	return query.to


@rpc("any_peer", "call_local", "reliable")
func _receive_shot(yaw: float, pitch: float, hits: Array) -> void:
	var id := _sender()
	if not is_host() or not state.can_act(id):
		return
	var gun: StringName = state.players[id].weapon().id
	var stats: Dictionary = Shop.WEAPONS[gun]
	if not state.try_fire(id):
		return
	var pierce := Shop.pierce(gun)
	var damage: float = stats.damage
	var struck: Array[Zombie] = []
	for hit: Variant in hits.slice(0, stats.pellets * pierce):
		var zombie := _fair_target(id, yaw, pitch, hit, RANGE)
		# Pellets may share a target, but one bullet cannot go through the same one twice.
		if zombie == null or (pierce > 1 and zombie in struck):
			continue
		struck.append(zombie)
		var headshot: bool = hit[1]
		_damage_zombie(id, zombie, damage * (HEADSHOT_MULTIPLIER if headshot else 1.0), headshot, false)
		if pierce > 1:
			damage *= PIERCED
	for peer in _ready_peers:
		if peer != id:
			_show_remote_shot.rpc_id(peer, id)


@rpc("any_peer", "call_local", "reliable")
func _receive_swing(yaw: float, pitch: float, hits: Array) -> void:
	var id := _sender()
	if not is_host() or not state.try_melee(id):
		return
	for hit: Variant in hits.slice(0, 1):
		var zombie := _fair_target(id, yaw, pitch, hit, MELEE_RANGE + 1.0)
		if zombie != null:
			_damage_zombie(id, zombie, state.melee_damage(), false, true)
	for peer in _ready_peers:
		if peer != id:
			_show_remote_swing.rpc_id(peer, id)


## The zombie a peer claims to have hit, or null if the claim is not believable.
func _fair_target(id: int, yaw: float, pitch: float, hit: Variant, reach: float) -> Zombie:
	if not (hit is Array and hit.size() == 2 and hit[0] is int and hit[1] is bool and is_finite(yaw) and is_finite(pitch)):
		return null
	var zombie: Zombie = zombies.get(hit[0])
	if zombie == null:
		return null
	var from := players[id].eye_position()
	var middle := zombie.global_position + Vector3.UP
	var along := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD
	var distance := (middle - from).dot(along)
	if distance < -0.5 or distance > reach + HIT_TOLERANCE:
		return null
	# Spread widens the allowance with distance.
	var miss := (from + along * distance).distance_to(middle)
	return zombie if miss < HIT_TOLERANCE + distance * 0.3 else null


# --- Requests from any peer to the host ---

func send_command(command: PlayerCommand) -> void:
	# The host's own player already shares this command object.
	if not is_host():
		_receive_command.rpc_id(1, command.sequence, command.move, command.yaw, command.pitch, command.sprint, command.crouch)


## kind: reload, slot, repair, revive, cancel, door or station.
func request(kind: StringName, target: int = 0) -> void:
	_receive_request.rpc_id(1, kind, target)


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else local_id()


@rpc("any_peer", "call_remote", "reliable")
func _receive_ready(fingerprint: String) -> void:
	if not is_host():
		return
	if fingerprint != layout.fingerprint():
		push_error("Peer %d built a different map" % _sender())
		multiplayer.multiplayer_peer.disconnect_peer(_sender())
		return
	_ready_peers[_sender()] = true


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _receive_command(sequence: int, move: Vector2, yaw: float, pitch: float, sprint: bool, crouch: bool) -> void:
	if is_host() and players.has(_sender()):
		var command := players[_sender()].command
		command.sequence = sequence
		command.set_from(move, yaw, pitch, sprint, crouch)


@rpc("any_peer", "call_local", "reliable")
func _receive_request(kind: StringName, target: int) -> void:
	if not is_host():
		return
	var id := _sender()
	match kind:
		&"reload":
			state.start_reload(id)
		&"slot":
			state.select_slot(id, target)
		&"repair", &"revive":
			state.start_action(id, kind, target)
		&"cancel":
			state.cancel_action(id)
		&"door":
			state.buy_door(id, target)
		&"station":
			state.use_station(id, target)


# --- Updates from the host to other peers ---

func _send_snapshot() -> void:
	if _ready_peers.size() < 2:
		return
	var bodies := []
	for id in players:
		var player := players[id]
		bodies.append([id, player.global_position, player.command.yaw, player.command.pitch, player.command.sequence, player.is_running(), player.is_crouching()])
	var horde := PackedFloat32Array()
	for id in zombies:
		var zombie := zombies[id]
		horde.append_array([id, zombie.global_position.x, zombie.global_position.y, zombie.global_position.z, zombie.rotation.y, zombie.swing])
	for peer in _ready_peers:
		if peer != 1:
			_receive_snapshot.rpc_id(peer, bodies, horde)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _receive_snapshot(bodies: Array, horde: PackedFloat32Array) -> void:
	for body: Array in bodies:
		if players.has(body[0]):
			players[body[0]].apply_host_position(body[1], body[2], body[3], body[4], body[5], body[6])
	for i in range(0, horde.size(), 6):
		var zombie: Zombie = zombies.get(int(horde[i]))
		if zombie != null:
			zombie.set_remote(Vector3(horde[i + 1], horde[i + 2], horde[i + 3]), horde[i + 4], horde[i + 5])


@rpc("authority", "call_local", "reliable")
func _add_zombie(id: int, at: Vector3) -> void:
	_next_zombie_id = id + 1
	var zombie := Zombie.new()
	zombie.setup(self, id)
	zombies[id] = zombie
	add_child(zombie)
	_rise_zombie(id, at)


@rpc("authority", "call_local", "reliable")
func _rise_zombie(id: int, at: Vector3) -> void:
	var zombie: Zombie = zombies.get(id)
	if zombie == null:
		return
	var nearest := Vector3.INF
	for window in layout.windows:
		var center := MapLayout.edge_center(window.edge)
		if at.distance_squared_to(center) < at.distance_squared_to(nearest):
			nearest = center
	zombie.rise_from(at, nearest)
	add_child(Burrow.create(at, builder.soil(), Zombie.RISE_TIME))
	zombie_rose.emit(at)


@rpc("authority", "call_local", "reliable")
func _kill_zombie(id: int, headshot := false) -> void:
	var zombie: Zombie = zombies.get(id)
	if zombie == null:
		return
	zombies.erase(id)
	var from := zombie.global_transform
	var is_buried := zombie.is_buried()
	var past := window_offset(zombie.frame, from.origin).x if zombie.frame != -1 else -1.0
	# On the way up to a window it falls back down the slope.
	var is_on_ramp := from.origin.y > 0.0 and past <= 0.0 and ramp_at(from.origin) != -1
	zombie_killed.emit(from.origin)
	var body := zombie.release_body()
	zombie.queue_free()
	add_child(body)
	body.global_transform = from
	body.reset_physics_interpolation()
	if headshot:
		body.split_head()
	var tween := body.create_tween()
	if is_buried:
		# Slumps back into its hole.
		tween.tween_property(body, ^"position:y", -Figure.GRAVE, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(body.queue_free)
		return
	# One already half through a window tumbles in on its face, not back through the wall.
	tween.tween_property(body, ^"rotation:x", -1.5 if past > 0.0 else (2.1 if is_on_ramp else 1.5), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# Rests on its back instead of halfway into the floor.
	tween.parallel().tween_property(body, ^"position:y", from.origin.y + 0.12, 0.35)
	tween.parallel().tween_method(body.go_limp, 0.0, 1.0, 0.45)
	tween.tween_interval(1.2)
	tween.tween_property(body, ^"position:y", from.origin.y - 0.6, 0.5)
	tween.tween_callback(body.queue_free)


@rpc("authority", "call_remote", "reliable")
func _sync_round(phase: GameState.Phase, number: int, time_left: float, zombies_left: int) -> void:
	state.apply_round(phase, number, time_left, zombies_left)


@rpc("authority", "call_remote", "reliable")
func _sync_player(id: int, data: Dictionary) -> void:
	if id == local_id() and state.players.has(id):
		_keep_predicted_ammo(data)
	state.apply_player(id, data)


## The host's count lags behind shots still on their way to it. Without this the
## ammo counter would jump back up during automatic fire.
func _keep_predicted_ammo(data: Dictionary) -> void:
	var mine := state.players[local_id()]
	var theirs: Dictionary = data.weapons[data.slot]
	if data.slot == mine.slot and mine.cooldown > 0.0 and theirs.id == mine.weapon().id and theirs.reserve == mine.weapon().reserve:
		theirs.mag = mini(theirs.mag, mine.weapon().mag)


@rpc("authority", "call_remote", "reliable")
func _sync_player_left(id: int) -> void:
	state.remove_player(id)


@rpc("authority", "call_remote", "reliable")
func _sync_window(id: int, boards: int) -> void:
	state.apply_window(id, boards)


@rpc("authority", "call_remote", "reliable")
func _sync_door(id: int) -> void:
	state.apply_door(id)


@rpc("authority", "call_remote", "reliable")
func _sync_box(data: Dictionary) -> void:
	state.apply_box(data)


@rpc("authority", "call_local", "reliable")
func _show_notice(text: String) -> void:
	notice_shown.emit(text)


@rpc("authority", "call_local", "reliable")
func _show_hit(killed: bool, headshot: bool) -> void:
	hit_shown.emit(killed, headshot)


@rpc("authority", "call_local", "unreliable")
func _show_remote_shot(id: int) -> void:
	_show_shot(id, PackedVector3Array())


@rpc("authority", "call_local", "unreliable")
func _show_remote_swing(id: int) -> void:
	if players.has(id):
		players[id].strike()


func _show_shot(id: int, ends: PackedVector3Array) -> void:
	if not players.has(id):
		return
	var player := players[id]
	player.show_shot()
	shot_fired.emit(id)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.8, 0.4)
	flash.light_energy = 3.0
	flash.omni_range = 7.0
	flash.position = player.muzzle_position()
	add_child(flash)
	_expire(flash, 0.05)
	for end in ends:
		_expire(Shapes.box(self, Vector3.ONE * 0.06, end, Color(0.9, 0.75, 0.45)), GunRange.MARK_TIME if is_practice() else 0.2)


func _expire(node: Node, seconds: float) -> void:
	var tween := node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)
