class_name MapPlan
extends RefCounted
## The floor plan of one theme: which rooms there are, and what stands in them.
## MapGenerator calls draw first, then asks the rest while it fits doors,
## windows and stations. Draw only from _rng, or players would get different maps.
##
## Every plan puts its main open area first in the layout's rooms, and says in
## front which way that area looks out. Every open area must touch a building,
## because goods hang on walls, not on fences.

const MIN_SIDE := 5
## The width of the lanes in mazes, in cells.
const LANE := 2

var _layout: MapLayout
var _rng: MapRng


func _init(layout: MapLayout, rng: MapRng) -> void:
	_layout = layout
	_rng = rng


## Names the map and adds its rooms and buildings.
func draw() -> void:
	pass


## Rooms anyone may start in. They need two windows, so also two free outer walls or one long one.
func start_kinds() -> Array:
	return []


## What stands in a kind of room. Every part may be left out:
## - must: for each entry, the first of its rows that fits. Without any, the map is redrawn.
## - may: more rows, until the room is full enough.
## - middle: one of these, in the middle if there is space.
## - loose: more that stand free, with floor all round.
## A row is a list of pieces that stand side by side along a wall. A piece is [kind,
## cells along the wall, cells out from it], and the last can be left out of rows if it is 1.
func sets_for(_kind: StringName) -> Dictionary:
	return {}


## The kinds of room that are open to the sky.
func open_kinds() -> Array:
	return []


## The kind of prop that always stands mid-room, or empty. Open areas have no
## ceiling to hang a lamp from.
func centrepiece(kind: StringName) -> StringName:
	return &"lamp" if kind in open_kinds() else &""


## Pairs of kinds of room joined by double doors, and always joined if they touch.
func through() -> Array:
	return []


## The upper floor, asked for once the map is turned and in its place: {building, rect,
## kinds}. The rect is the ground under it, inside the building's main part, and at
## least twice MIN_SIDE long. The two kinds of room must not be open to the sky.
func storey() -> Dictionary:
	return {}


## The number of the first building of a kind.
func _find_building(kind: StringName) -> int:
	for i in _layout.buildings.size():
		if _layout.buildings[i].kind == kind:
			return i
	return -1


## True for a pair of rooms that must have a way between them, if there is space.
func must_join(a: int, b: int) -> bool:
	return is_wide(a, b) or is_gap(a, b)


## True for a pair of rooms that should be joined by a double door or gate.
func is_wide(a: int, b: int) -> bool:
	var pair := [_layout.kinds[a], _layout.kinds[b]]
	return through().has(pair) or through().has([pair[1], pair[0]])


## True for a pair of rooms with a hole in the wall between them, free to use. Never
## the start room, which has to be paid to leave.
func is_gap(_a: int, _b: int) -> bool:
	return false


func _add_room(rect: Rect2i, kind: StringName, building: int, annexes: Array[Rect2i] = []) -> void:
	_layout.rooms.append(rect)
	_layout.annexes.append(annexes)
	_layout.kinds.append(kind)
	_layout.building_of.append(building)


## Adds a building without any rooms yet, and returns its id for _add_room.
func _add_block(kind: StringName, rect: Rect2i, wings: Array[Rect2i] = []) -> int:
	_layout.buildings.append({kind = kind, rect = rect, wings = wings})
	return _layout.buildings.size() - 1


## Cuts a length into parts at least so long each, sharing out what is spare.
func _split(length: int, count: int, least: int) -> Array[int]:
	var parts: Array[int] = []
	parts.resize(count)
	parts.fill(least)
	for i in length - count * least:
		parts[_rng.randi_range(0, count - 1)] += 1
	return parts


## For plans drawn with the front facing down: mirrors the whole map or not, and
## turns it to face any way.
func _turn_at_random() -> void:
	var is_mirrored := _rng.chance(0.5)
	var turns := _rng.randi_range(0, 3)
	_layout.front = Vector2i.DOWN
	for i in turns:
		_layout.front = Vector2i(-_layout.front.y, _layout.front.x)
	for i in _layout.rooms.size():
		_layout.rooms[i] = _turned(_layout.rooms[i], is_mirrored, turns)
		for n in _layout.annexes[i].size():
			_layout.annexes[i][n] = _turned(_layout.annexes[i][n], is_mirrored, turns)
	for building in _layout.buildings:
		building.rect = _turned(building.rect, is_mirrored, turns)
		for n in building.wings.size():
			building.wings[n] = _turned(building.wings[n], is_mirrored, turns)
	for prop in _layout.props:
		for n in prop.cells.size():
			prop.cells[n] = _turned_cell(prop.cells[n], is_mirrored, turns)
		prop.wall = _turned_cell(prop.wall, is_mirrored, turns) - _turned_cell(Vector2i.ZERO, is_mirrored, turns)
	var edges: Dictionary[Vector3i, int] = {}
	for edge in _layout.edges:
		var cells := MapLayout.edge_cells(edge)
		edges[MapLayout.edge_between(_turned_cell(cells[0], is_mirrored, turns), _turned_cell(cells[1], is_mirrored, turns))] = _layout.edges[edge]
	_layout.edges = edges


func _turned_cell(cell: Vector2i, is_mirrored: bool, turns: int) -> Vector2i:
	return _turned(Rect2i(cell, Vector2i.ONE), is_mirrored, turns).position


func _turned(rect: Rect2i, is_mirrored: bool, turns: int) -> Rect2i:
	if is_mirrored:
		rect.position.x = -rect.end.x
	for i in turns:
		rect = Rect2i(-rect.end.y, rect.position.x, rect.size.y, rect.size.x)
	return rect


