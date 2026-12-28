class_name Shapes
extends RefCounted
## Builders for the simple-shape prototype art. Meshes and materials are shared so
## the renderer can batch the hundreds of identical wall pieces.
##
## Wherever a "look" is asked for, give a plain Color or a finished material.

static var _materials: Dictionary[Color, StandardMaterial3D] = {}
static var _meshes: Dictionary[Array, PrimitiveMesh] = {}


static func material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		_materials[color] = mat
	return _materials[color]


static func box(parent: Node3D, size: Vector3, pos: Vector3, look: Variant) -> MeshInstance3D:
	return _place(parent, BoxMesh, {size = size}, pos, look)


## Stands upright. A top of 0 makes a cone.
static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, look: Variant, top := -1.0) -> MeshInstance3D:
	return _place(parent, CylinderMesh, {bottom_radius = radius, top_radius = radius if top < 0.0 else top,
			height = height, radial_segments = 14, rings = 1}, pos, look)


static func ball(parent: Node3D, radius: float, pos: Vector3, look: Variant) -> MeshInstance3D:
	return _place(parent, SphereMesh, {radius = radius, height = radius * 2, radial_segments = 12, rings = 6}, pos, look)


## A triangle standing on its base, for the ends of roofs.
static func gable(parent: Node3D, size: Vector3, pos: Vector3, look: Variant) -> MeshInstance3D:
	return _place(parent, PrismMesh, {size = size}, pos, look)


static func _place(parent: Node3D, type: Variant, shape: Dictionary, pos: Vector3, look: Variant) -> MeshInstance3D:
	var key := [type, shape, look]
	if not _meshes.has(key):
		var mesh: PrimitiveMesh = type.new()
		for property: String in shape:
			mesh.set(property, shape[property])
		mesh.material = material(look) if look is Color else look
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


static func solid(parent: Node3D, size: Vector3, pos: Vector3, look: Variant) -> StaticBody3D:
	box(parent, size, pos, look)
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
