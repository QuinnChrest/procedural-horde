class_name GunModel
extends Node3D
## One gun as seen in the world or in someone's hands. Points along -Z, with the
## grip at zero. It only shows things; it never decides anything.

## Seconds the muzzle flash stays.
const FLASH := 0.045
## Seconds to put everything back after breaking off a reload.
const SETTLE := 0.16
## How fast empties leave a gun that breaks open, in metres a second.
const THROWN := Vector3(0, 1.3, 1.5)
## How far a dropped magazine is seen to fall.
const FALL := 1.5
## Which way the left forearm leads away from a hand at the belt, as others see it and in
## your own view, where the shoulder is nearer.
const FROM_BELT := Vector3(-0.35, 0.6, 0.7)
const FROM_BELT_OWN := Vector3(-0.5, -0.5, 1.04)
## Where the left hand waits when it has let go, from the belt, and its forearm's way there.
const GUARD := Vector3(0, 0.25, -0.12)
const FROM_GUARD := Vector3(-0.5, -0.55, 0.65)
## Moves your own gun into view to load it, by kind of reload.
const LIFT := {&"mag": Vector3(-0.05, 0.075, -0.02), &"shells": Vector3(-0.04, 0.05, 0.0), &"cylinder": Vector3(-0.06, 0.05, 0.02), &"break": Vector3(-0.05, 0.03, 0.02)}
## The same as others see it: in against the chest, and turned less.
const LIFT_SEEN := Vector3(0, -0.03, 0.03)
const TILT_SEEN := 0.6
## How far your own gun rolls over to bring its bolt within reach.
const RACK_TILT := Vector3(0.12, 0.2, 0.35)
const RACK_LIFT := Vector3(-0.02, -0.05, -0.08)

static var _meshes: Dictionary[StringName, GunShaper] = {}
static var _parts_of: Dictionary[StringName, Dictionary] = {}
static var _flash_material: Dictionary[bool, StandardMaterial3D] = {}

var id := &""
var handling: Dictionary
## Where shots leave, in this node's space.
var muzzle := Vector3.ZERO
var parts: Dictionary[StringName, MeshInstance3D] = {}
## 0 to 1 while reloading, otherwise negative. drive keeps it for a moment after a reload
## is broken off, while everything goes back.
var reloading := -1.0
## Whether it was empty when the reload began, and how many seconds the reload takes.
var is_dry := true
var reload_time := 2.0
## Seconds since its owner began to strike with it, or negative.
var striking := -1.0
## Where it is held when nothing is happening to it, and how it is turned.
var rest := Vector3.ZERO
var rest_turn := Vector3.ZERO
## Where fresh ammunition comes from, in the space of whoever holds the gun.
var belt := Vector3(-0.2, -0.62, -0.2)
var _in_view := false
## How much of the reload shows: 1, or less while going back.
var _shown := 1.0
## How far each part is from its place, as a movement in this node's space.
var _motions: Dictionary[StringName, Transform3D] = {}
## The magazine or empties falling away.
var _old: MeshInstance3D
var _pivots: Dictionary[StringName, Vector3] = {}
var _since_shot := 100.0
var _flash: Node3D


## in_hand is for your own view: it never pokes into walls or casts shadows.
static func create(gun: StringName, in_hand := false) -> GunModel:
	var model := GunModel.new()
	model._build(gun, in_hand)
	if not in_hand:
		model.belt = Figure.BELT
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
	_in_view = in_hand
	reload_time = Shop.WEAPONS[gun].reload
	handling = GunDesigns.HANDLING[gun]
	if not _meshes.has(gun):
		_meshes[gun] = GunDesigns.draw(gun)
		_parts_of[gun] = _meshes[gun].finish()
	muzzle = _meshes[gun].muzzle
	for part: StringName in _parts_of[gun]:
		var piece := _add_piece(part, in_hand)
		if part == &"spent":
			_old = piece
			continue
		_pivots[part] = _parts_of[gun][part].pivot
		piece.position = _pivots[part]
		parts[part] = piece
	var load_part: StringName = handling.reload.part
	if _old == null and handling.reload.kind != &"shells":
		_old = _add_piece(load_part, in_hand)
	if _old != null:
		_old.visible = false
	if load_part != &"mag":
		parts[load_part].visible = false
	_add_flash(in_hand)


func _add_piece(part: StringName, in_hand: bool) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = part
	piece.mesh = _parts_of[id][part].mesh
	piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in piece.mesh.get_surface_count():
		piece.set_surface_override_material(i, GunFinish.material(piece.mesh.surface_get_name(i), in_hand))
	if in_hand:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.layers = Layers.OWN_VIEW
	add_child(piece)
	return piece


func _process(delta: float) -> void:
	# Checked before time moves on, so even a slow frame shows the flash once.
	_flash.visible = _since_shot < FLASH
	_move_parts()
	_since_shot += delta


