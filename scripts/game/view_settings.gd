class_name ViewSettings
extends RefCounted
## How the player likes to see and look around. Kept in memory, because the mouse
## asks many times a second, and saved whenever something changes.

const SECTION := "view"
## Cameras in this group follow the field of view at once, even while paused.
const CAMERAS := &"player_cameras"
## Vertical, in degrees. A wider screen shows more at the sides.
const FOV := 80.0
const MIN_FOV := 60.0
const MAX_FOV := 100.0
const MIN_SENSITIVITY := 0.1
const MAX_SENSITIVITY := 3.0
## Radians for each pixel the mouse moves, at sensitivity 1.
const RADIANS_PER_PIXEL := 0.0022

static var fov := FOV
static var sensitivity := 1.0
static var invert_x := false
static var invert_y := false
static var show_fps := false


static func apply_saved() -> void:
	fov = clampf(Settings.read(SECTION, "fov", FOV), MIN_FOV, MAX_FOV)
	sensitivity = clampf(Settings.read(SECTION, "sensitivity", 1.0), MIN_SENSITIVITY, MAX_SENSITIVITY)
	invert_x = Settings.read(SECTION, "invert_x", false)
	invert_y = Settings.read(SECTION, "invert_y", false)
	show_fps = Settings.read(SECTION, "show_fps", false)


static func save() -> void:
	Settings.write(SECTION, "fov", fov)
	Settings.write(SECTION, "sensitivity", sensitivity)
	Settings.write(SECTION, "invert_x", invert_x)
	Settings.write(SECTION, "invert_y", invert_y)
	Settings.write(SECTION, "show_fps", show_fps)


## How far to turn for a mouse movement in screen pixels: x is yaw, y is pitch.
static func turn(motion: Vector2) -> Vector2:
	var direction := Vector2(1.0 if invert_x else -1.0, 1.0 if invert_y else -1.0)
	return motion * direction * RADIANS_PER_PIXEL * sensitivity
