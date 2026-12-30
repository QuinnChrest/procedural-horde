class_name GunDesigns
extends RefCounted
## How every gun is held, and the first eight piece by piece. MoreGunDesigns draws the
## rest. See GunShaper for how pieces are placed.
##
## Each of the eight is based on the kind of gun its shot was recorded from, then pushed
## towards its name. Every gun must be told apart by outline alone.

## How each gun is held and how it moves. Rules and numbers that matter to play
## are in Shop; nothing here changes how a gun shoots.
##
## hold: where the grip sits in view. kick: metres back per shot. climb: radians up.
## flash: size of the muzzle flash. cycle: what moves on every shot. reload: what
## moves while reloading, times times over, and tilt is how the gun is turned. Its kind
## is mag, shells, cylinder or break; GunMotion says when each part of it happens. open is
## what swings out of the way first, for the last two.
## grip and support are where the right and left hands go. In a reload, fetch is where the
## left hand holds the fresh ammunition, swing where it holds what opens, and rack where
## the given hand pulls the bolt, which is what cycle moves unless a part is named. lock is
## how far back that stays by itself on an empty gun. Each gives the middle of what is held
## (at), its thickness across (width) and front to back (depth), and its slant.
## yaw turns the hand around it, which brings the wrist to the left when negative.
## kind is how: a fist unless it says cradle (from below), top (from above) or over (over the other hand),
## as Outfits.closed_hand explains. drop is how far the wrist sits below a fist.
## A hand with a part moves with it. pistol is for guns held out in front, not shouldered.
const HANDLING := {
	&"pistol": {hold = Vector3(0.15, -0.15, -0.42), pistol = true, kick = 0.03, climb = 0.1, flash = 0.16,
		cycle = {part = &"slide", move = Vector3(0, 0, 0.032), time = 0.11},
		reload = {kind = &"mag", part = &"mag", move = Vector3(0, -0.24, 0.06), times = 1, tilt = Vector3(0.25, 0.25, -0.35)},
		grip = {at = Vector3(0, -0.036, 0.034), slant = 0.3, width = 0.034, depth = 0.046},
		support = {at = Vector3(0, -0.052, 0.03), slant = 0.3, kind = &"over", width = 0.078, depth = 0.082},
		rack = {hand = &"left", at = Vector3(0, 0.045, 0.045), kind = &"top", width = 0.036, depth = 0.03, lock = 0.75},
		fetch = {at = Vector3(0, -0.1, 0.045), yaw = 0.24, slant = 0.36, width = 0.03, depth = 0.05}},
	&"carbine": {hold = Vector3(0.15, -0.17, -0.3), kick = 0.05, climb = 0.07, flash = 0.24,
		cycle = {part = &"lever", turn = Vector3(0.9, 0, 0), wait = 0.04, time = 0.2},
		reload = {kind = &"shells", part = &"shell", move = Vector3(0.05, -0.05, 0.07), times = 5, tilt = Vector3(0.2, 0.3, 0.45)},
		grip = {at = Vector3(0, 0.008, 0.06), slant = 0.5, drop = 1.1, width = 0.038, depth = 0.056, part = &"lever"},
		support = {at = Vector3(0, 0.04, -0.33), kind = &"cradle", width = 0.052, depth = 0.042},
		fetch = {at = Vector3(0.012, 0.027, -0.155), kind = &"cradle", width = 0.018, depth = 0.018}},
	&"shotgun": {hold = Vector3(0.15, -0.18, -0.3), kick = 0.09, climb = 0.12, flash = 0.36,
		cycle = {part = &"pump", move = Vector3(0, 0, 0.1), wait = 0.24, time = 0.36},
		reload = {kind = &"shells", part = &"shell", move = Vector3(0, -0.1, 0.03), times = 5, tilt = Vector3(0.3, 0.2, -0.6)},
		grip = {at = Vector3(0, -0.01, 0.06), slant = 0.5, drop = 0.95, width = 0.044, depth = 0.066},
		support = {at = Vector3(0, 0.03, -0.41), kind = &"cradle", width = 0.052, depth = 0.052, part = &"pump"},
		fetch = {at = Vector3(0, -0.002, -0.165), yaw = -0.4, kind = &"cradle", width = 0.024, depth = 0.024}},
	&"smg": {hold = Vector3(0.15, -0.17, -0.34), kick = 0.012, climb = 0.012, flash = 0.18,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.07), time = 0.07},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.04, -0.16, -0.1), turn = Vector3(-0.9, 0, 0), times = 1, tilt = Vector3(0.15, 0.2, -0.5)},
		grip = {at = Vector3(0, -0.042, 0.03), slant = 0.28, width = 0.03, depth = 0.05},
		support = {at = Vector3(0, -0.1, -0.126), slant = 0.0, yaw = -0.6, drop = 0.1, width = 0.026, depth = 0.05},
		rack = {hand = &"left", at = Vector3(0.026, 0.058, -0.1), kind = &"top", width = 0.024, depth = 0.05},
		fetch = {at = Vector3(0, -0.1, -0.126), slant = 0.0, yaw = -0.85, width = 0.026, depth = 0.05}},
	&"rifle": {hold = Vector3(0.15, -0.185, -0.32), kick = 0.018, climb = 0.016, flash = 0.22,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.05), time = 0.08},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.04, -0.15, -0.1), turn = Vector3(-0.9, 0, 0), times = 1, tilt = Vector3(0.2, 0.2, -0.45)},
		grip = {at = Vector3(0, -0.045, 0.038), slant = 0.35, width = 0.032, depth = 0.052},
		support = {at = Vector3(0, 0.055, -0.33), kind = &"cradle", width = 0.054, depth = 0.054},
		rack = {hand = &"left", at = Vector3(0, 0.074, 0.082), kind = &"top", width = 0.014, depth = 0.044, part = &"charger", move = Vector3(0, 0, 0.06)},
		fetch = {at = Vector3(0, -0.1, -0.135), yaw = -0.08, slant = -0.17, width = 0.026, depth = 0.056}},
	&"lmg": {hold = Vector3(0.17, -0.21, -0.28), kick = 0.02, climb = 0.012, flash = 0.3,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.06), time = 0.08},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.17, -0.12, -0.1), turn = Vector3(-0.6, 0, 0), times = 1, tilt = Vector3(0.12, 0.1, -0.35)},
		grip = {at = Vector3(0, -0.055, 0.035), slant = 0.28, width = 0.036, depth = 0.052},
		support = {at = Vector3(0, 0.04, -0.36), kind = &"cradle", width = 0.074, depth = 0.078},
		rack = {hand = &"right", at = Vector3(0.05, 0.035, -0.05), yaw = -0.38, kind = &"top", width = 0.024, depth = 0.04},
		fetch = {at = Vector3(-0.055, -0.112, -0.155), slant = 0.07, yaw = 0.2, kind = &"cradle", width = 0.156, depth = 0.104}},
	&"magnum": {hold = Vector3(0.15, -0.16, -0.4), pistol = true, kick = 0.1, climb = 0.38, flash = 0.34,
		cycle = {part = &"hammer", turn = Vector3(0.9, 0, 0), wait = 0.08, time = 0.22},
		spin = {part = &"cylinder", turn = Vector3(0, 0, TAU / 6)},
		reload = {kind = &"cylinder", part = &"rounds", move = Vector3(-0.02, 0.01, 0.075), times = 1, tilt = Vector3(0.7, 0.2, 0.3)},
		open = {part = &"cylinder", move = Vector3(-0.052, -0.012, 0)},
		grip = {at = Vector3(0, -0.05, 0.046), slant = 0.38, width = 0.038, depth = 0.05},
		support = {at = Vector3(0, -0.066, 0.042), slant = 0.38, kind = &"over", width = 0.082, depth = 0.086},
		swing = {at = Vector3(0, 0.036, -0.052), slant = 0.24, kind = &"cradle", width = 0.058, depth = 0.058},
		fetch = {at = Vector3(0, 0.036, -0.001), kind = &"cradle", width = 0.018, depth = 0.018}},
	&"scatter": {hold = Vector3(0.17, -0.19, -0.33), kick = 0.06, climb = 0.07, flash = 0.42,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.06), time = 0.14},
		spin = {part = &"mag", turn = Vector3(0, 0, TAU / 12)},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.1, -0.22, -0.06), turn = Vector3(-0.6, 0, 0), times = 1, tilt = Vector3(0.2, 0.2, -0.4)},
		grip = {at = Vector3(0, -0.055, 0.036), slant = 0.28, width = 0.036, depth = 0.052},
		support = {at = Vector3(0, -0.035, -0.34), slant = 0.08, yaw = -0.4, drop = 0.1, width = 0.034, depth = 0.034},
		rack = {hand = &"right", at = Vector3(0.042, 0.06, -0.15), yaw = -0.34, kind = &"top", width = 0.016, depth = 0.036},
		fetch = {at = Vector3(0, -0.045, -0.15), yaw = -0.05, kind = &"cradle", width = 0.156, depth = 0.156}},
	&"snub": {hold = Vector3(0.15, -0.15, -0.413), pistol = true, kick = 0.045, climb = 0.16, flash = 0.2,
		cycle = {part = &"hammer", turn = Vector3(0.9, 0, 0), wait = 0.05, time = 0.14},
		spin = {part = &"cylinder", turn = Vector3(0, 0, TAU / 5)},
		reload = {kind = &"cylinder", part = &"rounds", move = Vector3(-0.02, 0.01, 0.075), times = 1, tilt = Vector3(0.51, 0.31, 0.24)},
		open = {part = &"cylinder", move = Vector3(-0.048, -0.01, 0)},
		grip = {at = Vector3(0, -0.044, 0.042), slant = 0.38, width = 0.036, depth = 0.046},
		support = {at = Vector3(0, -0.06, 0.038), slant = 0.38, kind = &"over", width = 0.08, depth = 0.082},
		swing = {at = Vector3(0, 0.033, -0.045), slant = 0.05, kind = &"cradle", width = 0.054, depth = 0.054},
		fetch = {at = Vector3(0, 0.033, 0.002), yaw = -0.12, kind = &"cradle", width = 0.018, depth = 0.018}},
	&"varmint": {hold = Vector3(0.15, -0.18, -0.3), kick = 0.06, climb = 0.08, flash = 0.24,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.075), turn = Vector3(0, 0, 0.9), wait = 0.16, time = 0.46},
		reload = {kind = &"mag", part = &"mag", move = Vector3(0, -0.11, 0.03), times = 1, tilt = Vector3(0.3, 0.2, -0.5)},
		grip = {at = Vector3(0, -0.01, 0.06), slant = 0.5, drop = 0.95, width = 0.04, depth = 0.064},
		support = {at = Vector3(0, 0.03, -0.36), kind = &"cradle", width = 0.044, depth = 0.044},
		rack = {hand = &"right", at = Vector3(0.046, 0.04, 0.055), slant = -0.14, yaw = -0.28, kind = &"top", width = 0.024, depth = 0.024},
		fetch = {at = Vector3(0, -0.008, -0.14), yaw = -0.4, kind = &"cradle", width = 0.03, depth = 0.044}},
	&"coach": {hold = Vector3(0.15, -0.18, -0.32), kick = 0.08, climb = 0.13, flash = 0.36,
		cycle = {part = &"hammer", turn = Vector3(0.8, 0, 0), wait = 0.05, time = 0.18},
		reload = {kind = &"break", part = &"rounds", move = Vector3(0, 0.03, 0.09), times = 1, tilt = Vector3(0.25, 0.15, -0.2)},
		open = {part = &"barrels", turn = Vector3(-0.5, 0, 0)},
		grip = {at = Vector3(0, -0.01, 0.06), slant = 0.5, drop = 0.95, width = 0.04, depth = 0.064},
		support = {at = Vector3(0, 0.03, -0.26), kind = &"cradle", width = 0.054, depth = 0.054},
		swing = {at = Vector3(0, 0.03, -0.26), kind = &"cradle", width = 0.054, depth = 0.054},
		fetch = {at = Vector3(0, 0.05, -0.09), slant = -0.33, yaw = 0.24, kind = &"cradle", width = 0.022, depth = 0.05}},
	&"plinker": {hold = Vector3(0.15, -0.185, -0.32), kick = 0.012, climb = 0.02, flash = 0.13,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.035), time = 0.09},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.04, -0.15, -0.1), turn = Vector3(-0.9, 0, 0), times = 1, tilt = Vector3(0.2, 0.2, -0.45)},
		grip = {at = Vector3(0, -0.045, 0.038), slant = 0.35, width = 0.031, depth = 0.052},
		support = {at = Vector3(0, 0.035, -0.31), kind = &"cradle", width = 0.042, depth = 0.04},
		rack = {hand = &"left", at = Vector3(0.02, 0.059, -0.1), kind = &"top", width = 0.014, depth = 0.036},
		fetch = {at = Vector3(0, -0.1, -0.135), yaw = -0.09, slant = -0.2, width = 0.018, depth = 0.056}},
	&"stutter": {hold = Vector3(0.15, -0.15, -0.42), pistol = true, kick = 0.014, climb = 0.022, flash = 0.18,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.05), time = 0.07},
		reload = {kind = &"mag", part = &"mag", move = Vector3(0, -0.24, 0.06), times = 1, tilt = Vector3(0.25, 0.25, -0.35)},
		grip = {at = Vector3(0, -0.036, 0.034), slant = 0.3, width = 0.034, depth = 0.048},
		support = {at = Vector3(0, -0.052, 0.03), slant = 0.3, kind = &"over", width = 0.078, depth = 0.084},
		rack = {hand = &"left", at = Vector3(0, 0.08, -0.09), kind = &"top", width = 0.02, depth = 0.022},
		fetch = {at = Vector3(0, -0.12, 0.052), yaw = 0.15, slant = 0.44, width = 0.024, depth = 0.04}},
	&"soldier": {hold = Vector3(0.15, -0.18, -0.3), kick = 0.045, climb = 0.05, flash = 0.26,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.055), time = 0.12},
		reload = {kind = &"mag", part = &"mag", move = Vector3(0, -0.11, 0.03), times = 1, tilt = Vector3(0.3, 0.2, -0.5)},
		grip = {at = Vector3(0, -0.01, 0.06), slant = 0.5, drop = 0.95, width = 0.044, depth = 0.064},
		support = {at = Vector3(0, 0.036, -0.4), kind = &"cradle", width = 0.052, depth = 0.054},
		rack = {hand = &"left", at = Vector3(0.022, 0.066, -0.12), kind = &"top", width = 0.018, depth = 0.036},
		fetch = {at = Vector3(0, -0.008, -0.14), yaw = -0.4, kind = &"cradle", width = 0.03, depth = 0.044}},
	&"turnstile": {hold = Vector3(0.15, -0.18, -0.32), kick = 0.06, climb = 0.09, flash = 0.3,
		cycle = {part = &"hammer", turn = Vector3(0.8, 0, 0), wait = 0.06, time = 0.2},
		spin = {part = &"cylinder", turn = Vector3(0, 0, TAU / 6)},
		reload = {kind = &"cylinder", part = &"rounds", move = Vector3(-0.02, 0.01, 0.075), times = 1, tilt = Vector3(0.35, 0.2, 0.2)},
		open = {part = &"cylinder", move = Vector3(-0.072, -0.02, 0)},
		grip = {at = Vector3(0, -0.01, 0.06), slant = 0.5, drop = 0.95, width = 0.04, depth = 0.064},
		support = {at = Vector3(0, 0.044, -0.35), kind = &"cradle", width = 0.044, depth = 0.044},
		swing = {at = Vector3(0, 0.047, -0.134), kind = &"cradle", width = 0.078, depth = 0.078},
		fetch = {at = Vector3(0, 0.049, -0.068), slant = 0.11, kind = &"cradle", width = 0.018, depth = 0.018}},
	&"typewriter": {hold = Vector3(0.15, -0.18, -0.33), kick = 0.014, climb = 0.012, flash = 0.2,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.06), time = 0.075},
		spin = {part = &"mag", turn = Vector3(0, 0, TAU / 50)},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.1, -0.22, -0.06), turn = Vector3(-0.6, 0, 0), times = 1, tilt = Vector3(0.2, 0.2, -0.4)},
		grip = {at = Vector3(0, -0.045, 0.036), slant = 0.28, width = 0.034, depth = 0.052},
		support = {at = Vector3(0, -0.035, -0.34), slant = 0.0, yaw = -0.4, drop = 0.1, width = 0.034, depth = 0.04},
		rack = {hand = &"left", at = Vector3(0, 0.09, -0.13), yaw = -0.11, kind = &"top", width = 0.024, depth = 0.022},
		fetch = {at = Vector3(0, -0.055, -0.142), yaw = -0.05, kind = &"cradle", width = 0.156, depth = 0.156}},
	&"corkscrew": {hold = Vector3(0.15, -0.17, -0.34), kick = 0.012, climb = 0.011, flash = 0.18,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.06), time = 0.07},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.03, -0.14, -0.04), turn = Vector3(-0.25, 0, 0), times = 1, tilt = Vector3(0.2, 0.2, -0.35)},
		grip = {at = Vector3(0, -0.042, 0.03), slant = 0.28, width = 0.03, depth = 0.05},
		support = {at = Vector3(0, -0.002, -0.27), kind = &"cradle", width = 0.064, depth = 0.064},
		rack = {hand = &"left", at = Vector3(0.026, 0.067, -0.1), kind = &"top", width = 0.016, depth = 0.036},
		fetch = {at = Vector3(0, -0.002, -0.25), kind = &"cradle", width = 0.064, depth = 0.064}},
	&"bullpup": {hold = Vector3(0.15, -0.185, -0.382), kick = 0.016, climb = 0.014, flash = 0.22,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.05), time = 0.08},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.108, -0.16, -0.118), turn = Vector3(-0.53, 0, 0), times = 1, tilt = Vector3(0.57, 0.04, -0.07)},
		grip = {at = Vector3(0, -0.045, 0.038), slant = 0.35, width = 0.032, depth = 0.052},
		support = {at = Vector3(0, 0.034, -0.22), kind = &"cradle", width = 0.05, depth = 0.062},
		rack = {hand = &"left", at = Vector3(-0.034, 0.067, -0.09), kind = &"top", width = 0.014, depth = 0.024},
		fetch = {at = Vector3(0, -0.084, 0.16), slant = -0.12, yaw = -1.045, drop = 0.1, width = 0.028, depth = 0.054}},
	&"harvester": {hold = Vector3(0.15, -0.185, -0.32), kick = 0.024, climb = 0.02, flash = 0.25,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.06), time = 0.09},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.04, -0.15, -0.1), turn = Vector3(-0.9, 0, 0), times = 1, tilt = Vector3(0.2, 0.2, -0.45)},
		grip = {at = Vector3(0, -0.045, 0.038), slant = 0.35, width = 0.032, depth = 0.052},
		support = {at = Vector3(0, 0.036, -0.31), kind = &"cradle", width = 0.048, depth = 0.052},
		rack = {hand = &"left", at = Vector3(0.026, 0.056, -0.09), kind = &"top", width = 0.018, depth = 0.036},
		fetch = {at = Vector3(0, -0.1, -0.135), yaw = -0.06, slant = -0.18, width = 0.028, depth = 0.056}},
	&"winter": {hold = Vector3(0.15, -0.185, -0.32), kick = 0.05, climb = 0.045, flash = 0.14,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.055), time = 0.11},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.04, -0.15, -0.1), turn = Vector3(-0.9, 0, 0), times = 1, tilt = Vector3(0.2, 0.2, -0.45)},
		grip = {at = Vector3(0, -0.045, 0.038), slant = 0.35, width = 0.032, depth = 0.052},
		support = {at = Vector3(0, 0.05, -0.34), kind = &"cradle", width = 0.062, depth = 0.062},
		rack = {hand = &"right", at = Vector3(0.026, 0.055, -0.116), yaw = -0.29, kind = &"top", width = 0.014, depth = 0.03},
		fetch = {at = Vector3(0, -0.1, -0.135), yaw = -0.09, slant = -0.2, width = 0.028, depth = 0.056}},
	&"goodbye": {hold = Vector3(0.17, -0.2, -0.3), kick = 0.13, climb = 0.16, flash = 0.5,
		cycle = {part = &"bolt", move = Vector3(0, 0, 0.09), turn = Vector3(0, 0, 0.8), wait = 0.22, time = 0.55},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.04, -0.15, -0.1), turn = Vector3(-0.8, 0, 0), times = 1, tilt = Vector3(0.18, 0.15, -0.4)},
		grip = {at = Vector3(0, -0.055, 0.035), slant = 0.28, width = 0.036, depth = 0.052},
		support = {at = Vector3(0, 0.05, -0.34), kind = &"cradle", width = 0.064, depth = 0.064},
		rack = {hand = &"right", at = Vector3(0.066, 0.034, -0.05), yaw = -0.4, kind = &"top", width = 0.026, depth = 0.026},
		fetch = {at = Vector3(0, -0.09, -0.139), slant = 0.23, width = 0.038, depth = 0.09}},
	&"grinder": {hold = Vector3(0.17, -0.21, -0.32), kick = 0.016, climb = 0.01, flash = 0.34,
		cycle = {part = &"crank", turn = Vector3(-1.2, 0, 0), time = 0.075},
		spin = {part = &"barrels", turn = Vector3(0, 0, TAU / 6)},
		reload = {kind = &"mag", part = &"mag", move = Vector3(-0.17, -0.12, -0.1), turn = Vector3(-0.6, 0, 0), times = 1, tilt = Vector3(0.12, 0.1, -0.35)},
		grip = {at = Vector3(0, -0.055, 0.035), slant = 0.28, width = 0.036, depth = 0.052},
		support = {at = Vector3(0, -0.045, -0.34), slant = 0.08, yaw = -0.4, drop = 0.1, width = 0.034, depth = 0.034},
		fetch = {at = Vector3(-0.055, -0.112, -0.155), slant = 0.06, yaw = 0.2, kind = &"cradle", width = 0.156, depth = 0.104}},
	&"horsemen": {hold = Vector3(0.16, -0.19, -0.33), kick = 0.12, climb = 0.2, flash = 0.5,
		cycle = {part = &"hammer", turn = Vector3(0.8, 0, 0), wait = 0.06, time = 0.2},
		reload = {kind = &"break", part = &"rounds", move = Vector3(0, 0.03, 0.09), times = 1, tilt = Vector3(0.25, 0.15, -0.2)},
		open = {part = &"barrels", turn = Vector3(-0.5, 0, 0)},
		grip = {at = Vector3(0, -0.01, 0.06), slant = 0.5, drop = 0.95, width = 0.046, depth = 0.064},
		support = {at = Vector3(0, 0.032, -0.26), kind = &"cradle", width = 0.072, depth = 0.072},
		swing = {at = Vector3(0, 0.032, -0.26), kind = &"cradle", width = 0.072, depth = 0.072},
		fetch = {at = Vector3(0, 0.05, -0.09), slant = -0.3, yaw = 0.25, kind = &"cradle", width = 0.022, depth = 0.05}},
	&"goose": {hold = Vector3(0.15, -0.155, -0.4), pistol = true, kick = 0.075, climb = 0.28, flash = 0.32,
		cycle = {part = &"slide", move = Vector3(0, 0, 0.045), time = 0.14},
		reload = {kind = &"mag", part = &"mag", move = Vector3(0, -0.24, 0.06), times = 1, tilt = Vector3(0.25, 0.25, -0.35)},
		grip = {at = Vector3(0, -0.036, 0.034), slant = 0.3, width = 0.037, depth = 0.048},
		support = {at = Vector3(0, -0.052, 0.03), slant = 0.3, kind = &"over", width = 0.081, depth = 0.084},
		rack = {hand = &"left", at = Vector3(0, 0.062, 0.04), kind = &"top", width = 0.056, depth = 0.038, lock = 0.75},
		fetch = {at = Vector3(0, -0.105, 0.047), yaw = 0.12, slant = 0.38, width = 0.03, depth = 0.05}},
}


