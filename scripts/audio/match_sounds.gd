class_name MatchSounds
extends Node3D
## Turns what happens in a run into sound. Every peer works this out for itself
## from events it already receives, so sound needs no messages of its own.
##
## The files are recordings in res://sounds/. Replace one to change that sound.

## For tests: every sound started, with where it came from (Vector3.INF for none).
signal played(sound: StringName, at: Vector3)

const VOICES := 24
const FLAT_VOICES := 20
## Groans never take more than this many voices, so other sounds stay audible.
const MAX_THROATS := 7
## A zombie this close growls often. Stereo cannot tell in front from behind, so
## closeness itself has to be the warning.
const CLOSE := 4.5
const EARSHOT := 28.0
## Sounds with several recordings, named with a number at the end. One is picked
## each time, so nothing repeats exactly.
const TAKES := {&"groan": 6, &"growl": 5, &"zombie_death": 4, &"hit": 4, &"kill": 3, &"hurt": 3, &"board_break": 3, &"board_nail": 2, &"swing": 4}
## Shortest time between two of the same sound, for those that can repeat fast.
const GAPS := {&"denied": 0.4, &"dry_fire": 0.3, &"hurt": 0.15, &"buy": 0.1}
## Loudness in decibels where the file's own level is not right in the mix.
const LEVELS := {&"round_start": -4.0, &"round_end": -6.0, &"game_over": -3.0, &"hit": -6.0, &"kill": -5.0,
		&"buy": -4.0, &"denied": -5.0, &"marker": -5.0, &"marker_head": -4.0}
const GUN_LEVEL := -9.0

static var _streams: Dictionary[String, AudioStream] = {}

var _match: GameMatch
## Never the state's own generator, which decides spawns.
var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
## The zombie each voice belongs to, by voice index.
var _throats: Dictionary[int, Zombie] = {}
var _until_groan: Dictionary[int, float] = {}
var _last_played: Dictionary[StringName, float] = {}
var _clock := 0.0
var _hit := &""
var _is_headshot := false
var _phase: GameState.Phase
var _round := 0
var _windows: Array = []
var _box_phase: GameState.Box
var _players: Dictionary[int, Dictionary] = {}


func setup(game_match: GameMatch) -> void:
	_match = game_match
	var state := _match.state
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		voice.max_distance = 45.0
		voice.unit_size = 5.0
		voice.panning_strength = 1.4
		add_child(voice)
		_voices.append(voice)
	for i in FLAT_VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_flat.append(voice)
	_phase = state.phase
	_round = state.round_number
	_windows = state.windows.duplicate()
	_box_phase = state.box.phase
	for id in state.players:
		_players[id] = _summary(state.players[id])
	state.round_changed.connect(_on_round_changed)
	state.player_changed.connect(_on_player_changed)
	state.window_changed.connect(_on_window_changed)
	state.door_opened.connect(func(id: int) -> void: play_at(&"door_open", MapLayout.edge_center(state.layout.doors[id].edge) + Vector3.UP))
	state.box_changed.connect(_on_box_changed)
	_match.notice_shown.connect(func(_text: String) -> void: play(&"denied"))
	_match.hit_shown.connect(_on_hit_shown)
	_match.shot_fired.connect(_on_shot_fired)
	_match.trigger_clicked.connect(play.bind(&"dry_fire"))
	_match.swung.connect(play.bind(&"swing"))
	_match.zombie_killed.connect(func(at: Vector3) -> void: play_at(&"zombie_death", at + Vector3.UP))


func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
	for voice in _flat:
		voice.stop()


## Every file a sound can use.
static func files(sound: StringName) -> Array:
	if not TAKES.has(sound):
		return ["res://sounds/%s.wav" % sound]
	return range(1, TAKES[sound] + 1).map(func(i: int) -> String: return "res://sounds/%s_%d.wav" % [sound, i])


func _stream(sound: StringName) -> AudioStream:
	var options := files(sound)
	var path: String = options[_rng.randi_range(0, options.size() - 1)]
	if not _streams.has(path):
		_streams[path] = load(path)
	return _streams[path]


## A sound with no place: your own actions, and cues for everyone.
func play(sound: StringName, level := 0.0, vary := 0.0) -> void:
	if not _is_due(sound):
		return
	var voice := _flat[0]
	for other in _flat:
		if not other.playing:
			voice = other
			break
		if other.get_playback_position() > voice.get_playback_position():
			voice = other
	voice.stream = _stream(sound)
	voice.volume_db = level + LEVELS.get(sound, 0.0)
	voice.pitch_scale = _rng.randf_range(1.0 - vary, 1.0 + vary)
	voice.play()
	played.emit(sound, Vector3.INF)


## A sound at a point in the map. `throat` keeps it moving with a zombie.
func play_at(sound: StringName, at: Vector3, level := 0.0, throat: Zombie = null) -> void:
	if not _is_due(sound):
		return
	var index := 0
	for i in _voices.size():
		if not _voices[i].playing:
			index = i
			break
		if _voices[i].get_playback_position() > _voices[index].get_playback_position():
			index = i
	var voice := _voices[index]
	_throats.erase(index)
	if throat != null:
		_throats[index] = throat
	voice.global_position = at
	voice.stream = _stream(sound)
	voice.volume_db = level + LEVELS.get(sound, 0.0)
	voice.pitch_scale = _rng.randf_range(0.93, 1.07)
	voice.play()
	played.emit(sound, at)


