extends Area2D

@onready var game_manager: Node = %"Game Manager"
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var audio: AudioStreamPlayer2D = $"Pickup sound"

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		audio.play()
		
		game_manager.add_point()
		animation_player.play("pickup")
		await audio.finished
		queue_free()
