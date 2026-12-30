class_name StationFurniture
extends Furniture
## A polar station where a small crew spent the winter: everything has its place, most
## things are mended, and the last pages of the log were written in a hurry.

const SNOW := StationLook.SNOW
const METAL := StationLook.METAL
const DARK := StationLook.DARK
const YELLOW := StationLook.YELLOW
const ORANGE := StationLook.ORANGE
const OLIVE := StationLook.OLIVE
const HULL := StationLook.HULL
const FLOOD := StationLook.FLOOD
const PINE := Color(0.55, 0.42, 0.28)
const RUST := Color(0.36, 0.17, 0.1)
const NAVY := Color(0.2, 0.27, 0.4)
const ICE := Color(0.55, 0.78, 0.9)
const SCREEN := Color(0.1, 0.35, 0.45)
const GREEN_LIGHT := Color(0.1, 0.8, 0.3)
const RED_LIGHT := Color(0.85, 0.15, 0.08)
const WOOL: Array[Color] = [Color(0.22, 0.3, 0.42), Color(0.42, 0.2, 0.16), Color(0.3, 0.36, 0.24), Color(0.5, 0.42, 0.25)]
const TINS: Array[Color] = [Color(0.6, 0.18, 0.14), Color(0.7, 0.58, 0.25), Color(0.25, 0.42, 0.3), Color(0.3, 0.4, 0.55), Color(0.7, 0.7, 0.66)]
const SPINES: Array[Color] = [Color(0.36, 0.12, 0.1), Color(0.15, 0.24, 0.2), Color(0.2, 0.24, 0.36), Color(0.5, 0.42, 0.25), Color(0.6, 0.58, 0.5)]
const NAMES: Array[String] = ["OLSEN", "BRANDT", "ITO", "MOREAU", "KANE", "PETROV", "SILVA", "HART"]
const SIGNS := {&"bunks": "BUNKS", &"mess": "MESS", &"lab": "LAB", &"radio": "RADIO", &"generator": "POWER", &"tunnel": "TUNNEL",
	&"fuselage": "CABIN", &"pad": "LANDING PAD", &"depot": "DEPOT", &"ice": "ICE FIELD"}


func _wood(color := PINE) -> Material:
	return Patterns.material(&"floorboards", color)


# --- Furniture ---

func _draw(kind: StringName) -> Vector3:
	match kind:
		&"bunk":
			return _bunk()
		&"foot_lockers":
			return _foot_lockers()
		&"desk":
			return _desk()
		&"books":
			return _bookshelf()
		&"suits":
			return _suits()
		&"boots":
			return _boots()
		&"table":
			return _mess_table()
		&"cooker":
			return _cooker()
		&"galley":
			return _galley()
		&"fridge":
			return _fridge()
		&"stores":
			return _stores()
		&"bench":
			return _bench()
		&"microscope":
			return _microscope_bench()
		&"ice_cores":
			return _ice_cores()
		&"freezer":
			return _freezer()
		&"specimen":
			return _specimen()
		&"console":
			return _console()
		&"batteries":
			return _batteries()
		&"map_table":
			return _map_table()
		&"switchgear":
			return _switchgear()
		&"workbench":
			return _workbench()
		&"jump_seats":
			return _jump_seats()
		&"cargo":
			return _cargo()
	return Vector3.ZERO


## Two beds, one over the other, each kept its own way. The head is at one end.
func _bunk() -> Vector3:
	for x: float in [-1.08, 1.08]:
		for z: float in [-0.42, 0.42]:
			put(Vector3(0.06, 1.85, 0.06), Vector3(x, 0, z), METAL.darkened(0.3))
	for level in 2:
		var y := 0.4 + level * 0.95
		var blanket: Color = WOOL[int(roll(level) * 4)]
		put(Vector3(2.16, 0.07, 0.86), Vector3(0, y, 0), METAL.darkened(0.2))
		put(Vector3(2.08, 0.14, 0.8), Vector3(0, y + 0.07, 0), Color(0.6, 0.6, 0.56))
		put(Vector3(0.36, 0.11, 0.56), Vector3(-0.82, y + 0.21, 0), SNOW)
		if roll(level, 1) > 0.45:
			put(Vector3(1.0, 0.06, 0.84), Vector3(0.5, y + 0.2, 0), blanket)
			put(Vector3(0.4, 0.13, 0.7), Vector3(-0.12, y + 0.2, 0.06), blanket.lightened(0.08)).rotation.y = 0.3
			put(Vector3(0.6, 0.34, 0.04), Vector3(0.4, y - 0.12, 0.43), blanket.darkened(0.05))
		else:
			put(Vector3(1.5, 0.05, 0.84), Vector3(0.28, y + 0.2, 0), blanket)
			put(Vector3(0.16, 0.055, 0.845), Vector3(-0.4, y + 0.2, 0), SNOW)
		# Photographs by the pillow, and a lamp to read by.
		for n in 3:
			if roll(n, level + 2) > 0.3:
				put(Vector3(0.13, 0.17, 0.01), Vector3(-0.75 + n * 0.2, y + 0.42 + 0.05 * (n % 2), -0.47), some([PAPER, ICE.darkened(0.3), YELLOW.darkened(0.2)], n, level + 4)).rotation.z = (roll(n, 6) - 0.5) * 0.3
		can(0.05, 0.08, Vector3(-1.0, y + 0.55, -0.34), MapLook._glow(MapLook.LAMP) if level == 0 else DARK, 0.03)
	for n in 4:
		bar(Vector3(0.68, 0.3 + n * 0.32, 0.46), Vector3(1.04, 0.3 + n * 0.32, 0.46), 0.016, METAL)
	bar(Vector3(0.68, 0.1, 0.46), Vector3(0.68, 1.7, 0.46), 0.02, METAL)
	bar(Vector3(-0.9, 1.72, 0.42), Vector3(0.5, 1.72, 0.42), 0.018, METAL)
	put(Vector3(0.7, 0.22, 0.5), Vector3(-0.5, 0.02, 0.05), OLIVE.darkened(0.15))
	put(Vector3(0.24, 0.12, 0.3), Vector3(0.3, 0.0, 0.25), DARK)
	return Vector3(2.24, 1.85, 0.98)


func _foot_lockers() -> Vector3:
	for n in 2:
		var x := -0.34 + n * 0.68
		var is_open := roll(n) > 0.6
		put(Vector3(0.6, 0.42, 0.5), Vector3(x, 0, 0), OLIVE.lightened(0.05 * n))
		put(Vector3(0.62, 0.03, 0.52), Vector3(x, 0.3, 0), OLIVE.darkened(0.3))
		put(Vector3(0.1, 0.08, 0.02), Vector3(x, 0.3, 0.26), METAL)
		words(NAMES[(int(roll(0, 2) * 8) + n) % 8], Vector3(x, 0.16, 0.255), 22, PAPER)
		if is_open:
			put(Vector3(0.6, 0.5, 0.05), Vector3(x, 0.42, -0.25), OLIVE.lightened(0.05))
			put(Vector3(0.5, 0.08, 0.4), Vector3(x, 0.4, 0), WOOL[int(roll(n, 3) * 4)])
		else:
			put(Vector3(0.6, 0.08, 0.5), Vector3(x, 0.42, 0), OLIVE.lightened(0.05 * n))
			if roll(n, 4) > 0.5:
				put(Vector3(0.4, 0.1, 0.3), Vector3(x, 0.5, 0), WOOL[int(roll(n, 5) * 4)])
	return Vector3(1.36, 0.6, 0.56)


## Somewhere to write home from.
func _desk() -> Vector3:
	table(Vector3(1.3, 0.74, 0.6), Vector3(0, 0, -0.1), _wood(), METAL.darkened(0.3))
	put(Vector3(0.36, 0.5, 0.5), Vector3(0.42, 0.2, -0.1), OLIVE)
	for y: float in [0.3, 0.52]:
		put(Vector3(0.14, 0.02, 0.02), Vector3(0.42, y, 0.16), METAL)
	bar(Vector3(-0.5, 0.74, -0.3), Vector3(-0.42, 1.1, -0.26), 0.014, DARK)
	can(0.09, 0.09, Vector3(-0.36, 1.06, -0.2), DARK, 0.04)
	can(0.05, 0.02, Vector3(-0.36, 1.05, -0.2), MapLook._glow(MapLook.LAMP))
	put(Vector3(0.21, 0.012, 0.29), Vector3(-0.05, 0.74, -0.02), PAPER).rotation.y = 0.12
	put(Vector3(0.21, 0.012, 0.29), Vector3(-0.1, 0.752, -0.06), PAPER.lightened(0.08)).rotation.y = -0.1
	put(Vector3(0.15, 0.012, 0.012), Vector3(0.12, 0.745, 0.05), NAVY).rotation.y = 0.8
	can(0.04, 0.09, Vector3(0.3, 0.74, -0.24), TINS[0])
	put(Vector3(0.18, 0.22, 0.02), Vector3(0.02, 0.74, -0.34), PINE.darkened(0.3))
	put(Vector3(0.13, 0.17, 0.024), Vector3(0.02, 0.765, -0.34), ICE.darkened(0.25))
	chair(Vector3(-0.08, 0, 0.32), PI + 0.4, PINE.darkened(0.2))
	return Vector3(1.36, 0.9, 1.1)


