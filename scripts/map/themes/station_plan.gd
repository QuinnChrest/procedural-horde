class_name StationPlan
extends MapPlan
## The floor plans of polar research stations: two long huts joined by a tunnel,
## like an H, with a landing pad between them. There are three. An aeroplane lies
## across the pad of one, a radar dome fills the middle of another, and in the
## last the supplies behind the tunnel are stacked into a maze.

const FIRST := ["Frostbite", "Whiteout", "Station Zero", "Cold Comfort", "Permafrost", "Halvorsen", "Icefall", "Long Night", "Kessler", "Northlight", "Dead Calm", "Bleak Ridge"]
const LAST := ["Outpost", "Research Station", "Base", "Field Camp", "Observatory", "Survey Post", "Weather Station", "Laboratory"]

const PLOTS: Array[StringName] = [&"plane", &"dome", &"containers"]
const TUNNEL := 3
const DOME := 5
## Huts, with the room at either end.
const HUTS := {&"living": [&"bunks", &"mess"], &"science": [&"lab", &"radio"]}
## What stands in each kind of room: see MapPlan.sets_for.
const SETS := {
	&"pad": {loose = [[&"snowcat", 2, 1]],
		may = [[[&"fuel_tank", 2], [&"drums", 1]], [[&"sled", 2], [&"crates", 1]], [[&"drums", 1], [&"drums", 1]], [[&"crates", 1], [&"crates", 1]], [[&"sled", 2]]]},
	&"depot": {may = [[[&"crates", 1], [&"drums", 1]], [[&"sled", 2]], [[&"crates", 1]]]},
	&"ice": {loose = [[&"wreckage", 1, 1], [&"wreckage", 1, 1], [&"engine", 2, 1]], may = [[[&"crates", 1]], [[&"wreckage", 1]], [[&"drums", 1]]]},
	&"fuselage": {must = [[[[&"jump_seats", 2]], [[&"cargo", 1]]]],
		may = [[[&"jump_seats", 2]], [[&"cargo", 1]], [[&"cargo", 1], [&"crates", 1]]]},
	&"tunnel": {may = [[[&"suits", 1], [&"boots", 1]], [[&"crates", 1], [&"crates", 1]], [[&"sled", 2]], [[&"drums", 1]], [[&"suits", 1]]]},
	&"bunks": {must = [[[[&"bunk", 2], [&"foot_lockers", 1], [&"bunk", 2]], [[&"bunk", 2], [&"foot_lockers", 1]], [[&"bunk", 2]], [[&"foot_lockers", 1]]]],
		may = [[[&"bunk", 2]], [[&"desk", 1], [&"books", 1]], [[&"desk", 1]], [[&"heater", 1]], [[&"suits", 1]], [[&"books", 1]]]},
	&"mess": {middle = [[&"table", 2, 1]],
		must = [[[[&"cooker", 1], [&"galley", 2], [&"fridge", 1]], [[&"cooker", 1], [&"galley", 2]], [[&"cooker", 1], [&"fridge", 1]], [[&"cooker", 1]]]],
		may = [[[&"stores", 2]], [[&"heater", 1]], [[&"stores", 2], [&"crates", 1]], [[&"books", 1]], [[&"crates", 1]]]},
	&"lab": {middle = [[&"specimen", 1, 1]],
		must = [[[[&"bench", 2], [&"microscope", 1]], [[&"bench", 2]], [[&"microscope", 1]]]],
		may = [[[&"ice_cores", 2]], [[&"freezer", 1], [&"desk", 1]], [[&"specimen", 1], [&"specimen", 1]], [[&"freezer", 1]], [[&"bench", 2]]]},
	&"radio": {must = [[[[&"console", 2], [&"server", 1]], [[&"console", 2]], [[&"server", 1]]]],
		may = [[[&"server", 1], [&"batteries", 1]], [[&"map_table", 2]], [[&"heater", 1]], [[&"desk", 1]], [[&"server", 1], [&"server", 1]], [[&"books", 1]]]},
	&"generator": {middle = [[&"genset", 2, 1]],
		must = [[[[&"fuel_tank", 2], [&"switchgear", 1]], [[&"switchgear", 1]]]],
		may = [[[&"workbench", 2]], [[&"drums", 1]], [[&"batteries", 1]], [[&"crates", 1]]]},
}
## What the plans here place themselves, as [kind, cells across, cells deep].
const FIXTURES := [[&"radome", DOME, DOME], [&"stack", 2, 1], [&"stack_lamp", 2, 1]]
const THROUGH := [[&"tunnel", &"depot"], [&"tunnel", &"ice"], [&"tunnel", &"pad"], [&"pad", &"fuselage"],
	[&"fuselage", &"ice"], [&"pad", &"ice"]]


