class_name Shop
extends RefCounted
## Everything points can buy, and what the stations on the map look like.

const START_WEAPON := &"pistol"
const BOX_COST := 950
const AMMO_COST := 750

## price 0 means it is not sold on a wall. spread is in radians. shot is the gun whose
## recording it borrows, played at pitch, for guns with no shot_ sound of their own.
## pierce is how many zombies one bullet can go through, for high calibers. Only guns that
## fire a single bullet at a time can have it.
const WEAPONS := {
	&"pistol": {title = "Sidearm", price = 0, damage = 35.0, pellets = 1, mag = 10, reserve = 60, interval = 0.16, reload = 1.3, auto = false, spread = 0.006},
	&"carbine": {title = "Farm Carbine", price = 500, damage = 85.0, pellets = 1, mag = 12, reserve = 84, interval = 0.26, reload = 1.8, auto = false, spread = 0.003},
	&"shotgun": {title = "Pump Shotgun", price = 900, damage = 38.0, pellets = 8, mag = 6, reserve = 42, interval = 0.8, reload = 2.4, auto = false, spread = 0.07},
	&"smg": {title = "Buzzgun", price = 1200, damage = 42.0, pellets = 1, mag = 32, reserve = 192, interval = 0.075, reload = 1.8, auto = true, spread = 0.02},
	&"rifle": {title = "Patrol Rifle", price = 1600, damage = 75.0, pellets = 1, mag = 30, reserve = 210, interval = 0.1, reload = 2.1, auto = true, spread = 0.01},
	&"lmg": {title = "Rust Hose", price = 0, damage = 95.0, pellets = 1, mag = 100, reserve = 400, interval = 0.09, reload = 4.5, auto = true, spread = 0.022, pierce = 2},
	&"magnum": {title = "Judge's Gavel", price = 0, damage = 650.0, pellets = 1, mag = 6, reserve = 60, interval = 0.4, reload = 2.4, auto = false, spread = 0.002, pierce = 3},
	&"scatter": {title = "Barn Sweeper", price = 0, damage = 90.0, pellets = 10, mag = 12, reserve = 96, interval = 0.3, reload = 2.8, auto = true, spread = 0.09},
	&"snub": {title = "Nightstand", price = 400, damage = 95.0, pellets = 1, mag = 5, reserve = 60, interval = 0.24, reload = 1.9, auto = false, spread = 0.012, shot = &"pistol", pitch = 0.84},
	&"varmint": {title = "Varmint Rifle", price = 500, damage = 170.0, pellets = 1, mag = 5, reserve = 60, interval = 0.7, reload = 1.9, auto = false, spread = 0.001, shot = &"carbine", pitch = 0.9},
	&"coach": {title = "Coach Gun", price = 500, damage = 34.0, pellets = 8, mag = 2, reserve = 44, interval = 0.28, reload = 1.7, auto = false, spread = 0.075, shot = &"shotgun", pitch = 1.1},
	&"plinker": {title = "Plinker", price = 450, damage = 50.0, pellets = 1, mag = 20, reserve = 140, interval = 0.16, reload = 1.5, auto = false, spread = 0.005, shot = &"pistol", pitch = 1.25},
	&"stutter": {title = "Stutterbox", price = 850, damage = 34.0, pellets = 1, mag = 24, reserve = 192, interval = 0.075, reload = 1.4, auto = true, spread = 0.028, shot = &"smg", pitch = 1.2},
	&"soldier": {title = "Old Soldier", price = 1000, damage = 125.0, pellets = 1, mag = 8, reserve = 88, interval = 0.25, reload = 1.6, auto = false, spread = 0.003, pierce = 2, shot = &"rifle", pitch = 0.84},
	&"turnstile": {title = "Turnstile", price = 950, damage = 145.0, pellets = 1, mag = 6, reserve = 72, interval = 0.34, reload = 2.3, auto = false, spread = 0.004, pierce = 2, shot = &"magnum", pitch = 1.16},
	&"typewriter": {title = "Typewriter", price = 1300, damage = 44.0, pellets = 1, mag = 50, reserve = 200, interval = 0.085, reload = 2.6, auto = true, spread = 0.022, shot = &"smg", pitch = 0.88},
	&"corkscrew": {title = "Corkscrew", price = 1150, damage = 38.0, pellets = 1, mag = 64, reserve = 192, interval = 0.075, reload = 2.4, auto = true, spread = 0.024, shot = &"smg", pitch = 1.1},
	&"bullpup": {title = "Backbencher", price = 1650, damage = 70.0, pellets = 1, mag = 30, reserve = 210, interval = 0.095, reload = 2.3, auto = true, spread = 0.011, shot = &"rifle", pitch = 1.1},
	&"harvester": {title = "Harvester", price = 1500, damage = 88.0, pellets = 1, mag = 30, reserve = 180, interval = 0.115, reload = 2.2, auto = true, spread = 0.016, shot = &"lmg", pitch = 1.07},
	&"winter": {title = "Long Winter", price = 1700, damage = 190.0, pellets = 1, mag = 20, reserve = 120, interval = 0.24, reload = 2.2, auto = false, spread = 0.002, pierce = 3, shot = &"rifle", pitch = 0.78},
	&"goodbye": {title = "Long Goodbye", price = 0, damage = 1400.0, pellets = 1, mag = 5, reserve = 45, interval = 0.9, reload = 3.0, auto = false, spread = 0.0005, pierce = 5, shot = &"magnum", pitch = 0.74},
	&"grinder": {title = "Meat Grinder", price = 0, damage = 72.0, pellets = 1, mag = 150, reserve = 450, interval = 0.075, reload = 5.0, auto = true, spread = 0.03, shot = &"lmg", pitch = 1.2},
	&"horsemen": {title = "Four Horsemen", price = 0, damage = 60.0, pellets = 12, mag = 4, reserve = 56, interval = 0.35, reload = 2.6, auto = false, spread = 0.085, shot = &"scatter", pitch = 0.8},
	&"goose": {title = "Golden Goose", price = 0, damage = 360.0, pellets = 1, mag = 8, reserve = 72, interval = 0.26, reload = 1.6, auto = false, spread = 0.006, pierce = 2, shot = &"magnum", pitch = 0.9},
}
## Every map sells one gun from each of these on its walls: start by the spawn, then
## near, middle and far as rooms get deeper. See MapGenerator._pick_guns.
const WALL_GUNS := {
	&"start": [&"carbine", &"snub", &"varmint", &"coach", &"plinker"],
	&"near": [&"shotgun", &"stutter", &"soldier", &"turnstile"],
	&"middle": [&"smg", &"typewriter", &"corkscrew"],
	&"far": [&"rifle", &"bullpup", &"harvester", &"winter"],
}
## Only ever found in the Lucky Coffin. Each map's coffin has COFFIN_RARE of them, along
## with the guns on that map's walls, apart from the one by the spawn.
const COFFIN_GUNS := [&"lmg", &"magnum", &"scatter", &"goodbye", &"grinder", &"horsemen", &"goose"]
const COFFIN_RARE := 3

