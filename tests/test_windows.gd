extends GutTest
## Zombies climbing in: facing the way they go, one after another, without getting stuck.

## Metres either side of a window within which a body is still between its posts.
const FRAME := 0.35

var game: GameMatch


func after_each() -> void:
	if game != null:
		game.free()
		game = null


func _begin(map_seed: int) -> void:
	if game != null:
		game.free()
	game = GameMatch.new()
	game.show_hud = false
	game.setup({seed = map_seed, date = "2027-01-01", daily = false, names = {1: "Tester"}})
	game.state.rng.seed = map_seed
	add_child(game)
	game.state.tick(100.0)
	game._to_spawn = 0


func _is_clear_inside(zombie: Zombie) -> bool:
	if game.layout.room_at(MapLayout.world_to_cell(zombie.global_position)) == MapLayout.OUTSIDE:
		return false
	return game.layout.windows.all(func(window: Dictionary) -> bool:
		return MapLayout.edge_center(window.edge).distance_to(zombie.global_position) > 1.0)


## Sends a crowd through every window, to someone standing well to one side.
func test_a_crowd_climbs_in_without_turning_or_sticking() -> void:
	var worst_turn := 0.0
	var worst_wait := 0.0
	var turned := 0
	var ticks := 0
	var total := 0.0
	for map_seed in range(400, 412):
		_begin(map_seed)
		for i in game.layout.doors.size():
			game.state.doors_open[i] = true
			game.state.door_opened.emit(i)
		for i in game.layout.windows.size():
			game.state.windows[i] = 0
			game.state.window_changed.emit(i)
			for n in 4:
				game.spawn_zombie(i).speed = [1.2, 2.0, 3.0, 4.5][n]
		var time_in: Dictionary[int, float] = {}
		var began := Time.get_ticks_msec()
		for tick in 60 * 40:
			await wait_physics_frames(1)
			game.state.players[1].hp = 1e9
			var is_outside := false
			for id: int in game.zombies.keys():
				var zombie := game.zombies[id]
				if _is_clear_inside(zombie):
					# Only the windows matter here, not the crush around the player.
					game._kill_zombie.rpc(id)
					continue
				if game.layout.room_at(MapLayout.world_to_cell(zombie.global_position)) == MapLayout.OUTSIDE:
					is_outside = true
				for window in game.layout.windows:
					var inward := Vector3(window.inside.x - window.outside.x, 0, window.inside.y - window.outside.y)
					var offset := zombie.global_position - MapLayout.edge_center(window.edge)
					var along := offset.dot(inward)
					if absf(along) > FRAME or (offset - inward * along).length() > 0.7:
						continue
					time_in[id] = time_in.get(id, 0.0) + zombie.speed / 60.0
					ticks += 1
					var turn := absf(rad_to_deg((-zombie.global_basis.z).angle_to(inward)))
					worst_turn = maxf(worst_turn, turn)
					if turn > 35.0:
						turned += 1
			if not is_outside:
				total += tick / 60.0
				break
			if tick == 60 * 40 - 1:
				fail_test("seed %d: some never got in" % map_seed)
		for id in time_in:
			worst_wait = maxf(worst_wait, time_in[id])
		assert_eq(game.relocations, 0, "seed %d" % map_seed)
	gut.p("worst turn %.0f degrees, turned %.1f%% of the time, longest took the time to walk %.1f m, all in after %.1f s" % [worst_turn, 100.0 * turned / ticks, worst_wait, total / 12])
	assert_lt(worst_turn, 35.0)
	assert_lt(worst_wait, 2.0)


func _hold_still(zombie: Zombie) -> void:
	zombie.set_physics_process(false)
	zombie.set_process(false)


## Bullets hit the capsule, so it must follow the head, and count hits there as headshots.
func _check_head(zombie: Zombie, what: String) -> void:
	var head := zombie._body.head
	var capsule := zombie._collider.shape as CapsuleShape3D
	var half := Vector3.UP * (capsule.height / 2 - capsule.radius)
	var place := zombie._collider.global_transform
	var furthest := 0.0
	for surface in head.mesh.get_surface_count():
		for corner: Vector3 in head.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			var at := head.global_transform * corner
			furthest = maxf(furthest, at.distance_to(Geometry3D.get_closest_point_to_segment(at, place * half, place * -half)))
	assert_lt(furthest, Zombie.RADIUS, what)
	assert_true(zombie.is_head(zombie.head_point()), what)
	var hips := zombie._body._pieces[&"hips"].global_position
	assert_false(zombie.is_head(hips), what)


func test_heads_can_be_hit_while_rising_and_climbing() -> void:
	_begin(3)
	game.state.windows[0] = 0
	for n in Outfits.ZOMBIES.size():
		var zombie := game.spawn_zombie(0)
		_hold_still(zombie)
		for step in 14:
			zombie._rising = Zombie.RISE_TIME * step / 14.0
			zombie._show(0.0)
			_check_head(zombie, "outfit %d, rising, step %d" % [n, step])
		var window := game.layout.windows[0]
		var inward := Vector3(window.inside.x - window.outside.x, 0, window.inside.y - window.outside.y)
		for step in 18:
			zombie.place(MapLayout.edge_center(window.edge) + inward * (step * 0.05 - 0.44))
			zombie.rotation.y = atan2(-inward.x, -inward.z)
			zombie.reset_physics_interpolation()
			zombie.frame = game.frame_at(zombie.global_position)
			assert_eq(zombie.frame, 0)
			zombie._show(1.0)
			_check_head(zombie, "outfit %d, climbing, step %d" % [n, step])
		game._kill_zombie.rpc(zombie.zombie_id)


