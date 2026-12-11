extends Node3D

@export var enemy_scene: PackedScene
@export var spawn_x := 12.0
@export var enemy_count := 1
@export var respawn_delay := 1.0

@onready var player = $Player
@onready var camera = $Camera3D
@onready var health_bar = $HUD/Healthbar
@onready var game_over = $HUD/Gameover
@onready var spawn_timer = $spawntimer
const HIT_SPARK: PackedScene = preload("res://hit_spark.tscn")

var kills := 0

func _ready():
	Engine.time_scale = 1.0
	Style.reset() 
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	player.health_changed.connect(_on_player_health_changed)
	player.hit_landed.connect(_on_player_hit)
	player.died.connect(_on_player_died)
	game_over.hide()
	_fill_enemies()

func _fill_enemies():
	if game_over.visible:
		return      
	var target := enemy_count + int(kills / 5.0)
	var current := get_tree().get_nodes_in_group("enemies").size()
	for i in range(target - current):
		_create_enemy(1 if randf() > 0.5 else -1)

func _create_enemy(side: int):
	var e = enemy_scene.instantiate()
	e.position = Vector3(side * spawn_x, 1.0, 0.0)
	e.died.connect(_on_enemy_died)
	add_child(e)

func _on_enemy_died():
	Style.register_kill()
	kills += 1
	get_tree().create_timer(respawn_delay).timeout.connect(_fill_enemies)

func _on_player_hit(body, attack_id):
	Style.register_hit(attack_id)
	Fx.hit_stop()
	camera.shake()
	_spawn_spark(body.global_position + Vector3(0, 1.0, 0))

func _spawn_spark(pos: Vector3):
	var s = HIT_SPARK.instantiate()
	add_child(s)
	s.global_position = pos

func _on_player_health_changed(value):
	health_bar.value = value
	Style.register_damage_taken()
	camera.shake(0.25, 0.2)

func _on_player_died():
	game_over.show()
	spawn_timer.stop()
	get_tree().call_group("enemies", "set_physics_process", false)

func _unhandled_input(event):
	if game_over.visible and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
