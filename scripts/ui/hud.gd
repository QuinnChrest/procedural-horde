class_name Hud
extends CanvasLayer
## Heads-up display for the local player. Reads the game state, never writes it.


## In the canvas's pixels, where every wide screen is 900 high: a 21:9 screen is filled.
const WIDEST := 2150.0

var _match: GameMatch
var _frame := CenteredFrame.new(WIDEST)
var _round: Label
var _status: Label
var _points: Label
var _weapon: Label
var _perks: Label
var _prompt: Label
var _notice: Label
var _crosshair: Crosshair
var _hint: Label
var _progress: ProgressBar
var _hurt: ColorRect
var _notice_time := 0.0
var _hit_time := 0.0
var _hint_time := 25.0
var _last_hp := PlayerState.BASE_HP
var _shown_points := 0
var _gain_time := 0.0
var _gain := 0


func setup(game_match: GameMatch) -> void:
	_match = game_match
	_shown_points = PlayerState.START_POINTS
	_hurt = ColorRect.new()
	_hurt.color = Color(0.7, 0, 0, 0)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_hurt)
	add_child(_frame)
	var center := HORIZONTAL_ALIGNMENT_CENTER
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	_status = _label(26, 0.0, 18, center)
	_crosshair = Crosshair.new()
	_frame.add_child(_crosshair)
	_prompt = _label(22, 0.5, 60, center)
	_notice = _label(22, 0.5, 130, center)
	_round = _label(72, 1.0, -120, left)
	_round.modulate = Color(0.85, 0.12, 0.08)
	_points = _label(28, 1.0, -290, left)
	_weapon = _label(30, 1.0, -110, right)
	_perks = _label(18, 1.0, -150, right)
	_perks.modulate = Color(1.0, 0.85, 0.5)
	_hint = _label(15, 1.0, -30, center)

	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.max_value = 1.0
	_progress.set_anchors_preset(Control.PRESET_CENTER)
	_progress.offset_left = -110
	_progress.offset_right = 110
	_progress.offset_top = 98
	_progress.offset_bottom = 108
	_frame.add_child(_progress)
	_match.notice_shown.connect(show_notice)
	_match.hit_shown.connect(func(killed: bool, _headshot: bool) -> void: _hit_time = 0.2 if killed else 0.1)


