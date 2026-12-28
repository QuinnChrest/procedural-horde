class_name RunPanel
extends CanvasLayer
## The panel over a run: the pause menu, and the results when it ends.

signal resume_pressed
signal again_pressed
signal leave_pressed

var _title: Label
var _detail: Label
var _boards: BoardsView
var _resume: Button
var _again: Button
var _volume: VolumeSlider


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
	_boards = BoardsView.new()
	column.add_child(_boards)
	_volume = VolumeSlider.new()
	_volume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_volume)
	_resume = _button(column, "Resume", resume_pressed)
	_again = _button(column, "Play again", again_pressed)
	_button(column, "Leave", leave_pressed)
	hide()


func open_pause(is_solo: bool) -> void:
	_title.text = "Paused" if is_solo else "Menu"
	_detail.text = "" if is_solo else "The game keeps running for everyone."
	_boards.hide()
	_volume.show()
	_resume.show()
	_again.hide()
	show()


func open_results(game: GameMatch, board: Leaderboard, online: OnlineBoard) -> void:
	var player := game.state.players[game.local_id()]
	_title.text = "You reached round %d" % game.state.round_number
	_detail.text = "Score %d     Kills %d     Headshots %d\n%s" % [player.earned, player.kills, player.headshots,
			"%s, %s" % [game.layout.title, game.config.date] if game.config.daily else "Practice run: not on the leaderboards"]
	_boards.visible = game.config.daily
	if game.config.daily:
		_boards.show_day(board, online, game.config.date)
	_resume.hide()
	_volume.hide()
	_again.visible = game.is_host()
	show()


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
