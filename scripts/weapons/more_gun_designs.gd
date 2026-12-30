class_name MoreGunDesigns
extends RefCounted
## The guns that borrow another's recording, piece by piece. GunDesigns has the first
## eight, and how every gun is held. See GunShaper for how pieces are placed.


static func draw(id: StringName, gun: GunShaper) -> void:
	match id:
		&"snub":
			_snub(gun)
		&"varmint":
			_varmint(gun)
		&"coach":
			_coach(gun)
		&"plinker":
			_plinker(gun)
		&"stutter":
			_stutter(gun)
		&"soldier":
			_soldier(gun)
		&"turnstile":
			_turnstile(gun)
		&"typewriter":
			_typewriter(gun)
		&"corkscrew":
			_corkscrew(gun)
		&"bullpup":
			_bullpup(gun)
		&"harvester":
			_harvester(gun)
		&"winter":
			_winter(gun)
		&"goodbye":
			_goodbye(gun)
		&"grinder":
			_grinder(gun)
		&"horsemen":
			_horsemen(gun)
		&"goose":
			_goose(gun)
		_:
			push_error("No design for %s" % id)


static func _p(forward: float, up: float) -> Vector2:
	return Vector2(forward, up)


# --- Pieces several guns share ---

## A hollow tube that need not be in the middle of the gun. It leaves the muzzle alone.
static func _tube(gun: GunShaper, back: float, front: float, up: float, right: float, radius: float, bore: float, look: StringName) -> void:
	gun.turned([[back, 0.0], [back, radius], [front - 0.0015, radius], [front, radius - 0.0015], [front, bore], [front - 0.03, bore]], up, look, right)
	gun.turned([[front - 0.012, bore], [front - 0.012, 0.0]], up, &"bore", right)


## A pistol grip that reaches far enough up to join the gun, though its corners are rounded.
static func _grip(gun: GunShaper, front: float, top: float, length: float, slant: float, width: float, look: StringName) -> void:
	GunDesigns._grip(gun, front, top + 0.022, length + 0.022, slant, width, look)


## A one-piece wooden stock with its wrist just behind the trigger. It carries on under
## the barrel as far as front.
static func _long_stock(gun: GunShaper, front: float, length: float, width: float, look: StringName, butt: StringName) -> void:
	var end := -length
	gun.plate(GunShaper.curve([_p(front, 0.052), _p(front, 0.052), _p(0.03, 0.054), _p(-0.04, 0.03), _p(-0.12, 0.034), _p(end, 0.012), _p(end, 0.012),
			_p(end - 0.005, -0.108), _p(end - 0.005, -0.108), _p(-0.18, -0.062), _p(-0.085, -0.054), _p(-0.055, -0.046), _p(-0.03, -0.012), _p(0.03, 0.0),
			_p(maxf(front * 0.6, 0.035), 0.004), _p(front, 0.02), _p(front, 0.02)], 2), width, look, 0.0, width * 0.38, true)
	gun.plate([_p(end + 0.01, 0.012), _p(end - 0.018, 0.01), _p(end - 0.024, -0.108), _p(end + 0.006, -0.106)], width, butt, 0.0, 0.006, true)


## A telescopic sight, with its two rings standing on the gun below.
static func _scope(gun: GunShaper, back: float, front: float, up: float, radius: float, foot: float, look: StringName) -> void:
	var bell := radius * 1.6
	gun.turned([[back + 0.006, 0.0], [back + 0.006, bell * 0.75], [back, bell * 0.8], [back, bell * 0.9], [back + 0.035, bell * 0.9], [back + 0.055, radius],
			[front - 0.07, radius], [front - 0.045, bell], [front, bell], [front, bell * 0.85], [front - 0.008, bell * 0.8], [front - 0.008, 0.0]], up, look)
	gun.turned([[back + 0.0055, 0.0], [back + 0.0055, bell * 0.7]], up, &"bore")
	gun.turned([[front - 0.0075, bell * 0.78], [front - 0.0075, 0.0]], up, &"lens")
	var middle := lerpf(back, front, 0.47)
	gun.bar(GunShaper.at(middle, up), GunShaper.at(middle, up + radius * 1.9), radius * 0.7, look)
	gun.bar(GunShaper.at(middle, up), GunShaper.at(middle, up, radius * 1.9), radius * 0.7, look)
	for ring: float in [lerpf(back, front, 0.33), lerpf(back, front, 0.62)]:
		gun.turned([[ring - 0.007, 0.0], [ring - 0.007, radius * 1.22], [ring + 0.007, radius * 1.22], [ring + 0.007, 0.0]], up, look)
		gun.block(ring - 0.006, ring + 0.006, foot, up, radius * 1.1, look)


## The turning cylinder of a revolver, with brass at the back and holes at the front.
static func _cylinder(gun: GunShaper, back: float, front: float, up: float, radius: float, chambers: int, look: StringName) -> void:
	gun.part(&"cylinder", GunShaper.at((back + front) / 2, up))
	gun.turned([[back, 0.0], [back, radius * 0.92], [back + 0.003, radius], [front - 0.009, radius], [front, radius * 0.85], [front, 0.0]], up, look, 0.0, 24)
	var middle := GunShaper.at(0.0, up)
	for i in chambers:
		var turn := TAU * i / chambers
		var out := Vector3(cos(turn), sin(turn), 0) * radius * 0.61
		var between := Vector3(cos(turn + PI / chambers), sin(turn + PI / chambers), 0) * radius * 0.93
		var hole := radius * (0.24 if chambers <= 6 else 0.19)
		gun.bar(middle + out + Vector3.FORWARD * (back - 0.0005), middle + out + Vector3.FORWARD * (back + 0.007), hole, &"brass")
		gun.bar(middle + out + Vector3.FORWARD * (front - 0.012), middle + out + Vector3.FORWARD * (front + 0.0004), hole * 0.9, &"bore")
		gun.bar(middle + between + Vector3.FORWARD * lerpf(back, front, 0.4), middle + between + Vector3.FORWARD * (front - 0.001), radius * 0.16, &"steel")


## Fins or ribs along a tube.
static func _ribs(gun: GunShaper, back: float, front: float, up: float, low: float, high: float, count: int, look: StringName) -> void:
	var step := (front - back) / count
	var profile := [[back, 0.0], [back, low]]
	for i in count:
		var from := back + step * i
		profile.append_array([[from + step * 0.25, low], [from + step * 0.35, high], [from + step * 0.75, high], [from + step * 0.85, low]])
	profile.append_array([[front, low], [front, 0.0]])
	gun.turned(profile, up, look)


# --- Guns by the spawn ---

