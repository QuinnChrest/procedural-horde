class_name Outfits
extends RefCounted
## What characters wear, and the shape of each piece of them.
##
## A body is made of separate stiff pieces. Limbs hang down from their joint, and
## everyone faces -Z. Figure and Arms put the pieces in place.

const UPPER_ARM := 0.28
const FOREARM := 0.26
## Legs are drawn shorter than they are worn. The extra keeps knees bent when standing,
## which leaves enough leg for a long step.
const LEG_STRETCH := 1.05
const THIGH := 0.41 * LEG_STRETCH
const SHIN := 0.39 * LEG_STRETCH
const ANKLE := 0.08
const FINGER := 0.0115

const LEATHER := Color(0.2, 0.13, 0.08)
const GLOVE := Color(0.17, 0.16, 0.16)
const RUBBER := Color(0.09, 0.09, 0.1)
const FLESH := Color(0.36, 0.05, 0.045)
const BONE := Color(0.8, 0.74, 0.6)
const BRAIN := Color(0.56, 0.24, 0.24)

## sleeves and legs list left then right: long, short, torn or bare.
## over is worn on top: bib, jacket, tie, vest or hood. head: hair, bald, long or cap.
const ZOMBIES: Array[Dictionary] = [
	{name = "farmer", skin = Color(0.45, 0.55, 0.36), shirt = Color(0.58, 0.2, 0.16), trousers = Color(0.22, 0.3, 0.44), shoes = LEATHER,
		over = &"bib", trim = Color(0.22, 0.3, 0.44), sleeves = [&"long", &"torn"], legs = [&"boot", &"boot"], head = &"bald", hair = Color(0.3, 0.26, 0.2)},
	{name = "clerk", skin = Color(0.52, 0.56, 0.44), shirt = Color(0.72, 0.72, 0.66), trousers = Color(0.2, 0.2, 0.24), shoes = Color(0.1, 0.09, 0.09),
		over = &"tie", trim = Color(0.5, 0.12, 0.12), sleeves = [&"torn", &"long"], legs = [&"long", &"torn"], head = &"hair", hair = Color(0.16, 0.12, 0.1)},
	{name = "drifter", skin = Color(0.4, 0.5, 0.42), shirt = Color(0.33, 0.37, 0.4), trousers = Color(0.36, 0.31, 0.24), shoes = Color(0.55, 0.53, 0.48),
		over = &"hood", trim = Color(0.33, 0.37, 0.4), sleeves = [&"long", &"long"], legs = [&"torn", &"long"], head = &"hair", hair = Color(0.1, 0.09, 0.09)},
	{name = "biker", skin = Color(0.5, 0.52, 0.4), shirt = Color(0.6, 0.57, 0.5), trousers = Color(0.18, 0.21, 0.29), shoes = RUBBER,
		over = &"jacket", trim = Color(0.24, 0.16, 0.12), sleeves = [&"long", &"long"], legs = [&"boot", &"boot"], head = &"long", hair = Color(0.33, 0.2, 0.1)},
	{name = "neighbour", skin = Color(0.47, 0.57, 0.42), shirt = Color(0.68, 0.52, 0.2), trousers = Color(0.3, 0.33, 0.27), shoes = LEATHER,
		over = &"", trim = Color(0.68, 0.52, 0.2), sleeves = [&"short", &"short"], legs = [&"long", &"bare"], head = &"long", hair = Color(0.45, 0.42, 0.38)},
	{name = "hunter", skin = Color(0.42, 0.5, 0.35), shirt = Color(0.4, 0.33, 0.24), trousers = Color(0.3, 0.31, 0.2), shoes = LEATHER,
		over = &"vest", trim = Color(0.68, 0.3, 0.1), sleeves = [&"bare", &"long"], legs = [&"boot", &"boot"], head = &"bald", hair = Color(0.3, 0.26, 0.2)},
]

static var _dressed: Dictionary[String, Dictionary] = {}
static var _hands: Dictionary[Array, ArrayMesh] = {}


static func zombie(id: int) -> Dictionary:
	return ZOMBIES[id % ZOMBIES.size()]


## Which arm a zombie has lost, or -1. Two in seven have: seven shares no factor with the
## number of outfits or of walks, so any outfit and any walk can turn up with either.
static func lost_arm(id: int) -> int:
	match posmod(id, 7):
		2:
			return Arms.LEFT
		5:
			return Arms.RIGHT
	return -1


