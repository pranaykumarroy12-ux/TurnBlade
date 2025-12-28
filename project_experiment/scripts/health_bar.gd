extends Node2D

@onready var player := get_parent()

func _ready():
	position = Vector2(0, -40)
