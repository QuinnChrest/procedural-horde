class_name FarmPlan
extends RefCounted
## The floor plan of a farmstead: a fenced yard with a farmhouse, a barn and one
## more building on three of its sides, and fenced pens in the gaps. The fourth
## side looks out over the fields.
##
## Outdoor areas are rooms like any other, so doors, windows and pathfinding
## need no special cases. A theme's plan supplies the functions that
## MapGenerator calls: draw, start_kinds, centrepiece and props_for.

const FIRST := ["Blackthorn", "Hollow", "Widow's", "Crow", "Harrow", "Rotten", "Fallow", "Gallows", "Weeping", "Bitter", "Old Miller's", "Ashen"]
const LAST := ["Farm", "Acres", "Homestead", "Croft", "Hill Farm", "Grange", "Meadows", "Creek Farm"]

const MIN_SIDE := 5
## Shortest building that can be split into two rooms.
const SPLIT := MIN_SIDE * 2
## Buildings, with the kinds of room at either end.
const BUILDINGS := {
	&"house": [&"kitchen", &"parlour"], &"barn": [&"barn", &"tack"],
	&"stable": [&"stable", &"feed"], &"coop": [&"coop", &"shed"],
}
const FIELDS := [&"corn", &"corn", &"wheat", &"pasture"]
## What may stand in each kind of room, as [kind, length in cells].
const PROPS := {
	&"yard": [[&"tractor", 2], [&"cart", 2], [&"bale", 1], [&"well", 1], [&"trough", 2], [&"logs", 2], [&"barrels", 1]],
	&"kitchen": [[&"table", 2], [&"stove", 1], [&"cupboard", 1], [&"barrels", 1]],
	&"parlour": [[&"bed", 2], [&"cupboard", 1], [&"table", 2]],
	&"barn": [[&"haystack", 2], [&"bale", 1], [&"post", 1], [&"crates", 1], [&"cart", 2]],
	&"tack": [[&"workbench", 2], [&"crates", 1], [&"barrels", 1], [&"post", 1]],
	&"stable": [[&"stall", 2], [&"trough", 2], [&"bale", 1], [&"post", 1]],
	&"feed": [[&"sacks", 1], [&"crates", 1], [&"bale", 1], [&"barrels", 1]],
	&"coop": [[&"nests", 2], [&"nests", 2], [&"crates", 1], [&"sacks", 1]],
	&"shed": [[&"workbench", 2], [&"barrels", 1], [&"crates", 1], [&"logs", 2]],
	&"pen": [[&"trough", 2], [&"bale", 1], [&"bale", 1]],
	&"garden": [[&"scarecrow", 1], [&"barrels", 1], [&"crates", 1]],
}

var _layout: MapLayout
var _rng: MapRng
var _yard: Rect2i


func _init(layout: MapLayout, rng: MapRng) -> void:
	_layout = layout
	_rng = rng


## Rooms anyone may start in. Not the yard: it is the prize for the first door.
func start_kinds() -> Array:
	return BUILDINGS[&"house"]


## The kind of prop that always stands mid-room, or empty. Open areas have no
## ceiling to hang a lamp from.
func centrepiece(kind: StringName) -> StringName:
	return &"lamp" if kind in [&"yard", &"pen", &"garden"] else &""


func props_for(kind: StringName) -> Array:
	return PROPS[kind]


