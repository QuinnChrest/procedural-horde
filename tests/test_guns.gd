extends GutTest
## The gun models, and the range where they can all be tried.

const BOARD := "user://test_guns_board.json"
const SETTINGS := "user://test_guns_settings.cfg"

var main: Main
var _real_settings := ""


func before_each() -> void:
	_real_settings = Settings.path
	Settings.path = SETTINGS
	_remove_files()
	main = Main.new()
	main.leaderboard = Leaderboard.new(BOARD)
	add_child(main)


func after_each() -> void:
	main.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Settings.path = _real_settings
	_remove_files()


func _remove_files() -> void:
	for path: String in [BOARD, SETTINGS]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func test_every_weapon_has_its_own_model() -> void:
	assert_eq(GunDesigns.HANDLING.keys(), Shop.WEAPONS.keys())
	var sizes := {}
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		add_child_autofree(gun)
		var box := gun.bounds()
		sizes[box.size.snappedf(0.001)] = id
		assert_between(box.size.z, 0.2, 1.3, "%s length" % id)
		assert_almost_eq(gun.muzzle.z, box.position.z, 0.02, "%s: the muzzle is the front end" % id)
		assert_true(box.grow(0.03).has_point(Vector3.ZERO), "%s: the grip is at zero" % id)
		for motion: String in ["cycle", "spin", "reload"]:
			if gun.handling.has(motion):
				assert_has(gun.parts, gun.handling[motion].part, "%s %s" % [id, motion])
	assert_eq(sizes.size(), Shop.WEAPONS.size())


func test_moving_parts_come_back_to_rest() -> void:
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		add_child_autofree(gun)
		gun.set_process(false)
		gun._process(0.0)
		var rest := gun.parts.values().map(func(part: Node3D) -> Transform3D: return part.transform)
		gun.fire()
		gun._process(gun.handling.cycle.get("wait", 0.0) + gun.handling.cycle.time / 2)
		assert_true(gun._flash.visible, "%s flashes" % id)
		gun._process(1.0)
		var moved: Node3D = gun.parts[gun.handling.cycle.part]
		assert_ne(moved.transform, rest[gun.parts.values().find(moved)], "%s cycles" % id)
		gun.reloading = 0.45
		gun._process(1.0)
		gun.reloading = -1.0
		gun._process(1.0)
		assert_false(gun._flash.visible)
		for i in rest.size():
			assert_true(gun.parts.values()[i].transform.is_equal_approx(rest[i]), "%s %s" % [id, gun.parts.keys()[i]])


func test_the_carbine_lever_drops_away_from_the_stock() -> void:
	var gun := GunModel.create(&"carbine")
	add_child_autofree(gun)
	gun.set_process(false)
	var lever := gun.parts[&"lever"]
	var lowest := func() -> float: return (lever.transform * lever.mesh.get_aabb()).position.y
	var rest: float = lowest.call()
	gun._since_shot = gun.handling.cycle.wait + gun.handling.cycle.time / 2
	gun._process(0.0)
	assert_lt(lowest.call(), rest - 0.05)


func test_range_never_starts_a_round_or_saves_anything() -> void:
	main.start_range()
	main.game.state.tick(1000.0)
	await wait_physics_frames(30)
	assert_eq(main.game.state.round_number, 0)
	assert_eq(main.game.zombies.size(), 0)
	assert_eq(main.game.state.players[1].hp, 100.0)
	main.leave()
	assert_eq(main.leaderboard.top(Leaderboard.Board.ROUND, Daily.today()).size(), 0)


func test_every_gun_can_be_picked_up_fired_and_reloaded() -> void:
	main.start_range()
	var game := main.game
	var player := game.local_player()
	var rules := game.state.players[1]
	var heard: Array[StringName] = []
	(game.get_node("Sounds") as MatchSounds).played.connect(func(sound: StringName, _at: Vector3) -> void: heard.append(sound))
	assert_eq(game.layout.stations.map(func(s: Dictionary) -> StringName: return s.item), Shop.WEAPONS.keys())
	for station in game.layout.stations:
		player.teleport(MapLayout.cell_center(station.cell) + Vector3(0, 0, 1.4))
		player.command.look_along(MapLayout.cell_center(station.cell) + Vector3.UP * 1.35 - player.eye_position())
		await wait_physics_frames(3)
		player.press_use()
		assert_eq(rules.weapon().id, station.item)
		await wait_process_frames(2)
		assert_eq(player._gun.id, station.item)
		var stats: Dictionary = Shop.WEAPONS[station.item]
		rules.cooldown = 0.0
		rules.weapon().reserve = 0
		heard.clear()
		game.pull_trigger(true)
		assert_eq(rules.weapon().mag, stats.mag - 1)
		game.request(&"reload")
		await wait_until(func() -> bool: return rules.action.is_empty(), stats.reload + 1.0)
		assert_eq(rules.weapon().mag, stats.mag, "%s reloads with nothing in reserve" % station.item)
		assert_has(heard, StringName("shot_%s" % station.item))
		assert_has(heard, &"reload_end")
	assert_eq(rules.points, PlayerState.START_POINTS, "guns are free")


func test_picking_up_a_gun_you_own_puts_it_in_your_hands() -> void:
	main.start_range()
	var state := main.game.state
	var stations := state.layout.stations
	for item: StringName in [&"rifle", &"pistol"]:
		var id := stations.find_custom(func(s: Dictionary) -> bool: return s.item == item)
		state.players[1].position = MapLayout.cell_center(stations[id].cell)
		state.use_station(1, id)
		assert_eq(state.players[1].weapon().id, item)
	assert_eq(state.players[1].weapons.size(), 2)