## Nightstand: a stubby five-shot with pearl grips, out of somebody's bedside drawer.
static func _snub(gun: GunShaper) -> void:
	gun.plate(GunShaper.curve([_p(-0.004, 0.026), _p(-0.042, 0.02), _p(-0.042, -0.004), _p(-0.058, -0.046), _p(-0.078, -0.088), _p(-0.034, -0.1),
			_p(-0.018, -0.06), _p(-0.004, -0.028), _p(0.006, 0.0)], 2), 0.035, &"cream", 0.0, 0.012, true)
	gun.pin(-0.038, -0.046, 0.037, 0.0045, &"nickel")
	gun.plate([_p(-0.044, 0.02), _p(-0.034, 0.05), _p(-0.012, 0.066), _p(0.018, 0.069), _p(0.018, -0.002), _p(0.0, -0.01), _p(-0.03, 0.002)], 0.024, &"blued", 0.0, 0.005)
	gun.block(0.014, 0.084, 0.061, 0.07, 0.017, &"blued", 0.0, 0.003)
	gun.block(0.014, 0.084, -0.005, 0.0055, 0.018, &"blued", 0.0, 0.003)
	gun.plate([_p(0.07, -0.005), _p(0.088, 0.004), _p(0.098, 0.02), _p(0.098, 0.068), _p(0.07, 0.07)], 0.024, &"blued", 0.0, 0.004)
	GunDesigns._guard(gun, 0.002, 0.062, -0.001, -0.032, &"blued")
	gun.barrel(0.09, 0.158, 0.051, 0.0115, 0.0062, &"blued")
	gun.plate(GunShaper.curve([_p(0.092, 0.018), _p(0.145, 0.026), _p(0.152, 0.046), _p(0.092, 0.05)], 1), 0.014, &"blued", 0.0, 0.004, true)
	gun.plate([_p(0.092, 0.06), _p(0.15, 0.06), _p(0.147, 0.072), _p(0.135, 0.072), _p(0.11, 0.064)], 0.005, &"blued", 0.0, 0.0008)
	gun.part(&"hammer", GunShaper.at(-0.026, 0.034))
	gun.plate(GunShaper.curve([_p(-0.02, 0.03), _p(-0.034, 0.03), _p(-0.05, 0.056), _p(-0.062, 0.06), _p(-0.058, 0.067), _p(-0.034, 0.062)], 1), 0.008, &"steel")
	_cylinder(gun, 0.02, 0.069, 0.033, 0.0265, 5, &"blued")
	GunDesigns.rounds(gun, 5, 0.02, 0.033, 0.0162, 0.006)


## Varmint Rifle: a slim bolt-action with a telescope longer than it needs.
static func _varmint(gun: GunShaper) -> void:
	_long_stock(gun, 0.46, 0.34, 0.04, &"oak", &"rubber")
	gun.plate(GunShaper.curve([_p(0.452, 0.05), _p(0.475, 0.048), _p(0.475, 0.024), _p(0.452, 0.02)], 1), 0.037, &"black", 0.0, 0.01, true)
	gun.rod(-0.02, 0.2, 0.06, 0.0145, &"blued")
	gun.block(0.05, 0.125, 0.064, 0.0715, 0.018, &"bore", 0.008, 0.001)
	GunDesigns._guard(gun, 0.008, 0.075, 0.004, -0.03, &"blued")
	gun.turned([[0.19, 0.0], [0.19, 0.014], [0.27, 0.0115], [0.72, 0.0085], [0.72, 0.0]], 0.06, &"blued")
	gun.barrel(0.7, 0.765, 0.06, 0.011, 0.004, &"blued")
	_scope(gun, -0.06, 0.29, 0.103, 0.0125, 0.068, &"black")
	gun.part(&"bolt", GunShaper.at(0.0, 0.06))
	gun.rod(-0.05, 0.05, 0.06, 0.0085, &"steel")
	gun.turned([[-0.075, 0.0], [-0.072, 0.009], [-0.05, 0.0115], [-0.045, 0.0]], 0.06, &"steel")
	gun.bar(GunShaper.at(0.0, 0.06, 0.006), GunShaper.at(-0.012, 0.042, 0.043), 0.0045, &"steel")
	gun.bar(GunShaper.at(-0.011, 0.045, 0.038), GunShaper.at(-0.014, 0.037, 0.053), 0.0095, &"steel")
	gun.part(&"mag")
	gun.block(0.105, 0.17, -0.022, 0.02, 0.024, &"blued", 0.0, 0.003)
	gun.block(0.102, 0.173, -0.027, -0.021, 0.028, &"black", 0.0, 0.002)


## Coach Gun: two short barrels side by side, with a hammer for each.
static func _coach(gun: GunShaper) -> void:
	_long_stock(gun, 0.03, 0.31, 0.04, &"walnut", &"brass")
	gun.plate(GunShaper.curve([_p(0.0, 0.002), _p(-0.008, 0.042), _p(0.02, 0.066), _p(0.02, 0.066), _p(0.1, 0.07), _p(0.1, 0.07), _p(0.1, 0.02), _p(0.128, 0.018), _p(0.128, 0.0), _p(0.09, -0.004)], 1),
			0.044, &"nickel", 0.0, 0.006, true)
	gun.pin(0.115, 0.01, 0.046, 0.0055, &"blued")
	for spot: Vector2 in [_p(0.03, 0.02), _p(0.075, 0.03)]:
		gun.pin(spot.x, spot.y, 0.0455, 0.003, &"blued")
	GunDesigns._guard(gun, 0.005, 0.088, 0.002, -0.034, &"nickel")
	gun.plate(GunShaper.curve([_p(0.006, 0.062), _p(-0.024, 0.07), _p(-0.022, 0.076), _p(0.014, 0.072)], 1), 0.01, &"blued")
	gun.part(&"hammer", GunShaper.at(0.012, 0.04))
	for side: float in [-1.0, 1.0]:
		gun.plate(GunShaper.curve([_p(0.022, 0.03), _p(0.004, 0.03), _p(-0.006, 0.066), _p(-0.024, 0.08), _p(-0.018, 0.088), _p(0.016, 0.07)], 1), 0.008, &"blued", side * 0.0255)
	gun.part(&"barrels", GunShaper.at(0.115, 0.012))
	for side: float in [-1.0, 1.0]:
		_tube(gun, 0.102, 0.52, 0.05, side * 0.0142, 0.0142, 0.0112, &"blued")
		gun.rod(0.0995, 0.112, 0.05, 0.0112, &"brass", side * 0.0142)
	gun.plate([_p(0.105, 0.052), _p(0.518, 0.052), _p(0.518, 0.064), _p(0.105, 0.068)], 0.008, &"blued", 0.0, 0.001)
	gun.bar(GunShaper.at(0.508, 0.062), GunShaper.at(0.508, 0.071), 0.003, &"brass")
	gun.plate(GunShaper.curve([_p(0.132, 0.048), _p(0.132, 0.014), _p(0.2, 0.004), _p(0.33, 0.016), _p(0.345, 0.034), _p(0.34, 0.048)], 2), 0.05, &"walnut", 0.0, 0.014, true)
	gun.muzzle = GunShaper.at(0.52, 0.05)
	GunDesigns.shells(gun, 0.0995, [_p(-0.0142, 0.05), _p(0.0142, 0.05)], 0.0108)


