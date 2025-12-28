extends Hitbox
class_name projectile

@export var speed := 350

@onready var sprite:= $Sprite2D

var direction := Vector2.RIGHT
var owner_group := ""
var has_hit := false

func _process(delta):
	position += direction.normalized() * speed * delta

func _on_body_entered(body):
	if has_hit:
		return
		
	if body.is_in_group("enemy") and is_in_group("player_projectile") :
		has_hit = true
		body.take_damage(damage)
		queue_free()

func _ready():
	sprite.flip_h = direction.x < 0
	monitoring = true
