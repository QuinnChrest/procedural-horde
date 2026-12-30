class_name FarmLook
extends MapLook
## What a farm looks like: the sky, wall surfaces, roofs, furniture, and the
## fields around it. Zombies walk through the crops.

## One is drawn per map, so each day has its own light. Keep as many as
## MapGenerator.LOOKS.
const PALETTES: Array[Dictionary] = [
	{ # Clear night
		sky = Color(0.03, 0.05, 0.12), horizon = Color(0.12, 0.17, 0.3), ambient = Color(0.42, 0.5, 0.75), moon = Color(0.62, 0.74, 1.0), moonlight = 0.75, fog = 0.012,
		barn = Color(0.52, 0.12, 0.09), house = Color(0.82, 0.82, 0.78), roof = Color(0.24, 0.24, 0.3), ground = Color(0.2, 0.27, 0.15), crop = Color(0.3, 0.42, 0.16)},
	{ # Harvest dusk
		sky = Color(0.13, 0.08, 0.17), horizon = Color(0.5, 0.29, 0.2), ambient = Color(0.62, 0.55, 0.62), moon = Color(1.0, 0.74, 0.54), moonlight = 0.65, fog = 0.012,
		barn = Color(0.46, 0.15, 0.09), house = Color(0.74, 0.7, 0.58), roof = Color(0.3, 0.2, 0.17), ground = Color(0.33, 0.28, 0.13), crop = Color(0.58, 0.45, 0.18)},
	{ # Foggy dawn
		sky = Color(0.27, 0.32, 0.38), horizon = Color(0.43, 0.46, 0.47), ambient = Color(0.6, 0.66, 0.7), moon = Color(0.86, 0.9, 0.95), moonlight = 0.5, fog = 0.024,
		barn = Color(0.42, 0.17, 0.14), house = Color(0.6, 0.7, 0.68), roof = Color(0.28, 0.3, 0.3), ground = Color(0.25, 0.31, 0.21), crop = Color(0.45, 0.48, 0.24)},
	{ # First snow
		sky = Color(0.07, 0.09, 0.15), horizon = Color(0.25, 0.3, 0.4), ambient = Color(0.55, 0.62, 0.8), moon = Color(0.8, 0.87, 1.0), moonlight = 0.6, fog = 0.02,
		barn = Color(0.5, 0.13, 0.11), house = Color(0.66, 0.56, 0.42), roof = Color(0.78, 0.81, 0.88), ground = Color(0.68, 0.71, 0.78), crop = Color(0.5, 0.45, 0.33), snowy = true},
]
const TRIM := Color(0.84, 0.82, 0.76)
const PLANK := Color(0.52, 0.39, 0.26)
const FENCE := Color(0.47, 0.41, 0.33)
const STRAW := Color(0.8, 0.64, 0.3)
const METAL := Color(0.44, 0.47, 0.5)
## Rise of each roof for every metre across it.
const PITCH := {&"house": 0.4, &"barn": 0.5, &"stable": 0.34, &"coop": 0.3}
## The smallest part of a room, in cells, that has a lamp of its own.
const LAMP_AREA := 12
## How far the fields run past the edge of the map, in cells.
const PALE := Color(0.7, 0.55, 0.36)
const FIELD := 7


func _init(map: MapBuilder, layout: MapLayout) -> void:
	super(map, layout, PALETTES)
	_furniture = FarmFurniture.new(self, map, layout)


# --- Rooms ---

func _build_room(i: int) -> void:
	for part in _layout.parts(i):
		_build_part(i, part)


## One rectangle of a room. Small ones get their light from the part next to them.
func _build_part(i: int, room: Rect2i) -> void:
	var kind := _layout.kinds[i]
	var size := Vector3(room.size.x, 0, room.size.y) * CELL
	var middle := MapLayout.rect_center(room)
	_lay_floor(room, _floor(kind))
	if _layout.building_of[i] == MapLayout.OUTSIDE:
		if kind == &"garden":
			_plant_garden(room)
		return
	var hang := HEIGHT - 0.55
	if kind in FarmPlan.HOUSE:
		# Thick enough to hide the eaves where a wing's roof runs in over it.
		_lay_ceiling(room, HEIGHT, 0.2, Patterns.material(&"plaster", Color(0.6, 0.56, 0.48)))
	else:
		# Barns are open to the rafters, crossed by beams that carry the lamp.
		var along := 0 if room.size.x >= room.size.y else 2
		var beam := Vector3(size.x, 0.2, 0.16) if along == 2 else Vector3(0.16, 0.2, size.z)
		var count := maxi(1, roundi(size[along] / 6.0)) * 2 - 1
		for n in count:
			var at := middle + Vector3.UP * (HEIGHT - 0.1)
			at[along] += size[along] * ((n + 1.0) / (count + 1) - 0.5)
			Shapes.box(_map.ceiling, beam, at, TIMBER)
	if room.get_area() >= LAMP_AREA:
		Shapes.box(_map.ceiling, Vector3(0.03, 0.4, 0.03), middle + Vector3.UP * (HEIGHT - 0.3), TIMBER)
		_lantern(_map.ceiling, middle + Vector3.UP * hang)
		_waver(_light(_map, middle + Vector3.UP * (hang - 0.22), maxf(size.x, size.z) * 0.75 + 1.5, 2.2), i)
	_fill_room(middle, size, LAMP)


