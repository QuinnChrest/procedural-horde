class_name HospitalPlan
extends MapPlan
## The floor plans of hospitals. There are three: corridors in a ring around a
## walled garden, one great ward cut into lanes by curtains, or a corridor that
## has caved in, with a way round through the rooms behind it.
##
## Every plan has an ambulance bay at the front.

const FIRST := ["Saint Agony's", "Mercy", "Saint Lazarus", "Pale Cross", "Ravenscar", "Greywater", "Last Rites", "Saint Mortimer's", "Coldharbour", "Black Lung", "Sorrow Hill", "Ashgrove"]
const LAST := ["Hospital", "Infirmary", "General", "Sanatorium", "Clinic", "Asylum", "Medical Centre", "Memorial"]

const PLOTS: Array[StringName] = [&"courtyard", &"open_ward", &"collapsed"]
const CORRIDOR := 3
## How far the upper floor reaches from the back of the main block.
const UPPER_DEPTH := 5
## The width of the bays along the sides of a great ward, and how deep they are.
const BED_BAY := 3
const BED_BAY_DEPTH := 2
## Where ambulances park, in cells. The spaces are side by side, nose to the road, and
## wide enough to walk round what is parked in one.
const PARKING := 3
const AMBULANCE := Vector2i(2, 4)
## What stands in each kind of room: see MapPlan.sets_for.
const SETS := {
	&"bay": {may = [[[&"gas_cage", 1], [&"bins", 2]], [[&"gurney", 2], [&"gurney", 2]], [[&"gurney", 2]], [[&"bench", 2]], [[&"bins", 2]], [[&"barrier", 2]], [[&"cartons", 1]]]},
	&"garden": {loose = [[&"statue", 1, 1], [&"planter", 1, 1]],
		may = [[[&"planter", 1], [&"bench", 2], [&"planter", 1]], [[&"bench", 2]], [[&"bench", 2], [&"planter", 1]], [[&"planter", 1]]]},
	&"corridor": {may = [[[&"gurney", 2]], [[&"chairs", 2], [&"cooler", 1]], [[&"linen", 1]], [[&"wheelchair", 1]], [[&"chairs", 2]], [[&"trolley", 1]]]},
	&"open_ward": {loose = [[&"trolley", 1, 1]],
		may = [[[&"office", 2], [&"linen", 1]], [[&"wash", 1], [&"linen", 1]], [[&"locker", 1], [&"locker", 1]], [[&"wheelchair", 1]]]},
	&"ward": {must = [[[[&"ward_bed", 1, 2], [&"ward_bed", 1, 2], [&"ward_bed", 1, 2]], [[&"ward_bed", 1, 2], [&"ward_bed", 1, 2]], [[&"ward_bed", 1, 2]], [[&"bed", 2]]]],
		may = [[[&"wash", 1], [&"linen", 1]], [[&"wash", 1]], [[&"visitor", 1]], [[&"ward_bed", 1, 2]], [[&"locker", 1], [&"locker", 1]], [[&"wheelchair", 1]], [[&"office", 2]]]},
	&"theatre": {middle = [[&"operating_table", 2, 1]],
		must = [[[[&"scrub", 2], [&"cabinet", 1]], [[&"cabinet", 1], [&"wash", 1]], [[&"cabinet", 1]]]],
		may = [[[&"monitor", 1], [&"anaesthetic", 1]], [[&"trolley", 1]], [[&"cabinet", 1], [&"cabinet", 1]], [[&"scrub", 2]], [[&"gurney", 2]]]},
	&"morgue": {middle = [[&"slab", 2, 1]],
		must = [[[[&"drawers", 2], [&"drawers", 2]], [[&"drawers", 2]], [[&"cabinet", 1]]]],
		may = [[[&"wash", 1], [&"cabinet", 1]], [[&"office", 2]], [[&"gurney", 2]], [[&"trolley", 1]]]},
	&"laboratory": {middle = [[&"lab_bench", 2, 1]],
		must = [[[[&"lab_side", 2], [&"wash", 1]], [[&"lab_side", 2]], [[&"wash", 1], [&"fridge", 1]], [[&"fridge", 1]]]],
		may = [[[&"fume", 1], [&"fridge", 1]], [[&"office", 2]], [[&"lab_side", 2]], [[&"cabinet", 1]], [[&"cartons", 1]]]},
	&"reception": {must = [[[[&"front_desk", 3, 2]], [[&"small_front_desk", 2, 2]], [[&"office", 2]]]],
		may = [[[&"chairs", 2], [&"planter", 1]], [[&"chairs", 2]], [[&"vending", 1], [&"cooler", 1]], [[&"vending", 1]], [[&"leaflets", 1]]]},
	&"pharmacy": {middle = [[&"aisle", 2, 1]],
		must = [[[[&"shelves", 2], [&"shelves", 2]], [[&"shelves", 2]], [[&"cabinet", 1]]]],
		may = [[[&"dispensary", 2], [&"fridge", 1]], [[&"dispensary", 2]], [[&"cabinet", 1], [&"fridge", 1]], [[&"cartons", 1]], [[&"shelves", 2]]]},
}
## What the plans here place themselves, as [kind, cells across, cells deep].
const FIXTURES := [[&"cave_in", 1, 1], [&"rubble", 1, 1], [&"ambulance", 4, 2]]
const THROUGH := [[&"corridor", &"open_ward"], [&"corridor", &"bay"], [&"corridor", &"garden"]]

