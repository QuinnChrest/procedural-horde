extends GutTest
## Checks what must hold on every map, over many seeds.

const SEEDS := 2000
## Buildings that every map of a theme has, and how many.
const BUILDINGS := {
	&"farm": {&"house": 1, &"barn": 1}, &"hospital": {&"main": 1},
	&"station": {&"living": 1, &"science": 1, &"tunnel": 1, &"plant": 1},
}
const OPEN_AREA := {&"farm": &"yard", &"hospital": &"bay", &"station": &"pad"}
const GOLDEN_DATE := "2027-01-01"
const GOLDEN := "8:9509d9d9f6a333c678dbca025b5ae9872c6c1855d95a2abe73a1bef037cd4872"


func test_same_seed_gives_the_same_map_whatever_the_global_rng_does() -> void:
	for map_seed in 20:
		seed(map_seed)
		var first := MapGenerator.generate(map_seed).fingerprint()
		seed(map_seed + 1000)
		assert_eq(MapGenerator.generate(map_seed).fingerprint(), first)


func test_different_days_give_different_maps() -> void:
	var seen := {}
	for day in range(1, 29):
		seen[MapGenerator.generate(Daily.seed_for("2027-02-%02d" % day)).fingerprint()] = true
	assert_eq(seen.size(), 28)


## If this fails, the generator now draws different maps. Raise
## MapGenerator.VERSION so old scores keep their own board, then update GOLDEN.
func test_golden_map() -> void:
	var layout := MapGenerator.generate(Daily.seed_for(GOLDEN_DATE))
	assert_eq("%d:%s" % [MapGenerator.VERSION, layout.fingerprint()], GOLDEN)


func test_every_map_is_playable() -> void:
	var found := []
	found.resize(SEEDS)
	# Maps are plain data, so they can be checked on every core at once.
	var check := func(map_seed: int) -> void: found[map_seed] = _problems(MapGenerator.generate(map_seed))
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(check, SEEDS))
	var bad := []
	for map_seed in SEEDS:
		if not found[map_seed].is_empty():
			bad.append("seed %d: %s" % [map_seed, found[map_seed]])
	assert_eq(bad.slice(0, 10), [])