func draw() -> void:
	_layout.title = "%s %s" % [_rng.pick(FIRST), _rng.pick(LAST)]
	for dir in MapLayout.DIRS:
		_layout.fields.append(_rng.pick(FIELDS))
	_yard = Rect2i(0, 0, _rng.randi_range(8, 11), _rng.randi_range(8, 10))
	_add_room(_yard, &"yard", MapLayout.OUTSIDE)
	var front: Vector2i = _rng.pick(MapLayout.DIRS)
	_layout.front = front
	var side := Vector2i(front.y, front.x)
	var kinds := [&"house", &"barn", _rng.pick([&"stable", &"coop"])]
	_rng.shuffle(kinds)
	var dirs: Array[Vector2i] = [-front, side, -side]
	var depths: Dictionary[Vector2i, int] = {}
	for i in 3:
		depths[dirs[i]] = _rng.randi_range(6, 8) if kinds[i] == &"barn" else _rng.randi_range(5, 6)
	# How far each building runs on past the yard, by [building side, direction].
	var extra := {}
	var corners := [side, -side]
	_rng.shuffle(corners)
	for i in 2:
		var flank: Vector2i = corners[i]
		if i == 0 or _rng.chance(0.4):
			_add_room(_corner(-front, depths[-front], flank, depths[flank]), _pen(), MapLayout.OUTSIDE)
		elif _rng.chance(0.5):
			extra[[-front, flank]] = _rng.randi_range(2, 5)
		else:
			extra[[flank, -front]] = _rng.randi_range(2, 5)
	for flank: Vector2i in corners:
		extra[[flank, front]] = _rng.randi_range(0, 4)
	for i in 3:
		_add_building(kinds[i], dirs[i], depths[dirs[i]], extra)
	if _rng.chance(0.5):
		var flank: Vector2i = corners[0]
		var past: int = extra[[flank, front]]
		var length := _rng.randi_range(MIN_SIDE, 6)
		var lot := _strip(flank, depths[flank], front, past + length)
		var keep := _strip(flank, depths[flank], front, past)
		_add_room(_remainder(lot, keep), _pen(), MapLayout.OUTSIDE)


func _pen() -> StringName:
	return _rng.pick([&"pen", &"garden"])


func _add_room(rect: Rect2i, kind: StringName, building: int) -> void:
	_layout.rooms.append(rect)
	_layout.kinds.append(kind)
	_layout.building_of.append(building)


func _add_building(kind: StringName, dir: Vector2i, depth: int, extra: Dictionary) -> void:
	var rect := _strip(dir, depth, Vector2i.ZERO, 0)
	var along := Vector2i(absi(dir.y), absi(dir.x))
	for toward: Vector2i in [along, -along]:
		if extra.has([dir, toward]):
			rect = rect.merge(_strip(dir, depth, toward, extra[[dir, toward]]))
	var axis := 0 if along.x != 0 else 1
	var id := _layout.buildings.size()
	_layout.buildings.append({kind = kind, rect = rect})
	var names: Array = BUILDINGS[kind].duplicate()
	if rect.size[axis] < SPLIT or (kind == &"barn" and rect.size[axis] < SPLIT + 3):
		_add_room(rect, names[0], id)
		return
	_rng.shuffle(names)
	var cut := _rng.randi_range(MIN_SIDE, rect.size[axis] - MIN_SIDE)
	var first := rect
	first.size[axis] = cut
	_add_room(first, names[0], id)
	_add_room(_remainder(rect, first), names[1], id)


## The ground beside the yard on one side, running on by some cells one way.
func _strip(dir: Vector2i, depth: int, toward: Vector2i, extra: int) -> Rect2i:
	var rect := _yard
	var axis := 0 if dir.x != 0 else 1
	rect.position[axis] = _yard.end[axis] if dir[axis] > 0 else _yard.position[axis] - depth
	rect.size[axis] = depth
	return rect.grow_individual(extra if toward.x < 0 else 0, extra if toward.y < 0 else 0,
			extra if toward.x > 0 else 0, extra if toward.y > 0 else 0)


## The gap between the buildings on two neighbouring sides.
func _corner(a: Vector2i, depth_a: int, b: Vector2i, depth_b: int) -> Rect2i:
	return _remainder(_strip(a, depth_a, b, depth_b), _strip(a, depth_a, b, 0))


## What is left of a rectangle after cutting a piece off one end.
func _remainder(whole: Rect2i, piece: Rect2i) -> Rect2i:
	var axis := 0 if whole.size.x != piece.size.x else 1
	var rest := whole
	rest.size[axis] -= piece.size[axis]
	if piece.position[axis] == whole.position[axis]:
		rest.position[axis] = piece.end[axis]
	return rest
