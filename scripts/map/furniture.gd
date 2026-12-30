class_name Furniture
extends RefCounted
## Draws furniture, and everything that makes a place look lived in. Each theme has its
## own, which fills in the empty functions here.
##
## Furniture blocks the way: _draw returns the space it takes. What _dress_room and
## _dress_outside add blocks nobody, so it may only be flat on the floor, shallow on a
## wall, above head height, or within the space of furniture. Variety comes from roll,
## so that everyone sees the same place.

## A piece this long fills its cells, and stands close to the next in a row.
const FULL := 1.48
## Small things are not drawn from further away than this, in metres.
const NEAR := 22.0
const PAPER := Color(0.82, 0.79, 0.68)
const BLOOD := Color(0.23, 0.03, 0.03)

var _look: MapLook
var _map: MapBuilder
var _layout: MapLayout
## What is being drawn on. Local +Z faces into the room.
var _node: Node3D
var _salt := 0
## How many flat things have been laid down, as each lies a little higher than the last.
var _layers := 0
## Places on the walls of the room being dressed: see _find_wall_spots.
var _spots: Array[Dictionary] = []


func _init(look: MapLook, map: MapBuilder, layout: MapLayout) -> void:
	_look = look
	_map = map
	_layout = layout


## Fills node with a piece, and returns the size of the space it blocks, or zero if it
## is not one of these.
func build(node: Node3D, kind: StringName) -> Vector3:
	_node = node
	_salt = roundi(node.position.x * 5.0 + node.position.z * 11.0 + node.position.y * 3.0)
	var size := _draw(kind)
	if size != Vector3.ZERO:
		_quieten(node, false)
	return size


func dress() -> void:
	for room in _layout.rooms.size():
		_salt = room * 17 + _layout.map_seed % 1000
		_layers = 0
		_find_wall_spots(room)
		_dress_room(room, _layout.kinds[room])
	_salt = _layout.map_seed % 1000
	_layers = 0
	_dress_outside()


# --- For themes to fill in ---

func _draw(_kind: StringName) -> Vector3:
	return Vector3.ZERO


func _dress_room(_room: int, _kind: StringName) -> void:
	pass


## Outside walls, and the land close by.
func _dress_outside() -> void:
	pass


# --- Shapes, each standing on a point given by its foot ---

func put(size: Vector3, foot: Vector3, look: Variant) -> MeshInstance3D:
	return Shapes.box(_node, size, foot + Vector3.UP * size.y / 2, look)


func can(radius: float, height: float, foot: Vector3, look: Variant, top := -1.0) -> MeshInstance3D:
	return Shapes.cylinder(_node, radius, height, foot + Vector3.UP * height / 2, look, top)


## A round bar between two points.
func bar(from: Vector3, to: Vector3, radius: float, look: Variant) -> MeshInstance3D:
	var rod := Shapes.cylinder(_node, radius, from.distance_to(to), (from + to) / 2, look)
	var up := (to - from).normalized()
	if absf(up.dot(Vector3.UP)) < 0.999:
		rod.quaternion = Quaternion(Vector3.UP, up)
	return rod


func orb(radius: float, middle: Vector3, look: Variant, squash := Vector3.ONE) -> MeshInstance3D:
	var ball := Shapes.ball(_node, radius, middle, look)
	ball.scale = squash
	return ball


## Four legs under a top of this size, at this height.
func legs(size: Vector3, thick: float, look: Variant, foot := Vector3.ZERO) -> void:
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			put(Vector3(thick, size.y, thick), foot + Vector3(x * (size.x - thick), 0, z * (size.z - thick)), look)


func table(size: Vector3, foot: Vector3, top: Variant, leg: Variant) -> void:
	put(Vector3(size.x, 0.06, size.z), foot + Vector3.UP * (size.y - 0.06), top)
	legs(Vector3(size.x - 0.1, size.y - 0.06, size.z - 0.1), 0.07, leg, foot)


