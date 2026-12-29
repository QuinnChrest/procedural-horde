extends GutTest

const TICK := 1.0 / 60.0

var state: GameState


func before_each() -> void:
	state = GameState.new(MapGenerator.generate(3))
	state.add_player(1, "One")


func _advance(seconds: float) -> void:
	for i in ceili(seconds / TICK):
		state.tick(TICK)


func _start_round() -> void:
	_advance(state.time_left + 0.1)


func _stand_at(id: int, kind: StringName, target: int) -> void:
	var cell := Vector2i.ZERO
	match kind:
		&"window":
			cell = state.layout.windows[target].inside
		&"door":
			cell = state.layout.doors[target].cells[0]
		&"station":
			cell = state.layout.stations[target].cell - state.layout.stations[target].wall_dir
	state.players[id].position = MapLayout.cell_center(cell)


func _station(kind: StringName, item: StringName = &"") -> int:
	for i in state.layout.stations.size():
		if state.layout.stations[i].kind == kind and state.layout.stations[i].item == item:
			return i
	return -1


## The gun sold by the spawn, which differs between maps.
func _starter() -> int:
	return state.layout.stations.find_custom(func(s: Dictionary) -> bool: return s.item in Shop.WALL_GUNS[&"start"])


func test_rounds_get_harder() -> void:
	for number in range(1, 60):
		assert_gt(GameState.zombies_in_round(number + 1, 1), GameState.zombies_in_round(number, 1))
		assert_gt(GameState.zombie_hp(number + 1), GameState.zombie_hp(number))
		assert_true(GameState.zombie_speed(number + 1, 0.5) >= GameState.zombie_speed(number, 0.5))
		assert_true(GameState.spawn_interval(number + 1) <= GameState.spawn_interval(number))
	assert_gt(GameState.zombies_in_round(5, 2), GameState.zombies_in_round(5, 1))
	assert_lt(GameState.zombie_speed(99, 1.0), Player.SPRINT, "sprinting must always outrun the horde")


func test_nobody_shoots_while_running() -> void:
	var player := state.players[1]
	var mag: int = player.weapon().mag
	player.is_running = true
	state.tick(TICK)
	assert_true(state.try_fire(1), "a shot that arrives just after starting to run still counts")
	_advance(1.0)
	assert_eq(player.lowered, 1.0)
	assert_false(state.try_fire(1))
	assert_eq(player.weapon().mag, mag - 1)
	assert_true(state.try_melee(1), "but can still strike")
	state.start_reload(1)
	assert_eq(player.action.get("kind"), &"reload", "and reload")
	_advance(5.0)
	assert_eq(player.weapon().mag, mag)
	player.is_running = false
	state.tick(TICK)
	assert_false(state.try_fire(1), "one step of walking is not enough")
	_advance(GameState.LOWER_TIME)
	assert_eq(player.lowered, 0.0)
	assert_true(state.try_fire(1))


func test_killing_the_last_zombie_leads_to_the_next_round() -> void:
	_start_round()
	assert_eq(state.round_number, 1)
	for i in GameState.zombies_in_round(1, 1):
		assert_eq(state.phase, GameState.Phase.ROUND)
		state.zombie_died()
	assert_eq(state.phase, GameState.Phase.INTERMISSION)
	_start_round()
	assert_eq(state.round_number, 2)


func test_spending_lowers_points_but_not_score() -> void:
	var player := state.players[1]
	state.score_hit(1, true, true, false)
	assert_eq(player.earned, GameState.POINTS_HEADSHOT)
	assert_eq(player.points, 600)
	var starter := _starter()
	var item: StringName = state.layout.stations[starter].item
	_stand_at(1, &"station", starter)
	state.use_station(1, starter)
	assert_eq(player.points, 600 - Shop.WEAPONS[item].price)
	assert_eq(player.earned, GameState.POINTS_HEADSHOT)
	assert_eq(player.weapon().id, item)


func test_cannot_buy_without_points_or_from_afar() -> void:
	var door := 0
	_stand_at(1, &"door", door)
	state.players[1].points = state.layout.doors[door].cost - 1
	state.buy_door(1, door)
	assert_false(state.doors_open[door])
	state.players[1].points = 9999
	state.players[1].position = Vector3.ZERO
	state.buy_door(1, door)
	assert_false(state.doors_open[door])
	_stand_at(1, &"door", door)
	state.buy_door(1, door)
	assert_true(state.doors_open[door])
	assert_eq(state.players[1].points, 9999 - state.layout.doors[door].cost)
	state.buy_door(1, door)
	assert_eq(state.players[1].points, 9999 - state.layout.doors[door].cost, "charged once")