func start_kinds() -> Array:
	return HUTS[&"living"]


func open_kinds() -> Array:
	return [&"pad", &"depot", &"ice"]


func sets_for(kind: StringName) -> Dictionary:
	return SETS[kind]


func through() -> Array:
	return THROUGH


## The aeroplane was torn open where it hit the ice.
func is_gap(a: int, b: int) -> bool:
	var pair := [_layout.kinds[a], _layout.kinds[b]]
	return pair.has(&"fuselage") and pair.has(&"ice")


## Floodlights on the fence light the pad, so nothing stands on the landing mark.
## Those of the depot stand on the stacks.
func centrepiece(kind: StringName) -> StringName:
	return &"" if kind in [&"pad", &"depot"] else super(kind)


## Over the whole science hut.
func storey() -> Dictionary:
	var hut := _find_building(&"science")
	return {building = hut, rect = _layout.buildings[hut].rect, kinds = [&"bunks", &"radio"]}


## Drawn with the pad at the bottom, then turned.
func draw() -> void:
	_layout.title = "%s %s" % [_rng.pick(FIRST), _rng.pick(LAST)]
	_layout.plot = _rng.pick(PLOTS)
	match _layout.plot:
		&"plane":
			_draw_plane()
		&"dome":
			_draw_dome()
		&"containers":
			_draw_containers()
	_turn_at_random()


## The wreck nearly cuts the ground in half. Its tail stops short of one hut, so
## there is a way round it as well as a way through.
func _draw_plane() -> void:
	var width := _rng.randi_range(11, 12)
	var ice := 4
	var tail := 3
	var top := ice + TUNNEL
	_add_room(Rect2i(0, top, width, 6), &"pad", MapLayout.OUTSIDE, [Rect2i(width - tail, ice, tail, TUNNEL)])
	_add_room(Rect2i(0, 0, width, ice), &"ice", MapLayout.OUTSIDE)
	var hull := Rect2i(0, ice, width - tail, TUNNEL)
	_add_room(hull, &"fuselage", _add_block(&"wreck", hull))
	_add_tunnel(width)
	_add_hut(&"living", -1, width, _rng.randi_range(4, 5), _rng.randi_range(5, 6))
	_add_hut(&"science", 1, width, _rng.randi_range(4, 5), _rng.randi_range(5, 7))
	_add_plant(width, top + 6)


## A pad to circle, with the dome in the way. Part of the tunnel bulges into it.
func _draw_dome() -> void:
	var width := _rng.randi_range(12, 13)
	var bulge := Rect2i(0, 0, MIN_SIDE, 3)
	_add_room(Rect2i(0, bulge.end.y, width, 11), &"pad", MapLayout.OUTSIDE, [Rect2i(MIN_SIDE, 0, width - MIN_SIDE, bulge.end.y)])
	_place_square(&"radome", Rect2i(_rng.randi_range(3, width - DOME - 3), bulge.end.y + 3, DOME, DOME))
	_add_tunnel(width, [bulge])
	_add_hut(&"living", -1, width, _rng.randi_range(4, 5), _rng.randi_range(5, 7))
	_add_hut(&"science", 1, width, _rng.randi_range(4, 5), _rng.randi_range(5, 7))
	_add_plant(width, bulge.end.y + 11)


## Supplies in rows behind the tunnel, with gaps that never line up.
func _draw_containers() -> void:
	var width := _rng.randi_range(12, 13)
	var depth := 8
	_add_room(Rect2i(0, 0, width, 6), &"pad", MapLayout.OUTSIDE)
	var depot := Rect2i(0, -TUNNEL - depth, width, depth)
	_add_room(depot, &"depot", MapLayout.OUTSIDE)
	_stack_rows(depot)
	_add_tunnel(width)
	_add_hut(&"living", -1, width, _rng.randi_range(6, 7), _rng.randi_range(3, 4))
	_add_hut(&"science", 1, width, _rng.randi_range(6, 7), _rng.randi_range(3, 4))
	_add_plant(width, 6)