static func draw(id: StringName) -> GunShaper:
	var gun := GunShaper.new()
	match id:
		&"pistol":
			_pistol(gun)
		&"carbine":
			_carbine(gun)
		&"shotgun":
			_shotgun(gun)
		&"smg":
			_smg(gun)
		&"rifle":
			_rifle(gun)
		&"lmg":
			_lmg(gun)
		&"magnum":
			_magnum(gun)
		&"scatter":
			_scatter(gun)
		_:
			MoreGunDesigns.draw(id, gun)
	return gun


static func _p(forward: float, up: float) -> Vector2:
	return Vector2(forward, up)


static func _guard(gun: GunShaper, back: float, front: float, top: float, bottom: float, look: StringName) -> void:
	gun.strap(GunShaper.curve([_p(back, top), _p(back + 0.004, bottom), _p(front - 0.012, bottom), _p(front, top)], 2, false),
			0.0035, 0.012, look)
	var middle := (back + front) / 2
	gun.strap(GunShaper.curve([_p(middle, top), _p(middle + 0.007, (top + bottom) / 2), _p(middle + 0.001, bottom + 0.008)], 2, false),
			0.0045, 0.006, &"steel")


## A pistol grip slanting back from the trigger.
static func _grip(gun: GunShaper, front: float, top: float, length: float, slant: float, width: float, look: StringName) -> void:
	gun.plate(GunShaper.curve([_p(front, top), _p(front - 0.05, top), _p(front - 0.05 - slant * 0.85, top - length * 0.8),
			_p(front - 0.056 - slant, top - length), _p(front - 0.008 - slant, top - length - 0.006), _p(front - slant * 0.45, top - length * 0.45)], 2),
			width, look, 0.0, 0.009, true)