func _bookshelf() -> Vector3:
	var heights := shelves(Vector3(1.3, 1.8, 0.34), Vector3.ZERO, 5, PINE, PINE.darkened(0.35))
	for row in heights.size():
		if row == 2:
			# Records, a chess clock, and the only plant for a thousand miles. It is dead.
			put(Vector3(0.4, 0.13, 0.26), Vector3(-0.35, heights[row], 0), DARK.lightened(0.1))
			can(0.11, 0.015, Vector3(-0.35, heights[row] + 0.13, 0), DARK)
			can(0.07, 0.12, Vector3(0.3, heights[row], 0), RUST, 0.09)
			for n in 4:
				bar(Vector3(0.3, heights[row] + 0.12, 0), Vector3(0.24 + 0.05 * n, heights[row] + 0.26 - 0.03 * n, 0.03 * n), 0.008, PINE.darkened(0.3))
		else:
			books(Vector3(-0.58, heights[row], 0), 0.75 + 0.4 * roll(row), 0.26, SPINES, row)
	return Vector3(1.32, 1.8, 0.4)


## Red suits on hooks, with a name over each. One hook is empty.
func _suits() -> Vector3:
	put(Vector3(1.4, 0.06, 0.5), Vector3(0, 1.85, 0), METAL)
	put(Vector3(1.4, 0.06, 0.5), Vector3(0, 0.02, 0), METAL.darkened(0.2))
	put(Vector3(1.4, 1.85, 0.03), Vector3(0, 0, -0.25), METAL.darkened(0.25))
	for x: float in [-0.7, 0.7]:
		put(Vector3(0.05, 1.9, 0.5), Vector3(x, 0, 0), METAL)
	var gone := int(roll(1) * 3)
	for n in 3:
		var x := (n - 1) * 0.45
		put(Vector3(0.36, 0.1, 0.02), Vector3(x, 1.72, 0.0), PAPER)
		words(NAMES[(int(roll(2) * 8) + n) % 8], Vector3(x, 1.77, 0.02), 16, DARK)
		if n == gone:
			put(Vector3(0.05, 0.06, 0.06), Vector3(x, 1.6, -0.1), DARK)
			continue
		var cloth: Color = [ORANGE, Color(0.7, 0.12, 0.1), ORANGE.darkened(0.15)][n]
		put(Vector3(0.36, 0.72, 0.26), Vector3(x, 0.95, 0), cloth)
		for side: float in [-0.2, 0.2]:
			put(Vector3(0.1, 0.62, 0.15), Vector3(x + side, 0.98, 0), cloth.darkened(0.08))
		orb(0.15, Vector3(x, 1.66, -0.03), cloth.darkened(0.2), Vector3(1, 0.6, 0.8))
		put(Vector3(0.36, 0.05, 0.265), Vector3(x, 1.2, 0), SNOW.darkened(0.2))
		for side: float in [-0.08, 0.08]:
			put(Vector3(0.13, 0.5, 0.18), Vector3(x + side, 0.45, 0), cloth.darkened(0.3))
			put(Vector3(0.13, 0.22, 0.3), Vector3(x + side, 0.08, 0.04), DARK)
	return Vector3(1.45, 1.92, 0.56)


func _boots() -> Vector3:
	put(Vector3(1.4, 0.05, 0.42), Vector3(0, 0.42, 0), _wood())
	for x: float in [-0.62, 0.62]:
		put(Vector3(0.06, 0.42, 0.38), Vector3(x, 0, 0), METAL.darkened(0.2))
	for n in 5:
		if roll(n) > 0.2:
			var x := -0.48 + n * 0.24
			for side: float in [-0.045, 0.045]:
				put(Vector3(0.08, 0.24, 0.1), Vector3(x + side, 0.02, -0.06), some([DARK, RUST, OLIVE.darkened(0.3)], n))
				put(Vector3(0.08, 0.09, 0.24), Vector3(x + side, 0.02, 0.02), some([DARK, RUST, OLIVE.darkened(0.3)], n))
	put(Vector3(0.3, 0.09, 0.24), Vector3(-0.35, 0.47, 0), WOOL[1])
	can(0.09, 0.24, Vector3(0.4, 0.47, 0), TINS[3])
	can(0.04, 0.06, Vector3(0.4, 0.71, 0), DARK)
	return Vector3(1.42, 0.6, 0.48)


## Supper, cards and a chess game that was going badly for black.
func _mess_table() -> Vector3:
	put(Vector3(2.4, 0.07, 0.85), Vector3(0, 0.73, 0), _wood())
	for x: float in [-0.9, 0.9]:
		put(Vector3(0.08, 0.73, 0.6), Vector3(x, 0, 0), METAL.darkened(0.3))
	for z: float in [-0.58, 0.58]:
		put(Vector3(2.2, 0.06, 0.26), Vector3(0, 0.42, z), _wood(PINE.darkened(0.15)))
		for x: float in [-0.85, 0.85]:
			put(Vector3(0.07, 0.42, 0.2), Vector3(x, 0, z), METAL.darkened(0.3))
	for n in 5:
		var at := Vector3(-0.95 + 0.42 * n, 0.8, 0.26 if n % 2 == 0 else -0.26)
		if roll(n) > 0.25:
			can(0.1, 0.02, at, METAL.lightened(0.3), 0.12)
			can(0.07, 0.015, at + Vector3.UP * 0.02, some([RUST, YELLOW.darkened(0.2), OLIVE], n))
		can(0.038, 0.09, at + Vector3(0.17, 0, 0.02), some(TINS, n, 1))
	put(Vector3(0.36, 0.03, 0.36), Vector3(0.75, 0.8, 0.0), PINE.darkened(0.4))
	for n in 16:
		if (n + n / 4) % 2 == 0:
			put(Vector3(0.085, 0.006, 0.085), Vector3(0.62 + 0.087 * (n % 4), 0.83, -0.13 + 0.087 * (n / 4)), PAPER)
	for n in 9:
		var spot := Vector3(0.62 + 0.087 * int(roll(n, 2) * 4), 0.836, -0.13 + 0.087 * int(roll(n, 3) * 4))
		can(0.018, 0.05 + 0.03 * (n % 3), spot, PAPER if n > 2 else DARK, 0.01)
	can(0.12, 0.2, Vector3(-0.1, 0.8, 0), METAL)
	can(0.03, 0.09, Vector3(-0.42, 0.83, 0.0), TINS[0]).rotation = Vector3(PI / 2, 0.4, 0)
	return Vector3(2.45, 0.9, 1.45)


func _cooker() -> Vector3:
	put(Vector3(1.0, 0.88, 0.7), Vector3.ZERO, METAL.lightened(0.15))
	put(Vector3(0.8, 0.44, 0.02), Vector3(0, 0.15, 0.35), DARK)
	bar(Vector3(-0.35, 0.65, 0.38), Vector3(0.35, 0.65, 0.38), 0.015, METAL.lightened(0.3))
	for n in 4:
		can(0.11, 0.02, Vector3(-0.24 + 0.48 * (n % 2), 0.88, -0.17 + 0.33 * (n / 2)), DARK)
		can(0.028, 0.03, Vector3(-0.3 + 0.2 * n, 0.76, 0.36), DARK).rotation.x = PI / 2
	can(0.16, 0.24, Vector3(-0.24, 0.9, -0.17), TINS[3])
	can(0.17, 0.02, Vector3(-0.17, 1.14, -0.13), TINS[3].darkened(0.2)).rotation.z = 0.2
	can(0.13, 0.05, Vector3(0.24, 0.9, 0.16), DARK)
	bar(Vector3(0.36, 0.93, 0.16), Vector3(0.62, 0.95, 0.24), 0.014, DARK)
	put(Vector3(1.0, 0.16, 0.6), Vector3(0, 1.85, -0.05), METAL)
	can(0.13, 1.0, Vector3(0, 2.0, -0.15), METAL.darkened(0.15))
	put(Vector3(1.3, 0.9, 0.02), Vector3(0, 0.9, -0.36), METAL.lightened(0.25))
	return Vector3(1.4, 1.0, 0.76)


