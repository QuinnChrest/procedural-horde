class_name EdgeFog
extends MeshInstance3D
## A bank of fog all round the map, so that nothing has to be built beyond it. It stays in
## its place, unlike ordinary fog, so it never hides anything in the rooms and yards.
##
## Drawn over the whole view at once. For each point seen, it works out how far beyond the
## map that point is.

## Metres from the rooms at which the fog begins, and at which nothing shows through it.
## Zombies dig themselves out in the thin part.
const BEGINS := 3.5
const ENDS := 13.0
## Metres up at which it thins out, and at which the sky is clear.
const THINS := 7.0
const CLEARS := 24.0

const CODE := "
shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 color : source_color;
uniform vec2 middle;
uniform vec2 reach;
uniform float begins;
uniform float ends;
uniform float thins;
uniform float clears;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Slow swirls between -1 and 1. Waves leave no grid to be seen against the sky.
float swirl(vec3 p) {
	p += 0.9 * sin(p.yzx * 0.7 + vec3(0.0, 1.7, 3.1));
	return (sin(p.x + 1.3 * sin(p.z * 0.6)) + sin(p.z * 1.2 + p.y * 0.8) + sin(p.x * 0.7 - p.y * 1.1 + 2.0)) / 3.0;
}

// Metres from the rooms, which fill a rectangle.
float beyond(vec2 p) {
	return length(max(abs(p - middle) - reach, 0.0));
}

// How far along a ray from inside the fog is whole: straight sides, with round corners.
float leaves(vec2 from, vec2 ray) {
	vec2 way = ray + (step(0.0, ray) * 2.0 - 1.0) * 0.00001;
	vec2 sides = (sign(way) * (reach + ends) - from) / way;
	float first = min(sides.x, sides.y);
	vec2 hit = from + way * first;
	if (all(greaterThan(abs(hit), reach))) {
		vec2 off = from - sign(hit) * reach;
		float a = dot(way, way);
		float b = dot(off, way);
		first = (-b + sqrt(max(b * b - a * (dot(off, off) - ends * ends), 0.0))) / a;
	}
	return first;
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	// Sky has no depth, so look for it just short of forever.
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(depth, 0.00001), 1.0);
	vec3 seen = (INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0)).xyz;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ray = seen - eye;
	// No further than where the fog is whole.
	vec3 at = eye + ray * clamp(leaves(eye.xz - middle, ray.xz), 0.0, 1.0);
	float drift = swirl(at * 0.22 + vec3(TIME * 0.12, 0.0, TIME * 0.08));
	float thick = smoothstep(begins, ends, beyond(at.xz) + drift * 1.5);
	float low = 1.0 - smoothstep(thins, clears, at.y + drift * 2.5);
	ALBEDO = color;
	ALPHA = thick * low;
}
"

static var _shader: Shader


static func create(layout: MapLayout, color: Color) -> EdgeFog:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var rect := Rect2()
	for i in layout.rooms.size():
		for part in layout.parts(i):
			var under := Rect2(MapLayout.flat(part.position), part.size)
			rect = under if not rect.has_area() else rect.merge(under)
	var fog := EdgeFog.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	fog.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	# Before glass, signs and flashes, which would vanish in fog that lies behind them.
	mat.render_priority = -100
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"middle", rect.get_center() * MapLayout.CELL)
	mat.set_shader_parameter(&"reach", rect.size * MapLayout.CELL / 2)
	mat.set_shader_parameter(&"begins", BEGINS)
	mat.set_shader_parameter(&"ends", ENDS)
	mat.set_shader_parameter(&"thins", THINS)
	mat.set_shader_parameter(&"clears", CLEARS)
	fog.material_override = mat
	fog.layers = Layers.FOG
	fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It fills the view wherever the camera is.
	fog.custom_aabb = AABB(Vector3.ONE * -1000, Vector3.ONE * 2000)
	return fog