## Sidearm: a big old service automatic, blued, with walnut grips.
static func _pistol(gun: GunShaper) -> void:
	gun.plate([_p(-0.05, 0.03), _p(-0.042, 0.018), _p(-0.046, -0.02), _p(-0.066, -0.088), _p(-0.024, -0.098), _p(0.004, -0.02),
			_p(0.012, 0.006), _p(0.058, 0.008), _p(0.066, 0.014), _p(0.162, 0.014), _p(0.166, 0.03)], 0.022, &"blued")
	gun.strap(GunShaper.curve([_p(-0.034, 0.026), _p(-0.058, 0.026), _p(-0.066, 0.014)], 1, false), 0.007, 0.016, &"blued")
	gun.plate(GunShaper.curve([_p(-0.04, 0.0), _p(0.002, -0.004), _p(-0.028, -0.086), _p(-0.06, -0.078)], 1), 0.033, &"walnut", 0.0, 0.005, true)
	gun.pin(-0.021, -0.012, 0.0345, 0.003, &"brass")
	gun.pin(-0.042, -0.07, 0.0345, 0.003, &"brass")
	_guard(gun, 0.006, 0.062, 0.01, -0.022, &"blued")
	gun.barrel(0.0, 0.176, 0.045, 0.0085, 0.0057, &"steel")
	gun.rod(0.1, 0.17, 0.026, 0.006, &"steel")
	gun.block(-0.03, 0.0, 0.021, 0.026, 0.028, &"steel", 0.0)
	gun.part(&"slide")
	gun.plate([_p(-0.052, 0.028), _p(0.168, 0.028), _p(0.17, 0.05), _p(0.166, 0.062), _p(-0.046, 0.062), _p(-0.053, 0.054)], 0.026, &"blued", 0.0, 0.004)
	gun.block(0.035, 0.078, 0.046, 0.0628, 0.018, &"steel", 0.005)
	for i in 7:
		gun.block(-0.046 + i * 0.0055, -0.0435 + i * 0.0055, 0.032, 0.056, 0.0272, &"black", 0.0, 0.0003)
	gun.plate([_p(0.152, 0.06), _p(0.163, 0.06), _p(0.161, 0.068), _p(0.157, 0.068)], 0.003, &"blued", 0.0, 0.0005)
	for side: float in [-1.0, 1.0]:
		gun.block(-0.046, -0.036, 0.06, 0.068, 0.005, &"blued", side * 0.005, 0.0005)
	gun.plate(GunShaper.curve([_p(-0.05, 0.032), _p(-0.072, 0.056), _p(-0.064, 0.06), _p(-0.05, 0.05)], 1), 0.007, &"steel")
	gun.part(&"mag")
	gun.plate([_p(-0.036, 0.0), _p(-0.004, -0.004), _p(-0.03, -0.096), _p(-0.062, -0.088)], 0.014, &"steel")
	gun.plate([_p(-0.069, -0.088), _p(-0.022, -0.098), _p(-0.024, -0.105), _p(-0.071, -0.095)], 0.024, &"black")