## Follows its owner's reload, given as reloading is. When it is broken off, everything
## goes back rather than jumping.
func drive(progress: float, delta: float) -> void:
	if progress >= 0.0:
		reloading = progress
		_shown = 1.0
	elif reloading >= 0.0:
		_shown -= delta / SETTLE
		if _shown <= 0.0 or reloading > 0.95:
			reloading = -1.0
			_shown = 1.0


## Puts the gun where it is held, moved by whatever is being done with it.
func place(at: Vector3, turn: Vector3) -> void:
	var move := Vector3.ZERO
	var twist := Vector3.ZERO
	if reloading >= 0.0:
		var plan := _plan()
		var up := GunMotion.raised(plan, reloading) * _shown
		var racking := GunMotion.racking(plan, reloading) * _shown
		var knock := GunMotion.knock(plan, reloading, reload_time) * _shown
		var tip := GunMotion.along(plan.get("tip", []), 0.0, reloading) * _shown
		var tilt: Vector3 = handling.reload.tilt
		if _in_view:
			move = LIFT[handling.reload.kind] * up + RACK_LIFT * racking + Vector3(0, 0.014, 0.004) * knock
			twist = tilt.lerp(RACK_TILT, racking) * up + Vector3(0.045, 0, 0.03) * knock + Vector3(0.35, 0, 0) * tip
		else:
			move = LIFT_SEEN * up + Vector3(0, 0.012, 0) * knock
			twist = tilt.lerp(RACK_TILT, racking) * TILT_SEEN * up + Vector3(0.05, 0, 0) * knock + Vector3(0.3, 0, 0) * tip
	if striking >= 0.0:
		var blow := GunMotion.strike_pose(is_pistol(), _in_view, striking)
		move += blow.move
		twist += blow.turn
	transform = Transform3D(Basis.from_euler(turn) * Basis.from_euler(twist), at + move)
	_move_parts()


func is_pistol() -> bool:
	return handling.has("pistol")


func _plan() -> Dictionary:
	return GunMotion.plan(handling, is_dry)


func _move_parts() -> void:
	var poses := {}
	_pose(poses, handling.cycle, _cycled())
	if handling.has("spin"):
		# Catches up with a turn owed since the last shot.
		_pose(poses, handling.spin, smoothstep(0.0, 0.12, _since_shot) - 1.0)
	var plan := _plan()
	var swung := 0.0
	if handling.has("open"):
		swung = GunMotion.along(plan.open, 0.0, reloading) * _shown
		_pose(poses, handling.open, swung)
	var rack: Dictionary = handling.get("rack", {})
	if reloading >= 0.0 and is_dry:
		var back := GunMotion.pulled(plan, reloading)
		if rack.has("lock") and reloading < plan.pull[1]:
			back = maxf(back, rack.lock * smoothstep(0.0, 0.03, reloading))
		if rack.has("part"):
			_pose(poses, rack, back * _shown)
		elif not rack.is_empty() or handling.reload.kind == &"shells":
			_pose(poses, handling.cycle, back * _shown)
	for part: StringName in poses:
		_motions[part] = Transform3D(Basis.from_euler(poses[part].turn), _pivots[part] + poses[part].move) * Transform3D(Basis.IDENTITY, -_pivots[part])
	var part: StringName = handling.reload.part
	var opened: Transform3D = _motions.get(handling.open.part, Transform3D.IDENTITY) if handling.has("open") else Transform3D.IDENTITY
	if reloading >= 0.0:
		_carry_load(plan, opened)
	elif part != &"mag" or not poses.has(part):
		_motions[part] = opened
	if part != &"mag":
		parts[part].visible = reloading >= 0.0 and GunMotion.is_load_seen(plan, reloading, handling.reload.times) and _shown == 1.0
	else:
		parts[part].visible = reloading < 0.0 or _shown < 1.0 or GunMotion.is_load_seen(plan, reloading, 1)
	for name in _motions:
		parts[name].transform = _motions[name] * Transform3D(Basis.IDENTITY, _pivots[name])
	_drop_old(plan, opened)


## Moves the new ammunition between the belt and the gun.
func _carry_load(plan: Dictionary, opened: Transform3D) -> void:
	var motion: Dictionary = handling.reload
	var out := GunMotion.load_at(plan, reloading, motion.times)
	var pivot := _pivots[motion.part]
	# Comes straight out, and only then tips over with the hand.
	var near := minf(out, 1.0)
	var clear := opened * Transform3D(Basis.from_euler(motion.get("turn", Vector3.ZERO) * near * near), pivot + motion.move * near) * Transform3D(Basis.IDENTITY, -pivot)
	if out > 1.0:
		clear = clear.interpolate_with(_at_belt(handling.fetch, Vector3.ZERO, FROM_BELT_OWN if _in_view else FROM_BELT) * _spot_place(handling.fetch).affine_inverse(), out - 1.0)
	_motions[motion.part] = Transform3D.IDENTITY.interpolate_with(clear, _shown) if _shown < 1.0 else clear


