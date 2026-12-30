extends Node
## Dev tool: renders the main moments of the game to res://screenshots/.
## Run: godot --audio-driver Dummy --path . res://tools/screenshots.tscn
## That shows today's map. Add "-- hospital" or another theme for only pictures of
## that theme, or "-- hospital 2" for its palette 2. "-- silo" and other
## plots work like themes.

const BOARD := "user://test_screenshots.json"
const SETTINGS := "user://test_screenshots.cfg"

var _main: Main


## Runs out of sight, without taking the keyboard or mouse from whoever is at the computer.
func _process(_delta: float) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	get_window().unfocusable = true
	get_window().position = Vector2i(-8000, -8000)
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	if FileAccess.file_exists(BOARD):
		DirAccess.remove_absolute(BOARD)
	# The player's own settings must not change the pictures.
	Settings.path = SETTINGS
	_main = Main.new()
	_main.leaderboard = Leaderboard.new(BOARD)
	_main._bot = true
	_main.port = 47195
	add_child(_main)
	_main.menu.set_player_name("Tester")
	var wanted := OS.get_cmdline_user_args()
	if not wanted.is_empty():
		_main._names = {1: "Tester"}
		_main.start_run(false, _seed_for(wanted[0], int(wanted[1]) if wanted.size() > 1 else -1))
		await _shoot_map("%s_" % "_".join(wanted))
		_main.leave()
		await get_tree().create_timer(0.3).timeout
		get_tree().quit()
		return
	# The map behind the menu takes a moment to appear.
	await get_tree().create_timer(2.5).timeout
	await _shoot("1_menu")
	for page: Menu.Page in [Menu.Page.SOLO, Menu.Page.COOP, Menu.Page.JOIN]:
		_main.menu.go(page)
		await get_tree().create_timer(MenuBackdrop.GLIDE).timeout
		await _shoot("1_%s" % (Menu.Page.keys()[page] as String).to_lower())
	_main.menu.go(Menu.Page.SETTINGS)
	ViewSettings.show_fps = true
	await _shoot("1_settings")
	var settings := _main.menu._pages[Menu.Page.SETTINGS].get_child(0) as SettingsList
	settings.current_tab = 1
	await _shoot("1_crosshair")
	settings.current_tab = 2
	await _shoot("1_controls")
	settings.current_tab = 0
	ViewSettings.show_fps = false
	_main.menu.go(Menu.Page.HOME)
	_main.menu.picker.choose_custom("barn dance")
	_main.host()
	await _shoot("1_lobby")
	_main.leave()
	_main.menu.picker._daily.button_pressed = true
	_main._start_alone()
	var game := _main.game
	var player := game.local_player()
	player.bot = null
	var window_id := range(game.layout.windows.size()).filter(func(i: int) -> bool:
		return game.layout.windows[i].room == game.layout.start_room)[0] as int
	var window := game.layout.windows[window_id]
	_stand(player, window.inside - (window.outside - window.inside) * 2, MapLayout.edge_center(window.edge) + Vector3.UP * 1.3)
	await _shoot("2_start_room")
	for shape in Crosshair.TITLES.size():
		Crosshair.style = {shape = shape, color = Color.GREEN, size = 12.0, thickness = 2.0, gap = 5.0, outline = true}
		player.get_tree().call_group(Crosshair.GROUP, &"queue_redraw")
		await _shoot("2_crosshair_%d" % shape)
	Crosshair.style = Crosshair.DEFAULTS.duplicate()
	player.get_tree().call_group(Crosshair.GROUP, &"queue_redraw")
	for fov: float in [ViewSettings.MIN_FOV, ViewSettings.MAX_FOV]:
		player.camera.fov = fov
		await _shoot("2_fov_%d" % fov)
	player.camera.fov = ViewSettings.FOV
	_main._set_paused(true)
	await _shoot("2_paused")
	_main.panel.show_view(RunPanel.View.SETTINGS)
	_main.panel._settings.current_tab = 1
	await _shoot("2_paused_crosshair")
	_main.panel._settings.current_tab = 2
	await _shoot("2_paused_controls")
	_main._set_paused(false)
	game.state.time_left = 0.01
	await get_tree().create_timer(0.2).timeout
	game._to_spawn = 0
	game.state.windows[window_id] = 2
	game.state.window_changed.emit(window_id)
	for i in 3:
		game.spawn_zombie(window_id)
	await get_tree().create_timer(2.2 + Zombie.RISE_TIME).timeout
	await _shoot("3_window_attack")
	for id in game.zombies.keys():
		game._kill_zombie.rpc(id)
	var door := game.layout.doors[0]
	var side := 0 if door.rooms[0] == game.layout.start_room else 1
	_stand(player, door.cells[side], MapLayout.edge_center(door.edge) + Vector3.UP * 1.2)
	await _shoot("4_door")
	for i in game.layout.doors.size():
		game.state.doors_open[i] = true
		game.state.door_opened.emit(i)
	for i in game.layout.stations.size():
		var station := game.layout.stations[i]
		if station.kind == &"box" or station.item in Shop.WALL_GUNS[&"middle"]:
			_stand(player, station.cell - station.wall_dir, MapLayout.cell_center(station.cell) + Vector3.UP * 1.3)
			await _shoot("5_%s" % station.kind)
	var yard := game.layout.rooms[0]
	var ahead := Vector3(game.layout.front.x, 0, game.layout.front.y)
	var yard_middle := Vector3(yard.get_center().x + 0.5, 0, yard.get_center().y + 0.5) * MapLayout.CELL
	for facing: float in [1.0, -1.0]:
		# From the first clear floor, working inwards from the edge of the yard.
		var at := yard_middle + ahead * facing * 5.0
		while game.layout.blocked_cells().has(MapLayout.world_to_cell(at)):
			at += Vector3(ahead.z, 0, ahead.x) * MapLayout.CELL
		player.teleport(at)
		player.command.look_along(-ahead * facing + Vector3.UP * 0.05)
		await _shoot("6_yard" if facing > 0 else "6_front")
	var overhead := Camera3D.new()
	add_child(overhead)
	var middle := Vector3(game.layout.size.x, 0, game.layout.size.y) * MapLayout.CELL / 2
	overhead.look_at_from_position(middle + ahead * 34 + Vector3.UP * 26, middle)
	overhead.make_current()
	await _shoot("6_outside")
	game.builder.ceiling.visible = false
	overhead.look_at_from_position(middle + Vector3(0, 44, 10), middle)
	for i in game.layout.windows.size():
		game.spawn_zombie(i)
	await get_tree().create_timer(Zombie.RISE_TIME).timeout
	await _shoot("6_overhead")
	game.state.damage_player(1, 9999)
	await _shoot("7_results")
	_main.leave()
	await get_tree().create_timer(0.3).timeout
	DirAccess.remove_absolute(BOARD)
	get_tree().quit()


