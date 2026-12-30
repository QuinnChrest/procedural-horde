class_name Furnisher
extends RefCounted
## Furnishes the rooms of a finished floor plan. What belongs in a room comes from the
## theme's plan as sets: pieces that stand side by side along a wall, in order. This
## finds places for them that leave the room good to fight in:
##
## - Doors, windows, goods and stairs are kept clear.
## - Every piece against a wall has free floor in front of it, so no two rows meet in a
##   corner where someone could stand out of reach.
## - No free cell is left with only one way out.
##
## Draws only from the generator's _rng, or players would get different maps.

## How much of the floor may be taken up, by goods as well.
const COVER := 0.3
const OPEN_COVER := 0.17
## Rooms no wider than this have furniture on one side only of what stands in the middle.
const NARROW := 6

var _layout: MapLayout
var _plan: MapPlan
var _rng: MapRng
var _blocked: Dictionary[Vector2i, bool] = {}
## Cells that must stay free.
var _kept: Dictionary[Vector2i, bool] = {}
## Cells beside something that stands in the middle of a room.
var _around: Dictionary[Vector2i, bool] = {}


func _init(layout: MapLayout, plan: MapPlan, rng: MapRng) -> void:
	_layout = layout
	_plan = plan
	_rng = rng


## False when something that a room must have does not fit anywhere.
func furnish() -> bool:
	_blocked = _layout.blocked_cells()
	_keep_ways_clear()
	if _has_shut_in_bed():
		return false
	for room in _layout.rooms.size():
		if not _furnish_room(room):
			return false
	return _layout.is_connected_without_stairs(_blocked)


## The plan stands some beds before goods are placed, which may leave a pocket between.
func _has_shut_in_bed() -> bool:
	for prop in _layout.props:
		if prop.wall == Vector2i.ZERO:
			continue
		for cell: Vector2i in prop.cells:
			for dir in MapLayout.DIRS:
				if _is_open(cell, cell + dir) and _ways(cell + dir) < 2:
					return true
	return false


func _keep_ways_clear() -> void:
	for opening: Dictionary in _layout.doors + _layout.doorways:
		for edge: Vector3i in opening.edges:
			var cells := MapLayout.edge_cells(edge)
			_kept[cells[0]] = true
			_kept[cells[1]] = true
			_kept[cells[0] * 2 - cells[1]] = true
			_kept[cells[1] * 2 - cells[0]] = true
	for window in _layout.windows:
		_kept[window.inside] = true
		_kept[window.inside * 2 - window.outside] = true
	for flight in _layout.stairs:
		_kept[flight.foot] = true
		_kept[flight.landing] = true
	for station in _layout.stations:
		_kept[station.cell] = true
		_kept[station.cell - station.wall_dir] = true


func _furnish_room(room: int) -> bool:
	var kind := _layout.kinds[room]
	var sets := _plan.sets_for(kind)
	var centre := _plan.centrepiece(kind)
	if centre != &"":
		var middle := _layout.rooms[room].position + _layout.rooms[room].size / 2
		if not _place_loose([centre, 1, 1], room, [Rect2i(middle, Vector2i.ONE)]):
			return false
	var is_open := _layout.building_of[room] == MapLayout.OUTSIDE
	if sets.has("middle") and not _place_in_the_middle(sets.middle, room):
		if room == _layout.start_room and not _settle_spawn(room):
			return false
	elif room == _layout.start_room and not sets.has("middle") and not _settle_spawn(room):
		return false
	for options: Array in sets.get("must", []):
		if not options.any(func(row: Array) -> bool: return _place_row(row, room)):
			return false
	var most := _floor_area(room) * (OPEN_COVER if is_open else COVER)
	var loose: Array = sets.get("loose", []).duplicate()
	_rng.shuffle(loose)
	for piece: Array in loose:
		if _covered(room) + piece[1] * piece[2] <= most:
			_place_loose(piece, room, _spots(piece, room))
	var more: Array = sets.get("may", []).duplicate()
	_rng.shuffle(more)
	for row: Array in more:
		var size := 0
		for piece: Array in row:
			size += piece[1] * _depth(piece)
		if _covered(room) + size <= most:
			_place_row(row, room)
	return true


func _floor_area(room: int) -> int:
	return _cells(room).size()


func _covered(room: int) -> int:
	return _cells(room).filter(func(cell: Vector2i) -> bool: return _blocked.has(cell)).size()


