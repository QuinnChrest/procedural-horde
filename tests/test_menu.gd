extends GutTest
## The menu's pages, the map behind it, and the display mode.

const BOARD := "user://test_menu_board.json"
const SETTINGS := "user://test_menu_settings.cfg"
const PORT := 47197

var main: Main
var _real_settings := ""


func before_each() -> void:
	_real_settings = Settings.path
	Settings.path = SETTINGS
	_clean()
	main = Main.new()
	main.leaderboard = Leaderboard.new(BOARD)
	main._bot = true
	main.port = PORT
	add_child(main)


func after_each() -> void:
	main.leave()
	main.free()
	Settings.path = _real_settings
	DisplayMode.mode = DisplayMode.Mode.WINDOWED
	_clean()


func _clean() -> void:
	for path: String in [BOARD, SETTINGS]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _press_escape() -> void:
	for is_down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = is_down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func test_escape_goes_back_a_page_but_never_out_of_the_lobby() -> void:
	main.menu.go(Menu.Page.JOIN)
	_press_escape()
	assert_eq(main.menu.page, Menu.Page.COOP)
	_press_escape()
	assert_eq(main.menu.page, Menu.Page.HOME)
	_press_escape()
	assert_eq(main.menu.page, Menu.Page.HOME)
	main.host()
	_press_escape()
	assert_eq(main.menu.page, Menu.Page.LOBBY)


func test_escape_in_a_run_leaves_the_hidden_menu_alone() -> void:
	main.menu.go(Menu.Page.SOLO)
	main._start_alone()
	_press_escape()
	assert_eq(main.menu.page, Menu.Page.SOLO)
	assert_true(main.panel.visible)


func test_escape_while_choosing_a_key_stays_in_the_settings() -> void:
	main.menu.go(Menu.Page.SETTINGS)
	var list := main.menu._pages[Menu.Page.SETTINGS].get_child(0) as SettingsList
	list.current_tab = 2
	var binds := list.find_children("*", "KeyBinds", true, false)[0] as KeyBinds
	binds._buttons[&"use"][0].pressed.emit()
	_press_escape()
	assert_eq(main.menu.page, Menu.Page.SETTINGS)
	Controls.reset()


func test_something_is_always_chosen_for_the_keyboard() -> void:
	for page: Menu.Page in Menu.Page.values():
		main.menu.go(page)
		var chosen := get_viewport().gui_get_focus_owner()
		assert_not_null(chosen, str(page))
		assert_true(chosen != null and main.menu._pages[page].is_ancestor_of(chosen), str(page))


func test_a_failed_join_returns_to_the_address() -> void:
	main.menu.go(Menu.Page.JOIN)
	main.join("")
	assert_eq(main.menu.page, Menu.Page.JOIN)
	assert_true(main.menu._message.visible)
	main.join("127.0.0.1")
	assert_eq(main.menu.page, Menu.Page.LOBBY)
	assert_false(main.menu.picker.visible)
	main.leave("Could not reach that address.")
	assert_eq(main.menu.page, Menu.Page.JOIN)
	assert_string_contains(main.menu._message.text, "Could not reach")
	main.leave()
	assert_eq(main.menu.page, Menu.Page.HOME)
	assert_false(main.menu._message.visible)


func test_the_map_behind_the_menu_is_gone_before_a_run() -> void:
	for theme in MapGenerator.THEMES:
		main.set_backdrop(MapGenerator.generate(Seeds.with_theme(5, theme)))
		assert_eq(main.backdrop.walkers.size(), MenuBackdrop.WALKERS)
		assert_eq(main.find_children("*", "WorldEnvironment", true, false).size(), 1)
		await wait_physics_frames(3)
		if theme == &"station":
			main.start_range()
		else:
			main._start_alone()
		assert_null(main.backdrop)
		assert_eq(main.find_children("*", "WorldEnvironment", true, false).size(), 1, "only the run's own")
		assert_eq(main.find_children("*", "MenuBackdrop", true, false).size(), 0)
		main.leave()


func test_zombies_behind_the_menu_stay_on_open_ground() -> void:
	for theme in MapGenerator.THEMES:
		main.set_backdrop(MapGenerator.generate(Seeds.with_theme(9, theme)))
		var scene := main.backdrop
		scene.set_process(false)
		var began: Array = scene.walkers.map(func(figure: Figure) -> Vector3: return figure.position)
		var strayed := 0
		for i in 1800:
			scene._process(1.0 / 60)
			for figure in scene.walkers:
				if MapLayout.world_to_cell(figure.position) not in scene._yard:
					strayed += 1
		assert_eq(strayed, 0, theme)
		var moved := range(began.size()).filter(func(i: int) -> bool: return scene.walkers[i].position.distance_to(began[i]) > 0.5)
		assert_gt(moved.size(), 2, "%s: they wander" % theme)


