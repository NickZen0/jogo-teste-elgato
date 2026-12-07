extends Prop
## Quadro torto na parede. Pergunta se quer arrumar; arrumado, fica reto para
## sempre (lembrado no GameState) e passa a mostrar uma descrição simples.

const QUESTION := "O quadro está torto. Arrumar?"

## Inclinação inicial (graus). O sprite é desenhado reto.
@export var tilt_degrees := -7.0
@export_multiline var description_lines: Array[String] = ["Um quadro pequeno."]

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	super()
	sprite.rotation_degrees = 0.0 if is_straight() else tilt_degrees


func is_straight() -> bool:
	return GameState.get_flag(_flag())


func _on_interacted() -> void:
	if is_straight():
		await Dialogue.say(description_lines)
		return
	var choice: int = await Dialogue.ask(QUESTION, ["Sim", "Não"])
	if choice != 0:
		return
	GameState.set_flag(_flag())
	var tween := create_tween()
	tween.tween_property(sprite, "rotation_degrees", 0.0, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _flag() -> String:
	return "quadro_reto:" + state_key()
