extends "res://tests/chase.gd"


func test_zombies_reach_every_room_of_every_hospital() -> void:
	for plot in HospitalPlan.PLOTS:
		await _chase(plot)
