class_name MenuItem
extends Button
## One line of a menu: large bare words that light up and step forward when chosen, by
## mouse or by keyboard. Only one is lit at a time.

const STEP := 26.0
const TIME := 0.12
const PASSED := &"dry_fire"
const PASSED_LEVEL := -26.0
const PRESSED := &"reload_end"
const PRESSED_LEVEL := -14.0

var _box := StyleBoxFlat.new()
var _tween: Tween


func _init(title: String, font_size := 38) -> void:
	text = title.to_upper()
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	add_theme_font_override(&"font", MenuStyle.heavy(font_size))
	add_theme_font_size_override(&"font_size", font_size)
	_box.bg_color = Color(MenuStyle.BLOOD, 0.0)
	_box.border_color = Color(MenuStyle.BONE, 0.0)
	_box.border_width_left = 6
	_box.content_margin_left = 0
	_box.content_margin_right = 30
	_box.content_margin_top = 1
	_box.content_margin_bottom = 3
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		add_theme_stylebox_override(state, _box)
	add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	add_theme_color_override(&"font_color", Color(MenuStyle.BONE, 0.8))
	add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.7))
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_light.bind(true))
	focus_exited.connect(_light.bind(false))


func _ready() -> void:
	mouse_entered.connect(MenuStyle.sound(self, PASSED, PASSED_LEVEL).play)
	pressed.connect(MenuStyle.sound(self, PRESSED, PRESSED_LEVEL).play)


func _light(is_lit: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_box, ^"content_margin_left", STEP if is_lit else 0.0, TIME)
	_tween.tween_property(_box, ^"bg_color:a", 0.85 if is_lit else 0.0, TIME)
	_tween.tween_property(_box, ^"border_color:a", 1.0 if is_lit else 0.0, TIME)
