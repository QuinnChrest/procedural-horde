class_name HospitalFurniture
extends Furniture
## A hospital in the middle of a busy night: beds just left, forms half filled in, and
## an operation that nobody finished.

const WHITE := HospitalLook.WHITE
const STEEL := HospitalLook.STEEL
const DARK := HospitalLook.DARK
const RED := HospitalLook.RED
const GREEN := HospitalLook.GREEN
const GLASS := HospitalLook.GLASS
const CONCRETE := HospitalLook.CONCRETE
const PAINT := HospitalLook.PAINT
const BEECH := Color(0.58, 0.45, 0.3)
const SHEET := Color(0.42, 0.6, 0.62)
const CARD := Color(0.56, 0.43, 0.28)
const BLUE := Color(0.16, 0.32, 0.5)
const SCREEN := Color(0.12, 0.35, 0.42)
const TRACE := Color(0.1, 0.9, 0.35)
const FILES: Array[Color] = [Color(0.55, 0.2, 0.16), Color(0.2, 0.34, 0.48), Color(0.62, 0.55, 0.32), Color(0.3, 0.42, 0.32), Color(0.7, 0.7, 0.66)]
const PILLS: Array[Color] = [Color(0.84, 0.86, 0.86), Color(0.3, 0.5, 0.6), Color(0.62, 0.3, 0.22), Color(0.6, 0.6, 0.4), Color(0.45, 0.25, 0.12)]
const NAMES := {&"ward": "WARD", &"open_ward": "MAIN WARD", &"theatre": "THEATRE", &"morgue": "MORTUARY", &"laboratory": "LABORATORY",
	&"reception": "RECEPTION", &"pharmacy": "PHARMACY", &"corridor": "ALL DEPARTMENTS", &"bay": "WAY OUT", &"garden": "GARDEN"}


# --- Furniture ---

func _draw(kind: StringName) -> Vector3:
	match kind:
		&"ward_bed":
			return _ward_bed()
		&"gurney":
			return _gurney()
		&"wash":
			return _wash()
		&"scrub":
			return _scrub()
		&"linen":
			return _linen()
		&"visitor":
			return _visitor()
		&"office":
			return _office()
		&"front_desk", &"small_front_desk":
			return _front_desk(4.3 if kind == &"front_desk" else 2.9)
		&"leaflets":
			return _leaflets()
		&"cooler":
			return _cooler()
		&"cabinet":
			return _cabinet()
		&"anaesthetic":
			return _anaesthetic()
		&"operating_table":
			return _operating_table()
		&"drawers":
			return _drawers()
		&"lab_bench":
			return _lab_bench()
		&"lab_side":
			return _lab_side()
		&"fume":
			return _fume()
		&"shelves":
			return _pharmacy_shelves(1)
		&"aisle":
			return _pharmacy_shelves(2)
		&"dispensary":
			return _dispensary()
		&"wheelchair":
			return _wheelchair()
		&"gas_cage":
			return _gas_cage()
		&"bins":
			return _bins()
	return Vector3.ZERO


## Head to the wall, with a locker beside it and a drip on the other side.
func _ward_bed() -> Vector3:
	var x := -0.18
	put(Vector3(0.94, 0.1, 2.05), Vector3(x, 0.42, 0.0), STEEL)
	put(Vector3(0.9, 0.16, 2.0), Vector3(x, 0.52, 0.0), WHITE)
	for z: float in [-0.85, 0.85]:
		for side: float in [-0.38, 0.38]:
			put(Vector3(0.05, 0.36, 0.05), Vector3(x + side, 0.08, z), STEEL)
			can(0.06, 0.05, Vector3(x + side, 0.04, z), DARK).rotation.z = PI / 2
	put(Vector3(0.96, 0.62, 0.05), Vector3(x, 0.5, -1.05), BEECH)
	put(Vector3(0.96, 0.42, 0.05), Vector3(x, 0.45, 1.05), BEECH)
	put(Vector3(0.24, 0.32, 0.02), Vector3(x, 0.5, 1.085), PAPER)
	put(Vector3(0.62, 0.12, 0.36), Vector3(x, 0.68, -0.78), WHITE.lightened(0.3)).rotation.y = 0.2 * (roll(1) - 0.5)
	if roll(2) > 0.35:
		# Thrown back by someone who got up in a hurry.
		put(Vector3(0.96, 0.05, 0.9), Vector3(x, 0.67, 0.55), SHEET)
		put(Vector3(0.7, 0.09, 0.36), Vector3(x + 0.12, 0.7, 0.12), SHEET.lightened(0.12)).rotation.y = 0.35
		put(Vector3(0.05, 0.4, 0.62), Vector3(x + 0.48, 0.3, 0.3), SHEET.darkened(0.05))
	else:
		put(Vector3(0.96, 0.05, 1.5), Vector3(x, 0.67, 0.27), SHEET)
		put(Vector3(0.97, 0.06, 0.2), Vector3(x, 0.67, -0.42), WHITE)
	if roll(3) > 0.7:
		disc_on(Vector3(x + 0.1, 0.725, 0.4), 0.17, BLOOD)
	for side: float in [-0.5, 0.5]:
		bar(Vector3(x + side, 0.82, -0.6), Vector3(x + side, 0.82, 0.25), 0.015, STEEL.lightened(0.2))
	# The locker, and what was brought in from home.
	put(Vector3(0.42, 0.74, 0.42), Vector3(0.52, 0, -0.84), BEECH.lightened(0.1))
	put(Vector3(0.36, 0.02, 0.02), Vector3(0.52, 0.5, -0.62), STEEL)
	match int(roll(4) * 4):
		0:
			can(0.05, 0.16, Vector3(0.45, 0.74, -0.88), GLASS.lightened(0.3))
			for n in 4:
				orb(0.055, Vector3(0.45 + 0.07 * cos(n * 1.6), 0.98 + 0.03 * (n % 2), -0.88 + 0.07 * sin(n * 1.6)), some([RED, PAINT, Color(0.7, 0.45, 0.6)], n))
		1:
			put(Vector3(0.18, 0.05, 0.13), Vector3(0.5, 0.74, -0.8), FILES[0])
			can(0.035, 0.1, Vector3(0.63, 0.74, -0.92), SHEET.lightened(0.3))
		2:
			put(Vector3(0.36, 0.03, 0.28), Vector3(0.52, 0.74, -0.82), GREEN)
			can(0.09, 0.03, Vector3(0.46, 0.77, -0.82), WHITE)
			orb(0.05, Vector3(0.63, 0.8, -0.78), RED)
		3:
			put(Vector3(0.16, 0.2, 0.03), Vector3(0.52, 0.74, -0.86), DARK)
			put(Vector3(0.12, 0.15, 0.035), Vector3(0.52, 0.765, -0.86), PAPER)
	# Gas, light and a call button behind the bed.
	put(Vector3(1.3, 0.2, 0.06), Vector3(0, 1.35, -1.08), WHITE.darkened(0.12))
	put(Vector3(0.7, 0.05, 0.1), Vector3(x, 1.57, -1.06), MapLook._glow(Color(0.55, 0.6, 0.6)))
	for n in 3:
		can(0.035, 0.05, Vector3(0.2 + n * 0.14, 1.42, -1.04), [Color(0.2, 0.5, 0.3), BLUE, PAINT][n]).rotation.x = PI / 2
	if roll(5) > 0.3:
		_drip_stand(Vector3(0.5, 0, -0.35))
	return Vector3(1.46, 1.05, 2.25)


func disc_on(at: Vector3, radius: float, look: Variant) -> void:
	can(radius, 0.006, at, look).scale = Vector3(1, 1, 0.7)


func _drip_stand(foot: Vector3) -> void:
	for turn in 2:
		put(Vector3(0.36, 0.03, 0.04), foot + Vector3.UP * 0.03, STEEL).rotation.y = turn * PI / 2
	bar(foot, foot + Vector3.UP * 1.85, 0.014, STEEL.lightened(0.2))
	bar(foot + Vector3(-0.13, 1.85, 0), foot + Vector3(0.13, 1.85, 0), 0.01, STEEL.lightened(0.2))
	put(Vector3(0.12, 0.2, 0.05), foot + Vector3(-0.12, 1.6, 0), Color(0.72, 0.8, 0.8))
	bar(foot + Vector3(-0.12, 1.6, 0), foot + Vector3(-0.3, 0.75, 0.05), 0.006, WHITE)


