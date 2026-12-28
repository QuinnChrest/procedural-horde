class_name Bot
extends RefCounted
## A simple automatic player for soak tests. It plays through the same requests a
## person does: shoots what it can see, backs away, buys guns and opens doors.

var _timer := 0


func think(player: Player, game: GameMatch) -> void:
	_timer += 1
	player.command.move = Vector2.ZERO
	player.command.sprint = false
	if not player.state().is_up():
		return
	var threat := _nearest_visible(player, game)
	if threat != null:
		var head := threat.global_position + Vector3.UP * (1.47 + threat._body.position.y)
		player.command.look_along(head - player.eye_position())
		game.pull_trigger(true)
		if player.global_position.distance_to(threat.global_position) < 1.8:
			game.swing()
	if player.state().weapon().mag == 0 and player.state().weapon().reserve == 0:
		game.request(&"slot", 1 - player.state().slot)
	var goal := _shopping(player, game)
	if threat != null and player.global_position.distance_to(threat.global_position) < 4.0:
		goal = _escape(player, game)
	_walk(player, game, goal)


func _nearest_visible(player: Player, game: GameMatch) -> Zombie:
	var best: Zombie = null
	for zombie: Zombie in game.zombies.values():
		var distance := player.global_position.distance_to(zombie.global_position)
		if best != null and distance > player.global_position.distance_to(best.global_position):
			continue
		var query := PhysicsRayQueryParameters3D.create(player.eye_position(), zombie.global_position + Vector3.UP * 1.5, Layers.WORLD)
		if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			best = zombie
	return best


## Heads for the best thing it can afford, and buys it on arrival.
func _shopping(player: Player, game: GameMatch) -> Vector3:
	var state := player.state()
	var here := MapLayout.world_to_cell(player.global_position)
	for id: int in game.players:
		if game.state.players[id].life == PlayerState.Life.DOWNED:
			var friend := game.players[id].global_position
			if player.global_position.distance_to(friend) < 2.0 and state.action.is_empty():
				game.request(&"revive", id)
			return friend
	for i in game.layout.stations.size():
		var station := game.layout.stations[i]
		var offer := game.state.quote(player.peer_id, i)
		var is_wanted: bool = station.kind == &"perk" or (station.kind == &"weapon" and state.weapon_slot(station.item) == -1
				and Shop.station_price(station) > Shop.WEAPONS[state.weapon().id].price) \
				or (station.kind != &"box" and offer.refusal == "" and state.weapon().reserve < 20 and station.item == state.weapon().id)
		var front: Vector2i = station.cell - station.wall_dir
		if is_wanted and offer.refusal == "" and state.points >= offer.price and not game.nav.find_path(here, front).is_empty():
			if here == front and _timer % 20 == 0:
				game.request(&"station", i)
			return MapLayout.cell_center(front)
	for i in game.layout.doors.size():
		var door := game.layout.doors[i]
		if game.state.doors_open[i] or state.points < door.cost + 300:
			continue
		for cell: Vector2i in door.cells:
			if not game.nav.find_path(here, cell).is_empty():
				if here == cell and _timer % 20 == 0:
					game.request(&"door", i)
				return MapLayout.cell_center(cell)
	return MapLayout.cell_center(game.layout.spawn_cell)


## The direction, out of sixteen, that ends up furthest from the horde.
func _escape(player: Player, game: GameMatch) -> Vector3:
	var best := player.global_position
	var best_score := -INF
	for i in 16:
		var to := player.global_position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16.0) * 2.5
		if not game.nav.is_clear(player.global_position, to, Player.RADIUS):
			continue
		var score := 0.0
		for zombie: Zombie in game.zombies.values():
			score -= 1.0 / maxf(to.distance_squared_to(zombie.global_position), 0.1)
		if score > best_score:
			best_score = score
			best = to
	return best


func _walk(player: Player, game: GameMatch, goal: Vector3) -> void:
	var from := player.global_position
	var next := goal
	if not game.nav.is_clear(from, goal, Player.RADIUS):
		var path := game.nav.find_path(MapLayout.world_to_cell(from), MapLayout.world_to_cell(goal))
		if path.is_empty():
			return
		var index := 0
		while index + 1 < path.size() and game.nav.is_clear(from, MapLayout.cell_center(path[index + 1]), Player.RADIUS):
			index += 1
		next = MapLayout.cell_center(path[index])
		if index + 1 < path.size() and from.distance_to(next) < 0.2:
			next = MapLayout.cell_center(path[index + 1])
	var offset := next - from
	offset.y = 0
	if offset.length() > 0.12:
		var local := Basis(Vector3.UP, player.command.yaw).inverse() * offset.normalized()
		player.command.move = Vector2(local.x, local.z)
