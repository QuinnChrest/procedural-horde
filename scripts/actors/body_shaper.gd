class_name BodyShaper
extends RefCounted
## Builds one faceted piece of a body or its clothes. Every triangle is flat and
## shaded slightly differently, which gives the cut-crystal look.
##
## Colours are stored in the mesh, so all characters share one material.

const SHADE := 0.07

static var _materials: Dictionary[bool, StandardMaterial3D] = {}
static var _glow: StandardMaterial3D

## Share of triangles that are stained, and what with.
var grime := 0.0
## Moves the stains around, so outfits are not stained alike.
var grime_seed := 0.0
var grime_color := Color(0.25, 0.04, 0.035)
## How far corners are pushed off their neat outline, in metres.
var wobble := 0.004
## Swaps left and right, for the other hand or foot.
var mirrored := false
var _corners := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


static func material(in_hand: bool) -> StandardMaterial3D:
	if not _materials.has(in_hand):
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.85
		if in_hand:
			GunFinish.keep_in_front(mat)
		_materials[in_hand] = mat
	return _materials[in_hand]


## For eyes that show in the dark.
static func glow_material() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
	return _glow


## Stretches what was drawn so far along its length.
func lengthen(factor: float) -> void:
	for i in _corners.size():
		_corners[i].y *= factor


## Adds what was drawn so far to the mesh as one surface.
func commit(mesh: ArrayMesh, look: Material) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _corners
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, look)
	_corners.clear()
	_normals.clear()
	_colors.clear()


## A shape through rings stacked along Y, each [y, half width, half depth, x, z].
## The look is one colour, or one for each gap between rings. Jagged tears the last ring.
func loft(rings: Array, look: Variant, sides := 6, frame := Transform3D.IDENTITY, jagged := 0.0) -> void:
	var outlines: Array[PackedVector3Array] = []
	for r in rings.size():
		var ring: Array = rings[r]
		var middle := Vector3(ring[3] if ring.size() > 3 else 0.0, ring[0], ring[4] if ring.size() > 4 else 0.0)
		var outline := PackedVector3Array()
		for i in sides:
			var turn := TAU * (i + 0.5) / sides
			var point := middle + Vector3(cos(turn) * ring[1], 0, sin(turn) * ring[2])
			if jagged > 0.0 and r == rings.size() - 1:
				point.y += jagged * (_hash(point) if i % 2 else -0.5)
			outline.append(frame * point)
		outlines.append(outline)
	_skin(outlines, look)


## A bent rod with a radius at each point, for fingers and straps.
func tube(points: Array, radii: Array, look: Variant, sides := 5) -> void:
	var outlines: Array[PackedVector3Array] = []
	for p in points.size():
		var along: Vector3 = (points[mini(p + 1, points.size() - 1)] - points[maxi(p - 1, 0)]).normalized()
		var across := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := across.cross(along)
		var outline := PackedVector3Array()
		for i in sides:
			var turn := TAU * (i + 0.5) / sides
			outline.append(points[p] + (across * cos(turn) + up * sin(turn)) * radii[p])
		outlines.append(outline)
	_skin(outlines, look)


