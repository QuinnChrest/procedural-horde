class_name HospitalLook
extends MapLook
## What a hospital looks like: brick outside, tiles and failing strip lights
## inside, more floors overhead, and a dark town past the car park.

## Keep as many as MapGenerator.LOOKS.
const PALETTES: Array[Dictionary] = [
	{ # Midnight
		sky = Color(0.03, 0.04, 0.09), horizon = Color(0.13, 0.16, 0.24), ambient = Color(0.45, 0.52, 0.68), moon = Color(0.66, 0.76, 1.0), moonlight = 0.7, fog = 0.012,
		ground = Color(0.2, 0.21, 0.23), brick = Color(0.5, 0.27, 0.22), tile = Color(0.68, 0.86, 0.8)},
	{ # City glow
		sky = Color(0.1, 0.06, 0.08), horizon = Color(0.42, 0.25, 0.16), ambient = Color(0.62, 0.54, 0.54), moon = Color(1.0, 0.78, 0.6), moonlight = 0.55, fog = 0.014,
		ground = Color(0.24, 0.22, 0.21), brick = Color(0.62, 0.54, 0.42), tile = Color(0.88, 0.82, 0.66)},
	{ # Before the storm
		sky = Color(0.09, 0.13, 0.12), horizon = Color(0.25, 0.33, 0.29), ambient = Color(0.5, 0.62, 0.56), moon = Color(0.76, 0.95, 0.85), moonlight = 0.55, fog = 0.018,
		ground = Color(0.19, 0.22, 0.2), brick = Color(0.4, 0.42, 0.4), tile = Color(0.64, 0.8, 0.66)},
	{ # Grey morning
		sky = Color(0.3, 0.33, 0.37), horizon = Color(0.45, 0.47, 0.5), ambient = Color(0.62, 0.66, 0.72), moon = Color(0.88, 0.91, 0.96), moonlight = 0.5, fog = 0.022,
		ground = Color(0.27, 0.28, 0.29), brick = Color(0.52, 0.3, 0.25), tile = Color(0.74, 0.8, 0.84)},
]
const TUBE := Color(0.82, 0.93, 1.0)
const WHITE := Color(0.84, 0.86, 0.86)
const CONCRETE := Color(0.55, 0.55, 0.53)
const STEEL := Color(0.55, 0.59, 0.62)
const DARK := Color(0.12, 0.13, 0.15)
const RED := Color(0.75, 0.08, 0.07)
const GREEN := Color(0.25, 0.42, 0.37)
const GLASS := Color(0.08, 0.11, 0.15)
const PAINT := Color(0.72, 0.6, 0.15)
## How much of the bay's front is a gate, about as wide as the road outside.
const GATEWAY := 6.0
const LEAF := Color(0.16, 0.24, 0.13)
## Height of the floors above the ground floor.
const UPSTAIRS := 6.4
## One room in this many has a failing light.
const FLICKER := 3


func _init(map: MapBuilder, layout: MapLayout) -> void:
	super(map, layout, PALETTES)


# --- Rooms ---

func _build_room(i: int) -> void:
	for part in _layout.parts(i):
		_build_part(i, part)
	if _layout.kinds[i] == &"open_ward":
		_hang_curtain_rails(_layout.rooms[i])


func _build_part(i: int, room: Rect2i) -> void:
	var kind := _layout.kinds[i]
	var size := Vector3(room.size.x, 0, room.size.y) * CELL
	var middle := MapLayout.rect_center(room)
	_lay_floor(room, _floor(kind))
	if _layout.building_of[i] == MapLayout.OUTSIDE:
		if kind == &"bay" and room == _layout.rooms[i]:
			_paint_parking(middle, size)
		return
	_lay_ceiling(room, HEIGHT + 0.05, 0.1, Patterns.material(&"tiles", Color(0.7, 0.72, 0.7)))
	var along := 0 if size.x >= size.z else 2
	var count := maxi(1, roundi(size[along] / 5.0))
	var strip := Vector3(1.5, 0.06, 0.28) if along == 0 else Vector3(0.28, 0.06, 1.5)
	# Each strip lights its own part of the room. Together they are as bright as one was.
	var reach := maxf(size[along] / count, size[2 - along]) * 0.75 + 2.0
	for n in count:
		var at := middle + Vector3.UP * (HEIGHT - 0.03)
		at[along] += size[along] * ((n + 0.5) / count - 0.5)
		Shapes.box(_map.ceiling, strip + Vector3(0.1, 0, 0.1), at + Vector3.UP * 0.015, STEEL)
		var tube := Shapes.box(_map.ceiling, strip, at + Vector3.DOWN * 0.03, _glow(TUBE))
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := _light(_map, at + Vector3.DOWN * 0.45, reach, 1.6 if count == 1 else 1.2, TUBE)
		if i % FLICKER == 1 and n == 0:
			_flicker(lamp, tube, i)
	_fill_room(middle, size, TUBE)


## Dips now and then, without going out, and too slowly to be a strobe.
func _flicker(lamp: OmniLight3D, tube: MeshInstance3D, salt: int) -> void:
	var full := lamp.light_energy
	var steps := lamp.create_tween().set_loops()
	for n in 5:
		steps.tween_interval(1.0 + 4.0 * _hash(salt, n))
		steps.tween_callback(func() -> void:
			lamp.light_energy = full * 0.45
			tube.visible = false)
		steps.tween_interval(0.12 + 0.2 * _hash(n, salt))
		steps.tween_callback(func() -> void:
			lamp.light_energy = full
			tube.visible = true)


func _floor(kind: StringName) -> Material:
	match kind:
		&"bay":
			return _ground(Color(0.3, 0.31, 0.33))
		&"garden":
			return Patterns.material(&"grass", Color(0.2, 0.27, 0.15))
		&"corridor", &"reception":
			return Patterns.material(&"checks", Color(0.66, 0.7, 0.68))
		&"theatre", &"morgue":
			return Patterns.material(&"tiles", Color(0.5, 0.57, 0.57))
	return Patterns.material(&"tiles", (_palette.tile as Color).darkened(0.35))


