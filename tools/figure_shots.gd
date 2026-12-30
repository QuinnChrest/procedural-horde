extends Node
## Dev tool: renders the characters to res://screenshots/: every zombie outfit from all
## sides, how they walk, and each gun in a teammate's hands and in your own.
## Run: godot --audio-driver Dummy --path . res://tools/figure_shots.tscn
## Add -- and any of zombies, players, hands, running, game, range or split to render only those.

var _stage: Node3D
var _camera: Camera3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	var parts := {"zombies": _zombies, "players": _players, "hands": _own_hands, "running": _own_running, "game": _in_game, "range": _range, "split": _split}
	var wanted := OS.get_cmdline_user_args()
	for part: String in parts:
		if wanted.is_empty() or part in wanted:
			await parts[part].call()
	get_tree().quit()


func _set_stage(size: float) -> void:
	_stage = Node3D.new()
	add_child(_stage)
	var world := WorldEnvironment.new()
	world.environment = GunRange.daylight()
	_stage.add_child(world)
	_stage.add_child(GunRange.sun())
	Shapes.box(_stage, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color(0.42, 0.44, 0.45))
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = size
	_stage.add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 1.5, 9), Vector3(0, 0.9, 0))


func _zombies() -> void:
	_set_stage(2.4)
	var count := Outfits.ZOMBIES.size()
	var figures: Array[Figure] = []
	for i in count:
		var figure := Figure.create(Outfits.zombie(i), Zombie.SIZE)
		figure.position.x = (i - (count - 1) / 2.0) * 0.68
		_stage.add_child(figure)
		figures.append(figure)
	for view: Array in [["front", PI], ["angle", PI - 0.7], ["side", PI / 2], ["back", 0.3]]:
		for i in count:
			figures[i].rotation.y = view[1]
			figures[i].shamble(0.0, i, 0.0)
		await _shoot("figures_%s" % view[0])
	# The same zombie through one stride, then clawing.
	for i in count:
		figures[i].rotation.y = PI / 2
		figures[i]._pace = Vector3(0, 0, -1.6)
		figures[i]._stride = i / float(count)
		figures[i].shamble(0.0, 1, 0.0)
	await _shoot("figures_stride")
	for i in count:
		figures[i]._pace = Vector3(0, 0, -4.5)
		figures[i].shamble(0.0, 3, 1.0)
	await _shoot("figures_run")
	# Each walk through half a stride and more, slow and then fast.
	for walk: Array in [[0, "shambler"], [1, "walker"], [2, "dragger"], [3, "lurcher"], [4, "staggerer"]]:
		for view: Array in [["side", PI / 2, 1.35], ["front", PI, 1.35], ["fast", PI / 2, 3.65]]:
			for i in count:
				figures[i].rotation.y = view[1]
				figures[i]._pace = Vector3(0, 0, -view[2])
				figures[i]._stride = i / float(count)
				figures[i].shamble(0.0, walk[0], 0.0)
			await _shoot("figures_%s_%s" % [walk[1], view[0]], 0.05)
	# One arm short, walking and then clawing with the one that is left.
	var maimed: Array[Figure] = []
	for i in count:
		figures[i].visible = false
		var figure := Figure.create(Outfits.zombie(i), Zombie.SIZE, i % 2)
		figure.position = figures[i].position
		_stage.add_child(figure)
		maimed.append(figure)
	for view: Array in [["front", PI - 0.3, -1.0], ["swing", PI - 0.7, Zombie.WINDUP]]:
		for i in count:
			maimed[i].rotation.y = view[1]
			maimed[i]._pace = Vector3(0, 0, -1.35)
			maimed[i]._stride = i / float(count)
			maimed[i].shamble(0.0, i, 1.0 if view[2] > 0.0 else 0.0, view[2], i % 2)
		await _shoot("figures_one_arm_%s" % view[0])
	for i in count:
		maimed[i].free()
		figures[i].visible = true
	# One swing, from the side and from the front as its victim sees it.
	var moments: Array[float] = [0.0, 0.12, 0.2, 0.3, 0.35, 0.48]
	for view: Array in [["side", PI / 2], ["front", PI - 0.25]]:
		for i in count:
			figures[i].rotation.y = view[1]
			figures[i]._pace = Vector3.ZERO
			figures[i].shamble(0.0, 1, 1.0, moments[i], Arms.RIGHT)
		await _shoot("figures_swing_%s" % view[0])
	# Out of the ground, then over a sill, each from the side and from the front.
	var soil := Shapes.material(Color(0.24, 0.17, 0.11))
	for figure in figures:
		_stage.add_child(Burrow.create(figure.position, soil, 0.1))
	for view: Array in [["side", PI / 2], ["front", PI - 0.4]]:
		for i in count:
			figures[i].rotation.y = view[1]
			figures[i]._pace = Vector3.ZERO
			figures[i].shamble(0.0, i, 0.0)
			figures[i].rise([0.12, 0.3, 0.45, 0.6, 0.75, 0.9][i])
		await _shoot("figures_rise_%s" % view[0], 0.3)
	for child in _stage.get_children():
		if child is Burrow:
			child.free()
	for view: Array in [["side", PI / 2, 0.68], ["front", PI - 0.6, 0.68]]:
		var sills: Array[Node] = []
		for i in count:
			var along: float = [-0.4, -0.25, -0.1, 0.05, 0.2, 0.36][i]
			figures[i].position.x = (i - (count - 1) / 2.0) * 1.35
			figures[i].rotation.y = view[1]
			figures[i]._pace = Vector3(0, 0, -1.0)
			figures[i].shamble(0.0, i, 0.0)
			figures[i].climb(along, 0, 1.0)
			var sill := Shapes.box(_stage, Vector3(1.0, 0.6, 0.2), Vector3.ZERO, Color(0.6, 0.55, 0.45))
			sill.transform = figures[i].transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, along))
			sills.append(sill)
		_camera.size = 4.7
		await _shoot("figures_climb_%s" % view[0])
		for sill in sills:
			sill.free()
	_stage.free()


