class_name FarmPlan
extends MapPlan
## The floor plans of farmsteads. There are three, each built around something to
## remember it by: a great barn to run through from end to end, a silo in the
## middle of the yard, or a maze cut through the corn.
##
## Outdoor areas are rooms like any other, so doors, windows and pathfinding
## need no special cases.

const FIRST := ["Blackthorn", "Hollow", "Widow's", "Crow", "Harrow", "Rotten", "Fallow", "Gallows", "Weeping", "Bitter", "Old Miller's", "Ashen"]
const LAST := ["Farm", "Acres", "Homestead", "Croft", "Hill Farm", "Grange", "Meadows", "Creek Farm"]

const PLOTS: Array[StringName] = [&"great_barn", &"silo", &"maze"]
## How far apart the rails between stalls are, and how far they reach.
const STALL := 3
const STALL_DEPTH := 2
## Buildings, with the kinds of room at either end.
const BUILDINGS := {
	&"house": [&"kitchen", &"parlour"], &"barn": [&"barn", &"tack"],
	&"stable": [&"stable", &"feed"], &"coop": [&"coop", &"shed"],
}
const HOUSE := [&"kitchen", &"parlour", &"bedroom"]
const FIELDS := [&"corn", &"corn", &"wheat", &"pasture"]
## What stands in each kind of room: see MapPlan.sets_for.
const SETS := {
	&"yard": {loose = [[&"tractor", 2, 1], [&"well", 1, 1], [&"chopping", 1, 1]],
		may = [[[&"logs", 2], [&"kindling", 1]], [[&"trough", 2], [&"pump", 1]], [[&"cart", 2]], [[&"barrels", 1], [&"crates", 1]], [[&"bale", 1], [&"bale", 1]], [[&"churns", 1]]]},
	&"kitchen": {middle = [[&"dining", 2, 1]],
		must = [[[[&"stove", 1], [&"counter", 2], [&"sink", 1]], [[&"stove", 1], [&"counter", 1], [&"sink", 1]], [[&"stove", 1], [&"sink", 1]], [[&"stove", 1]]]],
		may = [[[&"dresser", 1], [&"pantry", 1]], [[&"dresser", 1]], [[&"pantry", 1]], [[&"kindling", 1]]]},
	&"parlour": {middle = [[&"card_table", 2, 1]],
		must = [[[[&"bookcase", 1], [&"fireplace", 2], [&"bookcase", 1]], [[&"fireplace", 2]], [[&"bookcase", 1]]]],
		may = [[[&"sofa", 2], [&"side_table", 1]], [[&"sofa", 2]], [[&"piano", 1]], [[&"clock", 1]], [[&"side_table", 1], [&"armchair", 1]]]},
	&"bedroom": {must = [[[[&"bed", 1, 2]], [[&"small_bed", 2]]]],
		may = [[[&"wardrobe", 1], [&"dressing", 1]], [[&"wardrobe", 1]], [[&"washstand", 1]], [[&"small_bed", 2], [&"toy_box", 1]], [[&"toy_box", 1]], [[&"dressing", 1]]]},
	&"barn": {middle = [[&"cart", 2, 1], [&"post", 1, 1], [&"bale", 1, 1]],
		must = [[[[&"haystack", 2], [&"bale", 1]], [[&"haystack", 2]], [[&"bale", 1]]]],
		may = [[[&"feed_bins", 2]], [[&"tool_rack", 2]], [[&"loft_ladder", 1], [&"bale", 1]], [[&"churns", 1], [&"barrels", 1]], [[&"haystack", 2], [&"bale", 1]], [[&"tool_rack", 2], [&"crates", 1]], [[&"bale", 1], [&"bale", 1]]]},
	&"tack": {must = [[[[&"saddles", 2], [&"harness", 1]], [[&"saddles", 2]], [[&"harness", 1]]]],
		may = [[[&"workbench", 2]], [[&"boots", 1], [&"crates", 1]], [[&"harness", 1]], [[&"barrels", 1]], [[&"shelf", 1]]]},
	&"stable": {must = [[[[&"manger", 1], [&"manger", 1], [&"manger", 1]], [[&"manger", 1], [&"manger", 1]], [[&"manger", 1]]]],
		may = [[[&"manger", 1], [&"manger", 1], [&"manger", 1]], [[&"manger", 1], [&"manger", 1]], [[&"feed_bins", 2]], [[&"harness", 1]], [[&"bale", 1], [&"bale", 1]]]},
	&"feed": {must = [[[[&"sacks", 1], [&"sacks", 1], [&"grain_bin", 1]], [[&"sacks", 1], [&"grain_bin", 1]], [[&"sacks", 1]]]],
		may = [[[&"scales", 1]], [[&"shelf", 1], [&"shelf", 1]], [[&"feed_bins", 2]], [[&"sacks", 1], [&"barrels", 1]]]},
	&"coop": {must = [[[[&"nests", 2], [&"nests", 2]], [[&"nests", 2]], [[&"egg_crates", 1]]]],
		may = [[[&"perches", 2]], [[&"egg_crates", 1], [&"sacks", 1]], [[&"feeder", 1]], [[&"nests", 2]]]},
	&"shed": {must = [[[[&"workbench", 2], [&"shelf", 1]], [[&"workbench", 2]], [[&"shelf", 1]]]],
		may = [[[&"logs", 2]], [[&"mower", 1]], [[&"engine", 1], [&"barrels", 1]], [[&"tool_rack", 2]], [[&"shelf", 1]]]},
	&"pen": {may = [[[&"trough", 2]], [[&"hay_rack", 2]], [[&"bale", 1], [&"bale", 1]]]},
	&"maze": {},
	&"garden": {loose = [[&"scarecrow", 1, 1]],
		may = [[[&"compost", 1], [&"potting", 2]], [[&"compost", 1]], [[&"potting", 2]], [[&"barrels", 1]]]},
}
## What the plans here place themselves, as [kind, cells across, cells deep].
const FIXTURES := [[&"silo", 3, 3], [&"giant", 1, 1], [&"haywall", 1, 1], [&"lamp", 1, 1]]
## Pairs of rooms joined by double doors, and always joined if they touch.
const THROUGH := [[&"yard", &"barn"], [&"barn", &"pen"], [&"barn", &"maze"], [&"yard", &"pen"], [&"yard", &"maze"]]


