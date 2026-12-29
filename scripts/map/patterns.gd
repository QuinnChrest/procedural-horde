class_name Patterns
extends RefCounted
## Materials with textures drawn in code, such as planks and soil. They are laid out
## in world space, so neighbouring wall pieces line up.
##
## Each pattern is one function that says, for a point of the texture, what shade it is,
## how high it stands and how rough it is. The colour, bumps and shine all come from
## that. Shades multiply the colour the material is given.

## Pixels across a texture. Bare ground covers more metres, so it gets more.
const SIZE := 256
const GROUND_SIZE := 512
const GROUND: Array[StringName] = [&"soil", &"snow", &"grass", &"asphalt"]
## Metres that one copy of each texture covers.
const TILE := {&"clapboard": 1.0, &"planks": 1.2, &"floorboards": 1.2, &"shingles": 1.6, &"soil": 4.0, &"snow": 6.0, &"straw": 1.4,
	&"tiles": 1.2, &"checks": 1.5, &"dado": 3.0, &"brick": 1.0, &"corrugated": 1.2,
	&"grass": 3.0, &"asphalt": 4.0, &"wallpaper": 1.0, &"plaster": 2.0, &"grain": 0.8}
## How strongly the bumps of each texture show.
const BUMPS := {&"clapboard": 5.0, &"planks": 4.0, &"floorboards": 3.0, &"shingles": 6.0, &"soil": 7.0, &"snow": 5.0, &"straw": 4.0,
	&"tiles": 3.0, &"checks": 2.0, &"dado": 2.5, &"brick": 5.0, &"corrugated": 9.0,
	&"grass": 5.0, &"asphalt": 3.0, &"wallpaper": 1.0, &"plaster": 1.5, &"grain": 1.0}
## Laid out along the piece itself. Roofs are tilted, and props turn and move.
const LOCAL: Array[StringName] = [&"shingles", &"grain"]
## These stay clean: props are too small for stains, and snow and straw hide them.
const CLEAN: Array[StringName] = [&"grain", &"snow", &"straw", &"grass"]
## Metres between repeats of the stains, unlike any pattern's so they never line up.
const STAINS := 7.3

static var _textures: Dictionary[StringName, Dictionary] = {}
static var _materials: Dictionary[Array, StandardMaterial3D] = {}
static var _stain_texture: ImageTexture
## Shared noise that the patterns read, each from 0 to 1 and repeating at its edges.
static var _fine := PackedByteArray()
static var _cloud := PackedByteArray()
static var _streak := PackedByteArray()


static func material(pattern: StringName, color: Color) -> StandardMaterial3D:
	var key := [pattern, color]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		var drawn := _texture(pattern)
		mat.albedo_color = color
		mat.albedo_texture = drawn.shade
		mat.normal_enabled = true
		mat.normal_texture = drawn.bumps
		mat.roughness_texture = drawn.rough
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = pattern not in LOCAL
		mat.uv1_triplanar_sharpness = 8.0
		mat.uv1_scale = Vector3.ONE / TILE[pattern]
		# Floors are seen at a slant, where plain filtering would smear them.
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if pattern not in CLEAN:
			mat.detail_enabled = true
			mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			mat.detail_albedo = _stains()
			mat.uv2_triplanar = true
			mat.uv2_world_triplanar = pattern not in LOCAL
			mat.uv2_scale = Vector3.ONE / STAINS
		_materials[key] = mat
	return _materials[key]


## Broad dark patches, so that large walls and floors do not look like wallpaper.
static func _stains() -> ImageTexture:
	if _stain_texture == null:
		var noise := FastNoiseLite.new()
		noise.seed = 21
		noise.frequency = 0.016
		noise.fractal_octaves = 5
		var amount := noise.get_seamless_image(SIZE, SIZE).get_data()
		var pixels := PackedByteArray()
		pixels.resize(SIZE * SIZE * 4)
		for i in SIZE * SIZE:
			pixels[i * 4] = 60
			pixels[i * 4 + 1] = 52
			pixels[i * 4 + 2] = 46
			pixels[i * 4 + 3] = int(smoothstep(0.45, 0.95, amount[i] / 255.0) * 85)
		var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, pixels)
		image.generate_mipmaps()
		_stain_texture = ImageTexture.create_from_image(image)
	return _stain_texture


