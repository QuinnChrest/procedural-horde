class_name Crosshair
extends Control
## The crosshair, drawn around this node's position in the player's own style. Also
## used as the preview in the settings.

enum Shape { CROSS, CROSS_DOT, DOT, CIRCLE, CIRCLE_DOT }

const TITLES: Array[String] = ["Cross", "Cross and dot", "Dot", "Circle", "Circle and dot"]
const SECTION := "crosshair"
## Every crosshair on screen, so all of them follow a change at once.
const GROUP := &"crosshairs"
const MIN_SIZE := 2.0
const MAX_SIZE := 30.0
const MIN_THICKNESS := 1.0
const MAX_THICKNESS := 8.0
const MAX_GAP := 20.0
const OUTLINE := 1.5
const DEFAULTS := {shape = Shape.CROSS, color = Color.WHITE, size = 6.0, thickness = 2.0, gap = 0.0, outline = true}

## The player's choices, with the same keys as DEFAULTS. Sizes are in canvas pixels.
static var style := DEFAULTS.duplicate()

## Shows that a shot landed.
var is_hit := false:
	set(value):
		if is_hit != value:
			is_hit = value
			queue_redraw()


static func apply_saved() -> void:
	for key: String in DEFAULTS:
		style[key] = Settings.read(SECTION, key, DEFAULTS[key])
	style.shape = clampi(style.shape, 0, TITLES.size() - 1)
	style.size = clampf(style.size, MIN_SIZE, MAX_SIZE)
	style.thickness = clampf(style.thickness, MIN_THICKNESS, MAX_THICKNESS)
	style.gap = clampf(style.gap, 0.0, MAX_GAP)


static func save() -> void:
	for key: String in DEFAULTS:
		Settings.write(SECTION, key, style[key])


static func has_lines() -> bool:
	return style.shape != Shape.DOT


static func has_gap() -> bool:
	return style.shape in [Shape.CROSS, Shape.CROSS_DOT]


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_CENTER)
	add_to_group(GROUP)


## Hits show in red, or in white for players whose crosshair is already reddish.
func shown_color() -> Color:
	var color: Color = style.color
	if not is_hit:
		return color
	return Color.WHITE if color.r > 0.6 and color.g < 0.5 and color.b < 0.5 else Color.RED


func _draw() -> void:
	if style.outline:
		_draw_shape(Color.BLACK, OUTLINE)
	_draw_shape(shown_color(), 0.0)


## Every part is made bigger by grow, which draws the outline.
func _draw_shape(color: Color, grow: float) -> void:
	var length: float = style.size
	var thickness: float = style.thickness
	var gap: float = style.gap
	match style.shape:
		Shape.CROSS, Shape.CROSS_DOT:
			var across := Rect2(gap, -thickness / 2, length, thickness).grow(grow)
			var down := Rect2(-thickness / 2, gap, thickness, length).grow(grow)
			for arm: Rect2 in [across, down]:
				draw_rect(arm, color)
				draw_rect(Rect2(-arm.end, arm.size), color)
		Shape.CIRCLE, Shape.CIRCLE_DOT:
			draw_arc(Vector2.ZERO, length, 0.0, TAU, 48, color, thickness + grow * 2, true)
	match style.shape:
		Shape.DOT:
			draw_circle(Vector2.ZERO, length / 2 + grow, color, true, -1.0, true)
		Shape.CROSS_DOT, Shape.CIRCLE_DOT:
			draw_circle(Vector2.ZERO, maxf(thickness, 2.0) / 2 + grow, color, true, -1.0, true)