func _floor(kind: StringName) -> Material:
	match kind:
		&"yard":
			return Patterns.material(&"soil", Color(0.38, 0.31, 0.23).lerp(_palette.ground, 0.25))
		&"pen", &"maze":
			return Patterns.material(&"soil", Color(0.3, 0.23, 0.16))
		&"garden":
			return Patterns.material(&"soil", Color(0.26, 0.19, 0.14))
		&"kitchen", &"parlour", &"bedroom":
			return Patterns.material(&"floorboards", Color(0.5, 0.41, 0.3) if kind == &"kitchen" else Color(0.44, 0.3, 0.19))
		&"tack", &"shed":
			return Patterns.material(&"floorboards", Color(0.36, 0.3, 0.24))
	return Patterns.material(&"straw", STRAW.darkened(0.35))


## The fields.
func _ground(color: Color) -> Material:
	return Patterns.material(&"snow" if _palette.has("snowy") else &"grass", color)


func footing(kind: StringName) -> StringName:
	match kind:
		&"":
			return &"snow" if _palette.has("snowy") else &"grass"
		&"yard", &"pen", &"garden", &"maze":
			return &"dirt"
		&"kitchen", &"parlour", &"bedroom", &"tack", &"shed":
			return &"wood"
	return &"straw"


func soil() -> Material:
	return super() if _palette.has("snowy") else _ground(Color(0.24, 0.17, 0.11))


func _lantern(parent: Node3D, at: Vector3) -> void:
	# No shadows: beside its own light, a lantern would darken half the ceiling.
	for part: MeshInstance3D in [
			Shapes.cylinder(parent, 0.11, 0.05, at + Vector3.UP * 0.13, METAL.darkened(0.5)),
			Shapes.cylinder(parent, 0.11, 0.05, at + Vector3.DOWN * 0.13, METAL.darkened(0.5)),
			Shapes.cylinder(parent, 0.08, 0.22, at, _glow(LAMP))]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Walls and roofs ---

func _inner_wall(kind: StringName) -> Material:
	match kind:
		&"kitchen":
			return Patterns.material(&"clapboard", Color(0.62, 0.66, 0.56))
		&"parlour":
			return Patterns.material(&"wallpaper", Color(0.6, 0.45, 0.38))
		&"bedroom":
			return Patterns.material(&"wallpaper", Color(0.46, 0.54, 0.55))
	return Patterns.material(&"planks", PLANK)


func _fence(edge: Vector3i, at: Vector3, top: float) -> void:
	var rails := maxi(2, roundi(top / 0.31))
	for i in rails:
		Shapes.box(_map, _along(edge, 0.24, 0.05), at + Vector3.UP * (top * (i + 0.5) / rails), FENCE.darkened(0.12 * _hash(edge.x * 5 + i, edge.y * 3)))


func _fence_post(at: Vector3) -> void:
	Shapes.box(_map, Vector3(0.14, 1.42, 0.14), at + Vector3.UP * 0.71, FENCE.darkened(0.25))


## The side of a stall, or more fence if it is out of doors.
func _rail(edge: Vector3i, at: Vector3, top: float) -> void:
	if at.y > 0.0:
		super(edge, at, top)
		return
	if _layout.building_at(MapLayout.edge_cells(edge)[0]) == MapLayout.OUTSIDE:
		_fence(edge, at, top)
		return
	Shapes.box(_map, _along(edge, top - 0.12, 0.07), at + Vector3.UP * top / 2, Patterns.material(&"planks", PLANK.darkened(0.15)))
	Shapes.box(_map, _along(edge, 0.09, 0.14), at + Vector3.UP * top, TIMBER)


## Only the dark heart of it, which nobody can see through. _plant_hedges adds the corn.
func _hedge(edge: Vector3i, at: Vector3, top: float) -> void:
	var heart: Color = _palette.crop
	Shapes.box(_map, _along(edge, top - 0.3, 0.12), at + Vector3.UP * (top - 0.3) / 2, Patterns.material(&"straw", heart.darkened(0.72)))


func round_props() -> Array:
	return [&"silo"]


func _trim() -> Color:
	return TRIM


func _siding(kind: StringName) -> Material:
	match kind:
		&"house":
			return Patterns.material(&"clapboard", _palette.house)
		&"barn":
			return Patterns.material(&"planks", _palette.barn)
		&"stable":
			return Patterns.material(&"planks", Color(0.42, 0.29, 0.18))
	return Patterns.material(&"planks", Color(0.5, 0.53, 0.5))


func _lower_pane(kind: StringName) -> Vector3:
	return Vector3(0.8, 0.8, 1.3) if kind == &"house" else Vector3(0.7, 0.5, 1.5)


func _pane_chance(kind: StringName) -> float:
	return 0.55 if kind == &"house" else 0.35