## Farm Carbine: a brass-framed lever-action with an eight-sided barrel.
static func _carbine(gun: GunShaper) -> void:
	gun.plate(GunShaper.curve([_p(0.03, 0.052), _p(-0.05, 0.034), _p(-0.13, 0.036), _p(-0.36, 0.022), _p(-0.36, 0.022), _p(-0.365, -0.1), _p(-0.365, -0.1), _p(-0.2, -0.056),
			_p(-0.06, -0.012), _p(0.03, 0.0)], 2), 0.036, &"walnut", 0.0, 0.015, true)
	gun.plate([_p(-0.352, 0.026), _p(-0.366, 0.018), _p(-0.37, -0.09), _p(-0.352, -0.102)], 0.036, &"brass", 0.0, 0.006)
	gun.plate([_p(0.01, 0.0), _p(0.0, 0.03), _p(0.022, 0.062), _p(0.06, 0.078), _p(0.205, 0.078), _p(0.212, 0.07), _p(0.212, 0.004), _p(0.2, 0.0)],
			0.032, &"brass", 0.0, 0.003)
	for spot: Vector2 in [_p(0.045, 0.012), _p(0.1, 0.01), _p(0.18, 0.03), _p(0.04, 0.05)]:
		gun.pin(spot.x, spot.y, 0.034, 0.0032, &"blued")
	gun.block(0.1, 0.16, 0.052, 0.07, 0.0335, &"blued", 0.0, 0.0008)
	gun.plate(GunShaper.curve([_p(0.13, 0.018), _p(0.165, 0.018), _p(0.165, 0.036), _p(0.13, 0.036)], 1), 0.0332, &"blued", 0.0, 0.0005)
	gun.barrel(0.21, 0.72, 0.06, 0.0115, 0.005, &"blued", 8)
	gun.rod(0.21, 0.67, 0.036, 0.0095, &"blued")
	gun.plate(GunShaper.curve([_p(0.21, 0.066), _p(0.21, 0.02), _p(0.3, 0.014), _p(0.44, 0.022), _p(0.45, 0.06)], 1), 0.038, &"walnut", 0.0, 0.012, true)
	for band: float in [0.45, 0.64]:
		gun.block(band - 0.006, band + 0.006, 0.023, 0.073, 0.028, &"brass", 0.0, 0.004)
	gun.plate([_p(0.675, 0.07), _p(0.706, 0.07), _p(0.698, 0.09), _p(0.692, 0.09)], 0.004, &"brass", 0.0, 0.0006)
	for side: float in [-1.0, 1.0]:
		gun.plate([_p(0.235, 0.07), _p(0.3, 0.07), _p(0.24, 0.088), _p(0.235, 0.088)], 0.003, &"blued", side * 0.005, 0.0005)
	gun.plate(GunShaper.curve([_p(0.012, 0.045), _p(-0.012, 0.078), _p(-0.004, 0.084), _p(0.024, 0.062)], 1), 0.009, &"blued")
	gun.strap(GunShaper.curve([_p(0.03, 0.002), _p(0.036, -0.01), _p(0.028, -0.024)], 2, false), 0.004, 0.006, &"blued")
	gun.part(&"lever", GunShaper.at(0.11, 0.0))
	gun.strap(GunShaper.curve([_p(0.12, 0.0), _p(0.055, -0.003), _p(0.045, -0.032), _p(0.0, -0.034), _p(-0.012, -0.075), _p(-0.095, -0.092),
			_p(-0.115, -0.055), _p(-0.075, -0.03), _p(-0.02, -0.024), _p(0.004, -0.036)], 2, false), 0.006, 0.012, &"brass")
	_shell(gun, GunShaper.at(0.12, 0.027, 0.012), 0.0055, 0.045, &"brass")


