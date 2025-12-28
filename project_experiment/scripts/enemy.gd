extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $Sprite2D
@onready var melee_hitbox: Area2D = $MeleeHitbox
@onready var ranged_detector: Area2D = $RangedDetector
@onready var projectile_spawn: Marker2D = $ProjectileSpawn
@onready var hurtbox: Area2D = $HurtBox
@onready var flash_timer: Timer = $FlashTimer
@export var projectile_speed := 200
@onready var melee_shape := $MeleeHitbox/CollisionShape2D
@onready var detector_shape := $RangedDetector/CollisionShape2D
@onready var health_bar: ProgressBar = $HealthBar
@onready var attack_sfx: AudioStreamPlayer2D = $SlimeAttackSound

@export var max_health := 60
@export var melee_damage := 10
@export var projectile_damage := 5
@export var damage_number_scene := preload("res://scenes/damage_number.tscn")
@export var melee_cooldown := 1.0
@export var ranged_cooldown := 1.0
@export var melee_bite_frame := 3
var melee_damage_applied := false

var health := max_health
var melee_timer := 0.0
var ranged_timer := 0.0
var player: CharacterBody2D = null
var projectile_spawned := false
var is_flashing := false

@export var face_right := false
var melee_offset_x := 0.0
var detector_offset_x := 0.0

func _ready():
	health_bar.visible = false
	melee_offset_x = abs(melee_shape.position.x)
	detector_offset_x = abs(detector_shape.position.x)
	apply_facing()
	
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health
	
	sprite.play("idle")
	melee_hitbox.monitoring = true
	hurtbox.damaged.connect(take_damage)
	flash_timer.timeout.connect(_end_flash)

func _physics_process(delta):
	melee_timer -= delta
	ranged_timer -= delta
	
	if is_player_in_melee_range():
		if melee_timer <= 0.0:
			sprite.play("attack")
			melee_damage_applied = false
			melee_timer = melee_cooldown
		return

	
	if is_player_in_ranged_range():
		if ranged_timer <= 0.0:
			sprite.play("shoot")
			projectile_spawned = false 
			ranged_timer = ranged_cooldown
		return
	if sprite.animation != "idle":
		sprite.play("idle")

func _process(_delta):
	if sprite.animation == "shoot":
		if sprite.frame == 2 and not projectile_spawned:
			shoot()
			projectile_spawned = true
	if sprite.animation == "attack":
		if sprite.frame == melee_bite_frame and not melee_damage_applied:
			do_melee_attack()
			melee_damage_applied = true

func is_player_in_melee_range() -> bool:
	return melee_hitbox.get_overlapping_areas().size() > 0

func is_player_in_ranged_range() -> bool:
	return ranged_detector.get_overlapping_bodies().size() > 0

func do_melee_attack():
	for area in melee_hitbox.get_overlapping_areas():
		if area.is_in_group("PlayerHurtBox"):
			area.get_parent().take_damage(melee_damage)
			
			if not attack_sfx.playing:
				attack_sfx.play()

func shoot():
	var projectile = preload("res://scenes/enemy_projectile.tscn").instantiate()
	projectile.global_position = projectile_spawn.global_position
	projectile.direction = Vector2.RIGHT if face_right else Vector2.LEFT

	projectile.speed = projectile_speed
	projectile.damage = projectile_damage

	get_tree().root.add_child(projectile)

func take_damage(amount):
	health_bar.visible = true
	health -= amount
	health_bar.value = health
	flash_red()
	spawn_damage_number(amount)
	print("Enemy HP:", health)
	if health <= 0:
		die()

func die():
	
	set_physics_process(false)
	set_process(false)

	
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = true

	
	if has_node("DeathSound"):
		if not $DeathSound.playing:
			$DeathSound.play()

	
	var tween := get_tree().create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 1.2)
	tween.parallel().tween_property(self, "scale", scale * 0.6, 1.2)
	tween.parallel().tween_property(self, "rotation", rotation + 0.3, 1.2)

	tween.finished.connect(queue_free)

func _on_sprite_animation_finished():
	if sprite.animation == "attack":
		sprite.play("idle")
	if sprite.animation == "attack":
		sprite.play("idle")

func no_player_in_sight() -> bool:
	return not is_player_in_melee_range() and not is_player_in_ranged_range()

func flash_red(): 
	if is_flashing:
		return   
	is_flashing = true
	sprite.modulate = Color(1, 0, 0)
	flash_timer.start()

func _end_flash():
	sprite.modulate = Color(1, 1, 1)
	is_flashing = false
func apply_facing():
	if face_right:
		sprite.flip_h = true
		melee_shape.position.x = melee_offset_x
		detector_shape.position.x = detector_offset_x
		
	else:
		sprite.flip_h = false
		melee_shape.position.x = -melee_offset_x
		detector_shape.position.x = -detector_offset_x
	
func spawn_damage_number(amount: int):
	var dmg = damage_number_scene.instantiate()
	dmg.global_position = global_position + Vector2(0, -20)
	get_tree().root.add_child(dmg)
	dmg.setup(amount)
	
