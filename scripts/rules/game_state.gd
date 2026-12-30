class_name GameState
extends RefCounted
## The rules of a run, free of nodes and networking so tests can drive them.
##
## Only the host calls the rule methods. Other peers hold a copy, updated through
## the apply_* methods. Both routes emit the same signals, so views never need to
## know whether they run on the host.

signal round_changed
signal player_changed(id: int)
signal player_left(id: int)
## A player who was out has come back and needs moving to the spawn.
signal player_returned(id: int)
signal window_changed(id: int)
signal door_opened(id: int)
signal box_changed
signal notice(player_id: int, text: String)

enum Phase { INTERMISSION, ROUND, OVER }
enum Box { IDLE, ROLLING, OFFERING }

const FIRST_INTERMISSION := 6.0
const INTERMISSION := 8.0
const MAX_ALIVE := 24
const MAX_ALIVE_PER_EXTRA_PLAYER := 4
const MAX_BOARDS := 5
const REACH := 3.4
const DURATION := {&"repair": 0.8, &"revive": 3.0}

const POINTS_HIT := 10
const POINTS_KILL := 60
const POINTS_HEADSHOT := 100
const POINTS_MELEE := 130
const POINTS_BOARD := 10
const REPAIR_POINTS_PER_ROUND := 100

const REGEN_DELAY := 4.0
const REGEN_PER_SECOND := 45.0
const BLEED_OUT := 35.0
const REVIVED_HP := 50.0
const BOX_ROLL := 2.5
const BOX_OFFER := 10.0
const MELEE_COOLDOWN := 0.7
## Shots from other peers can bunch up on the way here.
const FIRE_TOLERANCE := 0.06
## Seconds to put the gun down when starting to run, and to bring it back up after.
const LOWER_TIME := 0.2
## A peer only shoots with the gun all the way up. Its shots and its movement can arrive
## out of step, so the host lets one through until the gun is this far down.
const LOWERED_TOLERANCE := 0.5

var layout: MapLayout
## For the gun range: rounds never start, guns are free and ammo never runs out.
var is_practice := false
var phase := Phase.INTERMISSION
var round_number := 0
var time_left := FIRST_INTERMISSION
## Zombies of this round that have not died yet, spawned or not.
var zombies_left := 0
var players: Dictionary[int, PlayerState] = {}
## Boards per window id.
var windows: Array = []
var doors_open: Array = []
var box := {phase = Box.IDLE, owner = 0, weapon = &"", time = 0.0}
## Optional func(window_id) -> bool: true while a zombie is climbing through.
var is_obstructed := Callable()
## Separate from the map's generator, so runs differ while the map stays fixed.
var rng := RandomNumberGenerator.new()


func _init(map: MapLayout) -> void:
	layout = map
	windows.resize(layout.windows.size())
	windows.fill(MAX_BOARDS)
	doors_open.resize(layout.doors.size())
	doors_open.fill(false)


# --- Difficulty curve ---

static func zombies_in_round(number: int, player_count: int) -> int:
	var solo := 5.0 + 2.0 * number + 0.12 * number * number
	return roundi(solo * (1.0 + 0.6 * (player_count - 1)))


static func zombie_hp(number: int) -> float:
	if number <= 10:
		return 70.0 + 55.0 * number
	return 620.0 * pow(1.09, number - 10)


## roll is 0 to 1, so each round mixes slower and faster zombies.
static func zombie_speed(number: int, roll: float) -> float:
	var pace := clampf((number - 1) / 9.0, 0.0, 1.0)
	return lerpf(lerpf(1.0, 2.6, pace), lerpf(1.7, 4.7, pace), roll)


static func spawn_interval(number: int) -> float:
	return maxf(2.2 * pow(0.92, number - 1), 0.35)


func max_alive() -> int:
	return MAX_ALIVE + MAX_ALIVE_PER_EXTRA_PLAYER * (players.size() - 1)


# --- Queries ---

func is_over() -> bool:
	return phase == Phase.OVER


func can_act(id: int) -> bool:
	return players.has(id) and players[id].is_up() and not is_over()


func zombie_damage() -> float:
	return 40.0


## Where a target is, on the floor. Null when there is no such target.
func target_point(kind: StringName, target: int) -> Variant:
	match kind:
		&"window":
			if _valid(target, layout.windows):
				return MapLayout.edge_center(layout.windows[target].edge)
		&"door":
			if _valid(target, layout.doors):
				return MapLayout.edge_center(layout.doors[target].edge)
		&"station":
			if _valid(target, layout.stations):
				return MapLayout.cell_center(layout.stations[target].cell)
		&"player":
			if players.has(target):
				return players[target].position
	return null


