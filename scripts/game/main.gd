class_name Main
extends Node
## Moves between the menu, the co-op lobby and a run, and owns the connection.

const PORT := 24817
const MAX_PLAYERS := 4

## Overridden by tests, so they never touch real scores.
var leaderboard := Leaderboard.new()
var online := OnlineBoard.new()
var port := PORT
var menu: Menu
var panel: RunPanel
## The map behind the menu, or null during a run and where nothing is drawn.
var backdrop: MenuBackdrop
var game: GameMatch
var _names: Dictionary[int, String] = {}
## What the host has chosen to play, shown in the lobby.
var _map_text := ""
var _is_recorded := false
var _bot := false
var _results_shown := 0
var _runs_begun := 0
var _curtain := ColorRect.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	VolumeSlider.apply_saved()
	ViewSettings.apply_saved()
	Crosshair.apply_saved()
	Controls.apply_saved()
	var options := _dev_options()
	_bot = _bot or options.has("bot")
	# Test games keep the window they were given.
	if not _bot:
		DisplayMode.apply_saved()
	if options.has("board"):
		leaderboard = Leaderboard.new(options.board)
	# Automatic players stay off the real leaderboards.
	var url: String = "" if _bot else ProjectSettings.get_setting(OnlineBoard.URL_SETTING, "")
	online.setup(options.get("server", url), leaderboard.path)
	add_child(online)
	menu = Menu.new()
	add_child(menu)
	panel = RunPanel.new()
	add_child(panel)
	add_child(FpsCounter.new())
	_add_curtain()
	menu.solo_pressed.connect(_start_alone)
	menu.picker.changed.connect(_on_map_changed)
	menu.host_pressed.connect(host)
	menu.join_pressed.connect(join)
	menu.start_pressed.connect(_start_chosen)
	menu.leave_pressed.connect(leave)
	menu.quit_pressed.connect(get_tree().quit)
	menu.range_pressed.connect(start_range)
	menu.page_turned.connect(func(is_inner: bool) -> void:
		if backdrop != null:
			backdrop.go_near(is_inner))
	panel.resume_pressed.connect(_set_paused.bind(false))
	panel.again_pressed.connect(func() -> void: start_run(game.config.daily, game.config.seed))
	panel.new_map_pressed.connect(func() -> void: start_run(false, Seeds.with_theme(Seeds.random(), menu.picker.theme())))
	panel.leave_pressed.connect(leave)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: leave("Could not reach that address."))
	multiplayer.server_disconnected.connect(func() -> void: leave("The host closed the game."))
	menu.set_player_name(Settings.read("player", "name", ""))
	if not _bot:
		menu.set_address(Settings.read("player", "address", ""))
	_open_menu()
	_run_dev_options(options)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_record_run()


func _process(_delta: float) -> void:
	if game == null and menu.is_stale():
		menu.refresh_day(leaderboard, online)
		_show_backdrop()


# --- The menu ---

func _open_menu(message: String = "") -> void:
	menu.open(leaderboard, online, message)
	_show_backdrop()


## Builds today's map behind the menu, after the menu itself is on screen.
func _show_backdrop() -> void:
	if DisplayServer.get_name() == "headless" or game != null:
		return
	if backdrop != null and backdrop.layout.map_seed == menu.layout.map_seed:
		return
	_drop_backdrop()
	menu.cover()
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	# A run may have begun meanwhile, or another call may have been quicker.
	if game == null and backdrop == null:
		set_backdrop(menu.layout)


func set_backdrop(layout: MapLayout) -> void:
	_drop_backdrop()
	backdrop = MenuBackdrop.create(layout)
	add_child(backdrop)
	backdrop.go_near(menu.page != Menu.Page.HOME)
	menu.reveal()


## Out of the tree at once: a run builds its own map in the same place.
func _drop_backdrop() -> void:
	if backdrop != null:
		remove_child(backdrop)
		backdrop.queue_free()
		backdrop = null


## Darkness that lifts as a run begins.
func _add_curtain() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	_curtain.color = Color.BLACK
	_curtain.modulate.a = 0.0
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_curtain)


# --- Connection ---

func _save_name() -> void:
	if _bot:
		return
	Settings.write("player", "name", menu.player_name())


