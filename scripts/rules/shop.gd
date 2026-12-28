class_name Shop
extends RefCounted
## Everything points can buy, and what the stations on the map look like.

const START_WEAPON := &"pistol"
const BOX_COST := 950
const AMMO_COST := 750

## price 0 means it is not sold on a wall. spread is in radians.
const WEAPONS := {
	&"pistol": {title = "Sidearm", price = 0, damage = 35.0, pellets = 1, mag = 10, reserve = 60, interval = 0.16, reload = 1.3, auto = false, spread = 0.006},
	&"carbine": {title = "Farm Carbine", price = 500, damage = 85.0, pellets = 1, mag = 12, reserve = 84, interval = 0.26, reload = 1.8, auto = false, spread = 0.003},
	&"shotgun": {title = "Pump Shotgun", price = 900, damage = 38.0, pellets = 8, mag = 6, reserve = 42, interval = 0.8, reload = 2.4, auto = false, spread = 0.07},
	&"smg": {title = "Buzzgun", price = 1200, damage = 42.0, pellets = 1, mag = 32, reserve = 192, interval = 0.075, reload = 1.8, auto = true, spread = 0.02},
	&"rifle": {title = "Patrol Rifle", price = 1600, damage = 75.0, pellets = 1, mag = 30, reserve = 210, interval = 0.1, reload = 2.1, auto = true, spread = 0.01},
	&"lmg": {title = "Rust Hose", price = 0, damage = 95.0, pellets = 1, mag = 100, reserve = 400, interval = 0.09, reload = 4.5, auto = true, spread = 0.022},
	&"magnum": {title = "Judge's Gavel", price = 0, damage = 650.0, pellets = 1, mag = 6, reserve = 60, interval = 0.4, reload = 2.4, auto = false, spread = 0.002},
	&"scatter": {title = "Barn Sweeper", price = 0, damage = 90.0, pellets = 10, mag = 12, reserve = 96, interval = 0.3, reload = 2.8, auto = true, spread = 0.09},
}
const BOX_POOL: Array[StringName] = [&"shotgun", &"smg", &"rifle", &"lmg", &"magnum", &"scatter"]

const PERKS := {
	&"tough": {title = "Iron Broth", text = "Double health", price = 2500},
	&"quick": {title = "Fidget Fizz", text = "Reload, repair and revive twice as fast", price = 2000},
	&"swift": {title = "Hare Tonic", text = "Move faster", price = 1500},
}


static func is_solid(kind: StringName) -> bool:
	return kind != &"weapon"


static func new_weapon(id: StringName) -> Dictionary:
	return {id = id, mag = WEAPONS[id].mag, reserve = WEAPONS[id].reserve}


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
