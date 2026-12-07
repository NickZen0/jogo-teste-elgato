extends Prop
## Planta murcha. Tarefa do dia: regar.

const FLAG := "tarefa_planta"
const TEXT_DRY := ["A planta está murcha. As folhas fazem barulho de papel."]
const QUESTION := "Regar a planta?"
const TEXT_WATERED := [
	"Dei água para ela.",
	"A terra bebeu tudo rápido demais.",
]
const TEXT_DONE := ["Ela continua com sede."]

@export var watered_texture: Texture2D

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	super()
	if GameState.get_flag(FLAG):
		sprite.texture = watered_texture


func _on_interacted() -> void:
	if GameState.get_flag(FLAG):
		await Dialogue.say(TEXT_DONE)
		return
	await Dialogue.say(TEXT_DRY)
	var choice: int = await Dialogue.ask(QUESTION, ["Sim", "Não"])
	if choice != 0:
		return
	sprite.texture = watered_texture
	GameState.set_flag(FLAG)
	await Dialogue.say(TEXT_WATERED)