## Heads shot open: the moment it happens, and from every side.
func _split() -> void:
	_set_stage(1.7)
	var figures: Array[Figure] = []
	for i in Outfits.ZOMBIES.size():
		var figure := Figure.create(Outfits.zombie(i), Zombie.SIZE)
		figure.position.x = (i - 2.5) * 0.52
		figure.rotation.y = PI
		_stage.add_child(figure)
		figure.shamble(0.0, i, 0.0)
		figures.append(figure)
	await _shoot("split_before")
	for figure in figures:
		figure.split_head()
	await _shoot("split_burst", 0.1)
	for view: Array in [["front", PI], ["angle", PI - 0.7], ["back", 0.3]]:
		for figure in figures:
			figure.rotation.y = view[1]
		await _shoot("split_%s" % view[0], 0.8)
	_stage.free()


func _players() -> void:
	_set_stage(2.4)
	var row: Array[Figure] = []
	for i in 4:
		var figure := Figure.create(Outfits.player(i))
		figure.position.x = i * 1.05 - 1.55
		_stage.add_child(figure)
		row.append(figure)
	var names := Shop.WEAPONS.keys()
	for page in names.size() / 4:
		var guns: Array[GunModel] = []
		for i in 4:
			var gun := GunModel.create(names[page * 4 + i])
			gun.place(Figure.gun_rest(gun.handling, 0.0), Vector3.ZERO)
			row[i].add_child(gun)
			guns.append(gun)
		for view: Array in [["front", PI - 0.4], ["left", -PI / 2 ], ["right", PI / 2]]:
			for i in 4:
				row[i].rotation.y = view[1]
				row[i]._pace = Vector3(0, 0, -2.0) if view[0] == "right" else Vector3.ZERO
				row[i]._stride = i * 0.25
				row[i].aim(0.0, guns[i], 0.0)
			await _shoot("players_%s_%d" % [view[0], page + 1])
		for view: Array in [["front", PI - 0.4], ["left", -PI / 2]]:
			for i in 4:
				row[i].rotation.y = view[1]
				row[i]._pace = Vector3(0, 0, -6.0)
				guns[i].place(Figure.gun_rest(guns[i].handling, Figure.RUNNING_PITCH) + Vector3.DOWN * Figure.RUNNING_DROP, Vector3(Figure.RUNNING_PITCH, 0, 0))
				row[i].aim(0.0, guns[i], 0.0)
			await _shoot("players_running_%s_%d" % [view[0], page + 1])
		for i in 4:
			row[i]._pace = Vector3.ZERO
		for progress: float in [0.15, 0.4, 0.8]:
			for i in 4:
				row[i].rotation.y = PI - 0.6
				guns[i].reloading = progress
				guns[i].place(Figure.gun_rest(guns[i].handling, 0.0), Vector3.ZERO)
				row[i].aim(0.0, guns[i], 0.0)
			await _shoot("players_reload_%d_%d" % [roundi(progress * 100), page + 1])
		for gun in guns:
			gun.free()
	_stage.free()


func _own_hands() -> void:
	var game := GameMatch.new()
	game.setup({seed = 0, date = "2027-01-01", daily = false, practice = true, names = {1: "Tester"}})
	add_child(game)
	var player := game.local_player()
	var rules := game.state.players[1]
	player.teleport(player.global_position + Vector3(0, 0, -7.0))
	for id: StringName in Shop.WEAPONS:
		rules.weapons = [Shop.new_weapon(id)]
		rules.action = {}
		await _shoot("hands_%s" % id, 0.5)
		rules.weapon().mag = 0
		game.state.start_reload(1)
		for progress: float in [0.15, 0.4, 0.8]:
			rules.action.progress = maxf(rules.action.duration * progress - 0.25, 0.0)
			await _shoot("hands_reload_%d_%s" % [roundi(progress * 100), id], 0.25)
	game.free()


