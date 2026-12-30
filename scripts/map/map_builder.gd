class_name MapBuilder
extends Node3D
## Builds the 3D map from a layout and keeps it in step with the game state.
##
## This part is the same for every theme: what blocks the way, and what can be
## used. A theme's look adds what it all looks like.

const HEIGHT := 3.0
const OPENING_HEIGHT := 2.1
const SILL := 0.6
const THICK := 0.2
## Fences stop bodies, but anyone can see and shoot over them.
const FENCE_HEIGHT := 1.25
const HEDGE_HEIGHT := 2.2
const BOARD_COLOR := Color(0.72, 0.52, 0.3)
const STATION_COLOR := {
	&"weapon": Color(0.9, 0.85, 0.6), &"box": Color(0.3, 0.12, 0.4), &"ammo": Color(0.25, 0.4, 0.2),
	&"tough": Color(0.6, 0.12, 0.1), &"quick": Color(0.1, 0.45, 0.25), &"swift": Color(0.75, 0.5, 0.1),
}
## The signs that say what things cost.
const PRICES := &"prices"

var ceiling := Node3D.new()
## The walls that stairs climb over at the top, by edge.
var _heads: Dictionary[Vector3i, bool] = {}
var _state: GameState
var _layout: MapLayout
var _look: MapLook
var _boards: Array[Array] = []
var _board_bodies: Array[CollisionShape3D] = []
var _doors: Array[Node3D] = []
var _box_label: Label3D
## The guns that can rise out of the Lucky Coffin.
var _box_guns: Array[GunModel] = []


func setup(state: GameState) -> void:
	_state = state
	_layout = state.layout
	add_child(ceiling)
	match _layout.theme:
		&"farm":
			_look = FarmLook.new(self, _layout)
		&"hospital":
			_look = HospitalLook.new(self, _layout)
		&"station":
			_look = StationLook.new(self, _layout)
	var extent := Vector2(_layout.size) * MapLayout.CELL
	Shapes.body(self, Vector3(extent.x + 40, 0.2, extent.y + 40), Vector3(extent.x / 2, -0.1, extent.y / 2), Layers.WORLD)
	_look.build()
	_build_floors()
	# Before the walls, which have windows only where nothing tall stands.
	for prop in _layout.props:
		_build_prop(prop)
	_build_edges()
	for i in _layout.windows.size():
		_build_window(i)
		_refresh_window(i)
	for i in _layout.doors.size():
		_build_door(i)
	for i in _layout.stations.size():
		_build_station(i)
	_look.dress()
	state.window_changed.connect(_refresh_window)
	state.door_opened.connect(_open_door)
	state.box_changed.connect(_refresh_box)


## The surface someone at this point walks on. Places without a look are concrete.
func footing_at(at: Vector3) -> StringName:
	return _look.footing_at(at) if _look != null else &"concrete"


## What is dug up outside, where zombies come out of the ground.
func soil() -> Material:
	return _look.soil() if _look != null else Shapes.material(Color(0.25, 0.18, 0.12))


## What bullets and eyes cannot pass between storeys. Bodies ask floor_at instead.
func _build_floors() -> void:
	for room in _layout.rooms:
		if not MapLayout.is_upstairs(room.position):
			continue
		for piece in _layout.without_stairs(room):
			Shapes.body(self, Vector3(piece.size.x * MapLayout.CELL, THICK, piece.size.y * MapLayout.CELL),
					MapLayout.rect_center(piece) + Vector3.DOWN * THICK / 2, Layers.FLOORS)
	for flight in _layout.stairs:
		_heads[MapLayout.edge_between(flight.cells[-1], MapLayout.flat(flight.landing))] = true
		# Local +Z runs up the stairs, from the middle of them on the ground.
		var node := Node3D.new()
		node.position = (MapLayout.cell_center(flight.cells[0]) + MapLayout.cell_center(flight.cells[-1])) / 2
		node.rotation.y = atan2(flight.dir.x, flight.dir.y)
		add_child(node)
		var run := MapLayout.FLIGHT * MapLayout.CELL
		var slope := Vector2(run, MapLayout.STOREY)
		var ramp := Shapes.body(node, Vector3(MapLayout.CELL, 0.1, slope.length()), Vector3.UP * (MapLayout.STOREY / 2 - 0.05), Layers.FLOORS)
		ramp.rotation.x = -slope.angle()
		_look.flight(node, _layout.kinds[flight.rooms[1]])


func _build_edges() -> void:
	var corners: Dictionary[Vector2i, Array] = {}
	for edge in _layout.edges:
		var end := Vector2i(edge.x + 1, edge.y + 1)
		for corner: Vector2i in [end, end - (Vector2i.DOWN if edge.z == 0 else Vector2i.RIGHT)]:
			corners.get_or_add(corner, []).append(edge)
		if _layout.is_inner_barrier(edge):
			_build_wall(edge, 0.0, _height_of(edge))
			continue
		var is_open := _layout.edges[edge] != MapLayout.Edge.WALL
		if not _layout.is_fence(edge):
			_build_wall(edge, OPENING_HEIGHT if is_open else 0.0, HEIGHT)
		elif not is_open:
			_build_wall(edge, 0.0, FENCE_HEIGHT)
		if _layout.edges[edge] == MapLayout.Edge.WINDOW:
			_look.wall(edge, 0.0, SILL)
	for corner in corners:
		if _is_mid_opening(corners[corner]):
			continue
		var height: float = corners[corner].map(_height_of).max()
		var at := MapLayout.grid_point(Vector2(corner))
		Shapes.body(self, Vector3(THICK, height, THICK), at + Vector3.UP * height / 2, Layers.WORLD)
		_look.post(at, corners[corner])


