class_name FarmFurniture
extends Furniture
## A farm that was worked until the night everyone left it: supper on the table, a
## saddle half mended, washing still out.

const TIMBER := MapLook.TIMBER
const TRIM := FarmLook.TRIM
const PLANK := FarmLook.PLANK
const METAL := FarmLook.METAL
const IRON := Color(0.13, 0.13, 0.15)
const OAK := Color(0.4, 0.27, 0.17)
const PINE := Color(0.55, 0.41, 0.26)
const CREAM := Color(0.8, 0.77, 0.66)
const LEATHER := Color(0.3, 0.16, 0.09)
const BRICK := Color(0.45, 0.26, 0.21)
const SACKING := Color(0.62, 0.52, 0.36)
const BRASS := Color(0.68, 0.52, 0.2)
const CLOTH: Array[Color] = [Color(0.42, 0.14, 0.13), Color(0.2, 0.29, 0.38), Color(0.28, 0.36, 0.24), Color(0.52, 0.4, 0.2)]
const JARS: Array[Color] = [Color(0.6, 0.2, 0.12), Color(0.7, 0.5, 0.15), Color(0.35, 0.45, 0.2), Color(0.5, 0.3, 0.4)]
const SPINES: Array[Color] = [Color(0.36, 0.12, 0.1), Color(0.15, 0.24, 0.2), Color(0.2, 0.2, 0.32), Color(0.44, 0.34, 0.2), Color(0.5, 0.45, 0.36)]


func _boards(color := OAK) -> Material:
	return Patterns.material(&"floorboards", color)


func _hay() -> Material:
	return Patterns.material(&"straw", FarmLook.STRAW)


# --- Furniture ---

func _draw(kind: StringName) -> Vector3:
	match kind:
		&"stove":
			return _stove()
		&"counter":
			return _counter()
		&"sink":
			return _sink()
		&"dresser":
			return _dresser()
		&"pantry", &"shelf":
			return _store_shelves(kind == &"pantry")
		&"kindling":
			return _kindling()
		&"dining":
			return _dining()
		&"fireplace":
			return _fireplace()
		&"bookcase":
			return _bookcase()
		&"sofa", &"armchair":
			return _sofa(2.2 if kind == &"sofa" else 0.95)
		&"piano":
			return _piano()
		&"clock":
			return _clock()
		&"side_table":
			return _side_table()
		&"card_table":
			return _card_table()
		&"bed", &"small_bed":
			return _bed(kind == &"bed")
		&"wardrobe":
			return _wardrobe()
		&"washstand", &"dressing":
			return _dressing(kind == &"washstand")
		&"toy_box":
			return _toy_box()
		&"feed_bins", &"grain_bin":
			return _bins(2 if kind == &"feed_bins" else 1)
		&"tool_rack":
			return _tool_rack()
		&"loft_ladder":
			return _loft_ladder()
		&"churns":
			return _churns()
		&"saddles":
			return _saddles()
		&"harness":
			return _harness()
		&"boots":
			return _boots()
		&"manger":
			return _manger()
		&"scales":
			return _scales()
		&"perches":
			return _perches()
		&"egg_crates":
			return _egg_crates()
		&"feeder":
			can(0.36, 0.06, Vector3.ZERO, METAL.darkened(0.2))
			can(0.24, 0.5, Vector3(0, 0.06, 0), METAL)
			can(0.26, 0.2, Vector3(0, 0.56, 0), METAL.darkened(0.15), 0.03)
			return Vector3(0.8, 0.8, 0.8)
		&"mower":
			return _mower()
		&"engine":
			return _engine()
		&"workbench":
			return _workbench()
		&"pump":
			return _pump()
		&"chopping":
			return _chopping()
		&"hay_rack":
			return _hay_rack()
		&"compost":
			return _compost()
		&"potting":
			return _potting()
	return Vector3.ZERO


func _stove() -> Vector3:
	put(Vector3(1.1, 0.1, 0.7), Vector3.ZERO, IRON.darkened(0.3))
	put(Vector3(1.15, 0.8, 0.75), Vector3(0, 0.08, 0), IRON)
	put(Vector3(1.22, 0.05, 0.8), Vector3(0, 0.88, 0), IRON.lightened(0.12))
	put(Vector3(1.15, 0.45, 0.12), Vector3(0, 0.93, -0.33), IRON)
	put(Vector3(1.2, 0.04, 0.26), Vector3(0, 1.36, -0.27), IRON.lightened(0.1))
	put(Vector3(0.36, 0.24, 0.03), Vector3(-0.28, 0.42, 0.38), MapLook._glow(Color(1.0, 0.35, 0.1)))
	for y: float in [0.48, 0.55]:
		put(Vector3(0.4, 0.025, 0.05), Vector3(-0.28, y, 0.385), IRON)
	put(Vector3(0.44, 0.44, 0.03), Vector3(0.28, 0.26, 0.38), IRON.lightened(0.08))
	put(Vector3(0.3, 0.03, 0.05), Vector3(0.28, 0.62, 0.41), BRASS)
	can(0.09, MapBuilder.HEIGHT - 1.3, Vector3(0.3, 1.3, -0.26), IRON)
	# Supper is still on.
	can(0.16, 0.2, Vector3(-0.28, 0.93, 0.05), METAL.darkened(0.25))
	bar(Vector3(-0.44, 1.1, 0.05), Vector3(-0.12, 1.1, 0.05), 0.012, IRON)
	can(0.13, 0.14, Vector3(0.27, 0.93, 0.1), CLOTH[1], 0.09)
	bar(Vector3(0.38, 1.0, 0.1), Vector3(0.47, 1.08, 0.1), 0.02, CLOTH[1])
	can(0.06, 0.16, Vector3(0.45, 1.4, -0.27), CREAM)
	_look._waver(_look._light(_node, Vector3(0, 0.6, 0.6), 3.5, 0.7, Color(1.0, 0.45, 0.16)), 3)
	return Vector3(1.4, 1.0, 0.85)


## Cupboards under a worktop, as long as the cells they fill.
func _units(width: float, color: Color) -> void:
	put(Vector3(width, 0.1, 0.55), Vector3(0, 0, -0.04), TIMBER.darkened(0.4))
	put(Vector3(width, 0.76, 0.62), Vector3(0, 0.1, -0.02), color)
	var count := roundi(width / 0.5)
	for n in count:
		var x := ((n + 0.5) / count - 0.5) * width
		put(Vector3(width / count - 0.06, 0.62, 0.02), Vector3(x, 0.16, 0.3), color.lightened(0.12))
		orb(0.022, Vector3(x + 0.14, 0.66, 0.325), BRASS)
	put(Vector3(width, 0.05, 0.7), Vector3(0, 0.86, 0), _boards(PINE))


func _is_long() -> bool:
	return _length() > 1


## The cells the prop being drawn takes up along its wall.
func _length() -> int:
	for prop in _layout.props:
		var middle := (MapLayout.cell_center(prop.cells[0]) + MapLayout.cell_center(prop.cells[-1])) / 2
		if middle.distance_squared_to(_node.position) < 0.01:
			var span: Vector2i = (prop.cells[-1] - prop.cells[0]).abs()
			return maxi(span.x, span.y) + 1
	return 1


func _counter() -> Vector3:
	var width := _length() * MapLayout.CELL
	_units(width, Color(0.4, 0.5, 0.44))
	# A shelf on the wall above, with what is used every day.
	put(Vector3(width - 0.2, 0.04, 0.24), Vector3(0, 1.62, -0.24), _boards(PINE))
	for x: float in [-0.5, 0.5]:
		put(Vector3(0.04, 0.2, 0.2), Vector3(x * (width - 0.5), 1.42, -0.25), OAK)
	for n in roundi(width / 0.2) - 1:
		if roll(n) > 0.2:
			can(0.055, 0.14 + 0.05 * int(roll(n, 1) * 2), Vector3(-width / 2 + 0.2 + n * 0.2, 1.66, -0.24), some(JARS + [CREAM, CREAM], n, 2))
	put(Vector3(0.42, 0.03, 0.28), Vector3(-0.2, 0.91, 0.06), PINE.lightened(0.15))
	orb(0.12, Vector3(-0.26, 0.98, 0.06), Color(0.6, 0.38, 0.17), Vector3(1.3, 0.75, 0.9))
	put(Vector3(0.09, 0.06, 0.15), Vector3(-0.08, 0.94, 0.06), Color(0.72, 0.55, 0.32))
	put(Vector3(0.24, 0.01, 0.03), Vector3(0.08, 0.94, 0.12), METAL.lightened(0.3)).rotation.y = 0.5
	can(0.09, 0.2, Vector3(width / 2 - 0.22, 0.91, -0.16), CREAM, 0.07)
	for n in 4:
		bar(Vector3(width / 2 - 0.22, 1.05, -0.16), Vector3(width / 2 - 0.3 + n * 0.05, 1.32, -0.2 + 0.03 * n), 0.009, OAK)
	return Vector3(width, 0.95, 0.72)


func _sink() -> Vector3:
	_units(FULL, Color(0.4, 0.5, 0.44))
	put(Vector3(0.8, 0.24, 0.56), Vector3(-0.15, 0.7, 0.1), TRIM)
	put(Vector3(0.66, 0.01, 0.42), Vector3(-0.15, 0.935, 0.1), Color(0.25, 0.3, 0.3))
	put(Vector3(0.9, 0.5, 0.03), Vector3(-0.1, 0.94, -0.32), Patterns.material(&"tiles", CREAM))
	bar(Vector3(-0.15, 0.95, -0.26), Vector3(-0.15, 1.25, -0.26), 0.022, METAL)
	bar(Vector3(-0.15, 1.25, -0.26), Vector3(-0.15, 1.22, 0.02), 0.02, METAL)
	# Dishes drying, and some that never were washed.
	for n in 5:
		var plate := can(0.12, 0.012, Vector3(0.36 + n * 0.055, 1.0, 0.0), TRIM)
		plate.rotation.z = PI / 2 - 0.15
	put(Vector3(0.36, 0.03, 0.34), Vector3(0.47, 0.92, 0.0), OAK)
	for n in 3:
		can(0.11, 0.015, Vector3(-0.2 + 0.02 * n, 0.94 + n * 0.018, 0.1), TRIM.darkened(0.1 * n))
	put(Vector3(0.3, 0.42, 0.015), Vector3(0.5, 0.42, 0.335), CLOTH[0].lightened(0.35))
	return Vector3(FULL, 0.96, 0.72)