## Plinker: a skinny little rifle in a bright skeleton stock, for shooting tins.
static func _plinker(gun: GunShaper) -> void:
	gun.turned([[-0.075, 0.0], [-0.075, 0.013], [-0.068, 0.0165], [0.19, 0.0165], [0.195, 0.013], [0.195, 0.0]], 0.052, &"blued")
	gun.plate(GunShaper.curve([_p(-0.075, 0.042), _p(-0.055, 0.008), _p(0.09, 0.004), _p(0.16, 0.0), _p(0.3, 0.016), _p(0.4, 0.024), _p(0.405, 0.046), _p(0.4, 0.05), _p(-0.07, 0.05)], 1), 0.034, &"teal", 0.0, 0.009, true)
	_grip(gun, 0.006, 0.012, 0.1, 0.036, 0.031, &"teal")
	GunDesigns._guard(gun, 0.008, 0.082, 0.006, -0.024, &"blued")
	# The stock is only its outline.
	gun.strap(GunShaper.curve([_p(-0.06, 0.036), _p(-0.18, 0.042), _p(-0.32, 0.044), _p(-0.32, 0.044), _p(-0.325, -0.076), _p(-0.325, -0.076), _p(-0.2, -0.028), _p(-0.06, 0.018)], 2, false), 0.017, 0.028, &"teal")
	gun.block(-0.342, -0.326, -0.084, 0.052, 0.031, &"rubber", 0.0, 0.005)
	gun.barrel(0.19, 0.66, 0.056, 0.0075, 0.003, &"blued")
	for i in 5:
		gun.block(0.215 + i * 0.034, 0.235 + i * 0.034, 0.027, 0.037, 0.0355, &"bore", 0.0, 0.0005)
	gun.block(0.065, 0.12, 0.052, 0.064, 0.024, &"bore", 0.0055, 0.0005)
	gun.plate([_p(0.625, 0.06), _p(0.65, 0.06), _p(0.647, 0.082), _p(0.641, 0.082)], 0.004, &"blued", 0.0, 0.0006)
	gun.bar(GunShaper.at(0.644, 0.08), GunShaper.at(0.644, 0.086), 0.004, &"orange")
	gun.plate([_p(-0.02, 0.066), _p(0.04, 0.066), _p(0.0, 0.082), _p(-0.012, 0.082)], 0.014, &"blued", 0.0, 0.001)
	gun.part(&"bolt")
	gun.block(0.075, 0.118, 0.054, 0.0635, 0.024, &"steel", 0.006, 0.001)
	gun.bar(GunShaper.at(0.11, 0.058, 0.014), GunShaper.at(0.11, 0.058, 0.034), 0.004, &"steel")
	gun.part(&"mag")
	gun.plate(GunShaper.curve([_p(0.108, 0.01), _p(0.108, 0.01), _p(0.142, 0.01), _p(0.142, 0.01), _p(0.148, -0.06), _p(0.172, -0.13), _p(0.172, -0.13), _p(0.14, -0.145), _p(0.14, -0.145), _p(0.114, -0.07)], 1), 0.014, &"orange", 0.0, 0.002)


# --- Guns in near rooms ---

## Stutterbox: a pressed-steel box of a machine pistol that cannot stop at one.
static func _stutter(gun: GunShaper) -> void:
	gun.block(-0.082, 0.15, 0.016, 0.07, 0.04, &"parkerized", 0.0, 0.004)
	gun.block(-0.078, 0.146, 0.034, 0.04, 0.0415, &"black", 0.0, 0.0005)
	gun.plate([_p(-0.044, 0.02), _p(0.008, 0.02), _p(-0.026, -0.088), _p(-0.068, -0.078)], 0.033, &"polymer", 0.0, 0.005, true)
	for i in 5:
		gun.strap([_p(-0.052 - i * 0.004, -0.022 - i * 0.012), _p(-0.012 - i * 0.004, -0.03 - i * 0.012)], 0.003, 0.0345, &"black")
	GunDesigns._guard(gun, 0.008, 0.07, 0.018, -0.02, &"parkerized")
	gun.barrel(0.14, 0.3, 0.046, 0.009, 0.0055, &"blued")
	# A fat sleeve over the barrel, wound with tape.
	gun.turned([[0.165, 0.0], [0.165, 0.017], [0.168, 0.0185], [0.288, 0.0185], [0.291, 0.017], [0.291, 0.0]], 0.046, &"black")
	for i in 4:
		gun.turned([[0.18 + i * 0.019, 0.0], [0.18 + i * 0.019, 0.0198], [0.196 + i * 0.019, 0.0194], [0.196 + i * 0.019, 0.0]], 0.046, &"tan")
	gun.block(0.0, 0.055, 0.045, 0.062, 0.01, &"bore", 0.0158, 0.0005)
	gun.plate([_p(0.128, 0.068), _p(0.142, 0.068), _p(0.14, 0.084), _p(0.132, 0.084)], 0.004, &"parkerized", 0.0, 0.0006)
	gun.block(-0.076, -0.068, 0.068, 0.083, 0.02, &"parkerized", 0.0, 0.001)
	gun.block(-0.0765, -0.0675, 0.076, 0.0835, 0.005, &"bore", 0.0, 0.0003)
	# A wire stock, folded up along the sides.
	for side: float in [-1.0, 1.0]:
		gun.hose([GunShaper.at(-0.082, 0.03, side * 0.0225), GunShaper.at(0.125, 0.026, side * 0.0235), GunShaper.at(0.14, 0.012, side * 0.022), GunShaper.at(0.14, 0.006, 0.0)], 0.003, &"steel")
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.09, 0.066), GunShaper.at(0.09, 0.083), 0.005, &"steel")
	gun.bar(GunShaper.at(0.09, 0.08), GunShaper.at(0.09, 0.088), 0.009, &"steel")
	gun.part(&"mag")
	gun.plate([_p(-0.034, 0.01), _p(-0.004, 0.01), _p(-0.064, -0.18), _p(-0.094, -0.171)], 0.019, &"blued", 0.0, 0.002)
	gun.plate([_p(-0.099, -0.168), _p(-0.059, -0.18), _p(-0.061, -0.189), _p(-0.101, -0.177)], 0.025, &"steel", 0.0, 0.002)


## Old Soldier: a full-length wooden service rifle, patched up with bandage.
static func _soldier(gun: GunShaper) -> void:
	_long_stock(gun, 0.56, 0.34, 0.044, &"walnut", &"steel")
	gun.plate([_p(-0.03, 0.044), _p(0.17, 0.046), _p(0.17, 0.072), _p(0.04, 0.076), _p(0.0, 0.074), _p(-0.03, 0.058)], 0.034, &"parkerized", 0.0, 0.004)
	gun.block(0.055, 0.135, 0.062, 0.0755, 0.021, &"bore", 0.002, 0.0008)
	GunDesigns._guard(gun, 0.008, 0.082, 0.004, -0.032, &"parkerized")
	# Wood on top of the barrel as well, with a gap at the band.
	for length: Vector2 in [_p(0.172, 0.35), _p(0.366, 0.54)]:
		gun.plate(GunShaper.curve([_p(length.x, 0.05), _p(length.x, 0.076), _p(length.y, 0.073), _p(length.y, 0.05)], 1), 0.036, &"walnut", 0.0, 0.01, true)
	for band: float in [0.358, 0.548]:
		gun.block(band - 0.008, band + 0.008, 0.012, 0.077, 0.047, &"parkerized", 0.0, 0.008)
	# The bandage, wound round the wrist of the fore-end.
	for i in 5:
		gun.plate([_p(0.452 + i * 0.016, 0.01), _p(0.468 + i * 0.016, 0.01), _p(0.474 + i * 0.016, 0.077), _p(0.458 + i * 0.016, 0.077)], 0.0475 + (i % 2) * 0.0015, &"cream", 0.0, 0.009, true)
	gun.barrel(0.54, 0.74, 0.06, 0.009, 0.0045, &"parkerized")
	gun.rod(0.55, 0.69, 0.038, 0.008, &"parkerized")
	gun.block(0.678, 0.7, 0.032, 0.072, 0.018, &"parkerized", 0.0, 0.003)
	gun.plate([_p(0.682, 0.07), _p(0.698, 0.07), _p(0.693, 0.094), _p(0.687, 0.094)], 0.003, &"parkerized", 0.0, 0.0005)
	for side: float in [-1.0, 1.0]:
		gun.plate(GunShaper.curve([_p(0.68, 0.07), _p(0.7, 0.07), _p(0.702, 0.1), _p(0.684, 0.1)], 1), 0.0025, &"parkerized", side * 0.0085, 0.0005)
	gun.block(-0.028, -0.006, 0.07, 0.09, 0.022, &"parkerized", 0.0, 0.003)
	gun.pin(-0.017, 0.08, 0.036, 0.006, &"steel")
	gun.part(&"bolt")
	gun.block(0.06, 0.13, 0.063, 0.0745, 0.018, &"steel", 0.0035, 0.002)
	gun.plate(GunShaper.curve([_p(0.108, 0.058), _p(0.13, 0.058), _p(0.134, 0.07), _p(0.112, 0.074)], 1), 0.022, &"steel", 0.026)
	gun.part(&"mag")
	gun.block(0.1, 0.176, -0.03, 0.02, 0.027, &"parkerized", 0.0, 0.003)
	gun.block(0.097, 0.179, -0.034, -0.028, 0.031, &"steel", 0.0, 0.002)