## Everyone in a run gets their own colour of jacket and cap. place is 0 to 3, the
## order they joined in, and not the peer id, which is random.
static func player(place: int) -> Dictionary:
	var hues: Array[float] = [0.36, 0.76, 0.1, 0.55]
	var color := Color.from_hsv(hues[posmod(place, hues.size())], 0.55, 0.42)
	var skins: Array[Color] = [Color(0.86, 0.65, 0.5), Color(0.55, 0.37, 0.26), Color(0.73, 0.52, 0.37), Color(0.92, 0.73, 0.6)]
	return {name = "player%d" % posmod(place, hues.size()), skin = skins[posmod(place, skins.size())], shirt = Color(0.82, 0.8, 0.74), trousers = Color(0.27, 0.27, 0.24), shoes = LEATHER,
		over = &"jacket", trim = color, sleeves = [&"long", &"long"], legs = [&"boot", &"boot"], head = &"cap", hair = Color(0.2, 0.14, 0.1), alive = true}


## Makes every zombie outfit up front, so the first of each does not cause a hitch.
static func prepare() -> void:
	for outfit in ZOMBIES:
		pieces(outfit)


## Piece name to mesh. Paired pieces end in _l and _r.
static func pieces(outfit: Dictionary) -> Dictionary:
	if not _dressed.has(outfit.name):
		var result := {}
		result.hips = _finish(_hips, outfit, 0)
		result.chest = _finish(_chest, outfit, 0)
		result.head = _finish(_head, outfit, 0)
		_add_eyes(result.head, outfit)
		if not outfit.has("alive"):
			_split_head(result, outfit)
		for side in 2:
			var end: String = ["_l", "_r"][side]
			result["upper_arm" + end] = _finish(_upper_arm, outfit, side)
			result["stump" + end] = _finish(_stump, outfit, side)
			result["forearm" + end] = _finish(_forearm, outfit, side)
			result["thigh" + end] = _finish(_thigh, outfit, side, LEG_STRETCH)
			result["shin" + end] = _finish(_shin, outfit, side, LEG_STRETCH)
			result["foot" + end] = _finish(_foot, outfit, side)
			result["hand" + end] = _finish(_open_hand, outfit, side)
		_dressed[outfit.name] = result
	return _dressed[outfit.name]


static func _shaper(outfit: Dictionary) -> BodyShaper:
	var shaper := BodyShaper.new()
	shaper.grime = 0.0 if outfit.has("alive") else 0.075
	shaper.grime_seed = float(hash(outfit.name) % 97)
	return shaper


static func _finish(draw: Callable, outfit: Dictionary, side: int, stretch := 1.0) -> ArrayMesh:
	var shaper := _shaper(outfit)
	# Left pieces are drawn as right ones and turned over.
	shaper.mirrored = side == 0
	draw.call(shaper, outfit, side)
	shaper.lengthen(stretch)
	var mesh := ArrayMesh.new()
	shaper.commit(mesh, BodyShaper.material(false))
	return mesh


static func _sleeve_color(outfit: Dictionary) -> Color:
	return outfit.trim if outfit.over in [&"jacket", &"hood"] else outfit.shirt


# --- Body and clothes ---

static func _hips(s: BodyShaper, o: Dictionary, _side: int) -> void:
	s.loft([[0.08, 0.145, 0.1], [0.0, 0.165, 0.115], [-0.08, 0.172, 0.122], [-0.15, 0.1, 0.085]], o.trousers, 8)
	if o.over != &"jacket":
		return
	s.loft([[0.055, 0.166, 0.12], [0.02, 0.17, 0.123]], LEATHER, 8)
	s.box(Vector3(0.045, 0.036, 0.014), Transform3D(Basis.IDENTITY, Vector3(0, 0.037, -0.113)), Color(0.62, 0.54, 0.34))


