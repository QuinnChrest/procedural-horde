extends GutTest
## Which sounds play, and when. How they sound needs a person.

const SETTINGS := "user://test_settings.cfg"

var game: GameMatch
var sounds: MatchSounds
var heard: Array = []
var _real_settings := ""
var _real_volume := 1.0


func before_all() -> void:
	_real_settings = Settings.path
	_real_volume = AudioServer.get_bus_volume_linear(0)
	Settings.path = SETTINGS


func after_all() -> void:
	Settings.path = _real_settings
	AudioServer.set_bus_volume_linear(0, _real_volume)


func before_each() -> void:
	game = GameMatch.new()
	game.show_hud = false
	game.setup({seed = 3, date = "2027-01-01", daily = false, names = {1: "Tester"}})
	add_child(game)
	sounds = game.get_node("Sounds")
	heard = []
	sounds.played.connect(func(sound: StringName, _at: Vector3) -> void: heard.append(sound))


func after_each() -> void:
	game.free()
	DirAccess.remove_absolute(SETTINGS)


## Starts round 1 with no zombies coming, and forgets the sounds so far.
func _start_round() -> void:
	game.state.tick(100.0)
	game._to_spawn = 0
	heard.clear()


## Stands a zombie this far from the player, on whichever side has clear floor.
func _place_zombie(distance: float) -> Zombie:
	var from := game.local_player().global_position
	var offset := Vector3.INF
	for i in 16:
		var side := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * distance
		if game.nav.is_clear(from, from + side, 0.4):
			offset = side
			break
	assert_true(offset.is_finite(), "clear floor beside the player")
	var zombie := game.spawn_zombie(0)
	zombie.speed = 0.0
	zombie.hp = 100000.0
	zombie.place(game.local_player().global_position + offset)
	return zombie


func test_every_sound_file_is_audible_and_unclipped() -> void:
	var names: Array = Array(DirAccess.get_files_at("res://sounds")).filter(func(f: String) -> bool: return f.ends_with(".wav"))
	assert_gt(names.size(), 30)
	for file: String in names:
		var bytes := FileAccess.get_file_as_bytes("res://sounds/" + file)
		var loudest := 0
		for i in range(44, bytes.size() - 1, 2):
			loudest = maxi(loudest, absi(bytes.decode_s16(i)))
		assert_between(loudest, 8000, 32000, file)
		assert_not_null(load("res://sounds/" + file), file)


func test_every_sound_the_game_names_exists() -> void:
	var pattern := RegEx.create_from_string('(?:play|play_at|_play_by)(?:\\.bind)?\\((?:id, )?&"(\\w+)"|&"(\\w+)" if|else &"(\\w+)"')
	var wanted: Array = MatchSounds.TAKES.keys()
	for weapon: StringName in Shop.WEAPONS:
		wanted.append(String(Shop.shot_sound(weapon)))
	for found in pattern.search_all(FileAccess.get_file_as_string("res://scripts/audio/match_sounds.gd")):
		wanted.append(found.get_string(1) + found.get_string(2) + found.get_string(3))
	assert_gt(wanted.size(), 30)
	var used := {}
	for sound: String in wanted:
		for path: String in MatchSounds.files(sound):
			used[path.get_file()] = true
			assert_true(FileAccess.file_exists(path), path)
	for file in DirAccess.get_files_at("res://sounds"):
		if file.ends_with(".wav"):
			assert_has(used, file, "nothing plays this file")


func test_every_sound_file_is_credited() -> void:
	var credits := FileAccess.get_file_as_string("res://ASSETS.md")
	for file in DirAccess.get_files_at("res://sounds"):
		if file.ends_with(".wav"):
			assert_string_contains(credits, "| `%s` | " % file.get_basename())


func test_round_cues_play_once_each() -> void:
	game.state.tick(100.0)
	game._to_spawn = 0
	for i in 5:
		game.state.round_changed.emit()
	assert_eq(heard, [&"round_start"])
	while game.state.phase == GameState.Phase.ROUND:
		game.state.zombie_died()
	assert_eq(heard, [&"round_start", &"round_end"])
	game.state.damage_player(1, 9999.0)
	assert_eq(heard.count(&"game_over"), 1)
	assert_eq(heard.count(&"downed"), 1)


func test_tearing_and_nailing_boards_sound_different() -> void:
	game.state.tear_board(0)
	assert_eq(heard, [&"board_break"])
	game.state.windows[0] += 1
	game.state.window_changed.emit(0)
	game.state.window_changed.emit(0)
	assert_eq(heard, [&"board_break", &"board_nail"])