## Everything drawn so far on one side of x = 0, as a shaper of its own: the left half for
## -1 and the right one for 1. The cut runs a little ragged. It is closed with rim along the
## edge and look within, about the given middle, for shapes that are round about it.
func half(side: float, middle: Vector3, rim: Color, look: Color) -> BodyShaper:
	var result := BodyShaper.new()
	for t in range(0, _corners.size(), 3):
		var kept := PackedVector3Array()
		var cut := PackedVector3Array()
		for i in 3:
			var a := _corners[t + i]
			var b := _corners[t + (i + 1) % 3]
			if a.x * side >= 0.0:
				kept.append(a)
			if (a.x >= 0.0) != (b.x >= 0.0):
				# The same from either end, so that neighbours stay joined.
				var low := a if a.x < b.x else b
				var high := b if a.x < b.x else a
				var at := low.lerp(high, -low.x / (high.x - low.x))
				at.x = _hash(at) * 0.007
				kept.append(at)
				cut.append(at)
		for i in range(1, kept.size() - 1):
			for corner: Vector3 in [kept[0], kept[i], kept[i + 1]]:
				result._corners.append(corner)
				result._normals.append(_normals[t])
				result._colors.append(_colors[t])
		if cut.size() == 2:
			var inside := middle + Vector3.RIGHT * side
			result._triangle(middle, cut[0], cut[1], inside, rim)
			var proud := Vector3.LEFT * side * 0.003
			result._triangle(middle + proud, middle.lerp(cut[0], 0.86) + proud, middle.lerp(cut[1], 0.86) + proud, inside, look)
	return result


func box(size: Vector3, frame: Transform3D, look: Color) -> void:
	var half := size / 2 * sqrt(2.0)
	loft([[-size.y / 2, half.x, half.z], [size.y / 2, half.x, half.z]], look, 4, frame)


func _skin(outlines: Array[PackedVector3Array], look: Variant) -> void:
	var middles: Array[Vector3] = []
	for outline in outlines:
		var sum := Vector3.ZERO
		for i in outline.size():
			outline[i] += _nudge(outline[i]) * wobble
			sum += outline[i]
		middles.append(sum / outline.size())
	for r in outlines.size() - 1:
		var color: Color = look if look is Color else look[mini(r, look.size() - 1)]
		var inside := (middles[r] + middles[r + 1]) / 2
		var a := outlines[r]
		var b := outlines[r + 1]
		for i in a.size():
			var next := (i + 1) % a.size()
			# The fold runs either way, so facets do not line up in rows.
			if _hash(a[i] + b[next]) > 0.0:
				_triangle(a[i], a[next], b[next], inside, color)
				_triangle(a[i], b[next], b[i], inside, color)
			else:
				_triangle(a[i], a[next], b[i], inside, color)
				_triangle(a[next], b[next], b[i], inside, color)
	for end: Array in [[0, 1], [outlines.size() - 1, outlines.size() - 2]]:
		var outline := outlines[end[0]]
		var color: Color = look if look is Color else (look[0] if end[0] == 0 else look[-1])
		for i in range(1, outline.size() - 1):
			_triangle(outline[0], outline[i], outline[i + 1], middles[end[1]], color)


## Faces away from the given point inside the shape.
func _triangle(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, color: Color) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-14:
		return
	normal = normal.normalized()
	var middle := (a + b + c) / 3
	if normal.dot(middle - inside) < 0.0:
		normal = -normal
		var swap := b
		b = c
		c = swap
	# Godot shows the side whose corners run clockwise.
	var order := [a, c, b]
	if mirrored:
		order = [a, b, c]
		normal.x = -normal.x
	var chance := _hash(middle * 1.7 + Vector3.ONE * grime_seed) * 0.5 + 0.5
	var shade := 1.0 + _hash(middle) * SHADE
	var tint := color.lerp(grime_color, 0.75) if chance < grime else color
	for corner: Vector3 in order:
		_corners.append(Vector3(-corner.x, corner.y, corner.z) if mirrored else corner)
		_normals.append(normal)
		_colors.append(Color(tint.r * shade, tint.g * shade, tint.b * shade).clamp())


static func _nudge(point: Vector3) -> Vector3:
	return Vector3(_hash(point), _hash(point + Vector3.ONE), _hash(point - Vector3.ONE))


## The same number from -1 to 1 for the same point, so shared corners stay joined.
static func _hash(point: Vector3) -> float:
	var value := sin(roundf(point.x * 2000) * 12.9898 + roundf(point.y * 2000) * 78.233 + roundf(point.z * 2000) * 37.719) * 43758.5453
	return (value - floorf(value)) * 2.0 - 1.0
