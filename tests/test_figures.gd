extends GutTest
## The characters' bodies: heads stay where headshots count, and hands stay on guns.

const PHASES := 12


func _zombie(id: int) -> Figure:
	var figure := Figure.create(Outfits.zombie(id), Zombie.SIZE)
	add_child_autofree(figure)
	return figure


## Every corner of a piece, in the figure's own space.
func _corners(figure: Figure, piece: MeshInstance3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	var place := figure.global_transform.affine_inverse() * piece.global_transform
	for surface in piece.mesh.get_surface_count():
		result.append_array(place * (piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return result


## Bullets hit the capsule and count as headshots above HEAD_HEIGHT, so a head that
## leaves either would be visible but not hit.
func test_zombie_heads_stay_where_headshots_count() -> void:
	var cap := Vector3(0, 0.82 + 0.8 - Zombie.RADIUS, 0)
	var lowest := INF
	var furthest := 0.0
	# Every outfit with every walk.
	for id in Outfits.ZOMBIES.size() * Figure.GAITS.size():
		var figure := _zombie(id)
		for speed: float in [0.0, 1.6, 4.7]:
			for phase in PHASES:
				for swing: float in [-1.0, 0.0, 0.2, 0.35, 0.48, 0.65]:
					figure._pace = Vector3(0, 0, -speed)
					figure._stride = phase / float(PHASES)
					figure._time = phase * 0.9
					figure.shamble(0.0, id, 1.0 if swing >= 0.0 else 0.0, swing, phase % 2)
					for corner in _corners(figure, figure.head):
						lowest = minf(lowest, corner.y)
						furthest = maxf(furthest, corner.distance_to(cap))
	gut.p("lowest %.3f, furthest %.3f" % [lowest, furthest])
	assert_gt(lowest, Zombie.HEAD_HEIGHT)
	assert_lt(furthest, Zombie.RADIUS)


func test_feet_stay_on_the_ground() -> void:
	var figure := _zombie(1)
	for habit in Figure.GAITS.size():
		for speed: float in [0.0, 1.6, 4.7]:
			for phase in PHASES:
				figure._pace = Vector3(0, 0, -speed)
				figure._stride = phase / float(PHASES)
				figure.shamble(0.0, habit, 0.0)
				var lowest := INF
				for foot: StringName in [&"foot_l", &"foot_r"]:
					for corner in _corners(figure, figure._pieces[foot]):
						lowest = minf(lowest, corner.y)
				assert_between(lowest, -0.05, 0.07, "%s, speed %.1f, phase %d" % [Figure.GAITS[habit].name, speed, phase])


## Both hands must be on every gun, wherever it points, and through a reload.
func test_hands_reach_every_gun() -> void:
	var figure := Figure.create(Outfits.player(1))
	add_child_autofree(figure)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		figure.add_child(gun)
		for pitch: float in [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2]:
			for reloading: float in [-1.0, 0.05, 0.15, 0.3, 0.45, 0.8, 0.95]:
				gun.reloading = reloading
				gun._process(0.0)
				gun.rotation.x = Figure.gun_pitch(gun, pitch)
				gun.position = Figure.gun_rest(gun.handling, gun.rotation.x)
				figure.aim(0.0, gun, pitch)
				for side in 2:
					var wrist := figure.arms.hands[side].global_transform * figure.arms.wrist(side)
					var end := figure.arms._lowers[side].global_transform * Vector3(0, -Outfits.FOREARM, 0)
					assert_lt(wrist.distance_to(end), 0.01, "%s, pitch %.1f, hand %d" % [id, pitch, side])
				# Real wrists manage about 45 degrees forwards or back, and 40 sideways.
				for side in 2:
					var bend := figure.arms.bends[side]
					assert_lt(absf(rad_to_deg(bend.x)), 46.0, "%s, pitch %.1f, reload %.2f, hand %d" % [id, pitch, reloading, side])
					assert_lt(absf(rad_to_deg(bend.y)), 41.0, "%s, pitch %.1f, reload %.2f, hand %d, sideways" % [id, pitch, reloading, side])
				assert_lt(figure.arms.stretch[Arms.RIGHT], 0.01, "%s, pitch %.1f, reload %.2f, right" % [id, pitch, reloading])
				assert_lt(figure.arms.stretch[Arms.LEFT], 0.12, "%s, pitch %.1f, reload %.2f, left" % [id, pitch, reloading])
		gun.free()


func test_your_own_wrists_stay_natural() -> void:
	var arms := Arms.create(Outfits.player(0), true)
	add_child_autofree(arms)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		add_child(gun)
		for reloading: float in [-1.0, 0.15, 0.45, 0.8]:
			gun.reloading = reloading
			gun._process(0.0)
			var turn: Vector3 = Vector3(0, Player.TOE_IN, 0) + gun.handling.reload.tilt * gun.tilt_amount()
			arms.hold(gun, Transform3D(Basis.from_euler(turn), gun.handling.hold), Player.SHOULDERS, Player.ELBOWS)
			for side in 2:
				assert_lt(absf(rad_to_deg(arms.bends[side].x)), 46.0, "%s, reload %.2f, hand %d" % [id, reloading, side])
				assert_lt(absf(rad_to_deg(arms.bends[side].y)), 41.0, "%s, reload %.2f, hand %d, sideways" % [id, reloading, side])
		gun.free()


## Working a lever or a pump, kicked back by the shot, must not crank a wrist either.
func test_wrists_stay_natural_while_firing() -> void:
	var figure := Figure.create(Outfits.player(0))
	add_child_autofree(figure)
	var own := Arms.create(Outfits.player(0), true)
	add_child_autofree(own)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		figure.add_child(gun)
		for step in 9:
			gun._since_shot = gun.handling.cycle.get("wait", 0.0) + gun.handling.cycle.time * step / 8.0
			gun._process(0.0)
			for pitch: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
				gun.rotation = Vector3(pitch, 0, 0)
				gun.position = Figure.gun_rest(gun.handling, pitch)
				figure.aim(0.0, gun, pitch)
				_check_wrists(figure.arms, "%s, pitch %.1f, step %d" % [id, pitch, step])
			for kick: float in [0.0, 1.0]:
				gun.rotation = Vector3(gun.handling.climb * kick, Player.TOE_IN, 0)
				gun.position = gun.handling.hold + Vector3(0, 0.1, 1.0) * gun.handling.kick * kick
				own.hold(gun, gun.transform, Player.SHOULDERS, Player.ELBOWS)
				_check_wrists(own, "%s, own view, kick %.0f, step %d" % [id, kick, step])
		gun.free()


func _check_wrists(arms: Arms, what: String) -> void:
	for side in 2:
		assert_lt(absf(rad_to_deg(arms.bends[side].x)), 46.0, "%s, hand %d" % [what, side])
		assert_lt(absf(rad_to_deg(arms.bends[side].y)), 41.0, "%s, hand %d, sideways" % [what, side])


## Letting go to fetch ammunition must not make the arm jump.
func test_arms_move_smoothly_through_a_reload() -> void:
	var own := Arms.create(Outfits.player(0), true)
	add_child_autofree(own)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		add_child(gun)
		var last := Vector3.INF
		for step in 241:
			gun.reloading = step / 240.0
			gun._process(0.0)
			var turn: Vector3 = Vector3(0, Player.TOE_IN, 0) + gun.handling.reload.tilt * gun.tilt_amount()
			own.hold(gun, Transform3D(Basis.from_euler(turn), gun.handling.hold), Player.SHOULDERS, Player.ELBOWS)
			var elbow: Vector3 = own._lowers[Arms.LEFT].position
			if step > 0:
				assert_lt(elbow.distance_to(last), 0.04, "%s, reload %.3f" % [id, gun.reloading])
			last = elbow
		gun.free()


## The arm goes up behind the shoulder, then is furthest forward when the damage is dealt.
func test_a_swing_winds_up_and_lands_on_time() -> void:
	var figure := _zombie(1)
	var hand := func(swing: float) -> Vector3:
		figure.shamble(0.0, 1, 1.0, swing, Arms.RIGHT)
		return figure.to_local(figure.arms.hands[Arms.RIGHT].global_position)
	var raised: Vector3 = hand.call(Figure.SWING_RAISED)
	var landed: Vector3 = hand.call(Zombie.WINDUP)
	var past: Vector3 = hand.call(Figure.SWING_PAST)
	assert_gt(raised.y, 1.35, "above the shoulder")
	assert_gt(raised.z, landed.z + 0.4, "comes forward")
	assert_lt(past.x, landed.x - 0.1, "sweeps across")
	assert_lt(past.y, landed.y - 0.15, "sweeps down")
	assert_lt(Figure.SWING_ENDS, Zombie.ATTACK_INTERVAL)


func test_everyone_in_a_run_looks_different() -> void:
	var game := GameMatch.new()
	game.show_hud = false
	# Peers other than the host have large random ids.
	game.setup({seed = 1, date = "2027-01-01", daily = false, names = {1: "A", 1894230771: "B", 402118395: "C", 77120046: "D"}})
	add_child_autofree(game)
	var hues: Array[float] = []
	for player: Player in game.players.values():
		var hue: float = player.outfit().trim.h
		for other in hues:
			assert_gt(absf(angle_difference(hue * TAU, other * TAU)) / TAU, 0.12)
		hues.append(hue)
	assert_eq(hues.size(), 4)


## Someone who is out sees through a teammate's eyes, not the inside of their head.
func test_the_watched_teammate_has_no_head_in_the_way() -> void:
	var game := GameMatch.new()
	game.show_hud = false
	game.setup({seed = 1, date = "2027-01-01", daily = false, names = {1: "A", 1894230771: "B"}})
	add_child_autofree(game)
	var friend := game.players[1894230771]
	friend._process(0.016)
	assert_true(friend._model.head.visible)
	game.state.players[1].life = PlayerState.Life.OUT
	friend._process(0.016)
	assert_false(friend._model.head.visible)
	game.state.players[1].life = PlayerState.Life.UP
	friend._process(0.016)
	assert_true(friend._model.head.visible)


## A full horde must leave most of a 60 fps frame for everything else.
func test_a_horde_is_cheap_to_animate() -> void:
	var horde: Array[Figure] = []
	for i in 30:
		horde.append(_zombie(i))
	var start := Time.get_ticks_usec()
	for frame in 20:
		for i in horde.size():
			horde[i].shamble(0.016, i, 0.5)
	var each := (Time.get_ticks_usec() - start) / 20.0 / 1000.0
	gut.p("30 zombies take %.2f ms a frame" % each)
	assert_lt(each, 8.0)
