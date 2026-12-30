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
	Controls.apply_saved()
	_list = SettingsList.new()
	add_child_autofree(_list)


func after_each() -> void:
	DirAccess.remove_absolute(SETTINGS)
	Controls.apply_saved()
	ViewSettings.apply_saved()
	Crosshair.apply_saved()


func _press(event: InputEvent) -> void:
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var up := event.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()


func _press_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	_press(event)


func _press_button(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	_press(event)


func _open_binds() -> KeyBinds:
	_list.current_tab = 2
	return _list.find_children("*", "KeyBinds", true, false)[0]


func _is_bound(action: StringName, key: Key) -> bool:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	return event.is_action_pressed(action)


func test_every_action_is_listed_with_its_keys() -> void:
	assert_eq(Controls.TITLES.keys(), Controls.DEFAULTS.keys())
	var page := _open_binds()
	assert_eq(page._buttons[&"use"][0].text, "E")
	assert_eq(page._buttons[&"use"][1].text, "-")
	assert_eq(page._buttons[&"swap"][1].text, "Wheel down")
	assert_eq(Hud.hint(), "WASD move   Shift run   Ctrl crouch   Left click shoot   R reload   V melee   E use   1/2/Q weapons   F torch   Esc menu")


func test_a_new_key_works_at_once_and_is_kept() -> void:
	var page := _open_binds()
	page._buttons[&"use"][0].pressed.emit()
	assert_eq(page._buttons[&"use"][0].text, "...")
	_press_key(KEY_G)
	assert_eq(page._buttons[&"use"][0].text, "G")
	assert_true(_is_bound(&"use", KEY_G))
	assert_false(_is_bound(&"use", KEY_E))
	assert_eq(Controls.title(&"use"), "G")
	_press_key(KEY_H)
	assert_true(_is_bound(&"use", KEY_G), "only the first key counts")
	Controls.binds = Controls.DEFAULTS.duplicate(true)
	Controls.apply_saved()
	assert_true(_is_bound(&"use", KEY_G), "after a restart")


func test_a_key_only_ever_does_one_thing() -> void:
	var page := _open_binds()
	page._buttons[&"melee"][1].pressed.emit()
	_press_key(KEY_R)
	assert_true(_is_bound(&"melee", KEY_R))
	assert_true(_is_bound(&"melee", KEY_V), "the other slot is kept")
	assert_false(_is_bound(&"reload", KEY_R))
	assert_eq(page._buttons[&"reload"][0].text, "-")
	assert_string_contains(page._note.text, "Reload")
	assert_eq(Controls.title(&"reload"), "(no key)")


func test_escape_cancels_and_delete_clears() -> void:
	var page := _open_binds()
	page._buttons[&"reload"][0].pressed.emit()
	_press_key(KEY_ESCAPE)
	assert_eq(page._buttons[&"reload"][0].text, "R")
	assert_true(_is_bound(&"pause", KEY_ESCAPE))
	page._buttons[&"reload"][0].pressed.emit()
	_press_key(KEY_DELETE)
	assert_false(_is_bound(&"reload", KEY_R))
	page._buttons[&"reload"][0].pressed.emit()
	_list.hide()
	_press_key(KEY_T)
	assert_false(_is_bound(&"reload", KEY_T), "closing the settings cancels")


func test_the_wheel_cannot_be_held() -> void:
	var page := _open_binds()
	page._buttons[&"sprint"][0].pressed.emit()
	_press_button(MOUSE_BUTTON_WHEEL_UP)
	assert_eq(Controls.title(&"sprint"), "Shift")
	_press_button(MOUSE_BUTTON_XBUTTON1)
	assert_eq(Controls.title(&"sprint"), "Mouse 4", "still waiting for one that will do")
	page._buttons[&"melee"][0].pressed.emit()
	_press_button(MOUSE_BUTTON_WHEEL_UP)
	assert_eq(Controls.title(&"melee"), "Wheel up")


func test_controls_can_be_reset_and_bad_files_are_ignored() -> void:
	Controls.bind(&"use", 0, "key:%d" % KEY_G)
	Controls.reset()
	assert_eq(Controls.binds, Controls.DEFAULTS)
	for bad: Variant in ["key:71", ["key:71"], ["key:71", 5], ["junk", ""], ["key:x", ""], ["key:%d" % KEY_ESCAPE, ""]]:
		Settings.write(Controls.SECTION, "use", bad)
		Controls.apply_saved()
		assert_eq(Controls.binds[&"use"], Controls.DEFAULTS[&"use"], str(bad))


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


## The help on the hidden Controls tab once made it so tall that Leave was off the screen.
func test_the_pause_menu_fits_on_the_screen() -> void:
	var game := GameMatch.new()
	game.show_hud = false
	game.setup({seed = 3, date = "2027-01-01", daily = false, names = {1: "Tester"}})
	add_child(game)
	var panel := RunPanel.new()
	add_child(panel)
	for is_solo: bool in [true, false]:
		panel.open_pause(game, is_solo)
		panel.show_view(RunPanel.View.SETTINGS)
		for tab in panel._settings.get_tab_count():
			panel._settings.current_tab = tab
			await wait_process_frames(2)
			var column := panel._title.get_parent() as Control
			assert_lt(column.get_combined_minimum_size().y, float(ProjectSettings.get_setting("display/window/size/viewport_height")) - 40.0, "tab %d" % tab)
	panel.free()
	game.free()