func _dresser() -> Vector3:
	put(Vector3(1.4, 0.85, 0.55), Vector3(0, 0, 0), OAK)
	put(Vector3(1.46, 0.05, 0.6), Vector3(0, 0.85, 0), OAK.lightened(0.1))
	for x: float in [-0.35, 0.35]:
		put(Vector3(0.6, 0.18, 0.02), Vector3(x, 0.62, 0.28), OAK.lightened(0.12))
		put(Vector3(0.6, 0.5, 0.02), Vector3(x, 0.07, 0.28), OAK.lightened(0.07))
		orb(0.025, Vector3(x, 0.71, 0.3), BRASS)
	put(Vector3(1.4, 1.15, 0.04), Vector3(0, 0.9, -0.26), OAK.darkened(0.2))
	for x: float in [-0.68, 0.68]:
		put(Vector3(0.05, 1.15, 0.26), Vector3(x, 0.9, -0.15), OAK)
	put(Vector3(1.5, 0.07, 0.34), Vector3(0, 2.05, -0.13), OAK.lightened(0.1))
	for row in 2:
		put(Vector3(1.32, 0.035, 0.24), Vector3(0, 1.28 + row * 0.4, -0.15), OAK)
		for n in 5:
			if roll(n, row) > 0.15:
				var plate := can(0.13, 0.014, Vector3(-0.52 + n * 0.26, 1.44 + row * 0.4, -0.2), TRIM if row == 0 else CLOTH[1].lightened(0.45))
				plate.rotation.x = PI / 2 - 0.18
	for n in 4:
		can(0.04, 0.08, Vector3(-0.45 + n * 0.16, 0.9, 0.1), TRIM)
	can(0.1, 0.2, Vector3(0.42, 0.9, 0.05), CLOTH[1].lightened(0.3), 0.06)
	return Vector3(FULL, 2.1, 0.62)


## Preserves in a pantry, or paint and nails in a shed.
func _store_shelves(is_food: bool) -> Vector3:
	var heights := shelves(Vector3(1.4, 2.0, 0.5), Vector3.ZERO, 4, _boards(PINE if is_food else PLANK), TIMBER.darkened(0.2))
	for row in heights.size():
		var y := heights[row]
		if row == 0:
			for n in 2:
				if is_food:
					orb(0.2, Vector3(-0.35 + n * 0.55, y + 0.13, 0), SACKING, Vector3(1.2, 0.75, 0.95))
				else:
					put(Vector3(0.45, 0.3, 0.36), Vector3(-0.35 + n * 0.62, y, 0), Patterns.material(&"planks", PLANK))
			continue
		for n in 7:
			if roll(n, row) < 0.22:
				continue
			var at := Vector3(-0.55 + n * 0.18, y, 0.04 - 0.1 * (n % 2))
			if is_food:
				can(0.065, 0.17, at, some(JARS, n, row))
				can(0.068, 0.025, at + Vector3.UP * 0.17, BRASS)
			else:
				can(0.075, 0.15, at, some([METAL, METAL.darkened(0.3), CLOTH[0], CLOTH[1], CREAM], n, row))
	return Vector3(1.45, 2.0, 0.55)


func _kindling() -> Vector3:
	put(Vector3(1.0, 0.06, 0.6), Vector3.ZERO, TIMBER)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.27, 0.27]:
			put(Vector3(0.06, 0.8, 0.06), Vector3(x, 0, z), TIMBER)
	for row in 5:
		for n in 6:
			var end := Vector3((n - 2.5) * 0.155 + (0.04 if row % 2 else -0.03), 0.13 + row * 0.13, 0)
			bar(end + Vector3.BACK * 0.27, end + Vector3.FORWARD * 0.27, 0.07, some([TIMBER.lightened(0.1), OAK, PLANK.darkened(0.1)], n, row))
	return Vector3(1.1, 0.85, 0.65)


## Supper for as many as lived here. Someone left in a hurry.
func _dining() -> Vector3:
	table(Vector3(1.9, 0.78, 0.8), Vector3.ZERO, _boards(OAK.lightened(0.1)), OAK)
	put(Vector3(1.0, 0.006, 0.82), Vector3(0, 0.78, 0), CLOTH[0].lightened(0.25))
	var fallen := int(roll(1) * 4)
	for n in 4:
		var side := 1.0 if n % 2 == 0 else -1.0
		var x := -0.5 if n < 2 else 0.5
		if n == fallen:
			chair(Vector3(x * 2.35, 0, side * 0.25), side * 1.2, OAK, true)
		else:
			chair(Vector3(x, 0, side * 0.47), PI if side > 0 else 0.0, OAK)
		can(0.13, 0.015, Vector3(x, 0.785, side * 0.24), TRIM)
		if roll(n, 2) > 0.35:
			orb(0.07, Vector3(x + 0.02, 0.81, side * 0.24), some([Color(0.5, 0.3, 0.15), JARS[2], Color(0.75, 0.62, 0.35)], n), Vector3(1.1, 0.4, 0.8))
		put(Vector3(0.015, 0.008, 0.17), Vector3(x + 0.18, 0.786, side * 0.24), METAL.lightened(0.3))
		if roll(n, 3) > 0.25:
			can(0.035, 0.1, Vector3(x - 0.17, 0.785, side * 0.13), METAL.lightened(0.2))
	can(0.17, 0.12, Vector3(0, 0.785, 0), CREAM, 0.2)
	orb(0.15, Vector3(0, 0.89, 0), Color(0.45, 0.25, 0.12), Vector3(1, 0.3, 1))
	bar(Vector3(0.04, 0.9, 0.02), Vector3(0.24, 1.03, 0.1), 0.01, METAL)
	can(0.03, 0.18, Vector3(-0.27, 0.785, 0.02), CREAM)
	var bottle := can(0.045, 0.24, Vector3(0.78, 0.71, 0.1), Color(0.14, 0.26, 0.16))
	bottle.rotation = Vector3(PI / 2, 0.6, 0)
	return Vector3(2.7, 0.85, 1.4)


func _fireplace() -> Vector3:
	var stone := Patterns.material(&"brick", BRICK)
	for x: float in [-0.78, 0.78]:
		put(Vector3(0.5, 1.2, 0.6), Vector3(x, 0, -0.05), stone)
	put(Vector3(2.06, 0.32, 0.6), Vector3(0, 0.9, -0.05), stone)
	put(Vector3(1.06, 0.9, 0.08), Vector3(0, 0, -0.3), IRON.darkened(0.5))
	put(Vector3(1.6, MapBuilder.HEIGHT - 1.3, 0.42), Vector3(0, 1.3, -0.14), stone)
	put(Vector3(2.3, 0.08, 0.78), Vector3(0, 1.22, 0), _boards(OAK.darkened(0.1)))
	put(Vector3(2.0, 0.05, 0.72), Vector3(0, 0, 0.0), Color(0.33, 0.32, 0.32))
	for n in 3:
		bar(Vector3(-0.3 + n * 0.1, 0.16 + n * 0.06, -0.16 + 0.1 * n), Vector3(0.28 - n * 0.06, 0.13 + n * 0.09, -0.02 - 0.08 * n), 0.055, TIMBER.darkened(0.55))
	put(Vector3(0.6, 0.05, 0.26), Vector3(0, 0.06, -0.1), MapLook._glow(Color(1.0, 0.3, 0.06)))
	for n in 4:
		can(0.08, 0.22 + 0.08 * (n % 2), Vector3(-0.21 + n * 0.14, 0.18, -0.1), MapLook._glow(Color(1.0, 0.45 + 0.08 * (n % 2), 0.12)), 0.0)
	glim(Vector3(0, 0.6, 0.6), 4.5, 1.1, Color(1.0, 0.5, 0.2))
	# The mantelpiece.
	put(Vector3(0.26, 0.3, 0.14), Vector3(0, 1.3, 0.1), OAK)
	can(0.09, 0.02, Vector3(0, 1.46, 0.17), CREAM).rotation.x = PI / 2
	for x: float in [-0.7, 0.7]:
		can(0.045, 0.05, Vector3(x, 1.3, 0.12), BRASS)
		can(0.022, 0.2, Vector3(x, 1.34, 0.12), CREAM)
	for n in 2:
		var photo := put(Vector3(0.16, 0.2, 0.02), Vector3(-0.4 + n * 0.75, 1.3, 0.12), OAK.darkened(0.3))
		photo.rotation.x = -0.15
		put(Vector3(0.11, 0.15, 0.02), Vector3(-0.4 + n * 0.75, 1.325, 0.125), CREAM.darkened(0.15)).rotation.x = -0.15
	put(Vector3(0.95, 0.62, 0.04), Vector3(0, 1.85, 0.09), BRASS.darkened(0.35))
	put(Vector3(0.83, 0.3, 0.05), Vector3(0, 2.11, 0.09), Color(0.45, 0.52, 0.55))
	put(Vector3(0.83, 0.2, 0.05), Vector3(0, 1.91, 0.09), Color(0.3, 0.36, 0.2))
	put(Vector3(0.14, 0.14, 0.055), Vector3(0.18, 2.08, 0.09), FarmLook.PALETTES[0].barn)
	# Irons, and wood for the evening.
	bar(Vector3(0.95, 0.0, 0.3), Vector3(0.9, 0.75, 0.2), 0.012, IRON)
	bar(Vector3(1.02, 0.0, 0.3), Vector3(1.0, 0.7, 0.2), 0.012, IRON)
	return Vector3(2.35, 1.3, 0.8)


