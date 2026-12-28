class_name MapLayout
extends RefCounted
## Pure data describing one generated map. Every peer rebuilds an identical
## layout from the seed, so only the seed crosses the network.
##
## The world is a grid of cells. Walls and openings sit on the edges between
## cells. An edge is Vector3i(x, y, axis): axis 0 separates (x, y) from
## (x + 1, y), axis 1 separates (x, y) from (x, y + 1).

enum Edge { OPEN, WALL, DOORWAY, DOOR, WINDOW }

const CELL := 1.5
const OUTSIDE := -1
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var map_seed := 0
var title := ""
var theme := 0
var size := Vector2i.ZERO
var rooms: Array[Rect2i] = []
## Doors to pass between the start room and each room.
var depths: Array[int] = []
var start_room := 0
var spawn_cell := Vector2i.ZERO
var edges: Dictionary[Vector3i, int] = {}
## Doors to buy. Each: {edge, cells: [a, b], rooms: [a, b], cost}.
var doors: Array[Dictionary] = []
## Free gaps between rooms. Each: {edge, rooms: [a, b]}.
var doorways: Array[Dictionary] = []
## Where zombies break in. Each: {edge, inside, outside, room, spawn}.
var windows: Array[Dictionary] = []
## Things to buy. Each: {kind, item, cell, wall_dir, room}. See Shop.
var stations: Array[Dictionary] = []
var props: Array[Vector2i] = []
var _room_by_cell: Dictionary[Vector2i, int] = {}


static func edge_between(a: Vector2i, b: Vector2i) -> Vector3i:
	return Vector3i(mini(a.x, b.x), mini(a.y, b.y), 0 if a.x != b.x else 1)


static func cell_center(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)


static func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))


static func edge_center(edge: Vector3i) -> Vector3:
	if edge.z == 0:
		return Vector3((edge.x + 1) * CELL, 0.0, (edge.y + 0.5) * CELL)
	return Vector3((edge.x + 0.5) * CELL, 0.0, (edge.y + 1) * CELL)


func index_rooms() -> void:
	_room_by_cell.clear()
	for i in rooms.size():
		for y in range(rooms[i].position.y, rooms[i].end.y):
			for x in range(rooms[i].position.x, rooms[i].end.x):
				_room_by_cell[Vector2i(x, y)] = i


func indoor_cells() -> Array[Vector2i]:
	return _room_by_cell.keys()


func room_at(cell: Vector2i) -> int:
	return _room_by_cell.get(cell, OUTSIDE)


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func kind_between(a: Vector2i, b: Vector2i) -> int:
	return edges.get(edge_between(a, b), Edge.OPEN)


## Cells no one can stand in: props and free-standing stations.
func blocked_cells() -> Dictionary[Vector2i, bool]:
	var blocked: Dictionary[Vector2i, bool] = {}
	for cell in props:
		blocked[cell] = true
	for station in stations:
		if Shop.is_solid(station.kind):
			blocked[station.cell] = true
	return blocked


## Indoor cells reachable on foot from the spawn. With doors shut, this is the
## opening area; otherwise it is everything money can open.
func walkable(doors_open: bool, blocked: Dictionary[Vector2i, bool] = blocked_cells()) -> Dictionary[Vector2i, bool]:
	var seen: Dictionary[Vector2i, bool] = {spawn_cell: true}
	var queue: Array[Vector2i] = [spawn_cell]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for dir in DIRS:
			var next := cell + dir
			if seen.has(next) or blocked.has(next) or room_at(next) == OUTSIDE:
				continue
			var kind := kind_between(cell, next)
			if kind == Edge.OPEN or kind == Edge.DOORWAY or (kind == Edge.DOOR and doors_open):
				seen[next] = true
				queue.append(next)
	return seen


## Rooms the players can enter, given which doors have been bought.
func open_rooms(doors_open: Array) -> Dictionary[int, bool]:
	var seen: Dictionary[int, bool] = {start_room: true}
	var grew := true
	while grew:
		grew = false
		for i in doors.size() + doorways.size():
			var is_door := i < doors.size()
			if is_door and not doors_open[i]:
				continue
			var pair: Array = doors[i].rooms if is_door else doorways[i - doors.size()].rooms
			if seen.has(pair[0]) != seen.has(pair[1]):
				seen[pair[0]] = true
				seen[pair[1]] = true
				grew = true
	return seen


func fingerprint() -> String:
	return var_to_str([title, theme, size, rooms, depths, start_room, spawn_cell, edges, doors,
			doorways, windows, stations, props]).sha256_text()