func test_bad_targets_from_peers_are_ignored() -> void:
	state.players[1].points = 9999
	for bad: int in [-1, 999]:
		state.buy_door(1, bad)
		state.use_station(1, bad)
		state.select_slot(1, bad)
		state.start_action(1, &"repair", bad)
		state.start_action(1, &"revive", bad)
	state.start_action(1, &"nonsense", 0)
	state.buy_door(42, 0)
	assert_eq(state.players[1].points, 9999)
	assert_true(state.players[1].action.is_empty())


func test_third_weapon_replaces_the_one_in_hand() -> void:
	var player := state.players[1]
	state._give_weapon(player, &"smg")
	state._give_weapon(player, &"rifle")
	assert_eq(player.weapons.map(func(w: Dictionary) -> StringName: return w.id), [&"pistol", &"rifle"])


func test_reload_moves_ammo_from_reserve() -> void:
	var weapon := state.players[1].weapon()
	weapon.mag = 3
	weapon.reserve = 5
	state.start_reload(1)
	_advance(1.4)
	assert_eq([weapon.mag, weapon.reserve], [8, 0])


func test_fire_rate_is_limited_over_time() -> void:
	state.players[1].weapon().mag = 1000
	var shots := 0
	for i in 600:
		shots += int(state.try_fire(1))
		state.tick(TICK)
	assert_almost_eq(float(shots), 10.0 / Shop.WEAPONS[&"pistol"].interval, 2.0)


func test_repairs_pay_only_up_to_the_cap() -> void:
	_start_round()
	_stand_at(1, &"window", 0)
	for i in 15:
		state.windows[0] = 4
		state.start_action(1, &"repair", 0)
		_advance(0.9)
		assert_eq(state.windows[0], 5)
	assert_eq(state.players[1].earned, GameState.REPAIR_POINTS_PER_ROUND)


func test_health_returns_after_a_pause() -> void:
	state.damage_player(1, 60)
	_advance(3.0)
	assert_eq(state.players[1].hp, 40.0)
	_advance(4.0)
	assert_eq(state.players[1].hp, 100.0)


func test_solo_knockdown_ends_the_run() -> void:
	state.damage_player(1, 500)
	assert_eq(state.phase, GameState.Phase.OVER)


func test_teammate_can_revive() -> void:
	state.add_player(2, "Two")
	state.damage_player(1, 500)
	assert_false(state.is_over())
	assert_eq(state.players[1].life, PlayerState.Life.DOWNED)
	state.start_action(2, &"revive", 1)
	_advance(3.1)
	assert_true(state.players[1].is_up())


func test_bled_out_player_returns_next_round() -> void:
	state.add_player(2, "Two")
	_start_round()
	state.damage_player(1, 500)
	_advance(GameState.BLEED_OUT + 0.1)
	assert_eq(state.players[1].life, PlayerState.Life.OUT)
	while state.phase == GameState.Phase.ROUND:
		state.zombie_died()
	watch_signals(state)
	_start_round()
	assert_true(state.players[1].is_up())
	assert_signal_emitted_with_parameters(state, "player_returned", [1])


func test_run_ends_when_the_last_standing_player_leaves() -> void:
	state.add_player(2, "Two")
	state.damage_player(1, 500)
	state.remove_player(2)
	assert_true(state.is_over())


func test_box_offers_a_new_weapon_to_its_buyer_only() -> void:
	state.add_player(2, "Two")
	var box := _station(&"box")
	_stand_at(1, &"station", box)
	_stand_at(2, &"station", box)
	state.players[1].points = 950
	state.players[2].points = 950
	state.use_station(1, box)
	_advance(GameState.BOX_ROLL + 0.1)
	var offered: StringName = state.box.weapon
	assert_has(state.layout.coffin, offered)
	state.use_station(2, box)
	assert_eq(state.players[2].points, 950)
	assert_eq(state.players[2].weapons.size(), 1)
	state.use_station(1, box)
	assert_eq(state.players[1].weapon().id, offered)
	assert_eq(state.players[1].points, 0)


func test_perks_change_stats_and_cannot_be_bought_twice() -> void:
	var tough := _station(&"perk", &"tough")
	_stand_at(1, &"station", tough)
	state.players[1].points = 6000
	state.use_station(1, tough)
	state.use_station(1, tough)
	assert_eq(state.players[1].points, 3500)
	assert_eq(state.players[1].hp, 200.0)