func _bookcase() -> Vector3:
	var heights := shelves(Vector3(1.4, 2.05, 0.34), Vector3.ZERO, 5, OAK, OAK.darkened(0.3))
	for row in heights.size():
		if row == 2:
			can(0.07, 0.16, Vector3(-0.4, heights[row], 0), CLOTH[1].lightened(0.2), 0.045)
			books(Vector3(-0.1, heights[row], 0), 0.6, 0.28, SPINES, row * 5)
		else:
			books(Vector3(-0.6, heights[row], 0), 1.2, 0.3, SPINES, row * 5)
	return Vector3(1.45, 2.05, 0.42)


func _sofa(width: float) -> Vector3:
	var cloth: Color = CLOTH[_layout.map_seed % 4]
	put(Vector3(width, 0.3, 0.8), Vector3(0, 0.1, 0), cloth.darkened(0.15))
	put(Vector3(width, 0.55, 0.22), Vector3(0, 0.38, -0.3), cloth)
	for x: float in [-0.5, 0.5]:
		put(Vector3(0.2, 0.56, 0.84), Vector3(x * (width - 0.2), 0.08, 0.01), cloth)
		bar(Vector3(x * (width - 0.2), 0.64, -0.36), Vector3(x * (width - 0.2), 0.64, 0.42), 0.11, cloth)
		put(Vector3(0.07, 0.1, 0.07), Vector3(x * (width - 0.12), 0, 0.34), OAK.darkened(0.3))
	var count := maxi(1, roundi(width / 0.75))
	var room := width - 0.42
	for n in count:
		put(Vector3(room / count - 0.02, 0.14, 0.6), Vector3(((n + 0.5) / count - 0.5) * room, 0.4, 0.1), cloth.lightened(0.07))
	if width > 1.5:
		put(Vector3(0.36, 0.34, 0.13), Vector3(-0.6, 0.55, -0.1), CREAM.darkened(0.1)).rotation = Vector3(-0.3, 0.1, 0.2)
		# A blanket thrown over one arm.
		put(Vector3(0.5, 0.03, 0.7), Vector3(0.62, 0.55, 0.12), CLOTH[(_layout.map_seed + 1) % 4])
		put(Vector3(0.5, 0.4, 0.03), Vector3(0.62, 0.17, 0.46), CLOTH[(_layout.map_seed + 1) % 4])
	else:
		put(Vector3(0.24, 0.03, 0.18), Vector3(0.05, 0.54, 0.15), SPINES[0]).rotation.y = 0.4
	return Vector3(width + 0.05, 0.95, 0.9)


func _piano() -> Vector3:
	var wood := OAK.darkened(0.45)
	put(Vector3(1.4, 1.25, 0.34), Vector3(0, 0, -0.2), wood)
	put(Vector3(1.4, 0.18, 0.4), Vector3(0, 0.6, 0.1), wood.lightened(0.05))
	put(Vector3(1.24, 0.02, 0.17), Vector3(0, 0.78, 0.2), TRIM)
	for n in 14:
		if n % 7 not in [2, 6]:
			put(Vector3(0.035, 0.02, 0.1), Vector3(-0.53 + n * 0.0855, 0.795, 0.16), IRON.darkened(0.4))
	for x: float in [-0.63, 0.63]:
		put(Vector3(0.08, 0.6, 0.08), Vector3(x, 0, 0.24), wood)
	put(Vector3(1.46, 0.04, 0.4), Vector3(0, 1.25, -0.19), wood.lightened(0.08))
	for x: float in [-0.11, 0.11]:
		put(Vector3(0.21, 0.28, 0.01), Vector3(x, 0.84, 0.0), PAPER).rotation.x = -0.2
	can(0.05, 0.28, Vector3(0.5, 1.29, -0.2), CREAM)
	return Vector3(1.46, 1.3, 0.76)


func _clock() -> Vector3:
	put(Vector3(0.5, 0.45, 0.34), Vector3.ZERO, OAK)
	put(Vector3(0.36, 1.0, 0.26), Vector3(0, 0.45, 0), OAK.lightened(0.05))
	put(Vector3(0.5, 0.5, 0.34), Vector3(0, 1.45, 0), OAK)
	put(Vector3(0.6, 0.07, 0.4), Vector3(0, 1.95, 0), OAK.darkened(0.2))
	put(Vector3(0.22, 0.8, 0.02), Vector3(0, 0.55, 0.13), IRON.darkened(0.3))
	bar(Vector3(0, 1.3, 0.145), Vector3(0.05, 0.78, 0.145), 0.008, BRASS)
	can(0.06, 0.012, Vector3(0.05, 0.75, 0.145), BRASS).rotation.x = PI / 2
	_face_of_clock(Vector3(0, 1.7, 0.175), 0.17)
	return Vector3(0.65, 2.0, 0.42)


## Stopped at the same time everywhere.
func _face_of_clock(at: Vector3, radius: float) -> void:
	Shapes.cylinder(_node, radius, 0.015, at, BRASS).rotation.x = PI / 2
	Shapes.cylinder(_node, radius * 0.88, 0.02, at, CREAM.lightened(0.1)).rotation.x = PI / 2
	bar(at + Vector3(0, 0, 0.013), at + Vector3(radius * 0.4, radius * 0.25, 0.013), 0.008, IRON)
	bar(at + Vector3(0, 0, 0.015), at + Vector3(-radius * 0.45, radius * 0.6, 0.015), 0.006, IRON)


func _side_table() -> Vector3:
	table(Vector3(0.95, 0.7, 0.5), Vector3.ZERO, OAK.lightened(0.08), OAK)
	put(Vector3(0.8, 0.03, 0.4), Vector3(0, 0.2, 0), OAK)
	# The radio was left on.
	put(Vector3(0.46, 0.3, 0.22), Vector3(-0.15, 0.7, -0.06), OAK.lightened(0.15))
	put(Vector3(0.2, 0.18, 0.02), Vector3(-0.25, 0.76, 0.055), SACKING)
	put(Vector3(0.15, 0.07, 0.02), Vector3(-0.02, 0.87, 0.055), MapLook._glow(Color(1.0, 0.7, 0.25)))
	for x: float in [-0.05, 0.02]:
		can(0.018, 0.02, Vector3(x, 0.78, 0.055), BRASS).rotation.x = PI / 2
	can(0.07, 0.03, Vector3(0.3, 0.7, 0.05), BRASS)
	can(0.02, 0.26, Vector3(0.3, 0.72, 0.05), BRASS)
	can(0.15, 0.2, Vector3(0.3, 0.95, 0.05), CREAM.darkened(0.1), 0.09)
	return Vector3(1.0, 1.0, 0.55)


## Two armchairs, and a hand of cards nobody finished.
func _card_table() -> Vector3:
	var whole := _node
	for side: float in [-1.0, 1.0]:
		var seat := Node3D.new()
		seat.position = Vector3(side * 0.95, 0, 0)
		seat.rotation.y = -side * PI / 2
		whole.add_child(seat)
		_node = seat
		_sofa(0.95)
	_node = whole
	can(0.36, 0.04, Vector3(0, 0.55, 0), OAK.lightened(0.1))
	can(0.05, 0.55, Vector3.ZERO, OAK)
	can(0.2, 0.04, Vector3.ZERO, OAK)
	for n in 9:
		var card := put(Vector3(0.065, 0.004, 0.09), Vector3((roll(n, 1) - 0.5) * 0.36, 0.592 + n * 0.0015, (roll(n, 2) - 0.5) * 0.4), TRIM if n % 3 else CLOTH[0])
		card.rotation.y = roll(n, 3) * TAU
	can(0.035, 0.09, Vector3(-0.24, 0.59, 0.12), Color(0.5, 0.35, 0.15))
	can(0.035, 0.2, Vector3(0.2, 0.59, -0.2), Color(0.14, 0.26, 0.16), 0.015)
	return Vector3(2.75, 0.95, 1.05)


## Head to the wall and a night table beside it, or a child's one along the wall.
func _bed(is_big: bool) -> Vector3:
	var cloth: Color = some(CLOTH, 3).lightened(0.08)
	if not is_big:
		put(Vector3(1.95, 0.24, 0.85), Vector3(0, 0.16, 0), OAK)
		put(Vector3(1.85, 0.16, 0.8), Vector3(0, 0.38, 0), CREAM)
		put(Vector3(0.36, 0.1, 0.55), Vector3(-0.7, 0.54, 0), TRIM)
		put(Vector3(1.2, 0.05, 0.84), Vector3(0.32, 0.53, 0), cloth)
		for x: float in [-1.0, 1.0]:
			put(Vector3(0.06, 0.85 if x < 0 else 0.6, 0.88), Vector3(x, 0, 0), OAK)
		# A bear was left behind.
		orb(0.09, Vector3(-0.42, 0.66, 0.1), Color(0.5, 0.33, 0.16))
		orb(0.07, Vector3(-0.42, 0.79, 0.1), Color(0.5, 0.33, 0.16))
		return Vector3(2.1, 0.8, 0.95)
	var x := -0.22
	put(Vector3(1.0, 0.22, 2.2), Vector3(x, 0.22, 0), OAK)
	put(Vector3(0.95, 0.18, 2.1), Vector3(x, 0.42, 0), CREAM)
	put(Vector3(1.06, 1.15, 0.07), Vector3(x, 0, -1.1), OAK)
	put(Vector3(1.06, 0.7, 0.07), Vector3(x, 0, 1.1), OAK)
	put(Vector3(0.62, 0.13, 0.36), Vector3(x, 0.6, -0.82), TRIM).rotation.y = 0.12
	# Thrown back, or a case half packed on top.
	if roll(4) > 0.5:
		put(Vector3(1.04, 0.06, 1.1), Vector3(x, 0.59, 0.5), cloth)
		var fold := put(Vector3(0.7, 0.1, 0.5), Vector3(x + 0.12, 0.62, -0.2), cloth.lightened(0.12))
		fold.rotation = Vector3(0.08, 0.5, 0.05)
		put(Vector3(0.04, 0.42, 0.8), Vector3(x + 0.52, 0.18, 0.4), cloth)
	else:
		put(Vector3(1.04, 0.06, 1.6), Vector3(x, 0.59, 0.25), cloth)
		put(Vector3(0.66, 0.14, 0.44), Vector3(x, 0.65, 0.35), LEATHER.lightened(0.1))
		put(Vector3(0.58, 0.03, 0.36), Vector3(x, 0.78, 0.35), CLOTH[1].lightened(0.2))
		put(Vector3(0.3, 0.05, 0.24), Vector3(x - 0.1, 0.8, 0.35), TRIM).rotation.y = 0.3
		put(Vector3(0.66, 0.42, 0.06), Vector3(x, 0.72, 0.1), LEATHER.lightened(0.1)).rotation.x = -0.25
	put(Vector3(0.4, 0.55, 0.38), Vector3(0.53, 0, -0.93), OAK.lightened(0.06))
	put(Vector3(0.32, 0.16, 0.02), Vector3(0.53, 0.34, -0.735), OAK.lightened(0.18))
	can(0.06, 0.03, Vector3(0.53, 0.55, -0.95), BRASS)
	can(0.045, 0.16, Vector3(0.53, 0.58, -0.95), MapLook._glow(MapLook.LAMP))
	put(Vector3(0.12, 0.03, 0.17), Vector3(0.44, 0.55, -0.84), SPINES[2])
	return Vector3(1.46, 0.75, 2.26)


