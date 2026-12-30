extends Node
## Dev tool: the title screen and the page behind it, in front of every kind of map. Writes a
## sheet for each plot, menu_*.png, to res://screenshots/, with a row for each map.
## Run: godot --audio-driver Dummy --path . res://tools/menu_shots.tscn
## Add "-- silo" or another plot for only that one, and a number for how many maps of each.
## Add "-- screens" for the lobby, credits, pause and results instead, as screen_*.png.
## Add "-- wide" to see one map on a 21:9 screen.

const BOARD := "user://test_menu_shots.json"

var _main: Main


func _ready() -> void:
	get_window().unfocusable = true
	get_window().position = Vector2i(-8000, -8000)
	Settings.path = "user://test_menu_shots.cfg"
	_main = Main.new()
	_main.leaderboard = Leaderboard.new(BOARD)
	_main._bot = true
	add_child(_main)
	_main.menu.set_player_name("Tester")
	var wanted := OS.get_cmdline_user_args()
	var plots: Array = FarmPlan.PLOTS + HospitalPlan.PLOTS + StationPlan.PLOTS
	var count := 1
	for argument in wanted:
		if argument == "wide":
			get_window().size = Vector2i(2100, 900)
			plots = [&"courtyard"]
		elif argument.is_valid_int():
			count = int(argument)
		else:
			plots = [StringName(argument)]
	await get_tree().create_timer(0.5).timeout
	if "screens" in wanted:
		await _shoot_screens()
		get_tree().quit()
		return
	for plot: StringName in plots:
		var map_seed := 0
		var sheet: Image
		for n in count:
			var layout := MapGenerator.generate(map_seed)
			while layout.plot != plot:
				map_seed += 1
				layout = MapGenerator.generate(map_seed)
			map_seed += 1
			var began := Time.get_ticks_msec()
			_main.set_backdrop(layout)
			print("%s: seed %d, built in %d ms" % [plot, layout.map_seed, Time.get_ticks_msec() - began])
			for page: Menu.Page in [Menu.Page.HOME, Menu.Page.SOLO]:
				_main.menu.go(page)
				_main.backdrop._glide.custom_step(MenuBackdrop.GLIDE)
				_main.menu._cover_fade.custom_step(5.0)
				await get_tree().create_timer(0.5).timeout
				await RenderingServer.frame_post_draw
				var shot := get_viewport().get_texture().get_image()
				if sheet == null:
					sheet = Image.create_empty(shot.get_width(), shot.get_height() * count / 2, false, shot.get_format())
				shot.resize(shot.get_width() / 2, shot.get_height() / 2, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(0 if page == Menu.Page.HOME else shot.get_width(), shot.get_height() * n))
		sheet.save_png("res://screenshots/menu_%s.png" % plot)
	get_tree().quit()


func _shoot_screens() -> void:
	var menu := _main.menu
	_main.set_backdrop(menu.layout)
	await get_tree().create_timer(1.5).timeout
	_main.port = 47199
	_main.host()
	await _shoot("lobby_alone")
	var names := {1: "Tester", 7: "Marguerite Long", 9: "Bo"}
	menu.show_lobby(names, 7, "Today's map, for the leaderboards\n\nWaiting for the host to start", [], false)
	await _shoot("lobby_guest")
	_main.leave()
	for page: Menu.Page in [Menu.Page.CREDITS, Menu.Page.LICENCES]:
		menu.go(page)
		await _shoot((Menu.Page.keys()[page] as String).to_lower())
	_main._names.assign(names)
	_main.start_run(true)
	_main.game.local_player().bot = null
	await get_tree().create_timer(0.8).timeout
	_main._set_paused(true)
	for view: RunPanel.View in [RunPanel.View.PAUSE, RunPanel.View.SETTINGS, RunPanel.View.CONFIRM]:
		_main.panel.show_view(view)
		await _shoot("panel_%s" % (RunPanel.View.keys()[view] as String).to_lower())
	var state := _main.game.state
	state.round_number = 14
	for id: int in names:
		state.players[id].earned = 9000 + id * 1310
		state.players[id].kills = 80 + id * 9
		state.players[id].headshots = 20 + id
		state.players[id].downs = id % 3
	for id: int in names:
		state.damage_player(id, 9999.0)
	await _shoot("results")
	_main.leave()
	DirAccess.remove_absolute(BOARD)


func _shoot(title: String) -> void:
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/screen_%s.png" % title)