## Turnstile: a revolver that grew up to be a rifle.
static func _turnstile(gun: GunShaper) -> void:
	_long_stock(gun, 0.03, 0.33, 0.04, &"rosewood", &"brass")
	gun.plate([_p(-0.012, 0.004), _p(-0.018, 0.045), _p(0.02, 0.082), _p(0.05, 0.1), _p(0.088, 0.1), _p(0.088, -0.004), _p(0.02, -0.006)], 0.034, &"brass", 0.0, 0.005)
	gun.block(0.08, 0.195, 0.0895, 0.101, 0.024, &"brass", 0.0, 0.003)
	gun.block(0.08, 0.195, -0.006, 0.0085, 0.026, &"brass", 0.0, 0.003)
	gun.plate([_p(0.18, -0.005), _p(0.205, 0.006), _p(0.215, 0.03), _p(0.215, 0.092), _p(0.205, 0.1), _p(0.18, 0.1)], 0.034, &"brass", 0.0, 0.004)
	for spot: Vector2 in [_p(0.01, 0.012), _p(0.07, 0.085), _p(0.2, 0.02)]:
		gun.pin(spot.x, spot.y, 0.0355, 0.0032, &"blued")
	GunDesigns._guard(gun, 0.006, 0.08, -0.003, -0.036, &"brass")
	gun.barrel(0.21, 0.7, 0.0715, 0.0115, 0.0055, &"blued", 8)
	gun.rod(0.21, 0.42, 0.036, 0.006, &"steel")
	gun.plate(GunShaper.curve([_p(0.216, 0.068), _p(0.216, 0.026), _p(0.3, 0.02), _p(0.43, 0.034), _p(0.445, 0.068)], 2), 0.038, &"rosewood", 0.0, 0.012, true)
	gun.block(0.436, 0.45, 0.034, 0.085, 0.03, &"brass", 0.0, 0.004)
	gun.plate([_p(0.668, 0.08), _p(0.692, 0.08), _p(0.687, 0.1), _p(0.681, 0.1)], 0.004, &"brass", 0.0, 0.0006)
	# A tall folding sight.
	gun.strap([_p(0.036, 0.09), _p(0.028, 0.135)], 0.004, 0.014, &"blued")
	gun.turned([[0.024, 0.004], [0.024, 0.01], [0.03, 0.01], [0.03, 0.004], [0.024, 0.004]], 0.137, &"blued")
	gun.part(&"hammer", GunShaper.at(0.018, 0.05))
	gun.plate(GunShaper.curve([_p(0.03, 0.05), _p(0.01, 0.05), _p(-0.006, 0.088), _p(-0.026, 0.1), _p(-0.02, 0.108), _p(0.022, 0.092)], 1), 0.011, &"blued")
	_cylinder(gun, 0.09, 0.178, 0.049, 0.0385, 6, &"blued")
	GunDesigns.rounds(gun, 6, 0.09, 0.049, 0.0235, 0.0085)


# --- Guns in the middle ---

## Typewriter: a gangster's drum gun, all blueing and polished wood.
static func _typewriter(gun: GunShaper) -> void:
	gun.plate([_p(-0.12, 0.016), _p(-0.06, 0.004), _p(0.19, 0.004), _p(0.19, 0.074), _p(-0.1, 0.074), _p(-0.12, 0.058)], 0.036, &"blued", 0.0, 0.004)
	gun.block(0.055, 0.12, 0.04, 0.06, 0.0372, &"bore", 0.0004, 0.0005)
	_grip(gun, 0.006, 0.008, 0.105, 0.03, 0.033, &"walnut")
	GunDesigns._guard(gun, 0.008, 0.078, 0.005, -0.03, &"blued")
	gun.plate(GunShaper.curve([_p(-0.09, 0.05), _p(-0.09, 0.05), _p(-0.2, 0.04), _p(-0.34, 0.016), _p(-0.34, 0.016), _p(-0.35, -0.11), _p(-0.35, -0.11), _p(-0.24, -0.066), _p(-0.13, 0.004), _p(-0.09, 0.01), _p(-0.09, 0.01)], 2),
			0.038, &"walnut", 0.0, 0.013, true)
	gun.plate([_p(-0.332, 0.016), _p(-0.354, 0.014), _p(-0.364, -0.11), _p(-0.342, -0.11)], 0.038, &"steel", 0.0, 0.005)
	_ribs(gun, 0.19, 0.4, 0.052, 0.0115, 0.0205, 12, &"blued")
	gun.barrel(0.39, 0.53, 0.052, 0.0098, 0.0058, &"blued")
	gun.turned([[0.468, 0.0], [0.468, 0.0145], [0.53, 0.0145], [0.532, 0.013], [0.532, 0.0065], [0.516, 0.0065]], 0.052, &"blued")
	for i in 4:
		gun.block(0.476 + i * 0.013, 0.482 + i * 0.013, 0.06, 0.068, 0.018, &"bore", 0.0, 0.0004)
	gun.muzzle = GunShaper.at(0.532, 0.052)
	gun.plate([_p(0.445, 0.058), _p(0.462, 0.058), _p(0.459, 0.088), _p(0.451, 0.088)], 0.004, &"blued", 0.0, 0.0006)
	# A shaped front grip, hung on a bar under the barrel.
	gun.block(0.185, 0.375, 0.018, 0.03, 0.018, &"blued", 0.0, 0.002)
	gun.plate(GunShaper.curve([_p(0.312, 0.022), _p(0.312, 0.022), _p(0.368, 0.022), _p(0.368, 0.022), _p(0.36, -0.01), _p(0.364, -0.04), _p(0.352, -0.07), _p(0.356, -0.1), _p(0.322, -0.1), _p(0.32, -0.05), _p(0.326, -0.02)], 2),
			0.034, &"walnut", 0.0, 0.011, true)
	gun.block(-0.085, -0.07, 0.07, 0.1, 0.022, &"blued", 0.0, 0.002)
	gun.block(-0.0855, -0.0695, 0.086, 0.1005, 0.006, &"bore", 0.0, 0.0003)
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.13, 0.068), GunShaper.at(0.13, 0.09), 0.0055, &"steel")
	gun.turned([[0.121, 0.0], [0.121, 0.009], [0.139, 0.009], [0.139, 0.0]], 0.094, &"steel")
	gun.part(&"mag", GunShaper.at(0.142, -0.055))
	gun.turned([[0.112, 0.0], [0.112, 0.074], [0.116, 0.078], [0.168, 0.078], [0.172, 0.074], [0.172, 0.0]], -0.055, &"blued", 0.0, 28)
	for face: Array in [[0.1105, 0.1125], [0.1715, 0.1735]]:
		gun.turned([[face[0], 0.0], [face[0], 0.058], [face[1], 0.06], [face[1], 0.0]], -0.055, &"steel", 0.0, 28)
		gun.turned([[face[0] - 0.001, 0.0], [face[0] - 0.001, 0.05], [face[1] + 0.001, 0.05], [face[1] + 0.001, 0.0]], -0.055, &"blued", 0.0, 28)
	gun.rod(0.105, 0.18, -0.055, 0.013, &"brass")
	gun.block(0.122, 0.162, 0.0, 0.03, 0.026, &"blued", 0.0, 0.002)