func _wardrobe() -> Vector3:
	put(Vector3(1.25, 2.0, 0.58), Vector3(0, 0.06, -0.02), OAK)
	put(Vector3(1.36, 0.08, 0.68), Vector3(0, 2.04, 0), OAK.darkened(0.15))
	put(Vector3(1.3, 0.1, 0.62), Vector3.ZERO, OAK.darkened(0.25))
	if roll(2) > 0.5:
		# One door hangs open, with half the clothes gone.
		put(Vector3(0.6, 1.75, 0.02), Vector3(-0.31, 0.2, 0.28), OAK.lightened(0.12))
		put(Vector3(0.58, 1.75, 0.02), Vector3(0.31, 0.2, 0.275), IRON.darkened(0.5))
		for n in 3:
			put(Vector3(0.1, 0.9 - 0.1 * n, 0.03), Vector3(0.12 + n * 0.16, 0.95, 0.285), some(CLOTH, n, 4))
	else:
		for x: float in [-0.31, 0.31]:
			put(Vector3(0.6, 1.75, 0.02), Vector3(x, 0.2, 0.28), OAK.lightened(0.12))
			orb(0.025, Vector3(x * 0.2, 1.05, 0.305), BRASS)
	put(Vector3(0.7, 0.2, 0.42), Vector3(-0.1, 2.12, 0), LEATHER)
	return Vector3(1.4, 2.1, 0.7)


func _dressing(is_wash: bool) -> Vector3:
	table(Vector3(1.05, 0.76, 0.5), Vector3.ZERO, OAK.lightened(0.1), OAK)
	put(Vector3(0.95, 0.16, 0.42), Vector3(0, 0.55, 0), OAK)
	put(Vector3(0.6, 0.75, 0.04), Vector3(0, 0.86, -0.22), OAK)
	put(Vector3(0.5, 0.65, 0.045), Vector3(0, 0.91, -0.22), Color(0.5, 0.57, 0.6))
	if is_wash:
		can(0.14, 0.12, Vector3(-0.1, 0.76, 0.03), TRIM, 0.22)
		can(0.1, 0.26, Vector3(0.36, 0.76, 0), TRIM, 0.06)
		put(Vector3(0.24, 0.5, 0.02), Vector3(-0.38, 0.28, 0.24), TRIM.darkened(0.1))
	else:
		put(Vector3(0.24, 0.12, 0.16), Vector3(-0.32, 0.76, 0), CLOTH[0])
		for n in 3:
			can(0.03, 0.09 + 0.03 * n, Vector3(0.18 + n * 0.1, 0.76, -0.05), some(JARS, n))
		put(Vector3(0.05, 0.02, 0.2), Vector3(0.05, 0.76, 0.1), BRASS).rotation.y = 0.7
	return Vector3(1.15, 1.0, 0.55)


func _toy_box() -> Vector3:
	put(Vector3(1.0, 0.45, 0.5), Vector3.ZERO, Patterns.material(&"planks", CLOTH[1].lightened(0.15)))
	put(Vector3(1.04, 0.05, 0.54), Vector3(0, 0.45, 0), OAK)
	# A wooden horse and some blocks.
	put(Vector3(0.24, 0.1, 0.07), Vector3(-0.22, 0.6, 0), PINE)
	put(Vector3(0.07, 0.17, 0.06), Vector3(-0.09, 0.64, 0), PINE)
	for x: float in [-0.31, -0.13]:
		put(Vector3(0.03, 0.12, 0.06), Vector3(x, 0.5, 0), PINE.darkened(0.2))
	for n in 5:
		put(Vector3(0.09, 0.09, 0.09), Vector3(0.12 + (n % 3) * 0.12, 0.5 + 0.09 * (n / 3), 0.05), some(CLOTH, n).lightened(0.2)).rotation.y = roll(n)
	return Vector3(1.1, 0.7, 0.58)


func _bins(count: int) -> Vector3:
	var width := count * MapLayout.CELL - 0.1
	put(Vector3(width, 0.85, 0.75), Vector3.ZERO, Patterns.material(&"planks", PLANK.darkened(0.1)))
	for n in count:
		var x := (n - (count - 1) / 2.0) * MapLayout.CELL
		if n == 0:
			# Left open, with a scoop in the grain.
			put(Vector3(1.2, 0.02, 0.58), Vector3(x, 0.85, 0), _hay())
			put(Vector3(1.3, 0.72, 0.05), Vector3(x, 0.86, -0.36), PLANK.lightened(0.08)).rotation.x = -0.12
			can(0.09, 0.12, Vector3(x + 0.2, 0.87, 0.08), METAL).rotation.z = 1.1
		else:
			put(Vector3(1.36, 0.05, 0.8), Vector3(x, 0.85, 0), PLANK.lightened(0.08))
		put(Vector3(0.4, 0.2, 0.02), Vector3(x, 0.42, 0.385), CREAM.darkened(0.1))
		words(["OATS", "BARLEY", "MAIZE"][(n + _salt) % 3] if _salt >= 0 else "BRAN", Vector3(x, 0.52, 0.4), 28, IRON)
	return Vector3(width, 0.95, 0.85)


## Long tools leaning in a frame.
func _tool_rack() -> Vector3:
	for y: float in [0.35, 1.3]:
		put(Vector3(2.7, 0.1, 0.12), Vector3(0, y, -0.14), TIMBER)
	for x: float in [-1.3, 1.3]:
		put(Vector3(0.1, 1.45, 0.3), Vector3(x, 0, -0.05), TIMBER)
	for n in 6:
		var x := -1.02 + n * 0.4
		if roll(n, 3) < 0.15:
			continue
		var top := Vector3(x + 0.06 * (roll(n) - 0.5), 1.65, -0.04)
		bar(Vector3(x, 0.1, 0.12), top, 0.022, PINE)
		match n % 3:
			0: # Pitchfork
				put(Vector3(0.24, 0.03, 0.03), top, METAL)
				for t in 3:
					bar(top + Vector3(-0.1 + t * 0.1, 0, 0), top + Vector3(-0.1 + t * 0.1, 0.3, 0.02), 0.009, METAL)
			1: # Spade
				put(Vector3(0.2, 0.3, 0.025), top, METAL.darkened(0.15))
			2: # Rake
				put(Vector3(0.42, 0.05, 0.05), top, PINE.darkened(0.2))
				for t in 7:
					put(Vector3(0.015, 0.08, 0.015), top + Vector3(-0.18 + t * 0.06, -0.07, 0.03), METAL)
	return Vector3(2.8, 1.5, 0.45)


## Up to the loft, through a hatch that is shut.
func _loft_ladder() -> Vector3:
	for x: float in [-0.25, 0.25]:
		bar(Vector3(x, 0, 0.3), Vector3(x, MapBuilder.HEIGHT - 0.05, -0.32), 0.035, PINE)
	for n in 9:
		var t := (n + 0.7) / 9.5
		var at := Vector3(0, 0, 0.3).lerp(Vector3(0, MapBuilder.HEIGHT, -0.32), t)
		bar(at + Vector3.LEFT * 0.25, at + Vector3.RIGHT * 0.25, 0.024, PINE.darkened(0.1))
	put(Vector3(0.5, 0.32, 0.5), Vector3(0.48, 0, -0.1), _hay())
	bar(Vector3(-0.5, 0.0, 0.0), Vector3(-0.42, 1.2, -0.3), 0.02, PINE)
	return Vector3(1.4, 1.9, 0.8)


func _churns() -> Vector3:
	for spot: Vector3 in [Vector3(-0.32, 0, -0.1), Vector3(0.32, 0, -0.12), Vector3(0.02, 0, 0.2)]:
		can(0.2, 0.5, spot, METAL.lightened(0.15))
		can(0.2, 0.14, spot + Vector3.UP * 0.5, METAL.lightened(0.1), 0.12)
		can(0.13, 0.1, spot + Vector3.UP * 0.64, METAL)
		can(0.205, 0.03, spot + Vector3.UP * 0.12, METAL.darkened(0.25))
	return Vector3(1.15, 0.76, 0.9)


