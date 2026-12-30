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


## Every moment of a reload, with the gun empty and with rounds left, after one with none.
func _each_reload_moment(gun: GunModel, steps: int, check: Callable) -> void:
	gun.reloading = -1.0
	check.call("at rest")
	for dry: bool in [true, false]:
		gun.is_dry = dry
		for step in steps + 1:
			gun.reloading = step / float(steps)
			check.call("%s reload %.3f" % ["dry" if dry else "kept", gun.reloading])
	gun.reloading = -1.0


func _hold_as_seen(figure: Figure, gun: GunModel, pitch: float, crouch := 0.0) -> void:
	var turned := Figure.gun_pitch(gun, pitch)
	gun.belt = Figure.BELT + Vector3.DOWN * Figure.CROUCH_DROP * crouch
	gun.place(Figure.gun_rest(gun.handling, turned) + Vector3.DOWN * Figure.CROUCH_DROP * crouch, Vector3(turned, 0, 0))
	figure.aim(0.0, gun, pitch, crouch)


func _hold_as_own(arms: Arms, gun: GunModel) -> void:
	gun.place(Player.own_hold(gun.id, 0.0), Player.own_turn(0.0))
	arms.hold(gun, gun.transform, Player.own_shoulders(gun), Player.own_elbows(gun))


## Both hands must be on every gun, wherever it points, and through a reload, standing or crouched.
func test_hands_reach_every_gun() -> void:
	var figure := Figure.create(Outfits.player(1))
	add_child_autofree(figure)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		figure.add_child(gun)
		gun.set_process(false)
		for pitch: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
			for crouch: float in [0.0, 1.0]:
				_each_reload_moment(gun, 30, func(moment: String) -> void:
					_hold_as_seen(figure, gun, pitch, crouch)
					var what := "%s, pitch %.1f, crouch %.0f, %s" % [id, pitch, crouch, moment]
					for side in 2:
						var wrist := figure.arms.hands[side].global_transform * figure.arms.wrist(side)
						var end := figure.arms._lowers[side].global_transform * Vector3(0, -Outfits.FOREARM, 0)
						assert_lt(wrist.distance_to(end), 0.01, "%s, hand %d" % [what, side])
					_check_wrists(figure.arms, what)
					assert_lt(figure.arms.stretch[Arms.RIGHT], 0.03, what + ", right")
					assert_lt(figure.arms.stretch[Arms.LEFT], 0.12, what + ", left"))
		gun.free()


func test_your_own_wrists_stay_natural() -> void:
	var arms := Arms.create(Outfits.player(0), true)
	add_child_autofree(arms)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id, true)
		add_child(gun)
		gun.set_process(false)
		_each_reload_moment(gun, 60, func(moment: String) -> void:
			_hold_as_own(arms, gun)
			_check_wrists(arms, "%s, own view, %s" % [id, moment]))
		gun.free()


## A blow bends wrists further than aiming does, for a moment.
func test_strikes_come_from_the_whole_arm() -> void:
	var figure := Figure.create(Outfits.player(1))
	add_child_autofree(figure)
	var own := Arms.create(Outfits.player(0), true)
	add_child_autofree(own)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		var mine := GunModel.create(id, true)
		figure.add_child(gun)
		add_child(mine)
		for model: GunModel in [gun, mine]:
			model.set_process(false)
		for step in 45:
			gun.striking = step / 80.0
			mine.striking = gun.striking
			for pitch: float in [-1.0, 0.0, 1.0]:
				for crouch: float in [0.0, 1.0]:
					var what := "%s, pitch %.1f, crouch %.0f, strike %.2f" % [id, pitch, crouch, gun.striking]
					_hold_as_seen(figure, gun, pitch, crouch)
					_check_wrists(figure.arms, what, 60.0)
					for side in 2:
						assert_lt(figure.arms.stretch[side], 0.12, "%s, hand %d" % [what, side])
					if gun.is_pistol() and gun.striking >= GunMotion.LANDS:
						assert_lt(figure.arms._lowers[Arms.RIGHT].position.y, figure.arms._uppers[Arms.RIGHT].position.y + 0.02, what + ", elbow down")
			_hold_as_own(own, mine)
			_check_wrists(own, "%s, own view, strike %.2f" % [id, gun.striking], 60.0)
		gun.free()
		mine.free()


