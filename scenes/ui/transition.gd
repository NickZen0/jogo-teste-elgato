extends CanvasLayer
## Troca de cena com fade para preto. Registrado como autoload "Transition".
##   Transition.change_scene("res://scenes/day/hallway.tscn", "quarto")
## A cena nova pega o ponto de chegada com Transition.take_spawn().
## No começo do jogo faz um fade de entrada.

const FADE_TIME := 0.4

## true durante a troca (o player não anda).
var busy := false
var _pending_spawn := ""

@onready var black: ColorRect = $Black


func _ready() -> void:
	black.color.a = 1.0
	create_tween().tween_property(black, "color:a", 0.0, 1.6)


func change_scene(path: String, spawn_id: String = "") -> void:
	if busy:
		return
	busy = true
	var out := create_tween()
	out.tween_property(black, "color:a", 1.0, FADE_TIME)
	await out.finished
	_pending_spawn = spawn_id
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var back := create_tween()
	back.tween_property(black, "color:a", 0.0, FADE_TIME)
	await back.finished
	busy = false


## Lê e limpa o ponto de chegada pedido pela última troca ("" = nenhum).
func take_spawn() -> String:
	var spawn := _pending_spawn
	_pending_spawn = ""
	return spawn