func test_a_shotgun_blast_gives_one_shot_and_one_hit() -> void:
	_start_round()
	game.state.players[1].weapons = [Shop.new_weapon(&"shotgun")]
	var zombie := _place_zombie(1.6)
	var player := game.local_player()
	await wait_physics_frames(3)
	player.command.look_along(zombie.global_position + Vector3.UP - player.eye_position())
	game.pull_trigger(true)
	await wait_process_frames(3)
	assert_eq(heard.count(&"shot_shotgun"), 1)
	assert_eq(heard.count(&"hit"), 1)
	assert_eq(heard.count(&"marker") + heard.count(&"marker_head"), 1)


## Real shots, so this also covers what the host tells the shooter.
func test_headshots_have_their_own_marker() -> void:
	_start_round()
	var zombie := _place_zombie(3.0)
	var player := game.local_player()
	await wait_physics_frames(3)
	for aim: Array in [[1.0, &"marker", &"marker_head"], [Zombie.HEAD_HEIGHT + 0.1, &"marker_head", &"marker"]]:
		heard.clear()
		player.command.look_along(zombie.global_position + Vector3.UP * aim[0] - player.eye_position())
		game.pull_trigger(true)
		await wait_process_frames(3)
		assert_eq(heard.count(aim[1]), 1, "aimed at %.2f" % aim[0])
		assert_eq(heard.count(aim[2]), 0, "aimed at %.2f" % aim[0])
		await wait_seconds(0.6)


func test_one_pellet_to_the_head_marks_a_headshot() -> void:
	_start_round()
	game.hit_shown.emit(false, true)
	game.hit_shown.emit(true, false)
	await wait_process_frames(2)
	assert_eq(heard, [&"kill", &"marker_head"])
	heard.clear()
	game.hit_shown.emit(false, false)
	await wait_process_frames(2)
	assert_eq(heard, [&"hit", &"marker"])


func test_a_miss_has_no_marker() -> void:
	_start_round()
	game.local_player().command.look_along(Vector3.UP)
	game.pull_trigger(true)
	await wait_process_frames(3)
	assert_eq(heard, [&"shot_pistol"])


func test_reload_and_empty_gun() -> void:
	_start_round()
	var weapon := game.state.players[1].weapon()
	weapon.mag = 1
	weapon.reserve = 5
	game.state.player_changed.emit(1)
	heard.clear()
	game.state.start_reload(1)
	await wait_seconds(1.6)
	assert_eq(heard, [&"reload_start", &"reload_end"])
	weapon.mag = 0
	weapon.reserve = 0
	heard.clear()
	for i in 30:
		game.pull_trigger(i == 0)
		game.state.start_reload(1)
	assert_eq(heard.count(&"dry_fire"), 1)
	assert_eq(heard.count(&"denied"), 1, "holding the trigger must not spam")


func test_buying_hurting_and_regenerating() -> void:
	game.state.players[1].points = 5000
	game.state.player_changed.emit(1)
	heard.clear()
	game.state._pay(1, 100)
	assert_eq(heard, [&"buy"])
	game.state.damage_player(1, 10.0)
	assert_eq(heard, [&"buy", &"hurt"])
	game.state.players[1].hp = 100.0
	game.state.player_changed.emit(1)
	assert_eq(heard.size(), 2)


func test_a_close_zombie_growls_soon_and_often() -> void:
	_start_round()
	_place_zombie(3.0)
	# Too far to be attacked, so growls are all there is to hear.
	await wait_seconds(5.0)
	var growls := heard.count(&"growl")
	assert_between(growls, 2, 6)


func test_zombies_are_heard_from_their_side() -> void:
	_start_round()
	game.local_player().command.set_from(Vector2.ZERO, 0.0, 0.0, false)
	var capture := AudioEffectCapture.new()
	AudioServer.add_bus_effect(0, capture)
	AudioServer.set_bus_volume_linear(0, 1.0)
	for side: float in [-1.0, 1.0]:
		await wait_seconds(1.0)
		capture.clear_buffer()
		sounds.play_at(&"growl_1", game.local_player().eye_position() + Vector3(3.0 * side, 0, 0))
		await wait_seconds(0.6)
		var energy := Vector2.ZERO
		for frame in capture.get_buffer(capture.get_frames_available()):
			energy += frame * frame
		gut.p("side %d: left %.3f, right %.3f" % [side, energy.x, energy.y])
		if side < 0:
			assert_gt(energy.x, energy.y * 1.5)
		else:
			assert_gt(energy.y, energy.x * 1.5)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)


