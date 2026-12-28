class_name GunRange
extends MapBuilder
## A hand-made place to look at and shoot every gun. No rounds, no zombies, and
## nothing costs anything. It is not a generated map and has no seed.
##
## Guns stand in a row on turning displays. Past them are targets at set distances.

const ROOM := Rect2i(1, 1, 12, 32)
const STAND_ROW := 27
const SPAWN := Vector2i(6, 30)
const STAND_HEIGHT := 0.95
const DISPLAY_HEIGHT := 1.35
## Metres from the line on the floor.
const DISTANCES: Array[int] = [5, 10, 20, 30]
const WALL_HEIGHT := 4.5
const FLOOR := Color(0.46, 0.46, 0.45)
const WALL := Color(0.62, 0.61, 0.58)
const DARK := Color(0.2, 0.21, 0.23)
const TURN_SPEED := 0.5
## Seconds bullet marks stay, long enough to read a gun's spread.
const MARK_TIME := 12.0

var _displays: Array[Node3D] = []


static func plan() -> MapLayout:
	var layout := MapLayout.new()
	layout.title = "Gun range"
	layout.theme = &"range"
	layout.size = ROOM.size + Vector2i.ONE * 2
	layout.rooms = [ROOM]
	layout.kinds = [&"range"]
	layout.building_of = [MapLayout.OUTSIDE]
	layout.depths = [0]
	layout.spawn_cell = SPAWN
	layout.index_rooms()
	for cell in layout.indoor_cells():
		for dir in MapLayout.DIRS:
			if layout.room_at(cell + dir) == MapLayout.OUTSIDE:
				layout.edges[MapLayout.edge_between(cell, cell + dir)] = MapLayout.Edge.WALL
	var column := ROOM.position.x + (ROOM.size.x - Shop.WEAPONS.size()) / 2
	for id: StringName in Shop.WEAPONS:
		layout.stations.append({kind = &"weapon", item = id, cell = Vector2i(column, STAND_ROW), wall_dir = Vector2i.UP, room = 0})
		column += 1
	return layout


## Bright and plain, so that shapes and colours are easy to judge.
static func daylight() -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.5, 0.6, 0.7)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.87, 1.0)
	environment.ambient_light_energy = 0.55
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return environment


static func sun() -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, 32, 0)
	light.light_energy = 1.3
	light.light_color = Color(1.0, 0.96, 0.88)
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 60.0
	return light


func setup(state: GameState) -> void:
	_state = state
	_layout = state.layout
	add_child(ceiling)
	var world := WorldEnvironment.new()
	world.environment = daylight()
	add_child(world)
	add_child(sun())
	var size := Vector3(ROOM.size.x, 0, ROOM.size.y) * MapLayout.CELL
	var middle := Vector3(ROOM.position.x, 0, ROOM.position.y) * MapLayout.CELL + size / 2
	Shapes.solid(self, size + Vector3.UP * 0.2, middle + Vector3.DOWN * 0.1, FLOOR)
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(THICK, WALL_HEIGHT, size.z), middle + Vector3.RIGHT * side * size.x / 2)
		_wall(Vector3(size.x, WALL_HEIGHT, THICK), middle + Vector3.BACK * side * size.z / 2)
	for i in _layout.stations.size():
		_build_stand(i)
	var line := (STAND_ROW - 1) * MapLayout.CELL
	Shapes.box(self, Vector3(size.x - 0.4, 0.01, 0.1), Vector3(middle.x, 0.005, line), Color(0.9, 0.75, 0.1))
	for i in DISTANCES.size():
		_build_targets(middle.x, line, DISTANCES[i], i)


func _process(delta: float) -> void:
	for display in _displays:
		display.rotation.y += delta * TURN_SPEED


func _wall(size: Vector3, at: Vector3) -> void:
	Shapes.solid(self, size, at + Vector3.UP * WALL_HEIGHT / 2, WALL)
	Shapes.box(self, size + Vector3(0.03, 0.9 - WALL_HEIGHT, 0.03), at + Vector3.UP * 0.45, DARK)


func _build_stand(id: int) -> void:
	var station := _layout.stations[id]
	var node := Node3D.new()
	node.position = MapLayout.cell_center(station.cell)
	add_child(node)
	Shapes.solid(node, Vector3(0.42, STAND_HEIGHT, 0.42), Vector3.UP * STAND_HEIGHT / 2, DARK)
	Shapes.box(node, Vector3(0.48, 0.03, 0.48), Vector3.UP * STAND_HEIGHT, WALL)
	var turner := Node3D.new()
	turner.position.y = DISPLAY_HEIGHT
	turner.rotation.y = PI / 2
	turner.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.add_child(turner)
	_displays.append(turner)
	var gun := GunModel.create(station.item)
	gun.position = -gun.bounds().get_center()
	turner.add_child(gun)
	var stats: Dictionary = Shop.WEAPONS[station.item]
	Shapes.label(node, stats.title, Vector3(0, 1.95, 0), 34).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	var damage := "%d x %d" % [stats.damage, stats.pellets] if stats.pellets > 1 else "%d" % stats.damage
	var facts := "%s\n%d rounds\n%d a minute" % [damage + " damage", stats.mag, roundi(60.0 / stats.interval)]
	Shapes.label(node, facts, Vector3(0, 0.6, 0.23), 18)
	Shapes.body(node, Vector3(0.9, 2.0, 0.9), Vector3.UP, Layers.INTERACT).set_meta(&"use", [&"station", id])


## Zombie-sized figures and a round target at each distance. Each row stands
## clear of the ones in front.
func _build_targets(middle: float, line: float, distance: int, row: int) -> void:
	var z := line - distance
	var shift := row * 1.3 - 2.0
	for x: float in [-4.6, 3.4]:
		_build_figure(Vector3(middle + x + shift, 0, z))
	var post := Vector3(middle - 0.6 + shift, 0, z)
	Shapes.box(self, Vector3(0.08, 1.2, 0.08), post + Vector3(0, 0.6, -0.08), DARK)
	Shapes.body(self, Vector3(1.0, 1.0, 0.06), post + Vector3(0, 1.5, 0), Layers.WORLD)
	for ring in 5:
		var disc := Shapes.cylinder(self, 0.5 - ring * 0.1, 0.05 + ring * 0.004, post + Vector3(0, 1.5, 0),
				Color(0.75, 0.12, 0.08) if ring % 2 == 0 else Color(0.93, 0.91, 0.85))
		disc.rotation.x = PI / 2
	for side: float in [-1.0, 1.0]:
		var sign_label := Shapes.label(self, "%d m" % distance, Vector3(middle + side * (ROOM.size.x * MapLayout.CELL / 2 - 0.14), 2.2, z), 160)
		sign_label.rotation.y = -side * PI / 2


func _build_figure(at: Vector3) -> void:
	var wood := Color(0.72, 0.6, 0.42)
	Shapes.solid(self, Vector3(0.5, 0.72, 0.06), at + Vector3.UP * 1.02, wood)
	Shapes.solid(self, Vector3(0.28, 0.3, 0.06), at + Vector3.UP * 1.53, Color(0.75, 0.25, 0.15))
	Shapes.solid(self, Vector3(0.4, 0.66, 0.06), at + Vector3.UP * 0.33, wood.darkened(0.2))