func _add_tunnel(width: int, annexes: Array[Rect2i] = []) -> void:
	var tunnel := Rect2i(0, -TUNNEL, width, TUNNEL)
	_add_room(tunnel, &"tunnel", _add_block(&"tunnel", tunnel, annexes.duplicate()), annexes)


func _add_plant(width: int, top: int) -> void:
	var plant := Rect2i(_rng.pick([0, width - MIN_SIDE]), top, MIN_SIDE, MIN_SIDE)
	_add_room(plant, &"generator", _add_block(&"plant", plant))


## A hut runs past the tunnel both ways. The wall across it never meets the
## middle of the tunnel, which would leave no room for a door. Most have a bay on
## the outer side, which makes one of the rooms an L.
func _add_hut(kind: StringName, side: int, width: int, up: int, down: int) -> void:
	var length := up + TUNNEL + down
	var rect := Rect2i(width if side > 0 else -MIN_SIDE, -TUNNEL - up, MIN_SIDE, length)
	var cuts := range(MIN_SIDE, length - MIN_SIDE + 1).filter(func(cut: int) -> bool: return cut <= up or cut >= up + TUNNEL)
	var cut: int = _rng.pick(cuts)
	var names: Array = HUTS[kind].duplicate()
	_rng.shuffle(names)
	var ends: Array[Rect2i] = [Rect2i(rect.position, Vector2i(MIN_SIDE, cut)), Rect2i(rect.position + Vector2i(0, cut), Vector2i(MIN_SIDE, length - cut))]
	var bays: Array[Rect2i] = []
	var with_bay := _rng.randi_range(0, 1)
	if _rng.chance(0.75):
		var end := ends[with_bay]
		var at := end.position.y + _rng.randi_range(0, end.size.y - 4)
		bays.append(Rect2i(rect.end.x if side > 0 else rect.position.x - 3, at, 3, 4))
	var hut := _add_block(kind, rect, bays)
	for i in 2:
		_add_room(ends[i], names[i], hut, bays.duplicate() if i == with_bay else ([] as Array[Rect2i]))


## Rows of containers with lanes between them. Some lanes are blocked too, as long
## as that leaves no dead end.
func _stack_rows(yard: Rect2i) -> void:
	var filled: Dictionary[Vector2i, bool] = {}
	var lamps := 0
	for row in 2:
		var y := yard.position.y + LANE + row * (LANE + 1)
		var x := yard.position.x + 1 + (row + _rng.randi_range(0, 1)) % 2 * 2
		while x + 2 < yard.end.x:
			for n in _rng.randi_range(1, 2):
				if x + 2 < yard.end.x:
					# One lit stack in each row.
					_stack(filled, Rect2i(x, y, 2, 1), lamps == row)
					lamps = row + 1
					x += 2
			x += LANE
	var crossings := range(yard.position.x + 1, yard.end.x - 1)
	_rng.shuffle(crossings)
	var added := 0
	for x: int in crossings:
		var across := Rect2i(x, yard.position.y + LANE + 1, 1, LANE)
		if added < 2 and _leaves_no_dead_end(yard, filled, across):
			_stack(filled, across, false)
			added += 1


func _stack(filled: Dictionary[Vector2i, bool], rect: Rect2i, has_lamp: bool) -> void:
	_place_square(&"stack_lamp" if has_lamp else &"stack", rect)
	for cell: Vector2i in _layout.props[-1].cells:
		filled[cell] = true


func _leaves_no_dead_end(yard: Rect2i, filled: Dictionary[Vector2i, bool], more: Rect2i) -> bool:
	var is_free := func(cell: Vector2i) -> bool: return yard.has_point(cell) and not filled.has(cell) and not more.has_point(cell)
	var seen: Dictionary[Vector2i, bool] = {yard.position: true}
	var queue: Array[Vector2i] = [yard.position]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		var ways := 0
		for dir in MapLayout.DIRS:
			if is_free.call(cell + dir):
				ways += 1
				if not seen.has(cell + dir):
					seen[cell + dir] = true
					queue.append(cell + dir)
		if ways < 2:
			return false
	return seen.size() == yard.get_area() - filled.size() - more.get_area()