## Turns about the waist.
static func _chest(s: BodyShaper, o: Dictionary, _side: int) -> void:
	var dead := not o.has("alive")
	var torn := 0.05 if dead else 0.0
	s.loft([[0.4, 0.062, 0.064, 0, 0.01], [0.53, 0.05, 0.055, 0, -0.01]], o.skin, 6)
	# Tucked in under a jacket, so that it does not show through.
	var slim := 0.9 if o.over == &"jacket" else 1.0
	s.loft([[0.465, 0.085 * slim, 0.07, 0, 0.01], [0.42, 0.17 * slim, 0.1], [0.34, 0.205 * slim, 0.125], [0.21, 0.19 * slim, 0.125], [0.08, 0.163 * slim, 0.112], [-0.02, 0.168 * slim, 0.118]], o.shirt, 8)
	if o.over == &"jacket":
		# Two halves hanging open over the shirt.
		for x: float in [-1.0, 1.0]:
			s.loft([[0.475, 0.05, 0.075, 0.06 * x, 0.012], [0.42, 0.095, 0.112, 0.1 * x, 0.004], [0.33, 0.1, 0.142, 0.122 * x, 0.004], [0.19, 0.095, 0.143, 0.115 * x, 0.004],
					[0.06, 0.09, 0.132, 0.105 * x, 0.006], [-0.1, 0.1, 0.146, 0.112 * x, 0.006]], o.trim, 6, Transform3D.IDENTITY, torn)
			s.box(Vector3(0.06, 0.012, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.125 * x, 0.27, -0.128)), o.trim.darkened(0.35))
		# The back, which joins them.
		s.loft([[0.47, 0.1, 0.045, 0, 0.04], [0.41, 0.19, 0.08, 0, 0.045], [0.33, 0.222, 0.1, 0, 0.05], [0.19, 0.214, 0.105, 0, 0.055], [0.06, 0.2, 0.1, 0, 0.055], [-0.09, 0.214, 0.11, 0, 0.055]], o.trim, 8)
		s.loft([[0.45, 0.098, 0.082, 0, 0.012], [0.515, 0.088, 0.078, 0, 0.02]], o.trim.darkened(0.2), 8)
	else:
		var hem: Color = o.shirt if o.over != &"hood" else o.trim
		if o.over != &"bib":
			s.loft([[0.07, 0.166, 0.115], [-0.02, 0.18, 0.13], [-0.12, 0.192, 0.142]], hem, 10, Transform3D.IDENTITY, torn)
	match o.over:
		&"bib":
			s.loft([[-0.03, 0.178, 0.13], [0.1, 0.174, 0.124]], o.trim, 8)
			s.box(Vector3(0.2, 0.19, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.04), Vector3(0, 0.19, -0.125)), o.trim)
			s.box(Vector3(0.1, 0.07, 0.012), Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -0.138)), o.trim.lightened(0.12))
			for x: float in [-1.0, 1.0]:
				s.tube([Vector3(0.08 * x, 0.27, -0.128), Vector3(0.095 * x, 0.36, -0.118), Vector3(0.09 * x, 0.452, -0.02), Vector3(0.085 * x, 0.4, 0.095), Vector3(0.05 * x, 0.1, 0.12)],
						[0.018, 0.018, 0.018, 0.018, 0.018], o.trim, 4)
				s.box(Vector3(0.024, 0.024, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.08 * x, 0.275, -0.144)), Color(0.7, 0.6, 0.35))
		&"tie":
			s.box(Vector3(0.035, 0.03, 0.022), Transform3D(Basis.IDENTITY, Vector3(0, 0.425, -0.09)), o.trim)
			s.loft([[0.42, 0.014, 0.008, 0, -0.095], [0.33, 0.022, 0.008, 0.004, -0.128], [0.14, 0.032, 0.008, 0.014, -0.128], [0.09, 0.004, 0.006, 0.018, -0.124]], o.trim, 4)
		&"vest":
			for x: float in [-1.0, 1.0]:
				s.loft([[0.455, 0.05, 0.085, 0.09 * x, 0.004], [0.34, 0.082, 0.142, 0.115 * x, 0.002], [0.18, 0.09, 0.143, 0.112 * x, 0.002], [0.0, 0.09, 0.136, 0.106 * x, 0.004]], o.trim, 6)
				s.box(Vector3(0.075, 0.06, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.115 * x, 0.13, -0.137)), o.trim.darkened(0.3))
			s.loft([[0.42, 0.16, 0.04, 0, 0.08], [0.0, 0.15, 0.04, 0, 0.1]], o.trim, 6)
		&"hood":
			s.loft([[0.47, 0.1, 0.085, 0, 0.012], [0.415, 0.185, 0.115], [0.33, 0.218, 0.14], [0.2, 0.204, 0.14], [0.06, 0.18, 0.128]], o.trim, 8)
			s.box(Vector3(0.21, 0.1, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, 0.08, -0.126)), o.trim.darkened(0.15))
			s.loft([[0.4, 0.11, 0.06, 0, 0.1], [0.47, 0.125, 0.085, 0, 0.075], [0.52, 0.1, 0.075, 0, 0.055]], o.trim.darkened(0.12), 6)
	if o.over in [&"", &"bib", &"tie", &"vest"]:
		s.loft([[0.44, 0.1, 0.085, 0, 0.008], [0.495, 0.078, 0.074, 0, 0.012]], o.shirt.lightened(0.08), 8)


