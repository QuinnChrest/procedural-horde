class_name Patterns
extends RefCounted
## Materials with simple textures drawn in code, such as planks and soil. They
## are laid out in world space, so neighbouring wall pieces line up.

const SIZE := 128
## Metres that one copy of each texture covers.
const TILE := {&"clapboard": 1.0, &"planks": 1.2, &"floorboards": 1.2, &"shingles": 1.6, &"soil": 4.0, &"snow": 6.0, &"straw": 1.4,
	&"tiles": 1.2, &"checks": 1.5, &"dado": 3.0, &"brick": 1.0, &"corrugated": 1.2}

static var _textures: Dictionary[StringName, ImageTexture] = {}
static var _materials: Dictionary[Array, StandardMaterial3D] = {}


## Roofs are tilted, so theirs is laid out along the piece itself instead.
static func material(pattern: StringName, color: Color) -> StandardMaterial3D:
	var key := [pattern, color]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.albedo_texture = _texture(pattern)
		mat.roughness = 0.95
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = pattern != &"shingles"
		mat.uv1_triplanar_sharpness = 8.0
		mat.uv1_scale = Vector3.ONE / TILE[pattern]
		_materials[key] = mat
	return _materials[key]


static func _texture(pattern: StringName) -> ImageTexture:
	if not _textures.has(pattern):
		var image := _soil() if pattern == &"soil" else _snow() if pattern == &"snow" else _draw(pattern)
		image.generate_mipmaps()
		_textures[pattern] = ImageTexture.create_from_image(image)
	return _textures[pattern]


static func _soil() -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.11
	var image := noise.get_seamless_image(SIZE, SIZE)
	image.convert(Image.FORMAT_RGB8)
	image.adjust_bcs(1.35, 0.38, 1.0)
	return image


## Soft drifts, with none of the grit of soil.
static func _snow() -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.03
	var image := noise.get_seamless_image(SIZE, SIZE)
	image.convert(Image.FORMAT_RGB8)
	image.adjust_bcs(1.75, 0.15, 1.0)
	return image


static func _draw(pattern: StringName) -> Image:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var shade := 1.0
			match pattern:
				&"clapboard":
					shade = _board(y, x, 32) * (0.8 + 0.2 * (1.0 - float(y % 32) / 32))
				&"planks", &"floorboards":
					shade = _board(x, y, 32)
				&"shingles":
					var row := y / 32
					shade = _board((x + row % 2 * 16) % SIZE, row * 40, 32) * (0.6 + 0.4 * float(y % 32) / 32)
				&"straw":
					shade = 0.6 + 0.25 * _hash(x / 2 + y / 9 * 31, y / 9) + 0.15 * _hash(x / 11, y / 2)
				&"tiles":
					shade = _tile(x, y, 32)
				&"checks":
					shade = _tile(x, y, 64) * (1.0 if (x / 64 + y / 64) % 2 == 0 else 0.55)
				&"brick":
					var course := y / 16
					shade = 1.15 if y % 16 < 2 or (x + course % 2 * 16) % 32 < 2 else 0.7 + 0.3 * _hash((x + course % 2 * 16) % SIZE / 32, course)
				&"corrugated":
					shade = 0.78 + 0.22 * sin(x * TAU / 16)
				&"dado":
					# One copy is as tall as a wall: tiles below a dark rail, paint above.
					var up := SIZE - y
					shade = _tile(x, y, 8) * 0.72 if up < 50 else (0.35 if up < 53 else 1.0)
			image.set_pixel(x, y, Color(shade, shade, shade))
	return image


static func _tile(x: int, y: int, width: int) -> float:
	if x % width == 0 or y % width == 0:
		return 0.62
	return 0.92 + 0.08 * _hash(x / width, y / width)


## Boards side by side across, with a dark gap between and grain along them.
static func _board(across: int, along: int, width: int) -> float:
	if across % width < 2:
		return 0.35
	return 0.8 + 0.14 * _hash(across / width, 7) + 0.06 * _hash(across, along / 24)


static func _hash(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
