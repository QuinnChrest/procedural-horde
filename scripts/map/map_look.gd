class_name MapLook
extends RefCounted
## What the maps of one theme look like. MapBuilder calls build, wall, post, door
## and prop. Themes fill in the empty functions here and give their palettes.
##
## Nothing here may stop anyone, except props, whose size is passed back.
## Zombies cannot see things the layout lacks, and walk through them.
## Small variations come from _hash, so everyone sees the same place.
##
## Each palette needs: sky, horizon, ambient, moon, moonlight, fog and ground.

const HEIGHT := MapBuilder.HEIGHT
const CELL := MapLayout.CELL
const LAMP := Color(1.0, 0.76, 0.46)
const TIMBER := Color(0.36, 0.25, 0.16)
const DOOR := Color(0.42, 0.27, 0.16)

## Light with no direction, against the palette's own.
const AMBIENT := 0.4
## How much brighter than white the face of a lamp is.
const GLOW := 1.8

var _map: MapBuilder
var _layout: MapLayout
var _palette: Dictionary


func _init(map: MapBuilder, layout: MapLayout, palettes: Array[Dictionary]) -> void:
	_map = map
	_layout = layout
	_palette = palettes[layout.look]


func build() -> void:
	_build_sky()
	var extent := Vector3(_layout.size.x, 0, _layout.size.y) * CELL
	Shapes.box(_map, Vector3(extent.x + 160, 0.2, extent.z + 160), extent / 2 + Vector3.DOWN * 0.14, _ground(_palette.ground))
	for i in _layout.rooms.size():
		_build_room(i)
	for building in _layout.buildings:
		_build_roof(building)
	_build_land()


# --- For themes to fill in ---

## Fills node with the prop, and returns the size of the space it blocks.
func prop(_node: Node3D, _kind: StringName) -> Vector3:
	return Vector3.ONE


## The floor, ceiling and lamps of a room.
func _build_room(_i: int) -> void:
	pass


## Goes in _map.ceiling, so that it can be hidden.
func _build_roof(_building: Dictionary) -> void:
	pass


## Everything beyond the walls.
func _build_land() -> void:
	pass


## What a kind of room is walked on, as in MatchSounds.TAKES: "step_" and this. An
## empty kind is the land beyond the walls.
func footing(_kind: StringName) -> StringName:
	return &"dirt"


## The face of a wall inside a kind of room.
func _inner_wall(_kind: StringName) -> Material:
	return null


## The outside walls of a kind of building.
func _siding(_kind: StringName) -> Material:
	return null


## One cell of the barrier around an open area.
func _fence(_edge: Vector3i, _at: Vector3, _top: float) -> void:
	pass


func _fence_post(_at: Vector3) -> void:
	pass


## One cell of a low rail inside a room, or of a hedge.
func _rail(edge: Vector3i, at: Vector3, top: float) -> void:
	var along := _along(edge, 0.0, 0.0)
	Shapes.box(_map, _along(edge, 0.08, 0.1), at + Vector3.UP * (top - 0.2), _banister())
	for n in 6:
		Shapes.box(_map, Vector3(0.05, top - 0.2, 0.05), at + along * ((n + 0.5) / 6 - 0.5) + Vector3.UP * (top - 0.2) / 2, _banister())


func _hedge(_edge: Vector3i, _at: Vector3, _top: float) -> void:
	pass


## The height and size of a floor, laid on the ground or between two storeys.
func _lay_floor(rect: Rect2i, look: Material) -> void:
	var is_upper := MapLayout.is_upstairs(rect.position)
	var thick := 0.12 if is_upper else 0.04
	for piece: Rect2i in _layout.without_stairs(rect) if is_upper else [rect]:
		Shapes.box(_map, Vector3(piece.size.x * CELL, thick, piece.size.y * CELL), MapLayout.rect_center(piece) + Vector3.DOWN * thick / 2, look)


## The parts of a rectangle that have a ceiling: all but the holes over stairs.
func _covered(rect: Rect2i) -> Array[Rect2i]:
	return [rect] as Array[Rect2i] if MapLayout.is_upstairs(rect.position) else _layout.without_stairs(rect)


