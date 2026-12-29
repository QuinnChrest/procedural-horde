class_name VolumeSlider
extends HBoxContainer
## Sets how loud the whole game is. Saves when the player changes it.

const SECTION := "audio"
const KEY := "volume"
const DEFAULT := 0.7

var _slider := HSlider.new()


## Applies the saved volume. A limiter keeps crowded moments from distorting.
static func apply_saved() -> void:
	AudioServer.set_bus_volume_linear(0, clampf(Settings.read(SECTION, KEY, DEFAULT), 0.0, 1.0))
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())


func _ready() -> void:
	var label := Label.new()
	label.text = "Volume"
	label.custom_minimum_size.x = SettingsList.LABEL_WIDTH
	add_child(label)
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.custom_minimum_size = Vector2(200, 30)
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_slider)
	_show_current()
	# There is one in the menu and one in the pause panel.
	visibility_changed.connect(_show_current)
	_slider.value_changed.connect(func(value: float) -> void:
		AudioServer.set_bus_volume_linear(0, value)
		Settings.write(SECTION, KEY, value))


func _show_current() -> void:
	_slider.set_value_no_signal(AudioServer.get_bus_volume_linear(0))
