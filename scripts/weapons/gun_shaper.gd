class_name GunShaper
extends RefCounted
## Turns outlines and turned profiles into the meshes of one gun.
##
## Outlines are drawn as seen from the gun's right side: x is forward and y is
## up, in metres, with the hand at zero. Pieces go into named parts, and each part
## becomes one node, so it can move on its own.

const SIDE_STEPS := 4

## Where shots leave, in the gun's own space.
var muzzle := Vector3.ZERO
## Part name to {pivot, tools}, where tools holds one SurfaceTool per finish.
var _parts: Dictionary[StringName, Dictionary] = {}
var _part := &""


func _init() -> void:
	part(&"body")


## Later pieces join this part, which turns about the pivot.
func part(name: StringName, pivot := Vector3.ZERO) -> void:
	_part = name
	if not _parts.has(name):
		_parts[name] = {pivot = pivot, tools = {}}


## A point given as forward, up and right.
static func at(forward: float, up: float, right := 0.0) -> Vector3:
	return Vector3(right, up, -forward)


## Part name to {pivot, mesh}. Each surface is named after its finish.
func finish() -> Dictionary[StringName, Dictionary]:
	var result: Dictionary[StringName, Dictionary] = {}
	for name in _parts:
		var mesh := ArrayMesh.new()
		for look: StringName in _parts[name].tools:
			var tool: SurfaceTool = _parts[name].tools[look]
			tool.index()
			tool.commit(mesh)
			mesh.surface_set_name(mesh.get_surface_count() - 1, look)
		result[name] = {pivot = _parts[name].pivot, mesh = mesh}
	return result


# --- Flat pieces ---

## A plate cut to an outline. The edge is how far its rim is cut back: a small
## one is a crisp bevel, and round makes it a smooth curve, for grips and stocks.
func plate(outline: Array, width: float, look: StringName, right := 0.0, edge := 0.0015, round := false) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in outline:
		if points.is_empty() or not (point.is_equal_approx(points[-1]) or point.is_equal_approx(points[0])):
			points.append(point)
	var count := points.size()
	var area := 0.0
	for i in count:
		area += points[i].cross(points[(i + 1) % count])
	# Counter-clockwise from here on, so that every edge knows which way is out.
	if area < 0.0:
		points.reverse()
	var triangles := Geometry2D.triangulate_polygon(points)
	assert(not triangles.is_empty(), "An outline crosses itself")
	var normals: Array[Vector2] = []
	for i in count:
		var along := (points[(i + 1) % count] - points[i]).normalized()
		normals.append(Vector2(along.y, -along.x))
	# One ring per step from the rim to the face, on each side.
	var steps := SIDE_STEPS if round else 1
	for side: float in [-1.0, 1.0]:
		var rings: Array[PackedVector2Array] = []
		for step in steps + 1:
			rings.append(_inset(points, normals, edge * (1.0 - cos(PI / 2 * step / steps))))
		for step in steps:
			for i in count:
				var next := (i + 1) % count
				var corners: Array[Vector3] = []
				var facing: Array[Vector3] = []
				for pick: Array in [[step, i], [step, next], [step + 1, next], [step + 1, i]]:
					var turn: float = PI / 2 * pick[0] / steps
					var out := _rim_normal(normals, i, pick[1])
					var point: Vector2 = rings[pick[0]][pick[1]]
					corners.append(at(point.x, point.y, right + side * (width / 2 - edge + edge * sin(turn))))
					if not round:
						turn = PI / 4
					facing.append(at(out.x * cos(turn), out.y * cos(turn), side * sin(turn)))
				_quad(corners, facing, look)
		for i in range(0, triangles.size(), 3):
			var face: Array[Vector3] = []
			for corner in 3:
				var point := rings[steps][triangles[i + corner]]
				face.append(at(point.x, point.y, right + side * width / 2))
			_triangle(face, [Vector3.RIGHT * side, Vector3.RIGHT * side, Vector3.RIGHT * side], look)
	for i in count:
		var next := (i + 1) % count
		var a := _rim_normal(normals, i, i)
		var b := _rim_normal(normals, i, next)
		var half := width / 2 - edge
		_quad([at(points[i].x, points[i].y, right - half), at(points[next].x, points[next].y, right - half),
				at(points[next].x, points[next].y, right + half), at(points[i].x, points[i].y, right + half)],
				[at(a.x, a.y), at(b.x, b.y), at(b.x, b.y), at(a.x, a.y)], look)


## A block from back to front and bottom to top.
func block(back: float, front: float, bottom: float, top: float, width: float, look: StringName, right := 0.0, edge := 0.0015) -> void:
	plate([Vector2(back, bottom), Vector2(front, bottom), Vector2(front, top), Vector2(back, top)], width, look, right, edge)


## A bent strip, such as a trigger guard.
func strap(path: Array, thick: float, width: float, look: StringName, right := 0.0) -> void:
	var over: Array = []
	var under: Array = []
	for i in path.size():
		var before: Vector2 = (path[i] - path[maxi(i - 1, 0)]).normalized()
		var after: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[i]).normalized()
		var along := (before + after).normalized()
		var out := Vector2(-along.y, along.x) * thick / 2 / maxf(along.dot(after if i == 0 else before), 0.5)
		over.append(path[i] + out)
		under.push_front(path[i] - out)
	plate(over + under, width, look, right, minf(thick, width) * 0.2)


