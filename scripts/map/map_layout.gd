class_name MapLayout
extends RefCounted
## Pure data describing one generated map. Every peer rebuilds an identical
## layout from the seed, so only the seed crosses the network.
##
## The world is a grid of cells. Walls and openings sit on the edges between
## cells. An edge is Vector3i(x, y, axis): axis 0 separates (x, y) from
## (x + 1, y), axis 1 separates (x, y) from (x, y + 1).
##
## Upper floors are on the same grid, far below the map: the cell over any cell is
## that cell + UP. So rooms, edges, doors and stations work the same on both floors,
## and only the way between cells and points in the world knows about height.

## A RAIL is low enough to see and shoot over. A HEDGE is not. Both stand inside a
## room, as may a WALL.
enum Edge { OPEN, WALL, DOORWAY, DOOR, WINDOW, RAIL, HEDGE }

const CELL := 1.5
const OUTSIDE := -1
## From a cell to the one above it. No map is this deep.
const UP := Vector2i(0, 100)
## Metres from one floor to the next.
const STOREY := 3.2
## Cells in a flight of stairs.
const FLIGHT := 3
## Cells on the ground from a window upstairs to the foot of the way up, which is in the last.
const RAMP := 4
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
## Where zombies break in. Each: {edge, inside, outside, room, spawn}. Those upstairs also
## have a ramp: the cells on the ground under the way up to them, from the wall out. Then
## outside is the ledge at the top, and spawn is past the foot.
var windows: Array[Dictionary] = []
## Flights of stairs, shut in by walls. Each: {cells, dir, foot, landing, rooms: [below, above]}.
## The cells climb towards dir and belong to the room above, as does the hole over them.
var stairs: Array[Dictionary] = []
## Things to buy. Each: {kind, item, cell, wall_dir, room}. See Shop.
var stations: Array[Dictionary] = []
## The guns the Lucky Coffin can offer on this map.
var coffin: Array[StringName] = []
## Things in the way. Each: {kind, cells, wall}, with all the cells of its rectangle. The wall
## is the way to the wall behind it, or zero for something that stands free.
var props: Array[Dictionary] = []
## The open side of the map, and what grows on each side, in the order of DIRS.
var front := Vector2i.ZERO
var fields: Array[StringName] = []
## How many drafts it took. For tests; not part of the map.
var attempts := 0
var _room_by_cell: Dictionary[Vector2i, int] = {}
## The flight each cell is part of.
var _flights: Dictionary[Vector2i, int] = {}
## The top cell of each flight and its landing, both ways round.
var _tops: Dictionary[Vector2i, Vector2i] = {}


static func edge_between(a: Vector2i, b: Vector2i) -> Vector3i:
	return Vector3i(mini(a.x, b.x), mini(a.y, b.y), 0 if a.x != b.x else 1)


static func is_upstairs(cell: Vector2i) -> bool:
	return cell.y >= UP.y


## The same place on the ground.
static func flat(cell: Vector2i) -> Vector2i:
	return cell - UP if is_upstairs(cell) else cell


## Where the corner of a cell is, or any point of the grid, on its own floor.
static func grid_point(at: Vector2) -> Vector3:
	if at.y >= UP.y:
		return Vector3(at.x * CELL, STOREY, (at.y - UP.y) * CELL)
	return Vector3(at.x * CELL, 0.0, at.y * CELL)


static func cell_center(cell: Vector2i) -> Vector3:
	return grid_point(Vector2(cell) + Vector2.ONE / 2)


## The middle of a rectangle's floor.
static func rect_center(rect: Rect2i) -> Vector3:
	return grid_point(Vector2(rect.position) + Vector2(rect.size) / 2)


## Knows nothing of stairs: ask cell_at where there may be any.
static func world_to_cell(pos: Vector3) -> Vector2i:
	var cell := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
	return cell + UP if pos.y > STOREY / 2 else cell


static func edge_center(edge: Vector3i) -> Vector3:
	return grid_point(Vector2(edge.x, edge.y) + (Vector2(1.0, 0.5) if edge.z == 0 else Vector2(0.5, 1.0)))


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
	_flights.clear()
	_tops.clear()
	for i in rooms.size():
		for part in parts(i):
			for y in range(part.position.y, part.end.y):
				for x in range(part.position.x, part.end.x):
					_room_by_cell[Vector2i(x, y)] = i
	for i in stairs.size():
		for cell: Vector2i in stairs[i].cells:
			_flights[cell] = i
			_room_by_cell[cell] = stairs[i].rooms[1]
		_tops[stairs[i].cells[-1]] = stairs[i].landing
		_tops[stairs[i].landing] = stairs[i].cells[-1]