func _cells(room: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for part in _layout.parts(room):
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				if _layout.room_at(Vector2i(x, y)) == room:
					cells.append(Vector2i(x, y))
	return cells


# --- In the middle ---

## One of these, as near the middle as it can be. In the first room it must leave a
## good place to start in as well.
func _place_in_the_middle(pieces: Array, room: int) -> bool:
	var is_start := room == _layout.start_room
	var choice := pieces.duplicate()
	_rng.shuffle(choice)
	for piece: Array in choice:
		var spots := _spots(piece, room)
		var centre := Vector2(_layout.rooms[room].position) + Vector2(_layout.rooms[room].size) / 2
		var ranked := spots.map(func(rect: Rect2i) -> Array: return [(Vector2(rect.position) + Vector2(rect.size) / 2).distance_squared_to(centre), rect])
		ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1].position < b[1].position))
		for entry: Array in ranked.slice(0, 8):
			var kept := _kept.duplicate()
			if not _place_loose(piece, room, [entry[1]]):
				continue
			if not is_start or _settle_spawn(room):
				return true
			for cell: Vector2i in _layout.props.pop_back().cells:
				_blocked.erase(cell)
			_kept = kept
			_around.clear()
	return false


## Players start on the free floor nearest the middle, with room for four.
func _settle_spawn(room: int) -> bool:
	var rect := _layout.rooms[room]
	var centre := rect.position + rect.size / 2
	var best := Vector2i.ZERO
	var nearest := 1000
	for cell in _cells(room):
		var far := (cell - centre).length_squared()
		if far >= nearest or _blocked.has(cell) or _layout.stations.any(func(station: Dictionary) -> bool: return station.cell == cell):
			continue
		if MapLayout.DIRS.all(func(dir: Vector2i) -> bool: return _is_open(cell, cell + dir)):
			nearest = far
			best = cell
	if nearest == 1000:
		return false
	_layout.spawn_cell = best
	_kept[best] = true
	for dir in MapLayout.DIRS:
		_kept[best + dir] = true
	return true


## Everywhere a piece fits in a room, either way round.
func _spots(piece: Array, room: int) -> Array:
	var spots := []
	var sizes := [Vector2i(piece[1], piece[2])]
	if piece[1] != piece[2]:
		sizes.append(Vector2i(piece[2], piece[1]))
	for cell in _cells(room):
		for size: Vector2i in sizes:
			spots.append(Rect2i(cell, size))
	_rng.shuffle(spots)
	return spots.filter(func(rect: Rect2i) -> bool: return _has_clear_floor(rect, room))


func _place_loose(piece: Array, room: int, spots: Array) -> bool:
	for rect: Rect2i in spots:
		if not _has_clear_floor(rect, room):
			continue
		var cells: Array[Vector2i] = []
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				cells.append(Vector2i(x, y))
		_layout.props.append({kind = piece[0], cells = cells, wall = Vector2i.ZERO})
		for cell in cells:
			_blocked[cell] = true
		for y in range(rect.position.y - 1, rect.end.y + 1):
			for x in range(rect.position.x - 1, rect.end.x + 1):
				if not rect.has_point(Vector2i(x, y)):
					_kept[Vector2i(x, y)] = true
					_around[Vector2i(x, y)] = true
		return true
	return false


## True with free floor on every side, so that it can be circled.
func _has_clear_floor(rect: Rect2i, room: int) -> bool:
	for y in range(rect.position.y - 1, rect.end.y + 1):
		for x in range(rect.position.x - 1, rect.end.x + 1):
			var cell := Vector2i(x, y)
			if _layout.room_at(cell) != room or _blocked.has(cell) or (rect.has_point(cell) and _kept.has(cell)):
				return false
			# Nor may a rail or an inner wall pass close by.
			if (x < rect.end.x and _layout.kind_between(cell, cell + Vector2i.RIGHT) != MapLayout.Edge.OPEN) \
					or (y < rect.end.y and _layout.kind_between(cell, cell + Vector2i.DOWN) != MapLayout.Edge.OPEN):
				return false
	return true


# --- Along the walls ---

static func _depth(piece: Array) -> int:
	return piece[2] if piece.size() > 2 else 1


## Stands a row of pieces against a wall, in a corner or beside other things if it can.
func _place_row(row: Array, room: int) -> bool:
	row = row.duplicate()
	if _rng.chance(0.5):
		row.reverse()
	var spots := []
	for dir in MapLayout.DIRS:
		for cell in _cells(room):
			if _layout.room_at(cell + dir) == room:
				continue
			var fit := _try_row(row, room, cell, dir)
			if fit >= 0:
				spots.append([fit, cell, dir])
	_rng.shuffle(spots)
	for wanted: int in [2, 1, 0]:
		for spot: Array in spots:
			if spot[0] == wanted and _stand(row, room, spot[1], spot[2]):
				return true
	return false


