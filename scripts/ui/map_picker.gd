class_name MapPicker
extends VBoxContainer
## Chooses between the ranked map of the day and a custom one, by type and seed.

signal changed

var _daily: Button
var _custom: Button
var _options: Control
var _theme: OptionButton
var _seed: LineEdit


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	var group := ButtonGroup.new()
	_daily = _choice("Today's map", group)
	_custom = _choice("Custom map\nJust for fun", group)
	_options = HBoxContainer.new()
	_options.add_theme_constant_override(&"separation", 8)
	add_child(_options)
	_theme = OptionButton.new()
	_theme.add_item("Any type")
	for theme in MapGenerator.THEMES:
		_theme.add_item(String(theme).capitalize())
	_theme.custom_minimum_size.x = 130
	_theme.item_selected.connect(func(_index: int) -> void: changed.emit())
	_options.add_child(_theme)
	_seed = LineEdit.new()
	_seed.max_length = Seeds.MAX_LENGTH
	_seed.placeholder_text = "Seed, or empty for random"
	_seed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed.text_changed.connect(func(_text: String) -> void: changed.emit())
	_options.add_child(_seed)
	_options.hide()
	_daily.button_pressed = true
	_custom.toggled.connect(func(is_on: bool) -> void:
		_options.visible = is_on
		changed.emit())


func set_daily_title(title: String) -> void:
	_daily.text = "Today's map: %s\nCounts for the leaderboards" % title


func is_daily() -> bool:
	return _daily.button_pressed


## The number to play, drawn afresh each time when the box is empty.
func chosen_seed() -> int:
	return Seeds.with_theme(Seeds.parse(_seed.text), theme())


## The type of custom map asked for, or empty for any.
func theme() -> StringName:
	return &"" if is_daily() or _theme.selected <= 0 else MapGenerator.THEMES[_theme.selected - 1]


func choose_custom(seed_text: String, wanted := &"") -> void:
	_seed.text = seed_text
	_theme.selected = MapGenerator.THEMES.find(wanted) + 1
	_custom.button_pressed = true
	changed.emit()


## For friends in the lobby, who cannot see the picker.
func summary() -> String:
	if is_daily():
		return "Today's map, for the leaderboards"
	var text := _seed.text.strip_edges()
	var type := String(theme())
	if text == "":
		return "A random %s, just for fun" % ("map" if type == "" else type + " map")
	return "Custom %s, just for fun. Seed: %s" % ["map" if type == "" else type + " map", text]


func _choice(text: String, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 64
	add_child(button)
	return button