func _height_of(edge: Vector3i) -> float:
	if _layout.edges[edge] == MapLayout.Edge.HEDGE:
		return HEDGE_HEIGHT
	return FENCE_HEIGHT if _layout.is_inner_barrier(edge) or _layout.is_fence(edge) else HEIGHT


## True between the halves of a double door, where no post may stand.
func _is_mid_opening(edges: Array) -> bool:
	for opening: Dictionary in _layout.doors + _layout.doorways:
		if opening.edges.size() == 2 and edges.has(opening.edges[0]) and edges.has(opening.edges[1]):
			return true
	return false


func _build_wall(edge: Vector3i, bottom: float, top: float) -> void:
	var length := MapLayout.CELL - THICK
	# Low enough for someone at the top of the stairs to walk over.
	var stop := top - 0.6 if _heads.has(edge) else top
	var size := Vector3(THICK, stop - bottom, length) if edge.z == 0 else Vector3(length, stop - bottom, THICK)
	Shapes.body(self, size, MapLayout.edge_center(edge) + Vector3.UP * (stop + bottom) / 2, Layers.WORLD)
	_look.wall(edge, bottom, top)


## Local +Z faces into the room, from the wall behind the prop. For one that stands free,
## local +X runs along it when it is longer than it is wide.
func _build_prop(prop: Dictionary) -> void:
	var first: Vector2i = prop.cells[0]
	var last: Vector2i = prop.cells[-1]
	var node := Node3D.new()
	node.position = (MapLayout.cell_center(first) + MapLayout.cell_center(last)) / 2
	if absi(last.y - first.y) > absi(last.x - first.x):
		node.rotation.y = PI / 2
	var wall := Vector3(prop.wall.x, 0, prop.wall.y)
	if prop.wall != Vector2i.ZERO:
		node.rotation.y = atan2(-wall.x, -wall.z)
	add_child(node)
	var size: Vector3 = _look.prop(node, prop.kind)
	_look.stand(prop, size.y, node)
	if prop.wall != Vector2i.ZERO:
		# Up against the wall, with the space it leaves in front of it.
		var depth := absf(Vector3(last.x - first.x, 0, last.y - first.y).dot(wall)) + 1.0
		node.position += wall * (depth * MapLayout.CELL / 2 - THICK / 2 - size.z / 2 - 0.01)
	if prop.kind in _look.round_props():
		var round_shape := CylinderShape3D.new()
		round_shape.radius = size.x / 2
		round_shape.height = size.y
		(Shapes.body(node, size, Vector3.UP * size.y / 2, Layers.WORLD).get_child(0) as CollisionShape3D).shape = round_shape
		return
	Shapes.body(node, size, Vector3.UP * size.y / 2, Layers.WORLD)


## A node on an edge whose local +Z points from cell a to cell b.
func _edge_node(edge: Vector3i, a: Vector2i, b: Vector2i) -> Node3D:
	var node := Node3D.new()
	node.position = MapLayout.edge_center(edge)
	node.rotation.y = atan2(b.x - a.x, b.y - a.y)
	add_child(node)
	return node


func _build_window(id: int) -> void:
	var window := _layout.windows[id]
	var node := _edge_node(window.edge, window.inside, window.outside)
	if MapLayout.is_upstairs(window.outside):
		_look.way_up(node)
	var full := Vector3(MapLayout.CELL, OPENING_HEIGHT, 0.12)
	var middle := Vector3.UP * OPENING_HEIGHT / 2
	Shapes.body(node, full, middle, Layers.WINDOW_FRAME)
	_board_bodies.append(Shapes.body(node, full, middle, Layers.WINDOW_BOARDS).get_child(0))
	var is_fence := _layout.is_fence(window.edge)
	var top := FENCE_HEIGHT + 0.25 if is_fence else OPENING_HEIGHT
	var boards := []
	for i in GameState.MAX_BOARDS:
		var y := SILL + (top - SILL) * (i + 0.5) / GameState.MAX_BOARDS
		var board := Shapes.box(node, Vector3(MapLayout.CELL + 0.1, 0.13 if is_fence else 0.2, 0.05), Vector3(0, y, -0.15), BOARD_COLOR)
		board.rotation.z = [0.07, -0.05, 0.04, -0.08, 0.03][i]
		boards.append(board)
	_boards.append(boards)
	# Thicker than everything else here, so the use ray meets it first.
	Shapes.body(node, Vector3(MapLayout.CELL, HEIGHT, 0.5), Vector3.UP * HEIGHT / 2, Layers.INTERACT).set_meta(&"use", [&"window", id])