## A blow breaks off a reload, which is still easing away as the blow begins.
func test_striking_in_the_middle_of_a_reload() -> void:
	var figure := Figure.create(Outfits.player(1))
	add_child_autofree(figure)
	var own := Arms.create(Outfits.player(0), true)
	add_child_autofree(own)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		var mine := GunModel.create(id, true)
		figure.add_child(gun)
		add_child(mine)
		for from: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
			for model: GunModel in [gun, mine]:
				model.set_process(false)
				model.is_dry = true
				model.striking = -1.0
				model.drive(from, 0.0)
			for step in 24:
				for model: GunModel in [gun, mine]:
					model.striking = step / 80.0
					model.drive(-1.0, 1.0 / 80.0)
				var what := "%s, reload %.1f, strike %.2f" % [id, from, gun.striking]
				_hold_as_seen(figure, gun, 0.0)
				_check_wrists(figure.arms, what, 60.0)
				for side in 2:
					assert_lt(figure.arms.stretch[side], 0.12, "%s, hand %d" % [what, side])
				_hold_as_own(own, mine)
				_check_wrists(own, what + ", own view", 60.0)
			assert_lt(gun.reloading, 0.0, "the reload is over")
		gun.free()
		mine.free()


## Shouldered guns hit with the butt, and pistols come down from above.
func test_the_right_end_of_the_gun_does_the_hitting() -> void:
	var figure := Figure.create(Outfits.player(1))
	add_child_autofree(figure)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		add_child_autofree(gun)
		gun.set_process(false)
		gun.striking = GunMotion.DRAWN
		gun.place(Vector3.ZERO, Vector3.ZERO)
		var drawn := gun.transform
		gun.striking = GunMotion.LANDS
		gun.place(Vector3.ZERO, Vector3.ZERO)
		var butt := Vector3(0, 0, gun.bounds().end.z)
		if gun.is_pistol():
			assert_gt((drawn * gun.muzzle).y, (gun.transform * gun.muzzle).y + 0.15, "%s comes down" % id)
			assert_eq(gun.grasps(Arms.LEFT)[-1][0], &"free", "%s is swung in one hand" % id)
		else:
			assert_gt(butt.z, 0.25, "%s has a stock" % id)
			# It swings round from the shoulder, to land in front of whoever holds it.
			var mine := GunModel.create(id, true)
			add_child_autofree(mine)
			mine.set_process(false)
			for view: Array in [[gun, "seen"], [mine, "own view"]]:
				var held: GunModel = view[0]
				var ends: Array[Vector3] = []
				for time: float in [GunMotion.DRAWN, GunMotion.LANDS]:
					held.striking = time
					if held == gun:
						_hold_as_seen(figure, gun, 0.0)
					else:
						held.place(Player.own_hold(id, 0.0), Player.own_turn(0.0))
					ends.append(held.transform * butt)
				var what := "%s, %s" % [id, view[1]]
				assert_gt(ends[0].z - ends[1].z, 0.5, what + ", the butt swings forward")
				assert_lt(ends[1].z, (held.transform * held.muzzle).z - 0.1, what + ", ahead of the muzzle")
				assert_lt(absf(ends[1].x), 0.25, what + ", at what is in front")
			assert_eq(gun.grasps(Arms.LEFT)[-1][0], &"support", "%s is held in both" % id)
		gun.striking = GunMotion.STRIKE_TIME
		gun.place(Vector3.ZERO, Vector3.ZERO)
		assert_true(gun.transform.is_equal_approx(Transform3D.IDENTITY), "%s comes back" % id)
	assert_lt(GunMotion.STRIKE_TIME, GameState.MELEE_COOLDOWN)


