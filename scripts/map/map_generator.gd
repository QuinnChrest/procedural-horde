class_name MapGenerator
extends RefCounted
## Turns a seed into a MapLayout. All randomness must come from _rng: the global
## functions (randi, Array.shuffle, pick_random) would make peers disagree.
##
## A theme supplies the floor plan and says what stands in each room. The walls,
## doors, windows and stations are added here, the same way for every theme. Then
## Furnisher furnishes the rooms.

## Raise this whenever a change here alters the maps. It feeds the daily seed and
## separates leaderboards, and the golden test in test_map.gd will remind you.
const VERSION := 11

## The kinds of map there are. Each needs a plan here and a look in MapBuilder.
const THEMES: Array[StringName] = [&"farm", &"hospital", &"station"]
## Palettes to choose from in every theme: see PALETTES in each look.
const LOOKS := 4
const YARD := 5
const MIN_ROOMS := 7
const MAX_ROOMS := 10
const EXTRA_DOOR_CHANCE := 0.45
const FREE_DOORWAY_CHANCE := 0.15
const MAX_ATTEMPTS := 60
## Windows upstairs, when there is room, so that nobody can hold out there by the stairs.
const UPPER_WINDOWS := 2

var _rng := MapRng.new()
var _layout: MapLayout
var _plan: MapPlan


static func generate(map_seed: int) -> MapLayout:
	return MapGenerator.new()._run(map_seed)


## The theme a seed gives, without drawing the map.
static func theme_of(map_seed: int) -> StringName:
	return MapGenerator.new()._pick_theme(map_seed)


## Chosen once, so a theme that needs more drafts is not picked less often.
func _pick_theme(map_seed: int) -> StringName:
	_rng.seed = map_seed
	return _rng.pick(THEMES)


func _run(map_seed: int) -> MapLayout:
	var theme := _pick_theme(map_seed)
	for attempt in MAX_ATTEMPTS:
		_layout = MapLayout.new()
		_layout.map_seed = map_seed
		_layout.theme = theme
		_layout.attempts = attempt + 1
		if _try():
			return _layout
	push_error("No valid map for seed %d" % map_seed)
	return _layout


## A few random layouts cannot fit everything; those return false and are redrawn.
func _try() -> bool:
	_layout.look = _rng.randi_range(0, LOOKS - 1)
	match _layout.theme:
		&"farm":
			_plan = FarmPlan.new(_layout, _rng)
		&"hospital":
			_plan = HospitalPlan.new(_layout, _rng)
		&"station":
			_plan = StationPlan.new(_layout, _rng)
	_plan.draw()
	if _layout.rooms.size() < MIN_ROOMS or _layout.rooms.size() > MAX_ROOMS:
		return false
	_layout.frame(YARD)
	if not _is_one_place(_links()) or not _add_storey():
		return false
	_add_walls()
	return _choose_start() and _connect_rooms() and _add_windows() and _add_stations() and Furnisher.new(_layout, _plan, _rng).furnish()


## True when there is a way between all rooms on the ground that needs no stairs.
func _is_one_place(links: Dictionary[Vector2i, Array]) -> bool:
	var seen := {0: true}
	var queue := [0]
	while not queue.is_empty():
		var room: int = queue.pop_back()
		for pair: Vector2i in links:
			for other: int in [pair.x, pair.y]:
				if (pair.x == room or pair.y == room) and not seen.has(other) and not _is_above(other):
					seen[other] = true
					queue.append(other)
	return seen.size() == range(_layout.rooms.size()).filter(func(i: int) -> bool: return not _is_above(i)).size()