## The round being pushed in. It only shows during a reload.
static func _shell(gun: GunShaper, at: Vector3, radius: float, length: float, look: StringName) -> void:
	gun.part(&"shell")
	gun.bar(at, at + Vector3.FORWARD * length, radius, look)
	gun.bar(at + Vector3.BACK * 0.002, at + Vector3.FORWARD * 0.012, radius * 1.08, &"brass")


## What goes into a revolver, on a loader with a knob to hold it by, and what falls out.
## They only show during a reload. back and up are where its cylinder starts.
static func rounds(gun: GunShaper, count: int, back: float, up: float, ring: float, radius: float) -> void:
	for part: StringName in [&"rounds", &"spent"]:
		gun.part(part)
		for i in count:
			var turn := TAU * i / count
			var at := GunShaper.at(back, up) + Vector3(cos(turn), sin(turn), 0) * ring
			gun.bar(at, at + Vector3.FORWARD * 0.032, radius, &"brass")
			if part == &"rounds":
				gun.bar(at + Vector3.FORWARD * 0.03, at + Vector3.FORWARD * 0.042, radius * 0.8, &"steel")
	gun.part(&"rounds")
	gun.turned([[back - 0.032, 0.0], [back - 0.032, 0.009], [back - 0.012, 0.0075], [back - 0.008, ring + radius], [back - 0.001, ring + radius], [back - 0.001, 0.0]], up, &"black")


## Shells for a gun that breaks open, given as where each barrel is: right and up.
static func shells(gun: GunShaper, back: float, barrels: Array[Vector2], radius: float) -> void:
	gun.part(&"rounds")
	for barrel in barrels:
		var at := GunShaper.at(back, barrel.y, barrel.x)
		gun.bar(at, at + Vector3.FORWARD * 0.062, radius, &"shell")
		gun.bar(at + Vector3.BACK * 0.002, at + Vector3.FORWARD * 0.014, radius * 1.08, &"brass")


## Pump Shotgun: long, plain and grey, with a ribbed wooden pump.
static func _shotgun(gun: GunShaper) -> void:
	gun.plate(GunShaper.curve([_p(0.02, 0.056), _p(-0.04, 0.03), _p(-0.12, 0.034), _p(-0.34, 0.012), _p(-0.34, 0.012), _p(-0.345, -0.108), _p(-0.345, -0.108), _p(-0.18, -0.062),
			_p(-0.085, -0.056), _p(-0.055, -0.05), _p(-0.03, -0.012), _p(0.02, 0.0)], 2), 0.042, &"oak", 0.0, 0.017, true)
	gun.plate([_p(-0.33, 0.012), _p(-0.36, 0.01), _p(-0.366, -0.108), _p(-0.336, -0.106)], 0.042, &"rubber", 0.0, 0.007, true)
	gun.plate(GunShaper.curve([_p(0.0, 0.004), _p(-0.005, 0.04), _p(0.03, 0.082), _p(0.225, 0.084), _p(0.232, 0.006), _p(0.2, 0.0)], 1), 0.04, &"parkerized", 0.0, 0.007, true)
	gun.block(0.1, 0.175, 0.046, 0.074, 0.0385, &"steel", 0.0012, 0.001)
	gun.pin(0.055, 0.016, 0.042, 0.003, &"steel")
	gun.pin(0.135, 0.016, 0.042, 0.003, &"steel")
	_guard(gun, 0.012, 0.086, 0.004, -0.032, &"parkerized")
	gun.barrel(0.22, 0.8, 0.062, 0.0125, 0.0092, &"parkerized")
	gun.rod(0.22, 0.6, 0.03, 0.0125, &"parkerized")
	gun.turned([[0.59, 0.0], [0.59, 0.015], [0.615, 0.015], [0.625, 0.01], [0.625, 0.0]], 0.03, &"steel")
	gun.block(0.565, 0.58, 0.02, 0.078, 0.022, &"parkerized", 0.0, 0.005)
	gun.block(0.23, 0.79, 0.08, 0.0835, 0.007, &"parkerized", 0.0, 0.0006)
	for i in 11:
		gun.block(0.245 + i * 0.053, 0.255 + i * 0.053, 0.072, 0.081, 0.006, &"parkerized", 0.0, 0.0004)
	gun.bar(GunShaper.at(0.785, 0.082), GunShaper.at(0.785, 0.09), 0.003, &"brass")
	gun.part(&"pump")
	var ridges := [[0.36, 0.0], [0.36, 0.02], [0.368, 0.025]]
	for i in 9:
		ridges.append_array([[0.374 + i * 0.016, 0.0255], [0.3775 + i * 0.016, 0.0215], [0.3825 + i * 0.016, 0.0215], [0.386 + i * 0.016, 0.0255]])
	ridges.append_array([[0.528, 0.025], [0.536, 0.019], [0.536, 0.0]])
	gun.turned(ridges, 0.03, &"oak")
	gun.block(0.22, 0.37, 0.036, 0.046, 0.003, &"steel", 0.0165, 0.0005)
	gun.block(0.22, 0.37, 0.036, 0.046, 0.003, &"steel", -0.0165, 0.0005)
	_shell(gun, GunShaper.at(0.12, -0.002), 0.0105, 0.062, &"shell")


