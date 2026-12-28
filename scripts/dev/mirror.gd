class_name Mirror
extends Node3D
## A flat mirror that faces +Z. It draws the world a second time from behind the glass,
## so it is only for hand-made places such as the gun range.

const PIXELS_PER_METRE := 420
## Beyond this it stops drawing, to save work.
const RANGE := 30.0

var size: Vector2
var camera := Camera3D.new()
var _view := SubViewport.new()


static func create(glass: Vector2, light: Environment) -> Mirror:
	var mirror := Mirror.new()
	mirror.size = glass
	mirror._build(light)
	return mirror


func _build(light: Environment) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After players, so that it uses this frame's view and not the last one.
	process_priority = 100
	_view.size = Vector2i(size * PIXELS_PER_METRE)
	_view.positional_shadow_atlas_size = 2048
	add_child(_view)
	# The main view adjusts brightness for the picture in the glass as well.
	camera.environment = light.duplicate()
	camera.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	camera.cull_mask &= ~Layers.OWN_VIEW
	_view.add_child(camera)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(0.93, 0.96, 0.95)
	look.albedo_texture = _view.get_texture()
	# Seen from behind the glass, left and right are swapped.
	look.uv1_scale.x = -1.0
	look.uv1_offset.x = 1.0
	var glass := MeshInstance3D.new()
	glass.mesh = QuadMesh.new()
	glass.mesh.size = size
	glass.material_override = look
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	const EDGE := 0.07
	var wood := Color(0.3, 0.2, 0.13)
	for side: float in [-1.0, 1.0]:
		Shapes.box(self, Vector3(EDGE, size.y + EDGE * 2, 0.06), Vector3(side * (size.x + EDGE) / 2, 0, 0), wood)
		Shapes.box(self, Vector3(size.x, EDGE, 0.06), Vector3(0, side * (size.y + EDGE) / 2, 0), wood)


func _process(_delta: float) -> void:
	var viewer := get_viewport().get_camera_3d()
	if viewer != null:
		look_from(viewer.global_position)


## Draws what someone with their eyes here sees in the glass. The picture is taken
## from the same distance behind it, through a window the size of the glass.
func look_from(eye: Vector3) -> void:
	var from := global_transform.affine_inverse() * eye
	var is_seen := from.z > 0.05 and from.length() < RANGE
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_seen else SubViewport.UPDATE_DISABLED
	if not is_seen:
		return
	camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(from.x, from.y, -from.z))
	camera.set_frustum(size.y, Vector2(from.x, -from.y), from.z, 100.0)
