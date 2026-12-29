class_name HospitalPlan
extends MapPlan
## The floor plan of a hospital: a long corridor with wards along the back, and an
## ambulance bay between two wings at the front. Doors cut the corridor in half.
## Some hospitals also have a walled garden at one end.

const FIRST := ["Saint Agony's", "Mercy", "Saint Lazarus", "Pale Cross", "Ravenscar", "Greywater", "Last Rites", "Saint Mortimer's", "Coldharbour", "Black Lung", "Sorrow Hill", "Ashgrove"]
const LAST := ["Hospital", "Infirmary", "General", "Sanatorium", "Clinic", "Asylum", "Medical Centre", "Memorial"]

const MIN_SIDE := 5
const CORRIDOR := 3
## The shortest half of a corridor.
const MIN_HALL := 7
## What may stand in each kind of room, as [kind, length in cells].
const PROPS := {
	&"bay": [[&"ambulance", 2], [&"ambulance", 2], [&"barrier", 2], [&"bench", 2], [&"skip", 2], [&"cartons", 1]],
	&"garden": [[&"bench", 2], [&"planter", 1], [&"planter", 1], [&"statue", 1]],
	&"corridor": [[&"gurney", 2], [&"gurney", 2], [&"trolley", 1], [&"wheelchair", 1]],
	&"ward": [[&"bed", 2], [&"bed", 2], [&"screen", 2], [&"locker", 1], [&"drip", 1]],
	&"theatre": [[&"operating_table", 2], [&"trolley", 1], [&"monitor", 1], [&"gurney", 2]],
	&"morgue": [[&"slab", 2], [&"drawers", 2], [&"trolley", 1]],
	&"laboratory": [[&"lab_bench", 2], [&"fridge", 1], [&"monitor", 1], [&"cartons", 1]],
	&"reception": [[&"desk", 2], [&"chairs", 2], [&"vending", 1], [&"planter", 1]],
	&"pharmacy": [[&"shelves", 2], [&"shelves", 2], [&"cartons", 1], [&"fridge", 1]],
}


func start_kinds() -> Array:
	return [&"ward", &"reception"]


func open_kinds() -> Array:
	return [&"bay", &"garden"]


func props_for(kind: StringName) -> Array:
	return PROPS[kind]


## Drawn with the bay at the bottom, then turned.
func draw() -> void:
	_layout.title = "%s %s" % [_rng.pick(FIRST), _rng.pick(LAST)]
	var left := _rng.randi_range(MIN_SIDE, 7)
	var middle := _rng.randi_range(8, 10)
	var right := _rng.randi_range(MIN_SIDE, 7)
	var width := left + middle + right
	var back := _rng.randi_range(MIN_SIDE, 6)
	_add_room(Rect2i(left, 0, middle, _rng.randi_range(6, 8)), &"bay", MapLayout.OUTSIDE)
	var main := _add_block(&"main", Rect2i(0, -CORRIDOR - back, width, CORRIDOR + back))
	var cut := _rng.randi_range(MIN_HALL, width - MIN_HALL)
	_add_room(Rect2i(0, -CORRIDOR, cut, CORRIDOR), &"corridor", main)
	_add_room(Rect2i(cut, -CORRIDOR, width - cut, CORRIDOR), &"corridor", main)
	var kinds := [&"ward", &"theatre", _rng.pick([&"morgue", &"laboratory"])]
	if width >= MIN_SIDE * 4 + 1 and _rng.chance(0.6):
		kinds.append(&"ward")
	_rng.shuffle(kinds)
	var x := 0
	var lengths := _split(width, kinds.size(), MIN_SIDE)
	for i in kinds.size():
		_add_room(Rect2i(x, -CORRIDOR - back, lengths[i], back), kinds[i], main)
		x += lengths[i]
	var wings := [Rect2i(0, 0, left, _rng.randi_range(MIN_SIDE, 8)), Rect2i(left + middle, 0, right, _rng.randi_range(MIN_SIDE, 8))]
	var uses := [&"reception", &"pharmacy"]
	_rng.shuffle(uses)
	for i in 2:
		_add_room(wings[i], uses[i], _add_block(&"wing", wings[i]))
	if _rng.chance(0.4):
		_add_room(Rect2i(width, -CORRIDOR - 3, _rng.randi_range(MIN_SIDE, 6), 7), &"garden", MapLayout.OUTSIDE)
	_turn_at_random()
