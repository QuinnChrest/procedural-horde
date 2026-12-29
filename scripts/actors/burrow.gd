class_name Burrow
extends Node3D
## The hole a zombie digs itself out of: a heap of clods that swells up, with bits thrown
## into the air, and settles again after it has gone. Only for show.

const CLODS := 11
const LINGER := 2.5

var _soil: Material
var _seconds := 1.0


static func create(at: Vector3, soil: Material, seconds: float) -> Burrow:
	var burrow := Burrow.new()
	burrow.position = at
	burrow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	burrow._soil = soil
	burrow._seconds = seconds
	return burrow


func _ready() -> void:
	# Never the state's own generator, which decides spawns.
	var rng := RandomNumberGenerator.new()
	var heap := Node3D.new()
	add_child(heap)
	Shapes.ball(heap, 0.4, Vector3.ZERO, _soil).scale = Vector3(1.0, 0.16, 1.0)
	for i in CLODS:
		var angle := (i + rng.randf() * 0.6) * TAU / CLODS
		var clod := Shapes.box(heap, Vector3.ONE * 0.16, Vector3(cos(angle), 0, sin(angle)) * rng.randf_range(0.32, 0.52), _soil)
		clod.scale = Vector3.ONE * rng.randf_range(0.5, 1.1)
		clod.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	heap.scale = Vector3(0.3, 0.05, 0.3)
	var bits := CPUParticles3D.new()
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.06
	bit.material = _soil
	bits.mesh = bit
	bits.amount = 22
	bits.lifetime = 0.7
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.25
	bits.direction = Vector3.UP
	bits.spread = 38.0
	bits.initial_velocity_min = 1.2
	bits.initial_velocity_max = 3.0
	bits.gravity = Vector3.DOWN * 9.8
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.4
	add_child(bits)
	var life := create_tween()
	life.tween_property(heap, ^"scale", Vector3.ONE, _seconds * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	life.tween_interval(_seconds * 0.35)
	life.tween_callback(bits.set_emitting.bind(false))
	life.tween_interval(LINGER)
	life.tween_property(heap, ^"scale", Vector3(1.1, 0.01, 1.1), 1.0)
	life.tween_callback(queue_free)