func _galley() -> Vector3:
	put(Vector3(2.92, 0.84, 0.62), Vector3.ZERO, WOOL[0].lightened(0.15))
	for n in 5:
		put(Vector3(0.52, 0.66, 0.02), Vector3((n - 2) * 0.57, 0.1, 0.315), WOOL[0].lightened(0.25))
		put(Vector3(0.03, 0.12, 0.02), Vector3((n - 2) * 0.57 + 0.2, 0.55, 0.335), METAL)
	put(Vector3(2.94, 0.05, 0.68), Vector3(0, 0.84, 0), METAL.lightened(0.2))
	put(Vector3(0.6, 0.02, 0.42), Vector3(0.6, 0.875, 0.02), DARK.lightened(0.2))
	bar(Vector3(0.6, 0.89, -0.25), Vector3(0.6, 1.16, -0.25), 0.015, METAL)
	bar(Vector3(0.6, 1.16, -0.25), Vector3(0.6, 1.1, -0.05), 0.015, METAL)
	for n in 4:
		can(0.11, 0.015, Vector3(0.62, 0.9 + 0.018 * n, 0.03), METAL.lightened(0.3)).rotation.x = 0.1 * n
	put(Vector3(0.42, 0.03, 0.28), Vector3(-0.4, 0.89, 0.02), PINE)
	put(Vector3(0.24, 0.012, 0.03), Vector3(-0.35, 0.92, 0.05), METAL.lightened(0.4)).rotation.y = 0.5
	can(0.05, 0.12, Vector3(-0.5, 0.95, -0.02), TINS[0]).rotation.x = PI / 2
	put(Vector3(0.3, 0.2, 0.2), Vector3(-1.1, 0.89, -0.1), TINS[4])
	can(0.05, 0.1, Vector3(-0.75, 0.89, -0.15), TINS[1])
	# Mugs on hooks, one for everyone.
	put(Vector3(2.7, 0.04, 0.24), Vector3(0, 1.55, -0.2), _wood())
	for n in 8:
		if roll(n) > 0.25:
			can(0.04, 0.08, Vector3(-1.2 + n * 0.34, 1.43, -0.18), some(TINS, n, 1))
		if roll(n, 2) > 0.3:
			can(0.07, 0.17, Vector3(-1.22 + n * 0.34, 1.59, -0.2), some(TINS, n, 3))
	return Vector3(2.94, 0.95, 0.7)


func _fridge() -> Vector3:
	put(Vector3(1.0, 1.85, 0.72), Vector3.ZERO, SNOW.darkened(0.12))
	put(Vector3(1.01, 0.02, 0.73), Vector3(0, 1.2, 0), DARK)
	for y: float in [0.8, 1.35]:
		put(Vector3(0.04, 0.28, 0.06), Vector3(0.38, y, 0.38), METAL)
	for n in 6:
		if roll(n) > 0.25:
			put(Vector3(0.14, 0.18, 0.006), Vector3(-0.3 + 0.2 * (n % 3), 0.75 + 0.66 * (n / 3), 0.363), some([PAPER, YELLOW, ICE], n, 1)).rotation.z = (roll(n, 2) - 0.5) * 0.4
	put(Vector3(0.6, 0.3, 0.45), Vector3(-0.1, 1.85, 0), Color(0.56, 0.43, 0.28))
	return Vector3(1.05, 1.95, 0.78)


func _stores() -> Vector3:
	var heights := shelves(Vector3(2.7, 1.95, 0.5), Vector3.ZERO, 5, METAL.darkened(0.1))
	for row in heights.size():
		if row == 0:
			for n in 4:
				put(Vector3(0.52, 0.3, 0.42), Vector3(-0.98 + n * 0.65, heights[row], 0), some([OLIVE, PINE, OLIVE.lightened(0.1)], n))
			continue
		for n in 11:
			if roll(n, row) < 0.15:
				continue
			var look: Color = TINS[int(roll(n / 3, row + 2) * TINS.size())]
			can(0.09, 0.19, Vector3(-1.2 + n * 0.24, heights[row], 0.08), look)
			can(0.091, 0.07, Vector3(-1.2 + n * 0.24, heights[row] + 0.06, 0.08), PAPER)
	return Vector3(2.75, 1.95, 0.56)


func _screen(foot: Vector3, turn := 0.0) -> void:
	var whole := _node
	_node = Node3D.new()
	_node.position = foot
	_node.rotation.y = turn
	whole.add_child(_node)
	put(Vector3(0.24, 0.03, 0.2), Vector3.ZERO, DARK)
	put(Vector3(0.5, 0.38, 0.3), Vector3(0, 0.05, -0.05), PAPER.darkened(0.3))
	put(Vector3(0.42, 0.3, 0.01), Vector3(0, 0.09, 0.103), MapLook._glow(SCREEN))
	for n in 5:
		put(Vector3(0.05, 0.03 + 0.05 * roll(n, 60) * 3, 0.005), Vector3(-0.14 + n * 0.07, 0.12, 0.11), MapLook._glow(Color(0.4, 0.75, 0.7)))
	put(Vector3(0.44, 0.03, 0.16), Vector3(0, 0, 0.25), PAPER.darkened(0.2))
	_node = whole


func _stool(foot: Vector3) -> void:
	can(0.18, 0.05, foot + Vector3.UP * 0.55, DARK.lightened(0.1))
	can(0.025, 0.52, foot + Vector3.UP * 0.03, METAL)
	can(0.17, 0.03, foot, METAL.darkened(0.2))


func _bench() -> Vector3:
	put(Vector3(2.9, 0.06, 0.75), Vector3(0, 0.84, 0), SNOW.darkened(0.2))
	legs(Vector3(2.8, 0.84, 0.65), 0.06, METAL.darkened(0.3))
	put(Vector3(0.8, 0.6, 0.6), Vector3(-0.95, 0.1, 0), METAL)
	put(Vector3(0.7, 0.05, 0.6), Vector3(0.7, 0.25, 0), METAL)
	put(Vector3(0.4, 0.25, 0.36), Vector3(0.7, 0.3, 0), YELLOW)
	_screen(Vector3(0.1, 0.9, -0.12))
	# Samples from the drill, set out in order until there was no more time.
	put(Vector3(0.7, 0.03, 0.34), Vector3(-0.9, 0.9, 0.05), METAL.lightened(0.2))
	for n in 4:
		can(0.05, 0.3, Vector3(-1.15 + n * 0.16, 0.83, 0.05), ICE.darkened(0.1 * n)).rotation.x = PI / 2
	for n in 5:
		can(0.03, 0.14, Vector3(0.65 + n * 0.1, 0.9, -0.15), some([ICE, GREEN_LIGHT.darkened(0.4), PAPER], n))
	put(Vector3(0.21, 0.012, 0.29), Vector3(0.7, 0.9, 0.16), PAPER).rotation.y = 0.3
	put(Vector3(0.21, 0.012, 0.29), Vector3(1.0, 0.9, 0.12), PAPER).rotation.y = -0.4
	put(Vector3(2.6, 0.03, 0.24), Vector3(0, 1.62, -0.25), METAL)
	for n in 9:
		if roll(n, 3) > 0.25:
			put(Vector3(0.18, 0.2, 0.2), Vector3(-1.15 + n * 0.29, 1.65, -0.25), some([PINE, PAPER.darkened(0.1), OLIVE, ICE.darkened(0.3)], n, 4))
	_stool(Vector3(0.35, 0, 0.42))
	return Vector3(2.92, 1.0, 1.05)


func _microscope_bench() -> Vector3:
	table(Vector3(1.4, 0.88, 0.7), Vector3.ZERO, SNOW.darkened(0.2), METAL.darkened(0.3))
	put(Vector3(0.24, 0.05, 0.3), Vector3(-0.1, 0.88, 0), DARK.lightened(0.1))
	put(Vector3(0.07, 0.36, 0.07), Vector3(-0.1, 0.93, -0.1), SNOW)
	put(Vector3(0.18, 0.02, 0.18), Vector3(-0.1, 1.05, 0.03), DARK)
	can(0.03, 0.02, Vector3(-0.1, 1.07, 0.03), MapLook._glow(ICE))
	bar(Vector3(-0.1, 1.12, 0.04), Vector3(-0.1, 1.42, -0.02), 0.04, SNOW)
	for n in 6:
		can(0.045, 0.012, Vector3(0.25 + 0.11 * (n % 3), 0.88, -0.12 + 0.12 * (n / 3)), some([ICE, OLIVE, PAPER], n))
	put(Vector3(0.2, 0.03, 0.26), Vector3(-0.5, 0.88, 0.1), SPINES[2]).rotation.y = 0.2
	put(Vector3(0.7, 0.4, 0.5), Vector3(0.2, 0.05, 0), METAL)
	return Vector3(1.42, 1.0, 0.74)