func _start_alone() -> void:
	_save_name()
	_names = {1: menu.player_name()}
	_start_chosen()


func host() -> void:
	_save_name()
	var peer := ENetMultiplayerPeer.new()
	if _bot:
		# Test games stay on this computer, which also avoids a firewall prompt.
		peer.set_bind_ip("127.0.0.1")
	var error := peer.create_server(port, MAX_PLAYERS - 1)
	if error != OK:
		_open_menu("Could not host on port %d. Is another game already hosting?" % port)
		return
	multiplayer.multiplayer_peer = peer
	_names = {1: menu.player_name()}
	_update_lobby()


func join(address: String) -> void:
	_save_name()
	var peer := ENetMultiplayerPeer.new()
	if address == "" or peer.create_client(address, port) != OK:
		_open_menu("Enter the host's IP address.")
		return
	multiplayer.multiplayer_peer = peer
	menu.show_lobby({}, 0, "Connecting to %s..." % address, [], false)


func leave(message: String = "") -> void:
	_record_run()
	_close_game()
	panel.hide()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_names = {}
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_open_menu(message)


func _on_connected() -> void:
	if not _bot:
		Settings.write("player", "address", menu.address())
	_receive_hello.rpc_id(1, menu.player_name(), MapGenerator.VERSION, version())


