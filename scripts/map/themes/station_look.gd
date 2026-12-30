class_name StationLook
extends MapLook
## What a polar station looks like: metal huts under rounded snowy roofs, a
## floodlit landing pad, falling snow, and mountains behind.

## Keep as many as MapGenerator.LOOKS.
const PALETTES: Array[Dictionary] = [
	{ # Polar night, with northern lights
		sky = Color(0.02, 0.04, 0.09), horizon = Color(0.09, 0.17, 0.25), ambient = Color(0.42, 0.56, 0.74), moon = Color(0.62, 0.84, 1.0), moonlight = 0.85, fog = 0.013,
		ground = Color(0.86, 0.9, 0.96), hut = Color(0.6, 0.2, 0.12), snowfall = 0.4, aurora = true},
	{ # Blizzard
		sky = Color(0.3, 0.34, 0.4), horizon = Color(0.42, 0.47, 0.54), ambient = Color(0.62, 0.68, 0.78), moon = Color(0.85, 0.91, 1.0), moonlight = 0.55, fog = 0.032,
		ground = Color(0.88, 0.91, 0.96), hut = Color(0.72, 0.5, 0.14), snowfall = 3.0, aurora = false},
	{ # Low sun
		sky = Color(0.16, 0.16, 0.28), horizon = Color(0.55, 0.36, 0.32), ambient = Color(0.6, 0.58, 0.72), moon = Color(1.0, 0.72, 0.55), moonlight = 0.85, fog = 0.014,
		ground = Color(0.93, 0.9, 0.93), hut = Color(0.2, 0.36, 0.48), snowfall = 0.5, aurora = false},
	{ # Snowy dusk
		sky = Color(0.09, 0.12, 0.2), horizon = Color(0.24, 0.3, 0.41), ambient = Color(0.52, 0.61, 0.8), moon = Color(0.76, 0.86, 1.0), moonlight = 0.85, fog = 0.022,
		ground = Color(0.88, 0.91, 0.96), hut = Color(0.27, 0.42, 0.34), snowfall = 1.0, aurora = false},
]
const SNOW := Color(0.9, 0.93, 0.98)
const FLOOD := Color(0.85, 0.94, 1.0)
const METAL := Color(0.5, 0.54, 0.58)
const DARK := Color(0.12, 0.13, 0.15)
const YELLOW := Color(0.78, 0.6, 0.1)
const ORANGE := Color(0.78, 0.33, 0.08)
const OLIVE := Color(0.3, 0.34, 0.24)
## How high each roof bulges above its walls.
const RISE := {&"living": 1.5, &"science": 1.5, &"tunnel": 0.9, &"plant": 1.3, &"wreck": 1.5}
const HULL := Color(0.8, 0.82, 0.84)
const LAMPS := {
	&"bunks": LAMP, &"mess": LAMP, &"lab": Color(0.8, 0.93, 1.0), &"radio": Color(0.7, 0.88, 1.0),
	&"tunnel": Color(1.0, 0.84, 0.6), &"generator": Color(1.0, 0.6, 0.34),
	&"fuselage": Color(1.0, 0.55, 0.4),
}
## Metres a snowflake falls each second, and how long it lasts.
const FALL := 1.4
const FLAKE_TIME := 5.0


## The middle of the landing circle, and how far it reaches.
var _pad := Vector3.ZERO
var _pad_reach := 0.0


func _init(map: MapBuilder, layout: MapLayout) -> void:
	super(map, layout, PALETTES)


# --- Rooms ---

func _build_room(i: int) -> void:
	var parts := _layout.parts(i)
	for n in parts.size():
		_build_part(i, parts[n], n == 0)


func _build_part(i: int, room: Rect2i, is_main: bool) -> void:
	var kind := _layout.kinds[i]
	var size := Vector3(room.size.x, 0, room.size.y) * CELL
	var middle := MapLayout.rect_center(room)
	_lay_floor(room, _floor(kind))
	if _layout.building_of[i] == MapLayout.OUTSIDE:
		_snowfall(middle, size - Vector3(1.6, 0, 1.6), 1.1)
		if kind == &"pad" and is_main:
			_paint_pad(middle, size)
			_build_floodlights(middle, size)
		return
	_lay_ceiling(room, HEIGHT + 0.05, 0.1, Shapes.material(METAL.lightened(0.1)))
	var along := 0 if size.x >= size.z else 2
	for n in roundi(size[along] / 3.0):
		var line: float = middle[along] + size[along] * ((n + 0.5) / roundi(size[along] / 3.0) - 0.5)
		for piece in _covered(room):
			var at := MapLayout.rect_center(piece) + Vector3.UP * (HEIGHT - 0.06)
			var reach := Vector3(piece.size.x, 0, piece.size.y) * CELL
			if absf(line - at[along]) < reach[along] / 2:
				at[along] = line
				Shapes.box(_map.ceiling, Vector3(0.14, 0.12, reach.z) if along == 0 else Vector3(reach.x, 0.12, 0.14), at, METAL.darkened(0.35))
	var color: Color = LAMPS[kind]
	for part: MeshInstance3D in [
			Shapes.cylinder(_map.ceiling, 0.2, 0.08, middle + Vector3.UP * (HEIGHT - 0.16), DARK),
			Shapes.cylinder(_map.ceiling, 0.15, 0.12, middle + Vector3.UP * (HEIGHT - 0.25), _glow(color))]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(_map, middle + Vector3.UP * (HEIGHT - 0.55), maxf(size.x, size.z) * 0.75 + 1.5, 2.2, color)
	_fill_room(middle, size, color)


func _ground(color: Color) -> Material:
	return Patterns.material(&"snow", color)


