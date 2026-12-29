class_name NavGrid
extends AStar2D
## Zombie pathfinding. Windows are one-way (in), and shut doors do not connect.

var _layout: MapLayout
var _blocked: Dictionary[Vector2i, bool]
var _open_doors: Dictionary[Vector3i, bool] = {}
## The floor in front of each solid station, by the cell the station fills.
var _fronts: Dictionary[Vector2i, Vector2i] = {}


func _init(layout: MapLayout) -> void:
	_layout = layout
	_blocked = layout.blocked_cells()
	for station in layout.stations:
		if Shop.is_solid(station.kind):
			_fronts[station.cell] = station.cell - station.wall_dir
	for y in layout.size.y:
		for x in layout.size.x:
			add_point(_id(Vector2i(x, y)), Vector2(x, y))
	for y in layout.size.y:
		for x in layout.size.x:
			var cell := Vector2i(x, y)
			for next: Vector2i in [cell + Vector2i.RIGHT, cell + Vector2i.DOWN]:
				if layout.in_bounds(next) and _is_passable(cell, next):
					connect_points(_id(cell), _id(next))
	for window in layout.windows:
		connect_points(_id(window.outside), _id(window.inside), false)
	for cell in _blocked:
		set_point_disabled(_id(cell))


func open_door(id: int) -> void:
	var door := _layout.doors[id]
	for edge: Vector3i in door.edges:
		_open_doors[edge] = true
		var cells := MapLayout.edge_cells(edge)
		connect_points(_id(cells[0]), _id(cells[1]))


func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	for point in get_point_path(_id(_nearest_open(from)), _id(_nearest_open(to))):
		path.append(Vector2i(point))
	return path


## True when a body of this radius can walk straight from a to b.
func is_clear(a: Vector3, b: Vector3, radius: float) -> bool:
	var direction := Vector3(b.x - a.x, 0, b.z - a.z)
	var side := direction.normalized().cross(Vector3.UP) * radius
	return _line_clear(a, b, true) and _line_clear(a + side, b + side, true) and _line_clear(a - side, b - side, true)


## True when an arm could reach from a to b: no wall, shut door or boards between.
func can_touch(a: Vector3, b: Vector3, is_boarded: Callable) -> bool:
	var from := MapLayout.world_to_cell(a)
	var to := MapLayout.world_to_cell(b)
	if (from - to).length_squared() == 1 and _layout.kind_between(from, to) == MapLayout.Edge.WINDOW:
		return not is_boarded.call(MapLayout.edge_between(from, to))
	return _line_clear(a, b, false)


func _line_clear(a: Vector3, b: Vector3, avoid_props: bool) -> bool:
	var steps := ceili(a.distance_to(b) / 0.3)
	var cell := MapLayout.world_to_cell(a)
	for i in range(1, steps + 1):
		var next := MapLayout.world_to_cell(a.lerp(b, float(i) / steps))
		if next == cell:
			continue
		if avoid_props and _blocked.has(next):
			return false
		if next.x != cell.x and next.y != cell.y:
			# Cut a corner: demand that both ways round it are open.
			for corner: Vector2i in [Vector2i(next.x, cell.y), Vector2i(cell.x, next.y)]:
				if (avoid_props and _blocked.has(corner)) or not (_is_passable(cell, corner) and _is_passable(corner, next)):
					return false
		elif not _is_passable(cell, next):
			return false
		cell = next
	return true


func _is_passable(a: Vector2i, b: Vector2i) -> bool:
	var kind := _layout.kind_between(a, b)
	return kind == MapLayout.Edge.OPEN or kind == MapLayout.Edge.DOORWAY or _open_doors.has(MapLayout.edge_between(a, b))


## Bodies can overlap the rim of a blocked cell; plan from the floor beside it.
func _nearest_open(cell: Vector2i) -> Vector2i:
	cell = cell.clamp(Vector2i.ZERO, _layout.size - Vector2i.ONE)
	if not _blocked.has(cell):
		return cell
	if _fronts.has(cell):
		return _fronts[cell]
	for dir in MapLayout.DIRS:
		var next := cell + dir
		if _layout.in_bounds(next) and not _blocked.has(next) and _is_passable(cell, next):
			return next
	return cell


func _id(cell: Vector2i) -> int:
	return cell.y * _layout.size.x + cell.x
