class_name MapLayout
extends RefCounted
## Pure data describing one generated map. Every peer rebuilds an identical
## layout from the seed, so only the seed crosses the network.
##
## The world is a grid of cells. Walls and openings sit on the edges between
## cells. An edge is Vector3i(x, y, axis): axis 0 separates (x, y) from
## (x + 1, y), axis 1 separates (x, y) from (x, y + 1).

## A RAIL is low enough to see and shoot over. A HEDGE is not. Both stand inside a
## room, as may a WALL.
enum Edge { OPEN, WALL, DOORWAY, DOOR, WINDOW, RAIL, HEDGE }

const CELL := 1.5
const OUTSIDE := -1
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var map_seed := 0
var title := ""
var theme := &""
## Which of the theme's floor plans this is, for themes that have several.
var plot := &""
## Which of the theme's palettes to use.
var look := 0
var size := Vector2i.ZERO
## Areas to play in. Some are open to the sky, but all follow the same rules. This
## is the main part of each; annexes has the rest of those that are not rectangles.
var rooms: Array[Rect2i] = []
## Further parts of each room, next to its main part and open to it.
var annexes: Array[Array] = []
## What each room is, such as a kitchen. The theme decides the kinds.
var kinds: Array[StringName] = []
## The building each room is part of, or OUTSIDE for one open to the sky.
var building_of: Array[int] = []
## Each: {kind, rect, wings}. The rect covers the main part of all of its rooms.
## Wings are rectangles with a roof of their own that stick out of it.
var buildings: Array[Dictionary] = []
## Doors to pass between the start room and each room.
var depths: Array[int] = []
var start_room := 0
var spawn_cell := Vector2i.ZERO
var edges: Dictionary[Vector3i, int] = {}
## Doors to buy. Each: {edge, edges, cells: [a, b], rooms: [a, b], cost}. A double
## door has two edges, and edge and cells are for the first.
var doors: Array[Dictionary] = []
## Free gaps between rooms. Each: {edge, edges, rooms: [a, b]}.
var doorways: Array[Dictionary] = []
## Where zombies break in. Each: {edge, inside, outside, room, spawn}.
var windows: Array[Dictionary] = []
## Things to buy. Each: {kind, item, cell, wall_dir, room}. See Shop.
var stations: Array[Dictionary] = []
## The guns the Lucky Coffin can offer on this map.
var coffin: Array[StringName] = []
## Things in the way. Each: {kind, cells}, with one or two cells in a row, or the
## whole square, row by row, for a big one.
var props: Array[Dictionary] = []
## The open side of the map, and what grows on each side, in the order of DIRS.
var front := Vector2i.ZERO
var fields: Array[StringName] = []
## How many drafts it took. For tests; not part of the map.
var attempts := 0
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


## The cells either side of an edge.
static func edge_cells(edge: Vector3i) -> Array[Vector2i]:
	var a := Vector2i(edge.x, edge.y)
	return [a, a + (Vector2i.RIGHT if edge.z == 0 else Vector2i.DOWN)]


## Every rectangle a room is made of.
func parts(room: int) -> Array[Rect2i]:
	var all: Array[Rect2i] = [rooms[room]]
	all.append_array(annexes[room])
	return all


## Moves the rooms so there is a margin all round, then indexes them.
func frame(margin: int) -> void:
	var bounds := rooms[0]
	for i in rooms.size():
		for part in parts(i):
			bounds = bounds.merge(part)
	var shift := Vector2i.ONE * margin - bounds.position
	for i in rooms.size():
		rooms[i].position += shift
		for n in annexes[i].size():
			annexes[i][n].position += shift
	for building in buildings:
		building.rect.position += shift
		for n in building.wings.size():
			building.wings[n].position += shift
	for prop in props:
		for n in prop.cells.size():
			prop.cells[n] += shift
	var moved: Dictionary[Vector3i, int] = {}
	for edge in edges:
		moved[edge + Vector3i(shift.x, shift.y, 0)] = edges[edge]
	edges = moved
	size = bounds.size + Vector2i.ONE * margin * 2
	index_rooms()


func index_rooms() -> void:
	_room_by_cell.clear()
	for i in rooms.size():
		for part in parts(i):
			for y in range(part.position.y, part.end.y):
				for x in range(part.position.x, part.end.x):
					_room_by_cell[Vector2i(x, y)] = i


func indoor_cells() -> Array[Vector2i]:
	return _room_by_cell.keys()


func room_at(cell: Vector2i) -> int:
	return _room_by_cell.get(cell, OUTSIDE)


## The building over this cell, or OUTSIDE when it is under the open sky.
func building_at(cell: Vector2i) -> int:
	var room := room_at(cell)
	return OUTSIDE if room == OUTSIDE else building_of[room]


## True when there is open sky on both sides, so a fence stands here, not a wall.
func is_fence(edge: Vector3i) -> bool:
	return not is_inner_barrier(edge) and edge_cells(edge).all(func(cell: Vector2i) -> bool: return building_at(cell) == OUTSIDE)


## True for rails and hedges, which are neither walls nor fences.
func is_inner_barrier(edge: Vector3i) -> bool:
	return edges.get(edge, Edge.OPEN) in [Edge.RAIL, Edge.HEDGE]


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func kind_between(a: Vector2i, b: Vector2i) -> int:
	return edges.get(edge_between(a, b), Edge.OPEN)


## Cells no one can stand in: props and free-standing stations.
func blocked_cells() -> Dictionary[Vector2i, bool]:
	var blocked: Dictionary[Vector2i, bool] = {}
	for prop in props:
		for cell: Vector2i in prop.cells:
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
	return var_to_str([title, theme, plot, look, size, rooms, annexes, kinds, building_of, buildings, front, fields, depths, start_room, spawn_cell, edges, doors,
			doorways, windows, stations, coffin, props]).sha256_text()
