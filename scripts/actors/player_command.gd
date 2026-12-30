class_name PlayerCommand
extends RefCounted
## What one player wants to do this tick. Peers send this, never positions.

## Counts up each tick, so the host can say which command a position reflects.
var sequence := 0
## Camera-relative: x is right, y is backward. At most length 1.
var move := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var sprint := false
var crouch := false


## Values may come from another peer, so they are clamped to legal input.
func set_from(new_move: Vector2, new_yaw: float, new_pitch: float, new_sprint: bool, new_crouch := false) -> void:
	if not (new_move.is_finite() and is_finite(new_yaw) and is_finite(new_pitch)):
		return
	move = new_move.limit_length(1.0)
	yaw = wrapf(new_yaw, -PI, PI)
	pitch = clampf(new_pitch, -1.5, 1.5)
	sprint = new_sprint
	crouch = new_crouch


func aim_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0))


func look_along(direction: Vector3) -> void:
	yaw = atan2(-direction.x, -direction.z)
	pitch = asin(clampf(direction.normalized().y, -1.0, 1.0))
