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

## The size of the glass in a window upstairs that nobody comes through, and how high it is.
const UPPER_PANE := Vector3(1.02, 1.12, 1.0)
## Light with no direction, against the palette's own.
const AMBIENT := 0.4
## How much brighter than white the face of a lamp is.
const GLOW := 1.8

var _map: MapBuilder
var _layout: MapLayout
var _palette: Dictionary
## Draws what stands in rooms and hangs on walls. Each theme makes its own.
var _furniture: Furniture
## How tall the things on each cell are.
var _heights: Dictionary[Vector2i, float] = {}
var _blocked: Dictionary[Vector2i, bool] = {}
## How high what is drawn in a cell reaches, such as the back of a shelf. It can be more
## than the height that anyone bumps into.
var _tops: Dictionary[Vector2i, float] = {}
## What pane_at found, by edge.
var _panes: Dictionary[Vector3i, Vector3] = {}


func _init(map: MapBuilder, layout: MapLayout, palettes: Array[Dictionary]) -> void:
	_map = map
	_layout = layout
	_palette = palettes[layout.look]
	_blocked = layout.blocked_cells()
	for station in layout.stations:
		if Shop.is_solid(station.kind):
			_heights[station.cell] = 2.0


func build() -> void:
	_build_sky()
	var extent := Vector3(_layout.size.x, 0, _layout.size.y) * CELL
	Shapes.box(_map, Vector3(extent.x + 80, 0.2, extent.z + 80), extent / 2 + Vector3.DOWN * 0.14, _ground(_palette.ground))
	for i in _layout.rooms.size():
		_build_room(i)
	for building in _layout.buildings:
		_build_roof(building)
	_build_land()
	_map.add_child(EdgeFog.create(_layout, (_palette.horizon as Color).lerp(_palette.ambient, 0.35)))


## Called by MapBuilder for each prop, with its height, before it is turned to its wall.
func stand(prop_here: Dictionary, height: float, node: Node3D) -> void:
	var floor_height := MapLayout.STOREY if MapLayout.is_upstairs(prop_here.cells[0]) else 0.0
	var top := height
	for piece: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (piece.global_transform * piece.get_aabb()).end.y - floor_height)
	for cell: Vector2i in prop_here.cells:
		_heights[cell] = height
		_tops[cell] = top


func height_at(cell: Vector2i) -> float:
	return _heights.get(cell, 0.0)


func is_blocked(cell: Vector2i) -> bool:
	return _blocked.has(cell)


## Adds the small things, once all the big ones stand.
func dress() -> void:
	_furniture.dress()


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


## A ceiling, with its middle about this high above the floor. It hangs a little lower, or
## the feet of walls and posts upstairs would flicker through it.
func _lay_ceiling(rect: Rect2i, height: float, thick: float, look: Material) -> void:
	for piece in _covered(rect):
		Shapes.box(_map.ceiling, Vector3(piece.size.x * CELL, thick, piece.size.y * CELL), MapLayout.rect_center(piece) + Vector3.UP * (height - 0.01), look)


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


## True for some of the outer walls, where there is a window to look through.
func has_pane(edge: Vector3i) -> bool:
	return pane_at(edge) != Vector3.ZERO


## The glass in an outer wall that nobody comes through: width, height and how far up it is,
## or zero. This is the only place that decides on such windows, so that each one goes right
## through its wall, with a room behind it. Ask only once all furniture stands.
func pane_at(edge: Vector3i) -> Vector3:
	if not _panes.has(edge):
		_panes[edge] = _find_pane(edge)
	return _panes[edge]


func _find_pane(edge: Vector3i) -> Vector3:
	var cells := MapLayout.edge_cells(edge)
	if _layout.edges.get(edge, MapLayout.Edge.OPEN) != MapLayout.Edge.WALL:
		return Vector3.ZERO
	var is_upstairs := MapLayout.is_upstairs(cells[0])
	# Upstairs, a lower roof may be all there is beyond a wall.
	var is_out := func(cell: Vector2i) -> bool: return _layout.building_at(cell if is_upstairs and _has_flat_roofs() else MapLayout.flat(cell)) == MapLayout.OUTSIDE
	var outer := 0 if is_out.call(cells[0]) else 1
	var inside := cells[1 - outer]
	var building := _layout.building_at(MapLayout.flat(inside))
	if building == MapLayout.OUTSIDE or not is_out.call(cells[outer]) or _layout.room_at(inside) == MapLayout.OUTSIDE:
		return Vector3.ZERO
	var is_taken := _layout.stations.any(func(station: Dictionary) -> bool:
		return station.cell in cells and station.cell + station.wall_dir in cells)
	var above := edge + Vector3i(MapLayout.UP.x, MapLayout.UP.y, 0)
	# The way up to a window covers the wall below it, and stairs run past the wall beside them.
	var is_covered: bool = not is_upstairs and (_layout.is_stair(inside) or _layout.edges.get(above, MapLayout.Edge.OPEN) == MapLayout.Edge.WINDOW)
	if is_taken or is_covered:
		return Vector3.ZERO
	var kind: StringName = _layout.buildings[building].kind
	var pane := UPPER_PANE if is_upstairs else _lower_pane(kind)
	var chance := 0.65 if is_upstairs else _pane_chance(kind)
	var is_hidden := cells.any(func(cell: Vector2i) -> bool: return maxf(height_at(cell), _tops.get(cell, 0.0)) > pane.z)
	if is_hidden or _hash(edge.x * 3 + edge.z, edge.y) < 1.0 - chance:
		return Vector3.ZERO
	return pane