## The first seed whose map has this theme, and this palette unless it is -1.
func _seed_for(theme: String, look: int) -> int:
	assert(StringName(theme) in MapGenerator.THEMES + FarmPlan.PLOTS + HospitalPlan.PLOTS + StationPlan.PLOTS)
	var map_seed := 0
	while true:
		var layout := MapGenerator.generate(map_seed)
		if theme in [layout.theme, layout.plot] and (look == -1 or layout.look == look):
			break
		map_seed += 1
	print("%s: seed %d" % [theme, map_seed])
	return map_seed


## Every room from its corner at eye level, then the whole place from outside.
func _shoot_map(prefix: String) -> void:
	var game := _main.game
	var player := game.local_player()
	player.bot = null
	for i in game.layout.rooms.size():
		var room := game.layout.rooms[i]
		var blocked := game.layout.blocked_cells()
		var corners := [room.position, room.end - Vector2i.ONE, Vector2i(room.end.x - 1, room.position.y), Vector2i(room.position.x, room.end.y - 1)]
		# Furniture may fill every corner.
		for n in room.get_area():
			corners.append(room.position + Vector2i(n % room.size.x, n / room.size.x))
		corners = corners.filter(func(cell: Vector2i) -> bool: return not blocked.has(cell) and not game.layout.is_stair(cell))
		var at := MapLayout.cell_center(corners[0])
		player.teleport(at)
		player.command.look_along(MapLayout.rect_center(room) - at + Vector3.DOWN * 0.4)
		await _shoot("%s%d_%s" % [prefix, i, game.layout.kinds[i]])
	for i in game.layout.stairs.size():
		var flight := game.layout.stairs[i]
		_stand(player, flight.foot, game.layout.stand_point(flight.cells[-1]))
		await _shoot("%sstairs_%d_shut" % [prefix, i])
	for i in game.layout.doors.size():
		game.state.doors_open[i] = true
		game.state.door_opened.emit(i)
	for i in game.layout.stairs.size():
		var flight := game.layout.stairs[i]
		_stand(player, flight.foot, game.layout.stand_point(flight.cells[-1]) + Vector3.UP)
		await _shoot("%sstairs_%d_up" % [prefix, i])
		_stand(player, flight.landing, game.layout.stand_point(flight.cells[0]) + Vector3.UP)
		await _shoot("%sstairs_%d_down" % [prefix, i])
	var overhead := Camera3D.new()
	add_child(overhead)
	var centre := Vector3(game.layout.size.x, 0, game.layout.size.y) * MapLayout.CELL / 2
	var ahead := Vector3(game.layout.front.x, 0, game.layout.front.y)
	overhead.make_current()
	var yard := (MapLayout.cell_center(game.layout.rooms[0].position) + MapLayout.cell_center(game.layout.rooms[0].end - Vector2i.ONE)) / 2
	overhead.look_at_from_position(yard + ahead * 9 + Vector3(ahead.z, 0, ahead.x) * 6 + Vector3.UP * 8, yard)
	await _shoot(prefix + "yard")
	overhead.look_at_from_position(centre + ahead * 34 + Vector3.UP * 26, centre)
	await _shoot(prefix + "outside")
	game.builder.ceiling.visible = false
	overhead.look_at_from_position(centre + Vector3(0, 44, 10), centre)
	await _shoot(prefix + "overhead")


func _stand(player: Player, cell: Vector2i, look: Vector3) -> void:
	player.teleport(MapLayout.cell_center(cell))
	player.command.look_along(look - player.eye_position())


func _shoot(shot_name: String) -> void:
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/%s.png" % shot_name)