## Buzzgun: a cheap tube gun with a wire stock, striped like a wasp.
static func _smg(gun: GunShaper) -> void:
	gun.turned([[-0.105, 0.0], [-0.105, 0.017], [-0.1, 0.0225], [-0.085, 0.0225], [-0.083, 0.021], [0.19, 0.021], [0.192, 0.024], [0.21, 0.024], [0.212, 0.0]], 0.045, &"olive")
	gun.turned([[0.21, 0.0], [0.21, 0.018], [0.345, 0.018], [0.35, 0.013], [0.35, 0.0]], 0.045, &"olive")
	for ring in 5:
		for i in 8:
			var turn := TAU * (i + 0.5 * (ring % 2)) / 8
			var out := Vector3(cos(turn), sin(turn), 0)
			var middle := GunShaper.at(0.228 + ring * 0.025, 0.045)
			gun.bar(middle + out * 0.012, middle + out * 0.0183, 0.0055, &"bore", 10)
	gun.barrel(0.33, 0.395, 0.045, 0.0085, 0.0048, &"blued")
	gun.plate([_p(-0.06, 0.03), _p(-0.055, 0.012), _p(0.085, 0.012), _p(0.09, 0.03)], 0.026, &"olive")
	_grip(gun, 0.012, 0.016, 0.105, 0.03, 0.028, &"polymer")
	_guard(gun, 0.014, 0.08, 0.014, -0.022, &"olive")
	gun.block(0.1, 0.152, -0.03, 0.035, 0.032, &"olive", 0.0, 0.003)
	gun.block(0.096, 0.156, -0.036, -0.029, 0.037, &"olive", 0.0, 0.002)
	gun.block(0.0, 0.11, 0.054, 0.062, 0.006, &"bore", 0.0185, 0.0005)
	gun.block(0.105, 0.155, 0.042, 0.064, 0.01, &"bore", 0.0163, 0.0005)
	for side: float in [-1.0, 1.0]:
		var wire := [GunShaper.at(-0.05, 0.04, side * 0.023), GunShaper.at(-0.13, 0.035, side * 0.023), GunShaper.at(-0.32, 0.03, side * 0.02),
				GunShaper.at(-0.335, 0.02, side * 0.018), GunShaper.at(-0.335, -0.075, side * 0.014), GunShaper.at(-0.33, -0.085, 0)]
		gun.hose(wire, 0.0042, &"steel")
	gun.bar(GunShaper.at(-0.335, 0.012), GunShaper.at(-0.335, -0.04), 0.009, &"rubber")
	gun.block(-0.084, -0.074, 0.06, 0.084, 0.02, &"olive", 0.0, 0.002)
	gun.block(-0.0842, -0.0738, 0.076, 0.0845, 0.005, &"bore", 0.0, 0.0003)
	gun.plate([_p(0.195, 0.066), _p(0.208, 0.066), _p(0.206, 0.086), _p(0.2, 0.086)], 0.004, &"olive", 0.0, 0.0006)
	# The markings: a yellow band round the tube, and one each side of it in black.
	for band: Array in [[0.02, 0.034, &"black"], [0.034, 0.054, &"yellow"], [0.054, 0.068, &"black"]]:
		gun.turned([[band[0], 0.0], [band[0], 0.0218], [band[1], 0.0218], [band[1], 0.0]], 0.045, band[2])
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.1, 0.058, 0.014), GunShaper.at(0.1, 0.062, 0.042), 0.0045, &"steel")
	gun.bar(GunShaper.at(0.1, 0.0615, 0.038), GunShaper.at(0.1, 0.063, 0.05), 0.0075, &"steel")
	gun.part(&"mag")
	gun.block(0.105, 0.147, -0.215, 0.0, 0.022, &"black", 0.0, 0.002)
	for i in 4:
		var top := -0.05 - i * 0.042
		gun.plate([_p(0.104, top), _p(0.104, top - 0.021), _p(0.148, top - 0.012), _p(0.148, top + 0.009)], 0.0235, &"yellow", 0.0, 0.002)
	gun.block(0.1, 0.152, -0.222, -0.213, 0.027, &"steel", 0.0, 0.002)


## Patrol Rifle: black and tan, with a carry handle and a red dot.
static func _rifle(gun: GunShaper) -> void:
	gun.plate([_p(-0.07, 0.032), _p(-0.058, 0.004), _p(0.085, 0.004), _p(0.088, -0.028), _p(0.152, -0.02), _p(0.156, 0.032)], 0.027, &"polymer", 0.0, 0.003)
	gun.plate([_p(-0.07, 0.03), _p(0.165, 0.03), _p(0.165, 0.074), _p(0.15, 0.08), _p(-0.06, 0.08), _p(-0.07, 0.07)], 0.03, &"blued", 0.0, 0.004)
	gun.block(0.06, 0.125, 0.044, 0.064, 0.0315, &"bore", 0.0002, 0.0005)
	gun.plate([_p(0.045, 0.045), _p(0.058, 0.045), _p(0.058, 0.064), _p(0.05, 0.064)], 0.036, &"polymer")
	for spot: Vector2 in [_p(-0.05, 0.02), _p(0.145, 0.018), _p(0.03, 0.014), _p(0.055, 0.014)]:
		gun.pin(spot.x, spot.y, 0.0285, 0.003, &"steel")
	_grip(gun, 0.006, 0.01, 0.1, 0.036, 0.03, &"tan")
	_guard(gun, 0.008, 0.086, 0.006, -0.026, &"polymer")
	gun.rod(-0.24, -0.065, 0.055, 0.0145, &"blued")
	gun.plate([_p(-0.14, 0.072), _p(-0.15, 0.03), _p(-0.215, -0.012), _p(-0.235, -0.066), _p(-0.29, -0.07), _p(-0.29, 0.074)], 0.034, &"tan", 0.0, 0.007, true)
	gun.plate([_p(-0.286, 0.073), _p(-0.3, 0.07), _p(-0.3, -0.068), _p(-0.286, -0.07)], 0.032, &"rubber", 0.0, 0.004)
	gun.block(-0.225, -0.16, 0.0, 0.01, 0.0355, &"bore", 0.0, 0.002)
	# Eight-sided handguard with slots cut along it.
	gun.turned([[0.165, 0.0], [0.165, 0.03], [0.175, 0.0305], [0.44, 0.025], [0.445, 0.0]], 0.055, &"tan", 0.0, 8)
	for i in 6:
		var start := 0.19 + i * 0.041
		var reach := lerpf(0.0298, 0.0252, i / 5.0)
		for up: float in [0.0555]:
			gun.block(start, start + 0.026, up - 0.0035, up + 0.0035, reach * 1.86, &"bore", 0.0, 0.0005)
		gun.block(start, start + 0.026, 0.055 - reach * 0.93, 0.055 + reach * 0.93, 0.007, &"bore", 0.0, 0.0005)
	gun.barrel(0.44, 0.63, 0.055, 0.0085, 0.005, &"blued")
	gun.turned([[0.585, 0.0], [0.585, 0.0115], [0.594, 0.0115], [0.594, 0.009], [0.6, 0.009], [0.6, 0.0115], [0.627, 0.0115], [0.63, 0.0095], [0.63, 0.0045], [0.618, 0.0045]], 0.055, &"polymer")
	gun.plate([_p(0.45, 0.062), _p(0.5, 0.062), _p(0.484, 0.112), _p(0.474, 0.112)], 0.012, &"blued", 0.0, 0.002)
	gun.plate([_p(0.445, 0.042), _p(0.49, 0.042), _p(0.49, 0.066), _p(0.445, 0.066)], 0.022, &"blued", 0.0, 0.004)
	gun.rod(0.2, 0.46, 0.078, 0.004, &"steel")
	# Carry handle, and the dot sight on top of it.
	gun.strap([_p(-0.052, 0.076), _p(-0.05, 0.116), _p(-0.02, 0.122), _p(0.095, 0.122), _p(0.118, 0.112), _p(0.138, 0.078)], 0.011, 0.018, &"blued")
	gun.block(0.0, 0.062, 0.127, 0.137, 0.026, &"polymer", 0.0, 0.002)
	gun.turned([[-0.004, 0.012], [-0.004, 0.0165], [0.066, 0.0165], [0.066, 0.012], [-0.004, 0.012]], 0.152, &"polymer")
	gun.turned([[0.03, 0.0012], [0.029, 0.0]], 0.152, &"dot")
	gun.turned([[0.031, 0.0], [0.03, 0.0012]], 0.152, &"dot")
	gun.bar(GunShaper.at(0.03, 0.166), GunShaper.at(0.03, 0.174), 0.007, &"polymer")
	gun.part(&"charger")
	gun.block(-0.082, -0.05, 0.07, 0.078, 0.012, &"steel", 0.0, 0.001)
	gun.block(-0.088, -0.076, 0.069, 0.079, 0.042, &"steel", 0.0, 0.002)
	gun.part(&"bolt")
	gun.block(0.066, 0.12, 0.048, 0.06, 0.02, &"steel", 0.006, 0.001)
	gun.part(&"mag")
	gun.plate([_p(0.096, 0.0), _p(0.146, 0.0), _p(0.152, -0.07), _p(0.168, -0.13), _p(0.19, -0.18), _p(0.142, -0.198), _p(0.118, -0.145), _p(0.102, -0.075)], 0.022, &"tan", 0.0, 0.002)
	for i in 3:
		var y := -0.075 - i * 0.032
		gun.strap([_p(0.108 + i * 0.009, y - 0.004), _p(0.152 + i * 0.011, y + 0.012)], 0.005, 0.0245, &"tan")
	gun.plate([_p(0.192, -0.176), _p(0.196, -0.186), _p(0.14, -0.208), _p(0.137, -0.196)], 0.027, &"polymer", 0.0, 0.002)


