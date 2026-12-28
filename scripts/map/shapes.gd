class_name Shapes
extends RefCounted
## Builders for the plain-box prototype art. Meshes and materials are shared so
## the renderer can batch the hundreds of identical wall pieces.

static var _materials: Dictionary[Color, StandardMaterial3D] = {}
static var _meshes: Dictionary[Array, BoxMesh] = {}


static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		_materials[color] = mat
	return _materials[color]


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var key := [size, color]
	if not _meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = material(color)
		_meshes[key] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = _meshes[key]
	instance.position = pos
	parent.add_child(instance)
	return instance


static func body(parent: Node3D, size: Vector3, pos: Vector3, layer: int) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var result := StaticBody3D.new()
	result.collision_layer = layer
	result.collision_mask = 0
	result.position = pos
	result.add_child(collider)
	parent.add_child(result)
	return result


static func solid(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	box(parent, size, pos, color)
	return body(parent, size, pos, Layers.WORLD)


static func label(parent: Node3D, text: String, pos: Vector3, size: int = 48) -> Label3D:
	var result := Label3D.new()
	result.text = text
	result.font_size = size
	result.pixel_size = 0.004
	result.outline_size = 12
	result.position = pos
	parent.add_child(result)
	return result
