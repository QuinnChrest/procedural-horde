extends Node
## Dev tool: renders reloads and melee strikes moment by moment, as one sheet for each gun
## in your own view (motion_own_*) and as others see it (motion_seen_*), to res://screenshots/.
## Run: godot --audio-driver Dummy --path . res://tools/motion_shots.tscn
## Add -- and names of guns for only those, dry or kept for only reloads of an empty or a
## part-full gun, strike for only strikes, or crouch for a figure crouching. Several copies can run at once.

const MOMENTS := 12
const COLUMNS := 4
const SIZE := Vector2i(480, 300)

var _view := SubViewport.new()


func _ready() -> void:
	get_window().unfocusable = true
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	_view.size = SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_view)
	var world := WorldEnvironment.new()
	world.environment = GunRange.daylight()
	_view.add_child(world)
	var stage := Node3D.new()
	_view.add_child(stage)
	stage.add_child(GunRange.sun())
	Shapes.box(stage, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color(0.42, 0.44, 0.45))
	var wanted := OS.get_cmdline_user_args()
	var ids := Shop.WEAPONS.keys().filter(func(id: StringName) -> bool: return wanted.has(String(id)))
	var kinds := ["dry", "kept", "strike"].filter(func(kind: String) -> bool: return wanted.has(kind))
	if wanted.has("crouch"):
		await _crouch()
	else:
		for id: StringName in ids if not ids.is_empty() else Shop.WEAPONS.keys():
			for kind: String in kinds if not kinds.is_empty() else ["dry", "kept", "strike"]:
				await _own(id, kind)
				await _seen(id, kind)
	get_tree().quit()


func _pose(gun: GunModel, kind: String, moment: int) -> void:
	var share := (moment + 0.5) / MOMENTS
	if kind == "strike":
		# Most of them around the blow itself.
		gun.striking = [0.0, 0.03, 0.06, 0.08, 0.1, 0.12, 0.14, 0.17, 0.2, 0.28, 0.36, 0.45][moment]
	else:
		gun.is_dry = kind == "dry"
		gun.reloading = share


func _own(id: StringName, kind: String) -> void:
	var camera := Camera3D.new()
	camera.fov = ViewSettings.fov
	camera.near = 0.05
	camera.position.y = Player.EYE
	_view.add_child(camera)
	camera.make_current()
	var gun := GunModel.create(id, true)
	var arms := Arms.create(Outfits.player(0), true)
	camera.add_child(gun)
	camera.add_child(arms)
	gun.set_process(false)
	var frames: Array[Image] = []
	for moment in MOMENTS:
		_pose(gun, kind, moment)
		gun.place(Player.own_hold(id, 0.0), Player.own_turn(0.0))
		arms.hold(gun, gun.transform, Player.own_shoulders(gun), Player.own_elbows(gun))
		frames.append(await _frame())
	_save("motion_own_%s_%s" % [kind, id], frames)
	camera.free()


func _seen(id: StringName, kind: String) -> void:
	var camera := Camera3D.new()
	camera.fov = 34
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(-1.9, 1.6, -2.3), Vector3(0, 1.15, -0.15))
	camera.make_current()
	var figure := Figure.create(Outfits.player(1))
	_view.add_child(figure)
	var gun := GunModel.create(id)
	figure.add_child(gun)
	gun.set_process(false)
	var frames: Array[Image] = []
	for moment in MOMENTS:
		_pose(gun, kind, moment)
		gun.belt = Figure.BELT
		gun.place(Figure.gun_rest(gun.handling, 0.0), Vector3.ZERO)
		figure.aim(0.0, gun, 0.0)
		frames.append(await _frame())
	_save("motion_seen_%s_%s" % [kind, id], frames)
	camera.free()
	figure.free()


## Going down, then walking while down, from the side and from ahead.
func _crouch() -> void:
	var camera := Camera3D.new()
	camera.fov = 34
	_view.add_child(camera)
	camera.make_current()
	for id: StringName in [&"rifle", &"pistol"]:
		var figure := Figure.create(Outfits.player(1))
		_view.add_child(figure)
		var gun := GunModel.create(id)
		figure.add_child(gun)
		gun.set_process(false)
		var frames: Array[Image] = []
		for moment in MOMENTS:
			var low: float = [0.0, 0.33, 0.66, 1.0][moment] if moment < 4 else 1.0
			camera.look_at_from_position(Vector3(-3.4, 1.0, -0.4) if moment < 8 else Vector3(-1.6, 1.2, -3.0), Vector3(0, 0.85, 0))
			figure._pace = Vector3(0, 0, -Player.CROUCHED) if moment >= 4 else Vector3.ZERO
			figure._stride = (moment % 4) / 4.0
			gun.place(Figure.gun_rest(gun.handling, 0.0) + Vector3.DOWN * Figure.CROUCH_DROP * low, Vector3.ZERO)
			figure.aim(0.0, gun, 0.0, low)
			frames.append(await _frame())
		_save("motion_crouch_%s" % id, frames)
		figure.free()


func _frame() -> Image:
	await RenderingServer.frame_post_draw
	return _view.get_texture().get_image()


func _save(sheet_name: String, frames: Array[Image]) -> void:
	var sheet := Image.create_empty(SIZE.x * COLUMNS, SIZE.y * ceili(frames.size() / float(COLUMNS)), false, frames[0].get_format())
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, SIZE), Vector2i(i % COLUMNS, i / COLUMNS) * SIZE)
	sheet.save_png("res://screenshots/%s.png" % sheet_name)
