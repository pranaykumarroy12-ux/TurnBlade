extends CharacterBody2D
@export var projectile_scene: PackedScene
@onready var gun:= $Gun
@onready var muzzle:= $Gun/Muzzle
@onready var sword_sfx:= $SwordSFX
@onready var gun_sfx:= $Gun/GunSFX
@onready var melee_hitbox: Hitbox = $MeleeHitbox
@onready var melee_shape: CollisionShape2D = $MeleeHitbox/CollisionShape2D
@onready var hurtbox:= $HurtBox
@onready var attack_timer: Timer = $attack_window_timer
@onready var ranged_timer:= $"Ranged Cooldown"
@onready var health_bar:= $HealthBar/ProgressBar
@onready var hide_timer: Timer = $HealthBarTimer
@onready var bar: Node2D = $HealthBar
@onready var reflect_area: Area2D = $ReflectArea
@onready var reflect_shape := $ReflectArea/CollisionShape2D
@onready var death_sound: AudioStreamPlayer2D = $DeathSound
@onready var hit_sfx: AudioStreamPlayer2D = $PlayerHitSound

@export var speed := 150
@export var gravity := 900
@export var jump_force := -300
@export var base_melee_damage := 20
@export var proj_damage := 10
@export var max_health := 150
var health := max_health
var animation_locked := false
var can_be_deflected := false
var facing := 1
@onready var sprite:= $AnimatedSprite2D
@onready var blink_timer: Timer = $BlinkTimer
var is_blinking := false
var blink_count := 0
const MAX_BLINKS := 3
var can_take_damage := true
var deflect_window := false
const DEFLECT_WINDOW_TIME := 0.02
const DEFLECT_MULTIPLIER := 2
var melee_offset_x := 0.0
var reflect_offset_x := 0.0
var facing_right := true
var is_dead := false

func _ready():
	melee_offset_x = abs(melee_shape.position.x)
	reflect_offset_x = abs(reflect_shape.position.x)
	reflect_area.monitoring = false
	$MeleeHitbox.monitoring = false
	melee_hitbox.monitorable = false
	melee_shape.disabled = true
	melee_hitbox.damage = base_melee_damage
	$MeleeHitbox.source = self
	$HurtBox.damaged.connect(take_damage)
	health_bar.max_value = max_health
	health_bar.value = health
	bar.visible = false
	
func _physics_process(delta):
	$MeleeHitbox.monitoring = false
	# Gravity
	if not is_on_floor():
		velocity.y += gravity * delta

	# Horizontal movement
	var input_dir := Input.get_axis("move_left", "move_right")
	velocity.x = input_dir * speed

	if velocity.x > 0:
		update_facing(1)
	elif velocity.x < 0:
		update_facing(-1)
	if input_dir !=0:
		facing = sign(input_dir)
		sprite.flip_h=facing<0
		gun.scale.x = facing

		
	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_force

	# Attacks
	if Input.is_action_just_pressed("attack"):
		melee_attack()

	if Input.is_action_just_pressed("shoot"):
		shoot()
	
	move_and_slide()
	update_animation(input_dir)
	
func update_animation(input_dir):
	if animation_locked:
		return
	
	if not is_on_floor():
		sprite.play("jump")
	elif input_dir != 0:
		sprite.play("run")
	else:
		sprite.play("idle")

func melee_attack():
	
	if animation_locked:
		return
	if not melee_shape.disabled:
		return
	animation_locked=true
	sprite.play("attack")
	sword_sfx.play()
	deflect_window = true
	
	get_tree().create_timer(DEFLECT_WINDOW_TIME).timeout.connect(func():
		deflect_window = false	
	)
	reflect_area.monitoring = true
	melee_shape.disabled = false
	melee_hitbox.monitoring = true
	melee_hitbox.monitorable = true
	
	
	attack_timer.start()
	
