class_name MapPicker
extends HBoxContainer
## Chooses between the ranked map of the day and a custom one, by seed.

signal changed

var _daily: Button
var _custom: Button
var _seed: LineEdit


func _init() -> void:
	add_theme_constant_override(&"separation", 12)
	var group := ButtonGroup.new()
	_daily = _choice("Today's map (leaderboards)", group)
	_custom = _choice("Custom map (just for fun)", group)
	_seed = LineEdit.new()
	_seed.max_length = Seeds.MAX_LENGTH
	_seed.placeholder_text = "Seed (leave empty for a random map)"
	_seed.custom_minimum_size.x = 330
	_seed.text_changed.connect(func(_text: String) -> void: changed.emit())
	add_child(_seed)
	_seed.hide()
	_daily.button_pressed = true
	_custom.toggled.connect(func(is_on: bool) -> void:
		_seed.visible = is_on
		changed.emit())


func is_daily() -> bool:
	return _daily.button_pressed


## The number to play, drawn afresh each time when the box is empty.
func chosen_seed() -> int:
	return Seeds.parse(_seed.text)


func choose_custom(seed_text: String) -> void:
	_seed.text = seed_text
	_custom.button_pressed = true
	changed.emit()


## For friends in the lobby, who cannot see the picker.
func summary() -> String:
	if is_daily():
		return "Today's map, for the leaderboards"
	var text := _seed.text.strip_edges()
	return "A random map, just for fun" if text == "" else "Custom map, just for fun. Seed: %s" % text


func _choice(text: String, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.custom_minimum_size = Vector2(250, 46)
	add_child(button)
	return button