## A line as wide as the frame, offset in pixels from a fraction of screen height.
func _label(font_size: int, anchor_y: float, offset: float, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.anchor_right = 1.0
	label.anchor_top = anchor_y
	label.anchor_bottom = anchor_y
	label.offset_top = offset
	label.offset_left = 30
	label.offset_right = -30
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	_frame.add_child(label)
	return label


## Hides all the words behind the menu, but still flashes red when hurt: a squad plays on.
func set_quiet(is_quiet: bool) -> void:
	_frame.visible = not is_quiet


func show_notice(text: String) -> void:
	_notice.text = text
	_notice_time = 2.0


func _process(delta: float) -> void:
	var state := _match.state
	var body := _match.local_player()
	if body == null:
		return
	var player := body.state()
	_round.text = str(state.round_number) if state.round_number > 0 else ""
	_status.text = _status_text(state, player)
	_points.text = _points_text(state, player, delta)
	var held := player.weapon()
	var other := "" if player.weapons.size() < 2 else "\n%s" % Shop.WEAPONS[player.weapons[1 - player.slot].id].title
	_weapon.text = "%s   %d / %d%s" % [Shop.WEAPONS[held.id].title, held.mag, held.reserve, other]
	_perks.text = "   ".join(player.perks.map(func(perk: StringName) -> String: return Shop.PERKS[perk].title))
	_progress.visible = not player.action.is_empty()
	if _progress.visible:
		_progress.value = player.action.progress / player.action.duration
	_prompt.text = _prompt_text(body.use_target) if state.can_act(body.peer_id) else ""
	_notice_time -= delta
	_notice.visible = _notice_time > 0.0
	_hit_time -= delta
	_crosshair.is_hit = _hit_time > 0.0
	_crosshair.visible = player.is_up()
	_hint_time -= delta
	_hint.modulate.a = clampf(_hint_time, 0.0, 0.7)
	if _hint_time > 0.0:
		_hint.text = hint()
	if player.hp < _last_hp:
		_hurt.color.a = 0.45
	_last_hp = player.hp
	# The screen stays red while badly hurt, clearing as health returns.
	var floor_alpha := 0.35 * (1.0 - player.hp / player.max_hp()) if player.is_up() else 0.35
	_hurt.color.a = move_toward(_hurt.color.a, floor_alpha, delta)


## Which keys do what, as the player has them.
static func hint() -> String:
	var walk := [&"move_forward", &"move_left", &"move_back", &"move_right"].map(Controls.title)
	var is_short := walk.all(func(key: String) -> bool: return key.length() == 1)
	var parts := [("" if is_short else "/").join(walk) + " move"]
	for pair: Array in [[&"sprint", "run"], [&"crouch", "crouch"], [&"shoot", "shoot"], [&"reload", "reload"], [&"melee", "melee"], [&"use", "use"]]:
		parts.append("%s %s" % [Controls.title(pair[0]), pair[1]])
	parts.append("/".join([&"slot_1", &"slot_2", &"swap"].map(Controls.title)) + " weapons")
	parts.append("%s torch" % Controls.title(&"flashlight"))
	parts.append("Esc menu")
	return "   ".join(parts)


func _status_text(state: GameState, player: PlayerState) -> String:
	if state.is_over():
		return ""
	if not _match.is_everyone_ready():
		return "Waiting for everyone to load"
	if player.life == PlayerState.Life.DOWNED:
		return "You are down. A teammate can revive you: %d" % ceili(player.bleed_out)
	if player.life == PlayerState.Life.OUT:
		return "You are out. You return next round."
	if state.is_practice:
		return "Gun range\nWalk up to a gun and press %s. Ammo never runs out." % Controls.title(&"use")
	if state.phase == GameState.Phase.INTERMISSION:
		if state.round_number == 0:
			return "%s\nFirst round in %d" % [_match.layout.title, ceili(state.time_left)]
		return "Round %d survived. Next in %d" % [state.round_number, ceili(state.time_left)]
	return "%d left" % state.zombies_left if state.zombies_left <= 5 else ""


func _points_text(state: GameState, player: PlayerState, delta: float) -> String:
	if state.is_practice:
		return ""
	if player.points != _shown_points:
		_gain = player.points - _shown_points + (_gain if _gain_time > 0.0 else 0)
		_gain_time = 1.0
		_shown_points = player.points
	_gain_time -= delta
	var text := "%d%s" % [player.points, "   %+d" % _gain if _gain_time > 0.0 and _gain != 0 else ""]
	for id in state.players:
		if id != _match.local_id():
			var friend := state.players[id]
			text = "%s   %d%s\n" % [friend.name, friend.points, ["", "   DOWN", "   OUT"][friend.life]] + text
	return text


func _prompt_text(target: Array) -> String:
	if target.is_empty():
		return ""
	var state := _match.state
	var key := Controls.title(&"use")
	var id: int = target[1]
	match target[0]:
		&"window":
			return "Hold %s: board up window" % key if state.windows[id] < GameState.MAX_BOARDS else ""
		&"player":
			return "Hold %s: revive %s" % [key, state.players[id].name]
		&"door":
			var door := _match.layout.doors[id]
			return "%s: open %s (%d)" % [key, "gate" if _match.layout.is_fence(door.edge) else "door", door.cost]
		&"station":
			var station := _match.layout.stations[id]
			var offer := state.quote(_match.local_id(), id)
			if state.is_practice:
				return "%s: pick up the %s" % [key, Shop.station_title(station)]
			if offer.refusal != "":
				return "%s: %s" % [Shop.station_title(station), offer.refusal.to_lower()]
			if station.kind == &"box":
				if state.box.phase == GameState.Box.OFFERING:
					return "%s: take the %s" % [key, Shop.WEAPONS[state.box.weapon].title]
				return "%s: random weapon (%d)" % [key, offer.price]
			if station.kind == &"perk":
				return "%s: %s (%d)\n%s" % [key, Shop.PERKS[station.item].title, offer.price, Shop.PERKS[station.item].text]
			if station.kind == &"weapon" and state.players[_match.local_id()].weapon_slot(station.item) != -1:
				return "%s: %s ammo (%d)" % [key, Shop.station_title(station), offer.price]
			return "%s: %s (%d)" % [key, Shop.station_title(station), offer.price]
	return ""
