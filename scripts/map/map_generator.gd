class_name MapGenerator
extends RefCounted
## Turns a seed into a MapLayout. All randomness must come from _rng: the global
## functions (randi, Array.shuffle, pick_random) would make peers disagree.

## Raise this whenever a change here alters the maps. It feeds the daily seed and
## separates leaderboards, and the golden test in test_map.gd will remind you.
const VERSION := 1

const YARD := 5
const MIN_ROOM := 5
const MAX_ROOM_AREA := 54
const MIN_ROOMS := 7
const MAX_ROOMS := 10
const EXTRA_DOOR_CHANCE := 0.45
const FREE_DOORWAY_CHANCE := 0.15
const MAX_ATTEMPTS := 60

const ADJECTIVES := ["Drowned", "Hollow", "Rusted", "Quiet", "Burnt", "Crooked", "Frostbitten", "Forgotten", "Sunken", "Splintered", "Weeping", "Pale"]
const PLACES := ["Cannery", "Sanatorium", "Foundry", "Observatory", "Rail Depot", "Boathouse", "Distillery", "Archive", "Sawmill", "Schoolhouse", "Waterworks", "Theatre"]

var _rng := RandomNumberGenerator.new()
var _layout: MapLayout


static func generate(map_seed: int) -> MapLayout:
	return MapGenerator.new()._run(map_seed)


func _run(map_seed: int) -> MapLayout:
	_rng.seed = map_seed
	for attempt in MAX_ATTEMPTS:
		_layout = MapLayout.new()
		_layout.map_seed = map_seed
		if _try():
			return _layout
	push_error("No valid map for seed %d" % map_seed)
	return _layout


## A few random layouts cannot fit everything; those return false and are redrawn.
func _try() -> bool:
	_layout.title = "The %s %s" % [_pick(ADJECTIVES), _pick(PLACES)]
	_layout.theme = _rng.randi_range(0, MapBuilder.THEMES.size() - 1)
	var extent := Vector2i(_rng.randi_range(22, 28), _rng.randi_range(17, 23))
	_layout.size = extent + Vector2i(YARD, YARD) * 2
	_split(Rect2i(Vector2i(YARD, YARD), extent))
	_layout.index_rooms()
	if not _drop_rooms():
		return false
	_add_walls()
	return _choose_start() and _connect_rooms() and _add_windows() and _add_stations() and _add_props()


func _pick(options: Array) -> Variant:
	return options[_rng.randi_range(0, options.size() - 1)]


func _shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap


func _split(rect: Rect2i) -> void:
	var can_x := rect.size.x >= MIN_ROOM * 2
	var can_y := rect.size.y >= MIN_ROOM * 2
	if rect.get_area() <= MAX_ROOM_AREA or not (can_x or can_y):
		_layout.rooms.append(rect)
		return
	var split_x := can_x
	if can_x and can_y:
		split_x = _rng.randf() < float(rect.size.x) / (rect.size.x + rect.size.y)
	var first := rect
	var second := rect
	var axis := 0 if split_x else 1
	var cut := _rng.randi_range(MIN_ROOM, rect.size[axis] - MIN_ROOM)
	first.size[axis] = cut
	second.position[axis] += cut
	second.size[axis] -= cut
	_split(first)
	_split(second)


## Removes rooms to leave courtyards and a ragged outline, keeping one building.
func _drop_rooms() -> bool:
	var target := _rng.randi_range(MIN_ROOMS, MAX_ROOMS)
	var order: Array = _layout.rooms.duplicate()
	_shuffle(order)
	for room: Rect2i in order:
		if _layout.rooms.size() <= target:
			break
		var index := _layout.rooms.find(room)
		_layout.rooms.remove_at(index)
		_layout.index_rooms()
		if not _is_one_building():
			_layout.rooms.insert(index, room)
			_layout.index_rooms()
	return _layout.rooms.size() >= MIN_ROOMS and _layout.rooms.size() <= MAX_ROOMS


func _is_one_building() -> bool:
	var links := _links()
	var seen := {0: true}
	var queue := [0]
	while not queue.is_empty():
		var room: int = queue.pop_back()
		for pair: Vector2i in links:
			for other: int in [pair.x, pair.y]:
				if (pair.x == room or pair.y == room) and not seen.has(other):
					seen[other] = true
					queue.append(other)
	return seen.size() == _layout.rooms.size()


