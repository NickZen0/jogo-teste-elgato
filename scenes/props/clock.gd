extends "res://scenes/props/examine.gd"
## Relógio de pêndulo: o pêndulo troca de lado a cada segundo.

@export var swing_time := 1.0

var _t := 0.0

@onready var sprite: Sprite2D = $Sprite


func _process(delta: float) -> void:
	_t += delta
	if _t >= swing_time:
		_t = 0.0
		sprite.frame = 1 - sprite.frame