func _floor(kind: StringName) -> Material:
	match kind:
		&"pad":
			return _ground(Color(0.62, 0.65, 0.7))
		&"depot", &"ice":
			return _ground((_palette.ground as Color).darkened(0.12))
		&"bunks", &"mess":
			return Patterns.material(&"floorboards", Color(0.46, 0.36, 0.26))
		&"lab":
			return Patterns.material(&"tiles", Color(0.6, 0.66, 0.68))
	return Patterns.material(&"corrugated", METAL.darkened(0.35))


func footing(kind: StringName) -> StringName:
	match kind:
		&"", &"pad", &"depot", &"ice":
			return &"snow"
		&"bunks", &"mess":
			return &"wood"
		&"lab":
			return &"tile"
	return &"metal"


## The painted circle has been cleared of snow.
func footing_at(at: Vector3) -> StringName:
	if _pad_reach > 0.0 and Vector2(at.x - _pad.x, at.z - _pad.z).length() < _pad_reach:
		return &"concrete"
	return super(at)


func _paint_pad(middle: Vector3, size: Vector3) -> void:
	var reach := minf(size.x, size.z) * 0.36
	_pad = middle
	_pad_reach = reach
	Shapes.cylinder(_map, reach, 0.01, middle + Vector3.UP * 0.004, YELLOW)
	Shapes.cylinder(_map, reach - 0.3, 0.01, middle + Vector3.UP * 0.008, Patterns.material(&"asphalt", Color(0.27, 0.29, 0.32)))
	var front := Vector3(_layout.front.x, 0, _layout.front.y).abs()
	var side := Vector3(front.z, 0, front.x)
	for x: float in [-0.9, 0.9]:
		Shapes.box(_map, front * 3.2 + side * 0.4 + Vector3.UP * 0.01, middle + side * x + Vector3.UP * 0.012, SNOW)
	Shapes.box(_map, front * 0.4 + side * 1.4 + Vector3.UP * 0.01, middle + Vector3.UP * 0.012, SNOW)


## On two corners, inside posts that are already in the way. Opposite ones if possible, but
## never against the wall of an upper floor, which they would come through.
func _build_floodlights(middle: Vector3, size: Vector3) -> void:
	var posts: Array[Vector3] = []
	var upper := Rect2(_upper_rect().grow(1))
	for way: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1)]:
		var spot := middle + size * way / 2
		var corner := Vector2(spot.x, spot.z) / CELL
		if _has_post(Vector2i(corner.round())) and not upper.has_point(corner):
			posts.append(spot)
	for corner: Vector3 in posts.slice(0, 2):
		var inward := (middle - corner).normalized()
		Shapes.cylinder(_map, 0.09, 4.6, corner + Vector3.UP * 2.3, DARK)
		var head := Node3D.new()
		head.position = corner + inward * 0.2 + Vector3.UP * 4.6
		head.rotation.y = atan2(inward.x, inward.z)
		_map.add_child(head)
		Shapes.box(head, Vector3(0.9, 0.4, 0.2), Vector3.ZERO, DARK).rotation.x = 0.5
		var lens := Shapes.box(head, Vector3(0.8, 0.3, 0.06), Vector3(0, -0.06, 0.11), _glow(FLOOD))
		lens.rotation.x = 0.5
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light(_map, corner + inward * 0.9 + Vector3.UP * 4.3, 16.0, 3.6, FLOOD)


## True where a wall or fence meets this corner of the grid.
func _has_post(corner: Vector2i) -> bool:
	return [Vector3i(corner.x - 1, corner.y, 0), Vector3i(corner.x - 1, corner.y - 1, 0),
			Vector3i(corner.x, corner.y - 1, 1), Vector3i(corner.x - 1, corner.y - 1, 1)].any(func(edge: Vector3i) -> bool: return _layout.edges.has(edge))


func _inner_wall(kind: StringName) -> Material:
	match kind:
		&"fuselage":
			return Patterns.material(&"grain", HULL.darkened(0.12))
		&"bunks", &"mess":
			return Patterns.material(&"planks", Color(0.6, 0.47, 0.33))
		&"lab":
			return Patterns.material(&"dado", Color(0.72, 0.84, 0.9))
	return Patterns.material(&"corrugated", METAL)


# --- Outside ---

func _siding(kind: StringName) -> Material:
	if kind == &"wreck":
		return Patterns.material(&"grain", HULL)
	return Patterns.material(&"corrugated", METAL.darkened(0.1) if kind == &"tunnel" else _palette.hut)


func _trim() -> Color:
	return METAL.darkened(0.3)


func _banister() -> Color:
	return YELLOW.darkened(0.1)


func _fence(edge: Vector3i, at: Vector3, top: float) -> void:
	Shapes.box(_map, _along(edge, top - 0.1, 0.08), at + Vector3.UP * (top - 0.1) / 2, Patterns.material(&"corrugated", METAL.darkened(0.15)))
	Shapes.box(_map, _along(edge, 0.12, 0.2), at + Vector3.UP * (top - 0.06), SNOW)


func _fence_post(at: Vector3) -> void:
	Shapes.box(_map, Vector3(0.18, 1.4, 0.18), at + Vector3.UP * 0.7, YELLOW.darkened(0.2))
	Shapes.box(_map, Vector3(0.24, 0.1, 0.24), at + Vector3.UP * 1.42, SNOW)