## Puts two rooms on top of a building, each with stairs of its own and with a way
## between them, so that nobody up there has only one way out.
func _add_storey() -> bool:
	var plan := _plan.storey()
	var axis: int = 0 if plan.rect.size.x > plan.rect.size.y else 1
	var near: Rect2i = plan.rect
	near.size[axis] = _rng.randi_range(MapPlan.MIN_SIDE, plan.rect.size[axis] - MapPlan.MIN_SIDE)
	var far: Rect2i = plan.rect
	far.position[axis] = near.end[axis]
	far.size[axis] -= near.size[axis]
	var kinds: Array = plan.kinds
	_rng.shuffle(kinds)
	var ground := _links()
	for i in 2:
		_layout.rooms.append(Rect2i([near, far][i].position + MapLayout.UP, [near, far][i].size))
		_layout.annexes.append([])
		_layout.kinds.append(kinds[i])
		_layout.building_of.append(plan.building)
	_layout.index_rooms()
	for room: int in [_layout.rooms.size() - 2, _layout.rooms.size() - 1]:
		if not _add_stairs(room, ground):
			return false
	return _links().has(Vector2i(_layout.rooms.size() - 2, _layout.rooms.size() - 1))


## Stands a flight somewhere along a wall below an upper room, without cutting any
## floor off or taking the last place for a way that must be there.
func _add_stairs(above: int, ground: Dictionary[Vector2i, Array]) -> bool:
	var spots := _stair_spots(above)
	_rng.shuffle(spots)
	# Outer walls last: they are wanted for windows.
	var is_inner := func(flight: Dictionary) -> bool: return flight.cells.all(func(cell: Vector2i) -> bool:
		return MapLayout.DIRS.all(func(dir: Vector2i) -> bool: return _layout.room_at(cell + dir) != MapLayout.OUTSIDE))
	spots = spots.filter(is_inner) + spots.filter(func(flight: Dictionary) -> bool: return not is_inner.call(flight))
	for flight: Dictionary in spots:
		_layout.stairs.append(flight)
		_layout.index_rooms()
		if _is_whole(flight.rooms[0]) and _is_whole(above) and _keeps_ways(ground):
			return true
		_layout.stairs.pop_back()
		_layout.index_rooms()
	return false


func _keeps_ways(ground: Dictionary[Vector2i, Array]) -> bool:
	var links := _links()
	for pair in ground:
		if not links.has(pair) and _plan.must_join(pair.x, pair.y):
			return false
	return _is_one_place(links)


func _stair_spots(above: int) -> Array:
	var spots := []
	var blocked := _layout.blocked_cells()
	var over := _layout.rooms[above]
	for y in range(over.position.y, over.end.y):
		for x in range(over.position.x, over.end.x):
			var landing := Vector2i(x, y)
			for dir in MapLayout.DIRS:
				var top := landing - dir
				var bottom := top - dir * (MapLayout.FLIGHT - 1)
				if blocked.has(landing) or not over.has_point(top) or not over.has_point(bottom):
					continue
				var cells: Array[Vector2i] = []
				for i in MapLayout.FLIGHT:
					cells.append(bottom + dir * i - MapLayout.UP)
				var foot := cells[0] - dir
				var below := _layout.room_at(foot)
				if _can_hold_stairs(cells, foot, below, blocked):
					spots.append({cells = cells, dir = dir, foot = foot, landing = landing, rooms = [below, above]})
	return spots


## True along a wall, with nothing in the way and no rail or inner wall touching it.
func _can_hold_stairs(cells: Array[Vector2i], foot: Vector2i, below: int, blocked: Dictionary[Vector2i, bool]) -> bool:
	if below == MapLayout.OUTSIDE or blocked.has(foot) or _layout.is_stair(foot):
		return false
	var along := cells[1] - cells[0]
	var side := Vector2i(along.y, along.x)
	for cell in cells:
		if blocked.has(cell) or _layout.room_at(cell) != below or blocked.has(cell + MapLayout.UP):
			return false
		for dir in MapLayout.DIRS:
			if _layout.kind_between(cell, cell + dir) != MapLayout.Edge.OPEN:
				return false
			# Beside another hole there would be nothing to stand a rail on.
			if blocked.has(cell + MapLayout.UP + dir):
				return false
	return [side, -side].any(func(way: Vector2i) -> bool:
		return cells.all(func(cell: Vector2i) -> bool: return _layout.room_at(cell + way) != below))