func _ground(color: Color) -> Material:
	return Patterns.material(&"asphalt", color)


func footing(kind: StringName) -> StringName:
	match kind:
		&"", &"bay":
			return &"concrete"
		&"garden":
			return &"grass"
	return &"tile"


## Parking spaces as wide as the ambulance's, on both sides of it for as far as the bay
## goes, closed at the back and open towards the road.
func _paint_parking(middle: Vector3, size: Vector3) -> void:
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var side := Vector3(absf(front.z), 0, absf(front.x))
	var parked := _layout.props.filter(func(prop: Dictionary) -> bool: return prop.kind == &"ambulance")
	var cells: Array = parked[0].cells
	var at := (MapLayout.cell_center(cells[0]) + MapLayout.cell_center(cells[-1])) / 2
	var width := HospitalPlan.PARKING * CELL
	var length := HospitalPlan.AMBULANCE.y * CELL + 0.6
	var reach := size.dot(side) / 2
	var from := (at - middle).dot(side) - width / 2
	while from - width > -reach:
		from -= width
	var to := from
	while to + width < reach:
		to += width
	var across := middle + front * (at - middle).dot(front) + Vector3.UP * 0.005
	for n in roundi((to - from) / width) + 1:
		Shapes.box(_map, front.abs() * length + side * 0.12 + Vector3.UP * 0.01, across + side * (from + n * width), PAINT)
	Shapes.box(_map, side * (to - from + 0.12) + front.abs() * 0.12 + Vector3.UP * 0.01, across + side * (from + to) / 2 - front * length / 2, PAINT)


func _inner_wall(kind: StringName) -> Material:
	match kind:
		&"theatre", &"morgue":
			return Patterns.material(&"tiles", _palette.tile)
	return Patterns.material(&"dado", (_palette.tile as Color).lerp(Color(0.95, 0.93, 0.86), 0.55))


# --- Outside ---

func _siding(_kind: StringName) -> Material:
	return Patterns.material(&"brick", _palette.brick)


## A curtain on a frame, shut, with folds in it.
func _hedge(edge: Vector3i, at: Vector3, top: float) -> void:
	var across := Vector3.RIGHT if edge.z == 0 else Vector3.BACK
	var along := Vector3(across.z, 0, across.x)
	Shapes.box(_map, _along(edge, 0.05, 0.05), at + Vector3.UP * top, STEEL)
	for n in 6:
		var fold := across * (0.035 if n % 2 == 0 else -0.035)
		Shapes.box(_map, along * CELL / 6 + across.abs() * 0.07 + Vector3.UP * (top - 0.2), at + fold + along * ((n + 0.5) / 6 - 0.5) * CELL + Vector3.UP * (top / 2 + 0.06),
				GREEN.lightened(0.3 if n % 2 == 0 else 0.42))
	for end: float in [-0.5, 0.5]:
		Shapes.box(_map, Vector3(0.05, top, 0.05), at + along * CELL * end + Vector3.UP * top / 2, STEEL)


func _hang_curtain_rails(room: Rect2i) -> void:
	# Two rails along the ceiling, over the ends of the bays, but not through the stairs.
	var is_long := room.size.x >= room.size.y
	var axis := 1 if is_long else 0
	for is_far: bool in [false, true]:
		var row := room
		row.size[axis] = 1
		row.position[axis] += room.size[axis] - HospitalPlan.BED_BAY_DEPTH if is_far else HospitalPlan.BED_BAY_DEPTH - 1
		for piece in _layout.without_stairs(row):
			var at := MapLayout.rect_center(piece) + (Vector3.BACK if is_long else Vector3.RIGHT) * CELL * (-0.5 if is_far else 0.5)
			Shapes.box(_map.ceiling, Vector3(piece.size.x * CELL, 0.05, 0.05) if is_long else Vector3(0.05, 0.05, piece.size.y * CELL),
					at + Vector3.UP * MapBuilder.HEDGE_HEIGHT, STEEL)


func _trim() -> Color:
	return CONCRETE


func _banister() -> Color:
	return STEEL.darkened(0.2)


## The storeys have their own rows of windows outside: see _add_roof.
func _has_outer_panes() -> bool:
	return false


## Where the road meets the bay.
func _gate() -> Vector3:
	var bay := _layout.rooms[0]
	var size := Vector3(bay.size.x, 0, bay.size.y) * CELL
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	return Vector3(bay.position.x, 0, bay.position.y) * CELL + size / 2 + front * absf(size.dot(front)) / 2


func _is_in_gateway(at: Vector3) -> bool:
	return at.distance_to(_gate()) < GATEWAY / 2


func _fence(edge: Vector3i, at: Vector3, top: float) -> void:
	if _is_in_gateway(at):
		# A steel gate, shut.
		for y: float in [0.12, top - 0.05]:
			Shapes.box(_map, _along(edge, 0.09, 0.09), at + Vector3.UP * y, STEEL.darkened(0.2))
		var along := _along(edge, 0.0, 0.0)
		for n in 6:
			Shapes.box(_map, Vector3(0.05, top - 0.15, 0.05), at + along * ((n + 0.5) / 6 - 0.5) + Vector3.UP * top / 2, STEEL.darkened(0.2))
		if top > 1.0:
			Shapes.box(_map, _along(edge, 0.2, 0.12), at + Vector3.UP * 0.75, RED)
		return
	Shapes.box(_map, _along(edge, top - 0.08, 0.2), at + Vector3.UP * (top - 0.08) / 2, _siding(&"wall"))
	Shapes.box(_map, _along(edge, 0.08, 0.3), at + Vector3.UP * (top - 0.04), CONCRETE)


