extends GutTest
## Windows that nobody comes through: each must go right through its wall, into a room.

const MAPS_OF_EACH := 3


func _box_of(mesh: MeshInstance3D) -> AABB:
	return mesh.global_transform * mesh.get_aabb()


func _is_glass(mesh: MeshInstance3D) -> bool:
	return mesh.get_active_material(0) == MapLook._glass()


## Looks through every window on three maps of each plot, at one corner of the glass, clear of
## the bars. Anything solid in the way would make it a window onto nothing.
func test_every_window_can_be_seen_through() -> void:
	var seen: Dictionary[StringName, Array] = {}
	var map_seed := 0
	while seen.size() < 9 or seen.values().any(func(counts: Array) -> bool: return counts.size() < MAPS_OF_EACH):
		var layout := MapGenerator.generate(map_seed)
		map_seed += 1
		var counts: Array = seen.get_or_add(layout.plot, [])
		if counts.size() == MAPS_OF_EACH:
			continue
		counts.append(0)
		var map := MapBuilder.new()
		add_child(map)
		map.setup(GameState.new(layout))
		var solid: Array[AABB] = []
		var names: Array[String] = []
		for mesh: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
			if not _is_glass(mesh):
				solid.append(_box_of(mesh))
				names.append("%s at %.1v" % [mesh.mesh.get_class(), mesh.global_position])
		var on_ground := 0
		for edge in layout.edges:
			var pane := map._look.pane_at(edge)
			if pane == Vector3.ZERO:
				continue
			counts[-1] += 1
			var cells := MapLayout.edge_cells(edge)
			if not MapLayout.is_upstairs(cells[0]):
				on_ground += 1
			var rooms := cells.map(layout.room_at)
			assert_true(rooms.any(func(room: int) -> bool: return room != MapLayout.OUTSIDE and layout.building_of[room] != MapLayout.OUTSIDE), "%s: a room behind it" % layout.plot)
			var across := Vector3.RIGHT if edge.z == 0 else Vector3.BACK
			var along := Vector3(across.z, 0, across.x)
			var at := MapLayout.edge_center(edge) + Vector3.UP * (pane.z + pane.y * 0.66) + along * pane.x * 0.16
			for i in solid.size():
				# The tube of a porthole and the rounded corners are hollow.
				if names[i].begins_with("TorusMesh") or names[i].begins_with("ArrayMesh"):
					continue
				if solid[i].intersects_segment(at - across * 0.35, at + across * 0.35):
					fail_test("%s seed %d: %s blocks the window at %s" % [layout.plot, map_seed - 1, names[i], edge])
		assert_gt(on_ground, 2, "%s has windows on the ground" % layout.plot)
		map.free()
	gut.p(seen)
