extends Prop
## Estante bagunçada. Tarefa do dia: arrumar.

const FLAG := "tarefa_estante"
const TEXT_MESSY := [
	"Os livros estão no chão de novo.",
	"Eu não lembro de ter derrubado.",
]
const QUESTION := "Arrumar os livros?"
const TEXT_FIXED := [
	"Coloquei tudo no lugar. Do jeito que o papai gosta.",
	"Um dos livros não tem história. Só o meu nome escrito, várias vezes.",
	"A letra não é minha.",
]
const TEXT_DONE := ["Está arrumada. O papai vai ficar contente."]

@export var tidy_texture: Texture2D

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	super()
	if GameState.get_flag(FLAG):
		sprite.texture = tidy_texture


func _on_interacted() -> void:
	if GameState.get_flag(FLAG):
		await Dialogue.say(TEXT_DONE)
		return
	await Dialogue.say(TEXT_MESSY)
	var choice: int = await Dialogue.ask(QUESTION, ["Sim", "Não"])
	if choice != 0:
		return
	sprite.texture = tidy_texture
	GameState.set_flag(FLAG)
	await Dialogue.say(TEXT_FIXED)