static func _texture(pattern: StringName) -> Dictionary:
	if not _textures.has(pattern):
		if _fine.is_empty():
			_make_noise()
		var size := GROUND_SIZE if pattern in GROUND else SIZE
		var rows: Array = []
		rows.resize(size)
		var strands := _strands(pattern, size)
		var draw := func(y: int) -> void: rows[y] = _row(pattern, size, y, strands)
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(draw, size, -1, true))
		var shades := PackedByteArray()
		var heights := PackedFloat32Array()
		var roughs := PackedByteArray()
		for row: Array in rows:
			shades.append_array(row[0])
			heights.append_array(row[1])
			roughs.append_array(row[2])
		var bumps := Image.create_from_data(size, size, false, Image.FORMAT_RF, heights.to_byte_array())
		bumps.bump_map_to_normal_map(BUMPS[pattern])
		bumps.generate_mipmaps(true)
		var images := {shade = Image.create_from_data(size, size, false, Image.FORMAT_RGB8, shades),
				rough = Image.create_from_data(size, size, false, Image.FORMAT_L8, roughs)}
		var drawn := {bumps = ImageTexture.create_from_image(bumps)}
		for part: String in images:
			images[part].generate_mipmaps()
			drawn[part] = ImageTexture.create_from_image(images[part])
		_textures[pattern] = drawn
	return _textures[pattern]


static func _make_noise() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.2
	_fine = noise.get_seamless_image(GROUND_SIZE, GROUND_SIZE).get_data()
	noise.seed = 9
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	_cloud = noise.get_seamless_image(GROUND_SIZE, GROUND_SIZE).get_data()
	# Squashed noise pulled long: the grain of wood, and the run of rust.
	noise.seed = 12
	noise.frequency = 0.09
	var streaks := noise.get_seamless_image(SIZE, 16)
	streaks.resize(SIZE, SIZE, Image.INTERPOLATE_CUBIC)
	_streak = streaks.get_data()