## Rust Hose: a rotten farmyard machine gun, fed from a jerrycan by the belt.
static func _lmg(gun: GunShaper) -> void:
	gun.plate([_p(-0.14, -0.005), _p(0.23, -0.02), _p(0.25, 0.0), _p(0.25, 0.085), _p(-0.1, 0.09), _p(-0.14, 0.07)], 0.058, &"rust", 0.0, 0.004)
	gun.plate([_p(-0.09, 0.086), _p(0.2, 0.082), _p(0.19, 0.103), _p(-0.07, 0.106)], 0.05, &"rust", 0.0, 0.004)
	for spot: Vector2 in [_p(-0.12, 0.01), _p(-0.12, 0.06), _p(-0.02, 0.06), _p(0.08, 0.06), _p(0.08, 0.004), _p(0.225, 0.06), _p(0.225, 0.0)]:
		gun.pin(spot.x, spot.y, 0.064, 0.0055, &"steel")
	_grip(gun, 0.006, 0.0, 0.105, 0.03, 0.034, &"plank")
	_guard(gun, 0.008, 0.09, -0.008, -0.045, &"rust")
	# A stock sawn from a plank and held on with straps.
	gun.plate([_p(-0.13, 0.066), _p(-0.36, 0.062), _p(-0.365, -0.07), _p(-0.3, -0.066), _p(-0.13, 0.004)], 0.038, &"plank", 0.0, 0.003)
	gun.plate([_p(-0.175, 0.068), _p(-0.193, 0.068), _p(-0.193, -0.021), _p(-0.175, -0.015)], 0.043, &"steel", 0.0, 0.002)
	gun.plate([_p(-0.315, 0.066), _p(-0.333, 0.066), _p(-0.333, -0.073), _p(-0.315, -0.073)], 0.043, &"steel", 0.0, 0.002)
	gun.block(-0.373, -0.363, -0.074, 0.066, 0.042, &"rubber", 0.0, 0.003)
	# Cooling fins, then a bare barrel and a wide flared mouth.
	var fins := [[0.25, 0.0], [0.25, 0.021]]
	for i in 11:
		fins.append_array([[0.26 + i * 0.022, 0.021], [0.262 + i * 0.022, 0.034], [0.27 + i * 0.022, 0.034], [0.272 + i * 0.022, 0.021]])
	fins.append_array([[0.52, 0.021], [0.52, 0.0]])
	gun.turned(fins, 0.05, &"rust")
	gun.barrel(0.51, 0.7, 0.05, 0.0135, 0.007, &"steel")
	gun.turned([[0.665, 0.0], [0.665, 0.016], [0.685, 0.017], [0.74, 0.031], [0.744, 0.031], [0.744, 0.027], [0.69, 0.009]], 0.05, &"rust")
	gun.muzzle = GunShaper.at(0.744, 0.05)
	gun.block(0.53, 0.56, 0.03, 0.072, 0.036, &"rust", 0.0, 0.004)
	gun.plate([_p(0.536, 0.07), _p(0.554, 0.07), _p(0.549, 0.118), _p(0.541, 0.118)], 0.005, &"steel", 0.0, 0.001)
	# The hose itself, clamped to the barrel and back into the receiver.
	var bend := []
	for i in 13:
		var t := i / 12.0
		bend.append(GunShaper.at(lerpf(0.545, 0.17, t), 0.045 - sin(t * PI) * 0.055 + 0.01 * t, 0.018 + sin(t * PI) * 0.034 + 0.01 * t))
	gun.hose(bend, 0.0105, &"rubber")
	for clamp: int in [1, 6, 11]:
		gun.bar(bend[clamp], bend[clamp].lerp(bend[clamp + 1], 0.35), 0.0135, &"steel")
	# Carry handle, and a folded bipod.
	for post: float in [0.12, 0.205]:
		gun.bar(GunShaper.at(post, 0.1), GunShaper.at(post + 0.012, 0.148), 0.005, &"steel")
	gun.rod(0.115, 0.235, 0.152, 0.0125, &"plank")
	for side: float in [-1.0, 1.0]:
		gun.bar(GunShaper.at(0.54, 0.03, side * 0.014), GunShaper.at(0.31, 0.0, side * 0.03), 0.0055, &"steel")
		gun.bar(GunShaper.at(0.325, 0.002, side * 0.029), GunShaper.at(0.3, -0.001, side * 0.031), 0.009, &"rubber")
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.05, 0.035, 0.026), GunShaper.at(0.05, 0.035, 0.056), 0.006, &"steel")
	gun.bar(GunShaper.at(0.05, 0.035, 0.05), GunShaper.at(0.05, 0.035, 0.068), 0.01, &"steel")
	gun.part(&"mag")
	gun.plate([_p(0.085, -0.178), _p(0.097, -0.19), _p(0.213, -0.19), _p(0.225, -0.178), _p(0.225, -0.047), _p(0.213, -0.035), _p(0.097, -0.035), _p(0.085, -0.047)], 0.1, &"olive", -0.055, 0.008, true)
	for i in 2:
		gun.strap([_p(0.103, -0.165 + i * 0.112), _p(0.207, -0.053 - i * 0.112)], 0.008, 0.104, &"olive", -0.055)
	gun.strap(GunShaper.curve([_p(0.105, -0.036), _p(0.11, -0.018), _p(0.15, -0.018), _p(0.155, -0.036)], 1, false), 0.006, 0.012, &"steel", -0.092)
	# The belt climbs out of the can and into the receiver's left side.
	for i in 8:
		var t := i / 7.0
		var height := lerpf(-0.04, 0.06, t)
		var out := -0.065 - sin(t * PI * 0.9) * 0.014 + t * 0.022
		gun.rod(0.115, 0.178, height, 0.0058, &"brass", out, 8)
		gun.turned([[0.178, 0.0055], [0.198, 0.001], [0.198, 0.0]], height, &"steel", out, 8)


