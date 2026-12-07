extends CanvasLayer
## Painel modal genérico (bancada, bilhete...). Pausa o jogo enquanto está
## aberto. Fecha com "interact" ou "cancel" e emite closed.

signal closed

var _opened_frame := -1


func _ready() -> void:
	_opened_frame = Engine.get_process_frames()
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	# A mesma tecla que abriu o painel não pode já fechá-lo.
	if Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("cancel"):
		get_tree().paused = false
		closed.emit()
		queue_free()