## Thousands of years, labelled by depth.
func _ice_cores() -> Vector3:
	legs(Vector3(2.85, 1.7, 0.75), 0.06, METAL.darkened(0.3))
	for row in 4:
		put(Vector3(2.85, 0.04, 0.75), Vector3(0, 0.2 + row * 0.42, 0), METAL)
		for n in 3:
			if roll(n, row) < 0.15:
				continue
			var z := (n - 1) * 0.23
			var core := Shapes.cylinder(_node, 0.09, 2.5, Vector3(0, 0.33 + row * 0.42, z), ICE.darkened(0.12 * ((n + row) % 3)))
			core.rotation.z = PI / 2
			for x: float in [-0.9, 0.1, 0.8]:
				Shapes.cylinder(_node, 0.092, 0.05, Vector3(x + 0.1 * n, 0.33 + row * 0.42, z), OLIVE.lerp(ICE, 0.5)).rotation.z = PI / 2
		put(Vector3(0.4, 0.09, 0.01), Vector3(-1.0, 0.15 + row * 0.42, 0.38), PAPER)
		words("%d m" % (400 + row * 850), Vector3(-1.0, 0.195 + row * 0.42, 0.39), 14, DARK)
	return Vector3(2.88, 1.7, 0.8)


func _freezer() -> Vector3:
	put(Vector3(1.35, 0.85, 0.7), Vector3.ZERO, SNOW.darkened(0.1))
	put(Vector3(1.37, 0.1, 0.72), Vector3(0, 0.85, 0), SNOW)
	put(Vector3(0.3, 0.05, 0.05), Vector3(0, 0.84, 0.37), METAL)
	put(Vector3(0.06, 0.04, 0.02), Vector3(0.5, 0.2, 0.36), MapLook._glow(GREEN_LIGHT))
	put(Vector3(0.4, 0.24, 0.01), Vector3(-0.3, 0.4, 0.355), YELLOW)
	words("SAMPLES\nNOT FOOD", Vector3(-0.3, 0.52, 0.365), 17, DARK)
	put(Vector3(0.5, 0.28, 0.4), Vector3(0.3, 0.95, 0), ICE.darkened(0.15))
	put(Vector3(0.52, 0.06, 0.42), Vector3(0.3, 1.23, 0), SNOW)
	return Vector3(1.4, 1.05, 0.76)


## Something the drill brought up. On some maps the glass has gone, and so has it.
func _specimen() -> Vector3:
	var is_out := roll(1) > 0.6
	can(0.52, 0.3, Vector3.ZERO, DARK)
	can(0.54, 0.05, Vector3(0, 0.3, 0), YELLOW)
	for n in 4:
		can(0.025, 0.02, Vector3(-0.15 + 0.1 * n, 0.16, 0.51), MapLook._glow(RED_LIGHT if is_out else GREEN_LIGHT)).rotation.x = PI / 2
	can(0.5, 0.2, Vector3(0, 1.95, 0), DARK)
	for n in 4:
		var angle := n * TAU / 4 + 0.4
		bar(Vector3(cos(angle), 0, sin(angle)) * 0.47 + Vector3.UP * 0.3, Vector3(cos(angle), 0, sin(angle)) * 0.47 + Vector3.UP * 1.95, 0.02, METAL)
	bar(Vector3(0, 2.15, 0), Vector3(0, MapBuilder.HEIGHT, 0), 0.07, METAL)
	if is_out:
		for n in 9:
			var angle := n * TAU / 9
			var shard := put(Vector3(0.26, 0.2 + 0.45 * roll(n), 0.015), Vector3(cos(angle) * 0.42, 0.35, sin(angle) * 0.42), StationLook._tank())
			shard.rotation.y = -angle + PI / 2
		can(0.4, 0.05, Vector3(0, 0.35, 0), Color(0.1, 0.24, 0.13))
	else:
		can(0.42, 1.6, Vector3(0, 0.35, 0), StationLook._tank())
		orb(0.2, Vector3(0.02, 1.1, 0), Color(0.12, 0.22, 0.14), Vector3(1, 2.1, 0.8))
		orb(0.15, Vector3(-0.02, 1.6, 0.02), Color(0.12, 0.22, 0.14))
		for side: float in [-1.0, 1.0]:
			bar(Vector3(side * 0.14, 1.35, 0), Vector3(side * 0.24, 0.8, 0.1), 0.035, Color(0.12, 0.22, 0.14))
	glim(Vector3(0, 1.1, 0.8), 3.0, 0.5, Color(0.3, 0.95, 0.5))
	return Vector3(1.08, 2.15, 1.08)


## Someone was still calling when they left the chair. The headset hangs by its lead.
func _console() -> Vector3:
	put(Vector3(2.8, 0.75, 0.7), Vector3(0, 0, -0.18), OLIVE.darkened(0.2))
	put(Vector3(2.85, 0.05, 0.8), Vector3(0, 0.75, -0.13), METAL.darkened(0.1))
	put(Vector3(2.8, 0.9, 0.36), Vector3(0, 0.8, -0.35), OLIVE)
	for n in 4:
		var x := (n - 1.5) * 0.68
		put(Vector3(0.6, 0.8, 0.02), Vector3(x, 0.85, -0.17), OLIVE.lightened(0.1) if n % 2 == 0 else DARK.lightened(0.08))
		Shapes.cylinder(_node, 0.14, 0.03, Vector3(x, 1.42, -0.15), MapLook._glow([Color(0.12, 0.5, 0.22), Color(0.6, 0.4, 0.1), Color(0.12, 0.5, 0.22), SCREEN][n])).rotation.x = PI / 2
		for i in 6:
			can(0.022, 0.03, Vector3(x - 0.2 + 0.08 * i, 1.08 + 0.08 * (i % 2), -0.15), METAL.lightened(0.2)).rotation.x = PI / 2
		put(Vector3(0.05, 0.04, 0.03), Vector3(x + 0.2, 0.94, -0.16), MapLook._glow(RED_LIGHT if n % 2 == 0 else GREEN_LIGHT))
	can(0.06, 0.03, Vector3(-0.35, 0.8, 0.08), DARK)
	bar(Vector3(-0.35, 0.82, 0.08), Vector3(-0.3, 1.06, 0.1), 0.01, METAL)
	orb(0.035, Vector3(-0.3, 1.08, 0.11), DARK)
	for n in 4:
		put(Vector3(0.21, 0.01, 0.29), Vector3(0.2 + n * 0.14, 0.8 + 0.004 * n, 0.08), PAPER.darkened(0.05 * n)).rotation.y = roll(n) - 0.5
	bar(Vector3(0.95, 0.78, 0.27), Vector3(0.98, 0.36, 0.3), 0.008, DARK)
	for side: float in [-0.07, 0.07]:
		can(0.045, 0.04, Vector3(0.98 + side, 0.26, 0.3), DARK).rotation.z = PI / 2
	bar(Vector3(0.91, 0.3, 0.3), Vector3(1.05, 0.3, 0.3), 0.012, DARK)
	chair(Vector3(-0.1, 0, 0.42), PI + 1.0, DARK.lightened(0.15))
	return Vector3(2.85, 1.7, 1.2)


func _batteries() -> Vector3:
	legs(Vector3(1.35, 1.35, 0.55), 0.05, METAL.darkened(0.3))
	for row in 3:
		put(Vector3(1.35, 0.04, 0.55), Vector3(0, 0.12 + row * 0.45, 0), METAL)
		for n in 4:
			var x := -0.48 + n * 0.32
			put(Vector3(0.26, 0.26, 0.4), Vector3(x, 0.16 + row * 0.45, 0), DARK.lightened(0.06))
			for side: float in [-0.07, 0.07]:
				can(0.02, 0.04, Vector3(x + side, 0.42 + row * 0.45, 0.1), METAL)
			if n < 3:
				bar(Vector3(x + 0.07, 0.45 + row * 0.45, 0.1), Vector3(x + 0.25, 0.45 + row * 0.45, 0.1), 0.012, RED_LIGHT.darkened(0.2))
	return Vector3(1.4, 1.42, 0.6)


