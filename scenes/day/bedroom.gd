@tool
extends GridRoom
## Quarto da protagonista. A lógica de mapa/objetos/câmera está em GridRoom.

const MAP: Array[String] = [
	"XTTTTTTTTTTTTTTTTTTX",
	"XWWWWWWWWWWWWWWWWWWX",
	"XBBBBBBBBBBBBBBBBBBX",
	"X..................X",
	"X..................X",
	"X..................X",
	"X..................X",
	"X..................X",
	"X..................X",
	"X..................X",
	"X..................X",
	"XXXXXXXXXXXXXXXXXXXX",
]

const INTRO_FLAG := "intro_quarto"
const INTRO := [
	"Acordei de novo no meu quarto.",
	"Papai diz que eu sempre morei aqui.",
	"...Então por que eu me lembro de outra janela?",
]

@export var play_intro := true


func get_map() -> Array[String]:
	return MAP


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	if play_intro and not GameState.get_flag(INTRO_FLAG):
		GameState.set_flag(INTRO_FLAG)
		await get_tree().create_timer(0.8).timeout
		await Dialogue.say(INTRO)
