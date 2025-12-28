extends Area2D
@onready var projectile_sfx: AudioStreamPlayer2D = $ProjectileSound

@export var speed := 200
@export var damage := 5

var direction: Vector2
var reflected := false
var has_hit := false


func _ready():
	projectile_sfx.pitch_scale = randf_range(1.2, 1.35)
	projectile_sfx.play()
	
func _physics_process(delta):
	position += speed * direction * delta


func _on_area_entered(area):
	if has_hit:
		return

	
	if not reflected and area.is_in_group("PlayerHurtBox"):
		has_hit = true
		area.get_parent().take_damage(damage)
		queue_free()

	
	elif reflected and area.is_in_group("EnemyHurtBox"):
		has_hit = true
		area.get_parent().take_damage(damage)
		queue_free()

func _on_body_entered(body):
	
	if has_hit:
		return

	if reflected and body.is_in_group("enemy"):
		has_hit = true
		body.take_damage(damage)
		queue_free()

	# world
	elif body.is_in_group("World"):
		queue_free()


func reflect(new_direction: Vector2):
	direction = new_direction.normalized()
	global_position += direction * 6
	if reflected:
		return
	

	reflected = true
	
	remove_from_group("enemy_projectile")
	add_to_group("player_projectile")
	
	collision_mask &= ~(1 << 9)
	
	collision_mask |= (1 << 3)  
	collision_mask |= (1 << 7)   