func _build_door(id: int) -> void:
	var door := _layout.doors[id]
	var node := _edge_node(door.edge, door.cells[0], door.cells[1])
	node.position = (MapLayout.edge_center(door.edges[0]) + MapLayout.edge_center(door.edges[-1])) / 2
	var width: float = MapLayout.CELL * door.edges.size() - THICK
	var height := FENCE_HEIGHT if _layout.is_fence(door.edge) else OPENING_HEIGHT
	Shapes.body(node, Vector3(width, height, 0.1), Vector3.UP * height / 2, Layers.WORLD)
	_look.door(node, width, height)
	for side: float in [-1.0, 1.0]:
		var price := Shapes.label(node, str(door.cost), Vector3(0, height * 0.8, 0.13 * side))
		price.rotation.y = 0.0 if side > 0 else PI
		price.add_to_group(PRICES)
	Shapes.body(node, Vector3(width, OPENING_HEIGHT, 0.4), Vector3.UP * OPENING_HEIGHT / 2, Layers.INTERACT).set_meta(&"use", [&"door", id])
	_doors.append(node)


## Local +Z faces into the room.
func _build_station(id: int) -> void:
	var station := _layout.stations[id]
	var node := Node3D.new()
	var wall := Vector3(station.wall_dir.x, 0, station.wall_dir.y)
	node.position = MapLayout.cell_center(station.cell) + wall * (MapLayout.CELL / 2 - THICK / 2)
	node.rotation.y = atan2(-wall.x, -wall.z)
	add_child(node)
	var color: Color = STATION_COLOR[station.item if station.kind == &"perk" else station.kind]
	var size: Vector3 = {
		&"weapon": Vector3(1.1, 0.7, 0.04), &"box": Vector3(1.3, 0.8, 0.8),
		&"ammo": Vector3(1.0, 1.1, 0.5), &"perk": Vector3(0.9, 1.9, 0.6),
	}[station.kind]
	var bottom := 1.0 if station.kind == &"weapon" else 0.0
	var center := Vector3(0, bottom + size.y / 2, size.z / 2)
	if station.kind == &"weapon":
		# Wide enough for the longest gun.
		Shapes.box(node, Vector3(1.3, size.y, size.z), center, color.darkened(0.55))
		var gun := GunModel.create(station.item)
		gun.rotation.y = -PI / 2
		gun.position = center + Vector3(0, 0, 0.08) - gun.basis * gun.bounds().get_center()
		node.add_child(gun)
	else:
		Shapes.solid(node, size, center, color)
		Shapes.box(node, Vector3(size.x * 0.8, 0.12, 0.03), Vector3(0, size.y * 0.75, size.z + 0.01), color.lightened(0.5))
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, 1.4, size.z + 0.5)
		glow.omni_range = 3.0
		glow.light_energy = 0.7
		glow.light_color = color.lightened(0.3)
		# Or it would shine through the wall behind.
		glow.shadow_enabled = true
		node.add_child(glow)
	var sign_text := "%s\n%d" % [Shop.station_title(station), Shop.station_price(station)]
	var sign_label := Shapes.label(node, sign_text, Vector3(0, maxf(bottom + size.y, 1.7) + 0.35, size.z + 0.05))
	sign_label.add_to_group(PRICES)
	if station.kind == &"box":
		_box_label = sign_label
		for item in _layout.coffin:
			var gun := GunModel.create(item)
			gun.rotation.y = -PI / 2
			gun.position = Vector3(0, size.y + 0.42, size.z / 2) - gun.basis * gun.bounds().get_center()
			gun.visible = false
			node.add_child(gun)
			_box_guns.append(gun)
	Shapes.body(node, Vector3(size.x, 2.0, size.z + 0.3), Vector3(0, 1.0, size.z / 2), Layers.INTERACT).set_meta(&"use", [&"station", id])


func _refresh_window(id: int) -> void:
	for i in GameState.MAX_BOARDS:
		_boards[id][i].visible = i < _state.windows[id]
	_board_bodies[id].set_deferred(&"disabled", _state.windows[id] == 0)


func _open_door(id: int) -> void:
	_doors[id].queue_free()


func _refresh_box() -> void:
	match _state.box.phase:
		GameState.Box.IDLE:
			_box_label.text = "Lucky Coffin\n%d" % Shop.BOX_COST
		GameState.Box.ROLLING:
			_box_label.text = "?  ?  ?"
		GameState.Box.OFFERING:
			_box_label.text = Shop.WEAPONS[_state.box.weapon].title


## The coffin flicks through its guns while it rolls, then holds up the offer.
func _process(_delta: float) -> void:
	for i in _box_guns.size():
		match _state.box.phase:
			GameState.Box.ROLLING:
				_box_guns[i].visible = i == Time.get_ticks_msec() / 110 % _box_guns.size()
			GameState.Box.OFFERING:
				_box_guns[i].visible = _box_guns[i].id == _state.box.weapon
			_:
				_box_guns[i].visible = false