func _build_roof(building: Dictionary) -> void:
	var rect: Rect2i = building.rect
	_add_roof(building.kind, rect, 0 if rect.size.x >= rect.size.y else 1, true)
	for wing: Rect2i in building.wings:
		var axis := 0 if wing.end.x == rect.position.x or wing.position.x == rect.end.x else 1
		if building.kind == &"house" and rect != _upper_rect():
			# Runs on into the main roof, as far as its ridge. The ceiling hides it.
			var reach := rect.size[axis] / 2
			wing.size[axis] += reach
			if wing.position[axis] > rect.position[axis]:
				wing.position[axis] -= reach
		_add_roof(building.kind, wing, axis, false)


## A roof with its ridge along one axis of a rectangle. Only the main one of a
## building has a chimney or a loft door.
func _add_roof(kind: StringName, rect: Rect2i, axis: int, is_main: bool) -> void:
	var space := _roof_space(rect)
	var size := space.size
	var node := Node3D.new()
	node.position = Vector3(space.get_center().x, _roof_height(rect), space.get_center().y)
	if axis == 1:
		node.rotation.y = PI / 2
	_map.ceiling.add_child(node)
	# From here on, the ridge runs along local X.
	var length := size[axis]
	var width := size[1 - axis]
	var rise: float = width * PITCH[kind]
	var angle := atan2(rise, width / 2)
	var slope := Vector2(width / 2, rise).length() + 0.18
	for side: float in [-1.0, 1.0]:
		var slab := Shapes.box(node, Vector3(length + 0.36, 0.12, slope), Vector3.ZERO, Patterns.material(&"shingles", _palette.roof))
		slab.rotation.x = angle * side
		slab.position = Vector3(0, rise + 0.08, 0) + slab.basis.z * side * slope / 2
		var gable := Shapes.gable(node, Vector3(width, rise, 0.18), Vector3(side * (length / 2 - 0.02), rise / 2, 0), _siding(kind))
		gable.rotation.y = PI / 2
		# Seen from inside, where there is no ceiling to hide it.
		Shapes.gable(node, Vector3(width, rise, 0.04), Vector3(side * (length / 2 - 0.13), rise / 2, 0), Patterns.material(&"planks", PLANK)).rotation.y = PI / 2
		if kind == &"barn" and is_main:
			# The loft door everyone draws on a barn.
			var face := side * (length / 2 + 0.09)
			Shapes.box(node, Vector3(0.05, 1.5, 1.5), Vector3(face, rise * 0.36, 0), TRIM)
			Shapes.box(node, Vector3(0.05, 1.26, 1.26), Vector3(face + side * 0.02, rise * 0.36, 0), Patterns.material(&"planks", PLANK))
			for tilt: float in [-1.0, 1.0]:
				Shapes.box(node, Vector3(0.05, 0.12, 1.75), Vector3(face + side * 0.035, rise * 0.36, 0), TRIM).rotation.x = tilt * PI / 4
	Shapes.box(node, Vector3(length + 0.38, 0.14, 0.3), Vector3(0, rise + 0.14, 0), TIMBER.darkened(0.3))
	if kind == &"house" and is_main:
		Shapes.box(node, Vector3(0.8, rise + 0.9, 0.8), Vector3(length * 0.3, (rise + 0.9) / 2 + 0.3, 0.9), Color(0.42, 0.24, 0.2))
		Shapes.box(node, Vector3(1.0, 0.16, 1.0), Vector3(length * 0.3, rise + 1.25, 0.9), Color(0.32, 0.3, 0.3))


# --- Props ---

