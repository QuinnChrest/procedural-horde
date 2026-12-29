class_name FpsCounter
extends CanvasLayer
## Frames per second in the top right corner, over everything, when turned on.

var _text := Label.new()


func _ready() -> void:
	layer = 20
	_text.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_text.offset_left = 12
	_text.offset_right = -12
	_text.offset_top = 6
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override(&"font_size", 18)
	_text.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_text.add_theme_constant_override(&"outline_size", 5)
	add_child(_text)
	_process(0.0)


func _process(_delta: float) -> void:
	visible = ViewSettings.show_fps
	if visible:
		_text.text = "%d FPS" % Engine.get_frames_per_second()
