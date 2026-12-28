extends Node
## Dev tool: renders the main moments of the game to res://screenshots/.
## Run: godot --audio-driver Dummy --path . res://tools/screenshots.tscn

const BOARD := "user://test_screenshots.json"

var _main: Main


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	if FileAccess.file_exists(BOARD):
		DirAccess.remove_absolute(BOARD)
	_main = Main.new()
	_main.leaderboard = Leaderboard.new(BOARD)
	_main._bot = true
	add_child(_main)
	_main.menu.set_player_name("Tester")
	await _shoot("1_menu")
	_main._start_alone(true)
	var game := _main.game
	var player := game.local_player()
	player.bot = null
	var window := game.layout.windows[0]
	_stand(player, window.inside - (window.outside - window.inside) * 2, MapLayout.edge_center(window.edge) + Vector3.UP * 1.3)
	await _shoot("2_start_room")
	_main._set_paused(true)
	await _shoot("2_paused")
	_main._set_paused(false)
	game.state.time_left = 0.01
	await get_tree().create_timer(0.2).timeout
	game._to_spawn = 0
	game.state.windows[0] = 2
	game.state.window_changed.emit(0)
	for i in 3:
		game.spawn_zombie(0)
	await get_tree().create_timer(2.2).timeout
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
		if station.kind == &"box" or station.item == &"smg":
			_stand(player, station.cell - station.wall_dir, MapLayout.cell_center(station.cell) + Vector3.UP * 1.3)
			await _shoot("5_%s" % station.kind)
	game.builder.ceiling.visible = false
	var overhead := Camera3D.new()
	add_child(overhead)
	var middle := Vector3(game.layout.size.x, 0, game.layout.size.y) * MapLayout.CELL / 2
	overhead.look_at_from_position(middle + Vector3(0, 44, 10), middle)
	overhead.make_current()
	for i in game.layout.windows.size():
		game.spawn_zombie(i)
	await _shoot("6_overhead")
	game.state.damage_player(1, 9999)
	await _shoot("7_results")
	_main.leave()
	await get_tree().create_timer(0.3).timeout
	DirAccess.remove_absolute(BOARD)
	get_tree().quit()


func _stand(player: Player, cell: Vector2i, look: Vector3) -> void:
	player.teleport(MapLayout.cell_center(cell))
	player.command.look_along(look - player.eye_position())


func _shoot(shot_name: String) -> void:
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/%s.png" % shot_name)