## Every gun put down to run, without leaving the spot.
func _own_running() -> void:
	var game := GameMatch.new()
	game.setup({seed = 0, date = "2027-01-01", daily = false, practice = true, names = {1: "Tester"}})
	add_child(game)
	var player := game.local_player()
	player.teleport(player.global_position + Vector3(0, 0, -7.0))
	player.set_physics_process(false)
	player.command.move = Vector2(0, -1)
	player.command.sprint = true
	for id: StringName in Shop.WEAPONS:
		game.state.players[1].weapons = [Shop.new_weapon(id)]
		await _shoot("running_%s" % id, 0.5)
	game.free()


## The mirror, and the zombies on show.
func _range() -> void:
	var game := GameMatch.new()
	game.setup({seed = 0, date = "2027-01-01", daily = false, practice = true, names = {1: "Tester"}})
	add_child(game)
	var player := game.local_player()
	var rules := game.state.players[1]
	var glass := (game.builder as GunRange).mirror.global_position
	for view: Array in [["pistol", Vector3(2.2, 0, 0)], ["rifle", Vector3(3.5, 0, 1.6)], ["shotgun", Vector3(1.2, 0, -0.5)]]:
		rules.weapons = [Shop.new_weapon(StringName(view[0]))]
		player.teleport(Vector3(glass.x, 0, glass.z) + view[1])
		player.command.look_along(glass - player.eye_position())
		await _shoot("range_mirror_%s" % view[0], 0.8)
	player.teleport(Vector3(13.0, 0, 45.5))
	player.command.look_along(Vector3(1, -0.1, 0))
	await _shoot("range_zombies", 0.6)
	player.teleport(Vector3(17.0, 0, 45.6))
	await _shoot("range_claws", 0.8)
	player.teleport(Vector3(9.5, 0, 43.0))
	player.command.look_along(Vector3(0, -0.15, 1))
	await _shoot("range_walkers", 0.8)
	game.free()


## In the light the game is really played in.
func _in_game() -> void:
	var game := GameMatch.new()
	# The second player never connects, so the first round waits for them.
	game.setup({seed = 3, date = "2027-01-01", daily = false, names = {1: "Tester", 2: "Friend"}})
	add_child(game)
	var player := game.local_player()
	var friend := game.players[2]
	# Not the middle of the yard, which may have something big in it.
	player.teleport(MapLayout.cell_center(game.layout.spawn_cell))
	player.command.look_along(Vector3(0, -0.08, -1))
	friend.teleport(player.global_position + Vector3(1.0, 0, -2.6))
	friend.command.set_from(Vector2.ZERO, 0.9, 0.0, false)
	game.state.players[2].weapons = [Shop.new_weapon(&"rifle")]
	for i in 6:
		var zombie := game.spawn_zombie(0)
		zombie.speed = 0.0
		zombie.place(player.global_position + Vector3(-1.9 + i * 0.75, 0, -3.2 - (i % 3) * 1.6))
		zombie.rotation.y = PI + (i - 2) * 0.12
	await _shoot("figures_yard")
	player._torch.visible = false
	await _shoot("figures_dark")
	player._torch.visible = true
	# A teammate's gun must not slip in their hands as they turn, look about and shoot.
	var slip := 0.0
	for i in 60:
		friend.command.set_from(Vector2.ZERO, 0.9 + sin(i * 0.2), sin(i * 0.13) * 0.6, false)
		if i % 15 == 0:
			friend.show_shot()
		await RenderingServer.frame_post_draw
		var grip := friend._gun.get_global_transform_interpolated() * friend._gun.hand_place(&"grip")
		slip = maxf(slip, grip.origin.distance_to(friend._model.arms.hands[Arms.RIGHT].get_global_transform_interpolated().origin))
	print("gun slips by %.4f m" % slip)
	await _shoot("figures_turning", 0.0)
	game.state.players[1].life = PlayerState.Life.OUT
	await _shoot("figures_spectating", 0.5)
	game.state.players[1].life = PlayerState.Life.UP
	game.state.players[2].life = PlayerState.Life.DOWNED
	player.command.look_along(friend.global_position - player.eye_position())
	await _shoot("figures_downed", 1.0)
	for id in game.zombies.keys():
		game._kill_zombie.rpc(id, id % 3 != 0)
	player.command.look_along(Vector3(0, -0.3, -1))
	await _shoot("figures_dead", 0.8)
	game.free()


func _shoot(shot_name: String, wait := 0.2) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/%s.png" % shot_name)