## Turns about the top of the neck. The chin is just above zero.
static func _head(s: BodyShaper, o: Dictionary, _side: int) -> void:
	var dead := not o.has("alive")
	s.loft([[0.012, 0.036, 0.034, 0, -0.052], [0.05, 0.062, 0.076, 0, -0.024], [0.11, 0.077, 0.097, 0, -0.01], [0.17, 0.079, 0.1, 0, 0.0], [0.22, 0.062, 0.082, 0, 0.004], [0.245, 0.03, 0.04, 0, 0.006]], o.skin, 8)
	s.loft([[0.075, 0.018, 0.016, 0, -0.106], [0.13, 0.009, 0.01, 0, -0.1]], o.skin, 4)
	for x: float in [-1.0, 1.0]:
		s.loft([[0.085, 0.01, 0.014, 0.076 * x, 0.004], [0.13, 0.013, 0.022, 0.081 * x, 0.008]], o.skin.darkened(0.08), 5)
	# A brow, so the eyes sit in shadow.
	s.box(Vector3(0.086, 0.012, 0.018), Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 0.146, -0.093)), o.skin.darkened(0.12) if o.head != &"hair" else o.hair)
	if dead:
		s.box(Vector3(0.052, 0.024, 0.014), Transform3D(Basis(Vector3.BACK, 0.08), Vector3(0.004, 0.046, -0.089)), Color(0.12, 0.02, 0.02))
	else:
		s.box(Vector3(0.036, 0.007, 0.01), Transform3D(Basis.IDENTITY, Vector3(0, 0.051, -0.092)), o.skin.darkened(0.35))
	match o.head:
		&"hair":
			s.loft([[0.1, 0.076, 0.055, 0, 0.05], [0.16, 0.088, 0.09, 0, 0.02], [0.2, 0.08, 0.1, 0, 0.0], [0.24, 0.055, 0.07, 0, 0.0], [0.257, 0.02, 0.03, 0, 0.0]], o.hair, 7)
		&"long":
			s.loft([[0.015, 0.07, 0.028, 0, 0.07], [0.06, 0.09, 0.05, 0, 0.055], [0.16, 0.09, 0.09, 0, 0.022], [0.21, 0.078, 0.095, 0, 0.004], [0.255, 0.03, 0.04, 0, 0.002]], o.hair, 7)
		&"cap":
			s.loft([[0.075, 0.074, 0.045, 0, 0.055], [0.17, 0.084, 0.085, 0, 0.022]], o.hair, 7)
			s.loft([[0.162, 0.09, 0.112, 0, 0.0], [0.205, 0.087, 0.107, 0, 0.002], [0.25, 0.06, 0.075, 0, 0.006], [0.268, 0.02, 0.025, 0, 0.008]], o.trim, 8)
			s.loft([[0.0, 0.078, 0.008, 0, 0.0], [0.05, 0.075, 0.008, 0, -0.004], [0.085, 0.045, 0.006, 0, -0.012]], o.trim.darkened(0.25), 6,
					Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.17, -0.09)))


## The two halves of a head that has been shot open, and what is left between them.
static func _split_head(result: Dictionary, o: Dictionary) -> void:
	var whole := _shaper(o)
	# As _finish draws it, or the stains would jump to the other side.
	whole.mirrored = true
	_head(whole, o, 0)
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var s := whole.half(way, Vector3(0, 0.13, -0.005), BONE, FLESH)
		s.loft([[0.105, 0.016, 0.03, 0.002 * way, 0.01], [0.135, 0.027, 0.056, 0.004 * way, 0.0], [0.17, 0.029, 0.062, 0.004 * way, 0.004], [0.205, 0.02, 0.042, 0.002 * way, 0.006]], BRAIN, 6)
		var mesh := ArrayMesh.new()
		s.commit(mesh, BodyShaper.material(false))
		_add_eyes(mesh, o, [way])
		result["head" + ["_l", "_r"][side]] = mesh
	var s := BodyShaper.new()
	s.loft([[-0.01, 0.04, 0.045, 0, -0.01], [0.03, 0.05, 0.06, 0, -0.018], [0.065, 0.03, 0.045, 0, -0.012]], FLESH, 7, Transform3D.IDENTITY, 0.03)
	s.tube([Vector3(0, 0, 0.012), Vector3(0.004, 0.05, 0.014), Vector3(-0.003, 0.085, 0.01)], [0.015, 0.014, 0.008], BONE)
	result.head_stump = ArrayMesh.new()
	s.commit(result.head_stump, BodyShaper.material(false))