## True when all the floor of a room can be reached from any part of it.
func _is_whole(room: int) -> bool:
	var blocked := _layout.blocked_cells()
	var cells := {}
	for part in _layout.parts(room):
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				var cell := Vector2i(x, y)
				if _layout.room_at(cell) == room and not blocked.has(cell):
					cells[cell] = true
	var queue := [cells.keys()[0]]
	var seen := {queue[0]: true}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for dir in MapLayout.DIRS:
			if cells.has(cell + dir) and not seen.has(cell + dir) and _layout.kind_between(cell, cell + dir) == MapLayout.Edge.OPEN:
				seen[cell + dir] = true
				queue.append(cell + dir)
	return seen.size() == cells.size()


func _is_above(room: int) -> bool:
	return MapLayout.is_upstairs(_layout.rooms[room].position)


## Room pairs that could share a door, mapped to the [cell, dir] spots for it.
## Spots at the ends of a shared wall are left out, so doors never touch corners.
func _links() -> Dictionary[Vector2i, Array]:
	var links: Dictionary[Vector2i, Array] = {}
	var blocked := _layout.blocked_cells()
	for a in _layout.rooms.size():
		for dir: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var along := Vector2i(dir.y, dir.x)
			for cell in _side_cells(a, dir):
				var b := _layout.room_at(cell + dir)
				# Stairs have their only way in at the foot.
				if b == MapLayout.OUTSIDE or _layout.is_stair(cell + dir) or blocked.has(cell) or blocked.has(cell + dir):
					continue
				var is_middle := true
				for side: Vector2i in [along, -along]:
					if _layout.room_at(cell + side) != a or _layout.room_at(cell + side + dir) != b:
						is_middle = false
				if not is_middle:
					continue
				# Rooms that wrap round each other can meet both ways about.
				if links.has(Vector2i(b, a)):
					links[Vector2i(b, a)].append([cell + dir, -dir])
				else:
					links.get_or_add(Vector2i(a, b), []).append([cell, dir])
	for flight in _layout.stairs:
		links[Vector2i(flight.rooms[0], flight.rooms[1])] = [[flight.foot, flight.dir]]
	return links