## The glass on the ground floor of a kind of building, as pane_at gives it. Smaller and
## higher than a way in, so that nobody mistakes it for one.
func _lower_pane(_kind: StringName) -> Vector3:
	return Vector3(0.8, 0.8, 1.3)


## How many of the walls that could have a window on the ground floor do.
func _pane_chance(_kind: StringName) -> float:
	return 0.5


## True when windows upstairs can look out over the roofs beside them.
func _has_flat_roofs() -> bool:
	return false


## True for windows on the ground floor that are round.
func _has_portholes() -> bool:
	return false


## A wall with glass in it, to see through both ways. Nothing can come in.
func _glazed_wall(edge: Vector3i, at: Vector3, across: Vector3, bottom: float, top: float) -> void:
	var cells := MapLayout.edge_cells(edge)
	var along := Vector3(across.z, 0, across.x)
	var half := MapBuilder.THICK / 2
	var pane := pane_at(edge)
	var foot := pane.z
	var head := pane.z + pane.y
	var side := (CELL - pane.x) / 2
	var is_round := _has_portholes() and not MapLayout.is_upstairs(cells[0])
	var middle := at + Vector3.UP * (foot + pane.y / 2)
	for i in 2:
		var look := _surface(cells[i], cells[1 - i])
		var face := at + across * half * (i - 0.5)
		for part: Array in [[CELL, bottom, foot, 0.0], [CELL, head, top, 0.0], [side, foot, head, (pane.x + side) / 2], [side, foot, head, -(pane.x + side) / 2]]:
			Shapes.box(_map, along * part[0] + across * half + Vector3.UP * (part[2] - part[1]), face + along * part[3] + Vector3.UP * (part[1] + part[2]) / 2, look)
		if is_round:
			_round_off(middle + across * half * (2 * i - 1), across * (2 * i - 1), along, pane.x / 2, look)
	if is_round:
		var tube := _ring(middle, across, pane.x / 2, MapBuilder.THICK + 0.1)
		tube.material_override = Shapes.material(_trim())
	else:
		var deep := across * (MapBuilder.THICK + 0.06)
		for end: float in [-0.5, 0.5]:
			Shapes.box(_map, along * 0.08 + Vector3.UP * (pane.y + 0.08) + deep, middle + along * end * pane.x, _trim())
			Shapes.box(_map, along * (pane.x + 0.08) + Vector3.UP * 0.08 + deep, middle + Vector3.UP * end * pane.y, _trim())
		Shapes.box(_map, along * 0.04 + Vector3.UP * pane.y + across * 0.05, middle, _trim())
		if pane.y > 0.5:
			Shapes.box(_map, along * pane.x + Vector3.UP * 0.04 + across * 0.05, middle, _trim())
	Shapes.box(_map, along * pane.x + Vector3.UP * pane.y + across * 0.012, middle, _glass()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Fills the corners of a square hole, seen from one side, to leave a round one.
func _round_off(middle: Vector3, out: Vector3, along: Vector3, radius: float, look: Material) -> void:
	const STEPS := 24
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(out)
	for n in STEPS:
		var rim: Array[Vector3] = []
		var edge: Array[Vector3] = []
		for m: int in [n, n + 1]:
			var way := Vector2.from_angle(m * TAU / STEPS)
			rim.append(middle + (along * way.x + Vector3.UP * way.y) * radius)
			way /= maxf(absf(way.x), absf(way.y))
			edge.append(middle + (along * way.x + Vector3.UP * way.y) * radius)
		var corners: Array[Vector3] = [rim[0], edge[0], edge[1], rim[0], edge[1], rim[1]]
		# Clockwise, as seen from this side.
		if along.cross(Vector3.UP).dot(out) > 0.0:
			corners.reverse()
		for corner in corners:
			tool.add_vertex(corner)
	tool.set_material(look)
	var fill := MeshInstance3D.new()
	fill.mesh = tool.commit()
	_map.add_child(fill)


## A short round tube through a wall.
func _ring(middle: Vector3, across: Vector3, radius: float, depth: float) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = radius - 0.03
	shape.outer_radius = radius + 0.04
	shape.rings = 24
	shape.ring_segments = 8
	var ring := MeshInstance3D.new()
	ring.mesh = shape
	ring.position = middle
	ring.basis = Basis(Quaternion(Vector3.UP, across)).scaled_local(Vector3(1, depth / 0.07, 1))
	_map.add_child(ring)
	return ring


static var _glass_material: StandardMaterial3D
static func _glass() -> StandardMaterial3D:
	if _glass_material == null:
		_glass_material = StandardMaterial3D.new()
		_glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass_material.albedo_color = Color(0.5, 0.6, 0.66, 0.1)
		_glass_material.roughness = 0.12
	return _glass_material


## What zombies walk up to a window upstairs, as each theme has it. The node is on the floor
## in the window, with local +Z out of it. A ledge runs out to RAMP_TOP, and from there it
## falls to the ground at RAMP_FOOT. Nobody can bump into any of this.
func way_up(_node: Node3D) -> void:
	pass


## How high the way up is above the floor inside, this far out from the window.
static func slope_at(out: float) -> float:
	return -MapLayout.STOREY * clampf(inverse_lerp(-Zombie.RAMP_TOP, -Zombie.RAMP_FOOT, out), 0.0, 1.0)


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
	probe.cull_mask &= ~Layers.FOG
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
	if has_pane(edge):
		_glazed_wall(edge, at, across, bottom, top)
		return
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
