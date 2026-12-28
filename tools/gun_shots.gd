extends Node
## Dev tool: renders every gun from both sides and at an angle to
## res://screenshots/, one sheet per view, then each in the hands on the gun range.
## Run: godot --audio-driver Dummy --path . res://tools/gun_shots.tscn

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	await _sheets()
	await _in_hand()
	await _on_the_farm()
	get_tree().quit()


func _sheets() -> void:
	var stage := Node3D.new()
	add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = GunRange.daylight()
	stage.add_child(world)
	stage.add_child(GunRange.sun())
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.0
	camera.position = Vector3(0, 0, 5)
	stage.add_child(camera)
	var guns: Array[GunModel] = []
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		var place := guns.size()
		stage.add_child(gun)
		gun.set_meta(&"spot", Vector3(-0.85 + place % 2 * 1.7, 0.75 - place / 2 * 0.5, 0))
		guns.append(gun)
	for view: Array in [["right", Vector3(0, -PI / 2, 0)], ["left", Vector3(0, PI / 2, 0)], ["angle", Vector3(0.45, -2.2, 0)], ["back", Vector3(0.35, -0.6, 0)]]:
		for gun in guns:
			var turned := Basis.from_euler(Vector3(view[1].x, 0, 0)) * Basis.from_euler(Vector3(0, view[1].y, 0))
			gun.transform = Transform3D(turned, gun.get_meta(&"spot") - turned * gun.bounds().get_center())
		await _shoot("guns_%s" % view[0])
	# Halfway through the stroke of whatever moves on each shot.
	for gun in guns:
		var turned := Basis.from_euler(Vector3(0, -PI / 2, 0))
		gun.transform = Transform3D(turned, gun.get_meta(&"spot") - turned * gun.bounds().get_center())
		gun.set_process(false)
		gun._since_shot = gun.handling.cycle.get("wait", 0.0) + gun.handling.cycle.time / 2
		gun._process(0.0)
	await _shoot("guns_cycling")
	stage.queue_free()


func _in_hand() -> void:
	var game := GameMatch.new()
	game.setup({seed = 0, date = "2027-01-01", daily = false, practice = true, names = {1: "Tester"}})
	add_child(game)
	var player := game.local_player()
	var player_state := game.state.players[1]
	await _shoot("range")
	player.teleport(player.global_position + Vector3(0, 0, -7.0))
	for id: StringName in Shop.WEAPONS:
		player_state.weapons = [Shop.new_weapon(id)]
		player_state.action = {}
		await _shoot("held_%s" % id)
		await get_tree().process_frame
		await get_tree().process_frame
		game.pull_trigger(true)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screenshots/fire_%s.png" % id)
		await get_tree().create_timer(0.9).timeout
		player_state.weapon().mag = 0
		game.state.start_reload(1)
		await get_tree().create_timer(Shop.WEAPONS[id].reload * 0.4).timeout
		await _shoot("reload_%s" % id, 0.01)
	game.free()


## Where guns show up in a real run: on a wall, over the coffin, held close to a
## wall in the dark, and carried by a teammate.
func _on_the_farm() -> void:
	var game := GameMatch.new()
	# The second player never connects, so the first round waits for them.
	game.setup({seed = 0, date = "2027-01-01", daily = false, names = {1: "Tester", 2: "Friend"}})
	add_child(game)
	var player := game.local_player()
	game.state.players[1].weapons = [Shop.new_weapon(&"rifle")]
	for station in game.layout.stations:
		var center := MapLayout.cell_center(station.cell)
		if station.kind == &"box":
			game.state.box = {phase = GameState.Box.OFFERING, owner = 1, weapon = &"scatter", time = 10.0}
			game.state.box_changed.emit()
		if station.kind == &"box" or station.item in [&"smg", &"shotgun"]:
			player.teleport(MapLayout.cell_center(station.cell - station.wall_dir))
			player.command.look_along(center + Vector3.UP * 1.3 - player.eye_position())
			await _shoot("farm_%s" % (station.item if station.kind == &"weapon" else station.kind))
		if station.item == &"shotgun":
			player.teleport(center + Vector3(station.wall_dir.x, 0, station.wall_dir.y) * 0.3)
			await _shoot("farm_close")
	var friend := game.players[2]
	game.state.players[2].weapons = [Shop.new_weapon(&"lmg")]
	player.teleport(MapLayout.cell_center(game.layout.spawn_cell))
	friend.teleport(player.global_position + Vector3(0.3, 0, -2.0))
	friend.command.set_from(Vector2.ZERO, -PI / 2, 0.0, false)
	player.command.look_along(Vector3(0.1, -0.15, -1))
	await _shoot("farm_friend")
	game.free()


func _shoot(shot_name: String, wait := 0.4) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/%s.png" % shot_name)