## Fills node with the prop, and returns the size of the space it blocks.
func prop(node: Node3D, kind: StringName) -> Vector3:
	var space := _furniture.build(node, kind)
	if space != Vector3.ZERO:
		return space
	match kind:
		&"lamp":
			Shapes.box(node, Vector3(0.18, 3.4, 0.18), Vector3(0, 1.7, 0), TIMBER)
			Shapes.box(node, Vector3(0.9, 0.12, 0.12), Vector3(0.36, 3.3, 0), TIMBER)
			_lantern(node, Vector3(0.7, 2.95, 0))
			_light(node, Vector3(0.7, 2.7, 0), 12.0, 2.2)
			return Vector3(0.3, 3.4, 0.3)
		&"silo":
			_silo(node)
			for z: float in [-1.0, 1.0]:
				Shapes.box(node, Vector3(0.08, 0.08, 0.45), Vector3(0, 3.1, z * 2.3), METAL.darkened(0.4))
				_lantern(node, Vector3(0, 2.9, z * 2.45))
				_light(node, Vector3(0, 2.7, z * 2.6), 12.0, 2.0)
			return Vector3(4.2, 10.0, 4.2)
		&"haywall":
			for row in 3:
				var shift := 0.04 * (row % 2)
				Shapes.box(node, Vector3(1.5 - shift, 0.6, 1.4 + shift), Vector3(0, 0.3 + row * 0.61, 0), _hay())
			return Vector3(1.5, 1.85, 1.45)
		&"giant":
			_giant(node)
			return Vector3(0.5, 4.0, 0.5)
		&"tractor":
			_tractor(node)
			return Vector3(2.7, 1.5, 1.3)
		&"cart":
			Shapes.box(node, Vector3(2.0, 0.1, 1.1), Vector3(-0.3, 0.65, 0), PLANK)
			for z: float in [-0.55, 0.55]:
				Shapes.box(node, Vector3(2.0, 0.4, 0.06), Vector3(-0.3, 0.88, z), PLANK.darkened(0.15))
				Shapes.box(node, Vector3(1.1, 0.07, 0.07), Vector3(1.0, 0.6, z * 0.6), TIMBER).rotation.z = -0.35
				_wheel(node, 0.5, 0.1, Vector3(-0.3, 0.5, z * 1.15), TIMBER)
			Shapes.box(node, Vector3(1.8, 0.35, 0.95), Vector3(-0.3, 0.95, 0), _hay())
			return Vector3(2.6, 1.15, 1.25)
		&"bale":
			Shapes.box(node, Vector3(1.25, 0.6, 0.85), Vector3(0, 0.3, 0), _hay())
			Shapes.box(node, Vector3(0.8, 0.5, 1.1), Vector3(0.05, 0.85, 0), _hay())
			return Vector3(1.25, 1.1, 1.1)
		&"haystack":
			Shapes.box(node, Vector3(2.6, 0.7, 1.3), Vector3(0, 0.35, 0), _hay())
			Shapes.box(node, Vector3(2.0, 0.7, 1.2), Vector3(-0.2, 1.05, 0), _hay())
			Shapes.box(node, Vector3(1.1, 0.6, 1.0), Vector3(0.1, 1.7, 0), _hay())
			return Vector3(2.6, 1.9, 1.3)
		&"post":
			Shapes.box(node, Vector3(0.36, HEIGHT, 0.36), Vector3(0, HEIGHT / 2, 0), TIMBER)
			for turn in 4:
				var brace := Node3D.new()
				brace.rotation.y = turn * PI / 2
				node.add_child(brace)
				Shapes.box(brace, Vector3(0.95, 0.14, 0.14), Vector3(0.42, HEIGHT - 0.5, 0), TIMBER).rotation.z = PI / 4
			return Vector3(0.45, HEIGHT, 0.45)
		&"well":
			Shapes.cylinder(node, 0.62, 0.8, Vector3(0, 0.4, 0), Patterns.material(&"brick", Color(0.6, 0.6, 0.6)))
			Shapes.cylinder(node, 0.48, 0.02, Vector3(0, 0.81, 0), Color(0.02, 0.03, 0.05))
			for x: float in [-0.55, 0.55]:
				Shapes.box(node, Vector3(0.1, 2.0, 0.1), Vector3(x, 1.0, 0), TIMBER)
			Shapes.gable(node, Vector3(1.3, 0.5, 1.5), Vector3(0, 2.2, 0), Patterns.material(&"shingles", _palette.roof))
			return Vector3(1.2, 0.85, 1.2)
		&"trough":
			Shapes.box(node, Vector3(2.3, 0.12, 0.7), Vector3(0, 0.25, 0), PLANK.darkened(0.3))
			for z: float in [-0.35, 0.35]:
				Shapes.box(node, Vector3(2.4, 0.45, 0.08), Vector3(0, 0.42, z), PLANK.darkened(0.2))
			for x: float in [-1.17, 1.17]:
				Shapes.box(node, Vector3(0.1, 0.62, 0.8), Vector3(x, 0.31, 0), PLANK.darkened(0.35))
			Shapes.box(node, Vector3(2.25, 0.02, 0.62), Vector3(0, 0.52, 0), Color(0.12, 0.18, 0.2))
			return Vector3(2.5, 0.65, 0.85)
		&"logs":
			for row in 3:
				for n in 4 - row:
					var log_mesh := Shapes.cylinder(node, 0.17, 2.3, Vector3(0, 0.17 + row * 0.3, (n - (3 - row) / 2.0) * 0.35), TIMBER.lightened(0.08 * ((n + row) % 3)))
					log_mesh.rotation.z = PI / 2
			return Vector3(2.4, 0.95, 1.3)
		&"barrels":
			for spot: Vector3 in [Vector3(-0.3, 0.45, -0.25), Vector3(0.32, 0.45, -0.1), Vector3(-0.05, 0.45, 0.35)]:
				Shapes.cylinder(node, 0.28, 0.9, spot, PLANK.darkened(0.25))
				for y: float in [-0.25, 0.25]:
					Shapes.cylinder(node, 0.295, 0.05, spot + Vector3.UP * y, METAL.darkened(0.4))
			return Vector3(1.2, 0.92, 1.2)
		&"crates":
			Shapes.box(node, Vector3(0.9, 0.7, 0.9), Vector3(-0.1, 0.35, 0.1), Patterns.material(&"planks", PLANK.lightened(0.1)))
			Shapes.box(node, Vector3(0.6, 0.5, 0.6), Vector3(0.05, 0.95, 0), Patterns.material(&"planks", PLANK)).rotation.y = 0.4
			return Vector3(1.15, 1.2, 1.15)
		&"sacks":
			for spot: Vector3 in [Vector3(-0.3, 0.2, -0.2), Vector3(0.32, 0.2, -0.15), Vector3(0, 0.2, 0.35), Vector3(0, 0.55, 0)]:
				var sack := Shapes.ball(node, 0.36, spot, Color(0.62, 0.52, 0.36))
				sack.scale = Vector3(1, 0.62, 0.8)
			return Vector3(1.2, 0.8, 1.2)
		&"workbench":
			Shapes.box(node, Vector3(2.3, 0.12, 0.95), Vector3(0, 0.9, 0), Patterns.material(&"floorboards", PLANK))
			for x: float in [-1.0, 1.0]:
				Shapes.box(node, Vector3(0.14, 0.86, 0.85), Vector3(x, 0.43, 0), TIMBER)
			Shapes.box(node, Vector3(0.3, 0.18, 0.2), Vector3(-0.7, 1.05, 0.2), METAL.darkened(0.3))
			Shapes.box(node, Vector3(0.6, 0.03, 0.14), Vector3(0.4, 0.98, -0.1), METAL).rotation.y = 0.5
			return Vector3(2.35, 1.0, 1.0)
		&"nests":
			for row in 2:
				for n in 4:
					var at := Vector3((n - 1.5) * 0.6, 0.5 + row * 0.55, 0)
					Shapes.box(node, Vector3(0.52, 0.12, 0.6), at + Vector3.DOWN * 0.1, _hay())
					Shapes.box(node, Vector3(0.05, 0.5, 0.75), at + Vector3.LEFT * 0.3, PLANK)
				Shapes.box(node, Vector3(2.45, 0.05, 0.8), Vector3(0, 0.3 + row * 0.55, 0), PLANK)
			Shapes.box(node, Vector3(0.05, 1.5, 0.75), Vector3(1.2, 0.75, 0), PLANK)
			Shapes.box(node, Vector3(2.6, 0.06, 0.95), Vector3(0, 1.46, 0), PLANK.darkened(0.2))
			return Vector3(2.55, 1.5, 0.9)
		&"scarecrow":
			Shapes.box(node, Vector3(0.1, 1.9, 0.1), Vector3(0, 0.95, 0), TIMBER)
			Shapes.box(node, Vector3(1.4, 0.09, 0.09), Vector3(0, 1.4, 0), TIMBER)
			Shapes.box(node, Vector3(0.5, 0.7, 0.26), Vector3(0, 1.2, 0), Color(0.36, 0.2, 0.16))
			for x: float in [-0.45, 0.45]:
				Shapes.box(node, Vector3(0.45, 0.2, 0.2), Vector3(x, 1.4, 0), Color(0.36, 0.2, 0.16))
			Shapes.ball(node, 0.19, Vector3(0, 1.78, 0), Color(0.7, 0.58, 0.36))
			Shapes.cylinder(node, 0.36, 0.04, Vector3(0, 1.92, 0), STRAW.darkened(0.3))
			Shapes.cylinder(node, 0.19, 0.24, Vector3(0, 2.05, 0), STRAW.darkened(0.3), 0.12)
			return Vector3(0.6, 1.95, 0.4)
	push_error("The farm has no prop called %s" % kind)
	return Vector3.ONE


