extends Node

func hit_stop(duration := 0.06, slow := 0.05):
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = slow
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