static func _add_eyes(mesh: ArrayMesh, o: Dictionary, sides: Array = [-1.0, 1.0]) -> void:
	var s := BodyShaper.new()
	var dead := not o.has("alive")
	for x: float in sides:
		var size := Vector3(0.026, 0.016, 0.012) if dead else Vector3(0.016, 0.014, 0.01)
		s.box(size, Transform3D(Basis(Vector3.BACK, 0.18 * x if dead else 0.0), Vector3(0.032 * x, 0.126, -0.099)), Color(1.0, 0.5, 0.12) if dead else Color(0.07, 0.06, 0.06))
	s.commit(mesh, BodyShaper.glow_material() if dead else BodyShaper.material(false))


static func _upper_arm(s: BodyShaper, o: Dictionary, side: int) -> void:
	var color := _sleeve_color(o)
	var sleeve: StringName = o.sleeves[side]
	if sleeve in [&"long", &"torn"]:
		s.loft([[0.042, 0.034, 0.038, -0.012], [0.014, 0.06, 0.064, -0.005], [-0.06, 0.064, 0.066], [-0.2, 0.052, 0.055], [-0.3, 0.046, 0.05]], color, 6)
		return
	s.loft([[0.03, 0.03, 0.035], [0.008, 0.05, 0.054], [-0.1, 0.05, 0.052], [-0.22, 0.042, 0.044], [-0.295, 0.038, 0.04]], o.skin, 6)
	if sleeve == &"short":
		s.loft([[0.042, 0.034, 0.038, -0.012], [0.014, 0.06, 0.064, -0.005], [-0.06, 0.066, 0.068], [-0.15, 0.072, 0.074]], color, 6, Transform3D.IDENTITY, 0.02)
	else:
		s.loft([[0.042, 0.034, 0.038, -0.012], [0.014, 0.06, 0.064, -0.005], [-0.03, 0.068, 0.07]], color, 6, Transform3D.IDENTITY, 0.05)


## What is left of an upper arm that was torn off: a ragged sleeve, flesh and bone.
static func _stump(s: BodyShaper, o: Dictionary, _side: int) -> void:
	s.loft([[0.03, 0.03, 0.035], [0.008, 0.05, 0.054], [-0.09, 0.05, 0.052], [-0.125, 0.046, 0.048]], o.skin, 6)
	s.loft([[-0.105, 0.05, 0.052], [-0.15, 0.043, 0.045], [-0.172, 0.022, 0.026, 0.008, 0.004]], FLESH, 6, Transform3D.IDENTITY, 0.02)
	s.loft([[-0.15, 0.015, 0.015, 0.004, 0], [-0.2, 0.013, 0.012, 0.006, 0], [-0.225, 0.004, 0.006, 0.013, 0.004]], BONE, 5)
	s.loft([[0.042, 0.034, 0.038, -0.012], [0.014, 0.06, 0.064, -0.005], [-0.05, 0.065, 0.067], [-0.105, 0.068, 0.07]], _sleeve_color(o), 6, Transform3D.IDENTITY, 0.05)


static func _forearm(s: BodyShaper, o: Dictionary, side: int) -> void:
	var color := _sleeve_color(o)
	match o.sleeves[side]:
		&"long":
			# Gloves reach into the sleeve, and end round so that a bent wrist has no gap.
			s.loft([[-0.2, 0.031, 0.029], [-0.26, 0.031, 0.029], [-0.28, 0.018, 0.017]], GLOVE if o.has("alive") else o.skin, 6)
			s.loft([[0.03, 0.04, 0.043], [-0.01, 0.051, 0.053], [-0.1, 0.05, 0.05], [-0.21, 0.043, 0.041]], color, 6)
			s.loft([[-0.195, 0.048, 0.046], [-0.238, 0.05, 0.048]], color.darkened(0.2), 6)
			return
		&"torn":
			s.loft([[0.03, 0.04, 0.043], [-0.01, 0.051, 0.053], [-0.09, 0.056, 0.056]], color, 6, Transform3D.IDENTITY, 0.07)
	s.loft([[0.025, 0.034, 0.037], [-0.03, 0.044, 0.044], [-0.1, 0.042, 0.04], [-0.2, 0.031, 0.028], [-0.27, 0.026, 0.024]], o.skin, 6)