func _hay() -> Material:
	return Patterns.material(&"straw", STRAW)


## A scarecrow tall enough to see over the corn, with a lantern in its hand.
func _giant(node: Node3D) -> void:
	var coat := Color(0.3, 0.17, 0.14)
	Shapes.box(node, Vector3(0.22, 4.0, 0.22), Vector3(0, 2.0, 0), TIMBER)
	Shapes.box(node, Vector3(3.0, 0.14, 0.14), Vector3(0, 3.35, 0), TIMBER)
	Shapes.box(node, Vector3(0.95, 1.5, 0.5), Vector3(0, 2.85, 0), coat)
	for side: float in [-1.0, 1.0]:
		Shapes.box(node, Vector3(0.95, 0.36, 0.36), Vector3(side * 0.9, 3.35, 0), coat)
		Shapes.box(node, Vector3(0.4, 0.9, 0.42), Vector3(side * 0.24, 1.8, 0), coat.darkened(0.35))
		Shapes.box(node, Vector3(0.3, 0.12, 0.2), Vector3(side * 1.5, 3.35, 0), _hay())
		Shapes.box(node, Vector3(0.1, 0.07, 0.03), Vector3(side * 0.14, 4.0, 0.31), _glow(Color(1.0, 0.5, 0.12))).rotation.z = side * 0.4
	Shapes.ball(node, 0.36, Vector3(0, 3.95, 0), Color(0.7, 0.58, 0.36))
	Shapes.cylinder(node, 0.75, 0.06, Vector3(0, 4.18, 0), STRAW.darkened(0.45))
	Shapes.cylinder(node, 0.38, 0.55, Vector3(0, 4.45, 0), STRAW.darkened(0.45), 0.2)
	_lantern(node, Vector3(1.45, 2.95, 0))
	_light(node, Vector3(1.45, 2.7, 0), 13.0, 2.4)


func _wheel(node: Node3D, radius: float, width: float, at: Vector3, color: Color) -> void:
	Shapes.cylinder(node, radius, width, at, color).rotation.x = PI / 2
	Shapes.cylinder(node, radius * 0.5, width + 0.03, at, STRAW.darkened(0.2)).rotation.x = PI / 2