## Judge's Gavel: a huge nickel revolver with a gavel's head around its barrel.
static func _magnum(gun: GunShaper) -> void:
	gun.plate(GunShaper.curve([_p(-0.004, 0.028), _p(-0.044, 0.022), _p(-0.044, -0.004), _p(-0.062, -0.05), _p(-0.088, -0.108), _p(-0.034, -0.124),
			_p(-0.02, -0.07), _p(-0.004, -0.03), _p(0.006, 0.0)], 2), 0.036, &"rosewood", 0.0, 0.013, true)
	gun.pin(-0.043, -0.055, 0.0375, 0.006, &"gold")
	# The frame goes round the cylinder, so it is two thin plates and a back.
	gun.plate([_p(-0.046, 0.024), _p(-0.03, 0.058), _p(0.022, 0.076), _p(0.022, -0.004), _p(0.0, -0.012), _p(-0.03, 0.004)], 0.027, &"nickel", 0.0, 0.004)
	gun.block(0.018, 0.1, 0.066, 0.078, 0.021, &"nickel", 0.0, 0.003)
	gun.block(0.018, 0.1, -0.008, 0.004, 0.021, &"nickel", 0.0, 0.003)
	gun.plate([_p(0.084, -0.008), _p(0.106, 0.004), _p(0.112, 0.02), _p(0.112, 0.07), _p(0.104, 0.078), _p(0.084, 0.078)], 0.027, &"nickel", 0.0, 0.004)
	_guard(gun, 0.002, 0.07, -0.004, -0.036, &"nickel")
	gun.barrel(0.1, 0.33, 0.057, 0.0125, 0.0068, &"nickel")
	gun.plate([_p(0.108, 0.02), _p(0.2, 0.024), _p(0.2, 0.05), _p(0.108, 0.05)], 0.018, &"nickel", 0.0, 0.005, true)
	gun.plate([_p(0.1, 0.066), _p(0.322, 0.064), _p(0.322, 0.074), _p(0.1, 0.078)], 0.009, &"nickel", 0.0, 0.001)
	gun.turned([[0.198, 0.0], [0.198, 0.024], [0.202, 0.029], [0.21, 0.029], [0.214, 0.025], [0.218, 0.0265], [0.274, 0.0265], [0.278, 0.025], [0.282, 0.029],
			[0.29, 0.029], [0.294, 0.024], [0.294, 0.0]], 0.055, &"rosewood", 0.0, 24)
	for band: float in [0.2125, 0.2755]:
		gun.turned([[band, 0.0], [band, 0.0282], [band + 0.004, 0.0282], [band + 0.004, 0.0]], 0.055, &"gold", 0.0, 24)
	gun.plate([_p(0.302, 0.072), _p(0.324, 0.072), _p(0.32, 0.09), _p(0.314, 0.09)], 0.004, &"gold", 0.0, 0.0006)
	gun.block(-0.022, -0.012, 0.062, 0.076, 0.016, &"nickel", 0.0, 0.001)
	gun.part(&"hammer", GunShaper.at(-0.024, 0.036))
	gun.plate(GunShaper.curve([_p(-0.018, 0.034), _p(-0.032, 0.034), _p(-0.05, 0.068), _p(-0.066, 0.076), _p(-0.062, 0.082), _p(-0.034, 0.07)], 1), 0.009, &"gold")
	gun.part(&"cylinder", GunShaper.at(0.052, 0.036))
	gun.turned([[0.023, 0.0], [0.023, 0.026], [0.026, 0.0285], [0.074, 0.0285], [0.083, 0.024], [0.083, 0.0]], 0.036, &"nickel", 0.0, 24)
	for i in 6:
		var turn := TAU * i / 6
		var side := Vector3(cos(turn), sin(turn), 0)
		var between := Vector3(cos(turn + TAU / 12), sin(turn + TAU / 12), 0)
		var middle := GunShaper.at(0.0, 0.036)
		gun.bar(middle + side * 0.0172 + Vector3.FORWARD * 0.0226, middle + side * 0.0172 + Vector3.FORWARD * 0.03, 0.0068, &"brass")
		gun.bar(middle + side * 0.0172 + Vector3.FORWARD * 0.07, middle + side * 0.0172 + Vector3.FORWARD * 0.0834, 0.006, &"bore")
		gun.bar(middle + between * 0.0262 + Vector3.FORWARD * 0.046, middle + between * 0.0262 + Vector3.FORWARD * 0.0825, 0.0045, &"steel")
	rounds(gun, 6, 0.023, 0.036, 0.0172, 0.006)


## Barn Sweeper: a squat drum shotgun, painted like a barn door.
static func _scatter(gun: GunShaper) -> void:
	gun.plate([_p(-0.13, 0.004), _p(0.21, 0.0), _p(0.23, 0.02), _p(0.23, 0.092), _p(-0.11, 0.096), _p(-0.13, 0.08)], 0.056, &"red", 0.0, 0.004)
	# Cream trim with a cross brace on both sides, like a barn door.
	for bar: Array in [[_p(-0.118, 0.014), _p(0.045, 0.014)], [_p(-0.118, 0.084), _p(0.045, 0.084)], [_p(-0.114, 0.014), _p(-0.114, 0.084)],
			[_p(0.041, 0.014), _p(0.041, 0.084)], [_p(-0.114, 0.014), _p(0.041, 0.084)], [_p(-0.114, 0.084), _p(0.041, 0.014)]]:
		gun.strap(bar, 0.0085, 0.0595, &"cream")
	_grip(gun, 0.004, 0.004, 0.11, 0.032, 0.034, &"oak")
	_guard(gun, 0.006, 0.075, 0.002, -0.036, &"blued")
	# A folding stock, a bent flat bar.
	gun.strap(GunShaper.curve([_p(-0.12, 0.05), _p(-0.31, 0.05), _p(-0.325, 0.04), _p(-0.325, -0.08)], 1, false), 0.014, 0.022, &"blued")
	gun.plate(GunShaper.curve([_p(-0.318, 0.07), _p(-0.345, 0.07), _p(-0.345, -0.09), _p(-0.318, -0.09)], 1), 0.044, &"rubber", 0.0, 0.006, true)
	gun.barrel(0.22, 0.5, 0.062, 0.0175, 0.0125, &"blued")
	gun.turned([[0.465, 0.0], [0.465, 0.0205], [0.47, 0.0225], [0.51, 0.0265], [0.515, 0.0265], [0.515, 0.0205], [0.49, 0.013]], 0.062, &"blued")
	gun.muzzle = GunShaper.at(0.515, 0.062)
	# A curved shield over the barrel, with slots.
	gun.turned([[0.235, 0.0], [0.235, 0.026], [0.44, 0.026], [0.443, 0.024], [0.443, 0.0]], 0.064, &"red")
	for i in 5:
		gun.block(0.255 + i * 0.037, 0.278 + i * 0.037, 0.066, 0.075, 0.0528, &"bore", 0.0, 0.0005)
	gun.plate([_p(0.475, 0.082), _p(0.495, 0.084), _p(0.491, 0.106), _p(0.483, 0.106)], 0.005, &"cream", 0.0, 0.0008)
	gun.block(-0.1, -0.085, 0.09, 0.11, 0.024, &"blued", 0.0, 0.002)
	gun.block(-0.1005, -0.0845, 0.101, 0.1105, 0.007, &"bore", 0.0, 0.0003)
	# A broom handle to hold it down with.
	gun.block(0.32, 0.37, 0.024, 0.042, 0.03, &"blued", 0.0, 0.003)
	gun.bar(GunShaper.at(0.345, 0.028), GunShaper.at(0.335, -0.09), 0.0165, &"oak", 16)
	gun.bar(GunShaper.at(0.3355, -0.084), GunShaper.at(0.334, -0.1), 0.019, &"red", 16)
	gun.part(&"bolt")
	gun.bar(GunShaper.at(0.15, 0.06, 0.024), GunShaper.at(0.15, 0.06, 0.058), 0.0065, &"steel")
	gun.part(&"mag", GunShaper.at(0.15, -0.045))
	gun.turned([[0.085, 0.0], [0.085, 0.072], [0.09, 0.077], [0.21, 0.077], [0.215, 0.072], [0.215, 0.0]], -0.045, &"red", 0.0, 24)
	for band: float in [0.1, 0.192]:
		gun.turned([[band, 0.0], [band, 0.0785], [band + 0.009, 0.0785], [band + 0.009, 0.0]], -0.045, &"cream", 0.0, 24)
	for i in 12:
		var turn := TAU * i / 12
		var out := Vector3(cos(turn), sin(turn), 0)
		var middle := GunShaper.at(0.0, -0.045)
		gun.bar(middle + out * 0.058 + Vector3.FORWARD * 0.0815, middle + out * 0.058 + Vector3.FORWARD * 0.1, 0.011, &"brass")
		gun.bar(middle + out * 0.058 + Vector3.FORWARD * 0.2, middle + out * 0.058 + Vector3.FORWARD * 0.2155, 0.0105, &"bore")
	gun.rod(0.075, 0.226, -0.045, 0.014, &"blued")
