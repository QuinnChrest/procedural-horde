class_name MapBuilder
extends Node3D
## Builds the 3D map from a layout and keeps it in step with the game state.

const HEIGHT := 3.0
const OPENING_HEIGHT := 2.1
const SILL := 0.6
const THICK := 0.2
const BOARD_COLOR := Color(0.72, 0.52, 0.3)
const DOOR_COLOR := Color(0.42, 0.27, 0.16)
const STATION_COLOR := {
	&"weapon": Color(0.9, 0.85, 0.6), &"box": Color(0.3, 0.12, 0.4), &"ammo": Color(0.25, 0.4, 0.2),
	&"tough": Color(0.6, 0.12, 0.1), &"quick": Color(0.1, 0.45, 0.25), &"swift": Color(0.75, 0.5, 0.1),
}
## One is drawn per map, so each day has its own look.
const THEMES: Array[Dictionary] = [
	{wall = Color(0.62, 0.58, 0.5), floors = [Color(0.36, 0.27, 0.2), Color(0.3, 0.3, 0.3)], ground = Color(0.15, 0.2, 0.12), sky = Color(0.05, 0.07, 0.12), lamp = Color(1.0, 0.82, 0.58), fog = 0.02},
	{wall = Color(0.45, 0.55, 0.55), floors = [Color(0.25, 0.33, 0.35), Color(0.4, 0.42, 0.4)], ground = Color(0.1, 0.16, 0.17), sky = Color(0.03, 0.1, 0.11), lamp = Color(0.75, 1.0, 0.9), fog = 0.035},
	{wall = Color(0.55, 0.36, 0.3), floors = [Color(0.28, 0.2, 0.18), Color(0.34, 0.28, 0.25)], ground = Color(0.2, 0.13, 0.1), sky = Color(0.16, 0.06, 0.03), lamp = Color(1.0, 0.62, 0.38), fog = 0.03},
	{wall = Color(0.66, 0.68, 0.72), floors = [Color(0.36, 0.38, 0.45), Color(0.28, 0.26, 0.32)], ground = Color(0.55, 0.58, 0.64), sky = Color(0.1, 0.12, 0.18), lamp = Color(0.9, 0.92, 1.0), fog = 0.04},
	{wall = Color(0.5, 0.52, 0.38), floors = [Color(0.3, 0.32, 0.2), Color(0.36, 0.3, 0.22)], ground = Color(0.14, 0.17, 0.07), sky = Color(0.08, 0.1, 0.03), lamp = Color(1.0, 0.95, 0.6), fog = 0.03},
]

var ceiling := Node3D.new()
var _state: GameState
var _layout: MapLayout
var _theme: Dictionary
var _boards: Array[Array] = []
var _board_bodies: Array[CollisionShape3D] = []
var _doors: Array[Node3D] = []
var _box_label: Label3D


func setup(state: GameState) -> void:
	_state = state
	_layout = state.layout
	_theme = THEMES[_layout.theme]
	add_child(ceiling)
	_build_sky()
	_build_floors()
	_build_edges()
	for cell in _layout.props:
		var tall := (cell.x * 7 + cell.y * 13) % 3 != 0
		var height := HEIGHT if tall else 1.1
		var color: Color = _theme.wall.darkened(0.3) if tall else Color(0.4, 0.3, 0.2)
		var width := MapLayout.CELL * (0.75 if tall else 0.92)
		Shapes.solid(self, Vector3(width, height, width), MapLayout.cell_center(cell) + Vector3.UP * height / 2, color)
	for i in _layout.windows.size():
		_build_window(i)
		_refresh_window(i)
	for i in _layout.doors.size():
		_build_door(i)
	for i in _layout.stations.size():
		_build_station(i)
	state.window_changed.connect(_refresh_window)
	state.door_opened.connect(_open_door)
	state.box_changed.connect(_refresh_box)


func _build_sky() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = _theme.sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _theme.sky.lerp(Color(0.6, 0.65, 0.8), 0.6)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = _theme.sky
	environment.fog_density = _theme.fog
	var node := WorldEnvironment.new()
	node.environment = environment
	add_child(node)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-50, 35, 0)
	moon.light_energy = 0.25
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.shadow_enabled = true
	add_child(moon)


func _build_floors() -> void:
	var extent := Vector2(_layout.size) * MapLayout.CELL
	Shapes.box(self, Vector3(extent.x + 40, 0.2, extent.y + 40), Vector3(extent.x / 2, -0.14, extent.y / 2), _theme.ground)
	Shapes.body(self, Vector3(extent.x + 40, 0.2, extent.y + 40), Vector3(extent.x / 2, -0.1, extent.y / 2), Layers.WORLD)
	for i in _layout.rooms.size():
		var room := _layout.rooms[i]
		var room_extent := Vector2(room.size) * MapLayout.CELL
		var middle := Vector3(room.position.x, 0, room.position.y) * MapLayout.CELL + Vector3(room_extent.x, 0, room_extent.y) / 2
		Shapes.box(self, Vector3(room_extent.x, 0.04, room_extent.y), middle + Vector3.DOWN * 0.02, _theme.floors[i % 2])
		Shapes.box(ceiling, Vector3(room_extent.x, 0.2, room_extent.y), middle + Vector3.UP * (HEIGHT + 0.1), _theme.wall.darkened(0.4))
		var lamp := OmniLight3D.new()
		lamp.position = middle + Vector3.UP * (HEIGHT - 0.4)
		lamp.omni_range = maxf(room_extent.x, room_extent.y) * 0.75 + 1.5
		lamp.light_energy = 1.5
		lamp.light_color = _theme.lamp
		lamp.shadow_enabled = true
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 28.0
		add_child(lamp)
		Shapes.box(ceiling, Vector3(0.7, 0.06, 0.2), middle + Vector3.UP * (HEIGHT - 0.03), Color(1, 0.95, 0.85))


