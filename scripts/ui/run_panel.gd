class_name RunPanel
extends CanvasLayer
## The panel over a run: the pause menu, and the results when it ends.

signal resume_pressed
signal again_pressed
signal new_map_pressed
signal leave_pressed

enum View { PAUSE, SETTINGS, CONFIRM, RESULTS }

const LEFT := 100.0
const COLUMN := 560.0

var view := View.PAUSE
var _is_host := true
var _is_practice := false
var _heading := ""
var _warning := ""
var _title: Label
var _detail: Label
var _squad := GridContainer.new()
var _best: Label
var _boards: BoardsView
var _boards_shade: TextureRect
var _again: Button
var _new_map: Button
var _wait: Label
var _seed: Label
var _place: Label
var _copy: Button
var _settings: SettingsList
var _thump: AudioStreamPlayer
## Which views each control belongs to.
var _views: Dictionary[Control, Array] = {}


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(MenuStyle.DARK, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	MenuStyle.shade(self, Vector2(0, 0), Vector2(1, 0), 0.0, 0.7, 0.92)
	_boards_shade = MenuStyle.shade(self, Vector2(1, 1), Vector2(0.45, 0.1), 0.6, 0.95, 0.85)
	var frame := CenteredFrame.new(Menu.WIDEST)
	frame.theme = MenuStyle.theme()
	add_child(frame)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = LEFT
	column.offset_right = LEFT + COLUMN
	column.offset_top = 64
	column.offset_bottom = -110
	column.add_theme_constant_override(&"separation", 10)
	frame.add_child(column)
	_title = MenuStyle.label(column, "", 84, MenuStyle.BLOOD, true)
	_detail = MenuStyle.label(column, "", 20)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.x = COLUMN
	_squad.columns = 5
	_squad.add_theme_constant_override(&"h_separation", 26)
	_squad.add_theme_constant_override(&"v_separation", 4)
	_own(_squad, column, [View.RESULTS])
	_best = MenuStyle.label(column, "", 18, MenuStyle.WARNING)
	_item(column, "Resume", resume_pressed.emit, [View.PAUSE])
	_item(column, "Settings", show_view.bind(View.SETTINGS), [View.PAUSE])
	_item(column, "Leave", _ask_to_leave, [View.PAUSE])
	_again = _item(column, "Play again", again_pressed.emit, [View.RESULTS])
	_new_map = _item(column, "New random map", new_map_pressed.emit, [View.RESULTS])
	_wait = MenuStyle.label(column, "The host can start another run.", 18, MenuStyle.DIM)
	_item(column, "Main menu", leave_pressed.emit, [View.RESULTS])
	_item(column, "Keep playing", show_view.bind(View.PAUSE), [View.CONFIRM])
	_item(column, "Leave the run", leave_pressed.emit, [View.CONFIRM])
	_settings = SettingsList.new()
	_own(_settings, column, [View.SETTINGS])
	_item(column, "Back", show_view.bind(View.PAUSE), [View.SETTINGS], 26)
	_build_corners(frame)
	_thump = MenuStyle.sound(self, MenuItem.PRESSED, MenuItem.PRESSED_LEVEL)
	hide()


func open_pause(game: GameMatch, is_solo: bool) -> void:
	_read(game)
	_heading = "Paused" if is_solo else "Menu"
	_warning = "This run ends for you."
	if game.is_host() and not is_solo:
		_warning = "You are the host, so the run ends for everyone."
	elif is_solo:
		_warning = "This run ends here."
	if game.config.daily and game.state.round_number > 0:
		_warning += " Your result so far is saved."
	_detail.text = "" if is_solo else "The game keeps running for everyone."
	show()
	show_view(View.PAUSE)


func open_results(game: GameMatch, board: Leaderboard, online: OnlineBoard) -> void:
	_read(game)
	_heading = "Round %d" % game.state.round_number
	_detail.text = "This is how far %s got." % ("you" if game.config.names.size() == 1 else "your squad")
	_show_squad(game)
	_best.text = ""
	if game.config.daily:
		_boards.show_day(board, online, game.config.date)
		_best.text = _standing(game.state.players[game.local_id()].name, board, game.config.date)
	else:
		_detail.text += " A custom map never counts for the leaderboards."
	_again.text = "PLAY AGAIN" if game.config.daily else "PLAY THIS MAP AGAIN"
	show()
	show_view(View.RESULTS)


func show_view(next: View) -> void:
	view = next
	for control in _views:
		control.visible = view in _views[control]
	var is_over := view == View.RESULTS
	_title.text = ({View.SETTINGS: "Settings", View.CONFIRM: "Leave?"}.get(view, _heading) as String).to_upper()
	if view == View.CONFIRM:
		_detail.set_meta(&"before", _detail.text)
		_detail.text = _warning
	elif _detail.has_meta(&"before"):
		if not is_over:
			_detail.text = _detail.get_meta(&"before")
		_detail.remove_meta(&"before")
	_detail.visible = _detail.text != "" and view != View.SETTINGS
	_best.visible = is_over and _best.text != ""
	_again.visible = is_over and _is_host
	_new_map.visible = is_over and _is_host
	_wait.visible = is_over and not _is_host
	_boards.visible = is_over and _best.text != ""
	_boards_shade.visible = _boards.visible
	for control in _views:
		if control is MenuItem and control.visible:
			control.grab_focus()
			break


func _unhandled_input(event: InputEvent) -> void:
	if visible and view in [View.SETTINGS, View.CONFIRM] and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_thump.play()
		show_view(View.PAUSE)


func _ask_to_leave() -> void:
	# There is nothing to lose in the gun range.
	if _is_practice:
		leave_pressed.emit()
	else:
		show_view(View.CONFIRM)


func _read(game: GameMatch) -> void:
	_is_host = game.is_host()
	_is_practice = game.is_practice()
	_place.text = game.layout.title.to_upper()
	_seed.get_parent().visible = not _is_practice
	_seed.text = "%sSeed %d" % ["%s     " % game.config.date if game.config.daily else "", game.config.seed]
	_seed.set_meta(&"seed", game.config.seed)
	_copy.text = "Copy seed"


## A line for each player, best first, with your own lit.
func _show_squad(game: GameMatch) -> void:
	for child in _squad.get_children():
		_squad.remove_child(child)
		child.queue_free()
	for heading: String in ["", "Score", "Kills", "Headshots", "Downs"]:
		_cell(heading, 16, MenuStyle.DIM)
	var ids := game.state.players.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return game.state.players[a].earned > game.state.players[b].earned)
	for id: int in ids:
		var player := game.state.players[id]
		var color := Color.WHITE if id == game.local_id() else MenuStyle.DIM
		var who := _cell(player.name, 22, color)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		who.clip_text = true
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.custom_minimum_size.x = 215
		for value: int in [player.earned, player.kills, player.headshots, player.downs]:
			_cell(str(value), 22, color)