func _gurney() -> Vector3:
	put(Vector3(2.0, 0.05, 0.7), Vector3(0, 0.76, 0), STEEL)
	put(Vector3(1.95, 0.12, 0.66), Vector3(0, 0.81, 0), DARK.lightened(0.12))
	for x: float in [-0.8, 0.8]:
		bar(Vector3(x, 0.14, -0.28), Vector3(x * 0.6, 0.78, 0.28), 0.018, STEEL)
		bar(Vector3(x, 0.14, 0.28), Vector3(x * 0.6, 0.78, -0.28), 0.018, STEEL)
		for z: float in [-0.28, 0.28]:
			can(0.08, 0.04, Vector3(x, 0.06, z), DARK).rotation.x = PI / 2
	bar(Vector3(-0.8, 0.16, 0), Vector3(0.8, 0.16, 0), 0.02, STEEL)
	for z: float in [-0.36, 0.36]:
		bar(Vector3(-0.5, 1.02, z), Vector3(0.6, 1.02, z), 0.014, STEEL.lightened(0.2))
	if roll(1) > 0.65:
		# Someone who had to wait, covered up.
		for part: Vector4 in [Vector4(-0.75, 1.0, 0.13, 0.9), Vector4(-0.3, 1.0, 0.22, 1.6), Vector4(0.3, 0.98, 0.18, 2.3), Vector4(0.8, 1.0, 0.11, 1.0)]:
			orb(part.z, Vector3(part.x, part.y, 0), WHITE, Vector3(part.w, 0.75, 1.2))
		put(Vector3(1.9, 0.04, 0.68), Vector3(0, 0.92, 0), WHITE)
	else:
		put(Vector3(0.36, 0.1, 0.5), Vector3(-0.74, 0.93, 0), WHITE.lightened(0.3))
		put(Vector3(0.7, 0.08, 0.6), Vector3(0.4, 0.93, 0.04), SHEET).rotation.y = 0.25
		for x: float in [-0.25, 0.3]:
			put(Vector3(0.07, 0.02, 0.7), Vector3(x, 0.93, 0), RED if x < 0 else DARK)
	return Vector3(2.1, 1.08, 0.78)


func _wash() -> Vector3:
	put(Vector3(1.2, 1.2, 0.03), Vector3(0, 0.6, -0.27), Patterns.material(&"tiles", WHITE))
	put(Vector3(0.56, 0.18, 0.46), Vector3(0, 0.74, 0), WHITE.lightened(0.2))
	put(Vector3(0.42, 0.02, 0.32), Vector3(0, 0.915, 0.02), DARK.lightened(0.3))
	can(0.05, 0.74, Vector3(0, 0, -0.14), WHITE)
	bar(Vector3(0, 0.92, -0.18), Vector3(0, 1.1, -0.18), 0.014, STEEL)
	bar(Vector3(0, 1.1, -0.18), Vector3(0, 1.08, -0.02), 0.014, STEEL)
	put(Vector3(0.5, 0.6, 0.02), Vector3(0, 1.3, -0.25), Color(0.5, 0.57, 0.6))
	put(Vector3(0.14, 0.24, 0.1), Vector3(-0.44, 1.2, -0.2), WHITE)
	put(Vector3(0.28, 0.32, 0.14), Vector3(0.45, 1.2, -0.18), STEEL.lightened(0.2))
	put(Vector3(0.2, 0.1, 0.01), Vector3(0.45, 1.12, -0.12), PAPER)
	# A pedal bin, too full to shut.
	can(0.15, 0.42, Vector3(0.44, 0, 0.05), PAINT, 0.17)
	orb(0.13, Vector3(0.44, 0.46, 0.05), WHITE, Vector3(1, 0.6, 1))
	return Vector3(1.2, 0.95, 0.58)


## A long trough with long-handled taps, for washing up to the elbows.
func _scrub() -> Vector3:
	put(Vector3(2.7, 1.5, 0.03), Vector3(0, 0.6, -0.3), STEEL.lightened(0.15))
	put(Vector3(2.6, 0.36, 0.56), Vector3(0, 0.6, 0), STEEL.lightened(0.1))
	put(Vector3(2.46, 0.02, 0.42), Vector3(0, 0.955, 0.02), DARK.lightened(0.2))
	for x: float in [-1.1, 1.1]:
		put(Vector3(0.1, 0.6, 0.4), Vector3(x, 0, -0.05), STEEL.darkened(0.2))
	for n in 3:
		var x := (n - 1) * 0.82
		bar(Vector3(x, 1.3, -0.28), Vector3(x, 1.24, 0.0), 0.016, STEEL.lightened(0.3))
		bar(Vector3(x + 0.12, 1.32, -0.27), Vector3(x + 0.3, 1.36, -0.1), 0.012, STEEL.lightened(0.3))
		put(Vector3(0.1, 0.2, 0.09), Vector3(x - 0.24, 1.35, -0.24), [Color(0.5, 0.25, 0.1), WHITE, Color(0.6, 0.35, 0.45)][n])
	put(Vector3(0.6, 0.3, 0.02), Vector3(0.3, 1.72, -0.28), BLUE)
	words("SCRUB UP", Vector3(0.3, 1.87, -0.26), 26)
	put(Vector3(0.42, 0.05, 0.2), Vector3(0.95, 0.96, 0.1), GREEN.lightened(0.1)).rotation.y = 0.3
	return Vector3(2.75, 0.98, 0.64)


func _linen() -> Vector3:
	var heights := shelves(Vector3(1.3, 1.7, 0.6), Vector3.ZERO, 4, STEEL.lightened(0.1))
	for row in heights.size():
		for n in 3:
			var layers := 1 + int(roll(n, row) * 3)
			for i in layers:
				put(Vector3(0.34, 0.07, 0.44), Vector3(-0.39 + n * 0.39, heights[row] + i * 0.075, 0.02 * (i % 2)), some([WHITE, SHEET, WHITE.darkened(0.08), GREEN.lightened(0.3)], n + i, row))
	return Vector3(1.32, 1.7, 0.64)


## Where someone sat up all night, with their coat over the back.
func _visitor() -> Vector3:
	put(Vector3(0.62, 0.14, 0.6), Vector3(-0.2, 0.34, 0), GREEN.lightened(0.1))
	put(Vector3(0.62, 0.62, 0.12), Vector3(-0.2, 0.44, -0.27), GREEN.lightened(0.1))
	for x: float in [-0.53, 0.13]:
		put(Vector3(0.05, 0.6, 0.06), Vector3(x, 0, 0.24), BEECH)
		put(Vector3(0.05, 0.6, 0.06), Vector3(x, 0, -0.28), BEECH)
		put(Vector3(0.07, 0.04, 0.6), Vector3(x, 0.6, 0), BEECH)
	put(Vector3(0.5, 0.5, 0.18), Vector3(-0.18, 0.64, -0.26), BLUE.darkened(0.3))
	table(Vector3(0.5, 0.46, 0.5), Vector3(0.48, 0, 0), BEECH, STEEL)
	put(Vector3(0.24, 0.02, 0.3), Vector3(0.44, 0.46, 0.03), FILES[1]).rotation.y = 0.3
	can(0.035, 0.09, Vector3(0.6, 0.46, -0.1), WHITE, 0.045)
	return Vector3(1.4, 0.95, 0.72)


## A desk someone was working at: screen, keyboard, telephone and too much paper.
func _office() -> Vector3:
	put(Vector3(2.2, 0.05, 0.7), Vector3(0, 0.72, -0.2), BEECH)
	put(Vector3(0.45, 0.72, 0.62), Vector3(-0.82, 0, -0.2), BEECH.darkened(0.12))
	put(Vector3(0.05, 0.72, 0.62), Vector3(1.05, 0, -0.2), BEECH.darkened(0.12))
	for y: float in [0.12, 0.34, 0.56]:
		put(Vector3(0.2, 0.02, 0.03), Vector3(-0.82, y, 0.12), STEEL)
	_computer(Vector3(0.12, 0.77, -0.28))
	_telephone(Vector3(0.72, 0.77, -0.2), roll(1) > 0.4)
	for n in 4:
		put(Vector3(0.21, 0.012 + 0.02 * n, 0.29), Vector3(-0.85 + 0.03 * n, 0.77, -0.2), PAPER.darkened(0.08 * (n % 2))).rotation.y = 0.2 * n
	can(0.035, 0.09, Vector3(-0.45, 0.77, -0.05), RED)
	put(Vector3(1.5, 0.03, 0.2), Vector3(-0.2, 1.42, -0.45), BEECH)
	books(Vector3(-0.9, 1.45, -0.45), 1.2, 0.28, FILES, 5)
	_swivel_chair(Vector3(0.15, 0, 0.35), 2.7 + roll(2))
	return Vector3(2.25, 1.0, 1.15)