func _fence_post(at: Vector3) -> void:
	if _is_in_gateway(at):
		Shapes.box(_map, Vector3(0.12, 1.25, 0.12), at + Vector3.UP * 0.63, STEEL.darkened(0.35))
		return
	Shapes.box(_map, Vector3(0.32, 1.36, 0.32), at + Vector3.UP * 0.68, _siding(&"wall"))
	Shapes.box(_map, Vector3(0.4, 0.08, 0.4), at + Vector3.UP * 1.38, CONCRETE)


func door(node: Node3D, width: float, height: float) -> void:
	if height < MapBuilder.OPENING_HEIGHT:
		Shapes.box(node, Vector3(width, height, 0.06), Vector3.UP * height / 2, DARK)
		for n in 5:
			Shapes.box(node, Vector3(width, height * 0.13, 0.09), Vector3.UP * height * (n + 0.5) / 5, RED if n % 2 == 0 else WHITE)
		return
	Shapes.box(node, Vector3(width, height, 0.1), Vector3.UP * height / 2, WHITE.darkened(0.15))
	Shapes.box(node, Vector3(0.03, height, 0.12), Vector3.UP * height / 2, DARK)
	for side: float in [-1.0, 1.0]:
		Shapes.box(node, Vector3(width, 0.32, 0.02), Vector3(0, 0.16, side * 0.055), STEEL)
		for x: float in [-1.0, 1.0]:
			Shapes.box(node, Vector3(0.26, 0.42, 0.02), Vector3(x * width / 4, height * 0.57, side * 0.055), GLASS)
			Shapes.box(node, Vector3(width * 0.38, 0.06, 0.05), Vector3(x * width / 4, height * 0.42, side * 0.07), STEEL.lightened(0.2))


func _build_roof(building: Dictionary) -> void:
	_add_roof(building.rect, building.kind == &"main")
	for wing: Rect2i in building.wings:
		_add_roof(wing, false)


## Only the main part has more floors on top.
func _add_roof(rect: Rect2i, is_main: bool) -> void:
	var size := Vector3(rect.size.x, 0, rect.size.y) * CELL
	var middle := MapLayout.rect_center(rect)
	if not is_main:
		_add_slab(rect, 0.36, HEIGHT + 0.11, HEIGHT + 0.66, CONCRETE)
		Shapes.box(_map.ceiling, Vector3(1.6, 0.9, 1.2), middle + Vector3.UP * (HEIGHT + 1.1), STEEL.darkened(0.25))
		return
	var foot := HEIGHT + 0.5
	# Solid from its ceilings up, which are a storey higher over the part you can go up to.
	var upper := _upper_rect()
	for part: Rect2i in [upper, _beside(rect, upper)]:
		if part.has_area():
			var top := _roof_height(part)
			_add_slab(part, 0.36, top + 0.11, top + 0.51, CONCRETE)
			_add_slab(part, 0.1, top + 0.5, foot + UPSTAIRS, _siding(&"main"))
	Shapes.box(_map.ceiling, size + Vector3(0.5, 0.4, 0.5), middle + Vector3.UP * (foot + UPSTAIRS + 0.2), CONCRETE)
	for dir in MapLayout.DIRS:
		var out := Vector3(dir.x, 0, dir.y)
		var side := Vector3(absf(out.z), 0, absf(out.x))
		var length := size.dot(side)
		var count := floori(length / 2.6)
		for level in 2:
			for n in count:
				var at := middle + out * (absf(size.dot(out)) / 2 + 0.11) + side * length * ((n + 0.5) / count - 0.5) + Vector3.UP * (foot + 1.6 + level * 3.1)
				var is_lit := _hash(n + level * 31, dir.x * 7 + dir.y * 13) > 0.88
				Shapes.box(_map.ceiling, side * 1.5 + Vector3.UP * 1.6 + out.abs() * 0.06, at, CONCRETE)
				Shapes.box(_map.ceiling, side * 1.3 + Vector3.UP * 1.4 + out.abs() * 0.1, at, _glow(Color(0.55, 0.5, 0.3)) if is_lit else GLASS)
	_hang_sign(middle + Vector3(_layout.front.x, 0, _layout.front.y) * (absf(size.dot(Vector3(_layout.front.x, 0, _layout.front.y))) / 2 + 0.16), foot)


## A solid block over a rectangle, sticking out all round, between two heights.
func _add_slab(rect: Rect2i, out: float, bottom: float, top: float, look: Variant) -> void:
	var space := _roof_space(rect)
	var centre := space.get_center()
	Shapes.box(_map.ceiling, Vector3(space.size.x + out, top - bottom, space.size.y + out), Vector3(centre.x, (top + bottom) / 2, centre.y), look)


## What is left of a rectangle beside a strip along one of its sides.
func _beside(whole: Rect2i, strip: Rect2i) -> Rect2i:
	var axis := 0 if whole.size.x != strip.size.x else 1
	var rest := whole
	rest.size[axis] -= strip.size[axis]
	if strip.position[axis] == whole.position[axis]:
		rest.position[axis] = strip.end[axis]
	return rest


## A lit cross and a sign over the bay.
func _hang_sign(at: Vector3, foot: float) -> void:
	var bay := _layout.rooms[0]
	var centre := Vector3(bay.get_center().x + 0.5 * (bay.size.x % 2), 0, bay.get_center().y + 0.5 * (bay.size.y % 2)) * CELL
	var node := Node3D.new()
	node.position = Vector3(centre.x if _layout.front.x == 0 else at.x, 0, centre.z if _layout.front.y == 0 else at.z)
	node.rotation.y = atan2(_layout.front.x, _layout.front.y)
	_map.ceiling.add_child(node)
	Shapes.box(node, Vector3(2.6, 2.6, 0.1), Vector3(0, foot + 4.4, 0), WHITE)
	Shapes.box(node, Vector3(2.0, 0.66, 0.1), Vector3(0, foot + 4.4, 0.05), RED)
	Shapes.box(node, Vector3(0.66, 2.0, 0.1), Vector3(0, foot + 4.4, 0.055), RED)
	Shapes.box(node, Vector3(6.0, 0.8, 0.16), Vector3(0, foot + 0.35, 0.08), RED.darkened(0.3))
	Shapes.label(node, "EMERGENCY", Vector3(0, foot + 0.35, 0.18), 150)