## Rooms anyone may start in. Not the yard: it is the prize for the first door.
func start_kinds() -> Array:
	return BUILDINGS[&"house"]


func open_kinds() -> Array:
	return [&"yard", &"pen", &"garden", &"maze"]


func sets_for(kind: StringName) -> Dictionary:
	return SETS[kind]


## The silo carries its own lanterns, and pens and mazes have a light in their clearing.
func centrepiece(kind: StringName) -> StringName:
	if kind in [&"pen", &"maze"] or (kind == &"yard" and _layout.plot == &"silo"):
		return &""
	return super(kind)


func through() -> Array:
	return THROUGH


## Bedrooms over the whole house.
func storey() -> Dictionary:
	var house := _find_building(&"house")
	return {building = house, rect = _layout.buildings[house].rect, kinds = [&"bedroom", &"bedroom"]}


## Drawn with the open side at the bottom, then turned.
func draw() -> void:
	_layout.title = "%s %s" % [_rng.pick(FIRST), _rng.pick(LAST)]
	for dir in MapLayout.DIRS:
		_layout.fields.append(_rng.pick(FIELDS))
	_layout.plot = _rng.pick(PLOTS)
	match _layout.plot:
		&"great_barn":
			_draw_great_barn()
		&"silo":
			_draw_silo()
		&"maze":
			_draw_maze()
	for room in _layout.rooms.size():
		_furnish(room)
	_turn_at_random()


## A barn between the yard in front and a paddock behind. A lane runs back along
## its side, so there is a way round as well as a way through.
func _draw_great_barn() -> void:
	var width := 8
	var length := _rng.randi_range(9, 10)
	var lane := _rng.randi_range(3, 4)
	_add_room(Rect2i(0, length, width + lane, _rng.randi_range(6, 7)), &"yard", MapLayout.OUTSIDE, [Rect2i(width, 0, lane, length)])
	_add_room(Rect2i(0, -MIN_SIDE, width + lane, MIN_SIDE), &"pen", MapLayout.OUTSIDE)
	var nave := Rect2i(0, 0, width, length)
	var lean := Rect2i(-MIN_SIDE, _rng.randi_range(0, length - MIN_SIDE - 1), MIN_SIDE, MIN_SIDE)
	var barn := _add_block(&"barn", nave, [lean])
	_add_room(nave, &"barn", barn)
	_add_room(lean, &"tack", barn)
	var depth := _rng.randi_range(MIN_SIDE, 6)
	_add_pair(&"house", Rect2i(-depth, length, depth, _rng.randi_range(10, 11)), Rect2i(-depth - 3, length, 3, MIN_SIDE))
	_add_pair(_sheds(), Rect2i(width + lane, _rng.randi_range(1, 4), MIN_SIDE, _rng.randi_range(10, 11)))


