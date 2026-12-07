extends PointLight2D
## Luz fraca que de vez em quando pisca (lâmpada velha).

@export var base_energy := 0.9
## Intervalo (s) entre uma piscada e outra.
@export var min_wait := 1.0
@export var max_wait := 5.0

var _wait := 1.0
var _burst := 0.0
var _step := 0.0


func _ready() -> void:
	energy = base_energy
	_wait = randf_range(min_wait, max_wait)


func _process(delta: float) -> void:
	if _burst > 0.0:
		_burst -= delta
		_step -= delta
		if _step <= 0.0:
			_step = 0.05
			energy = base_energy * (0.1 if randf() < 0.5 else randf_range(0.5, 1.0))
		if _burst <= 0.0:
			energy = base_energy
			_wait = randf_range(min_wait, max_wait)
	else:
		_wait -= delta
		if _wait <= 0.0:
			_burst = randf_range(0.15, 0.7)
