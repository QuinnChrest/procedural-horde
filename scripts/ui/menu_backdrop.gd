class_name MenuBackdrop
extends Node3D
## The real map of the day behind the menu, with zombies wandering its yard. Only for
## show: it has no players or rules, and is freed before a run builds a map of its own.

const WALKERS := 6
## Metres between two zombies before one of them turns away.
const ROOM_TO_PASS := 1.1
## Seconds for the camera to move when the menu turns a page.
const GLIDE := 1.6
const GROAN_LEVEL := -13.0
## Metres the camera drifts to either side, and how far it stays from any building.
const SWAY := 0.9
const CLEARANCE := 1.2

var layout: MapLayout
var camera := Camera3D.new()
var walkers: Array[Figure] = []
## Its own, so the menu can never change what happens in a run.
var _rng := RandomNumberGenerator.new()
var _nav: NavGrid
var _yard: Array[Vector2i] = []
## For each walker, the cells it still has to pass.
var _paths: Array[Array] = []
var _paces: Array[float] = []
var _voice := AudioStreamPlayer3D.new()
var _until_groan := 2.5
var _time := 0.0
## How far the camera has moved in, from 0 on the title screen to 1 on other pages.
var _near := 0.0
var _glide: Tween
## Metres the camera stands to one side, to see past the buildings beside the yard.
var _aside := 0.0


static func create(map: MapLayout) -> MenuBackdrop:
	var backdrop := MenuBackdrop.new()
	backdrop.layout = map
	return backdrop


func _ready() -> void:
	# Everything here moves once a frame, not once a physics tick.
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	Outfits.prepare()
	var builder := MapBuilder.new()
	add_child(builder)
	builder.setup(GameState.new(layout))
	for label: Node in builder.find_children("*", "Label3D", true, false):
		if label.is_in_group(MapBuilder.PRICES):
			(label as Label3D).hide()
	_nav = NavGrid.new(layout)
	var blocked := layout.blocked_cells()
	for part in layout.parts(0):
		for i in part.get_area():
			var cell := part.position + Vector2i(i % part.size.x, i / part.size.x)
			if not blocked.has(cell):
				_yard.append(cell)
	for i in WALKERS:
		_add_walker(i)
	_voice.max_distance = 60.0
	_voice.unit_size = 8.0
	_voice.volume_db = GROAN_LEVEL
	add_child(_voice)
	camera.fov = 52.0
	add_child(camera)
	camera.make_current()
	_step_aside()
	_place_camera()


## Moves the camera closer for the pages behind the title screen, and back again.
func go_near(is_near: bool) -> void:
	if _glide != null:
		_glide.kill()
	_glide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_glide.tween_property(self, ^"_near", 1.0 if is_near else 0.0, GLIDE)


func _process(delta: float) -> void:
	_time += delta
	for i in walkers.size():
		_walk(i, delta)
	_place_camera()
	_until_groan -= delta
	if _until_groan <= 0.0 and not walkers.is_empty():
		_until_groan = _rng.randf_range(4.0, 9.0)
		var takes := MatchSounds.files(&"groan")
		_voice.stream = load(takes[_rng.randi_range(0, takes.size() - 1)])
		_voice.position = walkers[_rng.randi_range(0, walkers.size() - 1)].position + Vector3.UP * 1.5
		_voice.play()


func _exit_tree() -> void:
	_voice.stop()


func _place_camera() -> void:
	var middle := MapLayout.rect_center(layout.rooms[0])
	var from := _camera_spot(_near, sin(_time * 0.11) * SWAY)
	from.y += sin(_time * 0.17) * 0.12
	camera.look_at_from_position(from, middle + Vector3.UP * 1.7)
	# Keeps the yard to the right of the menu.
	camera.rotate_y(deg_to_rad(lerpf(13.0, 17.0, _near)))