## One row of pixels: [shades, heights, roughness].
static func _row(pattern: StringName, size: int, y: int, strands: PackedFloat32Array) -> Array:
	var shades := PackedByteArray()
	var heights := PackedFloat32Array()
	var roughs := PackedByteArray()
	shades.resize(size * 3)
	heights.resize(size)
	roughs.resize(size)
	# How far apart the shared noise is read, so that it always repeats with the texture.
	var stretch := GROUND_SIZE / size
	for x in size:
		var fine := _fine[(y * GROUND_SIZE + x) * stretch] / 255.0
		var cloud := _cloud[(y * GROUND_SIZE + x) * stretch] / 255.0
		# Red, green and blue shades, then height. Roughness is kept apart.
		var dot := Color(1, 1, 1, 0.5)
		var rough := 0.92
		match pattern:
			&"clapboard":
				var up := y % 64
				dot = _board(y, x, false)
				# Each board leans out over the one below.
				dot = _shade(dot, 0.8 + 0.2 * (1.0 - up / 64.0))
				dot.a = dot.a * 0.35 + 0.65 * (1.0 - up / 64.0) if up > 3 else 0.0
				rough = 0.75
				if cloud * 0.85 + fine * 0.15 > 0.77 and up > 3:
					# Paint has flaked off here, down to grey wood.
					dot = _tint(dot, Color(0.72, 0.68, 0.63))
					dot.a -= 0.05
					rough = 0.95
			&"planks":
				dot = _board(x, y, true)
			&"floorboards":
				dot = _board(x, y, true)
				# Worn smooth, so lamps show in them.
				rough = 0.5 + 0.3 * cloud + 0.15 * fine
			&"shingles":
				var row := y / 64
				var across := (x + row % 2 * 32) % size
				var ragged := y % 64 + int(6.0 * _hash(across / 64, row))
				dot = _shade(Color(1, 1, 1), (0.7 + 0.3 * _hash(across / 64, row * 7 + 1)) * (0.6 + 0.4 * minf(ragged / 64.0, 1.0)) * (0.85 + 0.3 * fine))
				dot.a = ragged / 70.0 * 0.8 + fine * 0.1
				if across % 64 < 3:
					dot = _shade(dot, 0.45)
					dot.a = 0.0
				if cloud > 0.62:
					dot = _tint(dot, Color.WHITE.lerp(Color(0.8, 1.0, 0.7), minf((cloud - 0.62) * 8.0, 1.0)))
			&"straw", &"grass":
				var i := (y * size + x) * 2
				dot = _shade(Color(1, 1, 1), strands[i] * (0.8 + 0.35 * cloud))
				dot.a = strands[i + 1]
				if pattern == &"grass":
					# Dry patches among the green.
					dot = _tint(dot, Color(1.0, 0.98, 0.9).lerp(Color(1.25, 1.02, 0.75), smoothstep(0.5, 0.75, cloud)))
				rough = 0.95
			&"tiles":
				dot = _tile(x, y, 64, cloud, fine)
				rough = 0.28 + 0.35 * cloud if dot.a > 0.4 else 0.95
			&"checks":
				dot = _tile(x, y, 128, cloud, fine)
				rough = 0.22 + 0.4 * cloud if dot.a > 0.4 else 0.95
				if (x / 128 + y / 128) % 2 == 1:
					dot = _shade(dot, 0.5)
			&"brick":
				var course := y / 32
				var across := (x + course % 2 * 32) % size
				var tone := _hash(across / 64, course)
				var edge := mini(mini(across % 64, 63 - across % 64), mini(y % 32, 31 - y % 32))
				if edge + fine * 2.0 < 3.0:
					dot = _shade(Color(1.1, 1.12, 1.15), 0.85 + 0.25 * fine)
					dot.a = 0.1 * fine
				else:
					dot = _shade(Color(1, 1, 1).lerp(Color(1.05, 0.88, 0.8), _hash(course, across / 64 + 9)), (0.65 + 0.35 * tone) * (0.8 + 0.35 * fine))
					dot.a = 0.6 + 0.12 * tone + 0.25 * fine
			&"corrugated":
				var wave := sin(x * TAU / 32)
				dot = _shade(Color(1, 1, 1), 0.82 + 0.16 * wave + 0.06 * fine)
				dot.a = 0.5 + 0.4 * wave
				rough = 0.42 + 0.2 * cloud
				# Two sheets meet here, screwed down along the ridges.
				if y < 3:
					dot = _shade(dot, 0.6)
				elif y > 9 and y < 15 and absi(x % 64 - 8) < 3:
					dot = _shade(dot, 0.55)
					dot.a += 0.15
				var rust := smoothstep(0.62, 0.85, cloud * 0.55 + _streak[y * SIZE + x] / 255.0 * 0.45 + fine * 0.08)
				dot = _tint(dot, Color.WHITE.lerp(Color(0.72, 0.46, 0.32), rust))
				rough = lerpf(rough, 0.95, rust)
			&"dado":
				# One copy is as tall as a wall: tiles below a dark rail, paint above.
				var up := size - y
				if up < 100:
					dot = _shade(_tile(x, y, 16, cloud, fine), 0.75)
					rough = 0.3 + 0.3 * cloud
					# Splashes and dirt gather near the floor.
					dot = _shade(dot, 0.72 + 0.28 * smoothstep(0.0, 22.0, up + cloud * 14.0 - 7.0))
				elif up < 106:
					dot = Color(0.35, 0.35, 0.35, 0.9)
					rough = 0.4
				else:
					var run := smoothstep(0.6, 0.9, _streak[y * SIZE + x] / 255.0) * smoothstep(0.35, 0.7, cloud)
					dot = _shade(Color(1, 1, 1).lerp(Color(0.8, 0.74, 0.62), run), 0.93 + 0.09 * fine)
					dot.a = 0.5 + 0.1 * fine
					rough = 0.6
			&"soil":
				# Lumps of earth, with stones trodden into it and damp hollows.
				var stone := smoothstep(0.74, 0.8, fine) * smoothstep(0.4, 0.55, cloud)
				dot = _shade(Color(1, 1, 1), 0.55 + 0.45 * cloud + 0.3 * (fine - 0.5))
				dot = _tint(dot, Color.WHITE.lerp(Color(1.25, 1.3, 1.4), stone))
				dot.a = 0.55 * cloud + 0.3 * fine + 0.12 * stone
				rough = lerpf(0.68, 0.95, smoothstep(0.2, 0.5, cloud))
			&"snow":
				# Wind-blown ridges, and a glint here and there.
				var ridge := absf(sin((cloud * 1.5 + float(y) / size) * TAU)) * 0.5 + cloud * 0.5
				dot = _shade(Color(0.94, 0.97, 1.02).lerp(Color(1.02, 1.01, 0.99), ridge), 0.78 + 0.1 * ridge + 0.08 * (fine - 0.5))
				dot.a = 0.5 * ridge + 0.14 * fine
				rough = 0.35 if fine > 0.86 else 0.85
			&"asphalt":
				var crack := absf(cloud - 0.5) < 0.004 + 0.006 * fine
				dot = _shade(Color(1, 1, 1), 0.8 + 0.4 * absf(fine - 0.5) + 0.2 * _hash(x, y))
				dot.a = 0.5 + 0.25 * fine
				# Puddles have almost dried up in the low places.
				var damp := 1.0 - smoothstep(0.2, 0.36, cloud + 0.06 * (fine - 0.5))
				dot = _shade(dot, 1.0 - 0.35 * damp)
				dot.a = lerpf(dot.a, 0.45, damp)
				rough = lerpf(0.9, 0.18, damp)
				if crack:
					dot = _shade(dot, 0.5)
					dot.a = 0.0
			&"wallpaper":
				# Stripes, with a small diamond up the middle of each.
				var across := x % 64
				var diamond := absi(across - 16) + absi(y % 64 - 32) / 2
				var tone := 0.86 if across < 32 else 1.0
				if diamond < 9 and diamond > 4 or diamond < 2:
					tone = 1.12
				elif across == 0 or across == 32:
					tone = 0.72
				var worn := smoothstep(0.6, 0.8, cloud)
				dot = _shade(Color(1, 1, 1).lerp(Color(0.92, 0.88, 0.76), worn), lerpf(tone, 0.95, worn * 0.7) * (0.94 + 0.1 * fine))
				dot.a = 0.5 + 0.1 * fine
				rough = 0.8
			&"plaster":
				var crack := absf(cloud - 0.52) < 0.0035
				dot = _shade(Color(1, 1, 1), (0.9 + 0.1 * cloud + 0.07 * (fine - 0.5)) * (0.7 if crack else 1.0))
				dot.a = 0.0 if crack else 0.5 + 0.15 * fine
			&"grain":
				# Hardly there: enough that painted things do not look like plastic.
				dot = _shade(Color(1, 1, 1), 0.92 + 0.1 * cloud + 0.1 * (fine - 0.5))
				dot.a = 0.4 * cloud + 0.3 * fine
				rough = 0.65 + 0.3 * cloud
		shades[x * 3] = clampi(int(dot.r * 255), 0, 255)
		shades[x * 3 + 1] = clampi(int(dot.g * 255), 0, 255)
		shades[x * 3 + 2] = clampi(int(dot.b * 255), 0, 255)
		heights[x] = dot.a
		roughs[x] = clampi(int(rough * 255), 0, 255)
	return [shades, heights, roughs]


