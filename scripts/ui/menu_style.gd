class_name MenuStyle
extends RefCounted
## How the menus look: their colours, heavy lettering, and the theme of every control.

const BLOOD := Color(0.86, 0.13, 0.09)
const BONE := Color(0.95, 0.92, 0.86)
const DIM := Color(0.95, 0.92, 0.86, 0.62)
const WARNING := Color(1.0, 0.78, 0.35)
const DARK := Color(0.03, 0.025, 0.03)

static var _heavy: Dictionary[int, FontVariation] = {}
static var _theme: Theme


## The built-in font, made heavy and narrow like a film poster.
static func heavy(size: int) -> Font:
	if not _heavy.has(size):
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.9
		font.variation_transform = Transform2D(Vector2(0.8, 0), Vector2(0, 1), Vector2.ZERO)
		# Narrower letters keep their old spacing, so close them up to match.
		font.spacing_glyph = -roundi(size * 0.07)
		_heavy[size] = font
	return _heavy[size]


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 18
	_theme.set_color(&"font_color", &"Label", BONE)
	for type: StringName in [&"Button", &"OptionButton"]:
		_theme.set_stylebox(&"normal", type, _box(Color(0, 0, 0, 0.5), Color(1, 1, 1, 0.2)))
		_theme.set_stylebox(&"hover", type, _box(Color(0.25, 0.22, 0.22, 0.7), BONE))
		_theme.set_stylebox(&"pressed", type, _box(Color(BLOOD, 0.55), BLOOD))
		_theme.set_stylebox(&"hover_pressed", type, _box(Color(BLOOD, 0.7), BLOOD))
		_theme.set_stylebox(&"disabled", type, _box(Color(1, 1, 1, 0.03)))
		_theme.set_stylebox(&"focus", type, _outline())
		_theme.set_color(&"font_color", type, BONE)
		for state: StringName in [&"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
			_theme.set_color(state, type, Color.WHITE)
	_theme.set_stylebox(&"normal", &"LineEdit", _box(Color(0, 0, 0, 0.55), Color(1, 1, 1, 0.25)))
	_theme.set_stylebox(&"focus", &"LineEdit", _box(Color(0, 0, 0, 0.0), BLOOD))
	_theme.set_color(&"font_color", &"LineEdit", Color.WHITE)
	_theme.set_color(&"caret_color", &"LineEdit", BLOOD)
	# A switch is a line of the list, not a button.
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_theme.set_stylebox(state, &"CheckButton", StyleBoxEmpty.new())
	_theme.set_stylebox(&"focus", &"CheckButton", _outline())
	_theme.set_stylebox(&"panel", &"TabContainer", _box(Color(0, 0, 0, 0.45)))
	_theme.set_stylebox(&"tab_selected", &"TabContainer", _box(Color(BLOOD, 0.75)))
	_theme.set_stylebox(&"tab_unselected", &"TabContainer", _box(Color(0, 0, 0, 0.45)))
	_theme.set_stylebox(&"tab_hovered", &"TabContainer", _box(Color(1, 1, 1, 0.15)))
	_theme.set_stylebox(&"tab_focus", &"TabContainer", _outline())
	_theme.set_color(&"font_unselected_color", &"TabContainer", DIM)
	_theme.set_stylebox(&"grabber_area", &"HSlider", _bar(BLOOD))
	_theme.set_stylebox(&"grabber_area_highlight", &"HSlider", _bar(BLOOD.lightened(0.2)))
	_theme.set_stylebox(&"slider", &"HSlider", _bar(Color(1, 1, 1, 0.18)))
	return _theme


static func label(parent: Control, text: String, size: int, color := BONE, is_heavy := false) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override(&"font_size", size)
	result.add_theme_color_override(&"font_color", color)
	# Keeps it readable over any map.
	result.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.7))
	result.add_theme_constant_override(&"shadow_offset_x", 2)
	result.add_theme_constant_override(&"shadow_offset_y", 2)
	if is_heavy:
		result.add_theme_font_override(&"font", heavy(size))
	parent.add_child(result)
	return result


## A shadow over the map that keeps words readable. It fades out between two shares of
## the way from one corner to the other.
static func shade(parent: Node, from: Vector2, to: Vector2, solid: float, clear: float, strength: float) -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([solid * 0.3, clear])
	gradient.colors = PackedColorArray([Color(DARK, strength), Color(DARK, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = from
	texture.fill_to = to
	var result := TextureRect.new()
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(result)
	return result


## Plays one of the game's own recordings. Louder or softer than it was made, in decibels.
static func sound(parent: Node, wanted: StringName, level: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(MatchSounds.files(wanted)[0])
	player.volume_db = level
	parent.add_child(player)
	return player


static func _box(color: Color, line := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = line
	box.border_width_bottom = 2 if line.a > 0.0 else 0
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


static func _outline() -> StyleBoxFlat:
	var box := _box(Color.TRANSPARENT)
	box.border_color = Color(BONE, 0.8)
	box.set_border_width_all(1)
	return box


static func _bar(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box