## What a station costs this player right now, and why they cannot have it.
## Returns {price, refusal}; refusal is empty when only points matter.
func quote(id: int, station_id: int) -> Dictionary:
	var player := players[id]
	var station := layout.stations[station_id]
	var price := Shop.station_price(station)
	if is_practice:
		return {price = 0, refusal = ""}
	match station.kind:
		&"weapon":
			var owned := player.weapon_slot(station.item)
			if owned != -1:
				var full := _is_full(player.weapons[owned])
				return {price = price / 2, refusal = "Ammo is full" if full else ""}
		&"perk":
			if player.perks.has(station.item):
				return {price = price, refusal = "Already drunk"}
		&"ammo":
			if _is_full(player.weapon()):
				return {price = price, refusal = "Ammo is full"}
		&"box":
			if box.phase == Box.OFFERING and box.owner == id:
				return {price = 0, refusal = ""}
			if box.phase != Box.IDLE:
				return {price = price, refusal = "The coffin is busy"}
	return {price = price, refusal = ""}


# --- Host rules: players and time ---

func add_player(id: int, player_name: String) -> void:
	var player := PlayerState.new()
	player.name = player_name
	player.position = MapLayout.cell_center(layout.spawn_cell)
	players[id] = player


func remove_player(id: int) -> void:
	if players.erase(id):
		player_left.emit(id)
		_check_over()


func tick(delta: float) -> void:
	if is_over():
		return
	_tick_box(delta)
	for id: int in players.keys():
		_tick_player(id, players[id], delta)
		if is_over():
			return
	if phase == Phase.INTERMISSION and not is_practice:
		time_left -= delta
		if time_left <= 0.0:
			_start_round()


