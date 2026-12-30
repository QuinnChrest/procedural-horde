class_name NavGrid
extends AStar2D
## Zombie pathfinding. Windows are one-way (in), and shut doors do not connect.

var _layout: MapLayout
var _blocked: Dictionary[Vector2i, bool]
var _open_doors: Dictionary[Vector3i, bool] = {}
## The floor in front of goods and furniture, by the cells they fill.
var _fronts: Dictionary[Vector2i, Vector2i] = {}
## The cells outside windows upstairs.
var _ledges: Dictionary[Vector2i, bool] = {}


func _init(layout: MapLayout) -> void:
	_layout = layout
	_blocked = layout.blocked_cells()
	for station in layout.stations:
		if Shop.is_solid(station.kind):
			_fronts[station.cell] = station.cell - station.wall_dir
	for prop in layout.props:
		if prop.wall != Vector2i.ZERO:
			for cell: Vector2i in prop.cells:
				var front := cell
				while prop.cells.has(front):
					front -= prop.wall
				_fronts[cell] = front
	var cells: Array[Vector2i] = []
	for y in layout.size.y:
		for x in layout.size.x:
			cells.append(Vector2i(x, y))
	cells.append_array(layout.indoor_cells().filter(MapLayout.is_upstairs))
	for cell in cells:
		# Upstairs is as far along as the ground below it, or paths would avoid stairs.
		add_point(_id(cell), MapLayout.flat(cell))
	for cell in cells:
		for next: Vector2i in [cell + Vector2i.RIGHT, cell + Vector2i.DOWN]:
			if _has(next) and _is_passable(cell, next):
				connect_points(_id(cell), _id(next))
	for flight in layout.stairs:
		connect_points(_id(flight.cells[-1]), _id(flight.landing))
	for window in layout.windows:
		if MapLayout.is_upstairs(window.outside):
			# Up from the foot, and nowhere else but in. No one walks through what they climb on.
			_ledges[window.outside] = true
			add_point(_id(window.outside), MapLayout.flat(window.outside))
			connect_points(_id(window.ramp[-1]), _id(window.outside), false)
			for cell: Vector2i in window.ramp.slice(0, -1):
				_blocked[cell] = true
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
	from = _nearest_open(from)
	to = _nearest_open(to)
	if _has(from) and _has(to):
		for id in get_id_path(_id(from), _id(to)):
			path.append(Vector2i(id % _layout.size.x, id / _layout.size.x))
	return path


## Where to walk to for someone at this point. Beside something that stands free, that is
## the side they are on.
func open_cell_at(point: Vector3) -> Vector2i:
	var cell := _layout.cell_at(point)
	if not _blocked.has(cell) or _fronts.has(cell):
		return _nearest_open(cell)
	var best := _nearest_open(cell)
	for dir in MapLayout.DIRS:
		var next := cell + dir
		if _has(next) and not _blocked.has(next) and _is_passable(cell, next) \
				and MapLayout.cell_center(next).distance_squared_to(point) < MapLayout.cell_center(best).distance_squared_to(point):
			best = next
	return best


## True when a body of this radius can walk straight from a to b.
func is_clear(a: Vector3, b: Vector3, radius: float) -> bool:
	var direction := Vector3(b.x - a.x, 0, b.z - a.z)
	var side := direction.normalized().cross(Vector3.UP) * radius
	return _line_clear(a, b, true) and _line_clear(a + side, b + side, true) and _line_clear(a - side, b - side, true)


## True when an arm could reach from a to b: no wall, shut door or boards between.
func can_touch(a: Vector3, b: Vector3, is_boarded: Callable) -> bool:
	var from := _layout.cell_at(a)
	var to := _layout.cell_at(b)
	if (from - to).length_squared() == 1 and _layout.kind_between(from, to) == MapLayout.Edge.WINDOW:
		return not is_boarded.call(MapLayout.edge_between(from, to))
	return _line_clear(a, b, false)


## Stays on the floor it starts on, unless it follows the stairs.
func _line_clear(a: Vector3, b: Vector3, avoid_props: bool) -> bool:
	var steps := ceili(a.distance_to(b) / 0.3)
	var cell := _layout.cell_at(a)
	for i in range(1, steps + 1):
		var next := _over(cell, a.lerp(b, float(i) / steps))
		if next == cell:
			continue
		if avoid_props and _blocked.has(next):
			return false
		var is_step := MapLayout.is_upstairs(next) == MapLayout.is_upstairs(cell)
		if is_step and next.x != cell.x and next.y != cell.y:
			# Cut a corner: demand that both ways round it are open.
			for corner: Vector2i in [Vector2i(next.x, cell.y), Vector2i(cell.x, next.y)]:
				if (avoid_props and _blocked.has(corner)) or not (_is_passable(cell, corner) and _is_passable(corner, next)):
					return false
		elif not _is_passable(cell, next):
			return false
		cell = next
	return cell == _layout.cell_at(b)


## The cell at a point for someone who comes from another cell.
func _over(from: Vector2i, point: Vector3) -> Vector2i:
	var cell := Vector2i(floori(point.x / MapLayout.CELL), floori(point.z / MapLayout.CELL))
	if _layout.is_stair(cell):
		return cell
	if cell == MapLayout.flat(from):
		return from
	if _layout.is_stair(from):
		var landing := _layout.beyond(from)
		return landing if MapLayout.flat(landing) == cell else cell
	return cell + MapLayout.UP if MapLayout.is_upstairs(from) else cell


func _is_passable(a: Vector2i, b: Vector2i) -> bool:
	if MapLayout.is_upstairs(a) != MapLayout.is_upstairs(b):
		return _layout.beyond(a) == b
	var kind := _layout.kind_between(a, b)
	return kind == MapLayout.Edge.OPEN or kind == MapLayout.Edge.DOORWAY or _open_doors.has(MapLayout.edge_between(a, b))


## Bodies can overlap the rim of a blocked cell; plan from the floor beside it.
func _nearest_open(cell: Vector2i) -> Vector2i:
	if not MapLayout.is_upstairs(cell):
		cell = cell.clamp(Vector2i.ZERO, _layout.size - Vector2i.ONE)
	if not _blocked.has(cell):
		return cell
	if _fronts.has(cell):
		return _fronts[cell]
	for dir in MapLayout.DIRS:
		var next := cell + dir
		if _has(next) and not _blocked.has(next) and _is_passable(cell, next):
			return next
	return cell


func _has(cell: Vector2i) -> bool:
	return _layout.in_bounds(cell) or _ledges.has(cell) or (MapLayout.is_upstairs(cell) and _layout.room_at(cell) != MapLayout.OUTSIDE)


func _id(cell: Vector2i) -> int:
	return cell.y * _layout.size.x + cell.x