# --- Props ---

func prop(node: Node3D, kind: StringName) -> Vector3:
	match kind:
		&"lamp":
			Shapes.cylinder(node, 0.09, 4.2, Vector3(0, 2.1, 0), STEEL.darkened(0.45))
			Shapes.box(node, Vector3(0.36, 0.3, 0.36), Vector3(0, 0.15, 0), CONCRETE)
			Shapes.box(node, Vector3(1.1, 0.08, 0.1), Vector3(0.45, 4.15, 0), STEEL.darkened(0.45))
			Shapes.box(node, Vector3(0.6, 0.06, 0.24), Vector3(0.8, 4.08, 0), _glow(TUBE)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_light(node, Vector3(0.8, 3.8, 0), 13.0, 2.2, TUBE)
			return Vector3(0.36, 4.2, 0.36)
		&"ambulance":
			_ambulance(node)
			return Vector3(5.7, 2.7, 2.2)
		&"cave_in":
			_cave_in(node)
			return Vector3(1.5, HEIGHT, 1.5)
		&"rubble":
			for n in 7:
				var size := Vector3(0.3 + 0.35 * _hash(n, 1), 0.18 + 0.2 * _hash(n, 2), 0.3 + 0.3 * _hash(n, 3))
				var chunk := Shapes.box(node, size, Vector3((_hash(n, 4) - 0.5) * 0.7, 0.15 + 0.12 * (n / 2), (_hash(n, 5) - 0.5) * 0.7), CONCRETE.darkened(0.25 * _hash(n, 6)))
				chunk.rotation = Vector3(_hash(n, 7) - 0.5, _hash(n, 8) * 3, _hash(n, 9) - 0.5)
			return Vector3(1.2, 0.8, 1.2)
		&"barrier":
			for x: float in [-1.0, 1.0]:
				Shapes.box(node, Vector3(0.1, 1.0, 0.6), Vector3(x, 0.5, 0), STEEL.darkened(0.3))
			for n in 6:
				Shapes.box(node, Vector3(0.42, 0.28, 0.08), Vector3((n - 2.5) * 0.42, 0.85, 0), RED if n % 2 == 0 else WHITE)
			return Vector3(2.55, 1.0, 0.6)

		&"bench":
			Shapes.box(node, Vector3(2.2, 0.08, 0.5), Vector3(0, 0.48, 0), Patterns.material(&"planks", TIMBER.lightened(0.15)))
			Shapes.box(node, Vector3(2.2, 0.4, 0.07), Vector3(0, 0.82, -0.26), Patterns.material(&"planks", TIMBER.lightened(0.15)))
			for x: float in [-0.95, 0.95]:
				Shapes.box(node, Vector3(0.08, 1.0, 0.08), Vector3(x, 0.5, -0.24), DARK)
				Shapes.box(node, Vector3(0.08, 0.46, 0.08), Vector3(x, 0.23, 0.2), DARK)
			return Vector3(2.25, 1.0, 0.65)
		&"planter":
			Shapes.box(node, Vector3(1.0, 0.55, 1.0), Vector3(0, 0.28, 0), CONCRETE)
			for spot: Vector4 in [Vector4(0, 0.85, 0, 0.45), Vector4(-0.2, 0.7, 0.2, 0.3), Vector4(0.25, 0.72, -0.15, 0.3)]:
				Shapes.ball(node, spot.w, Vector3(spot.x, spot.y, spot.z), LEAF)
			return Vector3(1.05, 1.2, 1.05)
		&"statue":
			Shapes.box(node, Vector3(0.9, 0.8, 0.9), Vector3(0, 0.4, 0), CONCRETE)
			Shapes.cylinder(node, 0.34, 1.1, Vector3(0, 1.35, 0), CONCRETE.lightened(0.15), 0.18)
			Shapes.ball(node, 0.16, Vector3(0, 2.03, 0.04), CONCRETE.lightened(0.15))
			for side: float in [-1.0, 1.0]:
				Shapes.box(node, Vector3(0.12, 0.5, 0.12), Vector3(side * 0.17, 1.62, 0.14), CONCRETE.lightened(0.15)).rotation = Vector3(-0.7, 0, side * 0.4)
				Shapes.box(node, Vector3(0.5, 0.9, 0.05), Vector3(side * 0.32, 1.7, -0.2), CONCRETE.lightened(0.08)).rotation.z = side * -0.35
			return Vector3(0.95, 2.1, 0.95)
		&"gurney":
			_cot(node, 0.82)
			Shapes.box(node, Vector3(1.5, 0.14, 0.5), Vector3(0.1, 0.98, 0), WHITE)
			return Vector3(2.15, 1.05, 0.85)
		&"bed":
			_cot(node, 0.62)
			Shapes.box(node, Vector3(1.3, 0.06, 0.94), Vector3(0.32, 0.76, 0), Color(0.42, 0.6, 0.62))
			Shapes.box(node, Vector3(0.4, 0.13, 0.62), Vector3(-0.72, 0.8, 0), WHITE.lightened(0.3))
			for x: float in [-1.1, 1.1]:
				Shapes.box(node, Vector3(0.06, 0.55 if x > 0 else 0.8, 0.95), Vector3(x, 0.75, 0), STEEL.lightened(0.25))
			return Vector3(2.3, 1.1, 1.0)
		&"screen":
			for n in 3:
				var panel := Node3D.new()
				panel.position = Vector3((n - 1) * 0.86, 0, 0)
				panel.rotation.y = 0.3 if n % 2 == 0 else -0.3
				node.add_child(panel)
				Shapes.box(panel, Vector3(0.84, 1.45, 0.03), Vector3(0, 1.05, 0), GREEN.lightened(0.35))
				for x: float in [-0.43, 0.43]:
					Shapes.box(panel, Vector3(0.04, 1.85, 0.04), Vector3(x, 0.93, 0), STEEL)
			return Vector3(2.65, 1.85, 0.4)
		&"locker":
			for x: float in [-0.29, 0.29]:
				Shapes.box(node, Vector3(0.56, 1.85, 0.55), Vector3(x, 0.93, 0), GREEN)
				for z: float in [-0.285, 0.285]:
					Shapes.box(node, Vector3(0.48, 1.7, 0.02), Vector3(x, 0.93, z), GREEN.lightened(0.12))
					Shapes.box(node, Vector3(0.3, 0.1, 0.03), Vector3(x, 1.55, z), DARK)
			return Vector3(1.15, 1.85, 0.6)
		&"drip":
			for turn in 2:
				Shapes.box(node, Vector3(0.7, 0.05, 0.06), Vector3(0, 0.06, 0), STEEL).rotation.y = turn * PI / 2
			Shapes.cylinder(node, 0.025, 1.9, Vector3(0, 0.98, 0), STEEL.lightened(0.2))
			Shapes.box(node, Vector3(0.5, 0.03, 0.03), Vector3(0, 1.9, 0), STEEL.lightened(0.2))
			Shapes.box(node, Vector3(0.16, 0.28, 0.07), Vector3(0.2, 1.7, 0), Color(0.6, 0.12, 0.12))
			Shapes.box(node, Vector3(0.16, 0.28, 0.07), Vector3(-0.2, 1.7, 0), Color(0.75, 0.82, 0.8))
			return Vector3(0.6, 1.9, 0.6)
		&"trolley":
			for y: float in [0.3, 0.88]:
				Shapes.box(node, Vector3(0.95, 0.04, 0.6), Vector3(0, y, 0), STEEL.lightened(0.15))
			_legs(node, Vector3(0.9, 0.9, 0.55), 0.04, STEEL)
			Shapes.box(node, Vector3(0.4, 0.05, 0.28), Vector3(-0.18, 0.93, 0.05), WHITE)
			Shapes.cylinder(node, 0.05, 0.2, Vector3(0.25, 1.0, -0.1), Color(0.5, 0.25, 0.1))
			Shapes.cylinder(node, 0.04, 0.14, Vector3(0.35, 0.97, 0.1), Color(0.2, 0.4, 0.55))
			return Vector3(1.0, 1.05, 0.65)
		&"wheelchair":
			Shapes.box(node, Vector3(0.52, 0.07, 0.5), Vector3(0, 0.52, 0), DARK)
			Shapes.box(node, Vector3(0.07, 0.55, 0.5), Vector3(-0.27, 0.82, 0), DARK)
			Shapes.box(node, Vector3(0.3, 0.04, 0.4), Vector3(0.42, 0.14, 0), STEEL)
			for z: float in [-0.31, 0.31]:
				Shapes.cylinder(node, 0.32, 0.04, Vector3(-0.08, 0.32, z), DARK).rotation.x = PI / 2
				Shapes.cylinder(node, 0.25, 0.05, Vector3(-0.08, 0.32, z), STEEL).rotation.x = PI / 2
				Shapes.cylinder(node, 0.09, 0.04, Vector3(0.36, 0.09, z), DARK).rotation.x = PI / 2
				Shapes.box(node, Vector3(0.5, 0.05, 0.06), Vector3(0, 0.76, z), STEEL)
			return Vector3(1.0, 1.1, 0.75)
		&"operating_table":
			Shapes.box(node, Vector3(0.7, 0.12, 0.6), Vector3(0, 0.06, 0), STEEL.darkened(0.3))
			Shapes.box(node, Vector3(0.35, 0.75, 0.35), Vector3(0, 0.45, 0), STEEL)
			Shapes.box(node, Vector3(2.1, 0.12, 0.72), Vector3(0, 0.88, 0), GREEN)
			Shapes.box(node, Vector3(1.0, 0.02, 0.5), Vector3(0.1, 0.95, 0), Color(0.36, 0.05, 0.05))
			return Vector3(2.15, 0.98, 0.8)
		&"monitor":
			Shapes.box(node, Vector3(0.6, 0.85, 0.5), Vector3(0, 0.45, 0), WHITE.darkened(0.2))
			Shapes.box(node, Vector3(0.62, 0.46, 0.42), Vector3(0, 1.15, 0), DARK)
			for z: float in [-0.215, 0.215]:
				Shapes.box(node, Vector3(0.48, 0.32, 0.01), Vector3(0, 1.17, z), Color(0.02, 0.09, 0.05))
				Shapes.box(node, Vector3(0.44, 0.02, 0.02), Vector3(0, 1.15, z), _glow(Color(0.1, 0.9, 0.35)))
				Shapes.box(node, Vector3(0.03, 0.2, 0.02), Vector3(0.05, 1.2, z), _glow(Color(0.1, 0.9, 0.35)))
			return Vector3(0.7, 1.4, 0.6)
		&"slab":
			Shapes.box(node, Vector3(1.2, 0.78, 0.6), Vector3(0, 0.39, 0), Patterns.material(&"tiles", WHITE))
			Shapes.box(node, Vector3(2.3, 0.1, 0.95), Vector3(0, 0.83, 0), STEEL.lightened(0.2))
			# Someone under a sheet.
			for part: Vector4 in [Vector4(-0.8, 0.96, 0.16, 0.8), Vector4(-0.3, 0.95, 0.27, 1.6), Vector4(0.35, 0.92, 0.23, 2.4), Vector4(0.9, 0.96, 0.13, 1.0)]:
				var lump := Shapes.ball(node, part.z, Vector3(part.x, part.y, 0), WHITE)
				lump.scale = Vector3(part.w, 0.75, 1.1)
			return Vector3(2.35, 1.12, 1.0)
		&"drawers":
			Shapes.box(node, Vector3(2.6, 1.95, 0.9), Vector3(0, 0.98, 0), STEEL.darkened(0.2))
			for side: float in [-1.0, 1.0]:
				for n in 3:
					for row in 3:
						var at := Vector3((n - 1) * 0.84, 0.36 + row * 0.62, side * 0.46)
						Shapes.box(node, Vector3(0.76, 0.54, 0.03), at, STEEL.lightened(0.1))
						Shapes.box(node, Vector3(0.24, 0.05, 0.05), at + Vector3(0, 0.08, side * 0.03), DARK)
			return Vector3(2.65, 1.95, 1.0)
		&"lab_bench":
			Shapes.box(node, Vector3(2.4, 0.85, 0.85), Vector3(0, 0.43, 0), WHITE.darkened(0.15))
			Shapes.box(node, Vector3(2.5, 0.06, 0.95), Vector3(0, 0.88, 0), DARK)
			for n in 4:
				Shapes.cylinder(node, 0.05, 0.16 + 0.05 * (n % 2), Vector3(-0.8 + n * 0.17, 1.0, 0.1), [Color(0.2, 0.6, 0.3), Color(0.6, 0.2, 0.2), Color(0.25, 0.4, 0.7), Color(0.7, 0.6, 0.2)][n])
			Shapes.box(node, Vector3(0.2, 0.05, 0.26), Vector3(0.6, 0.94, 0), DARK.lightened(0.2))
			Shapes.cylinder(node, 0.04, 0.32, Vector3(0.6, 1.12, 0), WHITE).rotation.x = 0.4
			return Vector3(2.5, 0.95, 0.95)
		&"fridge":
			Shapes.box(node, Vector3(0.95, 1.95, 0.75), Vector3(0, 0.98, 0), WHITE)
			for z: float in [-0.385, 0.385]:
				Shapes.box(node, Vector3(0.8, 1.6, 0.02), Vector3(0, 1.08, z), Color(0.2, 0.3, 0.34))
				for y: float in [0.55, 0.95, 1.35]:
					Shapes.box(node, Vector3(0.7, 0.16, 0.03), Vector3(0, y, z), Color(0.45, 0.62, 0.62))
			return Vector3(1.0, 1.95, 0.8)
		&"cartons":
			for spot: Array in [[Vector3(0.7, 0.5, 0.6), Vector3(-0.2, 0.25, 0.15), 0.1], [Vector3(0.5, 0.4, 0.5), Vector3(0.36, 0.2, -0.25), 0.5], [Vector3(0.5, 0.36, 0.45), Vector3(-0.15, 0.68, 0.1), -0.3]]:
				Shapes.box(node, spot[0], spot[1], Color(0.56, 0.43, 0.28)).rotation.y = spot[2]
			return Vector3(1.25, 0.9, 1.15)
		&"desk":
			Shapes.box(node, Vector3(2.6, 1.0, 0.75), Vector3(0, 0.5, 0), Patterns.material(&"planks", Color(0.5, 0.38, 0.26)))
			Shapes.box(node, Vector3(2.75, 0.07, 0.95), Vector3(0, 1.03, 0), WHITE)
			Shapes.box(node, Vector3(0.5, 0.36, 0.06), Vector3(-0.5, 1.28, 0), DARK)
			Shapes.box(node, Vector3(0.32, 0.03, 0.24), Vector3(0.45, 1.08, 0.1), Color(0.85, 0.83, 0.7)).rotation.y = 0.3
			return Vector3(2.75, 1.1, 0.95)
		&"chairs":
			Shapes.box(node, Vector3(2.4, 0.06, 0.06), Vector3(0, 0.36, 0), STEEL.darkened(0.3))
			for n in 4:
				var x := (n - 1.5) * 0.62
				Shapes.box(node, Vector3(0.54, 0.06, 0.5), Vector3(x, 0.44, 0.03), GREEN.lightened(0.1))
				Shapes.box(node, Vector3(0.54, 0.45, 0.06), Vector3(x, 0.72, -0.23), GREEN.lightened(0.1))
			for x: float in [-1.0, 1.0]:
				Shapes.box(node, Vector3(0.07, 0.4, 0.5), Vector3(x, 0.2, 0), STEEL.darkened(0.3))
			return Vector3(2.45, 0.95, 0.65)
		&"vending":
			Shapes.box(node, Vector3(1.0, 1.95, 0.8), Vector3(0, 0.98, 0), RED.darkened(0.25))
			for z: float in [-0.41, 0.41]:
				Shapes.box(node, Vector3(0.66, 1.2, 0.02), Vector3(-0.1, 1.2, z), _glow(Color(0.3, 0.42, 0.5)))
				for y: float in [0.8, 1.1, 1.4]:
					Shapes.box(node, Vector3(0.6, 0.16, 0.03), Vector3(-0.1, y, z), Color(0.6, 0.35, 0.15))
				Shapes.box(node, Vector3(0.7, 0.2, 0.03), Vector3(-0.1, 0.35, z), DARK)
			return Vector3(1.05, 1.95, 0.88)
		&"shelves":
			for y: float in [0.15, 0.65, 1.15, 1.65]:
				Shapes.box(node, Vector3(2.5, 0.05, 0.6), Vector3(0, y, 0), STEEL)
				for n in 7:
					var pick := _hash(n, roundi(y * 20))
					Shapes.box(node, Vector3(0.22, 0.16 + 0.16 * pick, 0.4), Vector3((n - 3) * 0.34, y + 0.1 + 0.08 * pick, 0), [WHITE, Color(0.3, 0.5, 0.6), Color(0.62, 0.3, 0.22), Color(0.6, 0.6, 0.4)][int(pick * 4)])
			_legs(node, Vector3(2.45, 1.95, 0.55), 0.05, STEEL.darkened(0.3))
			return Vector3(2.55, 1.95, 0.65)
	push_error("The hospital has no prop called %s" % kind)
	return Vector3.ONE


## A steel frame on wheels, with a mattress on top at this height.
func _cot(node: Node3D, height: float) -> void:
	Shapes.box(node, Vector3(2.0, 0.12, 0.8), Vector3(0, height + 0.06, 0), WHITE.darkened(0.1))
	Shapes.box(node, Vector3(2.05, 0.06, 0.82), Vector3(0, height - 0.03, 0), STEEL)
	_legs(node, Vector3(1.7, height, 0.7), 0.05, STEEL)
	for x: float in [-0.82, 0.82]:
		for z: float in [-0.32, 0.32]:
			Shapes.cylinder(node, 0.07, 0.05, Vector3(x, 0.07, z), DARK).rotation.x = PI / 2


## Slabs, bricks and bent bars from floor to ceiling.
func _cave_in(node: Node3D) -> void:
	var salt := roundi(node.position.x * 7 + node.position.z * 13)
	# Dark behind the pieces, so that nothing shows through.
	Shapes.box(node, Vector3(1.0, HEIGHT, 1.0), Vector3.UP * HEIGHT / 2, DARK)
	for n in 34:
		var look: Variant = _siding(&"main") if n % 4 == 0 else CONCRETE.darkened(0.35 * _hash(n, salt))
		var size := Vector3(0.5 + 0.5 * _hash(salt, n), 0.22 + 0.3 * _hash(n, salt + 1), 0.4 + 0.4 * _hash(n, salt + 2))
		var angle := n * 2.4
		var chunk := Shapes.box(node, size, Vector3(cos(angle) * 0.52, 0.1 + n * HEIGHT / 35, sin(angle) * 0.52), look)
		chunk.rotation = Vector3(0.7 * (_hash(n, salt + 3) - 0.5), angle, 0.7 * (_hash(n, salt + 4) - 0.5))
	for n in 3:
		var bar := Shapes.cylinder(node, 0.02, 1.3, Vector3(0.45 - n * 0.45, 0.9 + n * 0.6, 0.0), Color(0.35, 0.2, 0.13))
		bar.rotation = Vector3(1.2, n * 2.0 + salt, 0.4)


## Broken masonry at the foot of each free gap, close to the wall and too low to matter.
func _scatter_bricks() -> void:
	for opening: Dictionary in _layout.doorways:
		if opening.edges.size() < 2:
			continue
		for edge: Vector3i in opening.edges:
			for n in 8:
				var at := MapLayout.edge_center(edge) + Vector3(_hash(n, edge.x) - 0.5, 0, _hash(edge.y, n) - 0.5) * CELL
				Shapes.box(_map, Vector3(0.24, 0.1, 0.12), at + Vector3.UP * 0.05, _siding(&"main") if n % 2 == 0 else CONCRETE).rotation.y = n * 1.3


## As big as a real one: a tall box behind a van's cab, with its nose to the road.
func _ambulance(node: Node3D) -> void:
	var van := Node3D.new()
	if node.basis.x.dot(Vector3(_layout.front.x, 0, _layout.front.y)) < 0:
		van.rotation.y = PI
	node.add_child(van)
	Shapes.box(van, Vector3(5.3, 0.3, 1.8), Vector3(-0.05, 0.42, 0), DARK)
	Shapes.box(van, Vector3(3.6, 1.95, 2.1), Vector3(-1.0, 1.5, 0), WHITE)
	Shapes.box(van, Vector3(1.15, 0.72, 1.96), Vector3(1.37, 0.86, 0), WHITE)
	Shapes.box(van, Vector3(0.95, 0.68, 1.8), Vector3(1.27, 1.55, 0), GLASS)
	Shapes.box(van, Vector3(0.95, 0.07, 1.88), Vector3(1.24, 1.92, 0), WHITE)
	Shapes.box(van, Vector3(0.85, 0.52, 1.9), Vector3(2.35, 0.76, 0), WHITE)
	# The windscreen leans back from the bonnet to the roof.
	Shapes.box(van, Vector3(0.05, 0.96, 1.74), Vector3(1.88, 1.47, 0), GLASS).rotation.z = 0.42
	Shapes.box(van, Vector3(0.05, 0.24, 1.1), Vector3(2.79, 0.8, 0), DARK)
	Shapes.box(van, Vector3(0.1, 0.18, 2.0), Vector3(2.79, 0.46, 0), STEEL.darkened(0.3))
	Shapes.box(van, Vector3(0.3, 0.16, 1.6), Vector3(0.5, 2.56, 0), RED)
	Shapes.box(van, Vector3(0.12, 0.14, 2.0), Vector3(-2.79, 0.5, 0), STEEL.darkened(0.3))
	# The back doors.
	Shapes.box(van, Vector3(0.02, 1.7, 0.03), Vector3(-2.81, 1.5, 0), DARK)
	for z: float in [-1.0, 1.0]:
		Shapes.box(van, Vector3(0.02, 0.5, 0.6), Vector3(-2.81, 1.85, z * 0.48), GLASS)
		Shapes.box(van, Vector3(0.05, 0.22, 0.05), Vector3(-2.83, 1.35, z * 0.1), STEEL)
		Shapes.box(van, Vector3(0.03, 0.3, 0.14), Vector3(-2.81, 0.85, z * 0.93), RED)
		Shapes.box(van, Vector3(0.05, 0.17, 0.26), Vector3(2.79, 0.8, z * 0.76), WHITE.lightened(0.5))
		Shapes.box(van, Vector3(3.6, 0.24, 0.02), Vector3(-1.0, 1.0, z * 1.055), RED)
		Shapes.box(van, Vector3(1.15, 0.24, 0.02), Vector3(1.37, 1.0, z * 0.985), RED)
		Shapes.box(van, Vector3(0.75, 0.22, 0.02), Vector3(-1.0, 1.75, z * 1.06), RED)
		Shapes.box(van, Vector3(0.22, 0.75, 0.02), Vector3(-1.0, 1.75, z * 1.065), RED)
		Shapes.box(van, Vector3(0.06, 0.68, 0.03), Vector3(0.85, 1.55, z * 0.9), WHITE)
		Shapes.box(van, Vector3(0.02, 1.1, 0.02), Vector3(0.84, 1.0, z * 0.985), DARK)
		Shapes.box(van, Vector3(0.16, 0.04, 0.03), Vector3(1.0, 0.84, z * 0.99), DARK)
		Shapes.box(van, Vector3(0.1, 0.26, 0.14), Vector3(1.72, 1.35, z * 1.02), DARK)
		for x: float in [-1.75, 1.95]:
			Shapes.cylinder(van, 0.4, 0.26, Vector3(x, 0.4, z * 0.94), DARK).rotation.x = PI / 2
			Shapes.cylinder(van, 0.2, 0.28, Vector3(x, 0.4, z * 0.94), STEEL).rotation.x = PI / 2


# --- Town ---

func _build_land() -> void:
	if _layout.plot == &"collapsed":
		_scatter_bricks()
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var side := Vector3(front.z, 0, front.x)
	var extent := Vector3(_layout.size.x, 0, _layout.size.y) * CELL
	var gate := _gate()
	Shapes.box(_map, front.abs() * 60 + side.abs() * 7.0 + Vector3.UP * 0.04, gate + front * 30 + Vector3.DOWN * 0.03, _ground(Color(0.15, 0.16, 0.17)))
	for n in 14:
		Shapes.box(_map, front.abs() * 1.8 + side.abs() * 0.14 + Vector3.UP * 0.01, gate + front * (3.0 + n * 4.0), Color(0.6, 0.6, 0.55))
	var paints := [Color(0.4, 0.12, 0.1), Color(0.16, 0.24, 0.36), Color(0.5, 0.5, 0.48), Color(0.2, 0.24, 0.2), Color(0.55, 0.46, 0.28)]
	for n in 12:
		var way := -1.0 if n % 2 == 0 else 1.0
		if _hash(n, 5) > 0.25:
			# Past the edge of the map, where nothing walks.
			var out := absf(extent.dot(front)) / 2 - (gate - extent / 2).dot(front) + 3.0
			_car(gate + front * (out + (n / 6) * 7.5) + side * way * (6.0 + (n / 2 % 3) * 3.4), front, paints[int(_hash(n, 9) * 5)])
	for n in 3:
		for way: float in [-1.0, 1.0]:
			_street_lamp(gate + front * (12.0 + n * 13.0) + side * way * 4.4, -side * way)
	for i in 24:
		var angle := i * TAU / 24 + _hash(i, 1) * 0.12
		var out := Vector3(cos(angle), 0, sin(angle))
		if out.dot(front) < 0.97:
			_block(extent / 2 + out * (extent.length() / 2 + 22.0 + 16.0 * _hash(i, 2)), i)
		if i % 2 == 0 and out.dot(front) < 0.9:
			_tree(extent / 2 + out.rotated(Vector3.UP, 0.13) * (extent.length() / 2 + 9.0 + 5.0 * _hash(i, 4)), 0.7 + 0.4 * _hash(i, 3), LEAF.darkened(0.2))


func _car(at: Vector3, front: Vector3, paint: Color) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = atan2(front.x, front.z) + 0.16 * (_hash(roundi(at.x), roundi(at.z)) - 0.5)
	_map.add_child(node)
	Shapes.box(node, Vector3(1.8, 0.6, 4.2), Vector3(0, 0.62, 0), paint)
	Shapes.box(node, Vector3(1.6, 0.55, 2.1), Vector3(0, 1.18, -0.2), GLASS)
	Shapes.box(node, Vector3(1.55, 0.06, 1.9), Vector3(0, 1.48, -0.2), paint)
	for x: float in [-0.85, 0.85]:
		for z: float in [-1.3, 1.3]:
			Shapes.cylinder(node, 0.34, 0.24, Vector3(x, 0.34, z), DARK).rotation.z = PI / 2


func _street_lamp(at: Vector3, over: Vector3) -> void:
	Shapes.cylinder(_map, 0.1, 6.0, at + Vector3.UP * 3.0, DARK)
	Shapes.box(_map, over.abs() * 1.6 + Vector3(0.1, 0.1, 0.1), at + over * 0.7 + Vector3.UP * 6.0, DARK)
	Shapes.box(_map, Vector3(0.5, 0.1, 0.5), at + over * 1.4 + Vector3.UP * 5.92, _glow(LAMP))


func _block(at: Vector3, i: int) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = roundi(_hash(i, 6) * 4) * PI / 2
	_map.add_child(node)
	var size := Vector3(8.0 + 6.0 * _hash(i, 7), 7.0 + 15.0 * _hash(i, 8), 8.0 + 4.0 * _hash(i, 9))
	Shapes.box(node, size, Vector3.UP * size.y / 2, (_palette.brick as Color).darkened(0.45 + 0.2 * _hash(i, 10)))
	Shapes.box(node, Vector3(2.4, 1.6, 2.4), Vector3(size.x * 0.2, size.y + 0.8, 0), DARK)
	for n in 5:
		for face: float in [-1.0, 1.0]:
			var spot := Vector3((_hash(i, n * 3 + 20) - 0.5) * (size.x - 2.0), 2.0 + floorf(_hash(i, n * 5 + 40) * (size.y - 4.0) / 3.0) * 3.0, face * (size.z / 2 + 0.02))
			Shapes.box(node, Vector3(1.1, 1.3, 0.06), spot, _glow(Color(0.5, 0.36, 0.16)) if n == 0 else GLASS.darkened(0.3))