static func _shade(dot: Color, by: float) -> Color:
	return Color(dot.r * by, dot.g * by, dot.b * by, dot.a)


static func _tint(dot: Color, by: Color) -> Color:
	return Color(dot.r * by.r, dot.g * by.g, dot.b * by.b, dot.a)


static func _tile(x: int, y: int, width: int, cloud: float, fine: float) -> Color:
	var across := x % width
	var down := y % width
	var edge := mini(mini(across, width - 1 - across), mini(down, width - 1 - down))
	var grout := maxi(width / 40, 1)
	if edge < grout:
		return Color(0.5, 0.48, 0.45, 0.2)
	var column := x / width
	var row := y / width
	var tone := 0.88 + 0.12 * _hash(column, row)
	# A few tiles have cracked.
	if width > 16 and _hash(column + 5, row + 3) > 0.84:
		var slant := 0.4 + 0.8 * _hash(column, row + 17)
		var line := width * 0.15 + across * slant + 5.0 * sin(across * 0.21 + column) + 2.0 * sin(across * 0.7)
		if absf(down - line) < 0.8:
			return Color(0.42, 0.41, 0.4, 0.45)
	var worn := 1.0 - 0.16 * smoothstep(0.5, 0.8, cloud)
	var shade := tone * worn * (0.97 + 0.05 * fine)
	return Color(shade, shade * (1.0 - 0.02 * (1.0 - worn) * 6.0), shade * (1.0 - 0.05 * (1.0 - worn) * 6.0), 0.8 if edge > grout + 1 else 0.6)