## Outside the front fence, looking over it.
func _camera_spot(near: float, sway: float) -> Vector3:
	var yard := layout.rooms[0]
	var ahead := Vector3(layout.front.x, 0, layout.front.y)
	var side := Vector3(ahead.z, 0, -ahead.x)
	var reach := Vector3(yard.size.x, 0, yard.size.y) * MapLayout.CELL / 2
	var depth := absf(reach.dot(ahead))
	var middle := MapLayout.rect_center(yard)
	return middle + ahead * (depth + lerpf(4.2, 2.6, near)) + side * (_aside + sway + lerpf(-1.5, 1.0, near)) + Vector3.UP * lerpf(3.1, 2.5, near)


## Moves no further than it must for a clear view of the yard.
func _step_aside() -> void:
	for step in 24:
		_aside = ceilf(step / 2.0) * 0.75 * (1.0 if step % 2 == 0 else -1.0)
		if has_clear_view():
			return
	_aside = 0.0


## True when no building stands around the camera, or between it and the yard, wherever
## it drifts.
func has_clear_view() -> bool:
	var middle := MapLayout.rect_center(layout.rooms[0])
	for near: float in [0.0, 0.5, 1.0]:
		for sway: float in [-SWAY, SWAY]:
			var from := _camera_spot(near, sway)
			from.y = 0.0
			for i in 8:
				if _is_built(from + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8) * CLEARANCE):
					return false
			for i in 8:
				var at := from.lerp(middle, i / 8.0)
				if layout.room_at(MapLayout.world_to_cell(at)) == 0:
					break
				if _is_built(at):
					return false
	return true


func _is_built(at: Vector3) -> bool:
	return layout.building_at(MapLayout.world_to_cell(at)) != MapLayout.OUTSIDE


func _add_walker(i: int) -> void:
	var figure := Figure.create(Outfits.zombie(i), Zombie.SIZE, Arms.LEFT if i == 4 else -1)
	add_child(figure)
	var cell := _yard[_rng.randi_range(0, _yard.size() - 1)]
	for attempt in 20:
		if _is_free(MapLayout.cell_center(cell), i):
			break
		cell = _yard[_rng.randi_range(0, _yard.size() - 1)]
	figure.position = MapLayout.cell_center(cell)
	figure.rotation.y = _rng.randf() * TAU
	walkers.append(figure)
	_paths.append([])
	_paces.append(GameState.zombie_speed(1, _rng.randf()) * 0.75)


func _walk(i: int, delta: float) -> void:
	var figure := walkers[i]
	if _paths[i].is_empty():
		_paths[i] = _path_from(figure.position)
	if not _paths[i].is_empty():
		var goal := MapLayout.cell_center(_paths[i][0])
		var way := goal - figure.position
		if way.length() < 0.1:
			_paths[i].pop_front()
		else:
			figure.rotation.y = rotate_toward(figure.rotation.y, atan2(-way.x, -way.z), delta * 2.5)
			var next := figure.position.move_toward(goal, _paces[i] * delta)
			# Turns on the spot first, so that it never slides sideways.
			if (-figure.basis.z).dot(way.normalized()) > 0.8:
				if _is_free(next, i) or not _is_free(figure.position, i) and _is_leaving(figure.position, next, i):
					figure.position = next
				else:
					_paths[i] = []
	figure.shamble(delta, i, 0.0)


func _path_from(from: Vector3) -> Array:
	var goal := _yard[_rng.randi_range(0, _yard.size() - 1)]
	var path := _nav.find_path(MapLayout.world_to_cell(from), goal)
	# Stay where the camera can see them.
	return path.slice(1) if path.all(func(cell: Vector2i) -> bool: return cell in _yard) else []


func _is_free(at: Vector3, besides: int) -> bool:
	for i in walkers.size():
		if i != besides and walkers[i].position.distance_to(at) < ROOM_TO_PASS:
			return false
	return true


## True when a step takes it further from whichever other zombie is closest.
func _is_leaving(from: Vector3, to: Vector3, besides: int) -> bool:
	var closest := INF
	var gains := false
	for i in walkers.size():
		var gap := walkers[i].position.distance_to(from)
		if i != besides and gap < closest:
			closest = gap
			gains = walkers[i].position.distance_to(to) > gap
	return gains
