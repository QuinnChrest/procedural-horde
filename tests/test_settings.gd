extends GutTest
## The player's settings: saved, shown and followed.

const SETTINGS := "user://test_view_settings.cfg"

var _real_settings := ""
var _list: SettingsList


func before_all() -> void:
	_real_settings = Settings.path
	Settings.path = SETTINGS


func after_all() -> void:
	Settings.path = _real_settings


func before_each() -> void:
	DirAccess.remove_absolute(SETTINGS)
	ViewSettings.apply_saved()
	Crosshair.apply_saved()
	_list = SettingsList.new()
	add_child_autofree(_list)


func after_each() -> void:
	DirAccess.remove_absolute(SETTINGS)
	ViewSettings.apply_saved()
	Crosshair.apply_saved()


func test_choices_are_kept() -> void:
	_list._fov.value = 95
	_list._sensitivity.value = 1.5
	_list._invert_x.button_pressed = true
	_list._show_fps.button_pressed = true
	ViewSettings.fov = 70
	ViewSettings.sensitivity = 1.0
	ViewSettings.invert_x = false
	ViewSettings.show_fps = false
	ViewSettings.apply_saved()
	assert_eq(ViewSettings.fov, 95.0)
	assert_almost_eq(ViewSettings.sensitivity, 1.5, 0.001)
	assert_true(ViewSettings.invert_x)
	assert_false(ViewSettings.invert_y)
	assert_true(ViewSettings.show_fps)


func test_saved_values_are_kept_in_range() -> void:
	Settings.write(ViewSettings.SECTION, "fov", 500.0)
	Settings.write(ViewSettings.SECTION, "sensitivity", 0.0)
	ViewSettings.apply_saved()
	assert_eq(ViewSettings.fov, ViewSettings.MAX_FOV)
	assert_eq(ViewSettings.sensitivity, ViewSettings.MIN_SENSITIVITY)


func test_each_axis_inverts_alone() -> void:
	var motion := Vector2(100, 50)
	var normal := ViewSettings.turn(motion)
	# Right turns right and up looks up, as before there were settings.
	assert_almost_eq(normal, Vector2(-0.22, -0.11), Vector2.ONE * 0.0001)
	_list._invert_x.button_pressed = true
	assert_almost_eq(ViewSettings.turn(motion), normal * Vector2(-1, 1), Vector2.ONE * 0.0001)
	_list._invert_x.button_pressed = false
	_list._invert_y.button_pressed = true
	assert_almost_eq(ViewSettings.turn(motion), normal * Vector2(1, -1), Vector2.ONE * 0.0001)


func test_sensitivity_scales_turning() -> void:
	var normal := ViewSettings.turn(Vector2(100, 50))
	_list._sensitivity.value = 2.0
	assert_almost_eq(ViewSettings.turn(Vector2(100, 50)), normal * 2, Vector2.ONE * 0.0001)


func test_field_of_view_changes_during_a_paused_run() -> void:
	ViewSettings.fov = 90.0
	var game := GameMatch.new()
	game.show_hud = false
	game.setup({seed = 3, date = "2027-01-01", daily = false, names = {1: "Tester"}})
	add_child_autofree(game)
	var camera := game.local_player().camera
	assert_eq(camera.fov, 90.0)
	get_tree().paused = true
	_list._fov.value = 65
	get_tree().paused = false
	assert_eq(camera.fov, 65.0)


func test_fps_counter_follows_its_switch() -> void:
	var counter := FpsCounter.new()
	add_child_autofree(counter)
	assert_false(counter.visible)
	_list._show_fps.button_pressed = true
	await wait_process_frames(2)
	assert_true(counter.visible)
	assert_string_ends_with(counter._text.text, " FPS")


func test_reopened_list_shows_changes_made_elsewhere() -> void:
	_list.hide()
	ViewSettings.fov = 72.0
	ViewSettings.invert_y = true
	_list.show()
	assert_eq(_list._fov.value, 72.0)
	assert_true(_list._invert_y.button_pressed)


func test_very_wide_screens_keep_the_frame_in_the_middle() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(3200, 900)
	add_child_autofree(view)
	var frame := CenteredFrame.new(2000)
	view.add_child(frame)
	assert_eq(frame.get_rect(), Rect2(600, 0, 2000, 900))
	view.size = Vector2i(1600, 900)
	assert_eq(frame.get_rect(), Rect2(0, 0, 1600, 900))


func test_crosshair_choices_are_kept() -> void:
	# As when a player picks them: selecting in code sends no signal.
	_list._shape.item_selected.emit(Crosshair.Shape.CIRCLE)
	_list._color.color_changed.emit(Color.CYAN)
	_list._size.value = 14
	_list._thickness.value = 3
	_list._gap.value = 4
	_list._outline.button_pressed = false
	var chosen := Crosshair.style.duplicate()
	assert_eq(chosen, {shape = Crosshair.Shape.CIRCLE, color = Color.CYAN, size = 14.0, thickness = 3.0, gap = 4.0, outline = false})
	Crosshair.style = Crosshair.DEFAULTS.duplicate()
	Crosshair.apply_saved()
	assert_eq(Crosshair.style, chosen)


func test_saved_crosshair_is_kept_in_range() -> void:
	Settings.write(Crosshair.SECTION, "shape", 99)
	Settings.write(Crosshair.SECTION, "size", 5000.0)
	Settings.write(Crosshair.SECTION, "thickness", -1.0)
	Crosshair.apply_saved()
	assert_eq(Crosshair.style.shape, Crosshair.TITLES.size() - 1)
	assert_eq(Crosshair.style.size, Crosshair.MAX_SIZE)
	assert_eq(Crosshair.style.thickness, Crosshair.MIN_THICKNESS)


func test_sliders_that_do_nothing_are_greyed_out() -> void:
	assert_true(_list._gap.editable)
	_list._shape.item_selected.emit(Crosshair.Shape.DOT)
	assert_false(_list._gap.editable)
	assert_false(_list._thickness.editable)
	assert_true(_list._size.editable)


func test_hits_show_on_any_crosshair_colour() -> void:
	var crosshair := Crosshair.new()
	add_child_autofree(crosshair)
	for color: Color in [Color.WHITE, Color.GREEN, Color.RED, Color.ORANGE_RED, Color.MAGENTA]:
		Crosshair.style.color = color
		crosshair.is_hit = false
		assert_eq(crosshair.shown_color(), color)
		crosshair.is_hit = true
		var shown := crosshair.shown_color()
		assert_gt(absf(shown.r - color.r) + absf(shown.g - color.g) + absf(shown.b - color.b), 0.9, str(color))
