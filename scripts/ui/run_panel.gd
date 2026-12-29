class_name RunPanel
extends CanvasLayer
## The panel over a run: the pause menu, and the results when it ends.

signal resume_pressed
signal again_pressed
signal new_map_pressed
signal leave_pressed

var _title: Label
var _detail: Label
var _boards: BoardsView
var _resume: Button
var _again: Button
var _new_map: Button
var _seed: Label
var _copy: Button
var _settings: SettingsList


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	center.add_child(column)
	_title = _text(column, 48)
	_detail = _text(column, 22)
	var seed_row := HBoxContainer.new()
	seed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seed_row.add_theme_constant_override(&"separation", 16)
	column.add_child(seed_row)
	_seed = _text(seed_row, 20)
	_copy = Button.new()
	_copy.pressed.connect(_copy_seed)
	seed_row.add_child(_copy)
	_boards = BoardsView.new()
	column.add_child(_boards)
	_settings = SettingsList.new()
	_settings.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_settings)
	_resume = _button(column, "Resume", resume_pressed)
	_again = _button(column, "Play again", again_pressed)
	_new_map = _button(column, "New random map (just for fun)", new_map_pressed)
	_button(column, "Leave", leave_pressed)
	hide()


func open_pause(game: GameMatch, is_solo: bool) -> void:
	_title.text = "Paused" if is_solo else "Menu"
	_detail.text = "" if is_solo else "The game keeps running for everyone."
	_show_seed(game)
	_boards.hide()
	_settings.show()
	_resume.show()
	_again.hide()
	_new_map.hide()
	show()


func open_results(game: GameMatch, board: Leaderboard, online: OnlineBoard) -> void:
	var player := game.state.players[game.local_id()]
	_title.text = "You reached round %d" % game.state.round_number
	_detail.text = "Score %d     Kills %d     Headshots %d\n%s" % [player.earned, player.kills, player.headshots,
			"%s, %s" % [game.layout.title, game.config.date if game.config.daily else "a custom map: not on the leaderboards"]]
	_show_seed(game)
	_boards.visible = game.config.daily
	if game.config.daily:
		_boards.show_day(board, online, game.config.date)
	_resume.hide()
	_settings.hide()
	_again.text = "Play again" if game.config.daily else "Play this map again"
	_again.visible = game.is_host()
	_new_map.visible = game.is_host()
	show()


func _show_seed(game: GameMatch) -> void:
	_seed.get_parent().visible = not game.is_practice()
	_seed.text = "Seed %d" % game.config.seed
	_seed.set_meta(&"seed", game.config.seed)
	_copy.text = "Copy"


func _copy_seed() -> void:
	DisplayServer.clipboard_set(str(_seed.get_meta(&"seed")))
	_copy.text = "Copied"


func _text(parent: Control, size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, pressed: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 46)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: pressed.emit())
	parent.add_child(button)
	return button