func _tractor(node: Node3D) -> void:
	var paint := Color(0.16, 0.36, 0.17)
	var rubber := Color(0.08, 0.08, 0.09)
	Shapes.box(node, Vector3(1.4, 0.5, 0.55), Vector3(0.45, 0.95, 0), paint)
	Shapes.box(node, Vector3(0.06, 0.4, 0.45), Vector3(1.17, 0.93, 0), METAL.darkened(0.4))
	Shapes.box(node, Vector3(1.0, 0.3, 0.6), Vector3(-0.7, 0.75, 0), paint.darkened(0.2))
	Shapes.box(node, Vector3(0.4, 0.1, 0.45), Vector3(-0.75, 1.05, 0), rubber)
	Shapes.box(node, Vector3(0.08, 0.4, 0.45), Vector3(-0.95, 1.25, 0), rubber)
	Shapes.cylinder(node, 0.2, 0.03, Vector3(-0.28, 1.35, 0), rubber).rotation.z = 0.6
	Shapes.cylinder(node, 0.045, 0.7, Vector3(0.6, 1.5, 0.15), rubber)
	for z: float in [-1.0, 1.0]:
		_wheel(node, 0.68, 0.3, Vector3(-0.7, 0.68, z * 0.5), rubber)
		_wheel(node, 0.36, 0.2, Vector3(0.85, 0.36, z * 0.45), rubber)


# --- Land ---

func _plant_garden(room: Rect2i) -> void:
	var blocked := _layout.blocked_cells()
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var cell := Vector2i(x, y)
			var at := MapLayout.cell_center(cell)
			Shapes.box(_map, Vector3(CELL, 0.1, 0.5), at + Vector3.UP * 0.03, Patterns.material(&"soil", Color(0.2, 0.14, 0.1)))
			for n in 2:
				if not blocked.has(cell) and _hash(x * 2 + n, y) > 0.3:
					var pumpkin := (room.position.x + room.position.y) % 2 == 0
					var plant := Shapes.ball(_map, 0.2, at + Vector3(n * 0.75 - 0.37, 0.16, 0),
							Color(0.75, 0.36, 0.08) if pumpkin else Color(0.34, 0.5, 0.22))
					plant.scale = Vector3(1, 0.75, 1) * (0.7 + 0.5 * _hash(x + n, y * 7))


func _build_land() -> void:
	_plant_fields()
	_plant_hedges()
	_build_landmarks()


## Crops grow right up to the farm, so the horde has to come out of them.
func _plant_fields() -> void:
	var near: Dictionary[Vector2i, bool] = {}
	for cell in _layout.indoor_cells():
		for y in range(-2, 3):
			for x in range(-2, 3):
				near[cell + Vector2i(x, y)] = true
	# Flattened where a tree came down.
	for window in _layout.windows:
		for cell: Vector2i in window.get("ramp", []):
			for aside in MapLayout.DIRS:
				near[cell + aside] = true
	var plants: Dictionary[StringName, Array] = {&"corn": [], &"wheat": [], &"pasture": []}
	var area := Rect2i(Vector2i.ZERO, _layout.size)
	var yard := Vector2(_layout.rooms[0].get_center())
	for y in range(-FIELD, area.end.y + FIELD):
		for x in range(-FIELD, area.end.x + FIELD):
			var cell := Vector2i(x, y)
			var offset := Vector2(cell) - Vector2(area.size) / 2
			var ahead := offset.dot(Vector2(_layout.front))
			# A track leads from the yard out through the fields.
			var is_track := ahead > 0 and absf((Vector2(cell) - yard).dot(Vector2(_layout.front.y, _layout.front.x))) < 1.5
			if near.has(cell) or is_track:
				continue
			var steep := offset / Vector2(area.size)
			var side := Vector2i(signi(roundi(offset.x * 100)), 0) if absf(steep.x) > absf(steep.y) else Vector2i(0, signi(roundi(offset.y * 100)))
			var crop: StringName = _layout.fields[maxi(MapLayout.DIRS.find(side), 0)]
			for n: int in {&"corn": 4, &"wheat": 5, &"pasture": 1}[crop]:
				var spot := MapLayout.cell_center(cell) + Vector3(_hash(x * 3 + n, y) - 0.5, 0, _hash(x, y * 3 + n) - 0.5) * CELL
				var height := 0.85 + 0.3 * _hash(x + n * 9, y)
				plants[crop].append(Transform3D(Basis(Vector3.UP, _hash(x, y + n) * TAU).scaled(Vector3(1, height, 1)), spot))
	for crop in plants:
		_plant(crop, plants[crop])
	var track := Vector2(_layout.front) * 40
	var length := Vector3(absf(track.x) if track.x != 0 else 3.4, 0.04, absf(track.y) if track.y != 0 else 3.4)
	var edge := (yard + Vector2(_layout.front) * (_layout.rooms[0].size.x if track.x != 0 else _layout.rooms[0].size.y) / 2) * CELL
	Shapes.box(_map, length, Vector3(edge.x + track.x / 2, -0.03, edge.y + track.y / 2), Patterns.material(&"soil", Color(0.36, 0.29, 0.21)))


