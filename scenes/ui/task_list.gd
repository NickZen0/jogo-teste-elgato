extends CanvasLayer
## Janelinha com as tarefas do dia. Registrada como autoload "TaskList".
## Liga/desliga com a ação "tasks" (Tab). Lê GameState.tasks.

@onready var panel: Panel = $Panel
@onready var body: Label = $Panel/VBox/Body


func _ready() -> void:
	panel.hide()
	GameState.tasks_changed.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("tasks"):
		get_viewport().set_input_as_handled()
		panel.visible = not panel.visible
		_refresh()


func _refresh() -> void:
	if GameState.tasks.is_empty():
		body.text = "Nenhuma tarefa ainda."
		return
	var lines: PackedStringArray = []
	for task in GameState.tasks:
		lines.append(("[x] " if task.done else "[ ] ") + task.description)
	body.text = "\n".join(lines)
