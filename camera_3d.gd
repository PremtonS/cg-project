extends Camera3D

@export var offset := Vector3(0, 2.5, 10)
@export var smooth := 6.0

var target: Node3D
var shake_strength := 0.0

func _process(delta):
	if target == null:
		target = get_tree().get_first_node_in_group("player")
		if target == null:
			return
	var goal := Vector3(target.global_position.x + offset.x, offset.y, offset.z)
	global_position = global_position.lerp(goal, 1.0 - exp(-smooth * delta))
	h_offset = randf_range(-1.0, 1.0) * shake_strength
	v_offset = randf_range(-1.0, 1.0) * shake_strength

func shake(strength := 0.15, duration := 0.12):
	shake_strength = strength
	var tw := create_tween()
	tw.tween_property(self, "shake_strength", 0.0, duration)