func door(node: Node3D, width: float, height: float) -> void:
	Shapes.box(node, Vector3(width, height, 0.1), Vector3.UP * height / 2, METAL.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		for y: float in [0.08, 0.92]:
			Shapes.box(node, Vector3(width, 0.14, 0.03), Vector3(0, y * height, 0.06 * side), YELLOW)
			for n in 4:
				Shapes.box(node, Vector3(0.12, 0.14, 0.032), Vector3((n - 1.5) * width / 4, y * height, 0.061 * side), DARK)
		var hub := Vector3(0, height * 0.45, 0.1 * side)
		for turn in 2:
			Shapes.box(node, Vector3(0.5, 0.05, 0.05), hub, ORANGE).rotation.z = turn * PI / 2 + 0.4
		Shapes.cylinder(node, 0.09, 0.09, hub, DARK).rotation.x = PI / 2


func _build_roof(building: Dictionary) -> void:
	_add_roof(building.kind, building.rect, true)
	for wing: Rect2i in building.wings:
		_add_roof(building.kind, wing, false)


func _add_roof(kind: StringName, rect: Rect2i, is_main: bool) -> void:
	var space := _roof_space(rect)
	var size := space.size
	var node := Node3D.new()
	node.position = Vector3(space.get_center().x, _roof_height(rect), space.get_center().y)
	if rect.size.y > rect.size.x:
		node.rotation.y = PI / 2
	_map.ceiling.add_child(node)
	var length := (size.y if rect.size.y > rect.size.x else size.x) + 0.24
	var width := (size.x if rect.size.y > rect.size.x else size.y) + 0.24
	# A bay is lower than the hut it belongs to.
	var rise: float = RISE[kind] * (1.0 if is_main else 0.7)
	_vault(node, length, width, rise, 0.0, PI, _siding(kind))
	if kind == &"wreck":
		_dress_wreck(node, length, width, rise)
		return
	_vault(node, length + 0.2, width + 0.24, rise + 0.16, PI * 0.2, PI * 0.8, _ground(SNOW))
	if kind == &"tunnel" or not is_main:
		return
	for x: float in [-0.25, 0.3]:
		Shapes.cylinder(node, 0.16, 1.2, Vector3(length * x, rise + 0.5, 0.3), METAL.darkened(0.2))
		Shapes.cylinder(node, 0.28, 0.16, Vector3(length * x, rise + 1.1, 0.3), DARK, 0.1)
	# The radar has a dome of its own on some maps.
	if kind == &"science" and _layout.plot != &"dome":
		Shapes.ball(node, 1.0, Vector3(0, rise + 0.8, 0), SNOW)
		Shapes.cylinder(node, 0.7, 0.5, Vector3(0, rise + 0.2, 0), METAL)


## The wings, tail and stripes of the aeroplane. All of it is over everyone's heads.
func _dress_wreck(node: Node3D, length: float, width: float, rise: float) -> void:
	# The tail points to where the pad runs round it.
	var pad := _layout.annexes[0][0] as Rect2i
	var towards := Vector3(pad.get_center().x * CELL, 0, pad.get_center().y * CELL) - node.position
	var tail := signf(towards.dot(node.basis.x))
	Shapes.box(node, Vector3(2.0, 3.0, 0.16), Vector3(tail * (length / 2 - 1.1), rise + 1.1, 0), ORANGE)
	Shapes.box(node, Vector3(1.4, 0.12, 6.0), Vector3(tail * (length / 2 - 0.9), rise * 0.75, 0), HULL.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		Shapes.box(node, Vector3(length, 0.18, 0.04), Vector3(0, -0.3, side * (width / 2 - 0.05)), ORANGE)
		# Windows, above the doors and right through the wall.
		var count := floori(length / 1.5)
		for n in count:
			Shapes.box(node, Vector3(0.42, 0.28, 0.3), Vector3(length * ((n + 0.5) / count - 0.5), -0.72, side * (width / 2 - 0.12)), DARK)
		# One wing still points up. The other sags, but stays above head height.
		var wing := Shapes.box(node, Vector3(2.6, 0.18, 5.0), Vector3(-tail * length * 0.12, 0.45, side * (width / 2 + 2.3)), HULL.darkened(0.08))
		wing.rotation.x = -0.16 if side > 0 else 0.05
		var engine := Shapes.cylinder(node, 0.42, 1.8, Vector3(-tail * (length * 0.12 + 0.5), 0.35, side * (width / 2 + 1.9)), METAL)
		engine.rotation.z = PI / 2


## A rounded roof whose ridge runs along local X, between two angles.
func _vault(parent: Node3D, length: float, width: float, rise: float, from: float, to: float, look: Material) -> void:
	const STEPS := 10
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS:
		var a := lerpf(from, to, float(i) / STEPS)
		var b := lerpf(from, to, float(i + 1) / STEPS)
		var p := Vector3(0, sin(a) * rise, -cos(a) * width / 2)
		var q := Vector3(0, sin(b) * rise, -cos(b) * width / 2)
		var half := Vector3.RIGHT * length / 2
		var out := Vector3(0, sin((a + b) / 2) * width / 2, -cos((a + b) / 2) * rise).normalized()
		_face(tool, p - half, p + half, q + half, out)
		_face(tool, p - half, q + half, q - half, out)
		var foot := sin(from) * rise
		for side: float in [-1.0, 1.0]:
			_face(tool, Vector3(0, foot, 0) + half * side, p + half * side, q + half * side, Vector3.RIGHT * side)
	tool.set_material(look)
	var roof := MeshInstance3D.new()
	roof.mesh = tool.commit()
	parent.add_child(roof)


## A triangle seen from the side that out points to, whichever way it is given.
func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var points := [a, b, c] if (b - a).cross(c - a).dot(out) < 0 else [a, c, b]
	for point: Vector3 in points:
		tool.set_normal(out)
		tool.add_vertex(point)


# --- Props ---

func prop(node: Node3D, kind: StringName) -> Vector3:
	match kind:
		&"lamp":
			Shapes.cylinder(node, 0.09, 4.2, Vector3(0, 2.1, 0), DARK)
			var drift := Shapes.ball(node, 0.5, Vector3(0, 0, 0), SNOW)
			drift.scale = Vector3(1, 0.4, 1)
			Shapes.box(node, Vector3(0.8, 0.1, 0.3), Vector3(0.3, 4.2, 0), DARK)
			Shapes.box(node, Vector3(0.6, 0.06, 0.24), Vector3(0.36, 4.13, 0), _glow(FLOOD)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_light(node, Vector3(0.4, 3.9, 0), 12.0, 2.0, FLOOD)
			return Vector3(0.3, 4.2, 0.3)
		&"radome":
			_radome(node)
			return Vector3(7.0, 6.0, 7.0)
		&"stack", &"stack_lamp":
			_stack(node, kind == &"stack_lamp")
			return Vector3(2.98, 4.0, 1.48)
		&"seats":
			for z: float in [-0.3, 0.3]:
				Shapes.box(node, Vector3(0.55, 0.14, 0.52), Vector3(0, 0.45, z), Color(0.2, 0.27, 0.4))
				Shapes.box(node, Vector3(0.14, 0.8, 0.52), Vector3(-0.3, 0.8, z), Color(0.2, 0.27, 0.4))
				Shapes.box(node, Vector3(0.16, 0.2, 0.36), Vector3(-0.31, 1.15, z), SNOW.darkened(0.15))
			Shapes.box(node, Vector3(0.5, 0.38, 0.9), Vector3(0, 0.19, 0), DARK)
			return Vector3(0.85, 1.25, 1.15)
		&"engine":
			Shapes.cylinder(node, 0.6, 2.0, Vector3(0, 0.55, 0), HULL).rotation.z = PI / 2
			Shapes.cylinder(node, 0.62, 0.2, Vector3(0.95, 0.55, 0), ORANGE).rotation.z = PI / 2
			Shapes.cylinder(node, 0.5, 0.06, Vector3(1.06, 0.55, 0), DARK).rotation.z = PI / 2
			for turn in 4:
				Shapes.box(node, Vector3(0.05, 1.0, 0.14), Vector3(1.1, 0.55, 0), METAL).rotation.x = turn * PI / 4 + 0.2
			return Vector3(2.3, 1.15, 1.25)
		&"wreckage":
			for n in 5:
				var sheet := Shapes.box(node, Vector3(0.9 - n * 0.1, 0.05, 0.7), Vector3((_hash(n, 3) - 0.5) * 0.3, 0.12 + n * 0.17, (_hash(n, 4) - 0.5) * 0.3), HULL if n % 2 == 0 else ORANGE.darkened(0.2))
				sheet.rotation = Vector3(_hash(n, 1) - 0.5, n * 1.1, _hash(n, 2) - 0.5)
			return Vector3(1.1, 0.95, 1.1)
		&"snowcat":
			_snowcat(node)
			return Vector3(2.8, 1.75, 1.4)
		&"sled":
			for z: float in [-0.4, 0.4]:
				Shapes.box(node, Vector3(2.4, 0.08, 0.1), Vector3(0, 0.06, z), DARK)
				Shapes.box(node, Vector3(0.4, 0.08, 0.1), Vector3(1.28, 0.17, z), DARK).rotation.z = 0.6
				for x: float in [-0.8, 0.0, 0.8]:
					Shapes.box(node, Vector3(0.07, 0.26, 0.07), Vector3(x, 0.2, z), METAL)
			Shapes.box(node, Vector3(2.2, 0.07, 1.0), Vector3(0, 0.36, 0), Patterns.material(&"planks", TIMBER.lightened(0.2)))
			Shapes.box(node, Vector3(0.9, 0.5, 0.8), Vector3(-0.5, 0.64, 0), OLIVE)
			Shapes.box(node, Vector3(0.7, 0.36, 0.7), Vector3(0.45, 0.57, 0), ORANGE)
			Shapes.box(node, Vector3(0.94, 0.06, 0.84), Vector3(-0.5, 0.92, 0), SNOW)
			return Vector3(2.7, 0.95, 1.1)
		&"drums":
			for spot: Array in [[Vector3(-0.3, 0.45, -0.25), ORANGE], [Vector3(0.32, 0.45, -0.1), Color(0.2, 0.32, 0.42)], [Vector3(-0.05, 0.45, 0.35), ORANGE.darkened(0.2)]]:
				Shapes.cylinder(node, 0.28, 0.9, spot[0], spot[1])
				for y: float in [-0.15, 0.15, 0.43]:
					Shapes.cylinder(node, 0.295, 0.04, (spot[0] as Vector3) + Vector3.UP * y, (spot[1] as Color).darkened(0.3))
			return Vector3(1.2, 0.92, 1.2)
		&"crates":
			Shapes.box(node, Vector3(1.0, 0.6, 0.9), Vector3(-0.05, 0.3, 0.05), OLIVE)
			Shapes.box(node, Vector3(1.04, 0.07, 0.94), Vector3(-0.05, 0.48, 0.05), OLIVE.darkened(0.35))
			Shapes.box(node, Vector3(0.75, 0.45, 0.6), Vector3(0.02, 0.83, 0), OLIVE.lightened(0.12)).rotation.y = 0.35
			return Vector3(1.15, 1.05, 1.15)
		&"fuel_tank":
			Shapes.cylinder(node, 0.55, 2.4, Vector3(0, 0.85, 0), SNOW.darkened(0.15)).rotation.z = PI / 2
			for x: float in [-0.8, 0.0, 0.8]:
				Shapes.cylinder(node, 0.57, 0.08, Vector3(x, 0.85, 0), ORANGE).rotation.z = PI / 2
			for x: float in [-0.8, 0.8]:
				Shapes.box(node, Vector3(0.16, 0.5, 1.0), Vector3(x, 0.25, 0), DARK)
			Shapes.cylinder(node, 0.1, 0.2, Vector3(0.3, 1.48, 0), DARK)
			return Vector3(2.5, 1.5, 1.15)
		&"container":
			Shapes.box(node, Vector3(2.8, 1.85, 1.3), Vector3(0, 0.98, 0), Patterns.material(&"corrugated", Color(0.22, 0.38, 0.5)))
			for x: float in [-1.4, 1.4]:
				for z: float in [-0.65, 0.65]:
					Shapes.box(node, Vector3(0.1, 1.95, 0.1), Vector3(x, 0.98, z), Color(0.16, 0.28, 0.38))
			Shapes.box(node, Vector3(2.75, 0.1, 1.25), Vector3(0, 1.95, 0), SNOW)
			return Vector3(2.92, 2.0, 1.42)
		&"suits":
			Shapes.box(node, Vector3(1.1, 0.06, 0.5), Vector3(0, 1.85, 0), METAL)
			for x: float in [-0.52, 0.52]:
				Shapes.box(node, Vector3(0.06, 1.85, 0.4), Vector3(x, 0.93, 0), METAL)
			for n in 3:
				var x := (n - 1) * 0.32
				var cloth: Color = [ORANGE, Color(0.7, 0.12, 0.1), ORANGE.darkened(0.15)][n]
				Shapes.box(node, Vector3(0.26, 0.7, 0.34), Vector3(x, 1.38, 0), cloth)
				Shapes.box(node, Vector3(0.22, 0.6, 0.24), Vector3(x, 0.75, 0), cloth.darkened(0.3))
				Shapes.box(node, Vector3(0.24, 0.16, 0.38), Vector3(x, 0.1, 0), DARK)
			return Vector3(1.15, 1.9, 0.55)
		&"bunk":
			for y: float in [0.4, 1.3]:
				Shapes.box(node, Vector3(2.2, 0.08, 0.95), Vector3(0, y, 0), METAL.darkened(0.2))
				Shapes.box(node, Vector3(2.1, 0.14, 0.88), Vector3(0, y + 0.11, 0), Color(0.6, 0.6, 0.56))
				Shapes.box(node, Vector3(1.3, 0.05, 0.94), Vector3(0.35, y + 0.2, 0), Color(0.22, 0.3, 0.42) if y < 1.0 else Color(0.42, 0.2, 0.16))
				Shapes.box(node, Vector3(0.36, 0.12, 0.6), Vector3(-0.8, y + 0.24, 0), SNOW)
			_legs(node, Vector3(2.2, 1.75, 0.95), 0.07, METAL.darkened(0.35))
			return Vector3(2.3, 1.75, 1.05)
		&"heater":
			Shapes.cylinder(node, 0.38, 1.0, Vector3(0, 0.62, 0), DARK)
			Shapes.box(node, Vector3(0.3, 0.24, 0.78), Vector3(0, 0.55, 0), _glow(Color(1.0, 0.35, 0.1)))
			_waver(_light(node, Vector3(0, 0.6, 0.55), 3.5, 0.7, Color(1.0, 0.45, 0.16)), 5)
			Shapes.cylinder(node, 0.09, HEIGHT - 1.1, Vector3(0, HEIGHT / 2 + 0.55, 0), DARK.lightened(0.1))
			Shapes.box(node, Vector3(0.9, 0.08, 0.9), Vector3(0, 0.05, 0), METAL.darkened(0.3))
			return Vector3(0.9, 1.15, 0.9)
		&"table":
			Shapes.box(node, Vector3(2.2, 0.07, 0.8), Vector3(0, 0.8, 0), Patterns.material(&"floorboards", Color(0.55, 0.42, 0.28)))
			_legs(node, Vector3(2.0, 0.8, 0.65), 0.07, METAL.darkened(0.3))
			for z: float in [-0.55, 0.55]:
				Shapes.box(node, Vector3(2.0, 0.06, 0.24), Vector3(0, 0.46, z), Patterns.material(&"floorboards", Color(0.5, 0.38, 0.26)))
				for x: float in [-0.8, 0.8]:
					Shapes.box(node, Vector3(0.07, 0.44, 0.2), Vector3(x, 0.22, z), METAL.darkened(0.3))
			for x: float in [-0.7, 0.1, 0.65]:
				Shapes.cylinder(node, 0.05, 0.1, Vector3(x, 0.89, 0.12 * signf(x)), Color(0.65, 0.2, 0.15))
			return Vector3(2.25, 0.9, 1.35)
		&"stores":
			for y: float in [0.15, 0.65, 1.15, 1.65]:
				Shapes.box(node, Vector3(2.4, 0.05, 0.6), Vector3(0, y, 0), METAL)
				for n in 9:
					Shapes.cylinder(node, 0.1, 0.22, Vector3((n - 4) * 0.25, y + 0.14, 0.1 * (n % 2)), [Color(0.6, 0.18, 0.14), Color(0.7, 0.58, 0.25), Color(0.25, 0.42, 0.3)][int(_hash(n, roundi(y * 20)) * 3)])
			_legs(node, Vector3(2.35, 1.95, 0.55), 0.05, METAL.darkened(0.3))
			return Vector3(2.45, 1.95, 0.65)
		&"bench":
			Shapes.box(node, Vector3(2.4, 0.07, 0.9), Vector3(0, 0.88, 0), SNOW.darkened(0.2))
			_legs(node, Vector3(2.2, 0.88, 0.75), 0.07, METAL.darkened(0.3))
			Shapes.box(node, Vector3(0.7, 0.5, 0.7), Vector3(-0.75, 0.6, 0), METAL)
			Shapes.box(node, Vector3(0.46, 0.34, 0.06), Vector3(0.1, 1.12, 0), DARK)
			Shapes.box(node, Vector3(0.4, 0.27, 0.07), Vector3(0.1, 1.13, 0), _glow(Color(0.1, 0.35, 0.45)))
			Shapes.box(node, Vector3(0.34, 0.03, 0.25), Vector3(0.75, 0.93, 0.1), Color(0.8, 0.78, 0.66)).rotation.y = 0.4
			return Vector3(2.45, 1.0, 0.95)
		&"ice_cores":
			_legs(node, Vector3(2.4, 1.5, 0.7), 0.07, METAL.darkened(0.3))
			for row in 3:
				Shapes.box(node, Vector3(2.45, 0.05, 0.75), Vector3(0, 0.3 + row * 0.45, 0), METAL)
				for n in 3:
					Shapes.cylinder(node, 0.1, 2.3, Vector3(0, 0.43 + row * 0.45, (n - 1) * 0.23), Color(0.55, 0.78, 0.9).darkened(0.12 * ((n + row) % 3))).rotation.z = PI / 2
			return Vector3(2.5, 1.5, 0.8)
		&"specimen":
			# Something the drill brought up.
			Shapes.cylinder(node, 0.5, 0.35, Vector3(0, 0.18, 0), DARK)
			Shapes.cylinder(node, 0.5, 0.2, Vector3(0, 2.0, 0), DARK)
			Shapes.cylinder(node, 0.42, 1.55, Vector3(0, 1.12, 0), _tank())
			var body := Shapes.ball(node, 0.2, Vector3(0.02, 1.15, 0), Color(0.12, 0.22, 0.14))
			body.scale = Vector3(1, 2.1, 0.8)
			Shapes.ball(node, 0.15, Vector3(-0.02, 1.62, 0.02), Color(0.12, 0.22, 0.14))
			return Vector3(1.0, 2.1, 1.0)
		&"console":
			Shapes.box(node, Vector3(2.5, 0.85, 0.8), Vector3(0, 0.43, 0), OLIVE.darkened(0.2))
			Shapes.box(node, Vector3(2.5, 0.8, 0.4), Vector3(0, 1.25, 0), OLIVE)
			for side: float in [-1.0, 1.0]:
				for n in 3:
					Shapes.cylinder(node, 0.16, 0.03, Vector3((n - 1) * 0.8, 1.38, side * 0.21), _glow([Color(0.15, 0.55, 0.25), Color(0.6, 0.4, 0.1), Color(0.15, 0.55, 0.25)][n])).rotation.x = PI / 2
				for n in 9:
					Shapes.box(node, Vector3(0.06, 0.06, 0.05), Vector3((n - 4) * 0.26, 1.02, side * 0.21), _glow(Color(0.8, 0.15, 0.1)) if n % 4 == 0 else METAL)
			return Vector3(2.55, 1.65, 0.85)
		&"server":
			Shapes.box(node, Vector3(0.9, 1.95, 0.8), Vector3(0, 0.98, 0), DARK)
			for z: float in [-0.41, 0.41]:
				for n in 7:
					Shapes.box(node, Vector3(0.76, 0.18, 0.02), Vector3(0, 0.3 + n * 0.24, z), DARK.lightened(0.15))
					Shapes.box(node, Vector3(0.05, 0.04, 0.03), Vector3(0.28 - 0.1 * (n % 3), 0.3 + n * 0.24, z), _glow(Color(0.1, 0.8, 0.3) if n % 3 else Color(0.9, 0.4, 0.1)))
			return Vector3(0.95, 1.95, 0.88)
		&"genset":
			Shapes.box(node, Vector3(2.6, 0.18, 1.1), Vector3(0, 0.09, 0), DARK)
			Shapes.box(node, Vector3(1.4, 0.95, 0.9), Vector3(-0.5, 0.65, 0), YELLOW)
			for z: float in [-0.46, 0.46]:
				for n in 5:
					Shapes.box(node, Vector3(1.1, 0.06, 0.03), Vector3(-0.5, 0.4 + n * 0.12, z), DARK)
			Shapes.cylinder(node, 0.4, 0.9, Vector3(0.7, 0.62, 0), METAL.darkened(0.1)).rotation.z = PI / 2
			Shapes.box(node, Vector3(0.3, 0.5, 0.5), Vector3(0.75, 1.15, 0), OLIVE)
			Shapes.cylinder(node, 0.08, HEIGHT - 1.1, Vector3(-0.8, HEIGHT / 2 + 0.55, 0.2), DARK.lightened(0.1))
			return Vector3(2.65, 1.4, 1.15)
	push_error("The station has no prop called %s" % kind)
	return Vector3.ONE


static var _tank_glass: StandardMaterial3D
static func _tank() -> StandardMaterial3D:
	if _tank_glass == null:
		_tank_glass = StandardMaterial3D.new()
		_tank_glass.albedo_color = Color(0.3, 0.95, 0.55, 0.35)
		_tank_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tank_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _tank_glass


func round_props() -> Array:
	return [&"radome"]


## A white ball of panels on a round base, with a red light on top.
func _radome(node: Node3D) -> void:
	Shapes.cylinder(node, 3.5, 1.3, Vector3(0, 0.65, 0), Patterns.material(&"corrugated", _palette.hut))
	Shapes.cylinder(node, 3.55, 0.16, Vector3(0, 1.3, 0), METAL.darkened(0.3))
	Shapes.ball(node, 3.5, Vector3(0, 2.7, 0), HULL.lightened(0.3))
	# Seams between the panels.
	for turn in 6:
		var seam := Shapes.cylinder(node, 3.52, 0.05, Vector3(0, 2.7, 0), METAL)
		seam.rotation = Vector3(PI / 2, turn * PI / 6, 0)
	Shapes.cylinder(node, 3.53, 0.06, Vector3(0, 2.7, 0), METAL)
	Shapes.ball(node, 0.14, Vector3(0, 6.3, 0), _glow(Color(1.0, 0.12, 0.08)))
	for way: float in [-1.0, 1.0]:
		Shapes.box(node, Vector3(0.5, 0.2, 0.14), Vector3(0, 1.62, way * 3.4), _glow(FLOOD)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Two containers, one on the other and not quite in line.
func _stack(node: Node3D, has_lamp: bool) -> void:
	const PAINTS: Array[Color] = [Color(0.22, 0.38, 0.5), Color(0.55, 0.2, 0.13), Color(0.55, 0.47, 0.2), Color(0.25, 0.4, 0.3)]
	var salt := roundi(node.position.x * 3 + node.position.z * 5)
	for level in 2:
		var paint := PAINTS[int(_hash(salt, level + 1) * 4)]
		var slide := (0.03 if _hash(level, salt) > 0.5 else -0.03) * level
		Shapes.box(node, Vector3(2.88, 1.85, 1.36), Vector3(slide, 0.97 + level * 1.95, 0), Patterns.material(&"corrugated", paint))
		for x: float in [-1.42, 1.42]:
			for z: float in [-0.67, 0.67]:
				Shapes.box(node, Vector3(0.1, 1.94, 0.1), Vector3(x + slide, 0.97 + level * 1.95, z), paint.darkened(0.35))
	Shapes.box(node, Vector3(2.86, 0.1, 1.34), Vector3(0, 3.93, 0), SNOW)
	if has_lamp:
		for side: float in [-1.0, 1.0]:
			Shapes.box(node, Vector3(0.6, 0.24, 0.1), Vector3(0, 3.6, side * 0.74), _glow(FLOOD)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_light(node, Vector3(0, 3.4, side * 1.0), 11.0, 2.0, FLOOD)


func _snowcat(node: Node3D) -> void:
	for z: float in [-0.5, 0.5]:
		Shapes.box(node, Vector3(2.7, 0.42, 0.36), Vector3(0, 0.26, z), DARK)
		for x: float in [-0.95, -0.32, 0.32, 0.95]:
			Shapes.cylinder(node, 0.17, 0.4, Vector3(x, 0.24, z), METAL.darkened(0.2)).rotation.x = PI / 2
	Shapes.box(node, Vector3(2.4, 0.4, 0.95), Vector3(0, 0.66, 0), ORANGE)
	Shapes.box(node, Vector3(1.2, 0.8, 1.15), Vector3(0.25, 1.2, 0), ORANGE)
	Shapes.box(node, Vector3(0.04, 0.46, 0.98), Vector3(0.86, 1.3, 0), DARK)
	for z: float in [-0.58, 0.58]:
		Shapes.box(node, Vector3(0.9, 0.42, 0.03), Vector3(0.25, 1.32, z), DARK)
	Shapes.box(node, Vector3(1.24, 0.1, 1.2), Vector3(0.25, 1.65, 0), SNOW)
	Shapes.box(node, Vector3(0.1, 0.5, 1.36), Vector3(1.34, 0.4, 0), YELLOW)


# --- Weather and land ---

func _build_land() -> void:
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var side := Vector3(front.z, 0, front.x)
	var extent := Vector3(_layout.size.x, 0, _layout.size.y) * CELL
	var middle := extent / 2
	var bounds := _layout.rooms[0]
	for i in _layout.rooms.size():
		for part in _layout.parts(i):
			if not MapLayout.is_upstairs(part.position):
				bounds = bounds.merge(part)
	var from := Vector3(bounds.position.x, 0, bounds.position.y) * CELL
	var to := Vector3(bounds.end.x, 0, bounds.end.y) * CELL
	# Snow falls in a ring around the huts, never through a roof.
	const BAND := 13.0
	var wide := Vector3(to.x - from.x + BAND * 2, 0, BAND - 1.0)
	var deep := Vector3(BAND - 1.0, 0, to.z - from.z)
	_snowfall(Vector3(middle.x, 0, from.z - 1.0 - wide.z / 2), wide, 0.7)
	_snowfall(Vector3(middle.x, 0, to.z + 1.0 + wide.z / 2), wide, 0.7)
	_snowfall(Vector3(from.x - 1.0 - deep.x / 2, 0, middle.z), deep, 0.7)
	_snowfall(Vector3(to.x + 1.0 + deep.x / 2, 0, middle.z), deep, 0.7)
	if _palette.aurora:
		_build_aurora(middle)
	var reach := extent.length() / 2
	for i in 34:
		var angle := i * TAU / 34 + _hash(i, 1) * 0.12
		var out := Vector3(cos(angle), 0, sin(angle))
		var drift := Shapes.ball(_map, 1.0, middle + out * (reach + 4.0 + 22.0 * _hash(i, 2)), _ground(_palette.ground))
		drift.scale = Vector3(3.0 + 4.0 * _hash(i, 3), 0.5 + 0.9 * _hash(i, 4), 2.0 + 3.0 * _hash(i, 5))
		drift.rotation.y = 0.6
		if i % 2 == 0:
			_mountain(middle + out * (reach + 48.0 + 14.0 * _hash(i, 6)), i)
	var gate := middle + front * (absf(extent.dot(front)) / 2)
	# Flags mark the way out, for when nothing else can be seen.
	for n in 6:
		for way: float in [-1.0, 1.0]:
			var at := gate + front * (1.0 + n * 5.0) + side * way * 3.0
			Shapes.cylinder(_map, 0.04, 2.0, at + Vector3.UP, DARK)
			Shapes.box(_map, Vector3(0.4, 0.26, 0.04), at + Vector3(0.22, 1.85, 0), ORANGE)
	_mast(gate + side * 15.0 + front * 1.0)
	if _layout.plot != &"plane":
		_wreck(gate - side * 15.0 + front * 6.0)


## Flakes over open ground only: size is the area they fall on.
func _snowfall(at: Vector3, size: Vector3, density: float) -> void:
	const TOP := 9.0
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(size.x / 2, TOP / 2, size.z / 2)
	fall.direction = Vector3(0.12, -1, 0.05)
	fall.spread = 3.0
	fall.initial_velocity_min = FALL * 0.7
	fall.initial_velocity_max = FALL * 1.2
	fall.gravity = Vector3.ZERO
	fall.scale_min = 0.5
	var snow := GPUParticles3D.new()
	snow.process_material = fall
	snow.draw_pass_1 = _flake()
	snow.amount = maxi(8, roundi(size.x * size.z * density * _palette.snowfall))
	snow.lifetime = FLAKE_TIME
	snow.preprocess = FLAKE_TIME
	snow.position = at + Vector3.UP * TOP / 2
	snow.visibility_aabb = AABB(-Vector3(size.x, TOP * 2.6, size.z) / 2 - Vector3.ONE, Vector3(size.x, TOP * 2.6, size.z) + Vector3.ONE * 2)
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map.add_child(snow)


static var _flake_mesh: QuadMesh
static func _flake() -> QuadMesh:
	if _flake_mesh == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.78, 0.84, 0.94)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		_flake_mesh = QuadMesh.new()
		_flake_mesh.size = Vector2(0.045, 0.045)
		_flake_mesh.material = mat
	return _flake_mesh


## Curtains of light, far beyond the fog.
func _build_aurora(middle: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var toward := atan2(_layout.front.y, _layout.front.x)
	for band in 3:
		for i in 48:
			var ends := []
			for n: int in [i, i + 1]:
				var angle := toward + (n / 48.0 - 0.5) * 2.6 + band * 0.25
				var away := 105.0 + band * 16.0 + sin(n * 0.42 + band * 2.0) * 10.0
				var foot := middle + Vector3(cos(angle) * away, 30.0 + band * 10.0 + sin(n * 0.3 + band) * 4.5, sin(angle) * away)
				var strength := pow(sin(n / 48.0 * PI), 3.0) * (0.3 + 0.2 * sin(n * 0.9 + band))
				ends.append([foot, foot + Vector3.UP * (21.0 + 6.0 * sin(n * 0.7)), Color(0.12, 0.9, 0.5, strength), Color(0.35, 0.2, 0.8, 0.0)])
			for corner: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				tool.set_color(ends[corner[0]][2 + corner[1]])
				tool.add_vertex(ends[corner[0]][corner[1]])
	tool.set_material(mat)
	var lights := MeshInstance3D.new()
	lights.mesh = tool.commit()
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map.add_child(lights)


func _mountain(at: Vector3, i: int) -> void:
	var height := 14.0 + 16.0 * _hash(i, 7)
	var radius := 12.0 + 8.0 * _hash(i, 8)
	var rock: Color = (_palette.horizon as Color).lerp(Color(0.2, 0.22, 0.27), 0.5)
	Shapes.cylinder(_map, radius, height, at + Vector3.UP * (height / 2 - 1.0), rock, 0.0)
	Shapes.cylinder(_map, radius * 0.52, height * 0.51, at + Vector3.UP * (height * 0.745 - 0.95), _palette.ground, 0.0)


func _mast(at: Vector3) -> void:
	for level in 7:
		Shapes.box(_map, Vector3(1.3 - level * 0.13, 0.08, 1.3 - level * 0.13), at + Vector3.UP * (1.0 + level * 2.0), METAL.darkened(0.3))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := Shapes.box(_map, Vector3(0.12, 14.4, 0.12), at + Vector3(x * 0.38, 7.2, z * 0.38), Color(0.6, 0.14, 0.1))
			leg.rotation = Vector3(-z * 0.033, 0, x * 0.033)
	Shapes.cylinder(_map, 0.05, 4.0, at + Vector3.UP * 16.2, METAL)
	var beacon := Shapes.ball(_map, 0.22, at + Vector3.UP * 14.6, _glow(Color(1.0, 0.1, 0.05)))
	var blink := beacon.create_tween().set_loops()
	blink.tween_interval(1.4)
	blink.tween_callback(beacon.hide)
	blink.tween_interval(1.0)
	blink.tween_callback(beacon.show)


## The last plane in never left.
func _wreck(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation = Vector3(0.12, 0.7, 0.16)
	_map.add_child(node)
	var paint := Color(0.62, 0.64, 0.66)
	Shapes.cylinder(node, 1.1, 8.0, Vector3(0, 0.9, 0), paint).rotation.z = PI / 2
	Shapes.cylinder(node, 1.1, 3.0, Vector3(5.5, 0.9, 0), paint, 0.35).rotation.z = -PI / 2
	Shapes.box(node, Vector3(1.4, 2.6, 0.16), Vector3(6.3, 2.5, 0), ORANGE)
	Shapes.box(node, Vector3(1.1, 0.14, 4.4), Vector3(6.3, 1.4, 0), paint)
	Shapes.box(node, Vector3(1.9, 0.2, 7.0), Vector3(-0.8, 1.7, 4.0), paint.darkened(0.1)).rotation.x = -0.1
	Shapes.box(node, Vector3(8.0, 0.24, 0.05), Vector3(0, 1.1, 1.1), ORANGE)
	for x: float in [-2.6, -1.4, -0.2, 1.0]:
		Shapes.box(node, Vector3(0.45, 0.45, 0.06), Vector3(x, 1.45, 0.96), DARK)
