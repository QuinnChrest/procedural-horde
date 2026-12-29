class_name GunFinish
extends RefCounted
## The materials guns are made of. Textures are drawn in code and laid out along
## the piece itself, so they stay put while the gun moves.
##
## Maps have no reflections, so strongly metallic surfaces would come out black.

## grain is how many times the texture repeats per metre, across and along.
const LOOKS := {
	&"blued": {color = Color(0.17, 0.18, 0.205), rough = 0.34, metal = 0.35, texture = &"worn", grain = Vector2(9, 5)},
	&"steel": {color = Color(0.4, 0.41, 0.43), rough = 0.36, metal = 0.35, texture = &"worn", grain = Vector2(14, 4)},
	&"parkerized": {color = Color(0.25, 0.26, 0.26), rough = 0.62, metal = 0.2, texture = &"worn", grain = Vector2(9, 7)},
	&"nickel": {color = Color(0.74, 0.75, 0.78), rough = 0.24, metal = 0.3, texture = &"worn", grain = Vector2(10, 5)},
	&"brass": {color = Color(0.83, 0.6, 0.25), rough = 0.32, metal = 0.3, texture = &"worn", grain = Vector2(10, 6)},
	&"gold": {color = Color(1.0, 0.74, 0.28), rough = 0.25, metal = 0.3},
	&"polymer": {color = Color(0.1, 0.105, 0.115), rough = 0.72},
	&"tan": {color = Color(0.56, 0.46, 0.32), rough = 0.75, texture = &"worn", grain = Vector2(8, 8)},
	&"rubber": {color = Color(0.07, 0.065, 0.06), rough = 0.95},
	&"walnut": {color = Color(0.5, 0.27, 0.13), rough = 0.45, texture = &"wood", grain = Vector2(20, 3)},
	&"oak": {color = Color(0.68, 0.45, 0.24), rough = 0.55, texture = &"wood", grain = Vector2(18, 3)},
	&"rosewood": {color = Color(0.42, 0.11, 0.075), rough = 0.28, texture = &"wood", grain = Vector2(24, 4)},
	&"plank": {color = Color(0.5, 0.42, 0.33), rough = 0.95, texture = &"wood", grain = Vector2(14, 3)},
	&"olive": {color = Color(0.36, 0.4, 0.23), rough = 0.6, texture = &"worn", grain = Vector2(8, 6)},
	&"yellow": {color = Color(0.96, 0.72, 0.09), rough = 0.6, texture = &"worn", grain = Vector2(9, 9)},
	&"black": {color = Color(0.06, 0.06, 0.065), rough = 0.6},
	&"rust": {color = Color.WHITE, rough = 0.95, texture = &"rust", grain = Vector2(5, 4)},
	&"red": {color = Color(0.5, 0.1, 0.07), rough = 0.5, texture = &"worn", grain = Vector2(7, 6)},
	&"cream": {color = Color(0.9, 0.85, 0.72), rough = 0.6, texture = &"worn", grain = Vector2(8, 8)},
	&"white": {color = Color(0.86, 0.88, 0.88), rough = 0.6, texture = &"worn", grain = Vector2(8, 8)},
	&"teal": {color = Color(0.07, 0.42, 0.43), rough = 0.45, texture = &"wood", grain = Vector2(22, 3)},
	&"orange": {color = Color(0.9, 0.34, 0.06), rough = 0.55},
	&"green": {color = Color(0.2, 0.29, 0.19), rough = 0.7, texture = &"worn", grain = Vector2(8, 8)},
	&"pale": {color = Color(0.55, 0.68, 0.5), rough = 0.5, texture = &"worn", grain = Vector2(9, 7)},
	&"enamel": {color = Color(0.62, 0.14, 0.1), rough = 0.3, texture = &"worn", grain = Vector2(7, 6)},
	&"lens": {color = Color(0.12, 0.2, 0.34), rough = 0.1},
	&"shell": {color = Color(0.75, 0.12, 0.08), rough = 0.5},
	&"bore": {color = Color(0.008, 0.008, 0.008), rough = 1.0},
	&"dot": {color = Color(1.0, 0.12, 0.06), rough = 0.5, glow = 2.0},
}
const SIZE := 128
## How far a gun in your own hands is squeezed towards the camera when judging
## what is in front, so that long barrels never poke into walls.
const HAND_DEPTH := 0.2

static var _materials: Dictionary[Array, StandardMaterial3D] = {}
static var _textures: Dictionary[StringName, ImageTexture] = {}


static func material(look: StringName, in_hand: bool) -> StandardMaterial3D:
	var key := [look, in_hand]
	if not _materials.has(key):
		var stats: Dictionary = LOOKS[look]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = stats.color
		mat.roughness = stats.rough
		mat.metallic = stats.get("metal", 0.0)
		if stats.has("texture"):
			mat.albedo_texture = _texture(stats.texture)
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3(stats.grain.x, stats.grain.x, stats.grain.y)
		if stats.has("glow"):
			mat.emission_enabled = true
			mat.emission = stats.color
			mat.emission_energy_multiplier = stats.glow
		if in_hand:
			keep_in_front(mat)
		_materials[key] = mat
	return _materials[key]


static func keep_in_front(mat: StandardMaterial3D) -> void:
	mat.use_z_clip_scale = true
	mat.z_clip_scale = HAND_DEPTH


static func _texture(kind: StringName) -> ImageTexture:
	if not _textures.has(kind):
		var noise := FastNoiseLite.new()
		noise.seed = 11
		noise.frequency = 0.035 if kind == &"wood" else 0.02
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(SIZE, SIZE)
		image.convert(Image.FORMAT_RGB8)
		for y in SIZE:
			for x in SIZE:
				image.set_pixel(x, y, _shade(kind, image.get_pixel(x, y).r))
		image.generate_mipmaps()
		_textures[kind] = ImageTexture.create_from_image(image)
	return _textures[kind]


static func _shade(kind: StringName, value: float) -> Color:
	match kind:
		&"wood":
			# Folding the noise over gives rings instead of blobs.
			var ring := absf(fposmod(value * 5.0, 1.0) * 2.0 - 1.0)
			return Color.WHITE * lerpf(0.55, 1.0, ring)
		&"rust":
			var bare := Color(0.2, 0.19, 0.2)
			var brown := Color(0.36, 0.17, 0.09)
			var orange := Color(0.5, 0.25, 0.11)
			return bare.lerp(brown, smoothstep(0.3, 0.5, value)).lerp(orange, smoothstep(0.45, 0.8, value))
	return Color.WHITE * lerpf(0.86, 1.0, smoothstep(0.2, 0.7, value))