func _cell(text: String, font_size: int, color: Color) -> Label:
	var cell := MenuStyle.label(_squad, text, font_size, color)
	cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return cell


func _standing(player_name: String, board: Leaderboard, date: String) -> String:
	var places := []
	for kind: Leaderboard.Board in [Leaderboard.Board.ROUND, Leaderboard.Board.SCORE]:
		var names := board.top(kind, date, 1000).map(func(entry: Dictionary) -> String: return entry.name)
		places.append(names.find(player_name) + 1)
	if places.has(0):
		return "No round was finished, so nothing was saved."
	return "Your best today: #%d for rounds and #%d for score on this PC" % places


func _copy_seed() -> void:
	DisplayServer.clipboard_set(str(_seed.get_meta(&"seed")))
	_copy.text = "Copied"


func _build_corners(frame: Control) -> void:
	var place := VBoxContainer.new()
	place.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	place.grow_vertical = Control.GROW_DIRECTION_BEGIN
	place.offset_left = LEFT
	place.offset_top = -40
	place.offset_bottom = -40
	place.add_theme_constant_override(&"separation", 2)
	frame.add_child(place)
	_place = MenuStyle.label(place, "", 30, MenuStyle.BONE, true)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	place.add_child(row)
	_seed = MenuStyle.label(row, "", 18, MenuStyle.DIM)
	_copy = Button.new()
	_copy.pressed.connect(_copy_seed)
	row.add_child(_copy)
	_boards = BoardsView.new()
	_boards.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_boards.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_boards.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_boards.offset_left = -70
	_boards.offset_right = -70
	_boards.offset_top = -46
	_boards.offset_bottom = -46
	frame.add_child(_boards)


func _own(control: Control, parent: Control, views: Array) -> void:
	parent.add_child(control)
	_views[control] = views


func _item(parent: Control, title: String, action: Callable, views: Array, font_size := 38) -> MenuItem:
	var item := MenuItem.new(title, font_size)
	item.pressed.connect(func() -> void: action.call())
	_own(item, parent, views)
	return item
