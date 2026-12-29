class_name PlayerState
extends RefCounted
## One player's rules data, owned by the host.

enum Life { UP, DOWNED, OUT }

const BASE_HP := 100.0
const START_POINTS := 500

var name := "Survivor"
var life := Life.UP
var hp := BASE_HP
## Spendable balance.
var points := START_POINTS
## Every point ever earned, spent or not. This is the leaderboard score.
var earned := 0
var kills := 0
var headshots := 0
var downs := 0
var weapons: Array = [Shop.new_weapon(Shop.START_WEAPON)]
var slot := 0
var perks: Array = []
## Timed action in progress: {kind, id, progress, duration}, or empty.
var action := {}
## Seconds left before a downed player is out until the next round.
var bleed_out := 0.0

# Host only from here down; not sent to peers.
var cooldown := 0.0
var since_hurt := 0.0
var repair_points := 0
var position := Vector3.ZERO

# Every peer works these out for itself, from how players move.
var is_running := false
## How far the gun is put down to run: 0 is ready to shoot, 1 is all the way down.
var lowered := 0.0


func is_up() -> bool:
	return life == Life.UP


func max_hp() -> float:
	return BASE_HP * (2.0 if perks.has(&"tough") else 1.0)


func work_speed() -> float:
	return 2.0 if perks.has(&"quick") else 1.0


func move_speed() -> float:
	return 1.18 if perks.has(&"swift") else 1.0


func weapon() -> Dictionary:
	return weapons[slot]


func weapon_slot(id: StringName) -> int:
	for i in weapons.size():
		if weapons[i].id == id:
			return i
	return -1


func to_dict() -> Dictionary:
	return {life = life, hp = hp, points = points, earned = earned, kills = kills, headshots = headshots,
			downs = downs, weapons = weapons.duplicate(true), slot = slot, perks = perks.duplicate(),
			action = action.duplicate(), bleed_out = bleed_out}


func from_dict(data: Dictionary) -> void:
	for key: String in data:
		set(key, data[key])