@rpc("any_peer", "call_remote", "reliable")
func _receive_hello(player_name: String, maps: int, build: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	var reason := refusal(maps, build)
	if reason != "":
		_refuse.rpc_id(id, reason)
		return
	_names[id] = player_name.strip_edges().left(Menu.MAX_NAME)
	_update_lobby()


## Why someone may not join, or nothing if they may.
func refusal(maps: int, build: String) -> String:
	if build != version():
		return "The host has version %s of the game, and you have %s." % [version(), build.left(20)]
	if maps != MapGenerator.VERSION:
		return "You and the host have different versions of the game."
	return "That game has already started." if game != null else ""


## Raise it in project.godot for every release.
static func version() -> String:
	return ProjectSettings.get_setting("application/config/version")


@rpc("authority", "call_remote", "reliable")
func _refuse(reason: String) -> void:
	# Deferred, because this closes the connection the message arrived on.
	leave.call_deferred(reason)


@rpc("authority", "call_remote", "reliable")
func _sync_lobby(names: Dictionary, map_text: String) -> void:
	_names.assign(names)
	_map_text = map_text
	_show_lobby()


## Host only.
func _update_lobby() -> void:
	_map_text = menu.picker.summary()
	_sync_lobby.rpc(_names, _map_text)
	_show_lobby()


func _on_map_changed() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.is_server():
		_update_lobby()


func _show_lobby() -> void:
	if game != null:
		return
	var is_host := multiplayer.is_server()
	var text := "Friends join with one of these addresses:" if is_host else "%s\n\nWaiting for the host to start" % _map_text
	menu.show_lobby(_names, multiplayer.get_unique_id(), text, _local_addresses() if is_host else [], is_host)


func _local_addresses() -> Array:
	return Array(IP.get_local_addresses()).filter(func(address: String) -> bool:
		return address.count(".") == 3 and not address.begins_with("127.") and not address.begins_with("169.254."))


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server():
		_names.erase(id)
		_update_lobby()


# --- Runs ---

func _start_chosen() -> void:
	start_run(menu.picker.is_daily(), menu.picker.chosen_seed())


## Host only. The date is fixed here, so a run that crosses midnight still
## counts for the map it was played on. Only daily runs reach the leaderboards:
## a custom run does not, even on the seed of the day.
func start_run(is_daily: bool, map_seed: int = Seeds.random()) -> void:
	var date := Daily.today()
	_begin.rpc({seed = Daily.seed_for(date) if is_daily else map_seed, date = date, daily = is_daily, names = _names})


## Every gun to look at and shoot, alone. Nothing here is ever recorded.
func start_range() -> void:
	_names = {1: menu.player_name()}
	_begin({seed = 0, date = Daily.today(), daily = false, practice = true, names = _names})


@rpc("authority", "call_local", "reliable")
func _begin(config: Dictionary) -> void:
	_close_game()
	_drop_backdrop()
	menu.hide()
	panel.hide()
	_is_recorded = false
	_runs_begun += 1
	game = GameMatch.new()
	game.name = "Match"
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.setup(config)
	game.finished.connect(_on_finished)
	add_child(game)
	_curtain.modulate.a = 1.0
	create_tween().tween_property(_curtain, ^"modulate:a", 0.0, 0.45)
	if _bot:
		game.local_player().bot = Bot.new()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _close_game() -> void:
	get_tree().paused = false
	if game != null:
		# Freed at once, so a new run can take over the same node path.
		remove_child(game)
		game.queue_free()
		game = null


func _on_finished() -> void:
	_record_run()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_results_shown += 1
	if game.hud != null:
		game.hud.hide()
	panel.open_results(game, leaderboard, online)


## Safe to call more than once; each run is saved a single time.
func _record_run() -> void:
	if game == null or _is_recorded or not game.config.daily or game.state.round_number == 0:
		return
	_is_recorded = true
	# A finished run saves the whole squad, so friends can compare. Leaving early
	# saves only your own result, because theirs is still changing.
	for id in game.state.players:
		if id == game.local_id() or game.state.is_over():
			var entry := Leaderboard.entry_for(game.config.date, game.state.players[id], game.state.round_number, game.config.names.size())
			leaderboard.submit(entry)
			# Online, every player sends their own, so a squad is not counted twice.
			if id == game.local_id():
				online.submit(entry)


func _set_paused(paused: bool) -> void:
	var is_solo: bool = game.config.names.size() == 1
	get_tree().paused = paused and is_solo
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if game.hud != null:
		game.hud.set_quiet(paused)
	if paused:
		panel.open_pause(game, is_solo)
	else:
		panel.hide()


func _unhandled_input(event: InputEvent) -> void:
	if game == null or game.state.is_over():
		return
	if event.is_action_pressed(&"pause"):
		_set_paused(not panel.visible)
	elif event is InputEventMouseButton and event.pressed and not panel.visible and not _bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Development ---

## Lets scripts start games without the menu:
##   godot --path . -- --host --players=2 --bot --board=user://test.json
##   godot --path . -- --join=127.0.0.1 --bot --board=user://test.json
## Add --seed=1234 to play that map instead of the daily one. On its own, it
## starts a solo run.
## Add --gun=goodbye to that run to start with any gun in Shop.WEAPONS.
## Add --range on its own to go to the gun range.
## Add --server=http://127.0.0.1:8080 to use a leaderboard server.
func _dev_options() -> Dictionary:
	var options := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	return options


func _run_dev_options(options: Dictionary) -> void:
	if options.has("name"):
		menu.set_player_name(options.name)
	if options.has("seed"):
		menu.picker.choose_custom(options.seed)
	if options.has("quit-after"):
		_quit_after(float(options["quit-after"]))
	if options.has("host"):
		host()
		while _names.size() < int(options.get("players", "2")):
			await get_tree().process_frame
		_start_chosen()
		if options.has("rematch-after"):
			_rematch_after(float(options["rematch-after"]))
	elif options.has("join"):
		join(options.join)
	elif options.has("range"):
		start_range()
	elif options.has("seed"):
		_start_alone()
		# Runs on a chosen map never reach the leaderboards.
		if Shop.WEAPONS.has(StringName(options.get("gun", ""))):
			game.state.players[1].weapons = [Shop.new_weapon(StringName(options.gun))]


## Prints one line that tools/test_coop.sh compares between two copies.
func _quit_after(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if game != null:
		var scores := {}
		for id in game.state.players:
			scores[game.state.players[id].name] = [game.state.players[id].kills, game.state.players[id].earned]
		print("RUN ", JSON.stringify({map = game.layout.fingerprint(), round = game.state.round_number,
				scores = scores,
				runs = _runs_begun, results = _results_shown, saved = leaderboard.top(Leaderboard.Board.ROUND, game.config.date).size(),
				zombies_seen = game._next_zombie_id - 1}))
	leave()
	# The sound thread needs a moment to let go of anything still playing.
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()


## Ends the first run by downing everyone, waits on the results, then restarts.
func _rematch_after(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	for id: int in game.state.players.keys():
		game.state.damage_player(id, 9999.0)
	await get_tree().create_timer(3.0).timeout
	start_run(true)