func _is_due(sound: StringName) -> bool:
	if _clock - _last_played.get(sound, -100.0) < GAPS.get(sound, 0.0):
		return false
	_last_played[sound] = _clock
	return true


# --- Zombies ---

func _process(delta: float) -> void:
	_clock += delta
	if _hit != &"":
		play(_hit, 0.0, 0.08)
		play(&"marker_head" if _is_headshot else &"marker", 0.0, 0.02)
		_hit = &""
		_is_headshot = false
	for index: int in _throats.keys():
		# Untyped, because the zombie may have died and been freed.
		var zombie: Variant = _throats[index]
		if not is_instance_valid(zombie) or zombie.is_queued_for_deletion():
			_voices[index].stop()
			_throats.erase(index)
		elif not _voices[index].playing:
			_throats.erase(index)
		else:
			_voices[index].global_position = _mouth(zombie)
	if not _match.state.is_over():
		_groan(delta)


func _groan(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var due: Array[Zombie] = []
	for id: int in _until_groan.keys():
		if not _match.zombies.has(id):
			_until_groan.erase(id)
	for id in _match.zombies:
		var zombie := _match.zombies[id]
		var is_close := _mouth(zombie).distance_to(camera.global_position) < CLOSE
		var left: float = _until_groan.get(id, _rng.randf_range(0.2, 2.5)) - delta
		# Coming close cuts a long wait short.
		_until_groan[id] = minf(left, 1.2) if is_close else left
		if _until_groan[id] <= 0.0:
			due.append(zombie)
	due.sort_custom(func(a: Zombie, b: Zombie) -> bool:
		return a.global_position.distance_squared_to(camera.global_position) < b.global_position.distance_squared_to(camera.global_position))
	for zombie in due:
		var distance := _mouth(zombie).distance_to(camera.global_position)
		var is_close := distance < CLOSE
		_until_groan[zombie.zombie_id] = _rng.randf_range(1.0, 2.0) if is_close else _rng.randf_range(3.5, 8.0)
		if distance > EARSHOT or (_throats.size() >= MAX_THROATS and not is_close):
			continue
		play_at(&"growl" if is_close else &"groan", _mouth(zombie), 2.0 if is_close else 0.0, zombie)


func _mouth(zombie: Zombie) -> Vector3:
	return zombie.global_position + Vector3.UP * 1.45


# --- What changed since last time ---

func _on_round_changed() -> void:
	var state := _match.state
	# Updates repeat: only a new phase or round is news.
	if state.phase == _phase and state.round_number == _round:
		return
	_phase = state.phase
	_round = state.round_number
	match _phase:
		GameState.Phase.ROUND:
			play(&"round_start")
		GameState.Phase.INTERMISSION:
			play(&"round_end")
		GameState.Phase.OVER:
			play(&"game_over")


func _on_window_changed(id: int) -> void:
	var boards: int = _match.state.windows[id]
	if boards != _windows[id]:
		play_at(&"board_break" if boards < _windows[id] else &"board_nail",
				MapLayout.edge_center(_match.state.layout.windows[id].edge) + Vector3.UP * 1.3)
	_windows[id] = boards


func _on_box_changed() -> void:
	var phase: GameState.Box = _match.state.box.phase
	if phase != _box_phase and phase != GameState.Box.IDLE:
		for station in _match.state.layout.stations:
			if station.kind == &"box":
				play_at(&"box_roll" if phase == GameState.Box.ROLLING else &"box_ready", MapLayout.cell_center(station.cell) + Vector3.UP)
	_box_phase = phase


## Copies, because the host changes its PlayerState objects in place.
func _summary(player: PlayerState) -> Dictionary:
	return {hp = player.hp, life = player.life, points = player.points, slot = player.slot, weapon = player.weapon().id,
			mag = player.weapon().mag, reserve = player.weapon().reserve, reloading = player.action.get("kind") == &"reload"}


func _on_player_changed(id: int) -> void:
	var now := _summary(_match.state.players[id])
	var before: Dictionary = _players.get(id, now)
	_players[id] = now
	if now.life != before.life:
		if now.life == PlayerState.Life.DOWNED:
			_play_by(id, &"downed")
		elif now.life == PlayerState.Life.UP and before.life == PlayerState.Life.DOWNED:
			_play_by(id, &"revived")
	elif now.hp < before.hp:
		_play_by(id, &"hurt")
	if now.reloading and not before.reloading:
		_play_by(id, &"reload_start")
	elif now.weapon == before.weapon and now.mag > before.mag and now.reserve < before.reserve:
		_play_by(id, &"reload_end")
	if id != _match.local_id():
		return
	if now.points < before.points:
		play(&"buy")
	elif now.slot != before.slot or now.weapon != before.weapon:
		play(&"swap")


## Your own sounds have no direction; a teammate's come from where they are.
func _play_by(id: int, sound: StringName, level := 0.0, vary := 0.0) -> void:
	if id == _match.local_id():
		play(sound, level, vary)
	elif _match.players.has(id):
		play_at(sound, _match.players[id].eye_position(), level)


func _on_shot_fired(id: int) -> void:
	_play_by(id, &"shot_%s" % _match.state.players[id].weapon().id, GUN_LEVEL if id == _match.local_id() else 0.0, 0.04)


## A shotgun reports every pellet, so hits wait for the end of the frame.
## One pellet to the head is enough for a headshot.
func _on_hit_shown(killed: bool, headshot: bool) -> void:
	_is_headshot = _is_headshot or headshot
	if killed or _hit == &"":
		_hit = &"kill" if killed else &"hit"