## How many ends of a row would be against something here, or -1 if it does not fit.
func _try_row(row: Array, room: int, from: Vector2i, dir: Vector2i) -> int:
	var along := Vector2i(absi(dir.y), absi(dir.x))
	var cell := from
	var is_lane := false
	for piece: Array in row:
		for i: int in piece[1]:
			if _layout.room_at(cell) != room or _layout.kind_between(cell, cell + dir) != MapLayout.Edge.WALL:
				return -1
			if cell != from and _layout.kind_between(cell - along, cell) != MapLayout.Edge.OPEN:
				return -1
			for step in _depth(piece):
				var at := cell - dir * step
				if _blocked.has(at) or _kept.has(at) or not _is_open(at, at - dir) or _layout.room_at(at) != room:
					return -1
				if step > 0 and i > 0 and _layout.kind_between(at - along, at) != MapLayout.Edge.OPEN:
					return -1
			if _around.has(cell - dir * _depth(piece)):
				is_lane = true
			cell += along
	if is_lane and _is_shut_in(room, dir):
		return -1
	var ends := 0
	for end: Array in [[from, -along], [cell - along, along]]:
		if not _is_open(end[0], end[0] + end[1]):
			ends += 1
	return ends


## True when there is already something on the other side of a narrow room.
func _is_shut_in(room: int, dir: Vector2i) -> bool:
	var size := _layout.rooms[room].size
	if (size.x if dir.x != 0 else size.y) > NARROW:
		return false
	return _layout.props.any(func(prop: Dictionary) -> bool: return prop.wall == -dir and _layout.room_at(prop.cells[0]) == room)


func _is_open(from: Vector2i, to: Vector2i) -> bool:
	return _layout.kind_between(from, to) == MapLayout.Edge.OPEN and _layout.room_at(to) != MapLayout.OUTSIDE and not _blocked.has(to)


## The ways out of a free cell.
func _ways(cell: Vector2i) -> int:
	var ways := 0 if _layout.beyond(cell) == cell else 1
	for dir in MapLayout.DIRS:
		if _is_open(cell, cell + dir) or _layout.kind_between(cell, cell + dir) in [MapLayout.Edge.DOORWAY, MapLayout.Edge.DOOR, MapLayout.Edge.WINDOW]:
			ways += 1
	return ways


func _reach(from: Vector2i) -> int:
	var room := _layout.room_at(from)
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for dir in MapLayout.DIRS:
			var next := cell + dir
			if not seen.has(next) and _layout.room_at(next) == room and _is_open(cell, next):
				seen[next] = true
				queue.append(next)
	return seen.size()


## Puts a row in place, unless that would cut off some floor or make a pocket.
func _stand(row: Array, room: int, from: Vector2i, dir: Vector2i) -> bool:
	var along := Vector2i(absi(dir.y), absi(dir.x))
	var pieces: Array[Dictionary] = []
	var taken: Array[Vector2i] = []
	var fronts: Array[Vector2i] = []
	var start := from
	for piece: Array in row:
		var cells: Array[Vector2i] = []
		for step in _depth(piece):
			for i: int in piece[1]:
				cells.append(start + along * i - dir * step)
		for i: int in piece[1]:
			fronts.append(start + along * i - dir * _depth(piece))
		pieces.append({kind = piece[0], cells = cells, wall = dir})
		taken.append_array(cells)
		start += along * piece[1]
	if fronts.any(func(cell: Vector2i) -> bool: return taken.has(cell)):
		return false
	var before := _reach(fronts[0])
	var near: Dictionary[Vector2i, int] = {}
	for cell in taken:
		for way in MapLayout.DIRS:
			var next := cell + way
			if not taken.has(next) and not _blocked.has(next) and _layout.room_at(next) == room:
				near[next] = _ways(next)
	for cell in taken:
		_blocked[cell] = true
	var is_good := _reach(fronts[0]) == before - taken.size() \
			and near.keys().all(func(cell: Vector2i) -> bool: return near[cell] < 2 or _ways(cell) >= 2)
	if not is_good:
		for cell in taken:
			_blocked.erase(cell)
		return false
	for cell in fronts:
		_kept[cell] = true
	_layout.props.append_array(pieces)
	return true