func _computer(foot: Vector3) -> void:
	can(0.1, 0.02, foot, DARK)
	put(Vector3(0.05, 0.14, 0.04), foot, DARK)
	put(Vector3(0.52, 0.34, 0.05), foot + Vector3(0, 0.12, 0), DARK)
	put(Vector3(0.47, 0.28, 0.01), foot + Vector3(0, 0.15, 0.027), MapLook._glow(SCREEN))
	for n in 4:
		put(Vector3(0.3 - 0.06 * (n % 3), 0.015, 0.004), foot + Vector3(-0.05, 0.36 - n * 0.045, 0.034), MapLook._glow(Color(0.5, 0.75, 0.75)))
	put(Vector3(0.42, 0.02, 0.15), foot + Vector3(0, 0, 0.24), WHITE.darkened(0.25))


func _telephone(foot: Vector3, is_off_hook: bool) -> void:
	put(Vector3(0.2, 0.06, 0.2), foot, DARK.lightened(0.05))
	if is_off_hook:
		put(Vector3(0.22, 0.04, 0.05), foot + Vector3(0.05, 0, 0.2), DARK).rotation.y = 0.5
		bar(foot + Vector3(-0.08, 0.03, 0.1), foot + Vector3(-0.03, 0.02, 0.24), 0.008, DARK)
	else:
		put(Vector3(0.05, 0.05, 0.22), foot + Vector3(-0.06, 0.06, 0), DARK)


func _swivel_chair(foot: Vector3, turn: float) -> void:
	var whole := _node
	_node = Node3D.new()
	_node.position = foot
	_node.rotation.y = turn
	whole.add_child(_node)
	for n in 3:
		put(Vector3(0.46, 0.04, 0.05), Vector3(0, 0.05, 0), DARK).rotation.y = n * PI / 3
	can(0.03, 0.38, Vector3(0, 0.06, 0), STEEL)
	put(Vector3(0.44, 0.08, 0.44), Vector3(0, 0.42, 0), BLUE.darkened(0.15))
	put(Vector3(0.42, 0.44, 0.07), Vector3(0, 0.55, -0.21), BLUE.darkened(0.15))
	_node = whole