## The ground they searched, square by square.
func _map_table() -> Vector3:
	table(Vector3(2.4, 0.85, 1.0), Vector3.ZERO, _wood(), METAL.darkened(0.3))
	put(Vector3(1.8, 0.012, 0.85), Vector3(-0.1, 0.85, 0), PAPER)
	for spot: Vector4 in [Vector4(-0.5, 0.1, 0.5, 0.4), Vector4(0.2, -0.12, 0.6, 0.35), Vector4(0.5, 0.2, 0.3, 0.24)]:
		put(Vector3(spot.z, 0.014, spot.w), Vector3(spot.x, 0.85, spot.y), ICE.lightened(0.2)).rotation.y = spot.x
	for n in 7:
		put(Vector3(0.008, 0.016, 0.83), Vector3(-0.9 + n * 0.27, 0.85, 0), NAVY)
	for n in 4:
		put(Vector3(1.78, 0.016, 0.008), Vector3(-0.1, 0.85, -0.3 + n * 0.2), NAVY)
	for n in 6:
		var at := Vector3(-0.8 + 0.25 * n, 0.86, (roll(n) - 0.5) * 0.6)
		for turn: float in [0.8, -0.8]:
			put(Vector3(0.12, 0.012, 0.02), at, RED_LIGHT.darkened(0.2)).rotation.y = turn
	can(0.04, 0.02, Vector3(0.95, 0.85, 0.2), YELLOW)
	put(Vector3(0.4, 0.02, 0.04), Vector3(0.5, 0.86, -0.3), PINE).rotation.y = 0.3
	can(0.04, 0.09, Vector3(1.0, 0.85, -0.25), TINS[0])
	return Vector3(2.45, 0.9, 1.05)


## Grey cupboards of switches. One stands open, with its insides out.
func _switchgear() -> Vector3:
	put(Vector3(1.4, 1.9, 0.5), Vector3.ZERO, METAL.darkened(0.05))
	put(Vector3(0.62, 1.7, 0.02), Vector3(-0.34, 0.1, 0.25), METAL.lightened(0.12))
	put(Vector3(0.62, 1.7, 0.01), Vector3(0.34, 0.1, 0.25), DARK)
	for row in 4:
		for n in 4:
			put(Vector3(0.09, 0.16, 0.04), Vector3(0.13 + n * 0.14, 1.45 - row * 0.32, 0.26), DARK.lightened(0.2))
			put(Vector3(0.03, 0.06, 0.05), Vector3(0.13 + n * 0.14, 1.5 - row * 0.32, 0.27), RED_LIGHT if roll(n, row) > 0.8 else SNOW)
	for n in 5:
		bar(Vector3(0.12 + n * 0.1, 0.4, 0.27), Vector3(0.2 + n * 0.08, 0.05 + 0.05 * n, 0.3), 0.01, [RED_LIGHT, NAVY, YELLOW][n % 3])
	for n in 2:
		can(0.12, 0.03, Vector3(-0.48 + 0.28 * n, 1.5, 0.265), PAPER).rotation.x = PI / 2
		put(Vector3(0.1, 0.01, 0.01), Vector3(-0.48 + 0.28 * n, 1.5, 0.285), RED_LIGHT).rotation.z = 0.7 + n
	put(Vector3(0.3, 0.26, 0.012), Vector3(-0.34, 0.9, 0.262), YELLOW)
	words("DANGER\nHIGH VOLTAGE", Vector3(-0.34, 1.03, 0.275), 13, DARK)
	put(Vector3(0.06, 0.05, 0.03), Vector3(-0.5, 1.25, 0.27), MapLook._glow(GREEN_LIGHT))
	put(Vector3(0.06, 0.05, 0.03), Vector3(-0.3, 1.25, 0.27), MapLook._glow(RED_LIGHT))
	return Vector3(1.42, 1.9, 0.62)


func _workbench() -> Vector3:
	put(Vector3(2.8, 0.08, 0.72), Vector3(0, 0.84, 0), _wood())
	for x: float in [-1.25, 1.25]:
		put(Vector3(0.1, 0.84, 0.62), Vector3(x, 0, 0), METAL.darkened(0.3))
	put(Vector3(0.7, 0.55, 0.55), Vector3(0.75, 0.15, 0), TINS[0].darkened(0.15))
	for y: float in [0.2, 0.38, 0.55]:
		put(Vector3(0.62, 0.13, 0.02), Vector3(0.75, y, 0.28), TINS[0])
	put(Vector3(2.7, 0.8, 0.03), Vector3(0, 1.15, -0.35), METAL.darkened(0.2))
	for n in 9:
		if roll(n) < 0.2:
			continue
		var x := -1.15 + n * 0.29
		match n % 3:
			0:
				bar(Vector3(x, 1.4, -0.31), Vector3(x, 1.75, -0.31), 0.016, METAL.lightened(0.2))
				can(0.04, 0.02, Vector3(x, 1.77, -0.32), METAL.lightened(0.2)).rotation.x = PI / 2
			1:
				bar(Vector3(x, 1.5, -0.31), Vector3(x, 1.78, -0.31), 0.015, ORANGE)
				put(Vector3(0.14, 0.06, 0.05), Vector3(x, 1.75, -0.31), DARK)
			2:
				for ring in 2:
					Shapes.cylinder(_node, 0.11 - 0.03 * ring, 0.03, Vector3(x, 1.6, -0.32 + 0.02 * ring), DARK if ring == 0 else ORANGE).rotation.x = PI / 2
	# A pump in pieces.
	can(0.13, 0.2, Vector3(-0.4, 0.92, 0.02), METAL)
	can(0.17, 0.04, Vector3(-0.05, 0.92, 0.08), METAL.lightened(0.15))
	for n in 5:
		can(0.018, 0.02, Vector3(0.2 + 0.07 * n, 0.92, 0.1 * (n % 2)), METAL.lightened(0.3))
	bar(Vector3(0.65, 0.94, 0.0), Vector3(0.95, 0.94, 0.14), 0.016, METAL.lightened(0.3))
	put(Vector3(0.3, 0.03, 0.2), Vector3(-0.9, 0.92, 0.05), RUST)
	return Vector3(2.85, 1.0, 0.78)


## Folding seats along the side, with belts left hanging.
func _jump_seats() -> Vector3:
	bar(Vector3(-1.4, 0.45, -0.1), Vector3(1.4, 0.45, -0.1), 0.025, METAL)
	bar(Vector3(-1.4, 1.35, -0.26), Vector3(1.4, 1.35, -0.26), 0.025, METAL)
	for n in 5:
		var x := (n - 2) * 0.57
		var is_up := roll(n) > 0.75
		put(Vector3(0.48, 0.72, 0.05), Vector3(x, 0.55, -0.24), NAVY)
		if is_up:
			put(Vector3(0.46, 0.44, 0.06), Vector3(x, 0.46, -0.16), NAVY.darkened(0.15))
		else:
			put(Vector3(0.48, 0.06, 0.46), Vector3(x, 0.42, 0.02), NAVY.darkened(0.1))
		for side: float in [-0.13, 0.13]:
			put(Vector3(0.04, 0.6, 0.02), Vector3(x + side, 0.7, -0.205), ORANGE.darkened(0.2))
		if n < 4:
			put(Vector3(0.04, 0.45, 0.04), Vector3(x + 0.28, 0, 0.2), METAL.darkened(0.2))
	if roll(9) > 0.4:
		put(Vector3(0.4, 0.26, 0.24), Vector3(0.57, 0.48, 0.03), OLIVE)
	put(Vector3(0.5, 0.3, 0.3), Vector3(-0.6, 0, -0.05), WOOL[1].darkened(0.2))
	return Vector3(2.88, 1.38, 0.58)


## Crates under a net that has come loose at one end.
func _cargo() -> Vector3:
	put(Vector3(1.4, 0.1, 1.0), Vector3.ZERO, _wood(PINE.darkened(0.2)))
	put(Vector3(0.75, 0.7, 0.85), Vector3(-0.28, 0.1, 0), OLIVE)
	put(Vector3(0.5, 0.5, 0.8), Vector3(0.4, 0.1, 0), PINE)
	put(Vector3(0.7, 0.4, 0.6), Vector3(-0.2, 0.8, -0.05), METAL.lightened(0.05))
	put(Vector3(0.36, 0.24, 0.5), Vector3(0.42, 0.6, 0.0), WOOL[1])
	for n in 5:
		bar(Vector3(-0.6 + n * 0.3, 0.1, 0.46), Vector3(-0.5 + n * 0.2, 1.22, 0.24), 0.012, YELLOW)
	for y: float in [0.35, 0.65, 0.95]:
		bar(Vector3(-0.62, y, 0.46 - y * 0.2 + 0.03), Vector3(0.62, y - 0.05, 0.46 - y * 0.2 + 0.03), 0.012, YELLOW)
	words("FRAGILE", Vector3(-0.28, 0.42, 0.432), 26, PAPER)
	return Vector3(1.45, 1.25, 1.05)


# --- Small things in rooms ---

