extends "res://tests/chase.gd"


func test_zombies_reach_every_room_of_every_station() -> void:
	for plot in StationPlan.PLOTS:
		await _chase(plot)