## True for the cells a flight of stairs stands on.
func is_stair(cell: Vector2i) -> bool:
	return _flights.has(cell)


## The cell up or down the stairs from this one, or itself.
func beyond(cell: Vector2i) -> Vector2i:
	return _tops.get(cell, cell)


## The cell someone at this point is in. On stairs only one floor has room for them.
func cell_at(pos: Vector3) -> Vector2i:
	var cell := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
	return cell if _flights.has(cell) else world_to_cell(pos)


## How high the floor is under someone at this point.
func floor_at(pos: Vector3) -> float:
	var cell := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
	if _flights.has(cell):
		var flight := stairs[_flights[cell]]
		var dir := Vector3(flight.dir.x, 0, flight.dir.y)
		var climbed := (pos - cell_center(flight.cells[0])).dot(dir) / CELL + 0.5
		return STOREY * clampf(climbed / FLIGHT, 0.0, 1.0)
	return STOREY if pos.y > STOREY / 2 else 0.0


## The middle of a cell, at the height of its floor.
func stand_point(cell: Vector2i) -> Vector3:
	var at := cell_center(cell)
	at.y = floor_at(at)
	return at


## A rectangle on either floor, in pieces that leave out the stairs and the holes over them.
func without_stairs(rect: Rect2i) -> Array[Rect2i]:
	var pieces: Array[Rect2i] = [rect]
	for flight in stairs:
		var hole := Rect2i(flight.cells[0], Vector2i.ONE).merge(Rect2i(flight.cells[-1], Vector2i.ONE))
		if is_upstairs(rect.position):
			hole.position += UP
		var cut: Array[Rect2i] = []
		for piece in pieces:
			var gone := piece.intersection(hole)
			if not gone.has_area():
				cut.append(piece)
				continue
			for part: Rect2i in [
					Rect2i(piece.position, Vector2i(piece.size.x, gone.position.y - piece.position.y)),
					Rect2i(piece.position.x, gone.end.y, piece.size.x, piece.end.y - gone.end.y),
					Rect2i(piece.position.x, gone.position.y, gone.position.x - piece.position.x, gone.size.y),
					Rect2i(gone.end.x, gone.position.y, piece.end.x - gone.end.x, gone.size.y)]:
				if part.has_area():
					cut.append(part)
		pieces = cut
	return pieces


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


## Cells no one can stand in: props, free-standing stations and the holes over stairs.
func blocked_cells() -> Dictionary[Vector2i, bool]:
	var blocked: Dictionary[Vector2i, bool] = {}
	for prop in props:
		for cell: Vector2i in prop.cells:
			blocked[cell] = true
	for station in stations:
		if Shop.is_solid(station.kind):
			blocked[station.cell] = true
	for cell in _flights:
		blocked[cell + UP] = true
	return blocked


## Indoor cells reachable on foot from the spawn. With doors shut, this is the
## opening area; otherwise it is everything money can open.
func walkable(doors_open: bool, blocked: Dictionary[Vector2i, bool] = blocked_cells()) -> Dictionary[Vector2i, bool]:
	return _flood(spawn_cell, doors_open, blocked, true)


## True when all the floor can be reached with every door open, even if the flights of
## stairs led nowhere: each has to be a second way out, not the only one.
func is_connected_without_stairs(blocked: Dictionary[Vector2i, bool]) -> bool:
	var found := _flood(spawn_cell, true, blocked, false).size()
	if not stairs.is_empty():
		found += _flood(stairs[0].landing, true, blocked, false).size()
	return found == _room_by_cell.size() - blocked.size()


func _flood(from: Vector2i, doors_open: bool, blocked: Dictionary[Vector2i, bool], by_stairs: bool) -> Dictionary[Vector2i, bool]:
	var seen: Dictionary[Vector2i, bool] = {from: true}
	var queue: Array[Vector2i] = [from]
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
		var on := beyond(cell)
		if by_stairs and not seen.has(on) and not blocked.has(on):
			seen[on] = true
			queue.append(on)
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
			doorways, stairs, windows, stations, coffin, props]).sha256_text()