## The two rooms with a hole between them, on the way round a cave-in.
var _gap: Array[int] = []


func start_kinds() -> Array:
	return [&"ward", &"reception"]


func open_kinds() -> Array:
	return [&"bay", &"garden"]


func sets_for(kind: StringName) -> Dictionary:
	return SETS[kind]


## The bay's lamp stands between two parking spaces instead of in the middle.
func centrepiece(kind: StringName) -> StringName:
	return &"" if kind == &"bay" else super(kind)


func through() -> Array:
	return THROUGH


## The corridors of a ring all have to meet, or nobody could run round it. They need
## not all have a door to the garden.
func must_join(a: int, b: int) -> bool:
	if &"garden" in [_layout.kinds[a], _layout.kinds[b]]:
		return false
	return super(a, b) or (_layout.kinds[a] == &"corridor" and _layout.kinds[b] == &"corridor")


func is_gap(a: int, b: int) -> bool:
	return a in _gap and b in _gap


func is_wide(a: int, b: int) -> bool:
	return super(a, b) or is_gap(a, b)


## Along the back of the main block, over the rooms and not the corridors.
func storey() -> Dictionary:
	var main := _find_building(&"main")
	var rect: Rect2i = _layout.buildings[main].rect
	var axis := 0 if _layout.front.x != 0 else 1
	if _layout.front[axis] < 0:
		rect.position[axis] = rect.end[axis] - UPPER_DEPTH
	rect.size[axis] = UPPER_DEPTH
	return {building = main, rect = rect, kinds = [&"ward", _rng.pick([&"theatre", &"laboratory", &"pharmacy"])]}


## Drawn with the bay at the bottom, then turned.
func draw() -> void:
	_layout.title = "%s %s" % [_rng.pick(FIRST), _rng.pick(LAST)]
	_layout.plot = _rng.pick(PLOTS)
	match _layout.plot:
		&"courtyard":
			_draw_courtyard()
		&"open_ward":
			_draw_open_ward()
		&"collapsed":
			_draw_collapsed()
	for room in _layout.rooms.size():
		_furnish(room)
	_turn_at_random()


## Three corridors in a ring, each round a corner from the next.
func _draw_courtyard() -> void:
	var width := _rng.randi_range(7, 9)
	var height := MIN_SIDE
	var back := MIN_SIDE
	var whole := width + CORRIDOR * 2
	var desk := _rng.randi_range(MIN_SIDE, 6)
	var left := Rect2i(-CORRIDOR, 0, CORRIDOR, height)
	var right := Rect2i(width, 0, CORRIDOR, height + CORRIDOR)
	var bottom := Rect2i(-CORRIDOR, height, width + CORRIDOR, CORRIDOR)
	_add_room(Rect2i(desk - CORRIDOR, height + CORRIDOR, whole - desk, 6), &"bay", MapLayout.OUTSIDE)
	_add_room(Rect2i(0, 0, width, height), &"garden", MapLayout.OUTSIDE)
	var main := _add_block(&"main", Rect2i(-CORRIDOR, -CORRIDOR - back, whole, CORRIDOR + back), [left, right, bottom])
	_add_room(Rect2i(-CORRIDOR, -CORRIDOR, whole, CORRIDOR), &"corridor", main)
	_add_room(bottom, &"corridor", main, [left])
	_add_room(right, &"corridor", main)
	var kinds := [&"theatre", &"pharmacy", _rng.pick([&"morgue", &"laboratory"])]
	_rng.shuffle(kinds)
	var x := -CORRIDOR
	for length in _split(whole, 2 if whole < 15 else _rng.randi_range(2, 3), MIN_SIDE):
		_add_room(Rect2i(x, -CORRIDOR - back, length, back), kinds.pop_back(), main)
		x += length
	_add_wing(Rect2i(-CORRIDOR - MIN_SIDE, _rng.randi_range(-2, 1), MIN_SIDE, 7), &"ward")
	_add_wing(Rect2i(-CORRIDOR, height + CORRIDOR, desk, MIN_SIDE), &"reception")


