extends Area2D

signal damaged(amount)

var can_take_damage := true

func _ready():
	area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D) -> void:
	if not (area is Hitbox):
		return

	if area.source == get_parent():
		return

	if not can_take_damage:
		return

	can_take_damage = false
	damaged.emit(area.damage)
	if area is projectile:
		area.queue_free()

	get_tree().create_timer(0.2).timeout.connect(func():
		can_take_damage = true
	)