func _build_edges() -> void:
	var corners: Dictionary[Vector2i, bool] = {}
	for edge in _layout.edges:
		var along := Vector3(0, 0, 1) if edge.z == 0 else Vector3(1, 0, 0)
		var center := MapLayout.edge_center(edge)
		var end := Vector2i(edge.x + 1, edge.y + 1)
		corners[end] = true
		corners[end - (Vector2i.DOWN if edge.z == 0 else Vector2i.RIGHT)] = true
		var bottom := 0.0 if _layout.edges[edge] == MapLayout.Edge.WALL else OPENING_HEIGHT
		if _layout.edges[edge] == MapLayout.Edge.WINDOW:
			Shapes.box(self, _wall_size(along, SILL), center + Vector3.UP * SILL / 2, _theme.wall)
		Shapes.solid(self, _wall_size(along, HEIGHT - bottom), center + Vector3.UP * (HEIGHT + bottom) / 2, _theme.wall)
	for corner in corners:
		Shapes.solid(self, Vector3(THICK, HEIGHT, THICK),
				Vector3(corner.x * MapLayout.CELL, HEIGHT / 2, corner.y * MapLayout.CELL), _theme.wall)


## Wall pieces stop short of the corner posts, so no two faces overlap.
func _wall_size(along: Vector3, height: float) -> Vector3:
	var length := MapLayout.CELL - THICK
	return Vector3(length if along.x > 0 else THICK, height, length if along.z > 0 else THICK)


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
	var full := Vector3(MapLayout.CELL, OPENING_HEIGHT, 0.12)
	var middle := Vector3.UP * OPENING_HEIGHT / 2
	Shapes.body(node, full, middle, Layers.WINDOW_FRAME)
	_board_bodies.append(Shapes.body(node, full, middle, Layers.WINDOW_BOARDS).get_child(0))
	var boards := []
	for i in GameState.MAX_BOARDS:
		var y := SILL + (OPENING_HEIGHT - SILL) * (i + 0.5) / GameState.MAX_BOARDS
		var board := Shapes.box(node, Vector3(MapLayout.CELL + 0.1, 0.2, 0.05), Vector3(0, y, -0.13), BOARD_COLOR)
		board.rotation.z = [0.07, -0.05, 0.04, -0.08, 0.03][i]
		boards.append(board)
	_boards.append(boards)
	# Thicker than everything else here, so the use ray meets it first.
	Shapes.body(node, Vector3(MapLayout.CELL, HEIGHT, 0.5), Vector3.UP * HEIGHT / 2, Layers.INTERACT).set_meta(&"use", [&"window", id])


func _build_door(id: int) -> void:
	var door := _layout.doors[id]
	var node := _edge_node(door.edge, door.cells[0], door.cells[1])
	var width := MapLayout.CELL - THICK
	Shapes.solid(node, Vector3(width, OPENING_HEIGHT, 0.1), Vector3.UP * OPENING_HEIGHT / 2, DOOR_COLOR)
	for side: float in [-1.0, 1.0]:
		for y: float in [0.5, 1.6]:
			Shapes.box(node, Vector3(width, 0.18, 0.05), Vector3(0, y, 0.075 * side), DOOR_COLOR.lightened(0.2))
		Shapes.label(node, str(door.cost), Vector3(0, 1.6, 0.12 * side)).rotation.y = 0.0 if side > 0 else PI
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
		Shapes.box(node, size, center, color.darkened(0.55))
		Shapes.box(node, Vector3(0.75, 0.09, 0.05), center + Vector3(0, 0.03, 0.04), color)
		Shapes.box(node, Vector3(0.1, 0.24, 0.05), center + Vector3(-0.18, -0.12, 0.04), color)
	else:
		Shapes.solid(node, size, center, color)
		Shapes.box(node, Vector3(size.x * 0.8, 0.12, 0.03), Vector3(0, size.y * 0.75, size.z + 0.01), color.lightened(0.5))
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, 1.4, size.z + 0.5)
		glow.omni_range = 3.0
		glow.light_energy = 0.7
		glow.light_color = color.lightened(0.3)
		node.add_child(glow)
	var sign_text := "%s\n%d" % [Shop.station_title(station), Shop.station_price(station)]
	var sign_label := Shapes.label(node, sign_text, Vector3(0, maxf(bottom + size.y, 1.7) + 0.35, size.z + 0.05))
	if station.kind == &"box":
		_box_label = sign_label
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
