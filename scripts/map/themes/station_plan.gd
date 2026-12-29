class_name StationPlan
extends MapPlan
## The floor plan of a polar research station: two long huts joined by a tunnel,
## like an H. The landing pad lies between them on one side, with the generator
## at its edge. The other side is sometimes fenced in as a depot.

const FIRST := ["Frostbite", "Whiteout", "Station Zero", "Cold Comfort", "Permafrost", "Halvorsen", "Icefall", "Long Night", "Kessler", "Northlight", "Dead Calm", "Bleak Ridge"]
const LAST := ["Outpost", "Research Station", "Base", "Field Camp", "Observatory", "Survey Post", "Weather Station", "Laboratory"]

const MIN_SIDE := 5
const TUNNEL := 3
## Huts, with the room at either end.
const HUTS := {&"living": [&"bunks", &"mess"], &"science": [&"lab", &"radio"]}
## What may stand in each kind of room, as [kind, length in cells].
const PROPS := {
	&"pad": [[&"snowcat", 2], [&"sled", 2], [&"drums", 1], [&"crates", 1], [&"fuel_tank", 2]],
	&"depot": [[&"container", 2], [&"container", 2], [&"drums", 1], [&"crates", 1], [&"sled", 2]],
	&"tunnel": [[&"crates", 1], [&"drums", 1], [&"suits", 1]],
	&"bunks": [[&"bunk", 2], [&"bunk", 2], [&"suits", 1], [&"heater", 1]],
	&"mess": [[&"table", 2], [&"heater", 1], [&"stores", 2], [&"crates", 1]],
	&"lab": [[&"bench", 2], [&"ice_cores", 2], [&"specimen", 1], [&"specimen", 1]],
	&"radio": [[&"console", 2], [&"server", 1], [&"bench", 2], [&"heater", 1]],
	&"generator": [[&"genset", 2], [&"fuel_tank", 2], [&"drums", 1], [&"crates", 1]],
}


func start_kinds() -> Array:
	return HUTS[&"living"]


func open_kinds() -> Array:
	return [&"pad", &"depot"]


func props_for(kind: StringName) -> Array:
	return PROPS[kind]


## Floodlights on the fence light the pad, so nothing stands on the landing mark.
func centrepiece(kind: StringName) -> StringName:
	return &"" if kind == &"pad" else super(kind)


## Drawn with the pad at the bottom, then turned.
func draw() -> void:
	_layout.title = "%s %s" % [_rng.pick(FIRST), _rng.pick(LAST)]
	var width := _rng.randi_range(9, 11)
	var height := _rng.randi_range(8, 10)
	_add_room(Rect2i(0, 0, width, height), &"pad", MapLayout.OUTSIDE)
	var tunnel := Rect2i(0, -TUNNEL, width, TUNNEL)
	_add_room(tunnel, &"tunnel", _add_block(&"tunnel", tunnel))
	_add_hut(&"living", -1, width, height)
	_add_hut(&"science", 1, width, height)
	var length := _rng.randi_range(MIN_SIDE, 6)
	var plant := Rect2i(_rng.pick([0, width - length]), height, length, MIN_SIDE)
	_add_room(plant, &"generator", _add_block(&"plant", plant))
	if _rng.chance(0.5):
		var depth := _rng.randi_range(4, 5)
		_add_room(Rect2i(0, -TUNNEL - depth, width, depth), &"depot", MapLayout.OUTSIDE)
	_turn_at_random()


## A hut runs past the tunnel both ways. The wall across it never meets the
## middle of the tunnel, which would leave no room for a door.
func _add_hut(kind: StringName, side: int, width: int, height: int) -> void:
	var depth := _rng.randi_range(MIN_SIDE, 6)
	var up := _rng.randi_range(4, 6)
	var length := up + TUNNEL + _rng.randi_range(MIN_SIDE, height)
	var rect := Rect2i(width if side > 0 else -depth, -TUNNEL - up, depth, length)
	var cuts := range(MIN_SIDE, length - MIN_SIDE + 1).filter(func(cut: int) -> bool: return cut <= up or cut >= up + TUNNEL)
	var cut: int = _rng.pick(cuts)
	var hut := _add_block(kind, rect)
	var names: Array = HUTS[kind].duplicate()
	_rng.shuffle(names)
	_add_room(Rect2i(rect.position, Vector2i(depth, cut)), names[0], hut)
	_add_room(Rect2i(rect.position + Vector2i(0, cut), Vector2i(depth, length - cut)), names[1], hut)
