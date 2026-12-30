class_name SettingsList
extends TabContainer
## Every setting the player can change. There is one in the menu and one in the
## pause panel, so it shows the current values each time it appears.

const LABEL_WIDTH := 150
const VALUE_WIDTH := 60

var _display: OptionButton
var _fov: HSlider
var _sensitivity: HSlider
var _invert_x: CheckButton
var _invert_y: CheckButton
var _show_fps: CheckButton
var _shape: OptionButton
var _color: ColorPickerButton
var _size: HSlider
var _thickness: HSlider
var _gap: HSlider
var _outline: CheckButton


func _init() -> void:
	custom_minimum_size.x = 440
	# Keeps the same height on every tab.
	use_hidden_tabs_for_min_size = true
	_add_general(_page("General"))
	_add_crosshair(_page("Crosshair"))
	_page("Controls").add_child(KeyBinds.new())
	_show_current()
	visibility_changed.connect(_show_current)


func _add_general(page: Control) -> void:
	page.add_child(VolumeSlider.new())
	_display = OptionButton.new()
	for title in DisplayMode.TITLES:
		_display.add_item(title)
	_display.tooltip_text = "A borderless window fills the screen too, and lets you switch to other programs faster."
	_add_row(page, "Display", _display)
	_display.item_selected.connect(func(index: int) -> void: DisplayMode.choose(index as DisplayMode.Mode))
	_fov = _slider(page, "Field of view", ViewSettings.MIN_FOV, ViewSettings.MAX_FOV, 1.0, "%d°")
	_fov.tooltip_text = "Measured from top to bottom. Wider screens also see more at the sides."
	_sensitivity = _slider(page, "Mouse sensitivity", ViewSettings.MIN_SENSITIVITY, ViewSettings.MAX_SENSITIVITY, 0.05, "%.2f")
	_invert_x = _switch(page, "Invert mouse left/right (X)")
	_invert_y = _switch(page, "Invert mouse up/down (Y)")
	_show_fps = _switch(page, "Show FPS")
	_fov.value_changed.connect(func(value: float) -> void:
		ViewSettings.fov = value
		if is_inside_tree():
			get_tree().set_group(ViewSettings.CAMERAS, &"fov", value)
		ViewSettings.save())
	_sensitivity.value_changed.connect(func(value: float) -> void:
		ViewSettings.sensitivity = value
		ViewSettings.save())
	_invert_x.toggled.connect(func(is_on: bool) -> void:
		ViewSettings.invert_x = is_on
		ViewSettings.save())
	_invert_y.toggled.connect(func(is_on: bool) -> void:
		ViewSettings.invert_y = is_on
		ViewSettings.save())
	_show_fps.toggled.connect(func(is_on: bool) -> void:
		ViewSettings.show_fps = is_on
		ViewSettings.save())


func _add_crosshair(page: Control) -> void:
	_add_preview(page)
	_shape = OptionButton.new()
	for title in Crosshair.TITLES:
		_shape.add_item(title)
	_add_row(page, "Shape", _shape)
	_color = ColorPickerButton.new()
	_color.edit_alpha = false
	_color.custom_minimum_size.y = 30
	_add_row(page, "Colour", _color)
	_size = _slider(page, "Size", Crosshair.MIN_SIZE, Crosshair.MAX_SIZE, 1.0, "%d")
	_thickness = _slider(page, "Thickness", Crosshair.MIN_THICKNESS, Crosshair.MAX_THICKNESS, 1.0, "%d")
	_gap = _slider(page, "Gap in the middle", 0.0, Crosshair.MAX_GAP, 1.0, "%d")
	_outline = _switch(page, "Black outline")
	_shape.item_selected.connect(_restyle.bind("shape"))
	_color.color_changed.connect(_restyle.bind("color"))
	_size.value_changed.connect(_restyle.bind("size"))
	_thickness.value_changed.connect(_restyle.bind("thickness"))
	_gap.value_changed.connect(_restyle.bind("gap"))
	_outline.toggled.connect(_restyle.bind("outline"))
	var reset := Button.new()
	reset.text = "Reset crosshair"
	reset.pressed.connect(func() -> void:
		Crosshair.style = Crosshair.DEFAULTS.duplicate()
		_crosshair_changed())
	page.add_child(reset)


## Half dark and half light, as a crosshair has to show up against both.
func _add_preview(page: Control) -> void:
	var halves := HBoxContainer.new()
	halves.custom_minimum_size.y = 90
	halves.add_theme_constant_override(&"separation", 0)
	page.add_child(halves)
	for color: Color in [Color(0.13, 0.15, 0.14), Color(0.62, 0.6, 0.55)]:
		var half := ColorRect.new()
		half.color = color
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		halves.add_child(half)
		var place := Control.new()
		place.set_anchors_preset(Control.PRESET_FULL_RECT)
		half.add_child(place)
		place.add_child(Crosshair.new())


func _restyle(value: Variant, key: String) -> void:
	Crosshair.style[key] = value
	_crosshair_changed()


func _crosshair_changed() -> void:
	Crosshair.save()
	_show_current()
	if is_inside_tree():
		get_tree().call_group(Crosshair.GROUP, &"queue_redraw")


func _show_current() -> void:
	var style := Crosshair.style
	_display.select(DisplayMode.mode)
	for pair: Array in [[_fov, ViewSettings.fov], [_sensitivity, ViewSettings.sensitivity],
			[_size, style.size], [_thickness, style.thickness], [_gap, style.gap]]:
		var slider: HSlider = pair[0]
		slider.set_value_no_signal(pair[1])
		_show_value(slider)
	_invert_x.set_pressed_no_signal(ViewSettings.invert_x)
	_invert_y.set_pressed_no_signal(ViewSettings.invert_y)
	_show_fps.set_pressed_no_signal(ViewSettings.show_fps)
	_shape.select(style.shape)
	# Setting the same colour again would disturb a picker that is in use.
	if _color.color != style.color:
		_color.color = style.color
	_outline.set_pressed_no_signal(style.outline)
	_set_used(_thickness, Crosshair.has_lines())
	_set_used(_gap, Crosshair.has_gap())


## Greys out a slider that does nothing for the chosen shape.
func _set_used(slider: HSlider, is_used: bool) -> void:
	slider.editable = is_used
	(slider.get_parent() as Control).modulate.a = 1.0 if is_used else 0.4


func _show_value(slider: HSlider) -> void:
	var value: Label = slider.get_meta(&"value")
	value.text = slider.get_meta(&"format") % slider.value


func _page(title: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = title
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 6)
	margin.add_child(page)
	return page


func _add_row(page: Control, title: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	page.add_child(row)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = LABEL_WIDTH
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row


func _slider(page: Control, title: String, low: float, high: float, step: float, format: String) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.custom_minimum_size = Vector2(200, 30)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := _add_row(page, title, slider)
	var value := Label.new()
	value.custom_minimum_size.x = VALUE_WIDTH
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	slider.set_meta(&"value", value)
	slider.set_meta(&"format", format)
	slider.value_changed.connect(func(_value: float) -> void: _show_value(slider))
	return slider


func _switch(page: Control, title: String) -> CheckButton:
	var button := CheckButton.new()
	button.text = title
	page.add_child(button)
	return button