func _problems(layout: MapLayout) -> Array[String]:
	var problems: Array[String] = []
	var blocked := layout.blocked_cells()
	if layout.rooms.size() < 9:
		problems.append("too few rooms")
	if layout.walkable(true).size() != layout.indoor_cells().size() - blocked.size():
		problems.append("some floor cannot be reached")
	for cell in layout.walkable(false):
		if layout.room_at(cell) != layout.start_room and layout.doorways.is_empty():
			problems.append("start room leaks")
			break
	if layout.doors.size() + layout.doorways.size() < layout.rooms.size():
		problems.append("no loop to run around")
	var start_windows := layout.windows.filter(func(w: Dictionary) -> bool: return w.room == layout.start_room)
	if start_windows.size() < 2:
		problems.append("start room has fewer than two windows")
	var starters := layout.stations.filter(func(s: Dictionary) -> bool:
		return s.room == layout.start_room and Shop.station_price(s) <= PlayerState.START_POINTS)
	if starters.is_empty():
		problems.append("nothing affordable at the start")
	for kind: StringName in BUILDINGS[layout.theme]:
		if layout.buildings.filter(func(b: Dictionary) -> bool: return b.kind == kind).size() != BUILDINGS[layout.theme][kind]:
			problems.append("wrong number of %s buildings" % kind)
	if layout.kinds[0] != OPEN_AREA[layout.theme] or layout.building_of[0] != MapLayout.OUTSIDE:
		problems.append("the main open area is not first")
	for i in layout.rooms.size():
		if layout.building_of[i] == MapLayout.OUTSIDE:
			continue
		var building := layout.buildings[layout.building_of[i]]
		for part in layout.parts(i):
			if not ([building.rect] + building.wings).any(func(rect: Rect2i) -> bool: return rect.encloses(Rect2i(MapLayout.flat(part.position), part.size))):
				problems.append("room outside its building")
	var area := 0
	for i in layout.rooms.size():
		for part in layout.parts(i):
			area += part.get_area()
	if area != layout.indoor_cells().size():
		problems.append("rooms overlap")
	for opening: Dictionary in layout.doors + layout.doorways:
		for edge: Vector3i in opening.edges:
			var cells := MapLayout.edge_cells(edge)
			if blocked.has(cells[0]) or blocked.has(cells[1]):
				problems.append("blocked door")
			var rooms := [layout.room_at(cells[0]), layout.room_at(cells[1])]
			if rooms != opening.rooms and [rooms[1], rooms[0]] != opening.rooms:
				problems.append("door between the wrong rooms")
	for window in layout.windows:
		if blocked.has(window.inside):
			problems.append("blocked window")
	problems.append_array(_plot_problems(layout))
	if layout.building_of[layout.start_room] == MapLayout.OUTSIDE:
		problems.append("starts outdoors")
	if layout.attempts > 20:
		problems.append("hard to generate: %d attempts" % layout.attempts)
	problems.append_array(_gun_problems(layout))
	if layout.stations.size() != 9:
		problems.append("missing stations")
	for station in layout.stations:
		var front: Vector2i = station.cell - station.wall_dir
		if layout.kind_between(station.cell, station.cell + station.wall_dir) != MapLayout.Edge.WALL:
			problems.append("station not on a wall")
		if layout.is_fence(MapLayout.edge_between(station.cell, station.cell + station.wall_dir)):
			problems.append("station on a fence")
		if blocked.has(front):
			problems.append("station front blocked")
	# With only one room open, each of its windows must still lead to the player.
	var nav := NavGrid.new(layout)
	for window in start_windows:
		if nav.find_path(window.spawn, layout.spawn_cell).is_empty():
			problems.append("start window leads nowhere")
	for i in layout.doors.size():
		nav.open_door(i)
	for window in layout.windows:
		if layout.room_at(window.spawn) != MapLayout.OUTSIDE:
			problems.append("zombies would spawn indoors")
		if nav.find_path(window.spawn, layout.spawn_cell).is_empty():
			problems.append("window leads nowhere")
	problems.append_array(_storey_problems(layout, nav))
	return problems


## Two rooms upstairs, each with its own flight, so that nobody is ever cut off up there.
func _storey_problems(layout: MapLayout, nav: NavGrid) -> Array[String]:
	var problems: Array[String] = []
	var upper := range(layout.rooms.size()).filter(func(i: int) -> bool: return MapLayout.is_upstairs(layout.rooms[i].position))
	if upper.size() != 2 or layout.stairs.size() != 2:
		return ["%d upper rooms and %d flights" % [upper.size(), layout.stairs.size()]] as Array[String]
	if not layout.doorways.any(func(way: Dictionary) -> bool: return way.rooms == upper):
		problems.append("no free way between the upper rooms")
	if layout.windows.any(func(window: Dictionary) -> bool: return window.room in upper):
		problems.append("a window upstairs")
	if layout.size.y >= MapLayout.UP.y:
		problems.append("the ground runs into the upper floor")
	var blocked := layout.blocked_cells()
	for i in 2:
		var flight := layout.stairs[i]
		if flight.rooms[1] != upper[i] or not _is_joined(layout, flight.rooms[0], flight.rooms[1]):
			problems.append("a flight that cannot be entered")
		if blocked.has(flight.foot) or blocked.has(flight.landing):
			problems.append("a blocked flight")
		for cell: Vector2i in flight.cells:
			if layout.room_at(cell) != upper[i] or not blocked.has(cell + MapLayout.UP):
				problems.append("stairs without a hole over them")
			for dir in MapLayout.DIRS:
				if flight.cells.has(cell + dir):
					continue
				var kind := layout.kind_between(cell, cell + dir)
				if kind != MapLayout.Edge.WALL and (cell + dir != flight.foot or kind == MapLayout.Edge.OPEN):
					problems.append("a gap in the walls of the stairs")
				if cell + MapLayout.UP + dir != flight.landing and layout.kind_between(cell + MapLayout.UP, cell + MapLayout.UP + dir) == MapLayout.Edge.OPEN:
					problems.append("a hole to fall down")
		# Each flight must do on its own, both ways.
		nav.set_point_disabled(nav._id(layout.stairs[1 - i].cells[0]))
		var there := nav.find_path(layout.spawn_cell, layout.stairs[1 - i].landing)
		var back := nav.find_path(layout.stairs[1 - i].landing, layout.spawn_cell)
		nav.set_point_disabled(nav._id(layout.stairs[1 - i].cells[0]), false)
		if there.is_empty() or back.size() != there.size() or not there.has(flight.cells[1]):
			problems.append("flight %d leads nowhere" % i)
		if not nav.is_clear(layout.stand_point(flight.foot), layout.stand_point(flight.landing), 0.3) \
				or not nav.is_clear(layout.stand_point(flight.landing), layout.stand_point(flight.foot), 0.3):
			problems.append("no straight way along a flight")
	return problems