func test_the_camera_never_stands_in_a_building() -> void:
	for map_seed in 150:
		var scene := MenuBackdrop.create(MapGenerator.generate(map_seed))
		scene._step_aside()
		assert_true(scene.has_clear_view(), "seed %d" % map_seed)
		# Never entered the tree, so these are still loose.
		scene.camera.free()
		scene._voice.free()
		scene.free()


func test_the_display_mode_is_kept() -> void:
	assert_eq(DisplayMode.TITLES.size(), DisplayMode.Mode.size())
	var list := main.menu._pages[Menu.Page.SETTINGS].get_child(0) as SettingsList
	list._display.select(DisplayMode.Mode.BORDERLESS)
	list._display.item_selected.emit(DisplayMode.Mode.BORDERLESS)
	DisplayMode.mode = DisplayMode.Mode.WINDOWED
	DisplayMode.apply_saved()
	assert_eq(DisplayMode.mode, DisplayMode.Mode.BORDERLESS)
	for bad: Variant in ["full", 99, -4]:
		Settings.write(DisplayMode.SECTION, DisplayMode.KEY, bad)
		DisplayMode.apply_saved()
		assert_between(int(DisplayMode.mode), 0, 2, str(bad))


func test_the_lobby_shows_everyone_and_the_places_left() -> void:
	main.host()
	assert_true(main.menu._squad.visible)
	assert_eq(main.menu._squad.get_child_count(), Main.MAX_PLAYERS)
	assert_eq(main.menu._squad._people.size(), 1)
	main._names[5] = "Friend"
	main._update_lobby()
	assert_eq(main.menu._squad._people.size(), 2)
	main._on_peer_disconnected(5)
	assert_eq(main.menu._squad._people.size(), 1)
	main.leave()
	assert_false(main.menu._squad.visible)
	main.join("127.0.0.1")
	assert_false(main.menu._squad.visible, "nobody is known while connecting")


func test_addresses_say_how_they_are_reached() -> void:
	for at: String in ["100.64.0.1", "100.127.255.255"]:
		assert_true(Menu.is_vpn(at), at)
	for at: String in ["10.0.0.5", "192.168.1.20", "100.63.0.1", "100.128.0.1"]:
		assert_false(Menu.is_vpn(at), at)


func test_escape_in_the_pause_menu_goes_back_before_it_resumes() -> void:
	main._start_alone()
	main._set_paused(true)
	for view: RunPanel.View in [RunPanel.View.SETTINGS, RunPanel.View.CONFIRM]:
		main.panel.show_view(view)
		_press_escape()
		assert_true(main.panel.visible)
		assert_eq(main.panel.view, RunPanel.View.PAUSE)
	_press_escape()
	assert_false(main.panel.visible)
	assert_false(get_tree().paused)


func test_results_replace_the_pause_menu_and_list_the_squad() -> void:
	main._names = {1: "Me", 5: "Friend"}
	main.start_run(true)
	main._set_paused(true)
	main.panel.show_view(RunPanel.View.CONFIRM)
	main.game.state.tick(100.0)
	main.game.state.players[5].earned = 900
	for id: int in [1, 5]:
		main.game.state.damage_player(id, 9999.0)
	assert_true(main.game.state.is_over())
	await wait_physics_frames(3)
	assert_eq(main.panel.view, RunPanel.View.RESULTS)
	assert_eq(main.panel._squad.get_child_count(), 15)
	assert_eq((main.panel._squad.get_child(5) as Label).text, "Friend", "best first")
	assert_string_contains(main.panel._best.text, "#2 for score")
	assert_string_contains(main.panel._detail.text, "squad")
	assert_false(main.game.hud.visible)


func test_the_credits_name_everyone_in_the_asset_list() -> void:
	var list := FileAccess.get_file_as_string("res://ASSETS.md").get_slice("### Engine", 0)
	var rows := RegEx.create_from_string("(?m)^\\| \\[([^\\]]+)\\]").search_all(list)
	assert_eq(rows.size(), Credits.SOUNDS.size())
	for row in rows:
		assert_string_contains(Credits.text(), row.get_string(1))
	main.menu.go(Menu.Page.LICENCES)
	assert_string_contains(main.menu._licences.text, "Permission is hereby granted")
	assert_string_contains(main.menu._licences.text, "FreeType")


func test_only_the_same_version_may_join() -> void:
	var ours := Main.version()
	assert_ne(ours, "")
	assert_eq(main.refusal(MapGenerator.VERSION, ours), "")
	var reason := main.refusal(MapGenerator.VERSION, "0.0.9")
	assert_string_contains(reason, ours)
	assert_string_contains(reason, "0.0.9")
	assert_ne(main.refusal(MapGenerator.VERSION + 1, ours), "")
	main._start_alone()
	assert_string_contains(main.refusal(MapGenerator.VERSION, ours), "already started")
