class_name SquadCards
extends HBoxContainer
## The players in the lobby, each as the character they will be in the run, and an empty
## place for everyone who could still join.

const CARD := Vector2(205, 330)

var _shown := ""
## The figure and gun of each player, to keep them breathing.
var _people: Array[Array] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 12)


## names is in the order they joined, which decides who looks like what.
func show_players(names: Dictionary, me: int) -> void:
	var wanted := str(names, me)
	if wanted == _shown:
		return
	_shown = wanted
	_people.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var ids := names.keys()
	for place in Main.MAX_PLAYERS:
		if place < ids.size():
			_add_card(place, names[ids[place]], "Host" if ids[place] == 1 else "", ids[place] == me)
		else:
			_add_card(-1, "Open place", "", false)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		for person in _people:
			(person[0] as Figure).aim(delta, person[1], Figure.RUNNING_PITCH)


func _add_card(place: int, title: String, role: String, is_me: bool) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.6 if place >= 0 else 0.35)
	back.border_color = MenuStyle.BLOOD if is_me else Color(1, 1, 1, 0.2)
	back.border_width_bottom = 4
	back.set_content_margin_all(8)
	card.add_theme_stylebox_override(&"panel", back)
	add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	card.add_child(column)
	var portrait: Control = _portrait(place) if place >= 0 else Control.new()
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(portrait)
	var who := MenuStyle.label(column, title, 22, MenuStyle.BONE if place >= 0 else MenuStyle.DIM, place >= 0)
	who.clip_text = true
	var note := " / ".join(([role, "You" if is_me else ""] as Array).filter(func(text: String) -> bool: return text != ""))
	MenuStyle.label(column, note, 16, MenuStyle.DIM)
	for line: Label in [who, column.get_child(-1)]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## A small world of its own, so the map behind the menu never shows in it.
func _portrait(place: int) -> Control:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	frame.add_child(view)
	var stage := Node3D.new()
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.add_child(stage)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.7, 0.78, 0.95)
	environment.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = environment
	stage.add_child(world)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-35, 150, 0)
	lamp.light_color = Color(1.0, 0.86, 0.68)
	lamp.light_energy = 1.3
	stage.add_child(lamp)
	var figure := Figure.create(Outfits.player(place))
	figure.rotation.y = 0.35
	stage.add_child(figure)
	var gun := GunModel.create(Shop.START_WEAPON)
	figure.add_child(gun)
	gun.place(Figure.gun_rest(gun.handling, Figure.RUNNING_PITCH) + Vector3.DOWN * Figure.RUNNING_DROP, Vector3(Figure.RUNNING_PITCH, 0, 0))
	_people.append([figure, gun])
	var camera := Camera3D.new()
	camera.fov = 30.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.45, -2.5), Vector3(0, 1.2, 0))
	return frame