## A chair turned this far from facing local +Z, or lying on its back.
func chair(foot: Vector3, turn: float, look: Variant, is_fallen := false) -> void:
	var whole := _node
	var seat := Node3D.new()
	seat.position = foot + (Vector3.UP * 0.22 if is_fallen else Vector3.ZERO)
	seat.rotation = Vector3(-PI / 2 if is_fallen else 0.0, turn, 0)
	whole.add_child(seat)
	_node = seat
	legs(Vector3(0.4, 0.44, 0.4), 0.05, look)
	put(Vector3(0.44, 0.05, 0.44), Vector3(0, 0.43, 0), look)
	for x: float in [-0.18, 0.18]:
		put(Vector3(0.05, 0.46, 0.05), Vector3(x, 0.48, -0.19), look)
	for y: float in [0.62, 0.82]:
		put(Vector3(0.4, 0.09, 0.04), Vector3(0, y, -0.19), look)
	_node = whole


## Books or files standing side by side, from one end of a shelf.
func books(from: Vector3, length: float, height: float, colors: Array, salt := 0) -> void:
	var x := 0.0
	var n := 0
	while x < length - 0.05:
		var thick := 0.045 + 0.045 * floorf(roll(n, salt) * 3) / 2
		# Gaps where some have been taken out.
		if roll(n, salt + 1) > 0.18:
			var tall := height * (0.75 + 0.125 * floorf(roll(n, salt + 2) * 3))
			put(Vector3(thick - 0.005, tall, 0.17), from + Vector3(x + thick / 2, 0, 0), colors[int(roll(n, salt + 3) * colors.size())])
		x += thick
		n += 1


## Shelves with a back and sides. Returns the height of each board.
func shelves(size: Vector3, foot: Vector3, boards: int, look: Variant, back: Variant = null) -> Array[float]:
	var heights: Array[float] = []
	for x: float in [-0.5, 0.5]:
		put(Vector3(0.05, size.y, size.z), foot + Vector3(x * (size.x - 0.05), 0, 0), look)
	for n in boards:
		var y := size.y * n / boards + 0.08
		put(Vector3(size.x - 0.1, 0.04, size.z), foot + Vector3(0, y, 0), look)
		heights.append(foot.y + y + 0.04)
	put(Vector3(size.x, 0.05, size.z), foot + Vector3(0, size.y - 0.05, 0), look)
	if back != null:
		put(Vector3(size.x - 0.06, size.y - 0.1, 0.03), foot + Vector3(0, 0.05, -size.z / 2 + 0.02), back)
	return heights


## A light too small to cast shadows.
func glim(at: Vector3, reach: float, energy: float, color: Color) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.light_color = color
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = NEAR
	_node.add_child(lamp)


func words(text: String, at: Vector3, size: int, color := Color.WHITE) -> Label3D:
	var label := Shapes.label(_node, text, at, size)
	label.modulate = color
	label.outline_size = 0
	label.visibility_range_end = NEAR * 1.5
	return label


## Between 0 and 1, always the same for this piece or room.
func roll(n: int, m := 0) -> float:
	return _look._hash(_salt + n * 7, n + m * 13 + 3)


func some(options: Array, n: int, m := 0) -> Variant:
	return options[int(roll(n, m) * options.size())]


# --- Places to dress ---

## Every place on the inside walls of a room with nothing to see there yet: {cell, dir,
## height}. The height is of the furniture in front of it.
func _find_wall_spots(room: int) -> void:
	_spots.clear()
	for part in _layout.parts(room):
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				var cell := Vector2i(x, y)
				for dir in MapLayout.DIRS:
					var edge := MapLayout.edge_between(cell, cell + dir)
					if _layout.room_at(cell) == room and _layout.edges.get(edge, MapLayout.Edge.OPEN) == MapLayout.Edge.WALL and not _layout.is_fence(edge) \
							and not _has_goods(cell, dir) and not _look.has_pane(edge):
						_spots.append({cell = cell, dir = dir, height = _look.height_at(cell)})
	for i in range(_spots.size() - 1, 0, -1):
		var j := int(roll(i, 5) * (i + 1))
		var swap := _spots[i]
		_spots[i] = _spots[j]
		_spots[j] = swap


func _has_goods(cell: Vector2i, dir: Vector2i) -> bool:
	return _layout.stations.any(func(station: Dictionary) -> bool: return station.cell == cell and station.wall_dir == dir)


## Starts something on a wall over furniture no taller than this. False if no place is
## left. The new local origin is on the floor, at the face of the wall.
func hang(most := 1.0) -> bool:
	for i in _spots.size():
		if _spots[i].height <= most:
			var spot: Dictionary = _spots.pop_at(i)
			_start_on_wall(spot.cell, spot.dir)
			return true
	return false