## One gun of each kind on the walls, with the cheapest by the spawn, and a mix in the coffin.
func _gun_problems(layout: MapLayout) -> Array[String]:
	var problems: Array[String] = []
	var walls := layout.stations.filter(func(s: Dictionary) -> bool: return s.kind == &"weapon")
	for depth: StringName in Shop.WALL_GUNS:
		var found := walls.filter(func(s: Dictionary) -> bool: return s.item in Shop.WALL_GUNS[depth])
		if found.size() != 1:
			problems.append("%d %s guns" % [found.size(), depth])
		elif (found[0].room == layout.start_room) != (depth == &"start"):
			problems.append("the %s gun is in the wrong place" % depth)
		elif layout.coffin.has(found[0].item) == (depth == &"start"):
			problems.append("the coffin is wrong about the %s gun" % depth)
	var rare := {}
	for item in layout.coffin:
		if item in Shop.COFFIN_GUNS:
			rare[item] = true
	if rare.size() != Shop.COFFIN_RARE or layout.coffin.size() != Shop.COFFIN_RARE + Shop.WALL_GUNS.size() - 1:
		problems.append("wrong guns in the coffin")
	return problems


## What each floor plan promises.
func _plot_problems(layout: MapLayout) -> Array[String]:
	var problems: Array[String] = []
	if layout.theme == &"farm" and layout.annexes.all(func(more: Array) -> bool: return more.is_empty()):
		problems.append("every room is a rectangle")
	var landmark: StringName = {&"silo": &"silo", &"maze": &"giant", &"collapsed": &"cave_in", &"dome": &"radome", &"containers": &"stack"}.get(layout.plot, &"")
	if landmark != &"" and not layout.props.any(func(prop: Dictionary) -> bool: return prop.kind == landmark):
		problems.append("no landmark")
	if layout.plot == &"great_barn":
		var barn := layout.kinds.find(&"barn")
		for kind: StringName in [&"yard", &"pen"]:
			var other := layout.kinds.find(kind)
			if not (layout.doors + layout.doorways).any(func(door: Dictionary) -> bool:
					return door.rooms.has(barn) and door.rooms.has(other) and door.edges.size() == 2):
				problems.append("no way through the barn")
	if layout.plot == &"plane":
		var hull := layout.kinds.find(&"fuselage")
		for kind: StringName in [&"pad", &"ice"]:
			if not _is_joined(layout, hull, layout.kinds.find(kind)):
				problems.append("no way through the aeroplane")
		if not _is_joined(layout, 0, layout.kinds.find(&"ice")):
			problems.append("no way round the aeroplane")
	if layout.theme == &"hospital":
		var parked := layout.props.filter(func(prop: Dictionary) -> bool: return prop.kind == &"ambulance")
		if parked.size() != 1 or parked[0].cells.size() != 8:
			problems.append("no room for the ambulance")
		elif absf(Vector2(parked[0].cells[-1] - parked[0].cells[0]).dot(layout.front)) != 3.0:
			problems.append("the ambulance is parked sideways")
		if not layout.props.any(func(prop: Dictionary) -> bool: return prop.kind == &"lamp" and layout.room_at(prop.cells[0]) == 0):
			problems.append("the bay has no lamp")
	var halls := range(layout.rooms.size()).filter(func(i: int) -> bool: return layout.kinds[i] == &"corridor")
	if layout.plot == &"courtyard":
		for i in 3:
			if not _is_joined(layout, halls[i], halls[(i + 1) % 3]):
				problems.append("the ring of corridors is broken")
	if layout.plot == &"collapsed" and _is_joined(layout, halls[0], halls[1]):
		problems.append("the corridor is not blocked")
	# Nobody should be caught in a dead end by the way a maze was cut. Two cells
	# wide, a lane shut on three sides would leave a cell with one way out in it.
	for i in layout.rooms.size():
		if layout.kinds[i] == &"maze":
			for y in range(layout.rooms[i].position.y, layout.rooms[i].end.y):
				for x in range(layout.rooms[i].position.x, layout.rooms[i].end.x):
					var ways := 0
					for dir in MapLayout.DIRS:
						if layout.kind_between(Vector2i(x, y), Vector2i(x, y) + dir) == MapLayout.Edge.OPEN:
							ways += 1
					if ways < 2:
						problems.append("dead end in the maze")
	return problems


