extends GutTest
## Checks what must hold on every map, over many seeds.

const SEEDS := 2000
## Buildings that every map of a theme has, and how many.
const BUILDINGS := {
	&"farm": {&"house": 1, &"barn": 1}, &"hospital": {&"main": 1, &"wing": 2},
	&"station": {&"living": 1, &"science": 1, &"tunnel": 1, &"plant": 1},
}
const OPEN_AREA := {&"farm": &"yard", &"hospital": &"bay", &"station": &"pad"}
const GOLDEN_DATE := "2027-01-01"
const GOLDEN := "3:b3b215b5ea6e38debd345e0484d7327e7c6fb52a3b4aa119f8ebeb3cd5faf041"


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
	if layout.rooms.size() < 7:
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
		if layout.building_of[i] != MapLayout.OUTSIDE and not (layout.buildings[layout.building_of[i]].rect as Rect2i).encloses(layout.rooms[i]):
			problems.append("room outside its building")
	if layout.building_of[layout.start_room] == MapLayout.OUTSIDE:
		problems.append("starts outdoors")
	if layout.attempts > 20:
		problems.append("hard to generate: %d attempts" % layout.attempts)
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
	return problems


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
	for kind: StringName in kinds:
		var node := Node3D.new()
		var size: Vector3 = map._look.prop(node, kind)
		assert_gt(node.get_child_count(), 0, kind)
		# Pathfinding only knows about whole cells, so nothing may stick out.
		assert_true(size.x <= kinds[kind] * MapLayout.CELL and size.z <= MapLayout.CELL, kind)
		node.free()
	map.free()
