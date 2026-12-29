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
	# Every outfit with every walk, dragging either leg.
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
	# Twice over, for the leg-dragger's other leg.
	for habit in Figure.GAITS.size() * 2:
		for speed: float in [0.0, 1.6, 4.7]:
			for phase in PHASES:
				figure._pace = Vector3(0, 0, -speed)
				figure._stride = phase / float(PHASES)
				figure.shamble(0.0, habit, 0.0)
				var heights: Array[float] = []
				for foot: StringName in [&"foot_l", &"foot_r"]:
					var lowest := INF
					for corner in _corners(figure, figure._pieces[foot]):
						lowest = minf(lowest, corner.y)
					heights.append(lowest)
				var what := "%s, speed %.1f, phase %d" % [Figure.GAITS[habit % Figure.GAITS.size()].name, speed, phase]
				# A run leaves the ground for a moment.
				assert_between(heights.min(), -0.05, 0.12 if speed > 4.0 else 0.05, what)
				if figure._lame != -1:
					assert_between(heights[figure._lame], -0.05, 0.05, what + ", lame foot")


## The lame leg trails behind the hips and never swings through.
func test_a_dragged_leg_stays_behind() -> void:
	var figure := _zombie(1)
	var seen := {}
	for habit: int in [2, 7]:
		assert_true(Figure.GAITS[habit % Figure.GAITS.size()].drags)
		for speed: float in [1.0, 1.6, 4.7]:
			for phase in PHASES:
				figure._pace = Vector3(0, 0, -speed)
				figure._stride = phase / float(PHASES)
				figure.shamble(0.0, habit, 0.0)
				seen[figure._lame] = true
				assert_gt(figure._footing[figure._lame].origin.z, figure._pieces[&"hips"].position.z, "habit %d, speed %.1f, phase %d" % [habit, speed, phase])
	assert_eq(seen.size(), 2, "either leg")


## Feet on the ground stay where they are, or a walk looks like skating.
func test_planted_feet_do_not_slide() -> void:
	var figure := _zombie(1)
	const TICK := 1.0 / 60.0
	for speed: float in [1.0, 1.6, 3.0, 4.7]:
		var slid := 0.0
		var travelled := 0.0
		figure._pace = Vector3(0, 0, -speed / Zombie.SIZE)
		var last := Vector3.INF
		for i in 240:
			figure._stride = fposmod(figure._stride + figure._pace.length() * TICK * figure._planted() / figure._step_length(), 1.0)
			figure.shamble(0.0, 1, 0.0)
			var at := figure._footing[0].origin * Zombie.SIZE + Vector3(0, 0, -speed * TICK * i)
			var is_down := figure._stride < figure._planted() * 0.95
			if is_down and last != Vector3.INF:
				slid += absf(at.z - last.z)
				travelled += speed * TICK
			last = at if is_down else Vector3.INF
		assert_lt(slid, travelled * 0.03, "speed %.1f" % speed)


func test_some_zombies_lack_an_arm_and_strike_with_the_other() -> void:
	var lost := {}
	for id in range(1, 8):
		lost[Outfits.lost_arm(id)] = true
	assert_eq(lost.size(), 3, "the first seven have whole ones and both kinds")
	for missing: int in [Arms.LEFT, Arms.RIGHT]:
		var figure := Figure.create(Outfits.zombie(1), Zombie.SIZE, missing)
		add_child_autofree(figure)
		var other := 1 - missing
		assert_false(figure.arms.hands[missing].visible)
		assert_false(figure.arms._lowers[missing].visible)
		assert_true(figure.arms.hands[other].visible)
		for arm in 2:
			figure.shamble(0.0, 1, 1.0, Zombie.WINDUP, arm)
			assert_lt(figure._reached[other].z, figure._reached[missing].z - 0.3, "told to use arm %d" % arm)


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


## Putting the gun down to run, and swaying at the most it can, keeps both hands on it.
func test_hands_hold_guns_while_running() -> void:
	var figure := Figure.create(Outfits.player(0))
	add_child_autofree(figure)
	var own := Arms.create(Outfits.player(0), true)
	add_child_autofree(own)
	figure._pace = Vector3(0, 0, -Player.SPRINT)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		figure.add_child(gun)
		gun._process(0.0)
		for down: float in [0.0, 0.5, 1.0]:
			for step in 8:
				var what := "%s, down %.1f, step %d" % [id, down, step]
				var beat := step * TAU / 8.0
				var sway := lerpf(1.0, Player.RUNNING_SWAY, down)
				figure._stride = step / 8.0
				var pitch := Figure.RUNNING_PITCH * down
				gun.rotation = Vector3(pitch, 0, 0)
				gun.position = Figure.gun_rest(gun.handling, pitch) + Vector3.DOWN * Figure.RUNNING_DROP * down + Player.sway(beat) * sway
				figure.aim(0.0, gun, 0.0)
				_check_wrists(figure.arms, what)
				assert_lt(figure.arms.stretch[Arms.RIGHT], 0.03, what)
				assert_lt(figure.arms.stretch[Arms.LEFT], 0.12, what)
				gun.rotation = Player.own_turn(down) + Player.sway_turn(beat) * sway
				gun.position = Player.own_hold(id, down) + Player.sway(beat) * sway
				own.hold(gun, gun.transform, Player.SHOULDERS, Player.ELBOWS)
				_check_wrists(own, what + ", own view")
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