## A counter to queue at, wrapped round the people who worked behind it.
func _front_desk(width: float) -> Vector3:
	const DEPTH := 2.7
	var front := DEPTH / 2
	var panel := Patterns.material(&"planks", BEECH)
	put(Vector3(width, 1.02, 0.12), Vector3(0, 0, front - 0.06), panel)
	put(Vector3(width, 0.06, 0.42), Vector3(0, 1.02, front - 0.21), WHITE)
	put(Vector3(width - 0.2, 0.05, 0.6), Vector3(0, 0.72, front - 0.44), BEECH.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		put(Vector3(0.12, 1.02, DEPTH), Vector3(side * (width / 2 - 0.06), 0, 0), panel)
		put(Vector3(0.24, 0.06, DEPTH), Vector3(side * (width / 2 - 0.12), 1.02, 0), WHITE)
	put(Vector3(width, 0.12, 0.02), Vector3(0, 0.1, front), DARK)
	put(Vector3(1.7, 0.3, 0.03), Vector3(0, 0.5, front), GREEN)
	words("RECEPTION", Vector3(0, 0.65, front + 0.02), 44)
	var seats := 2 if width > 3.5 else 1
	for n in seats:
		var x := (n - (seats - 1) / 2.0) * 1.7
		_computer(Vector3(x, 0.77, front - 0.36))
		_swivel_chair(Vector3(x + 0.2, 0, 0.1), PI * (0.2 + 1.2 * roll(n)))
	_telephone(Vector3(-width / 2 + 0.55, 1.08, front - 0.22), true)
	for n in 5:
		put(Vector3(0.21, 0.01, 0.29), Vector3(width / 2 - 0.9 + 0.12 * n, 1.08 + 0.004 * n, front - 0.22), PAPER.darkened(0.06 * (n % 3))).rotation.y = roll(n, 3) * 2
	can(0.07, 0.05, Vector3(0.1, 1.08, front - 0.2), PAINT)
	# Files along the wall behind.
	var heights := shelves(Vector3(width - 0.4, 1.95, 0.36), Vector3(0, 0, -DEPTH / 2 + 0.19), 5, BEECH, BEECH.darkened(0.3))
	for row in heights.size():
		books(Vector3(-width / 2 + 0.3, heights[row], -DEPTH / 2 + 0.2), width - 0.65, 0.27, FILES, row + 7)
	return Vector3(width, 1.2, DEPTH)


func _leaflets() -> Vector3:
	put(Vector3(0.95, 1.65, 0.06), Vector3(0, 0.05, -0.14), BEECH)
	put(Vector3(0.95, 0.06, 0.42), Vector3.ZERO, BEECH.darkened(0.2))
	for row in 4:
		put(Vector3(0.88, 0.1, 0.08), Vector3(0, 0.3 + row * 0.34, -0.05), BEECH.darkened(0.12))
		for n in 5:
			if roll(n, row) > 0.25:
				put(Vector3(0.14, 0.24, 0.02), Vector3(-0.35 + n * 0.175, 0.33 + row * 0.34, -0.05), some([RED.lightened(0.2), BLUE.lightened(0.2), PAINT, GREEN.lightened(0.2), PAPER], n, row + 1)).rotation.x = -0.12
	return Vector3(1.0, 1.7, 0.45)


func _cooler() -> Vector3:
	put(Vector3(0.36, 0.95, 0.36), Vector3(-0.15, 0, 0), WHITE)
	put(Vector3(0.26, 0.2, 0.02), Vector3(-0.15, 0.62, 0.18), DARK.lightened(0.2))
	for x: float in [-0.2, -0.1]:
		put(Vector3(0.03, 0.04, 0.06), Vector3(x, 0.74, 0.21), BLUE if x < -0.15 else RED)
	can(0.15, 0.4, Vector3(-0.15, 0.98, 0), Color(0.4, 0.62, 0.74))
	can(0.045, 0.45, Vector3(0.12, 0.6, 0.05), PAPER)
	can(0.15, 0.42, Vector3(0.36, 0, 0), STEEL.darkened(0.2), 0.17)
	for n in 3:
		can(0.03, 0.08, Vector3(0.33 + 0.05 * n, 0.4, 0.04 * (n - 1)), PAPER, 0.04).rotation = Vector3(roll(n) * 2, 0, roll(n, 1))
	return Vector3(1.1, 1.4, 0.44)


## Glass doors, one of them left open, over drawers.
func _cabinet() -> Vector3:
	put(Vector3(1.3, 0.8, 0.5), Vector3.ZERO, WHITE.darkened(0.12))
	for n in 6:
		put(Vector3(0.6, 0.22, 0.02), Vector3(-0.32 + 0.64 * (n % 2), 0.06 + 0.25 * (n / 2), 0.25), WHITE)
		put(Vector3(0.2, 0.025, 0.03), Vector3(-0.32 + 0.64 * (n % 2), 0.2 + 0.25 * (n / 2), 0.265), STEEL)
	var heights := shelves(Vector3(1.3, 1.1, 0.38), Vector3(0, 0.82, -0.06), 3, STEEL.lightened(0.2), WHITE)
	for row in heights.size():
		for n in 7:
			if roll(n, row) > 0.25:
				if (n + row) % 3 == 0:
					put(Vector3(0.13, 0.12, 0.2), Vector3(-0.52 + n * 0.17, heights[row], -0.06), some(PILLS, n, row + 3))
				else:
					can(0.04, 0.13 + 0.05 * (n % 2), Vector3(-0.52 + n * 0.17, heights[row], -0.02), some(PILLS, n, row + 3))
	return Vector3(1.34, 1.92, 0.54)


func _anaesthetic() -> Vector3:
	put(Vector3(0.7, 0.8, 0.5), Vector3(-0.1, 0.1, 0), SHEET.darkened(0.2))
	for y: float in [0.2, 0.42, 0.64]:
		put(Vector3(0.6, 0.18, 0.02), Vector3(-0.1, y, 0.25), WHITE)
	put(Vector3(0.75, 0.04, 0.55), Vector3(-0.1, 0.9, 0), STEEL.lightened(0.2))
	put(Vector3(0.62, 0.5, 0.2), Vector3(-0.1, 0.94, -0.15), WHITE.darkened(0.1))
	for n in 3:
		can(0.05, 0.02, Vector3(-0.3 + n * 0.17, 1.12, -0.04), DARK).rotation.x = PI / 2
	put(Vector3(0.46, 0.34, 0.06), Vector3(-0.1, 1.5, -0.12), DARK)
	put(Vector3(0.4, 0.27, 0.01), Vector3(-0.1, 1.535, -0.085), Color(0.02, 0.09, 0.05))
	put(Vector3(0.36, 0.012, 0.01), Vector3(-0.1, 1.66, -0.078), MapLook._glow(TRACE))
	# A black bag, bellows, and gas in two colours.
	can(0.09, 0.22, Vector3(0.12, 0.94, 0.12), GLASS.lightened(0.2))
	orb(0.09, Vector3(-0.38, 0.75, 0.32), DARK, Vector3(1, 1.5, 1))
	for n in 2:
		can(0.1, 1.05, Vector3(0.42, 0.08, -0.13 + n * 0.24), [DARK, BLUE][n])
		can(0.04, 0.12, Vector3(0.42, 1.13, -0.13 + n * 0.24), STEEL)
	bar(Vector3(0.1, 1.1, 0.12), Vector3(-0.38, 0.88, 0.32), 0.02, SHEET.lightened(0.2))
	return Vector3(1.05, 1.85, 0.66)


## The lamp above is over everyone's heads.
func _operating_table() -> Vector3:
	put(Vector3(0.7, 0.1, 0.6), Vector3.ZERO, STEEL.darkened(0.3))
	put(Vector3(0.35, 0.72, 0.35), Vector3(0, 0.1, 0), STEEL)
	put(Vector3(2.1, 0.12, 0.66), Vector3(0, 0.82, 0), DARK.lightened(0.08))
	# A green sheet with a window in it, and what was going on there.
	put(Vector3(1.35, 0.03, 0.8), Vector3(0.25, 0.94, 0), GREEN.lightened(0.12))
	for z: float in [-0.4, 0.4]:
		put(Vector3(1.35, 0.42, 0.02), Vector3(0.25, 0.54, z), GREEN.lightened(0.06))
	put(Vector3(0.4, 0.02, 0.3), Vector3(0.1, 0.965, 0), BLOOD.lightened(0.05))
	put(Vector3(0.34, 0.08, 0.36), Vector3(-0.82, 0.94, 0), WHITE.lightened(0.2))
	for n in 4:
		put(Vector3(0.16, 0.012, 0.015), Vector3(0.5 + 0.06 * n, 0.972, -0.2 + 0.1 * n), STEEL.lightened(0.35)).rotation.y = roll(n) * 2
	put(Vector3(0.9, 0.04, 0.05), Vector3(-0.55, 0.9, 0.42), STEEL.lightened(0.2))
	# One arm from the ceiling, two heads.
	can(0.14, 0.06, Vector3(0, 2.92, 0), WHITE)
	bar(Vector3(0, 2.95, 0), Vector3(0, 2.62, 0), 0.03, WHITE)
	for side: float in [-1.0, 1.0]:
		bar(Vector3(0, 2.64, 0), Vector3(side * 0.6, 2.56, side * 0.1), 0.025, WHITE)
		can(0.34 if side > 0 else 0.24, 0.1, Vector3(side * 0.6, 2.42, side * 0.1), WHITE.darkened(0.1), 0.2)
		can(0.29 if side > 0 else 0.2, 0.02, Vector3(side * 0.6, 2.405, side * 0.1), MapLook._glow(Color(0.9, 0.95, 0.88)))
	glim(Vector3(0, 2.2, 0), 3.2, 1.1, Color(0.95, 1.0, 0.92))
	return Vector3(2.15, 1.0, 0.82)


## Nine to a wall. One has been pulled out, and nobody is in it.
func _drawers() -> Vector3:
	put(Vector3(2.92, 2.05, 0.9), Vector3(0, 0, 0), STEEL.darkened(0.25))
	var open := int(roll(1) * 14)
	for n in 9:
		var at := Vector3((n % 3 - 1) * 0.94, 0.12 + (n / 3) * 0.63, 0.46)
		if n == open:
			put(Vector3(0.8, 0.5, 0.02), at + Vector3(0, 0.03, 0), Color(0.02, 0.02, 0.03))
			put(Vector3(0.7, 0.05, 0.12), at + Vector3(0, 0.12, 0.03), STEEL.lightened(0.2))
			put(Vector3(0.5, 0.2, 0.03), at + Vector3(0.1, -0.03, 0.09), WHITE).rotation.z = 0.12
			put(Vector3(0.05, 0.54, 0.16), at + Vector3(-0.42, 0, 0.07), STEEL.lightened(0.1))
			continue
		put(Vector3(0.86, 0.56, 0.03), at, STEEL.lightened(0.1))
		put(Vector3(0.24, 0.05, 0.05), at + Vector3(0.2, 0.3, 0.03), DARK)
		put(Vector3(0.18, 0.1, 0.01), at + Vector3(-0.2, 0.32, 0.02), PAPER)
	return Vector3(2.94, 2.05, 1.05)


func _microscope(foot: Vector3) -> void:
	put(Vector3(0.18, 0.04, 0.24), foot, DARK.lightened(0.1))
	put(Vector3(0.05, 0.26, 0.05), foot + Vector3(0, 0.04, -0.08), WHITE)
	put(Vector3(0.13, 0.02, 0.13), foot + Vector3(0, 0.12, 0.02), DARK)
	bar(foot + Vector3(0, 0.17, 0.03), foot + Vector3(0, 0.38, -0.02), 0.03, WHITE)


## Tubes standing in a rack.
func _tubes(foot: Vector3, count: int) -> void:
	put(Vector3(0.07 * count + 0.04, 0.03, 0.1), foot, BEECH)
	put(Vector3(0.07 * count + 0.04, 0.02, 0.1), foot + Vector3.UP * 0.1, BEECH)
	for n in count:
		if roll(n, 9) > 0.15:
			can(0.017, 0.17, foot + Vector3((n - (count - 1) / 2.0) * 0.07, 0.03, 0), some([RED.darkened(0.2), PAINT, Color(0.2, 0.6, 0.3), Color(0.5, 0.65, 0.7)], n, 8))


func _lab_bench() -> Vector3:
	put(Vector3(2.5, 0.85, 0.9), Vector3.ZERO, WHITE.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		for n in 4:
			put(Vector3(0.56, 0.68, 0.02), Vector3(-0.92 + n * 0.613, 0.1, side * 0.45), SHEET.darkened(0.15))
			put(Vector3(0.16, 0.025, 0.03), Vector3(-0.92 + n * 0.613, 0.7, side * 0.465), STEEL)
	put(Vector3(2.62, 0.06, 1.02), Vector3(0, 0.85, 0), DARK)
	put(Vector3(2.0, 0.04, 0.26), Vector3(0, 1.3, 0), STEEL)
	for x: float in [-0.95, 0.95]:
		put(Vector3(0.04, 0.4, 0.22), Vector3(x, 0.91, 0), STEEL)
	for n in 9:
		can(0.045, 0.12 + 0.05 * (n % 3), Vector3(-0.88 + n * 0.22, 1.34, 0.03 * (n % 2)), some([Color(0.2, 0.6, 0.3), RED.darkened(0.2), BLUE, PAINT, Color(0.5, 0.25, 0.1)], n))
	_microscope(Vector3(0.6, 0.91, 0.28))
	_tubes(Vector3(-0.4, 0.91, 0.32), 6)
	_tubes(Vector3(0.5, 0.91, -0.34), 5)
	# A flask over a burner, boiled dry.
	can(0.03, 0.12, Vector3(-0.7, 0.91, -0.3), STEEL)
	orb(0.09, Vector3(-0.7, 1.13, -0.3), GLASS.lightened(0.35))
	can(0.03, 0.12, Vector3(-0.7, 1.19, -0.3), GLASS.lightened(0.35))
	put(Vector3(0.21, 0.012, 0.29), Vector3(-0.05, 0.91, -0.3), PAPER).rotation.y = 0.4
	return Vector3(2.62, 1.0, 1.02)


func _lab_side() -> Vector3:
	put(Vector3(2.85, 0.85, 0.65), Vector3.ZERO, WHITE.darkened(0.15))
	for n in 5:
		if n != 2:
			put(Vector3(0.52, 0.68, 0.02), Vector3((n - 2) * 0.56, 0.1, 0.325), SHEET.darkened(0.15))
	put(Vector3(0.54, 0.76, 0.02), Vector3(0, 0.05, 0.325), DARK)
	put(Vector3(2.92, 0.06, 0.72), Vector3(0, 0.85, 0), DARK)
	put(Vector3(0.5, 0.02, 0.4), Vector3(-1.0, 0.905, 0.02), STEEL.lightened(0.2))
	bar(Vector3(-1.0, 0.91, -0.24), Vector3(-1.0, 1.25, -0.24), 0.014, STEEL)
	bar(Vector3(-1.0, 1.25, -0.24), Vector3(-1.0, 1.2, -0.06), 0.014, STEEL)
	_microscope(Vector3(0.0, 0.91, 0.05))
	_tubes(Vector3(-0.45, 0.91, -0.1), 6)
	# A centrifuge, and a rack that was knocked over.
	can(0.19, 0.2, Vector3(0.5, 0.91, -0.05), WHITE)
	can(0.15, 0.04, Vector3(0.5, 1.11, -0.05), DARK.lightened(0.2))
	for n in 5:
		can(0.017, 0.16, Vector3(0.95 + 0.08 * n, 0.85, 0.05 * n - 0.05), some([RED.darkened(0.2), PAINT, Color(0.2, 0.6, 0.3)], n, 4)).rotation = Vector3(PI / 2, roll(n, 5) * 3, 0)
	put(Vector3(2.6, 0.03, 0.24), Vector3(0, 1.6, -0.24), STEEL.lightened(0.1))
	for n in 10:
		if roll(n, 6) > 0.2:
			can(0.05, 0.14 + 0.05 * (n % 3), Vector3(-1.15 + n * 0.25, 1.63, -0.22), some(PILLS + [Color(0.2, 0.6, 0.3), BLUE], n, 7))
	return Vector3(2.92, 1.0, 0.74)


## A cupboard with its own chimney. Whatever is in there has been left running.
func _fume() -> Vector3:
	put(Vector3(1.4, 0.85, 0.8), Vector3.ZERO, WHITE.darkened(0.2))
	put(Vector3(1.4, 0.12, 0.8), Vector3(0, 1.95, 0), WHITE.darkened(0.2))
	for x: float in [-0.66, 0.66]:
		put(Vector3(0.08, 1.12, 0.8), Vector3(x, 0.85, 0), WHITE.darkened(0.2))
	put(Vector3(1.3, 1.1, 0.04), Vector3(0, 0.85, -0.36), DARK.lightened(0.2))
	put(Vector3(1.26, 0.5, 0.02), Vector3(0, 1.45, 0.36), GLASS.lightened(0.15))
	put(Vector3(1.26, 0.04, 0.05), Vector3(0, 1.43, 0.37), STEEL)
	put(Vector3(1.0, 0.03, 0.1), Vector3(0, 1.92, 0), MapLook._glow(Color(0.5, 0.75, 0.55)))
	for n in 3:
		orb(0.1, Vector3(-0.35 + n * 0.33, 0.96, -0.05), some([Color(0.25, 0.6, 0.3), PAINT, RED.darkened(0.2)], n))
		can(0.03, 0.13, Vector3(-0.35 + n * 0.33, 1.02, -0.05), GLASS.lightened(0.35))
	can(0.16, 0.9, Vector3(0, 2.07, -0.1), STEEL)
	put(Vector3(0.24, 0.2, 0.01), Vector3(0.4, 0.4, 0.405), PAINT)
	return Vector3(1.42, 2.07, 0.84)


## Boxes and bottles in rows, with gaps where people grabbed what they could.
func _pharmacy_shelves(sides: int) -> Vector3:
	var whole := _node
	for side in sides:
		_node = Node3D.new()
		if sides == 2:
			_node.position.z = 0.28 if side == 0 else -0.28
			_node.rotation.y = side * PI
		whole.add_child(_node)
		_stock_shelves(side * 20)
	_node = whole
	return Vector3(2.85, 1.95, 0.6 if sides == 1 else 1.14)


func _stock_shelves(salt: int) -> void:
	var heights := shelves(Vector3(2.8, 1.95, 0.55), Vector3.ZERO, 5, STEEL.lightened(0.15), WHITE.darkened(0.1))
	for row in heights.size():
		var is_looted := roll(row, salt + 1) > 0.6
		for n in 12:
			var x := -1.25 + n * 0.227
			if roll(n, salt + row + 2) < (0.7 if is_looted else 0.12):
				if is_looted and roll(n, row + 8) > 0.6:
					can(0.045, 0.14, Vector3(x, heights[row] - 0.02, 0.1), some(PILLS, n, row)).rotation = Vector3(PI / 2, roll(n, 9) * 3, 0)
				continue
			var look: Color = PILLS[int(roll(n / 3, salt + row + 4) * PILLS.size())]
			if (n / 3 + row) % 2 == 0:
				put(Vector3(0.19, 0.16 + 0.07 * (n / 3 % 2), 0.32), Vector3(x, heights[row], 0.04), look)
			else:
				can(0.06, 0.2, Vector3(x, heights[row], 0.12), look)
				can(0.045, 0.04, Vector3(x, heights[row] + 0.2, 0.12), WHITE)


func _dispensary() -> Vector3:
	put(Vector3(2.8, 1.0, 0.6), Vector3.ZERO, Patterns.material(&"planks", BEECH))
	put(Vector3(2.9, 0.06, 0.75), Vector3(0, 1.0, 0), WHITE)
	put(Vector3(0.36, 0.24, 0.34), Vector3(-1.0, 1.06, 0), DARK.lightened(0.15))
	put(Vector3(0.3, 0.12, 0.02), Vector3(-1.0, 1.32, 0.05), MapLook._glow(SCREEN))
	put(Vector3(0.4, 0.05, 0.3), Vector3(-0.35, 1.06, 0), STEEL)
	put(Vector3(0.24, 0.02, 0.24), Vector3(-0.35, 1.13, 0), STEEL.lightened(0.3))
	for n in 5:
		put(Vector3(0.13, 0.2, 0.08), Vector3(0.1 + n * 0.17, 1.06, -0.12), PAPER.darkened(0.05 * (n % 2)))
	for n in 9:
		can(0.012, 0.01, Vector3(0.2 + roll(n) * 0.5, 1.06, 0.1 + 0.2 * roll(n, 1)), some([WHITE, RED, PAINT], n, 2))
	can(0.035, 0.08, Vector3(0.75, 1.03, 0.18), Color(0.5, 0.25, 0.1)).rotation.x = PI / 2
	put(Vector3(1.3, 0.26, 0.02), Vector3(0, 0.45, 0.3), GREEN)
	words("PRESCRIPTIONS", Vector3(0, 0.58, 0.32), 30)
	return Vector3(2.9, 1.1, 0.78)


## Left facing the room, with a blanket on it.
func _wheelchair() -> Vector3:
	put(Vector3(0.5, 0.07, 0.48), Vector3(0, 0.48, 0), DARK)
	put(Vector3(0.5, 0.55, 0.06), Vector3(0, 0.54, -0.25), DARK)
	put(Vector3(0.44, 0.05, 0.5), Vector3(0.02, 0.55, 0.02), RED.darkened(0.45)).rotation.y = 0.15
	put(Vector3(0.4, 0.03, 0.24), Vector3(0, 0.12, 0.44), STEEL)
	for side: float in [-1.0, 1.0]:
		var wheel := can(0.31, 0.04, Vector3(side * 0.31, 0.29, -0.06), DARK)
		wheel.rotation.z = PI / 2
		can(0.27, 0.045, Vector3(side * 0.31, 0.2875, -0.06), STEEL).rotation.z = PI / 2
		can(0.08, 0.04, Vector3(side * 0.24, 0.06, 0.34), DARK).rotation.z = PI / 2
		bar(Vector3(side * 0.27, 0.72, -0.25), Vector3(side * 0.27, 0.72, 0.2), 0.02, STEEL)
		bar(Vector3(side * 0.24, 1.0, -0.25), Vector3(side * 0.24, 1.0, -0.4), 0.018, DARK)
	return Vector3(0.75, 1.05, 1.0)


func _gas_cage() -> Vector3:
	for x: float in [-0.66, 0.66]:
		for z: float in [-0.4, 0.4]:
			put(Vector3(0.05, 1.8, 0.05), Vector3(x, 0, z), PAINT)
	for y: float in [0.05, 0.9, 1.75]:
		for z: float in [-0.4, 0.4]:
			put(Vector3(1.36, 0.04, 0.03), Vector3(0, y, z), PAINT)
	for n in 9:
		put(Vector3(0.012, 1.7, 0.012), Vector3(-0.54 + n * 0.135, 0.05, 0.4), STEEL)
	for n in 6:
		var foot := Vector3(-0.42 + 0.42 * (n % 3), 0.03, -0.18 + 0.36 * (n / 3))
		can(0.13, 1.25, foot, [DARK, WHITE.darkened(0.15), DARK, BLUE.darkened(0.2)][n % 4])
		can(0.12, 0.14, foot + Vector3.UP * 1.25, WHITE, 0.04)
	put(Vector3(0.62, 0.32, 0.02), Vector3(0, 1.2, 0.43), WHITE)
	words("OXYGEN\nNO SMOKING", Vector3(0, 1.36, 0.45), 20, RED)
	return Vector3(1.42, 1.82, 0.9)


func _bins() -> Vector3:
	for n in 3:
		var x := (n - 1) * 0.88
		var paint: Color = [Color(0.2, 0.3, 0.22), PAINT, Color(0.2, 0.3, 0.22)][n]
		put(Vector3(0.68, 0.95, 0.68), Vector3(x, 0.1, 0), paint)
		for side: float in [-0.28, 0.28]:
			can(0.1, 0.06, Vector3(x + side, 0.07, -0.28), DARK).rotation.z = PI / 2
		var lid := put(Vector3(0.74, 0.06, 0.76), Vector3(x, 1.05, 0), paint.darkened(0.25))
		if n == 1:
			lid.position += Vector3(0, 0.2, -0.14)
			lid.rotation.x = 0.6
			orb(0.27, Vector3(x, 1.1, 0.06), DARK, Vector3(1.1, 0.7, 1))
			put(Vector3(0.3, 0.2, 0.01), Vector3(x, 0.55, 0.345), WHITE)
	orb(0.24, Vector3(0.44, 0.2, 0.32), DARK, Vector3(1, 0.85, 0.7))
	return Vector3(2.6, 1.15, 0.95)


# --- Small things in rooms ---

func _dress_room(room: int, kind: StringName) -> void:
	if _layout.building_of[room] != MapLayout.OUTSIDE:
		_name_ways_out(room)
	match kind:
		&"ward", &"open_ward":
			_clock()
			_notice_board(1)
			_gel()
			_poster("WASH YOUR HANDS", SHEET.darkened(0.2))
			_drop_gown(room)
		&"reception":
			_notice_board(1)
			_clock()
			_poster("PLEASE TAKE A SEAT\nYOU WILL BE CALLED", GREEN)
			_notice_board(2)
			_drop_forms(room, 2)
			_fallen_chair_or_bag(room)
		&"corridor":
			_dress_corridor(room)
		&"theatre":
			_light_box()
			_clock()
			_gel()
			_floor_drain(room)
			_blood_trail(room)
		&"morgue":
			_floor_drain(room)
			_aprons()
			_clock()
			_poster("ALL REMAINS MUST\nBE SIGNED FOR", DARK.lightened(0.15))
			_drop_forms(room, 1)
		&"laboratory":
			_poster("DANGER\nBIOHAZARD", PAINT)
			_table_of_elements()
			_aprons()
			_clock()
			_break_glass(room)
		&"pharmacy":
			_pharmacy_cross()
			_poster("STAFF ONLY", RED.darkened(0.2))
			_notice_board(3)
			_spill_medicine(room)
		&"bay":
			_dress_bay(room)
		&"garden":
			_dress_garden(room)
	if _layout.building_of[room] != MapLayout.OUTSIDE:
		_extinguisher()
		if roll(61) > 0.55:
			_mark_trouble(room)


## A sign over each way out, saying what is through there.
func _name_ways_out(room: int) -> void:
	for opening: Dictionary in _layout.doors + _layout.doorways:
		if room not in opening.rooms:
			continue
		var other: int = opening.rooms[0] if opening.rooms[1] == room else opening.rooms[1]
		var cells := MapLayout.edge_cells(opening.edges[0])
		var into := cells[0] - cells[1] if _layout.room_at(cells[0]) == room else cells[1] - cells[0]
		var at := (MapLayout.edge_center(opening.edges[0]) + MapLayout.edge_center(opening.edges[-1])) / 2
		_start(at + Vector3(into.x, 0, into.y) * MapBuilder.THICK / 2, atan2(into.x, into.y))
		var is_out := _layout.building_of[other] == MapLayout.OUTSIDE
		put(Vector3(1.36, 0.3, 0.04), Vector3(0, 2.42, 0.02), Color(0.05, 0.36, 0.2) if is_out else BLUE)
		words(NAMES.get(_layout.kinds[other], ""), Vector3(0, 2.57, 0.045), 30)
		_done()


func _clock() -> void:
	if not hang(1.9):
		return
	Shapes.cylinder(_node, 0.2, 0.05, Vector3(0, 2.2, 0.025), DARK).rotation.x = PI / 2
	Shapes.cylinder(_node, 0.175, 0.055, Vector3(0, 2.2, 0.025), WHITE.lightened(0.3)).rotation.x = PI / 2
	put(Vector3(0.016, 0.13, 0.01), Vector3(0, 2.2, 0.056), DARK)
	put(Vector3(0.1, 0.018, 0.01), Vector3(0.045, 2.19, 0.056), DARK)
	_done()


func _notice_board(salt: int) -> void:
	if not hang(1.1):
		return
	put(Vector3(1.2, 0.85, 0.03), Vector3(0, 1.2, 0.015), BEECH)
	put(Vector3(1.12, 0.77, 0.035), Vector3(0, 1.24, 0.015), Color(0.5, 0.36, 0.22))
	for n in 7:
		if roll(n, salt) > 0.15:
			var sheet := put(Vector3(0.2, 0.26, 0.006), Vector3(-0.42 + 0.28 * (n % 4), 1.31 + 0.36 * (n / 4), 0.037), some([PAPER, WHITE, PAINT.lightened(0.3), SHEET.lightened(0.3)], n, salt + 1))
			sheet.rotation.z = (roll(n, salt + 2) - 0.5) * 0.3
	_done()


func _poster(text: String, look: Color) -> void:
	if not hang(1.2):
		return
	put(Vector3(0.86, 0.6, 0.012), Vector3(0, 1.4, 0.006), WHITE)
	put(Vector3(0.8, 0.54, 0.014), Vector3(0, 1.43, 0.007), look)
	var longest := 0
	for line in text.split("\n"):
		longest = maxi(longest, line.length())
	words(text, Vector3(0, 1.7, 0.018), mini(40, 290 / longest))
	_done()


func _gel() -> void:
	if not hang(0.6):
		return
	put(Vector3(0.22, 0.36, 0.01), Vector3(0, 1.15, 0.005), SHEET.lightened(0.2))
	put(Vector3(0.12, 0.24, 0.1), Vector3(0, 1.2, 0.05), WHITE)
	put(Vector3(0.08, 0.05, 0.03), Vector3(0, 1.22, 0.11), BLUE)
	_done()


func _extinguisher() -> void:
	if not hang(0.1):
		return
	can(0.075, 0.42, Vector3(0, 0.75, 0.08), RED)
	can(0.03, 0.08, Vector3(0, 1.17, 0.08), DARK)
	bar(Vector3(0.03, 1.2, 0.08), Vector3(0.09, 0.9, 0.1), 0.01, DARK)
	put(Vector3(0.2, 0.26, 0.01), Vector3(0, 1.4, 0.005), RED)
	_done()


## Pictures of someone's insides, still lit.
func _light_box() -> void:
	if not hang(1.1):
		return
	put(Vector3(1.2, 0.62, 0.06), Vector3(0, 1.3, 0.03), STEEL)
	put(Vector3(1.12, 0.54, 0.065), Vector3(0, 1.34, 0.03), MapLook._glow(Color(0.5, 0.58, 0.62)))
	for side: float in [-0.28, 0.28]:
		put(Vector3(0.46, 0.48, 0.068), Vector3(side, 1.37, 0.03), Color(0.05, 0.07, 0.1))
		if side < 0:
			for n in 5:
				put(Vector3(0.28 - 0.03 * absi(n - 2), 0.022, 0.07), Vector3(side, 1.44 + n * 0.07, 0.03), Color(0.55, 0.62, 0.66))
			put(Vector3(0.03, 0.42, 0.071), Vector3(side, 1.4, 0.03), Color(0.65, 0.7, 0.74))
		else:
			put(Vector3(0.05, 0.4, 0.07), Vector3(side, 1.4, 0.03), Color(0.6, 0.66, 0.7)).rotation.z = 0.2
	glim(Vector3(0, 1.6, 0.5), 2.5, 0.4, Color(0.75, 0.85, 1.0))
	_done()


func _aprons() -> void:
	if not hang(0.1):
		return
	put(Vector3(1.0, 0.08, 0.03), Vector3(0, 1.75, 0.015), STEEL)
	for n in 3:
		put(Vector3(0.02, 0.02, 0.06), Vector3(-0.33 + n * 0.33, 1.77, 0.04), STEEL)
		if roll(n, 44) > 0.25:
			put(Vector3(0.27, 0.95, 0.07), Vector3(-0.33 + n * 0.33, 0.8, 0.05), some([WHITE, WHITE.darkened(0.08), GREEN.lightened(0.2)], n, 45))
	_done()


func _table_of_elements() -> void:
	if not hang(1.2):
		return
	put(Vector3(1.3, 0.8, 0.012), Vector3(0, 1.25, 0.006), WHITE)
	for row in 5:
		for n in 14:
			if row > 1 or n < 2 - row or n > 10 + (1 - row) * 2:
				put(Vector3(0.075, 0.105, 0.014), Vector3(-0.56 + n * 0.086, 1.84 - row * 0.12, 0.007), [RED.lightened(0.25), PAINT.lightened(0.2), SHEET, GREEN.lightened(0.3)][(n * 4 / 14 + row / 3) % 4])
	_done()


func _pharmacy_cross() -> void:
	if not hang(1.9):
		return
	var green := MapLook._glow(Color(0.08, 0.5, 0.2))
	put(Vector3(0.5, 0.17, 0.05), Vector3(0, 2.3, 0.025), green)
	put(Vector3(0.17, 0.5, 0.055), Vector3(0, 2.135, 0.025), green)
	_done()


func _drop_gown(room: int) -> void:
	for cell in _free_cells(room).slice(0, 2):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		if roll(cell.y, 2) > 0.5:
			flat(Vector2(0.7, 0.5), Vector2.ZERO, SHEET)
			flat(Vector2(0.4, 0.66), Vector2(0.2, 0.1), SHEET.lightened(0.08), 0.5)
		else:
			# A chart, off its clip.
			flat(Vector2(0.24, 0.32), Vector2.ZERO, BEECH)
			papers(3, 0.35)
		_done()


func _drop_forms(room: int, piles: int) -> void:
	for cell in _free_cells(room).slice(2, 2 + piles):
		_start(MapLayout.cell_center(cell))
		papers(6, 0.65)
		_done()


## Something carried in and never collected.
func _fallen_chair_or_bag(room: int) -> void:
	var cells := _free_cells(room)
	if cells.size() < 6:
		return
	_start(MapLayout.cell_center(cells[5]), roll(3) * TAU)
	flat(Vector2(0.4, 0.28), Vector2.ZERO, FILES[0].darkened(0.2))
	flat(Vector2(0.16, 0.1), Vector2(0.36, 0.1), PAINT, 0.5)
	for n in 4:
		disc(0.02, Vector2(0.3 + roll(n) * 0.4, roll(n, 1) * 0.4), STEEL.lightened(0.3))
	_done()


func _floor_drain(room: int) -> void:
	_start(_middle(room) + Vector3(0, 0, 1.1))
	disc(0.17, Vector2.ZERO, STEEL.darkened(0.2))
	for n in 4:
		flat(Vector2(0.26 - 0.03 * absi(n * 2 - 3), 0.018), Vector2(0, -0.09 + n * 0.06), DARK)
	_done()


## From the table to the nearest way out.
func _blood_trail(room: int) -> void:
	var from := _middle(room)
	for opening: Dictionary in _layout.doors + _layout.doorways:
		if room in opening.rooms:
			var to := MapLayout.edge_center(opening.edges[0])
			var steps := int(from.distance_to(to) / 0.45)
			for n in range(2, steps):
				_start(from.lerp(to, float(n) / steps) + Vector3(roll(n) - 0.5, 0, roll(n, 1) - 0.5) * 0.25)
				disc(0.05 + 0.05 * int(roll(n, 2) * 3), Vector2.ZERO, BLOOD, 0.7, roll(n, 3) * 3)
				_done()
			return


func _break_glass(room: int) -> void:
	for cell in _free_cells(room).slice(0, 2):
		_start(MapLayout.cell_center(cell))
		disc(0.3, Vector2.ZERO, some([Color(0.16, 0.32, 0.18), Color(0.35, 0.3, 0.12), Color(0.3, 0.1, 0.1)], cell.x), 0.7, roll(cell.y) * 3)
		for n in 8:
			flat(Vector2(0.05, 0.03), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 0.9, Color(0.6, 0.72, 0.74), roll(n, 3) * 3)
		_done()


func _spill_medicine(room: int) -> void:
	for cell in _free_cells(room).slice(0, 4):
		_start(MapLayout.cell_center(cell))
		for n in 3:
			flat(Vector2(0.2, 0.13), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 1.1, some(PILLS, n, 3), roll(n, 4) * 3)
		for n in 7:
			disc(0.018, Vector2(roll(n, 5) - 0.5, roll(n, 6) - 0.5) * 0.8, some([WHITE, RED, PAINT], n, 7))
		_done()


func _mark_trouble(room: int) -> void:
	var cells := _free_cells(room)
	if cells.is_empty():
		return
	_start(MapLayout.cell_center(cells[-1]))
	blood()
	for n in 5:
		disc(0.11, Vector2(0.28 + n * 0.2, 0.08 * n), BLOOD.lightened(0.02), 0.45, 0.4)
	_done()
	if hang(0.6):
		# A hand, all the way down the wall.
		put(Vector3(0.1, 0.12, 0.004), Vector3(0, 1.3, 0.002), BLOOD.lightened(0.05))
		for n in 4:
			put(Vector3(0.018, 0.09 + 0.02 * (n % 2), 0.004), Vector3(-0.04 + n * 0.027, 1.42, 0.002), BLOOD.lightened(0.05))
			put(Vector3(0.016, 0.45 - 0.07 * n, 0.004), Vector3(-0.04 + n * 0.027, 0.87 + 0.07 * n, 0.002), BLOOD.lightened(0.03))
		_done()


## Rails to hold on to, and coloured lines to follow.
func _dress_corridor(room: int) -> void:
	for spot in _spots.duplicate():
		if spot.height < 0.7:
			_start_on_wall(spot.cell, spot.dir)
			put(Vector3(1.5, 0.12, 0.05), Vector3(0, 0.86, 0.05), BEECH)
			_done()
	for part in _layout.parts(room):
		var is_long := part.size.x >= part.size.y
		var length := maxi(part.size.x, part.size.y) * MapLayout.CELL
		_start(MapLayout.rect_center(part), 0.0 if is_long else PI / 2)
		for n in 3:
			flat(Vector2(length - 0.3, 0.09), Vector2(0, -0.2 + n * 0.15), [RED.darkened(0.15), PAINT, BLUE][n])
		_done()
	for n in 2:
		if hang(1.2):
			put(Vector3(1.3, 0.66, 0.03), Vector3(0, 1.4, 0.015), WHITE)
			var y := 1.95
			for stripe: Array in [["WARDS", RED.darkened(0.15)], ["THEATRE", PAINT.darkened(0.1)], ["MORTUARY", BLUE]]:
				put(Vector3(1.22, 0.18, 0.034), Vector3(0, y - 0.09, 0.015), stripe[1])
				words(("< " if n == 0 else "") + stripe[0] + (" >" if n == 1 else ""), Vector3(0, y, 0.036), 24)
				y -= 0.2
			_done()
	_notice_board(4)
	_gel()
	_drop_forms(room, 2)


func _dress_bay(room: int) -> void:
	# Written where it can be read from the road.
	var parked := _layout.props.filter(func(prop: Dictionary) -> bool: return prop.kind == &"ambulance")
	if not parked.is_empty():
		var cells: Array = parked[0].cells
		var at := (MapLayout.cell_center(cells[0]) + MapLayout.cell_center(cells[-1])) / 2
		var side := Vector3(_layout.front.y, 0, _layout.front.x).abs() * HospitalPlan.PARKING * MapLayout.CELL
		for way: float in [-1.0, 1.0]:
			if _layout.room_at(_layout.cell_at(at + side * way)) == room:
				_start(at + side * way, atan2(_layout.front.x, _layout.front.y))
				var text := words("AMBULANCES\nONLY", Vector3(0, 0.022, 0), 90, PAINT)
				text.rotation.x = -PI / 2
				_done()
	# Kit dropped on the way in.
	for cell in _free_cells(room).slice(0, 3):
		_start(MapLayout.cell_center(cell), roll(cell.x) * TAU)
		if roll(cell.y) > 0.5:
			flat(Vector2(0.5, 0.36), Vector2.ZERO, RED.darkened(0.1))
			flat(Vector2(0.2, 0.06), Vector2.ZERO, WHITE)
			flat(Vector2(0.06, 0.2), Vector2.ZERO, WHITE)
			for n in 5:
				flat(Vector2(0.16, 0.1), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 1.2, WHITE, roll(n, 3) * 3)
		else:
			blood(0.3)
		_done()
	for cell in _free_cells(room).slice(3, 6):
		_start(MapLayout.cell_center(cell))
		disc(0.5, Vector2.ZERO, Color(0.1, 0.11, 0.12), 0.6, roll(cell.x) * TAU)
		_done()


func _dress_garden(room: int) -> void:
	_wear_paths(room, Patterns.material(&"asphalt", Color(0.42, 0.41, 0.38)), 0.6)
	for cell in _free_cells(room).slice(0, 9):
		_start(MapLayout.cell_center(cell), roll(cell.x) * TAU)
		for n in 5:
			flat(Vector2(0.09, 0.06), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 1.2, some([Color(0.45, 0.26, 0.1), Color(0.5, 0.38, 0.12), Color(0.3, 0.2, 0.1)], n, 3), roll(n, 4) * 3)
		_done()


# --- Out of doors ---

func _dress_outside() -> void:
	var salt := 0
	for wall in _outer_walls():
		salt += 1
		# Nothing hangs over a window.
		var chance := 1.0 if wall.has_pane else roll(salt, 70)
		_start_outside(wall)
		# A band of stone at the foot of the wall.
		put(Vector3(1.5, 0.3, 0.05), Vector3.ZERO, CONCRETE.darkened(0.2))
		if chance < 0.14:
			bar(Vector3(0.5, 0, 0.08), Vector3(0.5, MapBuilder.HEIGHT, 0.08), 0.05, DARK.lightened(0.1))
			for y: float in [0.6, 1.9]:
				put(Vector3(0.18, 0.05, 0.12), Vector3(0.5, y, 0.06), DARK.lightened(0.1))
		elif chance < 0.24 and wall.height < 1.2:
			put(Vector3(0.7, 0.45, 0.06), Vector3(0, 1.9, 0.03), STEEL.darkened(0.25))
			for n in 5:
				put(Vector3(0.62, 0.03, 0.08), Vector3(0, 1.95 + n * 0.08, 0.035), STEEL)
			# Damp runs down from it.
			put(Vector3(0.3, 0.8, 0.006), Vector3(0.05, 1.08, 0.003), Color(0.2, 0.17, 0.14))
		elif chance < 0.32 and wall.is_near and wall.height < 1.0:
			put(Vector3(0.4, 0.5, 0.012), Vector3(0, 1.35, 0.01), WHITE)
			words("NO\nPARKING" if salt % 2 == 0 else "QUIET\nPLEASE", Vector3(0, 1.6, 0.02), 18, RED)
		_done()
	for way in _entrances():
		if way.is_window:
			continue
		_start(way.at, way.turn)
		_entrance(way)
		_done()
	_by_the_road()


## A roof to unload under, with a light and a red sign.
func _entrance(way: Dictionary) -> void:
	var is_main := _layout.room_at(_layout.cell_at(way.at + Vector3(way.out.x, 0, way.out.y) * 0.5)) == 0
	var width: float = way.width + 0.8
	put(Vector3(width, 0.14, 1.3), Vector3(0, 2.62, 0.66), CONCRETE.lightened(0.1))
	put(Vector3(0.9, 0.05, 0.2), Vector3(0, 2.57, 0.6), MapLook._glow(HospitalLook.TUBE))
	glim(Vector3(0, 2.3, 0.8), 5.0, 0.9, HospitalLook.TUBE)
	if is_main:
		put(Vector3(width, 0.36, 0.05), Vector3(0, 2.52, 1.32), RED.darkened(0.15))
		words("AMBULANCE ENTRANCE", Vector3(0, 2.7, 1.355), 30 if way.width > 2.0 else 24)
	flat(Vector2(way.width - 0.1, 0.8), Vector2(0, 0.45), DARK.lightened(0.05))
	for side: float in [-1.0, 1.0]:
		for n in 5:
			flat(Vector2(0.12, 0.2), Vector2(side * way.width / 2, 0.2 + n * 0.3), PAINT if n % 2 == 0 else DARK)


## The sign that everyone followed here, past the gate.
func _by_the_road() -> void:
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var side := Vector3(front.z, 0, front.x)
	var turn := atan2(front.x, front.z)
	var gate: Vector3 = _look._gate()
	_start(_past_everything(gate + front * 7.0 + side * 5.2, front), turn)
	for x: float in [-1.2, 1.2]:
		put(Vector3(0.12, 2.6, 0.12), Vector3(x, 0, 0), STEEL.darkened(0.3))
	put(Vector3(2.8, 1.5, 0.1), Vector3(0, 1.0, 0), BLUE)
	put(Vector3(2.6, 0.4, 0.12), Vector3(0, 1.1, 0), RED.darkened(0.1))
	for way: float in [0.0, PI]:
		var out := 0.07 if way == 0.0 else -0.07
		words(_layout.title, Vector3(0, 2.1, out), 48).rotation.y = way
		words("ACCIDENT & EMERGENCY", Vector3(0, 1.3, out), 34).rotation.y = way
	_done()
	# A line of people waited here once.
	for n in 5:
		_start(_past_everything(gate + front * (6.5 + n * 0.2) - side * (4.4 + n * 1.1), front), turn + 0.3 * (roll(n) - 0.5))
		if n % 2 == 0:
			can(0.2, 0.5, Vector3.ZERO, Color(0.8, 0.35, 0.1), 0.04)
			can(0.14, 0.09, Vector3(0, 0.2, 0), WHITE, 0.11)
		else:
			put(Vector3(1.0, 0.16, 0.05), Vector3(0, 0.75, 0), RED)
			for x: float in [-0.45, 0.45]:
				put(Vector3(0.05, 0.9, 0.3), Vector3(x, 0, 0), STEEL)
		_done()