## Where the left hand is when its wrist is at the belt, in this node's space, with the
## forearm leading away in the given direction.
func _at_belt(spot: Dictionary, above: Vector3, lead: Vector3) -> Transform3D:
	var hand := _spot_place(spot).basis
	var joint := Outfits.wrist(Arms.LEFT, spot)
	hand = Basis(Quaternion((hand * (joint.along as Vector3)).normalized(), lead.normalized())) * hand
	return transform.affine_inverse() * Transform3D(hand, belt + above - hand * joint.at)


func _drop_old(plan: Dictionary, opened: Transform3D) -> void:
	if _old == null:
		return
	var time: float = (reloading - plan.drop) * reload_time if plan.has("drop") and reloading >= 0.0 else -1.0
	var fallen := 4.9 * time * time
	_old.visible = time >= 0.0 and fallen < FALL and _shown == 1.0
	if not _old.visible:
		return
	# Straight down, whichever way the gun and its owner are turned.
	var turned := global_basis.orthonormalized().inverse() if is_inside_tree() else basis.inverse()
	var fall := turned * Vector3.DOWN * fallen
	var middle := opened * _old.mesh.get_aabb().get_center()
	var tumble := Basis(Vector3.RIGHT, time * (-7.0 if handling.reload.kind == &"break" else 1.6))
	if handling.reload.kind == &"break":
		fall += THROWN * time
	elif handling.reload.kind == &"cylinder":
		fall += Vector3(0, 0, 0.7) * time
	_old.transform = Transform3D(Basis.IDENTITY, middle + fall) * Transform3D(tumble, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -middle) * opened


static func _pose(poses: Dictionary, motion: Dictionary, amount: float) -> void:
	var pose: Dictionary = poses.get_or_add(motion.part, {move = Vector3.ZERO, turn = Vector3.ZERO})
	pose.move += motion.get("move", Vector3.ZERO) * amount
	pose.turn += motion.get("turn", Vector3.ZERO) * amount


## How far through its stroke the action is: 0 at rest, 1 fully back.
func _cycled() -> float:
	var time: float = _since_shot - handling.cycle.get("wait", 0.0)
	return sin(PI * time / handling.cycle.time) if time > 0.0 and time < handling.cycle.time else 0.0


## How far its owner is taken up with it instead of aiming, from 0 to 1.
func busy() -> float:
	var up := GunMotion.raised(_plan(), reloading) * _shown if reloading >= 0.0 else 0.0
	return maxf(up, minf(GunMotion.strike(striking).dot(Vector3.ONE), 1.0))


## How far its owner is bent over it to reload, from 0 to 1.
func loading() -> float:
	return GunMotion.raised(_plan(), reloading) * _shown if reloading >= 0.0 else 0.0


# --- Where hands go ---

## Places a hand, in this node's space. Up is towards the thumb and -Z is where the
## fingers cross. hand is one of the places in GunDesigns.HANDLING, or free for a left
## hand that has let go.
func hand_place(hand: StringName) -> Transform3D:
	if hand == &"free":
		return _at_belt(handling.support, GUARD, FROM_GUARD)
	var spot: Dictionary = handling[hand]
	var place := _spot_place(spot)
	var part: StringName = spot.get("part", &"")
	match hand:
		&"fetch":
			part = handling.reload.part
		&"swing":
			part = handling.open.part
		&"rack":
			part = spot.get("part", handling.cycle.part)
	if part == &"":
		return place
	var moved: Transform3D = _motions.get(part, Transform3D.IDENTITY) * place
	if hand == &"grip":
		# Fingers push a lever round while the wrist tips slightly the other way.
		moved.basis = place.basis.slerp(moved.basis, -0.2)
	elif hand == &"rack":
		# The hand drags a bolt without turning over with it.
		moved.basis = place.basis
	return moved


static func _spot_place(spot: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -spot.get("slant", 0.0)) * Basis(Vector3.UP, spot.get("yaw", 0.0)), spot.at)


## What a hand is closed around at one of those places.
func hand_grip(hand: StringName) -> Dictionary:
	return handling.support if hand == &"free" else handling[hand]


## The places a hand is going between, as [place, how far it has come from the last one].
func grasps(side: int) -> Array:
	var home: StringName = &"support" if side == Arms.LEFT else &"grip"
	var result := [[home, 1.0]]
	if reloading >= 0.0:
		var track: Array = _plan().get("left" if side == Arms.LEFT else "right", [])
		for move: Array in track:
			if reloading > move[0]:
				result.append([move[2] if move[2] != &"rack" or is_dry else home, smoothstep(move[0], move[1], reloading)])
		if _shown < 1.0:
			result.append([home, 1.0 - smoothstep(0.0, 1.0, _shown)])
	if side == Arms.LEFT and is_pistol() and striking >= 0.0:
		var away := smoothstep(0.0, GunMotion.LANDS, striking) - smoothstep(GunMotion.FOLLOWS, GunMotion.STRIKE_TIME, striking)
		if away > 0.0:
			result.append([&"free", away])
	return result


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