## Corkscrew: fed from a long ribbed tube under the barrel, that rounds spiral down.
static func _corkscrew(gun: GunShaper) -> void:
	gun.plate([_p(-0.13, 0.03), _p(-0.115, 0.012), _p(0.1, 0.01), _p(0.11, 0.03), _p(0.2, 0.034), _p(0.2, 0.076), _p(0.19, 0.082), _p(-0.12, 0.082), _p(-0.13, 0.074)], 0.036, &"parkerized", 0.0, 0.004)
	gun.block(0.05, 0.11, 0.05, 0.066, 0.0372, &"bore", 0.0004, 0.0005)
	_grip(gun, 0.01, 0.016, 0.105, 0.03, 0.029, &"orange")
	GunDesigns._guard(gun, 0.012, 0.078, 0.014, -0.022, &"parkerized")
	gun.turned([[0.2, 0.0], [0.2, 0.0175], [0.38, 0.0175], [0.385, 0.012], [0.385, 0.0]], 0.056, &"parkerized", 0.0, 8)
	for i in 5:
		gun.block(0.218 + i * 0.032, 0.236 + i * 0.032, 0.052, 0.061, 0.0335, &"bore", 0.0, 0.0005)
	gun.barrel(0.38, 0.45, 0.056, 0.0085, 0.0048, &"blued")
	gun.plate([_p(0.415, 0.062), _p(0.432, 0.062), _p(0.429, 0.092), _p(0.421, 0.092)], 0.004, &"parkerized", 0.0, 0.0006)
	gun.block(-0.1, -0.088, 0.08, 0.095, 0.022, &"parkerized", 0.0, 0.002)
	# A stock of two thin rails, with a hook of a butt.
	for up: float in [0.068, 0.034]:
		gun.rod(-0.3, -0.12, up, 0.0052, &"steel")
	gun.plate(GunShaper.curve([_p(-0.29, 0.08), _p(-0.312, 0.08), _p(-0.32, -0.07), _p(-0.3, -0.07), _p(-0.298, 0.01)], 1), 0.03, &"rubber", 0.0, 0.006, true)
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.1, 0.066, 0.015), GunShaper.at(0.1, 0.069, 0.042), 0.0055, &"steel")
	gun.part(&"mag")
	_ribs(gun, 0.105, 0.395, -0.002, 0.027, 0.0315, 14, &"orange")
	gun.turned([[0.1, 0.0], [0.1, 0.031], [0.105, 0.0325], [0.122, 0.0325], [0.122, 0.0]], -0.002, &"black")
	gun.turned([[0.385, 0.0], [0.385, 0.0325], [0.4, 0.0325], [0.408, 0.026], [0.408, 0.0]], -0.002, &"black")
	gun.block(0.118, 0.155, 0.02, 0.042, 0.022, &"black", 0.0, 0.002)


# --- Guns in the furthest rooms ---

## Backbencher: everything that matters is behind the trigger.
static func _bullpup(gun: GunShaper) -> void:
	gun.plate(GunShaper.curve([_p(-0.315, 0.082), _p(-0.315, 0.082), _p(-0.325, -0.066), _p(-0.325, -0.066), _p(-0.235, -0.052), _p(-0.215, -0.03), _p(-0.13, -0.024), _p(-0.06, 0.006), _p(0.1, 0.006), _p(0.14, -0.006),
			_p(0.26, 0.006), _p(0.31, 0.03), _p(0.3, 0.07), _p(0.12, 0.086)], 1), 0.046, &"green", 0.0, 0.01, true)
	gun.plate([_p(-0.313, 0.08), _p(-0.336, 0.078), _p(-0.346, -0.066), _p(-0.32, -0.066)], 0.042, &"rubber", 0.0, 0.006, true)
	gun.block(-0.19, -0.12, 0.034, 0.056, 0.0472, &"bore", 0.0, 0.0008)
	gun.plate(GunShaper.curve([_p(-0.3, 0.068), _p(-0.215, 0.068), _p(-0.215, -0.012), _p(-0.3, -0.034)], 1), 0.0475, &"black", 0.0, 0.003)
	_grip(gun, 0.006, 0.012, 0.1, 0.034, 0.032, &"black")
	# The guard sweeps down to protect the whole hand.
	gun.strap(GunShaper.curve([_p(0.128, 0.0), _p(0.126, -0.05), _p(0.07, -0.082), _p(0.0, -0.098), _p(-0.05, -0.096)], 2, false), 0.009, 0.02, &"green")
	gun.strap(GunShaper.curve([_p(0.044, 0.01), _p(0.05, -0.01), _p(0.043, -0.024)], 2, false), 0.0045, 0.006, &"steel")
	for i in 5:
		gun.block(0.16 + i * 0.024, 0.172 + i * 0.024, 0.03, 0.058, 0.0475, &"black", 0.0, 0.002)
	gun.barrel(0.295, 0.45, 0.05, 0.0095, 0.005, &"blued")
	_ribs(gun, 0.39, 0.445, 0.05, 0.0105, 0.0135, 4, &"blued")
	# The carry handle is a sight too.
	for post: Array in [[-0.05, -0.02], [0.135, 0.165]]:
		gun.plate([_p(post[0], 0.076), _p(post[1], 0.076), _p(post[1] - 0.006, 0.122), _p(post[0] + 0.006, 0.122)], 0.018, &"black", 0.0, 0.003)
	_scope(gun, -0.075, 0.185, 0.128, 0.0125, 0.118, &"black")
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.09, 0.066, -0.02), GunShaper.at(0.09, 0.068, -0.042), 0.0055, &"steel")
	gun.part(&"mag")
	gun.plate(GunShaper.curve([_p(-0.196, 0.0), _p(-0.196, 0.0), _p(-0.142, 0.0), _p(-0.142, 0.0), _p(-0.138, -0.09), _p(-0.122, -0.16), _p(-0.122, -0.16), _p(-0.172, -0.172), _p(-0.172, -0.172), _p(-0.19, -0.1)], 1), 0.023, &"black", 0.0, 0.002)
	gun.plate([_p(-0.176, -0.166), _p(-0.118, -0.153), _p(-0.116, -0.163), _p(-0.177, -0.177)], 0.028, &"green", 0.0, 0.002)