func test_volume_and_name_are_both_kept() -> void:
	Settings.write("player", "name", "Mara")
	var slider := VolumeSlider.new()
	add_child_autofree(slider)
	slider._slider.value = 0.3
	Settings.write("player", "name", "Theo")
	AudioServer.set_bus_volume_linear(0, 1.0)
	VolumeSlider.apply_saved()
	assert_almost_eq(AudioServer.get_bus_volume_linear(0), 0.3, 0.001)
	assert_eq(Settings.read("player", "name", ""), "Theo")
	slider._slider.value = 0.0
	assert_eq(AudioServer.get_bus_volume_linear(0), 0.0)


# --- Footsteps ---

func _steps() -> Array:
	return heard.filter(func(sound: StringName) -> bool: return sound.begins_with("step_"))


## Moves a body by position alone, as peers see others move, for a number of ticks.
func _carry(body: Node3D, each_tick: Vector3, ticks: int) -> void:
	for i in ticks:
		body.global_position += each_tick
		sounds._physics_process(1.0 / 60.0)


func test_walking_makes_steps_and_standing_or_teleporting_does_not() -> void:
	_start_round()
	sounds.set_physics_process(false)
	var player := game.local_player()
	_carry(player, Vector3.ZERO, 120)
	_carry(player, Vector3(3.0, 0, 0), 5)
	assert_eq(_steps(), [])
	# Two seconds at walking pace, back and forth to stay in the room.
	for turn in 4:
		_carry(player, Vector3(4.0 / 60.0 * (1 if turn % 2 == 0 else -1), 0, 0), 30)
	assert_between(_steps().size(), 4, 6)


func test_zombies_and_the_downed() -> void:
	_start_round()
	sounds.set_physics_process(false)
	var zombie := _place_zombie(2.0)
	zombie.set_physics_process(false)
	_carry(zombie, Vector3(1.5 / 60.0, 0, 0), 120)
	assert_between(_steps().size(), 3, 5)
	heard.clear()
	game.state.damage_player(1, 9999.0)
	_carry(game.local_player(), Vector3(0.9 / 60.0, 0, 0), 120)
	assert_eq(_steps(), [], "crawling is not walking")


func test_steps_sound_like_the_floor() -> void:
	var expected := {&"farm": [&"grass", &"snow"], &"hospital": [&"concrete"], &"station": [&"snow"]}
	var rooms := {&"yard": &"dirt", &"barn": &"straw", &"kitchen": &"wood", &"bay": &"concrete", &"ward": &"tile", &"tunnel": &"metal", &"bunks": &"wood"}
	var seen := {}
	var map_seed := 0
	while seen.size() < 3:
		var layout := MapGenerator.generate(map_seed)
		map_seed += 1
		if seen.has(layout.theme):
			continue
		seen[layout.theme] = true
		var map := MapBuilder.new()
		add_child(map)
		map.setup(GameState.new(layout))
		assert_has(expected[layout.theme], map.footing_at(Vector3(-20, 0, -20)), layout.theme)
		for i in layout.rooms.size():
			if rooms.has(layout.kinds[i]):
				assert_eq(map.footing_at(MapLayout.cell_center(layout.rooms[i].position)), rooms[layout.kinds[i]], layout.kinds[i])
			if layout.kinds[i] == &"pad":
				var middle := Vector2(layout.rooms[i].position) + Vector2(layout.rooms[i].size) / 2
				assert_eq(map.footing_at(Vector3(middle.x, 0, middle.y) * MapLayout.CELL), &"concrete")
				assert_eq(map.footing_at(MapLayout.cell_center(layout.rooms[i].position)), &"snow")
		map.free()


func test_a_horde_of_steps_never_silences_a_growl() -> void:
	_start_round()
	sounds.set_process(false)
	var at := game.local_player().global_position + Vector3(2, 0, 0)
	sounds.play_at(&"growl", at)
	var growl: AudioStreamPlayer3D = sounds._voices.filter(func(v: AudioStreamPlayer3D) -> bool: return v.playing)[0]
	var stream := growl.stream
	for i in 60:
		sounds._step(at, false, MatchSounds.ZOMBIE_STEP, 1.0)
	assert_true(growl.playing)
	assert_eq(growl.stream, stream)
	assert_eq(_steps().size(), MatchSounds.STEP_VOICES, "steps no nearer than those playing wait their turn")
