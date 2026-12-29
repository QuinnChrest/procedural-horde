class_name Menu
extends CanvasLayer
## Title screen and co-op lobby. Reports choices through signals only.

signal solo_pressed
signal host_pressed
signal join_pressed(address: String)
signal start_pressed
signal leave_pressed
signal quit_pressed
signal range_pressed

const MAX_NAME := 16
const WIDEST := 1600.0

var picker: MapPicker
var _name: LineEdit
var _address: LineEdit
var _main: Control
var _lobby: Control
var _settings: Control
var _lobby_text: Label
var _start: Button
var _day: Label
var _message: Label
var _boards: BoardsView
var _shown_date := ""


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.07)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var frame := CenteredFrame.new(WIDEST)
	add_child(frame)
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 110
	page.offset_top = 80
	page.offset_right = -110
	page.offset_bottom = -40
	page.add_theme_constant_override(&"separation", 14)
	frame.add_child(page)
	_text(page, "PROCEDURAL HORDE", 60).modulate = Color(0.95, 0.35, 0.25)
	_day = _text(page, "", 24)
	_message = _text(page, "", 20)
	_message.modulate = Color(1.0, 0.8, 0.4)
	picker = MapPicker.new()
	page.add_child(picker)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 120)
	page.add_child(columns)
	_main = _column(columns)
	_text(_main, "Your name", 16)
	_name = LineEdit.new()
	_name.max_length = MAX_NAME
	_main.add_child(_name)
	_button(_main, "Play solo", solo_pressed.emit)
	_button(_main, "Host co-op", host_pressed.emit)
	var join := HBoxContainer.new()
	_main.add_child(join)
	_address = LineEdit.new()
	_address.placeholder_text = "Host's IP address"
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join.add_child(_address)
	_button(join, "Join", func() -> void: join_pressed.emit(_address.text.strip_edges()))
	# For development, so exported builds leave it out.
	if OS.is_debug_build():
		_button(_main, "Gun range", range_pressed.emit)
	_button(_main, "Settings", _show_settings.bind(true))
	_button(_main, "Quit", quit_pressed.emit)
	_settings = _column(columns)
	_settings.add_child(SettingsList.new())
	_button(_settings, "Back", _show_settings.bind(false))
	_settings.hide()
	_lobby = _column(columns)
	_lobby_text = _text(_lobby, "", 20)
	_start = _button(_lobby, "Start", start_pressed.emit)
	_button(_lobby, "Leave", leave_pressed.emit)
	_lobby.hide()
	_boards = BoardsView.new()
	columns.add_child(_boards)
	# The boards are for the map of the day only.
	picker.changed.connect(func() -> void: _boards.visible = picker.is_daily())


func player_name() -> String:
	var text := _name.text.strip_edges()
	return text if text != "" else "Survivor"


func set_player_name(text: String) -> void:
	_name.text = text


func open(board: Leaderboard, online: OnlineBoard, message: String = "") -> void:
	show()
	_message.text = message
	_lobby.hide()
	_show_settings(false)
	picker.show()
	refresh_day(board, online)


func refresh_day(board: Leaderboard, online: OnlineBoard) -> void:
	_shown_date = Daily.today()
	var map_seed := Daily.seed_for(_shown_date)
	_day.set_meta(&"title", "%s   Seed %d" % [MapGenerator.generate(map_seed).title, map_seed])
	_boards.show_day(board, online, _shown_date)


func is_stale() -> bool:
	return _shown_date != Daily.today()


func show_lobby(text: String, can_start: bool) -> void:
	_message.text = ""
	_main.hide()
	_settings.hide()
	_lobby.show()
	_lobby_text.text = text
	_start.visible = can_start
	# Only the host chooses the map.
	picker.visible = can_start


func _show_settings(is_open: bool) -> void:
	_settings.visible = is_open
	_main.visible = not is_open


func _process(_delta: float) -> void:
	var left := Daily.seconds_until_next()
	_day.text = "Today's map: %s   %s   Next map in %d:%02d:%02d" % [
			_day.get_meta(&"title", ""), _shown_date, left / 3600, left / 60 % 60, left % 60]


func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 380
	column.add_theme_constant_override(&"separation", 12)
	parent.add_child(column)
	return column


func _text(parent: Control, text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", size)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 46
	button.pressed.connect(func() -> void: action.call())
	parent.add_child(button)
	return button
