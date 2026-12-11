extends CharacterBody3D

signal health_changed(value)
signal died
signal hit_landed(body, attack_id)

@export var speed := 6.0
@export var jump_velocity := 10.0
@export var gravity := 18.0
@export var turn_speed := 14.0
@export var facing_offset := 0.0  
@export var max_health := 5
@export var invuln_time := 0.5
@export var attack_damage := 1
@export var attack_windup := 0.25
@export var attack_active := 0.15
@export var attack_total := 0.7
@export var idle_anim := "mixamo_com"
@export var run_anim := "punchanim/walk"
@export var jump_anim := "punchanim/Jump"
@export var hurt_time := 0.25
@export var knockback_pop := 3.0
@export var hurt_anim := "" 

const ATTACK_ACTIONS := ["punch1", "punch2", "kick1", "kick2"]

var weapons := [
	{ "name": "Brawl", "attacks": [
		{ "id": "punch1", "input": "punch1", "anim": "punchanim/Punching",        "damage": 1, "windup": 0.20, "active": 0.15, "total": 0.55, "speed" : 1.1 },
		{ "id": "punch2", "input": "punch2", "anim": "punchanim/Punching Left",   "damage": 2, "windup": 0.20, "active": 0.15, "total": 0.55, "speed" : 1.1 },
		{ "id": "cross",  "input": "punch1", "hold": "forward", "anim": "punchanim/Cross Punch", "damage": 2, "windup": 1.00, "active": 1.00, "total": 2.00, "speed" : 1.1 },
		{ "id": "combo",  "input": "punch1", "hold": "foward", "press": "Jump", "anim": "punchanim/Back Flip to Uppercut", "damage": 5, "windup": 2.90, "active": 2.90, "total": 5.80, "speed" : 1.1 },
		{ "id": "kick1",  "input": "kick1",  "anim": "punchanim/Kicking",         "damage": 1, "windup": 1.00, "active": 1.00, "total": 2.00, "speed" : 2.0 },
		{ "id": "kick2",  "input": "kick2",  "anim": "punchanim/Roundhouse Kick", "damage": 2, "windup": 0.90, "active": 1.20, "total": 2.30, "speed" : 2.0 },
		{ "id": "backflip", "input": "", "anim": "punchanim/Back Flip to Uppercut", "damage": 3, "windup": 0.50, "active": 0.30, "total": 1.20, "lunge": -4.0, "launch": 8.0 },
	]},
]

var weapon_index := 0
var combo_step := 0
var combo_window := 0.35
var combo_timer := 0.0
var attack_buffered := false
var attack_clock := 0.0
var current_attack := {}
var buffered_attack := -1
var attack_speed := 1.0
var health := 5
var invuln := 0.0
var dead := false
var attacking := false
var facing := 1.0
var hit_targets := []
var knockback_vel := 0.0
var hurt_timer := 0.0

@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = $Model/AnimationPlayer
@onready var hitbox: Area3D = $Model/Hitbox

func _ready():
	health = max_health
	add_to_group("player")
	hitbox.monitoring = false
	if not hitbox.body_entered.is_connected(_on_hitbox_body_entered):
		hitbox.body_entered.connect(_on_hitbox_body_entered)
	for w in weapons:
		for a in w["attacks"]:
			if anim.has_animation(a["anim"]):
				print(a["anim"], " length: ", anim.get_animation(a["anim"]).length)
			else:
				print("MISSING: ", a["anim"])