## Corn packed into thick rows, inside a maze.
func _plant_hedges() -> void:
	var stalks := []
	for edge in _layout.edges:
		if _layout.edges[edge] != MapLayout.Edge.HEDGE:
			continue
		for n in 22:
			var spot := MapLayout.edge_center(edge)
			var along := ((n + 0.5) / 22 - 0.5) * CELL
			var out := (0.1 + 0.12 * _hash(n, edge.x)) * (1 if n % 2 == 0 else -1)
			spot += Vector3(out, 0, along) if edge.z == 0 else Vector3(along, 0, out)
			var height := 0.95 + 0.25 * _hash(edge.x + n * 9, edge.y)
			stalks.append(Transform3D(Basis(Vector3.UP, _hash(edge.x * 3 + n, edge.y) * TAU).scaled(Vector3(0.75, height, 0.75)), spot))
	_plant(&"corn", stalks)


func _plant(crop: StringName, spots: Array) -> void:
	if spots.is_empty():
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match crop:
		&"corn":
			for turn in 2:
				_blade(tool, turn * PI / 2, Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), Vector3(0, 2.3, 0))
			for leaf in 7:
				var y := 0.5 + leaf * 0.24
				_blade(tool, leaf * 2.4, Vector3(0, y, -0.05), Vector3(0, y + 0.06, 0.05), Vector3(0.5, y + 0.32, 0))
				_blade(tool, leaf * 2.4, Vector3(0.5, y + 0.32, 0), Vector3(0.42, y + 0.2, 0.05), Vector3(0.75, y + 0.05, 0))
		&"wheat":
			for blade in 6:
				_blade(tool, blade * 1.1, Vector3(0.08, 0, -0.03), Vector3(0.08, 0, 0.03), Vector3(0.24, 0.85, 0))
		&"pasture":
			for blade in 5:
				_blade(tool, blade * 1.3, Vector3(0.05, 0, -0.03), Vector3(0.05, 0, 0.03), Vector3(0.2, 0.35, 0))
	var color: Color = {&"corn": _palette.crop, &"wheat": STRAW.lerp(_palette.crop, 0.3), &"pasture": _palette.ground.lightened(0.1)}[crop]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	tool.set_material(mat)
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.mesh = tool.commit()
	crowd.instance_count = spots.size()
	for i in spots.size():
		crowd.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map.add_child(node)


## Lit as if facing mostly upwards, so thin leaves do not flicker dark.
func _blade(tool: SurfaceTool, turn: float, a: Vector3, b: Vector3, tip: Vector3) -> void:
	for point: Vector3 in [a, b, tip]:
		tool.set_normal(Vector3(0.3, 1, 0).rotated(Vector3.UP, turn).normalized())
		tool.add_vertex(point.rotated(Vector3.UP, turn))


## A tree that a storm snapped and threw against the house. It lies on what is left of a
## balcony, with its crown broken over the wall.
func way_up(node: Node3D) -> void:
	const BARK := Color(0.27, 0.21, 0.16)
	var from := Vector3(0, slope_at(5.2) - 0.36, 5.45)
	var to := Vector3(0, slope_at(1.0) - 0.3, 0.85)
	_limb(node, from, to, 0.42, 0.3, BARK)
	# Torn wood at the broken end, and the stump it came from.
	for n in 6:
		var turn := n * TAU / 6
		var root := from + Vector3(cos(turn) * 0.24, sin(turn) * 0.2, 0)
		_limb(node, root, root + Vector3(0, -0.12, 0.35 + 0.3 * _hash(n, 3)), 0.1, 0.01, PALE)
	var stump := Vector3(1.35, -MapLayout.STOREY, 5.9)
	_limb(node, stump, stump + Vector3(0, 0.75, 0), 0.52, 0.4, BARK)
	for n in 6:
		var turn := n * TAU / 6
		var rim := stump + Vector3(cos(turn) * 0.26, 0.7, sin(turn) * 0.26)
		_limb(node, rim, rim + Vector3(0, 0.2 + 0.45 * _hash(n, 5), 0), 0.12, 0.01, PALE)
		_limb(node, stump + Vector3.UP * 0.2, stump + Vector3(cos(turn) * 0.95, -0.05, sin(turn) * 0.95), 0.14, 0.04, BARK)
	# The balcony that caught it.
	Shapes.box(node, Vector3(2.0, 0.1, 1.05), Vector3(0, -0.06, 0.62), TIMBER)
	for x: float in [-0.92, 0.92]:
		_limb(node, Vector3(x, -MapLayout.STOREY, 1.05), Vector3(x, -0.1, 1.05), 0.07, 0.07, _trim())
		Shapes.box(node, Vector3(0.06, 0.06, 0.9), Vector3(x, 0.8, 0.6), _trim())
		for z: float in [0.2, 0.6, 1.0]:
			Shapes.box(node, Vector3(0.05, 0.8, 0.05), Vector3(x, 0.4, z), _trim())
	# Knocked off the front.
	Shapes.box(node, Vector3(1.3, 0.06, 0.06), Vector3(-1.1, 0.02 - MapLayout.STOREY, 1.9), _trim()).rotation.y = 0.5
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Boughs on both sides, clear of the way up the middle.
	for n in 10:
		var side := -1.0 if n % 2 == 0 else 1.0
		var out := 0.9 + (n / 2) * 0.55
		var root := Vector3(side * 0.2, slope_at(out) - 0.25, out)
		var tip := root + Vector3(side * (1.0 + 0.7 * _hash(n, 7)), 0.5 + 0.9 * _hash(n, 8), -0.5 - 0.5 * _hash(n, 9))
		tip.z = maxf(tip.z, 0.25)
		_limb(node, root, tip, 0.09, 0.03, BARK)
		for twig in 3:
			var at := root.lerp(tip, 0.5 + twig * 0.22)
			var end := at + Vector3(side * 0.35 * _hash(n, twig + 11), 0.45 * _hash(n, twig + 14) - 0.05, 0.5 * (_hash(n, twig + 17) - 0.4))
			end.z = maxf(end.z, 0.2)
			_limb(node, at, end, 0.03, 0.008, BARK)
			for leaf in 16:
				var turn := leaf * 2.4 + n
				var spot := end + Vector3(cos(turn) * 0.18 * _hash(leaf, n), 0.18 * (_hash(leaf + 5, n + twig) - 0.5), sin(turn) * 0.18 * _hash(leaf + 9, n))
				spot.z = maxf(spot.z, 0.22)
				var way := Vector3(cos(turn), 0.5 * _hash(leaf, twig) - 0.35, sin(turn)) * 0.17
				var broad := way.cross(Vector3.UP).normalized() * 0.055
				for point: Vector3 in [spot, spot + way * 0.5 + broad, spot + way, spot, spot + way, spot + way * 0.5 - broad]:
					leaves.set_normal(Vector3(0.3, 1, 0).rotated(Vector3.UP, turn).normalized())
					leaves.add_vertex(point)
	var foliage := StandardMaterial3D.new()
	foliage.albedo_color = (_palette.crop as Color).lerp(BARK, 0.35)
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage.roughness = 1.0
	leaves.set_material(foliage)
	var crown := MeshInstance3D.new()
	crown.mesh = leaves.commit()
	node.add_child(crown)