func test_zombies_come_out_of_the_ground_before_walking() -> void:
	_begin(3)
	var zombie := game.spawn_zombie(0)
	var at := zombie.global_position
	assert_lt(zombie.head_point().y, 0.0, "starts out of sight")
	assert_gt((-zombie.global_basis.z).dot((MapLayout.edge_center(game.layout.windows[0].edge) - at).normalized()), 0.9, "faces its window")
	for hand in zombie._body.arms.hands:
		assert_lt(hand.global_position.y, 0.0, "hands too")
	await wait_seconds(Zombie.RISE_TIME * 0.6)
	assert_true(zombie.is_rising())
	assert_eq(zombie.global_position, at)
	await wait_seconds(Zombie.RISE_TIME * 0.5)
	assert_false(zombie.is_rising())
	assert_gt(zombie.head_point().y, Zombie.HEAD_HEIGHT)
	await wait_seconds(1.0)
	assert_gt(zombie.global_position.distance_to(at), 0.5)
	# Sent back to a window, it digs itself out again, but being placed stands it up.
	game.relocate(zombie)
	assert_true(zombie.is_rising())
	zombie.place(at)
	assert_false(zombie.is_rising())


func test_killed_half_way_out_it_sinks_back() -> void:
	_begin(3)
	var zombie := game.spawn_zombie(0)
	await wait_seconds(Zombie.RISE_TIME * 0.5)
	var body := zombie._body
	var height := body.head.global_position.y
	assert_gt(height, 0.0)
	game._kill_zombie.rpc(zombie.zombie_id)
	for i in 50:
		await wait_physics_frames(1)
		if not is_instance_valid(body):
			break
		assert_lt(body.head.global_position.y, height + 0.01)


## Standing right beside a window, whether in front of it or against the wall, is no refuge.
func test_someone_beside_a_window_is_hit() -> void:
	for map_seed in range(420, 424):
		for aside: float in [0.0, 1.0]:
			_begin(map_seed)
			var window := game.layout.windows[0]
			for i in game.layout.doors.size():
				game.state.doors_open[i] = true
				game.state.door_opened.emit(i)
			game.state.windows[0] = 0
			game.state.window_changed.emit(0)
			var inward: Vector2i = window.inside - window.outside
			game.local_player().teleport(MapLayout.cell_center(window.inside + Vector2i(inward.y, inward.x) * int(aside)))
			game.spawn_zombie(0).speed = 1.5
			await wait_until(func() -> bool: return game.state.players[1].hp < 100.0, 15.0)
			assert_lt(game.state.players[1].hp, 100.0, "seed %d, %.0f aside" % [map_seed, aside])
			assert_eq(game.relocations, 0)


func test_killed_when_nearly_out_it_falls_over() -> void:
	_begin(3)
	var zombie := game.spawn_zombie(0)
	await wait_seconds(Zombie.RISE_TIME * 0.85)
	assert_true(zombie.is_rising())
	var body := zombie._body
	game._kill_zombie.rpc(zombie.zombie_id)
	await wait_seconds(0.6)
	assert_almost_eq(body.rotation.x, 1.5, 0.01)
	assert_between(body.head.global_position.y, 0.0, 0.5, "lies on the ground")


## A dying figure unfolds from its climb at the pace it is told to, not by how often.
func test_a_climber_unfolds_smoothly_as_it_dies() -> void:
	var figure := Figure.create(Outfits.zombie(1), Zombie.SIZE)
	add_child_autofree(figure)
	var pose := func(times: int, amount: float) -> Vector3:
		figure.shamble(0.0, 1, 0.0)
		figure.climb(0.0, 1, 1.0)
		for i in times:
			figure.go_limp(amount)
		return figure.head_middle()
	assert_almost_eq(pose.call(20, 0.2), pose.call(1, 0.2), Vector3.ONE * 0.001)
	assert_lt(pose.call(1, 0.2).z, pose.call(1, 1.0).z - 0.2, "still leans in at first")


## A horde pressing on someone against a wall once squeezed them through it.
func test_a_horde_cannot_push_anyone_through_a_wall() -> void:
	for map_seed in range(430, 434):
		_begin(map_seed)
		var layout := game.layout
		var blocked := layout.blocked_cells()
		# Plain outer wall, with room in front of it for a crowd.
		for edge: Vector3i in layout.edges:
			var cells := MapLayout.edge_cells(edge)
			if layout.room_at(cells[0]) == MapLayout.OUTSIDE:
				cells.reverse()
			var out := cells[1] - cells[0]
			var is_free := [0, 1].all(func(n: int) -> bool: return layout.room_at(cells[0] - out * n) == layout.start_room and not blocked.has(cells[0] - out * n))
			if layout.edges[edge] != MapLayout.Edge.WALL or layout.room_at(cells[1]) != MapLayout.OUTSIDE or not is_free:
				continue
			var across := Vector3(out.x, 0, out.y)
			var along := Vector3(-across.z, 0, across.x)
			var wall := MapLayout.edge_center(edge)
			var player := game.local_player()
			# As it was a moment before someone went through, held there by three.
			player.teleport(wall - across * 0.1)
			for at: Vector2 in [Vector2(0.4, 0.48), Vector2(0.4, -0.51), Vector2(0.485, -0.03)]:
				var zombie := game.spawn_zombie(0)
				zombie.set_physics_process(false)
				zombie.place(wall - across * at.x + along * at.y)
			await wait_physics_frames(60 * 3)
			var deepest := (player.global_position - wall).dot(across)
			assert_lt(deepest, -0.2, "seed %d, at %s" % [map_seed, edge])
			break
