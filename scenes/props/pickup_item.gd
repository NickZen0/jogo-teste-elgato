extends Prop
## Item no chão (cena reutilizável PickupItem). Brilha de leve; ao interagir
## vai para o inventário, mostra "Você pegou: ..." e some. Fica lembrado no
## GameState: ao voltar para a cena, não reaparece.

@export var item: ItemData
@export var count := 1

@onready var sprite: Sprite2D = $Sprite
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	super()
	if GameState.get_flag(_flag()):
		_remove()
		return
	var pulse := create_tween().set_loops()
	pulse.tween_property(sprite, "modulate:a", 0.25, 0.8).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(sprite, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)


func _on_interacted() -> void:
	if item == null:
		push_error("PickupItem %s sem item" % name)
		return
	GameState.add_item(item.id, count)
	GameState.set_flag(_flag())
	_remove()
	await Dialogue.say(["Você pegou: %s." % item.display_name])


func _flag() -> String:
	return "pego:" + state_key()


func _remove() -> void:
	visible = false
	solid = false
	interactable.enabled = false