## Harvester: stamped steel, scuffed wood and a magazine curved like a sickle.
static func _harvester(gun: GunShaper) -> void:
	gun.plate([_p(-0.09, 0.01), _p(0.19, 0.006), _p(0.19, 0.062), _p(-0.09, 0.062)], 0.034, &"blued", 0.0, 0.003)
	gun.plate(GunShaper.curve([_p(-0.09, 0.058), _p(-0.09, 0.058), _p(-0.086, 0.084), _p(-0.07, 0.09), _p(0.12, 0.09), _p(0.126, 0.058), _p(0.126, 0.058)], 1), 0.031, &"blued", 0.0, 0.007, true)
	for i in 5:
		gun.block(-0.06 + i * 0.03, -0.052 + i * 0.03, 0.066, 0.091, 0.0318, &"blued", 0.0, 0.007)
	gun.block(0.02, 0.1, 0.048, 0.06, 0.0352, &"bore", 0.0002, 0.0005)
	gun.strap([_p(-0.01, 0.056), _p(0.0, 0.052), _p(0.066, 0.034)], 0.008, 0.004, &"steel", 0.0185)
	for spot: Vector2 in [_p(-0.075, 0.03), _p(-0.02, 0.022), _p(0.035, 0.02), _p(0.17, 0.02), _p(0.17, 0.045)]:
		gun.pin(spot.x, spot.y, 0.036, 0.003, &"steel")
	_grip(gun, 0.006, 0.012, 0.1, 0.036, 0.032, &"oak")
	GunDesigns._guard(gun, 0.008, 0.086, 0.008, -0.028, &"blued")
	gun.plate(GunShaper.curve([_p(-0.085, 0.054), _p(-0.085, 0.054), _p(-0.2, 0.04), _p(-0.32, 0.03), _p(-0.32, 0.03), _p(-0.33, -0.09), _p(-0.33, -0.09), _p(-0.2, -0.03), _p(-0.085, 0.014), _p(-0.085, 0.014)], 2),
			0.036, &"oak", 0.0, 0.012, true)
	gun.plate([_p(-0.314, 0.03), _p(-0.334, 0.028), _p(-0.344, -0.09), _p(-0.324, -0.09)], 0.036, &"steel", 0.0, 0.004)
	gun.plate(GunShaper.curve([_p(0.19, 0.058), _p(0.19, 0.012), _p(0.25, 0.006), _p(0.36, 0.022), _p(0.385, 0.034), _p(0.385, 0.058)], 1), 0.042, &"oak", 0.0, 0.011, true)
	gun.plate(GunShaper.curve([_p(0.2, 0.066), _p(0.2, 0.098), _p(0.34, 0.098), _p(0.345, 0.066)], 1), 0.032, &"oak", 0.0, 0.011, true)
	gun.barrel(0.19, 0.61, 0.05, 0.0088, 0.0052, &"blued")
	gun.rod(0.12, 0.44, 0.083, 0.0095, &"blued")
	gun.plate([_p(0.42, 0.042), _p(0.45, 0.042), _p(0.452, 0.06), _p(0.436, 0.094), _p(0.415, 0.094)], 0.02, &"blued", 0.0, 0.003)
	gun.plate([_p(0.55, 0.05), _p(0.578, 0.05), _p(0.57, 0.112), _p(0.558, 0.112)], 0.012, &"blued", 0.0, 0.002)
	gun.plate([_p(0.13, 0.084), _p(0.188, 0.084), _p(0.18, 0.106), _p(0.135, 0.096)], 0.016, &"blued", 0.0, 0.002)
	# The mouth is cut off at a slant.
	gun.plate([_p(0.59, 0.038), _p(0.622, 0.038), _p(0.606, 0.062), _p(0.59, 0.062)], 0.021, &"blued", 0.0, 0.004, true)
	gun.muzzle = GunShaper.at(0.622, 0.05)
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.085, 0.055, 0.014), GunShaper.at(0.085, 0.058, 0.042), 0.005, &"steel")
	gun.block(0.05, 0.1, 0.049, 0.059, 0.012, &"steel", 0.0125, 0.001)
	gun.part(&"mag")
	gun.plate(GunShaper.curve([_p(0.1, 0.012), _p(0.1, 0.012), _p(0.156, 0.012), _p(0.156, 0.012), _p(0.16, -0.05), _p(0.18, -0.11), _p(0.222, -0.176), _p(0.222, -0.176), _p(0.178, -0.206), _p(0.178, -0.206), _p(0.134, -0.14), _p(0.108, -0.06)], 1),
			0.024, &"rust", 0.0, 0.002)
	for i in 4:
		var t := i / 3.0
		var from := _p(0.112, -0.05).lerp(_p(0.172, -0.17), t) + _p(-0.006 * sin(t * PI), -0.008 * sin(t * PI))
		gun.strap([from, from + _p(0.046, 0.012).lerp(_p(0.036, 0.024), t)], 0.005, 0.0262, &"rust")


## Long Winter: a marksman's rifle painted white, with a silencer like a drainpipe.
static func _winter(gun: GunShaper) -> void:
	gun.plate([_p(-0.09, 0.03), _p(-0.07, 0.006), _p(0.085, 0.004), _p(0.09, -0.024), _p(0.165, -0.02), _p(0.17, 0.03)], 0.03, &"white", 0.0, 0.004)
	gun.plate([_p(-0.1, 0.028), _p(0.18, 0.028), _p(0.18, 0.082), _p(-0.09, 0.082), _p(-0.1, 0.07)], 0.034, &"white", 0.0, 0.005)
	gun.block(0.05, 0.13, 0.044, 0.064, 0.0355, &"bore", 0.0002, 0.0006)
	_grip(gun, 0.006, 0.01, 0.1, 0.036, 0.031, &"polymer")
	GunDesigns._guard(gun, 0.008, 0.086, 0.006, -0.028, &"polymer")
	# A stock with a hole through it and a raised cheek rest.
	gun.rod(-0.29, -0.09, 0.056, 0.012, &"polymer")
	gun.block(-0.27, -0.15, 0.058, 0.09, 0.03, &"white", 0.0, 0.007)
	gun.plate([_p(-0.3, 0.078), _p(-0.265, 0.074), _p(-0.268, -0.03), _p(-0.29, -0.082), _p(-0.32, -0.086), _p(-0.325, 0.074)], 0.036, &"white", 0.0, 0.006, true)
	gun.strap([_p(-0.09, 0.024), _p(-0.18, -0.02), _p(-0.29, -0.052)], 0.016, 0.024, &"white")
	gun.block(-0.34, -0.32, -0.088, 0.078, 0.036, &"rubber", 0.0, 0.005)
	gun.turned([[0.18, 0.0], [0.18, 0.0285], [0.47, 0.0285], [0.475, 0.025], [0.475, 0.0]], 0.054, &"white", 0.0, 8)
	for i in 7:
		gun.block(0.2 + i * 0.038, 0.225 + i * 0.038, 0.05, 0.058, 0.0545, &"bore", 0.0, 0.0006)
	gun.block(-0.08, 0.46, 0.08, 0.087, 0.018, &"polymer", 0.0, 0.001)
	gun.barrel(0.47, 0.6, 0.054, 0.0095, 0.005, &"blued")
	gun.barrel(0.55, 0.8, 0.054, 0.0185, 0.006, &"polymer")
	for band: float in [0.57, 0.77]:
		gun.turned([[band, 0.0], [band, 0.0195], [band + 0.012, 0.0195], [band + 0.012, 0.0]], 0.054, &"white")
	_scope(gun, -0.07, 0.25, 0.122, 0.0155, 0.084, &"polymer")
	# Folded legs.
	for side: float in [-1.0, 1.0]:
		gun.bar(GunShaper.at(0.45, 0.026, side * 0.014), GunShaper.at(0.25, 0.016, side * 0.03), 0.0052, &"polymer")
		gun.bar(GunShaper.at(0.262, 0.0165, side * 0.0295), GunShaper.at(0.235, 0.0155, side * 0.031), 0.0085, &"rubber")
	gun.part(&"bolt")
	gun.block(0.055, 0.125, 0.047, 0.061, 0.022, &"steel", 0.0068, 0.001)
	gun.block(0.11, 0.122, 0.05, 0.06, 0.03, &"polymer", 0.022, 0.002)
	gun.part(&"mag")
	gun.plate([_p(0.1, 0.0), _p(0.155, 0.0), _p(0.17, -0.145), _p(0.114, -0.152)], 0.025, &"polymer", 0.0, 0.002)
	for i in 3:
		gun.strap([_p(0.108 + i * 0.004, -0.06 - i * 0.026), _p(0.164 + i * 0.003, -0.054 - i * 0.026)], 0.006, 0.0268, &"polymer")


# --- Guns only the coffin has ---