## A yard to circle, with a silo in it and a wing of the house jutting out.
func _draw_silo() -> void:
	var width := _rng.randi_range(11, 13)
	var height := _rng.randi_range(8, 9)
	var notch := 3
	_add_room(Rect2i(0, notch, width, height), &"yard", MapLayout.OUTSIDE, [Rect2i(MIN_SIDE, 0, width - MIN_SIDE, notch)])
	var depth := _rng.randi_range(MIN_SIDE, 6)
	_add_pair(&"house", Rect2i(0, -depth, width, depth), Rect2i(0, 0, MIN_SIDE, notch))
	var across := _rng.randi_range(6, 7)
	var top := _rng.randi_range(0, 1)
	_add_pair(&"barn", Rect2i(-across, top, across, _rng.randi_range(11, 12)))
	_add_room(Rect2i(-across, top - 5, across, 5), _rng.pick([&"pen", &"garden"]), MapLayout.OUTSIDE)
	_add_pair(_sheds(), Rect2i(width, _rng.randi_range(0, 2), MIN_SIDE, _rng.randi_range(10, 12)))
	var left := _rng.randi_range(3, width - 6)
	var up := notch + _rng.randi_range(2, height - 5)
	_place_square(&"silo", Rect2i(left, up, 3, 3))
	# A wall of hay on the roomier side, with a lane either side of it.
	var right := width - left - 3
	if maxi(left, right) >= LANE * 2 + 1:
		var column := left - LANE - 1 if left > right else left + 3 + LANE
		var start := notch + _rng.randi_range(LANE, height - LANE - 3)
		for i in 3:
			_place_square(&"haywall", Rect2i(column, start + i, 1, 1))


## A small yard with a corn maze beside it, and the barn behind the maze.
func _draw_maze() -> void:
	var width := _rng.randi_range(9, 10)
	_add_room(Rect2i(0, 0, width, _rng.randi_range(7, 8)), &"yard", MapLayout.OUTSIDE)
	var across := _rng.pick([8, 10]) as int
	var maze := Rect2i(-across, -2, across, 18 - across)
	_add_room(maze, &"maze", MapLayout.OUTSIDE)
	var length := _rng.randi_range(11, 12)
	var depth := _rng.randi_range(6, 7)
	_add_pair(&"barn", Rect2i(-length, -2 - depth, length, depth))
	depth = _rng.randi_range(MIN_SIDE, 6)
	_add_pair(&"house", Rect2i(0, -depth, _rng.randi_range(10, 12), depth), Rect2i(0, -depth - 3, MIN_SIDE, 3))
	_add_pair(_sheds(), Rect2i(width, _rng.randi_range(0, 2), MIN_SIDE, _rng.randi_range(10, 11)))


func _sheds() -> StringName:
	return _rng.pick([&"stable", &"coop"])


## A building of two rooms, one at either end. A wing belongs to the room at the start.
func _add_pair(kind: StringName, rect: Rect2i, wing := Rect2i()) -> void:
	var names: Array = BUILDINGS[kind].duplicate()
	_rng.shuffle(names)
	var wings: Array[Rect2i] = []
	if wing.has_area():
		wings.append(wing)
	var id := _add_block(kind, rect, wings)
	# Barns need their straight walls for stalls.
	_split_in_two(rect, names, id, wings, kind != &"barn")


# --- Inside the rooms ---

func _furnish(room: int) -> void:
	var rect := _layout.rooms[room]
	match _layout.kinds[room]:
		&"maze":
			_divide(rect, MapLayout.Edge.HEDGE, 12, &"giant")
		&"pen":
			_divide(rect, MapLayout.Edge.RAIL, 3, &"lamp")
		&"barn", &"stable":
			_add_stalls(room)


## Rails that stick out from the long walls, on both sides if there is still an aisle.
func _add_stalls(room: int) -> void:
	var rect := _layout.rooms[room]
	var axis := 0 if rect.size.x > rect.size.y else 1
	var is_deep := rect.size[1 - axis] >= STALL_DEPTH * 2 + 3
	var sides := [0, 1]
	_rng.shuffle(sides)
	for side: int in sides if is_deep else [sides[0]]:
		for at in range(_rng.randi_range(2, STALL), rect.size[axis] - 1, STALL):
			_jut(room, axis, at, side == 1, STALL_DEPTH, MapLayout.Edge.RAIL)