func _saddles() -> Vector3:
	for x: float in [-1.0, 1.0]:
		put(Vector3(0.1, 1.55, 0.1), Vector3(x * 1.3, 0, -0.2), TIMBER)
	for row in 2:
		put(Vector3(2.7, 0.1, 0.1), Vector3(0, 0.62 + row * 0.75, -0.2), TIMBER)
		for n in 3:
			var at := Vector3((n - 1) * 0.86, 0.72 + row * 0.75, 0.05)
			put(Vector3(0.1, 0.08, 0.55), at + Vector3.DOWN * 0.09, TIMBER)
			if roll(n, row) < 0.2:
				continue
			var hide: Color = LEATHER.lightened(0.1 * int(roll(n, row + 5) * 3))
			put(Vector3(0.36, 0.09, 0.5), at, hide)
			put(Vector3(0.24, 0.14, 0.09), at + Vector3(0, 0.07, -0.2), hide)
			put(Vector3(0.1, 0.12, 0.08), at + Vector3(0, 0.07, 0.2), hide)
			for side: float in [-1.0, 1.0]:
				put(Vector3(0.03, 0.36, 0.34), at + Vector3(side * 0.2, -0.3, 0), hide.darkened(0.15)).rotation.z = side * 0.15
				put(Vector3(0.1, 0.1, 0.03), at + Vector3(side * 0.24, -0.44, 0), METAL)
	return Vector3(2.75, 1.6, 0.72)


## Collars, bridles and reins on pegs, over a chest.
func _harness() -> Vector3:
	put(Vector3(1.1, 0.42, 0.46), Vector3.ZERO, Patterns.material(&"planks", PLANK.darkened(0.2)))
	put(Vector3(1.14, 0.05, 0.5), Vector3(0, 0.42, 0), TIMBER)
	put(Vector3(1.35, 0.14, 0.05), Vector3(0, 1.85, -0.21), TIMBER)
	for n in 4:
		var x := -0.5 + n * 0.33
		put(Vector3(0.04, 0.04, 0.14), Vector3(x, 1.88, -0.13), PINE)
		if n % 2 == 0:
			for side: float in [-1.0, 1.0]:
				bar(Vector3(x, 1.88, -0.12), Vector3(x + side * 0.15, 1.45, -0.12), 0.035, LEATHER)
				bar(Vector3(x + side * 0.15, 1.45, -0.12), Vector3(x, 1.12, -0.12), 0.035, LEATHER)
		else:
			for side: float in [-1.0, 1.0]:
				bar(Vector3(x, 1.88, -0.12), Vector3(x + side * 0.05, 0.95 + 0.15 * roll(n), -0.12), 0.012, LEATHER.darkened(0.2))
			put(Vector3(0.12, 0.05, 0.03), Vector3(x, 1.4, -0.11), BRASS)
	put(Vector3(0.3, 0.1, 0.2), Vector3(-0.2, 0.47, 0.05), some(CLOTH, 1))
	return Vector3(1.4, 0.55, 0.52)


func _boots() -> Vector3:
	put(Vector3(1.3, 0.06, 0.42), Vector3(0, 0.4, 0), _boards(PLANK))
	for x: float in [-0.55, 0.55]:
		put(Vector3(0.07, 0.4, 0.38), Vector3(x, 0, 0), TIMBER)
	put(Vector3(1.35, 0.12, 0.05), Vector3(0, 1.7, -0.19), TIMBER)
	for n in 4:
		var x := -0.36 + n * 0.24
		for side in 2:
			if roll(n, side) > 0.12:
				put(Vector3(0.08, 0.26, 0.09), Vector3(x + side * 0.1 - 0.05, 0, 0.02), Color(0.16, 0.2, 0.12) if n % 2 else LEATHER)
				put(Vector3(0.08, 0.07, 0.2), Vector3(x + side * 0.1 - 0.05, 0, 0.08), Color(0.16, 0.2, 0.12) if n % 2 else LEATHER)
	# Coats, and one hat.
	for n in 3:
		put(Vector3(0.32, 0.85, 0.12), Vector3(-0.42 + n * 0.42, 0.85, -0.12), some([CLOTH[2].darkened(0.2), LEATHER, CLOTH[1].darkened(0.2)], n, 1))
	can(0.17, 0.02, Vector3(0.0, 1.78, -0.08), FarmLook.STRAW.darkened(0.2))
	can(0.1, 0.1, Vector3(0.0, 1.8, -0.08), FarmLook.STRAW.darkened(0.2), 0.08)
	return Vector3(1.38, 0.5, 0.45)


## The back of a stall: hay behind bars, over a trough.
func _manger() -> Vector3:
	put(Vector3(1.5, 0.36, 0.5), Vector3(0, 0.4, 0), Patterns.material(&"planks", PLANK.darkened(0.2)))
	put(Vector3(1.44, 0.03, 0.4), Vector3(0, 0.75, 0), _hay())
	for x: float in [-0.7, 0.7]:
		put(Vector3(0.08, 0.42, 0.44), Vector3(x, 0, 0), TIMBER)
	put(Vector3(1.4, 0.5, 0.22), Vector3(0, 1.15, -0.12), _hay())
	for n in 7:
		bar(Vector3(-0.66 + n * 0.22, 1.05, -0.12), Vector3(-0.66 + n * 0.22, 1.78, 0.14), 0.016, IRON)
	bar(Vector3(-0.72, 1.78, 0.14), Vector3(0.72, 1.78, 0.14), 0.02, IRON)
	bar(Vector3(-0.72, 1.05, -0.1), Vector3(0.72, 1.05, -0.1), 0.02, IRON)
	put(Vector3(1.45, 0.1, 0.5), Vector3.ZERO, _hay())
	return Vector3(1.5, 0.95, 0.55)


func _scales() -> Vector3:
	put(Vector3(0.75, 0.1, 0.6), Vector3.ZERO, IRON)
	put(Vector3(0.1, 1.2, 0.1), Vector3(0, 0.1, -0.24), IRON)
	put(Vector3(0.55, 0.08, 0.06), Vector3(0, 1.25, -0.22), BRASS)
	can(0.05, 0.08, Vector3(-0.12, 1.16, -0.19), IRON.lightened(0.2))
	for spot: Vector3 in [Vector3(0, 0.26, 0.02), Vector3(0.06, 0.56, 0.0)]:
		orb(0.34, spot, SACKING, Vector3(0.95, 0.52, 0.75))
	return Vector3(1.0, 1.3, 0.72)


func _perches() -> Vector3:
	for x: float in [-1.2, 1.2]:
		bar(Vector3(x, 0, 0.36), Vector3(x, 1.35, -0.36), 0.04, TIMBER)
		bar(Vector3(x, 0, -0.36), Vector3(x, 1.35, -0.36), 0.04, TIMBER)
	for n in 4:
		var at := Vector3(0, 0.3 + n * 0.32, 0.22 - n * 0.17)
		bar(at + Vector3.LEFT * 1.3, at + Vector3.RIGHT * 1.3, 0.03, PINE)
	put(Vector3(2.4, 0.05, 0.75), Vector3.ZERO, _hay())
	return Vector3(2.7, 1.4, 0.85)


func _egg_crates() -> Vector3:
	for row in 3:
		put(Vector3(1.1 - 0.12 * row, 0.24, 0.6), Vector3(0.04 * row, row * 0.25, 0), Patterns.material(&"planks", PLANK.lightened(0.05 * row)))
	put(Vector3(0.7, 0.03, 0.44), Vector3(0.08, 0.74, 0), SACKING.lightened(0.2))
	for n in 12:
		if roll(n) > 0.25:
			orb(0.035, Vector3(-0.17 + (n % 4) * 0.15, 0.79, -0.13 + (n / 4) * 0.13), some([CREAM, Color(0.7, 0.5, 0.35)], n, 1), Vector3(0.85, 1.15, 0.85))
	return Vector3(1.2, 0.8, 0.68)


func _mower() -> Vector3:
	for x: float in [-0.32, 0.32]:
		can(0.26, 0.06, Vector3(x, 0.23, 0.05), IRON).rotation.z = PI / 2
		can(0.15, 0.08, Vector3(x, 0.22, 0.05), CLOTH[0].lightened(0.1)).rotation.z = PI / 2
	bar(Vector3(-0.3, 0.2, 0.05), Vector3(0.3, 0.2, 0.05), 0.1, METAL)
	for x: float in [-0.14, 0.14]:
		bar(Vector3(x, 0.26, 0.0), Vector3(x * 1.4, 1.1, -0.36), 0.022, PINE)
	bar(Vector3(-0.3, 1.1, -0.36), Vector3(0.3, 1.1, -0.36), 0.025, PINE)
	can(0.15, 0.3, Vector3(0.52, 0, -0.18), CLOTH[0])
	can(0.03, 0.1, Vector3(0.52, 0.3, -0.18), IRON)
	return Vector3(1.4, 0.9, 0.9)


## Out of the tractor and in pieces, on a stand.
func _engine() -> Vector3:
	legs(Vector3(0.9, 0.4, 0.6), 0.08, TIMBER)
	put(Vector3(1.0, 0.06, 0.68), Vector3(0, 0.38, 0), PLANK)
	put(Vector3(0.66, 0.36, 0.34), Vector3(-0.05, 0.44, 0), IRON.lightened(0.1))
	for n in 4:
		can(0.055, 0.1, Vector3(-0.27 + n * 0.15, 0.8, 0), METAL if n != 2 else IRON.darkened(0.5))
	can(0.14, 0.05, Vector3(0.36, 0.6, 0), METAL).rotation.z = PI / 2
	put(Vector3(0.24, 0.02, 0.04), Vector3(0.3, 0.44, 0.25), METAL.lightened(0.2)).rotation.y = 0.4
	can(0.05, 0.08, Vector3(-0.35, 0.44, 0.26), METAL)
	put(Vector3(0.22, 0.03, 0.16), Vector3(0.05, 0.44, 0.25), CLOTH[0].darkened(0.3)).rotation.y = -0.4
	return Vector3(1.15, 0.95, 0.75)