func _dress_room(room: int, kind: StringName) -> void:
	var is_inside := _layout.building_of[room] != MapLayout.OUTSIDE
	if is_inside and kind != &"fuselage":
		_name_ways_out(room)
	match kind:
		&"bunks":
			_calendar()
			_washing_line(room)
			_photos()
			_mat(room, WOOL[int(roll(1) * 4)])
			_towels()
			_drop_clothes(room)
		&"mess":
			_dartboard()
			_calendar()
			_flag()
			_duty_board()
			_photos()
			_spill(room, RUST)
		&"lab":
			_duty_board()
			_chart()
			_poster("SPECIMENS ARE\nNOT TO BE FED", YELLOW)
			_towels()
			_spill(room, Color(0.12, 0.3, 0.15))
			_drop_papers(room, 1)
		&"radio":
			_clocks()
			_frantic_notes()
			_chart()
			_flag()
			_drop_papers(room, 3)
			_cables(room)
		&"generator":
			_poster("EAR DEFENDERS\nMUST BE WORN", NAVY)
			_pipes(room, 2)
			_tools_on_wall()
			_oil(room)
			_cables(room)
		&"tunnel":
			_dress_tunnel(room)
		&"fuselage":
			_dress_cabin(room)
		&"pad":
			_dress_pad(room)
		&"depot":
			_trodden(room, 9)
			_drop_papers(room, 1)
		&"ice":
			_dress_ice(room)
	if is_inside:
		_extinguisher()
		if roll(61) > 0.55:
			_trouble(room)


func _name_ways_out(room: int) -> void:
	for opening: Dictionary in _layout.doors + _layout.doorways:
		if room not in opening.rooms:
			continue
		var other: int = opening.rooms[0] if opening.rooms[1] == room else opening.rooms[1]
		var cells := MapLayout.edge_cells(opening.edges[0])
		var into := cells[0] - cells[1] if _layout.room_at(cells[0]) == room else cells[1] - cells[0]
		var at := (MapLayout.edge_center(opening.edges[0]) + MapLayout.edge_center(opening.edges[-1])) / 2
		_start(at + Vector3(into.x, 0, into.y) * MapBuilder.THICK / 2, atan2(into.x, into.y))
		put(Vector3(1.1, 0.26, 0.03), Vector3(0, 2.4, 0.015), YELLOW)
		words(SIGNS.get(_layout.kinds[other], ""), Vector3(0, 2.53, 0.035), 30, DARK)
		_done()


## The days they had been here. The crosses stop.
func _calendar() -> void:
	if not hang(1.1):
		return
	put(Vector3(0.6, 0.8, 0.012), Vector3(0, 1.2, 0.006), PAPER)
	put(Vector3(0.54, 0.26, 0.014), Vector3(0, 1.7, 0.007), ICE.darkened(0.25))
	var last := 9 + int(roll(20) * 14)
	for n in 28:
		var at := Vector3(-0.23 + 0.077 * (n % 7), 1.58 - 0.09 * (n / 7), 0.013)
		put(Vector3(0.065, 0.075, 0.003), at, SNOW)
		if n < last:
			for turn: float in [0.8, -0.8]:
				put(Vector3(0.07, 0.01, 0.005), at + Vector3(0, 0.035, 0.002), RED_LIGHT.darkened(0.2)).rotation.z = turn
	_done()


## Socks and shirts drying, above everyone's heads.
func _washing_line(room: int) -> void:
	_start(_middle(room), _lengthways(room))
	bar(Vector3(-1.8, 2.75, 0.8), Vector3(1.8, 2.75, 0.8), 0.008, PAPER)
	for n in 6:
		if roll(n, 21) > 0.2:
			var long := roll(n, 22) > 0.5
			put(Vector3(0.36 if long else 0.14, 0.42 if long else 0.26, 0.03), Vector3(-1.4 + n * 0.55, 2.74 - (0.42 if long else 0.26), 0.8), some(WOOL + [PAPER], n, 23))
	_done()


func _photos() -> void:
	if not hang(1.2):
		return
	for n in 6:
		if roll(n, 24) > 0.15:
			var at := Vector3(-0.32 + 0.3 * (n % 3), 1.4 + 0.32 * (n / 3), 0.004)
			var tilt := (roll(n, 25) - 0.5) * 0.3
			put(Vector3(0.2, 0.22, 0.008), at, PAPER.lightened(0.1)).rotation.z = tilt
			put(Vector3(0.16, 0.14, 0.01), at + Vector3(0, 0.055, 0), some([ICE.darkened(0.3), YELLOW.darkened(0.3), OLIVE, WOOL[1]], n, 26)).rotation.z = tilt
	_done()


func _mat(room: int, color: Color) -> void:
	_start(_middle(room), _lengthways(room))
	flat(Vector2(2.2, 1.4), Vector2.ZERO, color)
	for side: float in [-0.55, 0.55]:
		flat(Vector2(2.2, 0.1), Vector2(0, side), PAPER.darkened(0.2))
	_done()


func _towels() -> void:
	if not hang(0.1):
		return
	put(Vector3(1.0, 0.08, 0.03), Vector3(0, 1.72, 0.015), PINE)
	for n in 4:
		var x := -0.36 + n * 0.24
		put(Vector3(0.02, 0.02, 0.06), Vector3(x, 1.74, 0.04), METAL)
		if roll(n, 27) > 0.35:
			put(Vector3(0.2, 0.55 + 0.15 * (n % 2), 0.05), Vector3(x, 1.05, 0.045), some(WOOL + [SNOW, ORANGE], n, 28))
	_done()


func _drop_clothes(room: int) -> void:
	for cell in _free_cells(room).slice(0, 2):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		flat(Vector2(0.45, 0.5), Vector2.ZERO, some(WOOL, cell.x))
		flat(Vector2(0.75, 0.16), Vector2(0, -0.14), some(WOOL, cell.x).darkened(0.08))
		_done()


func _dartboard() -> void:
	if not hang(1.0):
		return
	put(Vector3(0.8, 0.8, 0.02), Vector3(0, 1.3, 0.01), PINE.darkened(0.3))
	for ring: Array in [[0.28, DARK], [0.22, PAPER.darkened(0.1)], [0.15, OLIVE], [0.08, PAPER.darkened(0.1)], [0.03, RED_LIGHT.darkened(0.2)]]:
		Shapes.cylinder(_node, ring[0], 0.03 + 0.04 * (0.28 - ring[0]), Vector3(0, 1.7, 0.03), ring[1]).rotation.x = PI / 2
	for n in 3:
		var at := Vector3((roll(n, 29) - 0.5) * 0.4, 1.7 + (roll(n, 30) - 0.5) * 0.4, 0.04)
		bar(at, at + Vector3(0, 0.02, 0.09), 0.008, some([ORANGE, NAVY], n, 31))
	_done()


func _flag() -> void:
	if not hang(1.4):
		return
	var pair: Array = [[NAVY, YELLOW], [WOOL[1], SNOW], [OLIVE, SNOW]][_layout.map_seed % 3]
	put(Vector3(1.1, 0.7, 0.012), Vector3(0, 1.55, 0.006), pair[0])
	put(Vector3(1.1, 0.12, 0.014), Vector3(0, 1.84, 0.006), pair[1])
	put(Vector3(0.12, 0.7, 0.014), Vector3(-0.2, 1.55, 0.006), pair[1])
	_done()


## Whose turn it is, and who is not coming back.
func _duty_board() -> void:
	if not hang(1.1):
		return
	put(Vector3(1.1, 0.85, 0.03), Vector3(0, 1.2, 0.015), METAL)
	put(Vector3(1.04, 0.79, 0.034), Vector3(0, 1.23, 0.015), SNOW)
	for n in 5:
		var y := 1.92 - n * 0.14
		words(NAMES[(_layout.map_seed + n) % 8], Vector3(-0.28, y, 0.036), 17, NAVY)
		if roll(n, 32) > 0.55:
			put(Vector3(0.4, 0.014, 0.006), Vector3(-0.28, y, 0.036), RED_LIGHT.darkened(0.1))
			words("MISSING", Vector3(0.28, y, 0.036), 17, RED_LIGHT.darkened(0.1))
		else:
			for i in 3:
				if roll(n, 33 + i) > 0.4:
					put(Vector3(0.07, 0.07, 0.004), Vector3(0.12 + i * 0.16, y - 0.035, 0.034), OLIVE.lightened(0.2))
	_done()


func _chart() -> void:
	if not hang(1.2):
		return
	put(Vector3(1.2, 0.8, 0.012), Vector3(0, 1.3, 0.006), PAPER)
	put(Vector3(1.06, 0.012, 0.014), Vector3(0, 1.4, 0.007), DARK)
	put(Vector3(0.012, 0.6, 0.014), Vector3(-0.52, 1.4, 0.007), DARK)
	for n in 12:
		var tall := 0.1 + 0.035 * n * roll(n, 36) + (0.12 if n > 9 else 0.0)
		put(Vector3(0.05, tall, 0.016), Vector3(-0.45 + n * 0.083, 1.41, 0.007), ICE.darkened(0.35) if n < 10 else RED_LIGHT.darkened(0.1))
	_done()