## A ceiling, with its middle this high above the floor.
func _lay_ceiling(rect: Rect2i, height: float, thick: float, look: Material) -> void:
	for piece in _covered(rect):
		Shapes.box(_map.ceiling, Vector3(piece.size.x * CELL, thick, piece.size.y * CELL), MapLayout.rect_center(piece) + Vector3.UP * height, look)


## The ground under the upper floor.
func _upper_rect() -> Rect2i:
	var all := Rect2i()
	for room in _layout.rooms:
		if MapLayout.is_upstairs(room.position):
			var under := Rect2i(room.position - MapLayout.UP, room.size)
			all = under if not all.has_area() else all.merge(under)
	return all


## How high the walls under a roof reach.
func _roof_height(rect: Rect2i) -> float:
	return HEIGHT + (MapLayout.STOREY if rect == _upper_rect() else 0.0)


## The space for a roof, in metres. Beside an upper floor it stops short, so that its
## eaves do not come through the wall up there.
func _roof_space(rect: Rect2i) -> Rect2:
	var space := Rect2(Vector2(rect.position) * CELL, Vector2(rect.size) * CELL)
	var upper := _upper_rect()
	if not upper.has_area() or upper.intersects(rect):
		return space
	for side in 4:
		if upper.intersects(rect.grow_side(side, 1)):
			space = space.grow_side(side, -0.15)
	return space


## A flight of stairs between its walls. Local +Z runs up it, from the middle of it on the ground.
func flight(node: Node3D, kind: StringName) -> void:
	const STEPS := 16
	var run := MapLayout.FLIGHT * CELL
	var width := CELL - MapBuilder.THICK
	var rise := MapLayout.STOREY / STEPS
	for n in STEPS:
		Shapes.box(node, Vector3(width, rise * 1.5, run / STEPS), Vector3(0, rise * (n - 0.25), run * ((n + 0.5) / STEPS - 0.5)), _floor(kind))
		Shapes.box(node, Vector3(width, 0.035, 0.05), Vector3(0, rise * (n + 0.5) - 0.01, run * (float(n) / STEPS - 0.5) + 0.015), _banister())
	for side: float in [-1.0, 1.0]:
		var rail := Shapes.box(node, Vector3(0.05, 0.07, Vector2(run, MapLayout.STOREY).length() - 0.5), Vector3(side * (width / 2 - 0.05), MapLayout.STOREY / 2 + 0.95, 0), _banister())
		rail.rotation.x = -Vector2(run, MapLayout.STOREY).angle()


func _floor(_kind: StringName) -> Material:
	return null


## The colour of handrails and the edges of steps.
func _banister() -> Color:
	return TIMBER


## Panes seen from outside, for themes that do not draw their own.
func _has_outer_panes() -> bool:
	return true


## A dark window that nothing can come through, in some of the outer walls upstairs.
func _pane(edge: Vector3i, at: Vector3, across: Vector3) -> void:
	var cells := MapLayout.edge_cells(edge)
	var outer := 0 if _layout.room_at(cells[0]) == MapLayout.OUTSIDE else 1
	if _layout.room_at(cells[outer]) != MapLayout.OUTSIDE or _layout.room_at(cells[1 - outer]) == MapLayout.OUTSIDE:
		return
	var is_taken := _layout.stations.any(func(station: Dictionary) -> bool:
		return station.cell == cells[1 - outer] and station.cell + station.wall_dir == cells[outer])
	if is_taken or _hash(edge.x * 3 + edge.z, edge.y) < 0.5 or _layout.building_at(MapLayout.flat(cells[outer])) != MapLayout.OUTSIDE:
		return
	var along := Vector3(across.z, 0, across.x)
	for i: int in [0, 1] if _has_outer_panes() else [1 - outer]:
		var face := at + across * (i * 2 - 1) * MapBuilder.THICK / 2 + Vector3.UP * 1.6
		Shapes.box(_map, along * 1.02 + Vector3.UP * 1.12 + across * 0.05, face, _trim())
		for half: float in [-0.23, 0.23]:
			Shapes.box(_map, along * 0.4 + Vector3.UP * 0.96 + across * 0.07, face + along * half, Color(0.07, 0.1, 0.15))


## Props that are round, so that nobody bumps into corners that are not there.
func round_props() -> Array:
	return []