static func _thigh(s: BodyShaper, o: Dictionary, _side: int) -> void:
	s.loft([[0.05, 0.06, 0.07], [0.0, 0.088, 0.1], [-0.12, 0.088, 0.098], [-0.28, 0.071, 0.078], [-0.4, 0.062, 0.068], [-0.44, 0.045, 0.05]], o.trousers, 7)
	if o.has("alive"):
		s.box(Vector3(0.022, 0.11, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.078, -0.2, 0.0)), o.trousers.darkened(0.18))


static func _shin(s: BodyShaper, o: Dictionary, side: int) -> void:
	var leg: StringName = o.legs[side]
	match leg:
		&"long":
			s.loft([[0.04, 0.05, 0.055], [-0.01, 0.063, 0.068], [-0.12, 0.064, 0.072, 0, 0.01], [-0.28, 0.062, 0.068, 0, 0.004], [-0.385, 0.07, 0.078]], o.trousers, 7, Transform3D.IDENTITY, 0.02)
			return
		&"boot":
			s.loft([[0.04, 0.05, 0.055], [-0.01, 0.063, 0.068], [-0.1, 0.066, 0.074, 0, 0.01], [-0.19, 0.068, 0.074, 0, 0.006]], o.trousers, 7)
			s.loft([[-0.16, 0.066, 0.072, 0, 0.008], [-0.2, 0.064, 0.07, 0, 0.008], [-0.32, 0.052, 0.058], [-0.41, 0.052, 0.062]], [o.shoes.lightened(0.1), o.shoes], 7)
			return
		&"torn":
			s.loft([[0.04, 0.05, 0.055], [-0.01, 0.063, 0.068], [-0.12, 0.068, 0.075, 0, 0.01], [-0.2, 0.074, 0.08, 0, 0.006]], o.trousers, 8, Transform3D.IDENTITY, 0.1)
		&"bare":
			s.loft([[0.06, 0.062, 0.068], [-0.01, 0.072, 0.077], [-0.05, 0.074, 0.08]], o.trousers, 8, Transform3D.IDENTITY, 0.05)
	s.loft([[0.03, 0.045, 0.05], [-0.02, 0.05, 0.055], [-0.12, 0.053, 0.062, 0, 0.012], [-0.26, 0.038, 0.043, 0, 0.004], [-0.4, 0.034, 0.038]], o.skin, 6)
	s.loft([[-0.3, 0.042, 0.047], [-0.4, 0.044, 0.05]], Color(0.6, 0.58, 0.52), 6)


## Turns about the ankle. The sole is ANKLE below.
static func _foot(s: BodyShaper, o: Dictionary, _side: int) -> void:
	var forward := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
	s.loft([[-0.075, 0.035, 0.035, 0, -0.03], [-0.03, 0.05, 0.055, 0, -0.014], [0.04, 0.05, 0.05, 0, -0.026], [0.12, 0.052, 0.032, 0, -0.044], [0.185, 0.036, 0.018, 0, -0.054]], o.shoes, 6, forward)
	s.loft([[-0.078, 0.05, 0.02, 0, -0.066], [0.06, 0.062, 0.02, 0, -0.066], [0.13, 0.064, 0.02, 0, -0.066], [0.188, 0.044, 0.016, 0, -0.063]], o.shoes.darkened(0.5), 4, forward)


## A reaching hand with crooked fingers. Hangs down from the wrist, palm facing back.
static func _open_hand(s: BodyShaper, o: Dictionary, _side: int) -> void:
	s.loft([[0.02, 0.025, 0.022], [-0.03, 0.038, 0.019], [-0.085, 0.042, 0.016]], o.skin, 6)
	var tip: Color = o.skin.darkened(0.45) if not o.has("alive") else o.skin
	for i in 4:
		var x := -0.03 + i * 0.02
		var length: float = [0.05, 0.062, 0.066, 0.055][i]
		s.tube([Vector3(x, -0.08, 0), Vector3(x * 1.2, -0.08 - length * 0.6, -0.004), Vector3(x * 1.25, -0.08 - length * 1.1, 0.022)], [0.0105, 0.0095, 0.006], [o.skin, tip], 4)
	s.tube([Vector3(-0.026, -0.025, 0.004), Vector3(-0.056, -0.06, 0.012), Vector3(-0.058, -0.095, 0.022)], [0.013, 0.012, 0.007], [o.skin, tip], 4)