## Boards 64 pixels wide, side by side across, with a gap between, grain along them,
## and a knot in some. Nailed ones have a pair of nails and a joint.
static func _board(across: int, along: int, nailed: bool) -> Color:
	var board := across / 64
	var side := across % 64
	if side < 3:
		return Color(0.3, 0.28, 0.26, 0.0)
	var tone := _hash(board, 7)
	# Each board reads another part of the grain.
	var grain := _streak[along * SIZE + (across + board * 37) % SIZE] / 255.0
	var hair := _streak[along * SIZE + (across * 5 + board * 53) % SIZE] / 255.0
	var shade := (0.76 + 0.2 * tone) * (0.74 + 0.3 * grain + 0.14 * hair)
	var height := 0.62 + 0.2 * grain + 0.1 * hair
	var centre := Vector2(18 + 28 * _hash(board, 3), 40 + 170 * _hash(board, 5))
	var away := Vector2((side - centre.x) * 1.7, (along - centre.y) * 0.75).length()
	if _hash(board, 11) > 0.35 and away < 13.0:
		shade *= 0.62 + 0.03 * away - 0.1 * absf(sin(away * 1.3))
	if side < 6 or side > 61:
		height -= 0.15
		shade *= 0.85
	if nailed:
		var joint := posmod(along - int(256 * _hash(board, 2)), 256)
		if joint < 2:
			return Color(0.32, 0.3, 0.28, 0.1)
		for x: int in [16, 48]:
			if joint > 7 and joint < 12 and absi(side - x) < 3:
				return Color(0.34, 0.32, 0.32, 0.4)
	return Color(shade, shade * (0.97 + 0.03 * tone), shade * (0.92 + 0.08 * tone), height)


## Stalks lying across each other, for straw and grass: [shade, height] for each pixel.
static func _strands(pattern: StringName, size: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	if pattern not in [&"straw", &"grass"]:
		return result
	result.resize(size * size * 2)
	for i in size * size:
		result[i * 2] = 0.42
	var is_grass := pattern == &"grass"
	var count := 14000 if is_grass else 1700
	for n in count:
		var at := Vector2(_hash(n, 1), _hash(n, 2)) * size
		var step := Vector2.from_angle(_hash(n, 3) * TAU)
		var length := int(5 + 9 * _hash(n, 4)) if is_grass else int(26 + 44 * _hash(n, 4))
		var top := 0.25 + 0.7 * n / count
		var shade := 0.5 + 0.5 * _hash(n, 5) * (0.5 + 0.5 * top)
		for i in length:
			var point := at + step * i
			# Two pixels wide, darker along one side.
			for w in 2:
				var x := posmod(int(point.x - step.y * w), size)
				var y := posmod(int(point.y + step.x * w), size)
				var index := (y * size + x) * 2
				result[index] = shade * (1.0 if w == 0 else 0.78)
				result[index + 1] = top
	return result


static func _hash(x: int, y: int) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