## The colour of corners and door frames.
func _trim() -> Color:
	return Color.WHITE


# --- Shared by all themes ---

## What is underfoot at a point.
func footing_at(at: Vector3) -> StringName:
	var room := _layout.room_at(_layout.cell_at(at))
	return footing(&"" if room == MapLayout.OUTSIDE else _layout.kinds[room])


func _build_sky() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = _palette.sky
	sky.sky_horizon_color = _palette.horizon
	sky.ground_horizon_color = _palette.horizon
	sky.ground_bottom_color = _palette.horizon
	sky.sun_angle_max = 4.0
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _palette.ambient
	environment.ambient_light_energy = AMBIENT
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Darkens corners, and where things stand on the floor.
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 1.1
	# Only lamps are brighter than 1, so signs and snow stay sharp.
	environment.glow_enabled = true
	environment.glow_hdr_threshold = 1.3
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.0
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.fog_enabled = true
	environment.fog_light_color = _palette.horizon
	environment.fog_density = _palette.fog
	environment.fog_sky_affect = 0.25
	var node := WorldEnvironment.new()
	node.environment = environment
	_map.add_child(node)
	# The moon hangs over the open side, so it lights the walls that face it.
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, rad_to_deg(atan2(_layout.front.x, _layout.front.y)) + 28, 0)
	moon.light_energy = _palette.moonlight
	moon.light_color = _palette.moon
	moon.shadow_enabled = true
	# Shadows soften the further they fall.
	moon.light_angular_distance = 0.6
	moon.directional_shadow_max_distance = 60.0
	_map.add_child(moon)


## What zombies throw up as they dig themselves out.
func soil() -> Material:
	return _ground((_palette.ground as Color).darkened(0.12))


func _ground(color: Color) -> Material:
	return Patterns.material(&"soil", color)


static var _glows: Dictionary[Color, StandardMaterial3D] = {}
static func _glow(color: Color) -> StandardMaterial3D:
	if not _glows.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var bright := color.lightened(0.2) * GLOW
		mat.albedo_color = Color(bright.r, bright.g, bright.b)
		_glows[color] = mat
	return _glows[color]


func _light(parent: Node3D, at: Vector3, reach: float, energy: float, color := LAMP) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.light_color = color
	lamp.shadow_enabled = true
	lamp.shadow_blur = 1.6
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 28.0
	parent.add_child(lamp)
	return lamp


## Gives an indoor room its own soft light, coloured by its lamps instead of the sky,
## and lets smooth floors reflect it. Drawn once, when the map appears.
func _fill_room(middle: Vector3, size: Vector3, color: Color) -> void:
	var probe := ReflectionProbe.new()
	probe.position = middle + Vector3.UP * HEIGHT / 2
	# It fades out within the walls: whole on their inner faces, and gone on the outer.
	probe.size = Vector3(size.x + MapBuilder.THICK, HEIGHT + MapBuilder.THICK, size.z + MapBuilder.THICK)
	probe.interior = true
	probe.box_projection = true
	probe.blend_distance = MapBuilder.THICK / 2
	probe.max_distance = 20.0
	probe.intensity = 0.8
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	# As bright as outdoors, so that no corner hides a zombie.
	var sky: Color = _palette.ambient
	var tint := sky.lerp(color, 0.55)
	probe.ambient_color = tint * (sky.get_luminance() / tint.get_luminance())
	probe.ambient_color_energy = AMBIENT
	_map.add_child(probe)


## Makes a flame's light waver slightly.
func _waver(lamp: OmniLight3D, salt: int) -> void:
	var full := lamp.light_energy
	var steps := lamp.create_tween().set_loops()
	for n in 7:
		steps.tween_property(lamp, ^"light_energy", full * (0.9 + 0.16 * _hash(salt, n)), 0.12 + 0.3 * _hash(n, salt))