## Rounds off the corners of an outline or, when open, a path. A corner that is
## listed twice stays sharp.
static func curve(points: Array, rounds := 2, closed := true) -> Array:
	for r in rounds:
		var result: Array = [] if closed else [points[0]]
		for i in points.size() - (0 if closed else 1):
			var a: Vector2 = points[i]
			var b: Vector2 = points[(i + 1) % points.size()]
			result.append(a.lerp(b, 0.25))
			result.append(a.lerp(b, 0.75))
		if not closed:
			result.append(points[-1])
		points = result
	return points


# --- Round pieces ---

## A turned piece along the barrel. The profile lists [forward, radius] pairs.
func turned(profile: Array, up: float, look: StringName, right := 0.0, sides := 18) -> void:
	_lathe(at(0, up, right), Vector3.FORWARD, profile, look, sides)


## A solid rod between two points, with its ends slightly rounded off.
func bar(from: Vector3, to: Vector3, radius: float, look: StringName, sides := 12) -> void:
	var length := from.distance_to(to)
	var lip := minf(radius * 0.2, length * 0.2)
	_lathe(from, (to - from).normalized(), [[0.0, 0.0], [0.0, radius - lip], [lip, radius], [length - lip, radius],
			[length, radius - lip], [length, 0.0]], look, sides)


## A rod along the gun.
func rod(back: float, front: float, up: float, radius: float, look: StringName, right := 0.0, sides := 18) -> void:
	bar(at(back, up, right), at(front, up, right), radius, look, sides)


## A pin or screw through the gun, showing on both sides.
func pin(forward: float, up: float, width: float, radius: float, look: StringName) -> void:
	bar(at(forward, up, -width / 2), at(forward, up, width / 2), radius, look)


## A hollow barrel. Its open end becomes the muzzle.
func barrel(back: float, front: float, up: float, radius: float, bore: float, look: StringName, sides := 18) -> void:
	turned([[back, 0.0], [back, radius], [front - 0.0015, radius], [front, radius - 0.0015], [front, bore], [front - 0.03, bore]], up, look, 0.0, sides)
	turned([[front - 0.012, bore], [front - 0.012, 0.0]], up, &"bore", 0.0, sides)
	muzzle = at(front, up)


## A bent tube through points in the gun's space.
func hose(points: Array, radius: float, look: StringName) -> void:
	for i in points.size() - 1:
		bar(points[i], points[i + 1], radius, look, 8)


func _lathe(origin: Vector3, axis: Vector3, profile: Array, look: StringName, sides: int) -> void:
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	for i in profile.size() - 1:
		var a := Vector2(profile[i][0], profile[i][1])
		var b := Vector2(profile[i + 1][0], profile[i + 1][1])
		if a.is_equal_approx(b):
			continue
		var out := Vector2(-(b - a).y, (b - a).x).normalized()
		for s in sides:
			# Few sides means a faceted barrel, so those keep flat faces.
			var flat := sides <= 8
			var corners: Array[Vector3] = []
			var facing: Array[Vector3] = []
			for pick: Array in [[a, s], [b, s], [b, s + 1], [a, s + 1]]:
				var turn: float = TAU * (pick[1] + 0.5) / sides
				var shade: float = TAU * (s + 1.0) / sides if flat else turn
				corners.append(origin + axis * pick[0].x + (x * cos(turn) + y * sin(turn)) * pick[0].y)
				facing.append((axis * out.x + (x * cos(shade) + y * sin(shade)) * out.y).normalized())
			_quad(corners, facing, look)


# --- Triangles ---

static func _inset(points: PackedVector2Array, normals: Array[Vector2], amount: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in points.size():
		var a := normals[(i - 1 + points.size()) % points.size()]
		var middle := (a + normals[i]).normalized()
		result.append(points[i] - middle * amount / maxf(middle.dot(a), 0.5))
	return result


## Gentle bends are shaded smooth, and real corners stay sharp.
static func _rim_normal(normals: Array[Vector2], edge: int, corner: int) -> Vector2:
	var other := normals[(corner - 1 + normals.size()) % normals.size()] if edge == corner else normals[corner]
	return (normals[edge] + other).normalized() if normals[edge].dot(other) > 0.75 else normals[edge]


func _quad(corners: Array[Vector3], facing: Array[Vector3], look: StringName) -> void:
	_triangle([corners[0], corners[1], corners[2]], [facing[0], facing[1], facing[2]], look)
	_triangle([corners[0], corners[2], corners[3]], [facing[0], facing[2], facing[3]], look)


## Puts the corners in the order that faces outwards.
func _triangle(corners: Array[Vector3], facing: Array[Vector3], look: StringName) -> void:
	var across := (corners[1] - corners[0]).cross(corners[2] - corners[0])
	if across.length_squared() < 1e-16:
		return
	var tools: Dictionary = _parts[_part].tools
	if not tools.has(look):
		tools[look] = SurfaceTool.new()
		tools[look].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = tools[look]
	for i: int in ([0, 2, 1] if across.dot(facing[0] + facing[1] + facing[2]) > 0.0 else [0, 1, 2]):
		tool.set_normal(facing[i])
		tool.add_vertex(corners[i] - _parts[_part].pivot)