## Long Goodbye: an anti-tank rifle with a brake like a letterbox on the end.
static func _goodbye(gun: GunShaper) -> void:
	gun.plate([_p(-0.13, 0.0), _p(0.2, -0.004), _p(0.24, 0.02), _p(0.24, 0.088), _p(-0.11, 0.092), _p(-0.13, 0.08)], 0.05, &"olive", 0.0, 0.006)
	gun.block(0.05, 0.16, 0.046, 0.074, 0.0515, &"bore", 0.0004, 0.0008)
	for spot: Vector2 in [_p(-0.115, 0.016), _p(-0.02, 0.016), _p(0.18, 0.012), _p(0.22, 0.07), _p(-0.1, 0.075)]:
		gun.pin(spot.x, spot.y, 0.053, 0.0045, &"steel")
	_grip(gun, 0.006, 0.004, 0.105, 0.03, 0.034, &"rubber")
	GunDesigns._guard(gun, 0.008, 0.088, 0.0, -0.036, &"blued")
	# A spring stock between two rails, and a spike to rest it on.
	gun.rod(-0.29, -0.12, 0.07, 0.009, &"steel")
	gun.rod(-0.29, -0.12, 0.02, 0.009, &"steel")
	_ribs(gun, -0.285, -0.13, 0.046, 0.01, 0.0175, 8, &"blued")
	gun.plate(GunShaper.curve([_p(-0.28, 0.095), _p(-0.31, 0.098), _p(-0.318, -0.07), _p(-0.29, -0.07)], 1), 0.046, &"olive", 0.0, 0.006)
	gun.plate(GunShaper.curve([_p(-0.306, 0.1), _p(-0.338, 0.1), _p(-0.346, -0.075), _p(-0.312, -0.075)], 1), 0.05, &"rubber", 0.0, 0.009, true)
	gun.block(-0.24, -0.15, 0.068, 0.1, 0.034, &"rubber", 0.0, 0.007)
	gun.bar(GunShaper.at(-0.25, 0.02), GunShaper.at(-0.25, -0.1), 0.007, &"steel")
	gun.bar(GunShaper.at(-0.25, -0.095), GunShaper.at(-0.25, -0.106), 0.015, &"rubber")
	gun.turned([[0.24, 0.0], [0.24, 0.031], [0.44, 0.029], [0.445, 0.025], [0.445, 0.0]], 0.052, &"olive", 0.0, 8)
	for i in 4:
		gun.block(0.262 + i * 0.044, 0.292 + i * 0.044, 0.047, 0.057, 0.0575, &"bore", 0.0, 0.0006)
	gun.turned([[0.44, 0.0], [0.44, 0.0175], [0.5, 0.0155], [0.8, 0.0125], [0.8, 0.0]], 0.052, &"parkerized")
	gun.barrel(0.78, 0.885, 0.052, 0.0135, 0.0082, &"parkerized")
	gun.plate([_p(0.795, 0.036), _p(0.805, 0.028), _p(0.88, 0.028), _p(0.884, 0.034), _p(0.884, 0.07), _p(0.88, 0.076), _p(0.805, 0.076), _p(0.795, 0.068)], 0.062, &"parkerized", 0.0, 0.005)
	for i in 2:
		gun.block(0.814 + i * 0.034, 0.834 + i * 0.034, 0.037, 0.067, 0.0632, &"bore", 0.0, 0.0006)
	gun.muzzle = GunShaper.at(0.885, 0.052)
	_scope(gun, -0.09, 0.27, 0.136, 0.018, 0.088, &"black")
	for side: float in [-1.0, 1.0]:
		gun.bar(GunShaper.at(0.47, 0.032, side * 0.016), GunShaper.at(0.72, 0.006, side * 0.034), 0.0065, &"steel")
		gun.bar(GunShaper.at(0.7, 0.008, side * 0.033), GunShaper.at(0.73, 0.004, side * 0.035), 0.011, &"rubber")
	gun.block(0.455, 0.49, 0.024, 0.074, 0.042, &"parkerized", 0.0, 0.005)
	gun.part(&"bolt", GunShaper.at(0.06, 0.06))
	gun.rod(0.0, 0.15, 0.06, 0.0125, &"steel", 0.013)
	gun.bar(GunShaper.at(0.06, 0.06, 0.02), GunShaper.at(0.05, 0.036, 0.062), 0.006, &"steel")
	gun.bar(GunShaper.at(0.051, 0.039, 0.056), GunShaper.at(0.048, 0.03, 0.074), 0.0125, &"black")
	gun.part(&"mag")
	gun.plate([_p(0.092, 0.005), _p(0.182, 0.005), _p(0.186, -0.125), _p(0.096, -0.132)], 0.032, &"parkerized", 0.0, 0.003)
	gun.plate([_p(0.092, -0.124), _p(0.19, -0.117), _p(0.19, -0.13), _p(0.092, -0.138)], 0.037, &"olive", 0.0, 0.003)


## Meat Grinder: six barrels, a hopper and the crank off a butcher's mincer.
static func _grinder(gun: GunShaper) -> void:
	gun.turned([[-0.15, 0.0], [-0.15, 0.04], [-0.14, 0.05], [0.02, 0.05], [0.03, 0.056], [0.2, 0.056], [0.21, 0.062], [0.232, 0.062], [0.236, 0.0]], 0.055, &"enamel", 0.0, 24)
	for band: float in [-0.12, 0.034, 0.19]:
		gun.turned([[band, 0.0], [band, 0.0585], [band + 0.012, 0.0585], [band + 0.012, 0.0]], 0.055, &"steel", 0.0, 24)
	for i in 6:
		var turn := TAU * i / 6
		var at := GunShaper.at(0.225, 0.055) + Vector3(cos(turn), sin(turn), 0) * 0.054
		gun.bar(at, at + Vector3.FORWARD * 0.013, 0.0052, &"steel")
	_grip(gun, 0.006, 0.012, 0.115, 0.03, 0.034, &"oak")
	GunDesigns._guard(gun, 0.008, 0.088, 0.003, -0.038, &"steel")
	# A shovel handle for a stock.
	gun.rod(-0.3, -0.14, 0.05, 0.0135, &"oak")
	gun.block(-0.17, -0.142, 0.03, 0.07, 0.038, &"steel", 0.0, 0.006)
	gun.plate(GunShaper.curve([_p(-0.29, 0.086), _p(-0.325, 0.088), _p(-0.335, -0.055), _p(-0.3, -0.055)], 1), 0.044, &"oak", 0.0, 0.01, true)
	# The hopper on top.
	gun.plate([_p(0.05, 0.1), _p(0.13, 0.1), _p(0.165, 0.158), _p(0.015, 0.158)], 0.062, &"enamel", 0.0, 0.006)
	gun.block(0.01, 0.17, 0.155, 0.165, 0.074, &"steel", 0.0, 0.003)
	gun.block(0.022, 0.158, 0.16, 0.1655, 0.06, &"bore", 0.0, 0.0005)
	# The front grip hangs from a rail under the barrels.
	gun.block(0.2, 0.4, -0.012, 0.0, 0.026, &"steel", 0.0, 0.003)
	gun.bar(GunShaper.at(0.345, -0.008), GunShaper.at(0.335, -0.09), 0.0165, &"oak", 16)
	gun.bar(GunShaper.at(0.3355, -0.084), GunShaper.at(0.334, -0.1), 0.019, &"steel", 16)
	gun.turned([[0.385, 0.0], [0.385, 0.0545], [0.4, 0.0545], [0.4, 0.0]], 0.055, &"steel", 0.0, 24)
	gun.part(&"barrels", GunShaper.at(0.4, 0.055))
	for i in 6:
		var turn := TAU * i / 6
		_tube(gun, 0.22, 0.66, 0.055 + sin(turn) * 0.031, cos(turn) * 0.031, 0.0105, 0.0062, &"blued")
	gun.rod(0.22, 0.64, 0.055, 0.011, &"steel")
	for band: float in [0.5, 0.625]:
		gun.turned([[band, 0.0], [band, 0.0455], [band + 0.014, 0.0455], [band + 0.014, 0.0]], 0.055, &"steel", 0.0, 24)
	gun.muzzle = GunShaper.at(0.66, 0.055)
	gun.part(&"crank", GunShaper.at(-0.07, 0.055))
	gun.bar(GunShaper.at(-0.07, 0.055, 0.04), GunShaper.at(-0.07, 0.055, 0.066), 0.012, &"steel")
	gun.strap([_p(-0.075, 0.05), _p(-0.03, 0.115)], 0.014, 0.007, &"steel", 0.063)
	gun.bar(GunShaper.at(-0.033, 0.11, 0.062), GunShaper.at(-0.033, 0.11, 0.108), 0.0105, &"oak")
	gun.part(&"mag")
	gun.plate([_p(0.085, -0.178), _p(0.097, -0.19), _p(0.213, -0.19), _p(0.225, -0.178), _p(0.225, -0.047), _p(0.213, -0.035), _p(0.097, -0.035), _p(0.085, -0.047)], 0.1, &"steel", -0.055, 0.008, true)
	for up: float in [-0.165, -0.065]:
		gun.block(0.083, 0.227, up, up + 0.012, 0.103, &"enamel", -0.055, 0.004)
	for i in 8:
		var t := i / 7.0
		gun.rod(0.115, 0.178, lerpf(-0.04, 0.05, t), 0.0058, &"brass", -0.066 - sin(t * PI * 0.9) * 0.016 + t * 0.012, 8)