## What is left of a rectangle after cutting a piece off one end.
func _remainder(whole: Rect2i, piece: Rect2i) -> Rect2i:
	var axis := 0 if whole.size.x != piece.size.x else 1
	var rest := whole
	rest.size[axis] -= piece.size[axis]
	if piece.position[axis] == whole.position[axis]:
		rest.position[axis] = piece.end[axis]
	return rest


# --- Shapes, and what stands inside rooms ---

## Makes two rooms of a rectangle, one at either end. If they can wrap, the wall
## between them has a corner in it when there is space. Annexes go to the first room.
func _split_in_two(rect: Rect2i, names: Array, id: int, annexes: Array[Rect2i], can_wrap: bool) -> void:
	var axis := 0 if rect.size.x > rect.size.y else 1
	var length := rect.size[axis]
	var reach := mini(length - MIN_SIDE * 2, 3) if can_wrap else 0
	if reach < 2:
		reach = 0
	var cut := _rng.randi_range(MIN_SIDE, length - MIN_SIDE - reach)
	var first := rect
	first.size[axis] = cut
	var last := rect
	last.position[axis] += cut + reach
	last.size[axis] -= cut + reach
	var firsts := annexes.duplicate()
	var lasts: Array[Rect2i] = []
	if reach > 0:
		var share := _rng.randi_range(2, rect.size[1 - axis] - 2)
		var near := rect
		near.position[axis] += cut
		near.size[axis] = reach
		var far := near
		near.size[1 - axis] = share
		far.position[1 - axis] += share
		far.size[1 - axis] -= share
		firsts.append(near)
		lasts.append(far)
	_add_room(first, names[0], id, firsts)
	_add_room(last, names[1], id, lasts)


func _place_square(kind: StringName, rect: Rect2i, wall := Vector2i.ZERO) -> void:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	_layout.props.append({kind = kind, cells = cells, wall = wall})


## Fills a rectangle with lanes, going round and past each other but never to a dead end.
## One clearing is left, with a prop standing in it.
func _divide(rect: Rect2i, kind: MapLayout.Edge, most: int, middle: StringName) -> void:
	# The lanes are made of blocks, and barriers stand on the borders between them.
	var grid := rect.size / LANE
	var clearing := Rect2i(_rng.randi_range(0, grid.x - 2), _rng.randi_range(0, grid.y - 2), 2, 2)
	if grid.x > 4 or grid.y > 3:
		clearing.position = clearing.position.clamp(Vector2i(mini(1, grid.x - 3), mini(1, maxi(grid.y - 3, 0))), Vector2i(maxi(grid.x - 3, 0), maxi(grid.y - 3, 0)))
	_place_square(middle, Rect2i(rect.position + clearing.position * LANE + Vector2i.ONE, Vector2i.ONE))
	var borders := []
	for y in grid.y:
		for x in grid.x:
			var block := Vector2i(x, y)
			for next: Vector2i in [block + Vector2i.RIGHT, block + Vector2i.DOWN]:
				if next.x < grid.x and next.y < grid.y and not (clearing.has_point(block) and clearing.has_point(next)):
					borders.append([block, next])
	_rng.shuffle(borders)
	var shut := {}
	for border: Array in borders:
		if shut.size() == most:
			break
		shut[border] = true
		if not _flows(grid, shut):
			shut.erase(border)
	for border: Array in shut:
		_shut(rect, grid, border[0], border[1], kind)


## True when every block can be reached, and has at least two ways out.
func _flows(grid: Vector2i, shut: Dictionary) -> bool:
	var seen := {Vector2i.ZERO: true}
	var queue := [Vector2i.ZERO]
	while not queue.is_empty():
		var block: Vector2i = queue.pop_back()
		var ways := 0
		for dir in MapLayout.DIRS:
			var next := block + dir
			if not Rect2i(Vector2i.ZERO, grid).has_point(next) or shut.has([block, next]) or shut.has([next, block]):
				continue
			ways += 1
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
		if ways < 2:
			return false
	return seen.size() == grid.x * grid.y


## Stands a barrier between two blocks. The last row and column take up any odd cell.
func _shut(rect: Rect2i, grid: Vector2i, a: Vector2i, b: Vector2i, kind: MapLayout.Edge) -> void:
	var dir := b - a
	var along := Vector2i(dir.y, dir.x)
	var axis := 0 if along.x != 0 else 1
	var count := LANE
	if a[axis] == grid[axis] - 1:
		count += rect.size[axis] % LANE
	var corner := rect.position + a * LANE + dir * (LANE - 1)
	for i in count:
		_layout.edges[MapLayout.edge_between(corner + along * i, corner + along * i + dir)] = kind


## A barrier across a room, from one of its sides inwards. It does nothing where
## that side is open to another part of the room, and would leave it standing loose.
func _jut(room: int, axis: int, at: int, is_far: bool, length: int, kind: MapLayout.Edge) -> void:
	var rect := _layout.rooms[room]
	var along := Vector2i.RIGHT if axis == 0 else Vector2i.DOWN
	var inwards := Vector2i(along.y, along.x)
	var cell := rect.position + along * (at - 1)
	if is_far:
		cell += inwards * (rect.size[1 - axis] - 1)
		inwards = -inwards
	for part: Rect2i in _layout.annexes[room]:
		if part.has_point(cell - inwards) or part.has_point(cell - inwards + along):
			return
	for i in length:
		_layout.edges[MapLayout.edge_between(cell + inwards * i, cell + inwards * i + along)] = kind
