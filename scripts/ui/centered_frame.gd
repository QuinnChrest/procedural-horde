class_name CenteredFrame
extends Control
## Fills the screen up to a width, then stays in the middle, so nothing ends up far
## out at the sides of a very wide screen.

var _widest: float


func _init(widest: float) -> void:
	_widest = widest
	mouse_filter = MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_bottom = 1.0


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var half := minf(get_viewport_rect().size.x, _widest) / 2
	offset_left = -half
	offset_right = half