# --- Hands around a gun ---
#
# Real wrists work within about 40 degrees forwards and back and 30 sideways. So each
# hand is shaped with its heel where the forearm really comes from: behind a handle and
# a little below it, or behind and below a barrel, never square to the side of it.

## How a hand joins the forearm, in the hand's own space: where, and which way the
## forearm leads when the wrist is straight.
static func wrist(side: int, grip: Dictionary) -> Dictionary:
	var w: float = grip.width / 2
	var d: float = grip.depth / 2
	var heel: Vector3
	var along: Vector3
	match grip.get("kind", &"fist"):
		&"cradle":
			heel = _cradle_heel(w, d)
			along = Vector3(0.62, -0.3, 0.75)
		&"top":
			heel = Vector3(d * 0.5 + 0.036, w + 0.018, 0.03)
			along = Vector3(0.7, -0.25, 0.66)
		&"over":
			heel = Vector3(w + 0.016, -0.02, d * 0.5)
			along = Vector3(0.35, -0.6, 1.0)
		_:
			heel = Vector3(w * 0.6 + 0.01, -0.012, d + 0.006)
			along = Vector3(0.22, -grip.get("drop", 0.5), 1.0)
	along = along.normalized()
	var turn := Vector3(1.0 if side == 1 else -1.0, 1, 1)
	return {at = (heel + along * 0.058) * turn, along = along * turn, heel = heel * turn}


static func _cradle_heel(w: float, d: float) -> Vector3:
	return Vector3(d * 0.5 + 0.036, -w - 0.026, 0.036)


## A hand closed around something width by depth thick. The kinds are:
## fist, around a handle that stands along Y, with the palm on the hand's own side, the
## fingers crossing in front and the thumb over the back; over, the same but on top of
## the other hand, with its thumb pointing forward; cradle, under a barrel along Z,
## where width is its height; and top, over a slide or a bolt from above, measured alike.
## With trigger, the first finger reaches forward.
static func closed_hand(outfit: Dictionary, side: int, grip: Dictionary, trigger: bool, in_hand: bool) -> ArrayMesh:
	var kind: StringName = grip.get("kind", &"fist")
	var key := [outfit.name, side, grip.width, grip.depth, grip.get("drop", 0.5), kind, trigger, in_hand]
	if not _hands.has(key):
		var s := BodyShaper.new()
		s.mirrored = side == 0
		s.wobble = 0.0015
		var joint := wrist(1, grip)
		if kind == &"cradle":
			_cradle(s, outfit.skin, grip.width / 2, grip.depth / 2, joint)
		elif kind == &"top":
			_top(s, outfit.skin, grip.width / 2, grip.depth / 2, joint)
		else:
			_fist(s, outfit.skin, grip.width / 2, grip.depth / 2, joint, kind == &"over", trigger)
		# The heel of the hand, narrowing into the wrist.
		s.tube([joint.heel - joint.along * 0.012, joint.heel + joint.along * 0.02, joint.at + joint.along * 0.014], [0.035, 0.034, 0.029], GLOVE, 6)
		var mesh := ArrayMesh.new()
		s.commit(mesh, BodyShaper.material(in_hand))
		_hands[key] = mesh
	return _hands[key]