## The hand goes to the belt and comes back with ammunition in it, which ends up in the gun.
func test_reloads_bring_ammunition_from_the_belt() -> void:
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id)
		add_child_autofree(gun)
		gun.set_process(false)
		gun.belt = Vector3(-0.2, -0.45, -0.1)
		var part: MeshInstance3D = gun.parts[gun.handling.reload.part]
		var seen := {}
		_each_reload_moment(gun, 120, func(moment: String) -> void:
			gun.place(Vector3.ZERO, Vector3.ZERO)
			var kind := moment.get_slice(" ", 0)
			var hand := gun.transform * gun.hand_place(&"fetch") * (Outfits.wrist(Arms.LEFT, gun.handling.fetch).at as Vector3)
			if kind != "at" and hand.distance_to(gun.belt) < 0.01:
				seen[kind] = true
			if gun._old != null and gun._old.visible:
				seen[kind + " dropped"] = true)
		assert_true(seen.has("dry") and seen.has("kept"), "%s goes to the belt" % id)
		if gun.handling.reload.kind == &"mag":
			assert_true(seen.has("dry dropped") and not seen.has("kept dropped"), "%s only drops an empty magazine" % id)
		gun.place(Vector3.ZERO, Vector3.ZERO)
		assert_eq(part.visible, gun.handling.reload.kind == &"mag", "%s, after" % id)


## Breaking off a reload, to run or strike, puts everything back without a jump.
func test_a_reload_can_be_broken_off() -> void:
	var arms := Arms.create(Outfits.player(0), true)
	add_child_autofree(arms)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id, true)
		add_child_autofree(gun)
		gun.set_process(false)
		for progress: float in [0.1, 0.35, 0.5, 0.75]:
			gun.drive(progress, 0.0)
			_hold_as_own(arms, gun)
			var last := arms.hands[Arms.LEFT].transform * arms.wrist(Arms.LEFT)
			for step in 40:
				gun.drive(-1.0, 0.005)
				_hold_as_own(arms, gun)
				var here := arms.hands[Arms.LEFT].transform * arms.wrist(Arms.LEFT)
				assert_lt(here.distance_to(last), 0.09, "%s, broken off at %.2f, step %d" % [id, progress, step])
				last = here
			assert_eq(gun.reloading, -1.0)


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


## Real wrists manage about 45 degrees forwards or back, and 40 sideways.
func _check_wrists(arms: Arms, what: String, most := 46.0) -> void:
	for side in 2:
		assert_lt(absf(rad_to_deg(arms.bends[side].x)), most, "%s, hand %d" % [what, side])
		assert_lt(absf(rad_to_deg(arms.bends[side].y)), most - 5.0, "%s, hand %d, sideways" % [what, side])


## Letting go to fetch ammunition must not make the arm jump.
func test_arms_move_smoothly_through_a_reload() -> void:
	var own := Arms.create(Outfits.player(0), true)
	add_child_autofree(own)
	for id: StringName in Shop.WEAPONS:
		var gun := GunModel.create(id, true)
		add_child(gun)
		gun.set_process(false)
		for dry: bool in [true, false]:
			gun.is_dry = dry
			var last := Vector3.INF
			for step in 481:
				gun.reloading = step / 480.0
				_hold_as_own(own, gun)
				var elbow: Vector3 = own._lowers[Arms.LEFT].position
				if step > 0:
					assert_lt(elbow.distance_to(last), 0.04, "%s, %s, reload %.3f" % [id, "dry" if dry else "kept", gun.reloading])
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


## Each half keeps to its own side, and together they are as big as the head was.
func test_every_zombie_head_splits_in_two() -> void:
	for outfit in Outfits.ZOMBIES:
		var meshes := Outfits.pieces(outfit)
		var whole: AABB = meshes.head.get_aabb()
		var left: AABB = meshes.head_l.get_aabb()
		var right: AABB = meshes.head_r.get_aabb()
		# The brain bulges a little past the cut.
		assert_lt(left.end.x, 0.03, outfit.name)
		assert_gt(right.position.x, -0.03, outfit.name)
		assert_almost_eq(left.merge(right).size, whole.size, Vector3.ONE * 0.005, outfit.name)
		assert_eq(meshes.head_l.get_surface_count(), 2, "has its own eye")
	assert_false(Outfits.pieces(Outfits.player(0)).has("head_l"), "players keep theirs")