func _physics_process(delta):
	if dead:
		return
	invuln = maxf(invuln - delta, 0.0)
	var move_dir := Input.get_axis("move_left", "move_right")
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif InputMap.has_action("jump") and Input.is_action_just_pressed("jump") and not attacking:
		velocity.y = jump_velocity
	if move_dir != 0.0 and not attacking:
		facing = signf(move_dir)
	var held := ""
	if InputMap.has_action("crouch") and Input.is_action_pressed("crouch"):
		held = "down"
	elif move_dir != 0.0:
		held = "forward"
	for action in ATTACK_ACTIONS:
		if Input.is_action_just_pressed(action):
			var idx := _pick_attack(action, held)
			if idx < 0:
				continue
			if not attacking:
				_start_attack(idx)
			elif attack_clock >= current_attack["total"] - 0.3:
				buffered_attack = idx
	if attacking:
		_update_attack(delta)
		velocity.x = move_toward(velocity.x, 0.0, speed)
	else:
		velocity.x = move_dir * speed
		_update_move_animation(move_dir != 0.0)
	_face_direction(delta)
	velocity.z = 0.0 
	if hurt_timer > 0.0:
		hurt_timer = maxf(hurt_timer - delta, 0.0)
		velocity.x = knockback_vel * hurt_timer / hurt_time
		if not is_on_floor():
			velocity.y -= gravity * delta
		velocity.z = 0.0
		move_and_slide()
		global_position.z = 0.0
		return
	move_and_slide()
	global_position.z = 0.0

func _face_direction(delta):
	var target_angle := PI / 2.0 * facing + facing_offset
	model.rotation.y = lerp_angle(model.rotation.y, target_angle, turn_speed * delta)

func _update_move_animation(moving: bool):
	var target := idle_anim
	if not is_on_floor():
		target = jump_anim
	elif moving:
		target = run_anim

	if anim.has_animation(target) and anim.current_animation != target:
		anim.play(target, 0.1)

func _pick_attack(action: String, held: String) -> int:
	var attacks: Array = weapons[weapon_index]["attacks"]
	var fallback := -1
	for i in attacks.size():
		if attacks[i]["input"] != action:
			continue
		var hold: String = attacks[i].get("hold", "")
		if hold != "" and hold == held:
			return i
		if hold == "":
			fallback = i
	return fallback

func _start_attack(index: int):
	var attacks: Array = weapons[weapon_index]["attacks"]
	current_attack = attacks[index]
	attack_speed = current_attack.get("speed", 1.0)
	attacking = true
	buffered_attack = -1
	attack_clock = 0.0
	hit_targets.clear()
	if anim.has_animation(current_attack["anim"]):
		anim.play(current_attack["anim"], 0.05, attack_speed)

func _update_attack(delta):
	attack_clock += delta * attack_speed
	var windup: float = current_attack["windup"]
	var active: float = current_attack["active"]
	hitbox.monitoring = attack_clock >= windup and attack_clock < windup + active
	if attack_clock >= current_attack["total"]:
		hitbox.monitoring = false
		attacking = false
		hit_targets.clear()
		if buffered_attack >= 0:
			_start_attack(buffered_attack)

func _on_hitbox_body_entered(body):
	if current_attack.is_empty() or body in hit_targets:
		return
	if body.has_method("take_damage"):
		hit_targets.append(body)
		var dir := signf(body.global_position.x - global_position.x)
		if dir == 0.0:
			dir = facing
		body.take_damage(current_attack["damage"], dir, current_attack.get("knockback", 6.0))
		hit_landed.emit(body, current_attack["id"])

func take_damage(amount, knock_dir := 0.0, knock_force := 0.0):
	if dead or invuln > 0.0:
		return
	health = maxi(health - amount, 0)
	invuln = invuln_time
	health_changed.emit(health)
	if health <= 0:
		_die()
		return
	if knock_force > 0.0:
		if knock_dir == 0.0:
			knock_dir = -facing
		knockback_vel = knock_dir * knock_force
		hurt_timer = hurt_time
		attacking = false
		buffered_attack = -1
		hitbox.monitoring = false
		hit_targets.clear()
		if knockback_pop > 0.0 and is_on_floor():
			velocity.y = knockback_pop
		if hurt_anim != "" and anim.has_animation(hurt_anim):
			anim.play(hurt_anim, 0.05)

func _die():
	dead = true
	attacking = false
	hitbox.monitoring = false
	velocity = Vector3.ZERO
	died.emit()