func _start_on_wall(cell: Vector2i, dir: Vector2i) -> void:
	var face := MapLayout.cell_center(cell) + Vector3(dir.x, 0, dir.y) * (MapLayout.CELL - MapBuilder.THICK) / 2
	_start(face, atan2(-dir.x, -dir.y))


## Starts something new at a point in the world.
func _start(at: Vector3, turn := 0.0) -> void:
	_node = Node3D.new()
	_node.position = at
	_node.rotation.y = turn
	_map.add_child(_node)


## Has to be called when a thing that blocks nobody is finished.
func _done() -> void:
	_quieten(_node, true)


## Small things cast no shadows, and are left out when far away.
func _quieten(node: Node, is_dressing: bool) -> void:
	for child in node.get_children():
		var mesh := child as MeshInstance3D
		if mesh != null:
			var size := mesh.get_aabb().size
			var longest := maxf(size.x, maxf(size.y, size.z))
			if longest < 0.5:
				mesh.visibility_range_end = NEAR
			if is_dressing or longest < 0.5:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_quieten(child, is_dressing)


## The free cells of a room, in no order.
func _free_cells(room: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for part in _layout.parts(room):
		for y in range(part.position.y, part.end.y):
			for x in range(part.position.x, part.end.x):
				var cell := Vector2i(x, y)
				if _layout.room_at(cell) == room and not _look.is_blocked(cell):
					cells.append(cell)
	for i in range(cells.size() - 1, 0, -1):
		var j := int(roll(i, 6) * (i + 1))
		var swap := cells[i]
		cells[i] = cells[j]
		cells[j] = swap
	return cells


## Something flat on the floor of the thing being drawn.
func flat(size: Vector2, at: Vector2, look: Variant, turn := 0.0) -> void:
	_layers += 1
	var sheet := Shapes.box(_node, Vector3(size.x, 0.008, size.y), Vector3(at.x, 0.002 + 0.0007 * (_layers % 24), at.y), look)
	sheet.rotation.y = turn


func disc(radius: float, at: Vector2, look: Variant, squash := 1.0, turn := 0.0) -> void:
	_layers += 1
	var spot := Shapes.cylinder(_node, radius, 0.006, Vector3(at.x, 0.002 + 0.0007 * (_layers % 24), at.y), look)
	spot.scale = Vector3(1, 1, squash)
	spot.rotation.y = turn


## Sheets of paper that were dropped near a point.
func papers(count: int, reach: float, color := PAPER) -> void:
	for n in count:
		flat(Vector2(0.21, 0.29), Vector2(roll(n, 21) - 0.5, roll(n, 22) - 0.5) * reach * 2, color.darkened(0.12 * roll(n, 23)), roll(n, 24) * TAU)


func blood(reach := 0.35) -> void:
	disc(reach, Vector2.ZERO, BLOOD, 0.6, roll(1, 31) * TAU)
	for n in 6:
		var angle := roll(n, 32) * TAU
		disc(0.03 + 0.07 * floorf(roll(n, 33) * 3) / 2, Vector2(cos(angle), sin(angle)) * reach * (1.0 + roll(n, 34)), BLOOD)


## A rug or mat in the middle of a room, over everything flat.
func _middle(room: int) -> Vector3:
	return MapLayout.rect_center(_layout.rooms[room])


## Turns local X along the longer side of a room.
func _lengthways(room: int) -> float:
	var size := _layout.rooms[room].size
	return PI / 2 if size.y > size.x else 0.0


## Worn ground from each way into an open area to where most people were heading.
func _wear_paths(room: int, look: Material, width := 0.75) -> void:
	var ways: Array[Vector3] = []
	for opening: Dictionary in _layout.doors + _layout.doorways:
		if room in opening.rooms:
			ways.append((MapLayout.edge_center(opening.edges[0]) + MapLayout.edge_center(opening.edges[-1])) / 2)
	if ways.is_empty():
		return
	var hub := Vector3.ZERO
	for way in ways:
		hub += way / ways.size()
	hub = hub.lerp(_middle(room), 0.5)
	for i in ways.size():
		var steps := maxi(2, ceili(ways[i].distance_to(hub) / 0.55))
		var side := (hub - ways[i]).cross(Vector3.UP).normalized()
		for n in steps:
			var at := ways[i].lerp(hub, float(n) / steps) + side * sin(n * 0.7 + i) * 0.22
			if _layout.room_at(_layout.cell_at(at)) != room:
				continue
			_start(at)
			disc(width * (0.8 + 0.15 * floorf(roll(n, i) * 3)), Vector2.ZERO, look, 0.8, roll(n, i + 9) * TAU)
			_done()



## The first place from here on, going this way, with no room and no zombies' way in close
## by. For signs and such past the fence.
func _past_everything(at: Vector3, way: Vector3) -> Vector3:
	for step in 40:
		var cell := _layout.cell_at(at)
		var is_free := not _layout.windows.any(func(window: Dictionary) -> bool: return MapLayout.cell_center(window.spawn).distance_to(at) < 2.5)
		for y in range(-1, 2):
			for x in range(-1, 2):
				if _layout.room_at(cell + Vector2i(x, y)) != MapLayout.OUTSIDE:
					is_free = false
		if is_free:
			break
		at += way * 0.75
	return at


# --- Outside walls ---

## The outer faces of the buildings of a kind on the ground, or of all: {edge, cell, out,
## kind, is_near, height, has_pane}. The cell is outside. Those that players can walk up to are near.
func _outer_walls() -> Array[Dictionary]:
	var walls: Array[Dictionary] = []
	for edge in _layout.edges:
		var cells := MapLayout.edge_cells(edge)
		if _layout.edges[edge] != MapLayout.Edge.WALL or MapLayout.is_upstairs(cells[0]):
			continue
		# The way up to it covers this.
		if _layout.edges.get(edge + Vector3i(MapLayout.UP.x, MapLayout.UP.y, 0), MapLayout.Edge.OPEN) == MapLayout.Edge.WINDOW:
			continue
		for i in 2:
			var inside := _layout.building_at(cells[i])
			if inside == MapLayout.OUTSIDE or _layout.building_at(cells[1 - i]) != MapLayout.OUTSIDE:
				continue
			var out := cells[1 - i] - cells[i]
			if not _has_goods(cells[1 - i], -out):
				walls.append({edge = edge, cell = cells[1 - i], out = out, kind = _layout.buildings[inside].kind,
						is_near = _layout.room_at(cells[1 - i]) != MapLayout.OUTSIDE, height = _look.height_at(cells[1 - i]), has_pane = _look.has_pane(edge)})
	return walls


## Starts something on an outer wall. The origin is on the ground, at its face.
func _start_outside(wall: Dictionary) -> void:
	_start_on_wall(wall.cell, -wall.out)


## Ways into buildings from the open, with where to stand to see them: {at, turn, width,
## kind, is_window}.
func _entrances() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for opening: Dictionary in _layout.doors + _layout.doorways + _layout.windows:
		var edges: Array = opening.get("edges", [opening.edge])
		var cells := MapLayout.edge_cells(edges[0])
		for i in 2:
			var inside := _layout.building_at(cells[i])
			if inside == MapLayout.OUTSIDE or _layout.building_at(cells[1 - i]) != MapLayout.OUTSIDE or MapLayout.is_upstairs(cells[0]):
				continue
			var out := cells[1 - i] - cells[i]
			var at := (MapLayout.edge_center(edges[0]) + MapLayout.edge_center(edges[-1])) / 2 + Vector3(out.x, 0, out.y) * MapBuilder.THICK / 2
			found.append({at = at, turn = atan2(out.x, out.y), width = edges.size() * MapLayout.CELL, kind = _layout.buildings[inside].kind,
					is_window = opening.has("spawn"), edge = edges[0], out = out})
	return found


## True when there is plain wall on both sides of an opening, one cell along.
func _has_wall_beside(entrance: Dictionary) -> bool:
	if entrance.width > MapLayout.CELL:
		return false
	var along := Vector3i(0, 1, 0) if entrance.edge.z == 0 else Vector3i(1, 0, 0)
	return [along, -along].all(func(step: Vector3i) -> bool: return _layout.edges.get(entrance.edge + step, MapLayout.Edge.OPEN) == MapLayout.Edge.WALL and not _look.has_pane(entrance.edge + step))