static func _fist(s: BodyShaper, skin: Color, w: float, d: float, _joint: Dictionary, over: bool, trigger: bool) -> void:
	# The back of the hand, from the heel round to the knuckles.
	s.loft([[-0.05, 0.013, d * 0.7 + 0.014, w + 0.012, 0.006], [-0.022, 0.017, d * 0.8 + 0.018, w + 0.013, 0.004], [0.022, 0.017, d * 0.8 + 0.018, w + 0.012, 0.002], [0.036, 0.012, d * 0.6 + 0.012, w + 0.009, 0.004]], GLOVE, 6)
	if not over:
		# The web between finger and thumb, high on the back of the grip.
		s.loft([[-0.036, w * 0.7 + 0.012, 0.014, w * 0.4 + 0.004, d + 0.008], [0.032, w * 0.7 + 0.012, 0.014, w * 0.4 + 0.004, d + 0.008]], GLOVE, 6)
	for i in range(1 if trigger else 0, 4):
		var y := 0.024 - i * 0.0215
		var r := FINGER if i < 3 else FINGER * 0.85
		s.tube([Vector3(w + 0.015, y, -d * 0.35), Vector3(w + 0.009, y, -d - 0.007), Vector3(-w * 0.8, y, -d - 0.0115), Vector3(-w - 0.011, y, -d * 0.55), Vector3(-w - 0.0105, y, minf(d * 0.35, 0.012))],
				[r, r, r, r * 0.95, r * 0.75], [GLOVE, skin], 5)
	if trigger:
		s.tube([Vector3(w + 0.015, 0.026, -d * 0.35), Vector3(w + 0.013, 0.03, -d - 0.016), Vector3(0.004, 0.029, -d - 0.036)], [FINGER, FINGER * 0.95, FINGER * 0.7], [GLOVE, skin], 5)
	if over:
		s.tube([Vector3(w + 0.012, 0.018, d * 0.7), Vector3(w + 0.012, 0.043, -d * 0.1), Vector3(w + 0.002, 0.05, -d - 0.022)], [0.0165, 0.014, 0.0095], [GLOVE, skin], 5)
	else:
		s.tube([Vector3(w * 0.4, 0.022, d + 0.012), Vector3(-w - 0.007, 0.034, d * 0.6), Vector3(-w - 0.013, 0.036, -d * 0.4), Vector3(-w - 0.01, 0.033, -d - 0.012)], [0.016, 0.0145, 0.013, 0.009], [GLOVE, skin], 5)


## Palm over the top, fingers down the far side and the thumb down the near one, to pull
## something back.
static func _top(s: BodyShaper, skin: Color, w: float, d: float, joint: Dictionary) -> void:
	var knuckles := Vector3(-d * 0.35, w + 0.013, -0.012)
	var lay: Vector3 = (joint.heel - knuckles).normalized()
	var across := Vector3.UP.cross(lay).normalized()
	var length: float = knuckles.distance_to(joint.heel)
	s.loft([[-0.012, 0.042, 0.011], [length * 0.4, 0.044, 0.015], [length, 0.034, 0.02]], GLOVE, 6, Transform3D(Basis(across, lay, across.cross(lay)), knuckles))
	for i in 4:
		var r := FINGER if i < 3 else FINGER * 0.85
		var root := knuckles + Vector3(0.45, 0, -0.9) * (0.032 - i * 0.0213)
		var far := -d - 0.0095
		s.tube([root, Vector3(far + 0.002, w + 0.004, root.z - 0.004), Vector3(far, w - 0.018, root.z - 0.005), Vector3(far + 0.002, w - 0.036, root.z)],
				[r, r, r * 0.95, r * 0.72], [GLOVE, skin], 5)
	s.tube([Vector3(d + 0.02, w + 0.008, 0.022), Vector3(d + 0.014, w - 0.012, 0.012), Vector3(d + 0.011, w - 0.032, -0.002)], [0.0155, 0.0135, 0.0095], [GLOVE, skin], 5)


## Palm under the barrel and slightly to its own side, fingers up the far side as far
## as the sights allow, and the thumb along the near side.
static func _cradle(s: BodyShaper, skin: Color, w: float, d: float, joint: Dictionary) -> void:
	var knuckles := Vector3(-d * 0.45, -w - 0.014, -0.022)
	var lay: Vector3 = (joint.heel - knuckles).normalized()
	var across := lay.cross(Vector3.UP).normalized() * -1.0
	var frame := Transform3D(Basis(across, lay, across.cross(lay)), knuckles)
	var length: float = knuckles.distance_to(joint.heel)
	s.loft([[-0.012, 0.043, 0.012], [length * 0.4, 0.045, 0.016], [length, 0.036, 0.022]], GLOVE, 6, frame)
	var top := minf(w * 0.55, -w + 0.062)
	for i in 4:
		var r := FINGER if i < 3 else FINGER * 0.85
		var root := knuckles + Vector3(0.4, 0, -0.92) * (0.032 - i * 0.0213)
		var far := -d - 0.0095
		s.tube([root, Vector3(far + 0.003, -w - 0.006, root.z - 0.008), Vector3(far, lerpf(-w, top, 0.5), root.z - 0.013), Vector3(far + 0.001, top, root.z - 0.015)],
				[r, r, r * 0.95, r * 0.72], [GLOVE, skin], 5)
	s.tube([Vector3(d + 0.014, -w - 0.008, 0.012), Vector3(d + 0.0135, lerpf(-w, top, 0.45), -0.012), Vector3(d + 0.011, lerpf(-w, top, 0.75), -0.046)], [0.0165, 0.014, 0.0095], [GLOVE, skin], 5)