func wall(edge: Vector3i, bottom: float, top: float) -> void:
	var at := MapLayout.edge_center(edge)
	var across := Vector3.RIGHT if edge.z == 0 else Vector3.BACK
	match _layout.edges[edge]:
		MapLayout.Edge.RAIL:
			_rail(edge, at, top)
			return
		MapLayout.Edge.HEDGE:
			_hedge(edge, at, top)
			return
	if _layout.is_fence(edge):
		_fence(edge, at, top)
		return
	# Upstairs they start at the ceiling below, or there would be a gap between storeys.
	if MapLayout.is_upstairs(Vector2i(edge.x, edge.y)) and bottom == 0.0:
		bottom = HEIGHT - MapLayout.STOREY
		if _layout.edges[edge] == MapLayout.Edge.WALL:
			_pane(edge, at, across)
	# Two thin layers, because each side of a wall faces a different room.
	var cells := MapLayout.edge_cells(edge)
	for i in 2:
		var half := MapBuilder.THICK / 2
		var size := _along(edge, top - bottom, half)
		Shapes.box(_map, size, at + across * half * (i - 0.5) + Vector3.UP * (top + bottom) / 2, _surface(cells[i], cells[1 - i]))


## The face of a wall seen from one cell, with another cell behind it.
func _surface(from: Vector2i, behind: Vector2i) -> Material:
	var inside := _layout.building_at(from)
	if inside == MapLayout.OUTSIDE:
		return _siding(_layout.buildings[_layout.building_at(behind)].kind)
	return _inner_wall(_layout.kinds[_layout.room_at(from)])


## The size of something thin that runs along an edge for one cell.
func _along(edge: Vector3i, height: float, thick: float) -> Vector3:
	return Vector3(CELL, height, thick) if edge.z == 1 else Vector3(thick, height, CELL)


## A closed door or gate. Local Z points through it.
func door(node: Node3D, width: float, height: float) -> void:
	Shapes.box(node, Vector3(width, height, 0.1), Vector3.UP * height / 2, Patterns.material(&"planks", DOOR))
	for side: float in [-1.0, 1.0]:
		for y: float in [0.24, 0.8]:
			Shapes.box(node, Vector3(width, 0.16, 0.05), Vector3(0, y * height, 0.075 * side), DOOR.lightened(0.25))
		var brace := Shapes.box(node, Vector3(width * 0.95, 0.12, 0.04), Vector3(0, height * 0.52, 0.07 * side), DOOR.lightened(0.25))
		brace.rotation.z = atan2(height * 0.5, width) * side


## Trims the corners and openings of buildings, and stands posts along fences.
func post(at: Vector3, edges: Array) -> void:
	var walls := edges.filter(func(edge: Vector3i) -> bool: return not _layout.is_fence(edge) and not _layout.is_inner_barrier(edge))
	var foot := HEIGHT - MapLayout.STOREY if at.y > 0.0 else 0.0
	if walls.is_empty():
		if at.y > 0.0:
			Shapes.box(_map, Vector3(0.12, 1.25 - foot, 0.12), at + Vector3.UP * (1.25 + foot) / 2, _banister())
			return
		if not edges.all(func(edge: Vector3i) -> bool: return _layout.edges[edge] == MapLayout.Edge.HEDGE):
			_fence_post(at)
		return
	for axis in 2:
		var straight := walls.filter(func(edge: Vector3i) -> bool: return edge.z == axis and _layout.edges[edge] == MapLayout.Edge.WALL)
		if straight.size() == 2:
			return
	Shapes.box(_map, Vector3(0.26, HEIGHT - foot, 0.26), at + Vector3.UP * (HEIGHT + foot) / 2, _trim())


## Four upright legs at the corners of a box standing on the floor.
func _legs(node: Node3D, size: Vector3, thick: float, color: Color) -> void:
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			Shapes.box(node, Vector3(thick, size.y, thick), Vector3(x * size.x, size.y / 2, z * size.z), color)


func _tree(at: Vector3, scale: float, leaves: Color) -> void:
	var node := Node3D.new()
	node.position = at
	node.scale = Vector3.ONE * scale
	node.rotation.y = at.x
	_map.add_child(node)
	Shapes.cylinder(node, 0.35, 3.5, Vector3(0, 1.75, 0), TIMBER.darkened(0.4), 0.2)
	for blob: Vector4 in [Vector4(0, 5.0, 0, 2.3), Vector4(1.3, 4.2, 0.4, 1.6), Vector4(-1.1, 4.3, -0.7, 1.7)]:
		Shapes.ball(node, blob.w, Vector3(blob.x, blob.y, blob.z), leaves)


func _hash(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
