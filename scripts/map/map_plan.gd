class_name MapPlan
extends RefCounted
## The floor plan of one theme: which rooms there are, and what stands in them.
## MapGenerator calls draw first, then asks the rest while it fits doors,
## windows and stations. Draw only from _rng, or players would get different maps.
##
## Every plan puts its main open area first in the layout's rooms, and says in
## front which way that area looks out. Every open area must touch a building,
## because goods hang on walls, not on fences.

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


## What may stand in a kind of room, as [kind, length in cells].
func props_for(_kind: StringName) -> Array:
	return []


## The kinds of room that are open to the sky.
func open_kinds() -> Array:
	return []


## The kind of prop that always stands mid-room, or empty. Open areas have no
## ceiling to hang a lamp from.
func centrepiece(kind: StringName) -> StringName:
	return &"lamp" if kind in open_kinds() else &""


func _add_room(rect: Rect2i, kind: StringName, building: int) -> void:
	_layout.rooms.append(rect)
	_layout.kinds.append(kind)
	_layout.building_of.append(building)


## Adds a building without any rooms yet, and returns its id for _add_room.
func _add_block(kind: StringName, rect: Rect2i) -> int:
	_layout.buildings.append({kind = kind, rect = rect})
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
	for building in _layout.buildings:
		building.rect = _turned(building.rect, is_mirrored, turns)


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
