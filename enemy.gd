extends CharacterBody3D

signal died

@export var speed := 3.0
@export var attack_range := 1.5
@export var windup := 0.4
@export var cooldown := 1.0
@export var damage := 1
@export var bar_height := 1.6
@export var bar_width := 1.2
@export var max_health := 3
@export var stun_time := 0.3
@export var knockback_pop := 2.0
@export var idle_anim := "mixamo_com"
@export var turn_speed := 12.0
@export var facing_offset := 0.0
@export var hit_knockback := 8.0

var knockback_vel := 0.0
var stun_timer := 0.0
var bar_root: Node3D
var bar_fill: MeshInstance3D
var fill_mesh: QuadMesh
var health := 3
var player: Node3D
var model: Node3D
var attacking := false
var attack_timer := 0.0
var cooldown_timer := 0.0
var meshes: Array = []
var anim: AnimationPlayer


func _ready():
	health = max_health
	add_to_group("enemies")
	player = get_tree().get_first_node_in_group("player")
	anim = find_child("AnimationPlayer", true, false)
	model = get_node_or_null("Model")
	if model == null and anim:
		model = anim.get_parent()
	if model:
		meshes = model.find_children("*", "MeshInstance3D", true, false)
	else:
		push_warning("Enemy has no model node, so the flash and animation are disabled.")
	if anim:
		print("Enemy animations: ", anim.get_animation_list())
	else:
		push_warning("Enemy has no AnimationPlayer.")
	_build_health_bar()


func _physics_process(delta):
	if player == null:
		return
	if stun_timer > 0.0:
		stun_timer = maxf(stun_timer - delta, 0.0)
		velocity.x = knockback_vel * stun_timer / stun_time
		if not is_on_floor():
			velocity.y -= 20.0 * delta
		velocity.z = 0.0
		move_and_slide()
		global_position.z = 0.0
		return
	var dx: float = player.global_position.x - global_position.x
	var dist: float = absf(dx)
	cooldown_timer = maxf(cooldown_timer - delta, 0.0)
	if attacking:
		velocity.x = 0.0
		attack_timer -= delta
		if attack_timer <= 0.0:
			attacking = false
			cooldown_timer = cooldown
			if dist <= attack_range + 0.3:
				player.take_damage(damage, signf(dx) if dx != 0.0 else 1.0, hit_knockback)
	elif dist > attack_range:
		velocity.x = signf(dx) * speed
	else:
		velocity.x = 0.0
		if cooldown_timer <= 0.0:
			attacking = true
			attack_timer = windup
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	velocity.z = 0.0
	move_and_slide()
	global_position.z = 0.0
	_update_animation()
	_face_target(dx, delta)

func take_damage(amount, knock_dir := 0.0, knock_force := 0.0):
	health -= amount
	_update_health_bar()
	_flash()
	if health <= 0:
		died.emit()
		queue_free()
		return
	if knock_force > 0.0:
		knockback_vel = knock_dir * knock_force * 2
		stun_timer = stun_time
		attacking = false
		cooldown_timer = 0.5
		if knockback_pop > 0.0 and is_on_floor():
			velocity.y = knockback_pop


func _bar_material(color: Color, priority: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.render_priority = priority
	return m


func _build_health_bar():
	bar_root = Node3D.new()
	bar_root.position = Vector3(0.0, bar_height, 0.0)
	add_child(bar_root)
	var bg := MeshInstance3D.new()
	var bg_mesh := QuadMesh.new()
	bg_mesh.size = Vector2(bar_width + 0.08, 0.2)
	bg.mesh = bg_mesh
	bg.material_override = _bar_material(Color(0.05, 0.05, 0.05), 0)
	bar_root.add_child(bg)
	bar_fill = MeshInstance3D.new()
	fill_mesh = QuadMesh.new()
	fill_mesh.size = Vector2(bar_width, 0.14)
	bar_fill.mesh = fill_mesh
	bar_fill.material_override = _bar_material(Color(0.9, 0.2, 0.2), 1)
	bar_root.add_child(bar_fill)

func _update_health_bar():
	var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
	fill_mesh.size = Vector2(bar_width * ratio, 0.14)
	bar_fill.position.x = -(bar_width - bar_width * ratio) / 2.0

func _flash():
	var tw := create_tween()
	tw.tween_method(_set_flash, 1.0, 0.0, 0.15)

func _set_flash(v: float):
	for m in meshes:
		m.set_instance_shader_parameter("flash", v)

func _update_animation():
	if anim == null or not anim.has_animation(idle_anim):
		return
	if absf(velocity.x) > 0.1:
		if not anim.is_playing():
			anim.play(idle_anim, 0.15)
	else:
		anim.pause()

func _face_target(dx: float, delta: float):
	if model == null or absf(dx) < 0.05:
		return
	var angle := PI / 2.0 * signf(dx) + facing_offset
	model.rotation.y = lerp_angle(model.rotation.y, angle, turn_speed * delta)
