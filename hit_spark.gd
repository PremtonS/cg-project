extends GPUParticles3D
## One-shot burst of glowing sparks. Frees itself when done.

func _ready():
	one_shot = true
	explosiveness = 1.0          # every particle fires at the same moment
	amount = 16
	lifetime = 0.35

	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 4.0
	mat.initial_velocity_max = 8.0
	mat.gravity = Vector3(0, -12, 0)
	mat.damping_min = 2.0
	mat.damping_max = 4.0
	mat.scale_min = 0.6
	mat.scale_max = 1.0

	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var curve_tex := CurveTexture.new()
	curve_tex.curve = curve
	mat.scale_curve = curve_tex
	process_material = mat

	var quad := QuadMesh.new()
	quad.size = Vector2(0.15, 0.15)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.9, 0.4)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.75, 0.2)
	m.emission_energy_multiplier = 4.0
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	quad.material = m
	draw_pass_1 = quad
	emitting = true
	await get_tree().create_timer(lifetime + 0.3).timeout
	queue_free()