func _is_joined(layout: MapLayout, a: int, b: int) -> bool:
	return (layout.doors + layout.doorways).any(func(door: Dictionary) -> bool: return door.rooms.has(a) and door.rooms.has(b))


func test_every_gun_comes_up_on_some_map() -> void:
	var seen := {Shop.START_WEAPON: true}
	for map_seed in 200:
		var layout := MapGenerator.generate(map_seed)
		for station in layout.stations:
			if station.kind == &"weapon":
				seen[station.item] = true
		for item in layout.coffin:
			seen[item] = true
	assert_true(seen.has_all(Shop.WEAPONS.keys()))


func test_every_plot_comes_up() -> void:
	var seen := {}
	for map_seed in 200:
		seen[MapGenerator.generate(map_seed).plot] = true
	assert_true(seen.has_all(FarmPlan.PLOTS + HospitalPlan.PLOTS + StationPlan.PLOTS))


func test_rails_and_hedges_block_the_way() -> void:
	var map_seed := 0
	while MapGenerator.generate(map_seed).plot != &"maze":
		map_seed += 1
	var layout := MapGenerator.generate(map_seed)
	var nav := NavGrid.new(layout)
	for kind: int in [MapLayout.Edge.RAIL, MapLayout.Edge.HEDGE]:
		var found := layout.edges.keys().filter(func(edge: Vector3i) -> bool: return layout.edges[edge] == kind)
		assert_false(found.is_empty())
		for edge: Vector3i in found:
			var cells := MapLayout.edge_cells(edge)
			assert_false(nav.is_clear(MapLayout.cell_center(cells[0]), MapLayout.cell_center(cells[1]), 0.3))


func test_both_halves_of_a_double_door_open() -> void:
	var map_seed := 0
	while MapGenerator.generate(map_seed).plot != &"great_barn":
		map_seed += 1
	var layout := MapGenerator.generate(map_seed)
	var nav := NavGrid.new(layout)
	for id in layout.doors.size():
		nav.open_door(id)
		for edge: Vector3i in layout.doors[id].edges:
			var cells := MapLayout.edge_cells(edge)
			assert_eq(nav.find_path(cells[0], cells[1]).size(), 2)