func _workbench() -> Vector3:
	put(Vector3(2.6, 0.1, 0.8), Vector3(0, 0.82, 0), _boards(PLANK))
	for x: float in [-1.15, 1.15]:
		put(Vector3(0.12, 0.82, 0.7), Vector3(x, 0, 0), TIMBER)
	put(Vector3(2.3, 0.05, 0.6), Vector3(0, 0.22, 0), PLANK.darkened(0.2))
	put(Vector3(0.5, 0.3, 0.4), Vector3(-0.7, 0.27, 0), Patterns.material(&"planks", PLANK))
	can(0.16, 0.32, Vector3(0.5, 0.27, 0.05), METAL.darkened(0.2))
	# A vice, a plane, and the job that was being done.
	put(Vector3(0.16, 0.2, 0.26), Vector3(-1.05, 0.92, 0.25), IRON)
	bar(Vector3(-1.05, 1.02, 0.36), Vector3(-1.05, 1.02, 0.5), 0.02, METAL)
	if _layout.kinds[maxi(_layout.room_at(_layout.cell_at(_node.position)), 0)] == &"tack":
		put(Vector3(0.36, 0.1, 0.5), Vector3(0.1, 0.92, 0.08), LEATHER.lightened(0.1))
		put(Vector3(0.24, 0.14, 0.09), Vector3(0.1, 1.0, -0.12), LEATHER.lightened(0.1))
		bar(Vector3(0.3, 0.94, 0.2), Vector3(0.55, 0.94, 0.3), 0.01, TRIM)
	else:
		put(Vector3(0.9, 0.05, 0.2), Vector3(0.1, 0.92, 0.12), PINE.lightened(0.1)).rotation.y = 0.15
		put(Vector3(0.26, 0.1, 0.08), Vector3(0.2, 0.97, 0.12), OAK).rotation.y = 0.15
		for n in 5:
			put(Vector3(0.06, 0.015, 0.03), Vector3(-0.3 + 0.15 * n, 0.92, 0.3 - 0.1 * roll(n)), PINE.lightened(0.25)).rotation.y = roll(n, 1) * 3
	put(Vector3(0.42, 0.16, 0.2), Vector3(0.95, 0.92, -0.1), CLOTH[0])
	# Tools on a board, each where it always hung.
	put(Vector3(2.2, 0.8, 0.03), Vector3(0, 1.2, -0.4), PLANK.darkened(0.25))
	for n in 7:
		if roll(n, 2) < 0.18:
			continue
		var x := -0.9 + n * 0.3
		match n % 4:
			0:
				bar(Vector3(x, 1.35, -0.35), Vector3(x, 1.75, -0.35), 0.016, PINE)
				put(Vector3(0.18, 0.07, 0.05), Vector3(x, 1.74, -0.35), IRON)
			1:
				put(Vector3(0.1, 0.42, 0.012), Vector3(x, 1.35, -0.36), METAL.lightened(0.1))
				put(Vector3(0.12, 0.12, 0.03), Vector3(x, 1.76, -0.36), OAK)
			2:
				put(Vector3(0.04, 0.34, 0.02), Vector3(x, 1.42, -0.36), METAL)
				can(0.045, 0.02, Vector3(x, 1.76, -0.36), METAL).rotation.x = PI / 2
			3:
				can(0.13, 0.03, Vector3(x, 1.6, -0.36), PINE.darkened(0.15)).rotation.x = PI / 2
	return Vector3(2.7, 0.98, 0.86)


func _pump() -> Vector3:
	put(Vector3(0.7, 0.08, 0.7), Vector3.ZERO, Color(0.45, 0.45, 0.44))
	can(0.09, 1.0, Vector3(0, 0.08, -0.08), CLOTH[2].darkened(0.2))
	can(0.12, 0.14, Vector3(0, 1.05, -0.08), CLOTH[2].darkened(0.2), 0.05)
	bar(Vector3(0, 0.85, -0.05), Vector3(0, 0.8, 0.24), 0.04, CLOTH[2].darkened(0.2))
	bar(Vector3(0, 1.12, -0.1), Vector3(0.38, 0.75, -0.12), 0.02, IRON)
	can(0.13, 0.24, Vector3(0, 0.08, 0.24), METAL, 0.16)
	return Vector3(0.85, 1.2, 0.8)


func _chopping() -> Vector3:
	can(0.32, 0.45, Vector3.ZERO, Patterns.material(&"floorboards", OAK), 0.29)
	bar(Vector3(0.05, 0.47, 0), Vector3(0.5, 0.95, 0.1), 0.022, PINE)
	put(Vector3(0.22, 0.12, 0.04), Vector3(0.02, 0.42, 0), METAL).rotation = Vector3(0, 0.2, 0.8)
	for n in 9:
		var angle := n * 0.7
		var piece := can(0.07, 0.36, Vector3(cos(angle), 0, sin(angle)) * (0.45 + 0.1 * roll(n)) + Vector3.DOWN * 0.11, some([OAK, PLANK, PINE], n))
		piece.rotation = Vector3(PI / 2, roll(n, 1) * 6, 0)
	return Vector3(1.3, 0.7, 1.3)


func _hay_rack() -> Vector3:
	put(Vector3(2.4, 0.55, 0.45), Vector3(0, 0.6, 0), _hay())
	for x: float in [-1.2, 1.2]:
		for z: float in [-0.35, 0.35]:
			bar(Vector3(x, 0, z), Vector3(x, 1.25, z), 0.045, TIMBER)
	for n in 9:
		for side: float in [-1.0, 1.0]:
			bar(Vector3(-1.1 + n * 0.275, 0.55, side * 0.12), Vector3(-1.1 + n * 0.275, 1.2, side * 0.36), 0.018, PINE)
	for side: float in [-1.0, 1.0]:
		bar(Vector3(-1.25, 1.22, side * 0.36), Vector3(1.25, 1.22, side * 0.36), 0.035, TIMBER)
	put(Vector3(2.2, 0.08, 0.7), Vector3.ZERO, _hay())
	return Vector3(2.6, 1.28, 0.85)


func _compost() -> Vector3:
	for row in 3:
		for z: float in [-0.5, 0.5]:
			put(Vector3(1.2, 0.18, 0.05), Vector3(0, 0.05 + row * 0.25, z), PLANK.darkened(0.3))
		for x: float in [-0.6, 0.6]:
			put(Vector3(0.05, 0.18, 1.0), Vector3(x, 0.05 + row * 0.25, 0), PLANK.darkened(0.3))
	orb(0.55, Vector3(0, 0.6, 0), Color(0.16, 0.12, 0.07), Vector3(1, 0.55, 0.85))
	for n in 6:
		orb(0.06, Vector3((roll(n) - 0.5) * 0.7, 0.84, (roll(n, 1) - 0.5) * 0.5), some(JARS, n, 2))
	bar(Vector3(0.2, 0.75, 0.1), Vector3(0.42, 1.65, -0.3), 0.022, PINE)
	return Vector3(1.3, 0.95, 1.1)


func _potting() -> Vector3:
	table(Vector3(2.4, 0.8, 0.65), Vector3.ZERO, _boards(PLANK), TIMBER)
	put(Vector3(2.2, 0.04, 0.5), Vector3(0, 0.25, 0), PLANK)
	for n in 6:
		var at := Vector3(-1.0 + n * 0.3, 0.8 if n % 2 == 0 else 0.29, 0.05)
		can(0.08, 0.16, at, Color(0.55, 0.27, 0.17), 0.11)
		if n % 2 == 0 and roll(n) > 0.3:
			orb(0.12, at + Vector3.UP * 0.24, Color(0.26, 0.36, 0.17), Vector3(1, 1.2, 1))
	can(0.13, 0.24, Vector3(0.85, 0.8, 0), METAL)
	bar(Vector3(0.95, 0.88, 0), Vector3(1.16, 1.08, 0), 0.02, METAL)
	return Vector3(2.5, 0.9, 0.7)


# --- Small things in rooms ---

func _dress_room(room: int, kind: StringName) -> void:
	match kind:
		&"kitchen":
			_dress_kitchen(room)
		&"parlour":
			_lay_rug(room, 0.55)
			for n in 3:
				_picture(n)
			_mirror_or_clock(true)
			_wall_lamp()
		&"bedroom":
			_lay_rug(room, 0.4)
			for n in 2:
				_picture(n + 5)
			_mirror_or_clock(false)
			_row_of_hooks()
			_wall_lamp()
			_drop_clothes(room)
		&"barn", &"stable", &"feed", &"coop", &"tack", &"shed":
			_dress_shed(room, kind)
		&"yard":
			_dress_yard(room)
		&"pen":
			_scatter_straw(room, 8)
		&"garden":
			_dress_garden(room)
		&"maze":
			_dress_maze(room)
	if kind in FarmPlan.HOUSE or roll(8) > 0.6:
		_trouble(room)


func _dress_kitchen(room: int) -> void:
	for n in 2:
		_picture(n + 9)
	_mirror_or_clock(true)
	_row_of_hooks()
	if hang():
		# The month, with days crossed off until they stop.
		put(Vector3(0.42, 0.6, 0.015), Vector3(0, 1.35, 0.01), PAPER.lightened(0.1))
		put(Vector3(0.36, 0.22, 0.02), Vector3(0, 1.69, 0.01), CLOTH[1].lightened(0.2))
		for n in 17:
			put(Vector3(0.03, 0.03, 0.02), Vector3(-0.15 + (n % 7) * 0.05, 1.62 - (n / 7) * 0.07, 0.01), CLOTH[0])
		_done()
	if hang():
		put(Vector3(0.9, 0.04, 0.14), Vector3(0, 1.55, 0.075), PINE)
		for n in 5:
			if roll(n, 40) > 0.2:
				can(0.045, 0.12, Vector3(-0.34 + n * 0.17, 1.59, 0.075), some(JARS, n, 41))
		for n in 4:
			can(0.035, 0.07, Vector3(-0.3 + n * 0.2, 1.46, 0.08), TRIM)
		_done()
	# Pans and herbs hang from the ceiling, out of everyone's way.
	_start(_middle(room), _lengthways(room))
	bar(Vector3(-0.8, 2.72, 0.5), Vector3(0.8, 2.72, 0.5), 0.02, IRON)
	for x: float in [-0.75, 0.75]:
		bar(Vector3(x, 2.72, 0.5), Vector3(x, 2.98, 0.5), 0.012, IRON)
	for n in 6:
		var x := -0.66 + n * 0.26
		if n % 3 == 2:
			orb(0.1, Vector3(x, 2.52, 0.5), Color(0.3, 0.36, 0.2), Vector3(0.7, 1.7, 0.7))
		else:
			bar(Vector3(x, 2.7, 0.5), Vector3(x, 2.52, 0.5), 0.01, IRON)
			can(0.11 + 0.025 * (n % 2), 0.05, Vector3(x, 2.36, 0.5), METAL.darkened(0.2 * (n % 2))).rotation.x = PI / 2
	_done()
	_start(_middle(room), _lengthways(room))
	flat(Vector2(1.6, 0.9), Vector2(0, 1.7), CLOTH[2].lightened(0.1), 0.06)
	_done()


