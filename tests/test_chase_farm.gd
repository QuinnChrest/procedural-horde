extends "res://tests/chase.gd"


func test_zombies_reach_every_room_of_every_farm() -> void:
	for plot in FarmPlan.PLOTS:
		await _chase(plot)