const PERKS := {
	&"tough": {title = "Iron Broth", text = "Double health", price = 2500},
	&"quick": {title = "Fidget Fizz", text = "Reload, repair and revive twice as fast", price = 2000},
	&"swift": {title = "Hare Tonic", text = "Move faster", price = 1500},
}


## How many zombies one bullet of a gun can hit.
static func pierce(gun: StringName) -> int:
	return WEAPONS[gun].get("pierce", 1)


static func is_solid(kind: StringName) -> bool:
	return kind != &"weapon"


static func new_weapon(id: StringName) -> Dictionary:
	return {id = id, mag = WEAPONS[id].mag, reserve = WEAPONS[id].reserve}


static func shot_sound(id: StringName) -> StringName:
	return StringName("shot_%s" % WEAPONS[id].get("shot", id))


static func station_title(station: Dictionary) -> String:
	match station.kind:
		&"weapon":
			return WEAPONS[station.item].title
		&"perk":
			return PERKS[station.item].title
		&"ammo":
			return "Ammo Locker"
	return "Lucky Coffin"


static func station_price(station: Dictionary) -> int:
	match station.kind:
		&"weapon":
			return WEAPONS[station.item].price
		&"perk":
			return PERKS[station.item].price
		&"ammo":
			return AMMO_COST
	return BOX_COST
