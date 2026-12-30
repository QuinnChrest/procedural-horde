extends Node
## Dev tool: pictures of rooms without the gun or the menus, six to a sheet, in
## res://screenshots/.
## Run: godot --audio-driver Dummy --path . res://tools/room_shots.tscn -- kitchen barn
## A kind of room is shown on six maps. A theme or plot is shown as every room of one map
## and views from outside; add a number to skip that many maps, as in "farm 3".

const SHEET := Vector2i(3, 2)
const SHOT := Vector2i(800, 450)

var _shots: Array[Image] = []
var _sheet := 0
var _camera := Camera3D.new()
var _map: MapBuilder


func _ready() -> void:
	get_window().unfocusable = true
	get_window().position = Vector2i(-8000, -8000)
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	_camera.fov = 80
	add_child(_camera)
	_camera.make_current()
	var skip := 0
	for word in OS.get_cmdline_user_args():
		if word.is_valid_int():
			skip = int(word)
	for word in OS.get_cmdline_user_args():
		if word.is_valid_int():
			continue
		_sheet = 0
		if StringName(word) in MapGenerator.THEMES + FarmPlan.PLOTS + HospitalPlan.PLOTS + StationPlan.PLOTS and word != "maze":
			await _shoot_map(word, skip)
		else:
			await _shoot_kind(word, skip)
		_save(word)
	get_tree().quit()


func _shoot_map(what: String, skip: int) -> void:
	var map_seed := -1
	var layout: MapLayout
	for n in skip + 1:
		map_seed += 1
		while true:
			layout = MapGenerator.generate(map_seed)
			if what in [layout.theme, layout.plot]:
				break
			map_seed += 1
	print("%s: seed %d, %s" % [what, map_seed, layout.plot])
	_build(layout)
	for room in layout.rooms.size():
		await _shoot_room(layout, room, what, 0)
	for room in layout.rooms.size():
		if layout.building_of[room] == MapLayout.OUTSIDE:
			await _shoot_room(layout, room, what, 1)
	var middle := Vector3(layout.size.x, 0, layout.size.y) * MapLayout.CELL / 2
	var ahead := Vector3(layout.front.x, 0, layout.front.y)
	var aside := Vector3(ahead.z, 0, -ahead.x)
	for view: Vector3 in [ahead * 24 + aside * 8 + Vector3.UP * 11, -ahead * 20 - aside * 16 + Vector3.UP * 12]:
		_camera.look_at_from_position(middle + view, middle)
		await _shoot(what)
	_map.ceiling.hide()
	_camera.look_at_from_position(middle + Vector3(0, 32, 8), middle)
	await _shoot(what)


func _shoot_kind(kind: String, skip: int) -> void:
	var map_seed := skip * 50
	var found := 0
	while found < SHEET.x * SHEET.y:
		var layout := MapGenerator.generate(map_seed)
		map_seed += 1
		var room := layout.kinds.find(StringName(kind))
		if room == -1:
			continue
		_build(layout)
		await _shoot_room(layout, room, kind, found)
		found += 1


func _build(layout: MapLayout) -> void:
	if _map != null:
		_map.free()
	_map = MapBuilder.new()
	add_child(_map)
	_map.setup(GameState.new(layout))


## From a free cell near a corner, looking across the room.
func _shoot_room(layout: MapLayout, room: int, sheet: String, from: int) -> void:
	var rect := layout.rooms[room]
	var blocked := layout.blocked_cells()
	var corners := [rect.position, rect.end - Vector2i.ONE, Vector2i(rect.end.x - 1, rect.position.y), Vector2i(rect.position.x, rect.end.y - 1)]
	var corner: Vector2i = corners[from % 4]
	var best := Vector2i.ZERO
	var nearest := 1000
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			var far := (cell - corner).length_squared()
			if far < nearest and not blocked.has(cell) and layout.room_at(cell) == room:
				nearest = far
				best = cell
	var at := MapLayout.cell_center(best) + Vector3.UP * 1.7
	_camera.look_at_from_position(at, MapLayout.rect_center(rect) + Vector3.UP * 0.8)
	await _shoot(sheet)


func _shoot(sheet: String) -> void:
	await get_tree().create_timer(0.12).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(SHOT.x, SHOT.y, Image.INTERPOLATE_LANCZOS)
	_shots.append(image)
	if _shots.size() == SHEET.x * SHEET.y:
		_save(sheet)


func _save(sheet: String) -> void:
	if _shots.is_empty():
		return
	var whole := Image.create_empty(SHOT.x * SHEET.x, SHOT.y * SHEET.y, false, _shots[0].get_format())
	for i in _shots.size():
		whole.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, SHOT), Vector2i(i % SHEET.x, i / SHEET.x) * SHOT)
	whole.save_png("res://screenshots/rooms_%s_%d.png" % [sheet, _sheet])
	_sheet += 1
	_shots.clear()