func _poster(text: String, look: Color) -> void:
	if not hang(1.2):
		return
	put(Vector3(0.9, 0.5, 0.014), Vector3(0, 1.45, 0.007), look)
	words(text, Vector3(0, 1.7, 0.018), 24, DARK if look == YELLOW else SNOW)
	_done()


## The time at home, in three places. One has stopped.
func _clocks() -> void:
	if not hang(1.8):
		return
	for n in 3:
		var x := (n - 1) * 0.46
		Shapes.cylinder(_node, 0.17, 0.05, Vector3(x, 2.2, 0.025), DARK).rotation.x = PI / 2
		Shapes.cylinder(_node, 0.145, 0.055, Vector3(x, 2.2, 0.025), SNOW).rotation.x = PI / 2
		put(Vector3(0.014, 0.11, 0.008), Vector3(x, 2.2, 0.056), DARK)
		put(Vector3(0.08, 0.016, 0.008), Vector3(x + (0.035 if n != 1 else -0.035), 2.192, 0.056), DARK)
		words(["HOME", "BASE", "HERE"][n], Vector3(x, 1.96, 0.02), 15, SNOW)
	_done()


func _frantic_notes() -> void:
	if not hang(1.8):
		return
	put(Vector3(1.2, 0.75, 0.02), Vector3(0, 1.75, 0.01), PINE.darkened(0.2))
	for n in 11:
		put(Vector3(0.17, 0.2, 0.005), Vector3(-0.45 + 0.18 * (n % 6), 1.82 + 0.3 * (n / 6), 0.024 + 0.001 * n), some([PAPER, YELLOW, SNOW], n, 37)).rotation.z = (roll(n, 38) - 0.5) * 0.6
	words("NO ANSWER", Vector3(0.1, 1.98, 0.045), 26, RED_LIGHT.darkened(0.2)).rotation.z = 0.12
	_done()


func _drop_papers(room: int, piles: int) -> void:
	for cell in _free_cells(room).slice(2, 2 + piles):
		_start(MapLayout.cell_center(cell))
		papers(5, 0.6)
		_done()


func _spill(room: int, look: Color) -> void:
	var cells := _free_cells(room)
	if cells.is_empty():
		return
	_start(MapLayout.cell_center(cells[0]))
	disc(0.34, Vector2.ZERO, look, 0.65, roll(2) * 3)
	for n in 5:
		disc(0.05, Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 1.1, look)
	_done()


func _oil(room: int) -> void:
	for cell in _free_cells(room).slice(0, 3):
		_start(MapLayout.cell_center(cell))
		disc(0.4, Vector2.ZERO, Color(0.07, 0.07, 0.08), 0.65, roll(cell.x) * TAU)
		disc(0.13, Vector2(0.5, 0.1), Color(0.07, 0.07, 0.08))
		_done()
	# A spanner, where it was dropped.
	var cells := _free_cells(room)
	_start(MapLayout.cell_center(cells[-1]), roll(4) * TAU)
	flat(Vector2(0.36, 0.045), Vector2.ZERO, METAL.lightened(0.25))
	disc(0.045, Vector2(0.18, 0), METAL.lightened(0.25))
	_done()


## Heavy cables along the floor, taped down.
func _cables(room: int) -> void:
	var rect := _layout.rooms[room]
	var length := maxi(rect.size.x, rect.size.y) * MapLayout.CELL
	_start(_middle(room), _lengthways(room))
	for n in 2:
		flat(Vector2(length - 0.4, 0.035), Vector2(0, 0.9 + n * 0.07), DARK)
	for x: float in [-0.3, 0.05, 0.35]:
		flat(Vector2(0.1, 0.3), Vector2(x * length, 0.94), YELLOW)
	_done()


## Pipes high along every plain stretch of wall.
func _pipes(_room: int, count: int) -> void:
	for spot in _spots.duplicate():
		_start_on_wall(spot.cell, spot.dir)
		for n in count:
			bar(Vector3(-0.75, 2.6 + n * 0.14, 0.09), Vector3(0.75, 2.6 + n * 0.14, 0.09), 0.045, [METAL.lightened(0.1), RUST, METAL.darkened(0.2)][n])
		put(Vector3(0.05, 0.1 + 0.14 * count, 0.06), Vector3(0.3, 2.52, 0.03), DARK)
		_done()


func _tools_on_wall() -> void:
	if not hang(0.8):
		return
	put(Vector3(1.0, 0.7, 0.02), Vector3(0, 1.2, 0.01), METAL.darkened(0.25))
	for n in 5:
		if roll(n, 39) > 0.2:
			bar(Vector3(-0.4 + n * 0.2, 1.3, 0.04), Vector3(-0.4 + n * 0.2, 1.62 + 0.06 * (n % 2), 0.04), 0.016, METAL.lightened(0.2) if n % 2 == 0 else ORANGE)
			can(0.035, 0.02, Vector3(-0.4 + n * 0.2, 1.72, 0.03), METAL.lightened(0.2)).rotation.x = PI / 2
	_done()


func _extinguisher() -> void:
	if not hang(0.1):
		return
	can(0.075, 0.42, Vector3(0, 0.75, 0.08), RED_LIGHT.darkened(0.2))
	can(0.03, 0.08, Vector3(0, 1.17, 0.08), DARK)
	put(Vector3(0.2, 0.2, 0.01), Vector3(0, 1.4, 0.005), RED_LIGHT.darkened(0.2))
	_done()


func _trouble(room: int) -> void:
	var cells := _free_cells(room)
	if cells.is_empty():
		return
	_start(MapLayout.cell_center(cells[-1]))
	blood()
	for n in 5:
		disc(0.11, Vector2(0.28 + n * 0.2, 0.08 * n), BLOOD.lightened(0.02), 0.45, 0.4)
	_done()


## Pipes and trays overhead, and frost creeping in from the ends.
func _dress_tunnel(room: int) -> void:
	_pipes(room, 3)
	for part in _layout.parts(room):
		var length := maxi(part.size.x, part.size.y) * MapLayout.CELL
		_start(MapLayout.rect_center(part), 0.0 if part.size.x >= part.size.y else PI / 2)
		flat(Vector2(length - 0.2, 0.9), Vector2.ZERO, DARK.lightened(0.08))
		for side: float in [-0.5, 0.5]:
			flat(Vector2(length - 0.2, 0.06), Vector2(0, side), YELLOW)
		_done()
	for opening: Dictionary in _layout.doors + _layout.doorways + _layout.windows:
		var edge: Vector3i = opening.edges[0] if opening.has("edges") else opening.edge
		for cell in MapLayout.edge_cells(edge):
			if _layout.room_at(cell) != room:
				continue
			_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
			disc(0.55, Vector2.ZERO, _look._ground(SNOW), 0.75)
			disc(0.28, Vector2(0.55, 0.3), _look._ground(SNOW), 0.8)
			_done()
	_poster("CLIP ON TO THE ROPE\nBEFORE GOING OUT", YELLOW)
	_towels()
	_photos()


## Masks hang from the roof, and bags have come down out of the racks.
func _dress_cabin(room: int) -> void:
	var rect := _layout.rooms[room]
	var length := maxi(rect.size.x, rect.size.y) * MapLayout.CELL
	_start(_middle(room), _lengthways(room))
	for n in roundi(length / 1.1):
		var x := -length / 2 + 0.6 + n * 1.1
		for side: float in [-1.0, 1.0]:
			if roll(n, 40 + int(side)) > 0.45:
				var low := 2.2 + 0.15 * roll(n, 42)
				bar(Vector3(x, 2.98, side * 1.1), Vector3(x + 0.05, low, side * 1.1), 0.006, PAPER)
				can(0.05, 0.08, Vector3(x + 0.05, low - 0.08, side * 1.1), YELLOW, 0.035)
	flat(Vector2(length - 0.3, 1.0), Vector2.ZERO, NAVY.darkened(0.2))
	_done()
	for cell in _free_cells(room).slice(0, 4):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		flat(Vector2(0.5, 0.34), Vector2.ZERO, some(WOOL, cell.x))
		flat(Vector2(0.4, 0.3), Vector2(0.45, 0.1), some(WOOL + [PAPER], cell.y), 0.4)
		_done()
	_poster("FASTEN YOUR\nHARNESS", RED_LIGHT.darkened(0.2))


# --- Out of doors ---