func _on_AnimatedSprite2D_animation_finished():
	if sprite.animation == "attack":
		animation_locked = false

func shoot():
	if not $RangedCooldown.is_stopped():
		return
	gun_sfx.pitch_scale = randf_range(0.97, 1.03)
	gun_sfx.play()
	
	gun.visible = true
	$GunHideTimer.start()

	var p = preload("res://scenes/projectile.tscn").instantiate()
	p.global_position = muzzle.global_position + Vector2(20 * facing, 0)
	p.direction = Vector2(facing, 0)
	p.damage = proj_damage
	p.owner_group = "player_projectile"
	p.add_to_group("player_projectile")

	get_parent().add_child(p)
	$RangedCooldown.start()

func _on_GunHideTimer_timeout():
	gun.visible = false

func take_damage(amount: int):
	hit_sfx.pitch_scale = randf_range(0.95, 1.05)
	hit_sfx.play()
	if is_dead:
		return 
	if not $DamageCooldown.is_stopped():
		return
	
	health -= amount
	health = max(health,0)
	health_bar.value = health
	bar.visible = true
	hide_timer.start()
	flash_red()
	if not is_blinking:
		start_blink()
	print("Player HP:", health)
	$DamageCooldown.start()
	
	if health <=0:
		die()

func die():
	if is_dead:
		return  
	is_dead = true
	death_sound.play()
	set_physics_process(false)
	$CollisionShape2D.disabled = true

	var tween := get_tree().create_tween()
	tween.tween_property(self, "modulate:a", 0, 1.5)
	tween.parallel().tween_property(self, "scale", Vector2(0.7, 0.7), 1.5)
	tween.finished.connect(func():
		get_tree().reload_current_scene() )

func _on_animated_sprite_2d_animation_finished() -> void:
	if sprite.animation == "attack":
		animation_locked = false

func _on_gun_hide_timer_timeout() -> void:
	gun.visible = false

func _on_attack_window_timer_timeout() :
	reflect_area.monitoring = false
	melee_hitbox.monitoring = false
	melee_hitbox.monitorable = false
	melee_shape.disabled = true
	
func start_blink():
	is_blinking = true
	blink_count = 0

	if blink_timer.timeout.is_connected(_on_blink_timer_timeout):
		blink_timer.timeout.disconnect(_on_blink_timer_timeout)

	blink_timer.timeout.connect(_on_blink_timer_timeout)
	blink_timer.start()

func stop_blink():
	is_blinking = false
	blink_timer.stop()

	sprite.modulate = Color.WHITE

func _on_blink_timer_timeout():
	if sprite.modulate == Color.WHITE:
		sprite.modulate = Color(1, 0.3, 0.3)
	else:
		sprite.modulate = Color.WHITE

	blink_count += 1

	if blink_count >= MAX_BLINKS:
		stop_blink()

func _on_health_bar_timer_timeout() :
	bar.visible = false
	
func flash_red():
	$AnimatedSprite2D.modulate = Color(1, 0, 0)
	await get_tree().create_timer(0.1).timeout
	$AnimatedSprite2D.modulate = Color(1, 1, 1)

func _on_reflect_area_area_entered(area):
	if not area.is_in_group("enemy_projectile"):
		return

	var dir := Vector2.RIGHT
	if sprite.flip_h:
		dir = Vector2.LEFT

	area.reflect(dir)

	if deflect_window:
		print("PERFECT DEFLECT")
		area.damage *= DEFLECT_MULTIPLIER

	
 
func update_facing(direction: int):
	# direction: 1 = right, -1 = left
	
	facing_right = direction == 1
	sprite.flip_h = not facing_right  # if sprite art faces right by default
	
	if facing_right:
		melee_shape.position.x = melee_offset_x
		reflect_shape.position.x = reflect_offset_x
	else:
		melee_shape.position.x = -melee_offset_x
		reflect_shape.position.x = -reflect_offset_x