## Lets a non-host copy animate timers between updates from the host.
func predict(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	for player: PlayerState in players.values():
		player.cooldown = maxf(player.cooldown - delta, -FIRE_TOLERANCE)
		_move_gun(player, delta)
		if player.life == PlayerState.Life.DOWNED:
			player.bleed_out = maxf(player.bleed_out - delta, 0.0)
		if not player.action.is_empty():
			player.action.progress = minf(player.action.progress + delta, player.action.duration)


func _start_round() -> void:
	phase = Phase.ROUND
	round_number += 1
	zombies_left = zombies_in_round(round_number, players.size())
	for id in players:
		var player := players[id]
		player.repair_points = 0
		if player.life == PlayerState.Life.OUT:
			player.life = PlayerState.Life.UP
			player.hp = player.max_hp()
			player.weapons = [Shop.new_weapon(Shop.START_WEAPON)]
			player.slot = 0
			player_returned.emit(id)
			player_changed.emit(id)
	round_changed.emit()


func zombie_died() -> void:
	if phase != Phase.ROUND:
		return
	zombies_left -= 1
	if zombies_left <= 0:
		zombies_left = 0
		phase = Phase.INTERMISSION
		time_left = INTERMISSION
	round_changed.emit()


func _tick_player(id: int, player: PlayerState, delta: float) -> void:
	player.cooldown = maxf(player.cooldown - delta, -FIRE_TOLERANCE)
	_move_gun(player, delta)
	if player.life == PlayerState.Life.DOWNED:
		if not _is_being_revived(id):
			player.bleed_out -= delta
			if player.bleed_out <= 0.0:
				player.life = PlayerState.Life.OUT
				player_changed.emit(id)
		return
	if not player.is_up():
		return
	player.since_hurt += delta
	if player.hp < player.max_hp() and player.since_hurt >= REGEN_DELAY:
		player.hp = minf(player.hp + REGEN_PER_SECOND * delta, player.max_hp())
		player_changed.emit(id)
	if player.action.is_empty():
		return
	if not _can_continue(id, player.action.kind, player.action.id):
		cancel_action(id)
		return
	player.action.progress += delta
	if player.action.progress >= player.action.duration:
		var done := player.action
		player.action = {}
		_finish_action(id, done.kind, done.id)
		player_changed.emit(id)


static func _move_gun(player: PlayerState, delta: float) -> void:
	player.lowered = move_toward(player.lowered, 1.0 if player.is_running else 0.0, delta / LOWER_TIME)


func _is_being_revived(id: int) -> bool:
	for player: PlayerState in players.values():
		if player.action.get("kind") == &"revive" and player.action.id == id:
			return true
	return false


func damage_player(id: int, amount: float) -> void:
	if not can_act(id):
		return
	var player := players[id]
	player.hp = maxf(player.hp - amount, 0.0)
	player.since_hurt = 0.0
	if player.hp <= 0.0:
		player.life = PlayerState.Life.DOWNED
		player.bleed_out = BLEED_OUT
		player.downs += 1
		player.action = {}
	player_changed.emit(id)
	_check_over()


## The run ends as soon as nobody is left standing. Alone, that is one knockdown.
func _check_over() -> void:
	if is_over():
		return
	for player: PlayerState in players.values():
		if player.is_up():
			return
	phase = Phase.OVER
	round_changed.emit()


func _earn(id: int, amount: int) -> void:
	players[id].points += amount
	players[id].earned += amount


# --- Host rules: fighting ---

## Spends a round if one is ready. Nobody can shoot while running. Starts a reload when the magazine is empty.
func try_fire(id: int) -> bool:
	if not can_act(id):
		return false
	var player := players[id]
	var weapon := player.weapon()
	if player.cooldown > FIRE_TOLERANCE or player.lowered > LOWERED_TOLERANCE:
		return false
	if player.action.get("kind") == &"reload":
		return false
	if weapon.mag <= 0:
		start_reload(id)
		return false
	player.action = {}
	weapon.mag -= 1
	# Carrying the remainder over keeps the long-run rate exact despite the tolerance.
	player.cooldown += Shop.WEAPONS[weapon.id].interval
	player_changed.emit(id)
	return true


func try_melee(id: int) -> bool:
	if not can_act(id) or players[id].cooldown > FIRE_TOLERANCE:
		return false
	players[id].cooldown = MELEE_COOLDOWN
	players[id].action = {}
	player_changed.emit(id)
	return true


func melee_damage() -> float:
	return 150.0


func score_hit(id: int, killed: bool, headshot: bool, melee: bool) -> void:
	if not players.has(id):
		return
	if killed:
		players[id].kills += 1
		players[id].headshots += int(headshot)
		_earn(id, POINTS_MELEE if melee else POINTS_HEADSHOT if headshot else POINTS_KILL)
	else:
		_earn(id, POINTS_HIT)
	player_changed.emit(id)


func start_reload(id: int) -> void:
	if not can_act(id):
		return
	var player := players[id]
	var weapon := player.weapon()
	var stats: Dictionary = Shop.WEAPONS[weapon.id]
	if player.action.get("kind") == &"reload" or weapon.mag >= stats.mag:
		return
	if is_practice:
		weapon.reserve = stats.reserve
	if weapon.reserve <= 0:
		if weapon.mag <= 0:
			notice.emit(id, "Out of ammo")
		return
	player.action = {kind = &"reload", id = player.slot, progress = 0.0, duration = stats.reload / player.work_speed()}
	player_changed.emit(id)


func select_slot(id: int, slot: int) -> void:
	if can_act(id) and slot >= 0 and slot < players[id].weapons.size() and slot != players[id].slot:
		players[id].slot = slot
		players[id].action = {}
		players[id].cooldown = maxf(players[id].cooldown, 0.25)
		player_changed.emit(id)


# --- Host rules: windows, reviving and buying ---

## Zombies pull off one board at a time.
func tear_board(id: int) -> void:
	if windows[id] > 0:
		windows[id] -= 1
		window_changed.emit(id)


func start_action(id: int, kind: StringName, target: int) -> void:
	if not DURATION.has(kind) or not can_act(id) or not _can_continue(id, kind, target):
		return
	var player := players[id]
	player.action = {kind = kind, id = target, progress = 0.0, duration = DURATION[kind] / player.work_speed()}
	player_changed.emit(id)


## Letting go of the use key stops held actions, but not a reload.
func cancel_action(id: int) -> void:
	if players.has(id) and DURATION.has(players[id].action.get("kind")):
		players[id].action = {}
		player_changed.emit(id)


func _can_continue(id: int, kind: StringName, target: int) -> bool:
	match kind:
		&"reload":
			return true
		&"repair":
			return _in_reach(id, &"window", target) and windows[target] < MAX_BOARDS \
					and not (is_obstructed.is_valid() and is_obstructed.call(target))
		&"revive":
			return target != id and _in_reach(id, &"player", target) and players[target].life == PlayerState.Life.DOWNED
	return false


func _finish_action(id: int, kind: StringName, target: int) -> void:
	var player := players[id]
	match kind:
		&"reload":
			var weapon: Dictionary = player.weapons[target]
			var moved := mini(Shop.WEAPONS[weapon.id].mag - weapon.mag, weapon.reserve)
			weapon.mag += moved
			weapon.reserve -= moved
		&"repair":
			windows[target] += 1
			if player.repair_points < REPAIR_POINTS_PER_ROUND:
				player.repair_points += POINTS_BOARD
				_earn(id, POINTS_BOARD)
			window_changed.emit(target)
			# Holding the key keeps nailing boards on.
			if windows[target] < MAX_BOARDS:
				start_action(id, &"repair", target)
		&"revive":
			var friend := players[target]
			friend.life = PlayerState.Life.UP
			friend.hp = REVIVED_HP
			friend.since_hurt = 0.0
			player_changed.emit(target)


func buy_door(id: int, door: int) -> void:
	if not can_act(id) or not _in_reach(id, &"door", door) or doors_open[door]:
		return
	if _pay(id, layout.doors[door].cost):
		doors_open[door] = true
		door_opened.emit(door)


func use_station(id: int, station_id: int) -> void:
	if not can_act(id) or not _in_reach(id, &"station", station_id):
		return
	var offer := quote(id, station_id)
	if offer.refusal != "":
		notice.emit(id, offer.refusal)
		return
	if not _pay(id, offer.price):
		return
	var player := players[id]
	var station := layout.stations[station_id]
	match station.kind:
		&"weapon":
			_give_weapon(player, station.item)
		&"perk":
			player.perks.append(station.item)
			player.hp = player.max_hp()
		&"ammo":
			_refill(player.weapon())
		&"box":
			if box.phase == Box.OFFERING:
				_give_weapon(player, box.weapon)
				box = {phase = Box.IDLE, owner = 0, weapon = &"", time = 0.0}
			else:
				box = {phase = Box.ROLLING, owner = id, weapon = &"", time = BOX_ROLL}
			box_changed.emit()
	player_changed.emit(id)


func _tick_box(delta: float) -> void:
	if box.phase == Box.IDLE:
		return
	box.time -= delta
	if box.time > 0.0:
		return
	if box.phase == Box.ROLLING and players.has(box.owner):
		var options := layout.coffin.filter(func(item: StringName) -> bool: return players[box.owner].weapon_slot(item) == -1)
		box.weapon = options[rng.randi_range(0, options.size() - 1)]
		box.phase = Box.OFFERING
		box.time = BOX_OFFER
	else:
		box = {phase = Box.IDLE, owner = 0, weapon = &"", time = 0.0}
	box_changed.emit()


func _pay(id: int, price: int) -> bool:
	if players[id].points < price:
		notice.emit(id, "Not enough points")
		return false
	players[id].points -= price
	player_changed.emit(id)
	return true


## Fills an empty second slot first, then replaces the weapon in hand.
func _give_weapon(player: PlayerState, item: StringName) -> void:
	player.action = {}
	var owned := player.weapon_slot(item)
	if owned != -1:
		_refill(player.weapons[owned])
		if is_practice:
			player.slot = owned
	elif player.weapons.size() < 2:
		player.weapons.append(Shop.new_weapon(item))
		player.slot = 1
	else:
		player.weapons[player.slot] = Shop.new_weapon(item)


func _refill(weapon: Dictionary) -> void:
	weapon.mag = Shop.WEAPONS[weapon.id].mag
	weapon.reserve = Shop.WEAPONS[weapon.id].reserve


func _is_full(weapon: Dictionary) -> bool:
	return weapon.mag >= Shop.WEAPONS[weapon.id].mag and weapon.reserve >= Shop.WEAPONS[weapon.id].reserve


func _valid(index: int, list: Array) -> bool:
	return index >= 0 and index < list.size()


## Targets come from other peers, so ids are checked as well as distance.
func _in_reach(id: int, kind: StringName, target: int) -> bool:
	var point: Variant = target_point(kind, target)
	if point == null:
		return false
	var here := players[id].position
	if Vector2(here.x - point.x, here.z - point.z).length() > REACH:
		return false
	var room := layout.room_at(layout.cell_at(here))
	match kind:
		&"window":
			return room == layout.windows[target].room
		&"station":
			return room == layout.stations[target].room
		&"door":
			return layout.doors[target].rooms.has(room)
		&"player":
			# Not through the floor.
			return absf(here.y - point.y) < MapLayout.STOREY / 2
	return true


# --- Copies held by other peers ---

func apply_round(new_phase: Phase, number: int, new_time_left: float, new_zombies_left: int) -> void:
	phase = new_phase
	round_number = number
	time_left = new_time_left
	zombies_left = new_zombies_left
	round_changed.emit()


func apply_player(id: int, data: Dictionary) -> void:
	if players.has(id):
		players[id].from_dict(data)
		player_changed.emit(id)


func apply_window(id: int, boards: int) -> void:
	windows[id] = boards
	window_changed.emit(id)


func apply_door(id: int) -> void:
	doors_open[id] = true
	door_opened.emit(id)


func apply_box(data: Dictionary) -> void:
	box = data
	box_changed.emit()
