extends Prop
## Bilhete do papai preso na parede. Ao pegar: mostra o texto, guarda as
## tarefas do dia no GameState, vai para o inventário (item-chave), liga a
## flag note_taken e some da parede.

const FLAG := "note_taken"
const ITEM_ID := "bilhete_papai"
const NOTE_VIEW := preload("res://scenes/ui/note_view.tscn")

const TASKS := [
	["regar_planta_sala", "Regar a planta da sala."],
	["limpar_mancha_cozinha", "Limpar a mancha no chão da cozinha."],
	["organizar_livros_escritorio", "Organizar os livros do escritório."],
]

const NOTE_TEXT := """[s]Helena[/s]   Filha,

Hoje você vai fazer o seguinte:

1. Regar a planta da sala.
2. Limpar a mancha no chão da cozinha.
3. Organizar os livros do escritório.

Não abra as janelas. Não desça ao porão.
Eu vou saber se você não fizer.

[right]— Papai[/right]"""

const TEXT_BEFORE := ["Um bilhete do papai, preso com um alfinete."]
const TEXT_AFTER := ["Peguei o bilhete.", "Quem é Helena?"]

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	super()
	if GameState.get_flag(FLAG):
		_remove_from_wall()


func _on_interacted() -> void:
	await Dialogue.say(TEXT_BEFORE)
	var view := NOTE_VIEW.instantiate()
	get_tree().root.add_child(view)
	view.show_text(NOTE_TEXT)
	await view.closed
	GameState.set_flag(FLAG)
	GameState.add_item(ITEM_ID)
	GameState.set_tasks(TASKS)
	_remove_from_wall()
	await Dialogue.say(TEXT_AFTER)


func _remove_from_wall() -> void:
	visible = false
	interactable.enabled = false