## Four Horsemen: four barrels, one each in white, red, black and pale green.
static func _horsemen(gun: GunShaper) -> void:
	_long_stock(gun, 0.03, 0.3, 0.046, &"rosewood", &"gold")
	gun.plate(GunShaper.curve([_p(0.0, -0.002), _p(-0.012, 0.044), _p(0.016, 0.086), _p(0.016, 0.086), _p(0.105, 0.092), _p(0.105, 0.092), _p(0.105, 0.008), _p(0.138, 0.004), _p(0.138, -0.012), _p(0.09, -0.014)], 1),
			0.062, &"blued", 0.0, 0.007, true)
	gun.pin(0.122, -0.002, 0.065, 0.0065, &"gold")
	for spot: Vector2 in [_p(0.03, 0.02), _p(0.085, 0.016), _p(0.085, 0.076), _p(0.035, 0.07)]:
		gun.pin(spot.x, spot.y, 0.0635, 0.004, &"gold")
	GunDesigns._guard(gun, 0.005, 0.09, -0.006, -0.042, &"gold")
	gun.part(&"hammer", GunShaper.at(0.012, 0.055))
	for side: float in [-1.0, 1.0]:
		gun.plate(GunShaper.curve([_p(0.024, 0.045), _p(0.002, 0.045), _p(-0.008, 0.086), _p(-0.03, 0.1), _p(-0.024, 0.11), _p(0.016, 0.09)], 1), 0.01, &"gold", side * 0.019)
	gun.part(&"barrels", GunShaper.at(0.122, -0.002))
	var colours: Array[StringName] = [&"white", &"red", &"black", &"pale"]
	for i in 4:
		var right := -0.0168 if i % 2 == 0 else 0.0168
		var up := 0.067 if i < 2 else 0.0335
		_tube(gun, 0.107, 0.5, up, right, 0.0165, 0.0128, colours[i])
		gun.rod(0.1045, 0.115, up, 0.0125, &"brass", right)
	for band: float in [0.36, 0.475]:
		gun.block(band, band + 0.014, 0.0155, 0.085, 0.069, &"gold", 0.0, 0.012)
	gun.rod(0.108, 0.498, 0.05, 0.007, &"blued")
	gun.plate(GunShaper.curve([_p(0.142, 0.034), _p(0.142, 0.002), _p(0.22, -0.006), _p(0.33, 0.004), _p(0.35, 0.02), _p(0.345, 0.034)], 2), 0.066, &"rosewood", 0.0, 0.014, true)
	gun.bar(GunShaper.at(0.485, 0.082), GunShaper.at(0.485, 0.094), 0.004, &"gold")
	gun.muzzle = GunShaper.at(0.5, 0.05)
	GunDesigns.shells(gun, 0.1045, [_p(-0.0168, 0.067), _p(0.0168, 0.067), _p(-0.0168, 0.0335), _p(0.0168, 0.0335)], 0.0122)


## Golden Goose: an enormous gilded pistol. It lays them out.
static func _goose(gun: GunShaper) -> void:
	gun.plate([_p(-0.052, 0.034), _p(-0.044, 0.018), _p(-0.048, -0.02), _p(-0.07, -0.094), _p(-0.024, -0.104), _p(0.004, -0.02),
			_p(0.012, 0.004), _p(0.07, 0.004), _p(0.08, 0.012), _p(0.19, 0.014), _p(0.2, 0.034)], 0.027, &"gold")
	gun.strap(GunShaper.curve([_p(-0.036, 0.028), _p(-0.066, 0.03), _p(-0.076, 0.016)], 1, false), 0.009, 0.02, &"gold")
	gun.plate(GunShaper.curve([_p(-0.042, 0.0), _p(0.002, -0.004), _p(-0.028, -0.09), _p(-0.062, -0.082)], 1), 0.036, &"white", 0.0, 0.006, true)
	gun.pin(-0.032, -0.042, 0.038, 0.007, &"gold")
	GunDesigns._guard(gun, 0.006, 0.072, 0.006, -0.028, &"gold")
	# The barrel stays still, and is most of the gun.
	gun.plate([_p(0.085, 0.03), _p(0.25, 0.03), _p(0.255, 0.036), _p(0.255, 0.07), _p(0.246, 0.082), _p(0.085, 0.084)], 0.031, &"gold", 0.0, 0.009)
	gun.barrel(0.2, 0.26, 0.054, 0.0125, 0.0082, &"steel")
	for i in 3:
		gun.block(0.205 + i * 0.014, 0.212 + i * 0.014, 0.062, 0.076, 0.0318, &"bore", 0.0, 0.0006)
	gun.block(0.09, 0.19, 0.082, 0.088, 0.012, &"gold", 0.0, 0.001)
	gun.plate([_p(0.226, 0.08), _p(0.248, 0.08), _p(0.243, 0.097), _p(0.237, 0.097)], 0.004, &"white", 0.0, 0.0006)
	gun.part(&"slide")
	gun.plate([_p(-0.06, 0.034), _p(0.082, 0.034), _p(0.082, 0.082), _p(-0.05, 0.08), _p(-0.062, 0.068)], 0.034, &"gold", 0.0, 0.006)
	for i in 6:
		gun.block(-0.05 + i * 0.008, -0.046 + i * 0.008, 0.038, 0.072, 0.0352, &"brass", 0.0, 0.0004)
	gun.block(0.03, 0.078, 0.056, 0.0835, 0.02, &"steel", 0.0055, 0.001)
	for side: float in [-1.0, 1.0]:
		gun.block(-0.05, -0.04, 0.078, 0.089, 0.006, &"white", side * 0.0065, 0.0005)
	gun.part(&"mag")
	gun.plate([_p(-0.038, 0.0), _p(-0.004, -0.004), _p(-0.031, -0.102), _p(-0.064, -0.094)], 0.017, &"steel")
	gun.plate([_p(-0.073, -0.094), _p(-0.022, -0.104), _p(-0.024, -0.113), _p(-0.075, -0.103)], 0.029, &"gold")