## A hall of beds behind a corridor, with smaller rooms at its ends.
func _draw_open_ward() -> void:
	var width := _rng.randi_range(13, 14)
	var depth := 10
	var desk := _rng.randi_range(MIN_SIDE, 6)
	_add_room(Rect2i(desk, 0, width - desk, 6), &"bay", MapLayout.OUTSIDE)
	var main := _add_block(&"main", Rect2i(0, -CORRIDOR - depth, width, CORRIDOR + depth))
	_add_room(Rect2i(0, -CORRIDOR - depth, width, depth), &"open_ward", main)
	_add_room(Rect2i(0, -CORRIDOR, width, CORRIDOR), &"corridor", main)
	_add_wing(Rect2i(0, 0, desk, _rng.randi_range(MIN_SIDE, 6)), &"reception")
	var side := Rect2i(-MIN_SIDE, -CORRIDOR - depth + 1, MIN_SIDE, 12)
	var names := [&"ward", _rng.pick([&"theatre", &"morgue", &"laboratory"])]
	_rng.shuffle(names)
	_split_in_two(side, names, _add_block(&"wing", side), [], true)
	_add_wing(Rect2i(width, _rng.randi_range(-12, -8), MIN_SIDE, _rng.randi_range(7, 8)), &"pharmacy")


## The rooms at the back meet where the corridor below them is blocked.
func _draw_collapsed() -> void:
	var left := _rng.randi_range(MIN_SIDE, 6)
	var middle := _rng.randi_range(8, 9)
	var right := _rng.randi_range(MIN_SIDE, 6)
	var width := left + middle + right
	var back := _rng.randi_range(MIN_SIDE, 6)
	_add_room(Rect2i(left, 0, middle, 8), &"bay", MapLayout.OUTSIDE, [Rect2i(left + middle, MIN_SIDE, right, 3)])
	var main := _add_block(&"main", Rect2i(0, -CORRIDOR - back, width, CORRIDOR + back))
	var kinds := [&"ward", &"theatre", _rng.pick([&"morgue", &"laboratory"])]
	if width >= MIN_SIDE * 4:
		kinds.append(&"ward")
	_rng.shuffle(kinds)
	var lengths := _split(width, kinds.size(), MIN_SIDE)
	var border := lengths[0] if kinds.size() == 3 else lengths[0] + lengths[1]
	var cut := border + 1
	_add_room(Rect2i(0, -CORRIDOR, cut, CORRIDOR), &"corridor", main)
	_add_room(Rect2i(cut, -CORRIDOR, width - cut, CORRIDOR), &"corridor", main)
	for x: int in [cut - 2, cut - 1]:
		for y in range(-CORRIDOR, 0):
			_place_square(&"cave_in", Rect2i(x, y, 1, 1))
	var from := 0
	for i in kinds.size():
		if from == border:
			_gap = [_layout.rooms.size() - 1, _layout.rooms.size()]
		_add_room(Rect2i(from, -CORRIDOR - back, lengths[i], back), kinds[i], main)
		from += lengths[i]
	_add_wing(Rect2i(0, 0, left, _rng.randi_range(MIN_SIDE, 7)), &"reception")
	_add_wing(Rect2i(left + middle, 0, right, MIN_SIDE), &"pharmacy")


func _add_wing(rect: Rect2i, kind: StringName) -> void:
	_add_room(rect, kind, _add_block(&"wing", rect))


# --- Inside the rooms ---

func _furnish(room: int) -> void:
	match _layout.kinds[room]:
		&"bay":
			_park(room)
		&"open_ward":
			_add_bed_bays(room)


## An ambulance in the first parking space, and a lamp on the line beside it.
func _park(room: int) -> void:
	var rect := _layout.rooms[room]
	var spare := (rect.size.x - 1) % PARKING
	var corner := Vector2i(rect.position.x + 1 + spare / 2, rect.end.y - 1 - AMBULANCE.y)
	_place_square(&"ambulance", Rect2i(corner, AMBULANCE))
	_place_square(&"lamp", Rect2i(corner + Vector2i(AMBULANCE.x, 0), Vector2i.ONE))


## Bays along both long walls, with a bed against the curtain in most, and a broken line of curtains
## down the middle. The corners at the back are kept clear, for stairs.
func _add_bed_bays(room: int) -> void:
	var rect := _layout.rooms[room]
	for is_far: bool in [false, true]:
		for at in range(BED_BAY, rect.size.x - (1 if is_far else 2), BED_BAY):
			_jut(room, 0, at, is_far, BED_BAY_DEPTH, MapLayout.Edge.HEDGE)
			if _rng.chance(0.75) and (is_far or at > BED_BAY):
				var top := rect.end.y - BED_BAY_DEPTH if is_far else rect.position.y
				_place_square(&"ward_bed", Rect2i(rect.position.x + at - 1, top, 1, BED_BAY_DEPTH), Vector2i.DOWN if is_far else Vector2i.UP)
	var row := rect.position.y + rect.size.y / 2
	var x := rect.position.x + _rng.randi_range(2, 3)
	while x + 2 < rect.end.x:
		for i in mini(3, rect.end.x - 1 - x):
			_layout.edges[MapLayout.edge_between(Vector2i(x + i, row - 1), Vector2i(x + i, row))] = MapLayout.Edge.HEDGE
		x += 5