## Room pairs that could share a door, mapped to the [cell, dir] spots for it.
## Spots at the ends of a shared wall are left out, so doors never touch corners.
func _links() -> Dictionary[Vector2i, Array]:
	var links: Dictionary[Vector2i, Array] = {}
	for a in _layout.rooms.size():
		for dir: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var along := Vector2i(dir.y, dir.x)
			for cell in _side_cells(_layout.rooms[a], dir):
				var b := _layout.room_at(cell + dir)
				if b == MapLayout.OUTSIDE:
					continue
				var is_middle := true
				for side: Vector2i in [along, -along]:
					if _layout.room_at(cell + side) != a or _layout.room_at(cell + side + dir) != b:
						is_middle = false
				if is_middle:
					links.get_or_add(Vector2i(a, b), []).append([cell, dir])
	return links


## Cells of rect lying along the side that faces dir.
func _side_cells(rect: Rect2i, dir: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if not rect.has_point(Vector2i(x, y) + dir):
				cells.append(Vector2i(x, y))
	return cells


func _add_walls() -> void:
	for room in _layout.rooms:
		for dir in MapLayout.DIRS:
			for cell in _side_cells(room, dir):
				_layout.edges[MapLayout.edge_between(cell, cell + dir)] = MapLayout.Edge.WALL


func _choose_start() -> bool:
	var options := []
	for i in _layout.rooms.size():
		if _window_spots(i).size() >= 2:
			options.append(i)
	if options.is_empty():
		return false
	_layout.start_room = _pick(options)
	var room := _layout.rooms[_layout.start_room]
	_layout.spawn_cell = room.position + room.size / 2
	return true


## Joins every room to the start with a random tree of doors, then adds extra
## doors so the finished map has loops to run around.
func _connect_rooms() -> bool:
	var links := _links()
	var pairs: Array = links.keys()
	_shuffle(pairs)
	_layout.depths.resize(_layout.rooms.size())
	_layout.depths.fill(-1)
	_layout.depths[_layout.start_room] = 0
	var frontier: Array[int] = [_layout.start_room]
	var extras := []
	while not frontier.is_empty():
		var room: int = frontier.pop_front()
		for pair: Vector2i in pairs:
			if pair.x != room and pair.y != room:
				continue
			var other := pair.y if pair.x == room else pair.x
			if _layout.depths[other] == -1:
				_layout.depths[other] = _layout.depths[room] + 1
				frontier.append(other)
				var is_free := room != _layout.start_room and _rng.randf() < FREE_DOORWAY_CHANCE
				_add_door(pair, _pick(links[pair]), is_free)
			elif not extras.has(pair) and not _is_joined(pair):
				extras.append(pair)
	if extras.is_empty():
		return false
	for i in extras.size():
		if i == 0 or _rng.randf() < EXTRA_DOOR_CHANCE:
			_add_door(extras[i], _pick(links[extras[i]]), false)
	return true


func _is_joined(pair: Vector2i) -> bool:
	for door in _layout.doors + _layout.doorways:
		if door.rooms == [pair.x, pair.y]:
			return true
	return false


func _add_door(pair: Vector2i, spot: Array, is_free: bool) -> void:
	var cell: Vector2i = spot[0]
	var other: Vector2i = cell + spot[1]
	var edge := MapLayout.edge_between(cell, other)
	if is_free:
		_layout.edges[edge] = MapLayout.Edge.DOORWAY
		_layout.doorways.append({edge = edge, rooms = [pair.x, pair.y]})
		return
	_layout.edges[edge] = MapLayout.Edge.DOOR
	var depth := maxi(_layout.depths[pair.x], _layout.depths[pair.y])
	var cost := 500 + 250 * clampi(depth, 1, 3)
	_layout.doors.append({edge = edge, cells = [cell, other], rooms = [pair.x, pair.y], cost = cost})


func _is_near_opening(cell: Vector2i) -> bool:
	for dir in MapLayout.DIRS:
		if _layout.kind_between(cell, cell + dir) > MapLayout.Edge.WALL:
			return true
	return false


## Outer wall spots with open ground beyond, where zombies can gather.
func _window_spots(room_index: int) -> Array:
	var spots := []
	var room := _layout.rooms[room_index]
	for dir in MapLayout.DIRS:
		var along := Vector2i(dir.y, dir.x)
		for cell in _side_cells(room, dir):
			if not (room.has_point(cell + along) and room.has_point(cell - along)):
				continue
			var is_clear := true
			for step in range(1, 4):
				if _layout.room_at(cell + dir * step) != MapLayout.OUTSIDE:
					is_clear = false
			if is_clear:
				spots.append([cell, dir])
	return spots


func _add_windows() -> bool:
	for i in _layout.rooms.size():
		var is_start := i == _layout.start_room
		var wanted := _rng.randi_range(2, 3) if is_start else _rng.randi_range(1, 2)
		var spots := _window_spots(i)
		_shuffle(spots)
		var placed: Array[Vector2i] = []
		for spot: Array in spots:
			if placed.size() == wanted:
				break
			var cell: Vector2i = spot[0]
			var is_crowded := _is_near_opening(cell)
			for other in placed:
				if (cell - other).length_squared() < 9:
					is_crowded = true
			if is_crowded:
				continue
			var outside: Vector2i = cell + spot[1]
			var edge := MapLayout.edge_between(cell, outside)
			_layout.edges[edge] = MapLayout.Edge.WINDOW
			_layout.windows.append({edge = edge, inside = cell, outside = outside, room = i, spawn = cell + spot[1] * 3})
			placed.append(cell)
		if is_start and placed.size() < 2:
			return false
	return true


func _add_stations() -> bool:
	var by_depth := []
	var order := range(_layout.rooms.size())
	_shuffle(order)
	for depth in range(1, _layout.rooms.size()):
		for room: int in order:
			if _layout.depths[room] == depth:
				by_depth.append(room)
	var middle := [[&"ammo", &""], [&"weapon", &"smg"], [&"box", &""], [&"perk", &"tough"], [&"perk", &"quick"], [&"perk", &"swift"]]
	_shuffle(middle)
	var goods := [[&"weapon", &"shotgun"]] + middle + [[&"weapon", &"rifle"]]
	if not _place_station(_layout.start_room, &"weapon", &"carbine"):
		return false
	for i in goods.size():
		# Spread evenly from the nearest room to the furthest.
		var room: int = by_depth[i * (by_depth.size() - 1) / (goods.size() - 1)]
		if not _place_station(room, goods[i][0], goods[i][1]):
			return false
	return true


func _place_station(room: int, kind: StringName, item: StringName) -> bool:
	var spots := []
	for dir in MapLayout.DIRS:
		for cell in _side_cells(_layout.rooms[room], dir):
			if _layout.kind_between(cell, cell + dir) == MapLayout.Edge.WALL and cell != _layout.spawn_cell \
					and not _is_near_opening(cell) and not _is_near_station(cell):
				spots.append([cell, dir])
	_shuffle(spots)
	for spot: Array in spots:
		_layout.stations.append({kind = kind, item = item, cell = spot[0], wall_dir = spot[1], room = room})
		if _everything_reachable():
			return true
		_layout.stations.pop_back()
	return false


func _is_near_station(cell: Vector2i) -> bool:
	for station in _layout.stations:
		var offset: Vector2i = (station.cell - cell).abs()
		if maxi(offset.x, offset.y) <= 1:
			return true
	return false


func _everything_reachable() -> bool:
	var blocked := _layout.blocked_cells()
	return _layout.walkable(true, blocked).size() == _layout.indoor_cells().size() - blocked.size()


## Pillars and crates, each with clear floor on every side so they can be circled.
func _add_props() -> bool:
	for room in _layout.rooms:
		for i in _rng.randi_range(0, room.get_area() / 16):
			var cells: Array[Vector2i] = [Vector2i(
					_rng.randi_range(room.position.x + 1, room.end.x - 2),
					_rng.randi_range(room.position.y + 1, room.end.y - 2))]
			if _rng.randf() < 0.4:
				cells.append(cells[0] + _pick([Vector2i.RIGHT, Vector2i.DOWN]))
			if _has_clear_floor(cells, room):
				_layout.props.append_array(cells)
	return _everything_reachable()


func _has_clear_floor(cells: Array[Vector2i], room: Rect2i) -> bool:
	var blocked := _layout.blocked_cells()
	for cell in cells:
		if _is_near_station(cell):
			return false
		for y in range(-1, 2):
			for x in range(-1, 2):
				var near := cell + Vector2i(x, y)
				if not room.has_point(near) or blocked.has(near):
					return false
		if (cell - _layout.spawn_cell).length_squared() <= 2:
			return false
	return true