func _dress_pad(room: int) -> void:
	_wear_paths(room, Patterns.material(&"snow", Color(0.5, 0.53, 0.58)), 0.5)
	# The tracks of whatever is parked here, back the way it came.
	for prop: Dictionary in _layout.props:
		if prop.kind == &"snowcat" and _layout.room_at(prop.cells[0]) == room:
			var way: Vector2i = prop.cells[-1] - prop.cells[0]
			var at := (MapLayout.cell_center(prop.cells[0]) + MapLayout.cell_center(prop.cells[-1])) / 2
			for n in range(3, 16):
				var spot := at - Vector3(way.x, 0, way.y) * n * 0.5
				if _layout.room_at(_layout.cell_at(spot)) != room:
					break
				_start(spot, atan2(-way.y, way.x))
				for side: float in [-0.5, 0.5]:
					flat(Vector2(0.3, 0.34), Vector2(0, side), Color(0.42, 0.45, 0.5))
				_done()
	_trodden(room, 5)


func _trodden(room: int, count: int) -> void:
	for cell in _free_cells(room).slice(0, count):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		for n in 5:
			disc(0.09, Vector2(-0.6 + n * 0.32, 0.12 if n % 2 == 0 else -0.12), Color(0.58, 0.62, 0.68), 0.5)
		_done()


## What came off the aeroplane on its way in, thicker towards the hull.
func _dress_ice(room: int) -> void:
	for cell in _free_cells(room).slice(0, 14):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		for n in 3:
			flat(Vector2(0.15 + 0.4 * roll(n, cell.x), 0.1 + 0.2 * roll(n, cell.y)), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 1.1, some([HULL.darkened(0.1), METAL, ORANGE, DARK], n, cell.x), roll(n, 3) * 3)
		if roll(cell.y) > 0.7:
			disc(0.5, Vector2(0.1, 0.1), DARK.lightened(0.15), 0.6)
		_done()


func _dress_outside() -> void:
	var salt := 0
	for wall in _outer_walls():
		if wall.kind == &"wreck":
			continue
		salt += 1
		# Nothing hangs over a porthole.
		var chance := 1.0 if wall.has_pane else roll(salt, 70)
		_start_outside(wall)
		# Snow has blown up against the foot of the wall.
		if wall.height == 0.0 or not wall.is_near:
			put(Vector3(1.52, 0.07 + 0.05 * int(roll(salt, 71) * 3), 0.14), Vector3.ZERO, _look._ground(SNOW))
		bar(Vector3(-0.75, 2.72, 0.06), Vector3(0.75, 2.72, 0.06), 0.03, DARK)
		if chance < 0.15 and wall.height < 1.2:
			put(Vector3(0.6, 0.42, 0.08), Vector3(0, 1.9, 0.04), METAL)
			for n in 4:
				put(Vector3(0.54, 0.03, 0.1), Vector3(0, 1.95 + n * 0.09, 0.045), DARK)
			# Ice hangs from it.
			for n in 4:
				can(0.001, 0.1 + 0.12 * roll(n, salt), Vector3(-0.22 + n * 0.14, 1.9 - (0.1 + 0.12 * roll(n, salt)), 0.06), ICE.lightened(0.3), 0.022)
		elif chance < 0.25 and wall.is_near and wall.height < 0.8:
			for n in 2:
				bar(Vector3(-0.2 + n * 0.4, 0.75, 0.05), Vector3(-0.2 + n * 0.4, 1.85, 0.05), 0.018, PINE)
				put(Vector3(0.26, 0.32, 0.03), Vector3(-0.2 + n * 0.4, 0.5, 0.05), ORANGE if n == 0 else METAL)
		elif chance < 0.3:
			bar(Vector3(0.3, 0, 0.06), Vector3(0.3, 2.72, 0.06), 0.03, DARK)
			put(Vector3(0.26, 0.36, 0.1), Vector3(0.3, 1.2, 0.05), METAL.darkened(0.1))
		_done()
	var number := 0
	for way in _entrances():
		if way.is_window or way.kind == &"wreck":
			continue
		number += 1
		_start(way.at, way.turn)
		_porch(way, number)
		_done()
	_guide_ropes()
	_signpost()


## A hood with snow on it, a red lamp, and the number of the hut.
func _porch(way: Dictionary, number: int) -> void:
	var width: float = way.width + 0.5
	put(Vector3(width, 0.08, 0.8), Vector3(0, 2.42, 0.4), METAL.darkened(0.2))
	put(Vector3(width + 0.04, 0.12, 0.84), Vector3(0, 2.5, 0.4), _look._ground(SNOW))
	for x: float in [-0.5, 0.5]:
		for n in 4:
			var long := 0.08 + 0.14 * roll(n, number + 3)
			can(0.001, long, Vector3(x * width * (0.25 + 0.2 * n) * 1.1, 2.42 - long, 0.78), ICE.lightened(0.3), 0.02)
	can(0.09, 0.14, Vector3(0, 2.28, 0.4), MapLook._glow(Color(1.0, 0.55, 0.25)))
	glim(Vector3(0, 2.1, 0.7), 4.5, 0.9, Color(1.0, 0.62, 0.34))
	flat(Vector2(way.width - 0.1, 0.9), Vector2(0, 0.5), METAL.darkened(0.3))
	for n in 5:
		flat(Vector2(way.width - 0.2, 0.03), Vector2(0, 0.15 + n * 0.17), DARK)
	if _has_wall_beside(way):
		put(Vector3(0.44, 0.44, 0.02), Vector3(1.1, 1.75, 0.03), YELLOW)
		words(str(number), Vector3(1.1, 1.97, 0.045), 64, DARK)


## Lines strung overhead from door to door, to find the way by in a storm.
func _guide_ropes() -> void:
	var doors := _entrances().filter(func(way: Dictionary) -> bool: return not way.is_window and way.kind != &"wreck")
	for i in range(1, doors.size()):
		var from: Vector3 = doors[i - 1].at + Vector3.UP * 2.75
		var to: Vector3 = doors[i].at + Vector3.UP * 2.75
		var is_clear := from.distance_to(to) > 3.0
		for n in range(1, 24):
			var cell := _layout.cell_at(from.lerp(to, n / 24.0) * Vector3(1, 0, 1))
			if _layout.building_at(cell) != MapLayout.OUTSIDE or _look.height_at(cell) > 2.3:
				is_clear = false
		if not is_clear:
			continue
		_start(Vector3.ZERO)
		for n in 8:
			var a := from.lerp(to, n / 8.0) + Vector3.DOWN * 0.3 * sin(n * PI / 8)
			var b := from.lerp(to, (n + 1) / 8.0) + Vector3.DOWN * 0.3 * sin((n + 1) * PI / 8)
			bar(a, b, 0.014, ORANGE)
			if n > 0:
				put(Vector3(0.16, 0.13, 0.02), a + Vector3.DOWN * 0.13, RED_LIGHT if n % 2 == 0 else YELLOW).rotation.y = atan2(-(to - from).z, (to - from).x)
		_done()


## How far it is to anywhere else, past the fence.
func _signpost() -> void:
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var side := Vector3(front.z, 0, front.x)
	var rect := _layout.rooms[0]
	var reach := (rect.size.x if front.x != 0.0 else rect.size.y) * MapLayout.CELL / 2
	_start(_past_everything(_middle(0) + front * (reach + 7.0) + side * 4.5, front), atan2(front.x, front.z))
	put(Vector3(0.14, 3.0, 0.14), Vector3.ZERO, PINE.darkened(0.3))
	var places := ["LONDON 15 890 km", "OSLO 16 730 km", "TOKYO 14 040 km", "SOUTH POLE 1 300 km", "HOME"]
	for n in 5:
		var arrow := Node3D.new()
		arrow.position = Vector3(0, 2.75 - n * 0.32, 0)
		arrow.rotation.y = (roll(n, 80) - 0.5) * 1.4
		_node.add_child(arrow)
		var way := 1.0 if n % 2 == 0 else -1.0
		Shapes.box(arrow, Vector3(1.4, 0.24, 0.05), Vector3(way * 0.55, 0, 0.09), some([YELLOW, WOOL[1], SNOW, NAVY.lightened(0.2)], n, 81))
		for turn: float in [0.0, PI]:
			var text := Shapes.label(arrow, places[(_layout.map_seed + n) % 5], Vector3(way * 0.55, 0, 0.12 if turn == 0.0 else 0.06), 26)
			text.rotation.y = turn
	_done()
	_start(_past_everything(_middle(0) + front * (reach + 6.5) - side * 5.0, front), atan2(front.x, front.z) + 0.1)
	for x: float in [-1.2, 1.2]:
		put(Vector3(0.12, 2.0, 0.12), Vector3(x, 0, 0), METAL.darkened(0.3))
	put(Vector3(2.7, 0.75, 0.07), Vector3(0, 1.1, 0), _look._palette.hut)
	put(Vector3(2.74, 0.1, 0.12), Vector3(0, 1.85, 0), SNOW)
	for turn: float in [0.0, PI]:
		words(_layout.title, Vector3(0, 1.47, 0.05 if turn == 0.0 else -0.05), 54, SNOW).rotation.y = turn
	_done()
