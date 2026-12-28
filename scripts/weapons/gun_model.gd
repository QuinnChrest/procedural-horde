class_name GunModel
extends Node3D
## One gun as seen in the world or in someone's hands. Points along -Z, with the
## grip at zero. It only shows things; it never decides anything.

## Seconds the muzzle flash stays.
const FLASH := 0.045

static var _meshes: Dictionary[StringName, GunShaper] = {}
static var _parts_of: Dictionary[StringName, Dictionary] = {}
static var _flash_material: Dictionary[bool, StandardMaterial3D] = {}

var id := &""
var handling: Dictionary
## Where shots leave, in this node's space.
var muzzle := Vector3.ZERO
var parts: Dictionary[StringName, MeshInstance3D] = {}
## 0 to 1 while reloading, otherwise negative.
var reloading := -1.0
var _pivots: Dictionary[StringName, Vector3] = {}
var _since_shot := 100.0
var _flash: Node3D


## in_hand is for your own view: it never pokes into walls or casts shadows.
static func create(gun: StringName, in_hand := false) -> GunModel:
	var model := GunModel.new()
	model._build(gun, in_hand)
	# Moves its parts before anyone puts their hands on them.
	model.process_priority = -1
	return model


## The space a gun takes up, without its flash or anything that is hidden.
func bounds() -> AABB:
	var result := AABB()
	for part in parts:
		if parts[part].visible:
			var box := parts[part].mesh.get_aabb()
			box.position += _pivots[part]
			result = box if result.size == Vector3.ZERO else result.merge(box)
	return result


func fire() -> void:
	_since_shot = 0.0
	_flash.rotation.z = randf() * TAU
	_flash.scale = Vector3.ONE * randf_range(0.8, 1.15)


func _build(gun: StringName, in_hand: bool) -> void:
	id = gun
	handling = GunDesigns.HANDLING[gun]
	if not _meshes.has(gun):
		_meshes[gun] = GunDesigns.draw(gun)
		_parts_of[gun] = _meshes[gun].finish()
	muzzle = _meshes[gun].muzzle
	for part: StringName in _parts_of[gun]:
		var piece := MeshInstance3D.new()
		piece.name = part
		piece.mesh = _parts_of[gun][part].mesh
		piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for i in piece.mesh.get_surface_count():
			piece.set_surface_override_material(i, GunFinish.material(piece.mesh.surface_get_name(i), in_hand))
		if in_hand:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.layers = Layers.OWN_VIEW
		_pivots[part] = _parts_of[gun][part].pivot
		piece.position = _pivots[part]
		add_child(piece)
		parts[part] = piece
	if parts.has(&"shell"):
		parts[&"shell"].visible = false
	_add_flash(in_hand)


func _process(delta: float) -> void:
	# Checked before time moves on, so even a slow frame shows the flash once.
	_flash.visible = _since_shot < FLASH
	var poses := {}
	_pose(poses, handling.cycle, _cycled())
	if handling.has("spin"):
		# Catches up with a turn owed since the last shot.
		_pose(poses, handling.spin, smoothstep(0.0, 0.12, _since_shot) - 1.0)
	# Comes straight out, and only then tips over with the hand.
	var out := _pulled_out()
	_pose(poses, handling.reload, out, out * out)
	for part: StringName in poses:
		parts[part].position = _pivots[part] + poses[part].move
		parts[part].rotation = poses[part].turn
	if parts.has(&"shell"):
		parts[&"shell"].visible = reloading >= 0.0 and _pulled_out() > 0.02
	_since_shot += delta


static func _pose(poses: Dictionary, motion: Dictionary, amount: float, turned := -1.0) -> void:
	var pose: Dictionary = poses.get_or_add(motion.part, {move = Vector3.ZERO, turn = Vector3.ZERO})
	pose.move += motion.get("move", Vector3.ZERO) * amount
	pose.turn += motion.get("turn", Vector3.ZERO) * (amount if turned < 0.0 else turned)


## How far through its stroke the action is: 0 at rest, 1 fully back.
func _cycled() -> float:
	var time: float = _since_shot - handling.cycle.get("wait", 0.0)
	return sin(PI * time / handling.cycle.time) if time > 0.0 and time < handling.cycle.time else 0.0


## How far out of the gun the magazine or next shell is.
func _pulled_out() -> float:
	if reloading < 0.0:
		return 0.0
	if handling.reload.times > 1:
		# In with one, then back for the next.
		var turn := fposmod(reloading * handling.reload.times, 1.0)
		return 1.0 - smoothstep(0.05, 0.6, turn) + smoothstep(0.7, 1.0, turn)
	return smoothstep(0.1, 0.35, reloading) - smoothstep(0.55, 0.85, reloading)


## Tells how far to tilt the gun over during a reload, from 0 to 1.
func tilt_amount() -> float:
	return 0.0 if reloading < 0.0 else smoothstep(0.0, 0.15, reloading) - smoothstep(0.85, 1.0, reloading)


# --- Where hands go ---

## Places a hand, in this node's space. Up is towards the thumb and -Z is where the
## fingers cross. hand is grip, support or fetch, as in GunDesigns.HANDLING.
func hand_place(hand: StringName) -> Transform3D:
	var spot: Dictionary = handling[hand]
	var turn := Basis(Vector3.RIGHT, -spot.get("slant", 0.0)) * Basis(Vector3.UP, spot.get("yaw", 0.0))
	var place := Transform3D(turn, spot.at)
	var part: StringName = handling.reload.part if hand == &"fetch" else spot.get("part", &"")
	if part == &"":
		return place
	var moved: Transform3D = parts[part].transform * Transform3D(Basis.IDENTITY, -_pivots[part]) * place
	if hand == &"grip":
		# Fingers push a lever round while the wrist tips slightly the other way.
		moved.basis = turn.slerp(moved.basis, -0.2)
	return moved


## How far the left hand has let go to fetch ammunition, from 0 to 1.
func fetching() -> float:
	return 0.0 if reloading < 0.0 else smoothstep(0.0, 0.1, reloading) - smoothstep(0.88, 1.0, reloading)


# --- Muzzle flash ---

func _add_flash(in_hand: bool) -> void:
	_flash = Node3D.new()
	_flash.position = muzzle
	_flash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_flash.visible = false
	add_child(_flash)
	var size: float = handling.flash
	# A star seen from behind, and two streaks seen from the side.
	for turn: Vector3 in [Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(0, PI / 2, 0)]:
		var quad := MeshInstance3D.new()
		quad.mesh = QuadMesh.new()
		quad.mesh.size = Vector2.ONE * size
		quad.material_override = _flash_look(in_hand)
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		quad.rotation = turn
		if in_hand:
			quad.layers = Layers.OWN_VIEW
		if turn != Vector3.ZERO:
			quad.position.z = -size * 0.25
		_flash.add_child(quad)


static func _flash_look(in_hand: bool) -> StandardMaterial3D:
	if not _flash_material.has(in_hand):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_fog = true
		mat.albedo_color = Color(1.0, 0.78, 0.4)
		mat.albedo_texture = _star()
		if in_hand:
			GunFinish.keep_in_front(mat)
		_flash_material[in_hand] = mat
	return _flash_material[in_hand]


static func _star() -> ImageTexture:
	const SIZE := 64
	var image := Image.create_empty(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var from := Vector2(x + 0.5, y + 0.5) / SIZE * 2.0 - Vector2.ONE
			var reach := 0.45 + 0.5 * pow(absf(cos(from.angle() * 2.5)), 3.0)
			var glow := clampf(1.0 - from.length() / reach, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, minf(glow * 1.8, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