## A round piece of wood between two points, thinner at the far end.
func _limb(node: Node3D, from: Vector3, to: Vector3, thick: float, thin: float, look: Color) -> void:
	var limb := Shapes.cylinder(node, thick, from.distance_to(to), (from + to) / 2, look, thin)
	var way := (to - from).normalized()
	if way.dot(Vector3.UP) < 0.999:
		limb.quaternion = Quaternion(Vector3.UP, way)


## Tall things beyond reach, to find your bearings by.
func _build_landmarks() -> void:
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var side := Vector3(front.z, 0, front.x)
	var extent := Vector3(_layout.size.x, 0, _layout.size.y) * CELL
	var gate := extent / 2 + front * (absf(front.dot(extent)) / 2 + 6.0)
	# The silo stands on the barn's side of the track.
	var barn := Rect2i()
	for building in _layout.buildings:
		if building.kind == &"barn":
			barn = building.rect
	var barn_at := Vector3(barn.get_center().x, 0, barn.get_center().y) * CELL
	var towards := 1.0 if side.dot(barn_at - extent / 2) > 0 else -1.0
	if _layout.plot != &"silo":
		_silo_at(gate + side * towards * 13.0, 1.0)
		_silo_at(gate + side * towards * 17.5 + front * 1.5, 0.8)
	_windpump(gate - side * towards * 14.0 + front * 3.0)


func _silo_at(at: Vector3, scale: float) -> void:
	var node := Node3D.new()
	node.position = at
	node.scale = Vector3.ONE * scale
	_map.add_child(node)
	_silo(node)


func _silo(node: Node3D) -> void:
	Shapes.cylinder(node, 2.1, 10.0, Vector3(0, 5.0, 0), METAL.lightened(0.25))
	for ring in 9:
		Shapes.cylinder(node, 2.15, 0.12, Vector3(0, 0.6 + ring * 1.1, 0), METAL)
	Shapes.ball(node, 2.1, Vector3(0, 10.0, 0), _palette.roof.lerp(METAL, 0.5))


func _windpump(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	_map.add_child(node)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := Shapes.box(node, Vector3(0.14, 9.1, 0.14), Vector3(x * 0.65, 4.5, z * 0.65), METAL.darkened(0.3))
			leg.rotation = Vector3(-z * 0.11, 0, x * 0.11)
	for level in 4:
		var width := 2.2 - level * 0.45
		Shapes.box(node, Vector3(width, 0.1, width), Vector3(0, 1.6 + level * 2.0, 0), METAL.darkened(0.45))
	var head := Node3D.new()
	head.position = Vector3(0, 9.2, 0)
	head.rotation.y = atan2(-_layout.front.x, -_layout.front.y) + 0.5
	node.add_child(head)
	Shapes.box(head, Vector3(0.06, 0.9, 1.6), Vector3(0, 0, -1.7), METAL)
	var wheel := Node3D.new()
	wheel.position = Vector3(0, 0, 0.4)
	head.add_child(wheel)
	for blade in 12:
		var arm := Node3D.new()
		arm.rotation.z = blade * TAU / 12
		wheel.add_child(arm)
		Shapes.box(arm, Vector3(0.38, 1.5, 0.04), Vector3(0, 1.05, 0), METAL.lightened(0.15)).rotation.y = 0.4
	wheel.create_tween().set_loops().tween_property(wheel, ^"rotation:z", TAU, 9.0).from(0.0)