## Cells of a room lying along the sides that face dir.
func _side_cells(room: int, dir: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for part in _layout.parts(room):
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				if _layout.room_at(Vector2i(x, y)) == room and _layout.room_at(Vector2i(x, y) + dir) != room:
					cells.append(Vector2i(x, y))
	return cells


func _add_walls() -> void:
	for room in _layout.rooms.size():
		for dir in MapLayout.DIRS:
			for cell in _side_cells(room, dir):
				_layout.edges[MapLayout.edge_between(cell, cell + dir)] = MapLayout.Edge.WALL
	for flight in _layout.stairs:
		for cell: Vector2i in flight.cells:
			for dir in MapLayout.DIRS:
				if not flight.cells.has(cell + dir):
					_layout.edges[MapLayout.edge_between(cell, cell + dir)] = MapLayout.Edge.WALL
				# A rail round the hole upstairs, open to the landing.
				var over := cell + MapLayout.UP
				if flight.cells.has(cell + dir) or _layout.room_at(over + dir) != flight.rooms[1] or over + dir == flight.landing:
					continue
				_layout.edges[MapLayout.edge_between(over, over + dir)] = MapLayout.Edge.RAIL


func _choose_start() -> bool:
	var options := []
	for i in _layout.rooms.size():
		if _layout.kinds[i] in _plan.start_kinds() and not _is_above(i) and _window_spots(i).size() >= 2:
			options.append(i)
	if options.is_empty():
		return false
	_layout.start_room = _rng.pick(options)
	var room := _layout.rooms[_layout.start_room]
	_layout.spawn_cell = room.position + room.size / 2
	return not _layout.blocked_cells().has(_layout.spawn_cell) and not _layout.is_stair(_layout.spawn_cell)


## Joins every room to the start with a random tree of doors, then adds extra
## doors so the finished map has loops to run around.
func _connect_rooms() -> bool:
	var links := _links()
	var pairs: Array = links.keys()
	_rng.shuffle(pairs)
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
				# Reached on the ground instead, or upstairs would be a dead end.
				if _is_above(room) and not _is_above(other):
					continue
				_layout.depths[other] = _layout.depths[room] + 1
				frontier.append(other)
				var is_free := room != _layout.start_room and (_is_gap(room, other) or _rng.chance(FREE_DOORWAY_CHANCE))
				_add_door(pair, links[pair], is_free)
			elif not extras.has(pair) and not _is_joined(pair):
				extras.append(pair)
	if extras.is_empty():
		return false
	for i in extras.size():
		if i == 0 or _plan.must_join(extras[i].x, extras[i].y) or _is_above(extras[i].x) or _is_above(extras[i].y) or _rng.chance(EXTRA_DOOR_CHANCE):
			var is_gap := _is_gap(extras[i].x, extras[i].y) and not _layout.start_room in [extras[i].x, extras[i].y]
			_add_door(extras[i], links[extras[i]], is_gap)
	return true


## True for rooms with a free way between them, as all upper rooms have.
func _is_gap(a: int, b: int) -> bool:
	return _plan.is_gap(a, b) or (_is_above(a) and _is_above(b))


func _is_joined(pair: Vector2i) -> bool:
	for door in _layout.doors + _layout.doorways:
		if door.rooms == [pair.x, pair.y]:
			return true
	return false


func _add_door(pair: Vector2i, spots: Array, is_free: bool) -> void:
	var roomy := []
	if _plan.is_wide(pair.x, pair.y):
		roomy = spots.filter(func(place: Array) -> bool: return _can_widen(place, spots))
	var spot: Array = _rng.pick(spots if roomy.is_empty() else roomy)
	var cell: Vector2i = spot[0]
	var other: Vector2i = cell + spot[1]
	var edge := MapLayout.edge_between(cell, other)
	var edges: Array[Vector3i] = [edge]
	if not roomy.is_empty():
		var along := _along(spot[1])
		edges.append(MapLayout.edge_between(cell + along, other + along))
	for part in edges:
		_layout.edges[part] = MapLayout.Edge.DOORWAY if is_free else MapLayout.Edge.DOOR
	if is_free:
		_layout.doorways.append({edge = edge, edges = edges, rooms = [pair.x, pair.y]})
		return
	var depth := maxi(_layout.depths[pair.x], _layout.depths[pair.y])
	var cost := 500 + 250 * clampi(depth, 1, 3)
	_layout.doors.append({edge = edge, edges = edges, cells = [cell, other], rooms = [pair.x, pair.y], cost = cost})


## True when the next place along the wall can hold the other half of a double
## door, with nothing standing between the halves.
func _can_widen(spot: Array, spots: Array) -> bool:
	var along := _along(spot[1])
	return spots.has([spot[0] + along, spot[1]]) \
			and _layout.kind_between(spot[0], spot[0] + along) == MapLayout.Edge.OPEN \
			and _layout.kind_between(spot[0] + spot[1], spot[0] + spot[1] + along) == MapLayout.Edge.OPEN


func _along(dir: Vector2i) -> Vector2i:
	return Vector2i(absi(dir.y), absi(dir.x))


func _is_near_opening(cell: Vector2i) -> bool:
	for dir in MapLayout.DIRS:
		if _layout.kind_between(cell, cell + dir) in [MapLayout.Edge.DOORWAY, MapLayout.Edge.DOOR, MapLayout.Edge.WINDOW]:
			return true
	return false


## Outer wall spots with open ground beyond, where zombies can gather.
func _window_spots(room_index: int) -> Array:
	var spots := []
	var blocked := _layout.blocked_cells()
	for dir in MapLayout.DIRS:
		var along := Vector2i(dir.y, dir.x)
		for cell in _side_cells(room_index, dir):
			var is_middle := not blocked.has(cell)
			for side: Vector2i in [along, -along]:
				if _layout.room_at(cell + side) != room_index or _layout.room_at(cell + side + dir) == room_index:
					is_middle = false
			if not is_middle:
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
		# Those upstairs come last.
		if _is_above(i):
			continue
		var is_start := i == _layout.start_room
		var wanted := _rng.randi_range(2, 3) if is_start else _rng.randi_range(1, 2)
		var spots := _window_spots(i)
		_rng.shuffle(spots)
		var placed: Array[Vector2i] = []
		for spot: Array in spots:
			if placed.size() == wanted:
				break
			var cell: Vector2i = spot[0]
			if _is_crowded(cell, placed):
				continue
			_add_window(i, spot)
			placed.append(cell)
		if is_start and placed.size() < 2:
			return false
	_clear_spawns()
	return _add_upper_windows()


## In a corner between two buildings, nobody may dig out right in front of another window.
func _clear_spawns() -> void:
	for window in _layout.windows:
		for steps: int in [3, 2, 1]:
			window.spawn = window.inside + (window.outside - window.inside) * steps
			if not _layout.windows.any(func(other: Dictionary) -> bool: return other != window and other.outside == window.spawn):
				break


func _is_crowded(cell: Vector2i, placed: Array[Vector2i]) -> bool:
	return _is_near_opening(cell) or placed.any(func(other: Vector2i) -> bool: return (cell - other).length_squared() < 9)


## Zombies always come out of the ground, below the window if it is upstairs.
func _add_window(room: int, spot: Array) -> void:
	var cell: Vector2i = spot[0]
	var outside: Vector2i = cell + spot[1]
	var edge := MapLayout.edge_between(cell, outside)
	_layout.edges[edge] = MapLayout.Edge.WINDOW
	var window := {edge = edge, inside = cell, outside = outside, room = room, spawn = cell + spot[1] * 3}
	if MapLayout.is_upstairs(cell):
		window.ramp = _ramp_cells(spot)
		window.spawn = window.ramp[-1] + spot[1]
	_layout.windows.append(window)


## The ground under the way up to a window, from the wall out.
func _ramp_cells(spot: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for step in range(1, MapLayout.RAMP + 1):
		cells.append(MapLayout.flat(spot[0]) + spot[1] * step)
	return cells


## Windows that zombies climb up to: one in each upper room if possible, or else both in
## one, as the way between them is always free. False when there is no place for any.
func _add_upper_windows() -> bool:
	var placed: Array[Vector2i] = []
	var spare := []
	for room in _layout.rooms.size():
		if not _is_above(room):
			continue
		var spots := _window_spots(room).filter(_can_be_climbed_to)
		_rng.shuffle(spots)
		var is_first := true
		for spot: Array in spots:
			if is_first and not _is_crowded(spot[0], placed) and _can_be_climbed_to(spot):
				_add_window(room, spot)
				placed.append(spot[0])
				is_first = false
			else:
				spare.append([room, spot])
	for other: Array in spare:
		if placed.size() < UPPER_WINDOWS and not _is_crowded(other[1][0], placed) and _can_be_climbed_to(other[1]):
			_add_window(other[0], other[1])
			placed.append(other[1][0])
	return not placed.is_empty()


## True for a place upstairs over plain wall, with open ground below for a way up that
## does not cut across the way to any other window.
func _can_be_climbed_to(spot: Array) -> bool:
	var below := MapLayout.flat(spot[0])
	var aside := _along(spot[1])
	var ramp := _ramp_cells(spot)
	for cell: Vector2i in ramp + [ramp[-1] + spot[1]] as Array[Vector2i]:
		for part: Vector2i in [cell - aside, cell, cell + aside]:
			if _layout.room_at(part) != MapLayout.OUTSIDE or not _layout.in_bounds(part):
				return false
		for window in _layout.windows:
			var way: Array = window.get("ramp", [])
			for step in range(0 if way.is_empty() else way.size(), 3):
				way = way + [MapLayout.flat(window.inside) + (window.outside - window.inside) * (step + 1)]
			if way.any(func(other: Vector2i) -> bool: return maxi(absi(other.x - cell.x), absi(other.y - cell.y)) < 2):
				return false
	return _layout.kind_between(below, below + spot[1]) == MapLayout.Edge.WALL and not _is_near_stairs(spot[0]) \
			and not _layout.blocked_cells().has(spot[0] - spot[1])


## Draws which guns this map has. Returns the ones for its walls, by how deep they go.
func _pick_guns() -> Dictionary[StringName, StringName]:
	var guns: Dictionary[StringName, StringName] = {}
	_layout.coffin.clear()
	for depth: StringName in Shop.WALL_GUNS:
		guns[depth] = _rng.pick(Shop.WALL_GUNS[depth])
		if depth != &"start":
			_layout.coffin.append(guns[depth])
	# A copy, because constants cannot be shuffled.
	var rare := Shop.COFFIN_GUNS.duplicate()
	_rng.shuffle(rare)
	for i in Shop.COFFIN_RARE:
		_layout.coffin.append(rare[i])
	return guns


func _add_stations() -> bool:
	var guns := _pick_guns()
	var by_depth := []
	var order := range(_layout.rooms.size())
	_rng.shuffle(order)
	for depth in range(1, _layout.rooms.size()):
		for room: int in order:
			if _layout.depths[room] == depth:
				by_depth.append(room)
	var middle := [[&"ammo", &""], [&"weapon", guns[&"middle"]], [&"box", &""], [&"perk", &"tough"], [&"perk", &"quick"], [&"perk", &"swift"]]
	_rng.shuffle(middle)
	var goods := [[&"weapon", guns[&"near"]]] + middle + [[&"weapon", guns[&"far"]]]
	if not _place_station(_layout.start_room, &"weapon", guns[&"start"]):
		return false
	for i in goods.size():
		# Spread evenly from the nearest room to the furthest.
		var room: int = by_depth[i * (by_depth.size() - 1) / (goods.size() - 1)]
		if not _place_station(room, goods[i][0], goods[i][1]):
			return false
	return true


func _place_station(room: int, kind: StringName, item: StringName) -> bool:
	var spots := []
	var blocked := _layout.blocked_cells()
	for dir in MapLayout.DIRS:
		for cell in _side_cells(room, dir):
			if _layout.room_at(cell - dir) != room or blocked.has(cell) or blocked.has(cell - dir) \
					or _layout.kind_between(cell, cell - dir) != MapLayout.Edge.OPEN:
				continue
			if _layout.kind_between(cell, cell + dir) == MapLayout.Edge.WALL and cell != _layout.spawn_cell and not _is_near_stairs(cell) \
					and not _layout.is_fence(MapLayout.edge_between(cell, cell + dir)) \
					and not _is_near_opening(cell) and not _is_near_station(cell):
				spots.append([cell, dir])
	_rng.shuffle(spots)
	for spot: Array in spots:
		_layout.stations.append({kind = kind, item = item, cell = spot[0], wall_dir = spot[1], room = room})
		# Guns hang on the wall, in nobody's way.
		if not Shop.is_solid(kind) or _everything_reachable():
			return true
		_layout.stations.pop_back()
	return false


## True at either end of a flight and right beside it, where goods could shut the way.
func _is_near_stairs(cell: Vector2i) -> bool:
	for flight in _layout.stairs:
		for end: Vector2i in [flight.foot, flight.landing]:
			if (end - cell).length_squared() <= 1:
				return true
	return false


func _is_near_station(cell: Vector2i) -> bool:
	for station in _layout.stations:
		var offset: Vector2i = (station.cell - cell).abs()
		if maxi(offset.x, offset.y) <= 1:
			return true
	return false


func _everything_reachable() -> bool:
	return _layout.is_connected_without_stairs(_layout.blocked_cells())