## A picture in a frame, sometimes knocked askew.
func _picture(n: int) -> void:
	if not hang(1.5):
		return
	var wide := roll(n, 1) > 0.4
	var size := Vector2(0.72, 0.5) if wide else Vector2(0.42, 0.56)
	var frame := put(Vector3(size.x, size.y, 0.035), Vector3(0, 1.45, 0.02), some([OAK, BRASS.darkened(0.3), IRON], n, 2))
	var tilt := 0.13 if roll(n, 3) > 0.7 else 0.0
	frame.rotation.z = tilt
	var middle := Vector3(0, 1.45 + size.y / 2, 0.025)
	var inner := size - Vector2.ONE * 0.1
	var parts := []
	if wide:
		parts = [[Vector2(inner.x, inner.y), Vector2.ZERO, Color(0.55, 0.6, 0.6)], [Vector2(inner.x, inner.y * 0.4), Vector2(0, -inner.y * 0.3), Color(0.32, 0.38, 0.22)],
				[Vector2(0.12, 0.11), Vector2(0.12, -0.02), some([CLOTH[0], CREAM, OAK], n, 4)]]
	else:
		# Someone who lived here.
		parts = [[inner, Vector2.ZERO, SACKING.darkened(0.35)], [Vector2(0.2, 0.18), Vector2(0, -0.14), some(CLOTH, n, 5).darkened(0.3)], [Vector2(0.1, 0.13), Vector2(0, 0.03), Color(0.68, 0.52, 0.42)],
				[Vector2(0.12, 0.05), Vector2(0, 0.11), some([OAK, IRON, CREAM], n, 6)]]
	for i in parts.size():
		var spot := (parts[i][1] as Vector2).rotated(tilt)
		var part := Shapes.box(_node, Vector3(parts[i][0].x, parts[i][0].y, 0.032 + 0.004 * i), middle + Vector3(spot.x, spot.y, 0), parts[i][2])
		part.rotation.z = tilt
	_done()


func _mirror_or_clock(is_clock: bool) -> void:
	if not hang():
		return
	if is_clock:
		_face_of_clock(Vector3(0, 1.95, 0.02), 0.19)
	else:
		put(Vector3(0.5, 0.7, 0.03), Vector3(0, 1.25, 0.015), OAK)
		put(Vector3(0.42, 0.62, 0.035), Vector3(0, 1.29, 0.015), Color(0.5, 0.57, 0.6))
	_done()


func _row_of_hooks() -> void:
	if not hang(0.1):
		return
	put(Vector3(1.0, 0.1, 0.03), Vector3(0, 1.72, 0.015), OAK)
	for n in 4:
		var x := -0.38 + n * 0.25
		put(Vector3(0.02, 0.02, 0.07), Vector3(x, 1.74, 0.05), BRASS)
		if roll(n, 50) > 0.4:
			put(Vector3(0.24, 0.6 + 0.2 * int(roll(n, 51) * 2), 0.07), Vector3(x, 0.92, 0.055), some(CLOTH + [LEATHER, CREAM], n, 52).darkened(0.1))
	_done()


func _wall_lamp() -> void:
	if not hang(1.4):
		return
	put(Vector3(0.12, 0.2, 0.03), Vector3(0, 1.7, 0.015), BRASS)
	bar(Vector3(0, 1.75, 0.02), Vector3(0, 1.75, 0.11), 0.012, BRASS)
	can(0.035, 0.03, Vector3(0, 1.75, 0.11), BRASS)
	can(0.045, 0.16, Vector3(0, 1.79, 0.11), MapLook._glow(MapLook.LAMP), 0.03)
	glim(Vector3(0, 1.9, 0.4), 3.0, 0.5, MapLook.LAMP)
	_done()


func _lay_rug(room: int, share: float) -> void:
	var rect := _layout.rooms[room]
	var long := maxf(rect.size.x, rect.size.y) * MapLayout.CELL
	var short := minf(rect.size.x, rect.size.y) * MapLayout.CELL
	var size := Vector2(minf(long * share, 4.2), minf(short * share, 2.8))
	var color: Color = CLOTH[(_layout.map_seed + room) % 4]
	_start(_middle(room), _lengthways(room) + 0.04)
	flat(size, Vector2.ZERO, color.darkened(0.25))
	flat(size - Vector2.ONE * 0.24, Vector2.ZERO, CREAM.darkened(0.25))
	flat(size - Vector2.ONE * 0.36, Vector2.ZERO, color)
	for n in 3:
		flat(Vector2.ONE * size.y * 0.3, Vector2((n - 1) * size.x * 0.27, 0), CREAM.darkened(0.35), PI / 4)
		flat(Vector2.ONE * size.y * 0.17, Vector2((n - 1) * size.x * 0.27, 0), color.darkened(0.2), PI / 4)
	_done()


func _drop_clothes(room: int) -> void:
	for cell in _free_cells(room).slice(0, 2):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		flat(Vector2(0.45, 0.5), Vector2.ZERO, some(CLOTH, cell.x, 3))
		flat(Vector2(0.75, 0.16), Vector2(0, -0.14), some(CLOTH, cell.x, 3).darkened(0.08))
		_done()


## Signs that it did not end well.
func _trouble(room: int) -> void:
	var cells := _free_cells(room)
	if cells.is_empty():
		return
	_start(MapLayout.cell_center(cells[0]))
	if roll(60) > 0.5:
		blood()
		# Someone was dragged off.
		for n in 4:
			disc(0.12, Vector2(0.3 + n * 0.22, 0.1 * n), BLOOD.lightened(0.02), 0.5, 0.4)
	else:
		papers(4, 0.6)
	_done()


func _scatter_straw(room: int, count: int) -> void:
	for cell in _free_cells(room).slice(0, count):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		disc(0.45, Vector2.ZERO, _hay(), 0.7)
		for n in 5:
			flat(Vector2(0.4, 0.02), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 1.2, FarmLook.STRAW.lightened(0.1), roll(n, 3) * TAU)
		_done()


func _dress_shed(room: int, kind: StringName) -> void:
	if kind != &"tack" and kind != &"shed":
		_scatter_straw(room, 7)
	# Lanterns, ropes, tools and horseshoes on the walls.
	for n in 6:
		if not hang(1.1):
			break
		match n if n < 4 else int(roll(n, 9) * 4):
			0:
				for ring in 3:
					Shapes.cylinder(_node, 0.2 - 0.02 * ring, 0.035, Vector3(0, 1.5, 0.03 + 0.03 * ring), SACKING.darkened(0.1 * ring)).rotation.x = PI / 2
				Shapes.cylinder(_node, 0.1, 0.13, Vector3(0, 1.5, 0.045), Color(0.12, 0.09, 0.07)).rotation.x = PI / 2
			1:
				for side: float in [-1.0, 1.0]:
					bar(Vector3(side * 0.08, 1.72, 0.03), Vector3(side * 0.07, 1.9, 0.03), 0.018, IRON.lightened(0.15))
				bar(Vector3(-0.08, 1.73, 0.03), Vector3(0.08, 1.73, 0.03), 0.018, IRON.lightened(0.15))
			2:
				bar(Vector3(-0.35, 1.1, 0.05), Vector3(0.25, 2.1, 0.05), 0.02, PINE)
				for i in 4:
					var from := Vector3(0.25, 2.1, 0.05).lerp(Vector3(-0.35, 1.8, 0.05), i / 4.0) + Vector3(0, 0.08 * sin(i * 0.8), 0)
					var to := Vector3(0.25, 2.1, 0.05).lerp(Vector3(-0.35, 1.8, 0.05), (i + 1) / 4.0) + Vector3(0, 0.08 * sin((i + 1) * 0.8), 0)
					bar(from, to, 0.018, METAL)
			3:
				put(Vector3(1.1, 0.04, 0.14), Vector3(0, 1.6, 0.075), PLANK)
				for i in 4:
					can(0.05, 0.13, Vector3(-0.4 + i * 0.26, 1.64, 0.075), some([METAL, CLOTH[0], CREAM, IRON], i, 3))
		_done()
	if kind == &"stable":
		var names := ["Bess", "Duke", "Clover", "Major", "Pepper", "Old Tom"]
		for n in 3:
			if hang(1.0):
				put(Vector3(0.6, 0.2, 0.03), Vector3(0, 1.95, 0.015), OAK)
				words(names[(_layout.map_seed + n) % 6], Vector3(0, 2.05, 0.035), 40, CREAM)
				_done()
	elif kind == &"coop":
		for cell in _free_cells(room).slice(0, 7):
			_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
			for n in 4:
				flat(Vector2(0.12, 0.035), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5), TRIM, roll(n, 3) * TAU)
			if roll(cell.y) > 0.6:
				disc(0.07, Vector2(0.2, 0.1), CREAM)
				disc(0.03, Vector2(0.21, 0.1), Color(0.85, 0.55, 0.1))
			_done()
	elif kind == &"feed":
		var cells := _free_cells(room)
		_start(MapLayout.cell_center(cells[0]), roll(3) * TAU)
		for n in 7:
			disc(0.32 - 0.03 * n, Vector2(n * 0.24, 0.05 * sin(n)), FarmLook.STRAW, 0.7)
		_done()
	elif kind == &"shed":
		var cells := _free_cells(room)
		for cell in cells.slice(0, 2):
			_start(MapLayout.cell_center(cell))
			disc(0.42, Vector2.ZERO, IRON.darkened(0.4), 0.7, roll(cell.x))
			disc(0.12, Vector2(0.5, 0.15), IRON.darkened(0.4))
			_done()


