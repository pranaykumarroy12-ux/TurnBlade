extends Node2D

@onready var label: Label = get_node_or_null("Label")

var velocity: Vector2 = Vector2(0, -30)
var lifetime := 0.6
const MAX_LIFETIME := 0.6

func _ready():
	
	if label == null:
		push_error("DamageNumber ERROR: Label node not found!")
		queue_free()
		return

func setup(amount: int):
	
	if label == null:
		return

	label.text = str(amount)

func _process(delta):
	position += velocity * delta
	lifetime -= delta

	
	modulate.a = lifetime / MAX_LIFETIME

	if lifetime <= 0:
		queue_free()
