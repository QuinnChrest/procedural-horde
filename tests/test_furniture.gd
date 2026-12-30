extends GutTest
## Nobody may find a place among the furniture that zombies cannot reach.

const MAPS := 2
const STEP := 0.25


func test_farms_have_no_safe_spots() -> void:
	await _check_plots(FarmPlan.PLOTS)


func test_hospitals_have_no_safe_spots() -> void:
	await _check_plots(HospitalPlan.PLOTS)


func test_stations_have_no_safe_spots() -> void:
	await _check_plots(StationPlan.PLOTS)


func _check_plots(plots: Array[StringName]) -> void:
	for plot in plots:
		var map_seed := -1
		for n in MAPS:
			map_seed += 1
			while MapGenerator.generate(map_seed).plot != plot:
				map_seed += 1
			await _check_map(map_seed)


## Tries to squeeze in everywhere in the cells that furniture and goods fill, and then to
## walk there from where a zombie would come from.
func _check_map(map_seed: int) -> void:
	var layout := MapGenerator.generate(map_seed)
	var map := MapBuilder.new()
	add_child(map)
	map.setup(GameState.new(layout))
	await wait_physics_frames(2)
	var nav := NavGrid.new(layout)
	var space := map.get_world_3d().direct_space_state
	var player := _body(Player.RADIUS, 1.7)
	var zombie := _body(Zombie.RADIUS, 1.6)
	var safe := []
	var tried := 0
	var filled: Array[Vector2i] = []
	for prop in layout.props:
		filled.append_array(prop.cells)
	for station in layout.stations:
		filled.append(station.cell)
	for cell in filled:
		for x in 6:
			for z in 6:
				var at := MapLayout.cell_center(cell) + Vector3((x - 2.5) * STEP, 0, (z - 2.5) * STEP)
				player.transform.origin = at + Vector3.UP * 0.87
				if not space.intersect_shape(player, 1).is_empty():
					continue
				tried += 1
				var from := MapLayout.cell_center(nav.open_cell_at(at))
				zombie.transform.origin = from + Vector3.UP * 0.82
				zombie.motion = at - from
				var share := space.cast_motion(zombie)[0]
				if (at - from).length() * (1.0 - share) > Zombie.REACH:
					safe.append([cell, layout.kinds[layout.room_at(cell)], layout.props.filter(func(prop: Dictionary) -> bool: return prop.cells.has(cell)).map(func(prop: Dictionary) -> StringName: return prop.kind)])
	assert_gt(tried, 50, "found places to try")
	assert_eq(safe.slice(0, 4), [], "seed %d, %s" % [map_seed, layout.plot])
	map.free()


## The capsules that players and zombies walk in.
func _body(radius: float, height: float) -> PhysicsShapeQueryParameters3D:
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = capsule
	body.collision_mask = Layers.WORLD
	return body