# --- Out of doors ---

func _mud() -> Material:
	return Patterns.material(&"soil", Color(0.3, 0.24, 0.17))


func _dress_yard(room: int) -> void:
	_wear_paths(room, _mud())
	# Ruts from the track to the barn.
	var rect := _layout.rooms[room]
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var length := (rect.size.x if front.x != 0.0 else rect.size.y) * MapLayout.CELL
	for side: float in [-0.75, 0.75]:
		_start(_middle(room), atan2(front.x, front.z))
		for n in roundi(length / 0.9):
			var z := length / 2 - 0.45 - n * 0.9
			if _layout.room_at(_layout.cell_at(_node.transform * Vector3(side, 0, z))) == room:
				flat(Vector2(0.24, 0.95), Vector2(side + 0.05 * sin(n * 0.8), z), _mud(), 0.05 * cos(n * 0.8))
		_done()
	_scatter_straw(room, 5)
	for cell in _free_cells(room).slice(6, 8):
		_start(MapLayout.cell_center(cell))
		disc(0.55, Vector2.ZERO, Color(0.13, 0.16, 0.19), 0.6, roll(cell.x) * TAU)
		_done()


func _dress_garden(room: int) -> void:
	for cell in _free_cells(room).slice(0, 4):
		# A label for each row.
		_start(MapLayout.cell_center(cell) + Vector3(0.6, 0, 0))
		put(Vector3(0.02, 0.24, 0.02), Vector3.ZERO, PINE)
		put(Vector3(0.14, 0.1, 0.01), Vector3(0, 0.2, 0.01), CREAM)
		_done()


## Lost things, and arrows that nobody should trust, painted on boards low in the corn.
func _dress_maze(room: int) -> void:
	for cell in _free_cells(room).slice(0, 9):
		_start(MapLayout.cell_center(cell), roll(cell.x, cell.y) * TAU)
		for n in 5:
			flat(Vector2(0.6, 0.05), Vector2(roll(n, 1) - 0.5, roll(n, 2) - 0.5) * 1.1, _look._palette.crop, roll(n, 3) * TAU)
		_done()
	var made := 0
	for edge in _layout.edges:
		if _layout.edges[edge] != MapLayout.Edge.HEDGE or _look._hash(edge.x, edge.y * 3 + edge.z) < 0.75 or made > 4:
			continue
		made += 1
		_start(MapLayout.edge_center(edge), PI / 2 if edge.z == 0 else 0.0)
		for side: float in [-1.0, 1.0]:
			put(Vector3(0.6, 0.2, 0.03), Vector3(0, 1.5, side * 0.24), PINE)
			var text := words("EXIT >" if (made % 2 == 0) == (side > 0) else "< EXIT", Vector3(0, 1.6, side * 0.26), 36, CLOTH[0])
			text.rotation.y = 0.0 if side > 0 else PI
		_done()


func _dress_outside() -> void:
	var walls := _outer_walls()
	var salt := 0
	for wall in walls:
		salt += 1
		var chance := roll(salt, 70)
		_start_outside(wall)
		match wall.kind:
			&"house":
				_gutter()
				if wall.has_pane:
					_window_box()
				elif chance < 0.08 and wall.is_near:
					_lean_ladder()
				elif chance < 0.2:
					# A pipe down from the gutter.
					bar(Vector3(0.55, 0, 0.07), Vector3(0.55, MapBuilder.HEIGHT, 0.07), 0.045, METAL.darkened(0.2))
			_:
				if not wall.has_pane and chance < 0.3 and wall.is_near and wall.height < 1.2:
					_yard_things(salt)
		_done()
	for way in _entrances():
		_start(way.at, way.turn)
		if way.is_window:
			if way.kind == &"house" and _has_wall_beside(way):
				for side: float in [-1.0, 1.0]:
					put(Vector3(0.4, 1.5, 0.04), Vector3(side * 1.07, 0.62, 0.02), CLOTH[(_layout.map_seed) % 4].darkened(0.1))
					for n in 9:
						put(Vector3(0.32, 0.03, 0.05), Vector3(side * 1.07, 0.72 + n * 0.15, 0.025), CLOTH[_layout.map_seed % 4].darkened(0.3))
		else:
			_lit_doorway(way)
		_done()
	_beyond_the_fence()


func _gutter() -> void:
	put(Vector3(1.5, 0.1, 0.12), Vector3(0, MapBuilder.HEIGHT - 0.14, 0.08), METAL.darkened(0.25))


## Flowers under a window.
func _window_box() -> void:
	var pane := _look._lower_pane(&"house")
	put(Vector3(pane.x + 0.1, 0.16, 0.14), Vector3(0, pane.z - 0.26, 0.09), OAK)
	for n in 5:
		orb(0.055, Vector3(-0.32 + n * 0.16, pane.z - 0.08, 0.1), some([CLOTH[0].lightened(0.2), Color(0.3, 0.4, 0.2), BRASS], n, 71))


func _lean_ladder() -> void:
	for x: float in [-0.2, 0.2]:
		bar(Vector3(x, 0.0, 0.13), Vector3(x, 2.7, 0.04), 0.025, PINE)
	for n in 9:
		var y := 0.25 + n * 0.29
		bar(Vector3(-0.2, y, 0.13 - y * 0.033), Vector3(0.2, y, 0.13 - y * 0.033), 0.018, PINE)


func _yard_things(salt: int) -> void:
	match salt % 3:
		0:
			for n in 3:
				var x := -0.35 + n * 0.35
				bar(Vector3(x, 0.7, 0.05), Vector3(x, 1.9, 0.05), 0.018, PINE)
				put(Vector3(0.18, 0.2, 0.03), Vector3(x, 0.5 if n != 1 else 1.85, 0.05), METAL.darkened(0.2))
		1:
			for ring in 2:
				Shapes.cylinder(_node, 0.24 - 0.05 * ring, 0.05, Vector3(0, 1.5, 0.03 + ring * 0.03), SACKING.darkened(0.15 * ring)).rotation.x = PI / 2
		2:
			# An old cartwheel.
			for spoke in 4:
				bar(Vector3(0, 0.85, 0.05) - Vector3(cos(spoke * PI / 4), sin(spoke * PI / 4), 0) * 0.42, Vector3(0, 0.85, 0.05) + Vector3(cos(spoke * PI / 4), sin(spoke * PI / 4), 0) * 0.42, 0.022, TIMBER)
			for n in 12:
				var a := Vector3(cos(n * TAU / 12), sin(n * TAU / 12), 0) * 0.44
				var b := Vector3(cos((n + 1) * TAU / 12), sin((n + 1) * TAU / 12), 0) * 0.44
				bar(Vector3(0, 0.85, 0.05) + a, Vector3(0, 0.85, 0.05) + b, 0.035, TIMBER)


## A lamp over the door, and a step or some straw in front of it.
func _lit_doorway(way: Dictionary) -> void:
	put(Vector3(0.1, 0.16, 0.04), Vector3(0, 2.36, 0.02), IRON)
	bar(Vector3(0, 2.46, 0.03), Vector3(0, 2.52, 0.26), 0.014, IRON)
	can(0.07, 0.03, Vector3(0, 2.44, 0.26), IRON)
	can(0.05, 0.15, Vector3(0, 2.29, 0.26), MapLook._glow(MapLook.LAMP))
	glim(Vector3(0, 2.2, 0.5), 4.0, 0.7, MapLook.LAMP)
	if way.kind == &"house":
		flat(Vector2(way.width + 0.3, 0.6), Vector2(0, 0.35), Color(0.45, 0.45, 0.44))
		flat(Vector2(0.7, 0.4), Vector2(0, 0.35), SACKING.darkened(0.2))
	else:
		flat(Vector2(way.width, 0.8), Vector2(0, 0.45), _hay())


## By the gate, where nobody can get to.
func _beyond_the_fence() -> void:
	var front := Vector3(_layout.front.x, 0, _layout.front.y)
	var rect := _layout.rooms[0]
	var length := (rect.size.x if front.x != 0.0 else rect.size.y) * MapLayout.CELL
	var side := Vector3(front.z, 0, front.x)
	_start(_past_everything(_middle(0) + front * (length / 2 + 7.5) + side * 2.6, front), atan2(front.x, front.z))
	put(Vector3(0.1, 1.1, 0.1), Vector3.ZERO, TIMBER)
	put(Vector3(0.24, 0.24, 0.46), Vector3(0, 1.1, 0), METAL)
	put(Vector3(0.02, 0.16, 0.06), Vector3(0.14, 1.26, -0.1), CLOTH[0].lightened(0.2))
	_done()
	_start(_past_everything(_middle(0) + front * (length / 2 + 7.5) - side * 3.0, front), atan2(front.x, front.z) + 0.15)
	for x: float in [-1.1, 1.1]:
		put(Vector3(0.14, 1.9, 0.14), Vector3(x, 0, 0), TIMBER)
	put(Vector3(2.5, 0.6, 0.06), Vector3(0, 1.2, 0), OAK)
	for way: float in [0.0, PI]:
		var text := words(_layout.title, Vector3(0, 1.5, 0.045 if way == 0.0 else -0.045), 62, CREAM)
		text.rotation.y = way
	_done()