func test_closed_doors_block_paths_and_bought_doors_open_them() -> void:
	var layout := MapGenerator.generate(3)
	var nav := NavGrid.new(layout)
	var door := layout.doors[0]
	var far: int = door.rooms[1] if door.rooms[0] == layout.start_room else door.rooms[0]
	var goal := layout.rooms[far].position
	assert_eq(nav.find_path(layout.spawn_cell, goal), [] as Array[Vector2i])
	nav.open_door(0)
	assert_false(nav.find_path(layout.spawn_cell, goal).is_empty())
	assert_eq(layout.open_rooms([true] + range(layout.doors.size() - 1).map(func(_i: int) -> bool: return false)).has(far), true)


func test_walls_and_props_block_straight_lines() -> void:
	var layout := MapGenerator.generate(3)
	var nav := NavGrid.new(layout)
	var window := layout.windows[0]
	var inside := MapLayout.cell_center(window.inside)
	var outside := MapLayout.cell_center(window.outside)
	assert_false(nav.is_clear(outside, inside, 0.3))
	assert_false(nav.can_touch(outside, inside, func(_edge: Vector3i) -> bool: return true))
	assert_true(nav.can_touch(outside, inside, func(_edge: Vector3i) -> bool: return false))


func test_every_theme_comes_up_about_as_often() -> void:
	var counts := {}
	for map_seed in 300:
		var theme := MapGenerator.generate(map_seed).theme
		counts[theme] = counts.get(theme, 0) + 1
	for theme in MapGenerator.THEMES:
		assert_between(counts.get(theme, 0) as int, 70, 130, theme)


func test_the_looks_cover_everything_the_plans_can_ask_for() -> void:
	_check_look(&"farm", FarmPlan.PROPS, FarmLook.PALETTES)
	_check_look(&"hospital", HospitalPlan.PROPS, HospitalLook.PALETTES)
	_check_look(&"station", StationPlan.PROPS, StationLook.PALETTES)


func _check_look(theme: StringName, props: Dictionary, palettes: Array) -> void:
	assert_eq(palettes.size(), MapGenerator.LOOKS)
	var map_seed := 0
	while MapGenerator.generate(map_seed).theme != theme:
		map_seed += 1
	var map := MapBuilder.new()
	add_child(map)
	# Builds the whole place, so a missing colour or surface is an error here.
	map.setup(GameState.new(MapGenerator.generate(map_seed)))
	assert_has(MatchSounds.TAKES, StringName("step_%s" % map._look.footing(&"")), "beyond the walls")
	for kind: StringName in props:
		assert_has(MatchSounds.TAKES, StringName("step_%s" % map._look.footing(kind)), kind)
	var kinds := {&"lamp": 1}
	for kind: StringName in props:
		for entry: Array in props[kind]:
			kinds[entry[0]] = entry[1]
	for fixture: Array in {&"farm": FarmPlan.FIXTURES, &"hospital": HospitalPlan.FIXTURES, &"station": StationPlan.FIXTURES}[theme]:
		var node := Node3D.new()
		var size: Vector3 = map._look.prop(node, fixture[0])
		assert_gt(node.get_child_count(), 0, fixture[0])
		assert_true(size.x <= fixture[1] * MapLayout.CELL and size.z <= fixture[2] * MapLayout.CELL, fixture[0])
		node.free()
	for kind: StringName in kinds:
		var node := Node3D.new()
		var size: Vector3 = map._look.prop(node, kind)
		assert_gt(node.get_child_count(), 0, kind)
		# Pathfinding only knows about whole cells, so nothing may stick out.
		assert_true(size.x <= kinds[kind] * MapLayout.CELL and size.z <= MapLayout.CELL, kind)
		node.free()
	map.free()
