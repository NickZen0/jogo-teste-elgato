class_name ItemData
extends Resource
## Um item do jogo. Cada item é um .tres em data/items/ (o nome do arquivo
## deve ser igual ao id). Ajuste valores no Inspetor, sem mexer em código.

enum Type { ARMA, ROUPA, ACESSORIO, CHAVE, CONSUMIVEL }
enum Slot { MAO_DIREITA, MAO_ESQUERDA, ROUPA, ACESSORIO }

const SLOT_NAMES := {
	Slot.MAO_DIREITA: "Mão direita",
	Slot.MAO_ESQUERDA: "Mão esquerda",
	Slot.ROUPA: "Roupa",
	Slot.ACESSORIO: "Acessório",
}

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var type: Type = Type.CONSUMIVEL
## Onde pode ser equipado. Vazio = não equipa.
@export var slots: Array[Slot] = []
## Só para armas.
@export var attack := 0
@export var stackable := false
## Texto do "Ler" (uma caixa por linha). Vazio = o item não pode ser lido.
@export_multiline var read_lines: Array[String] = []


func can_equip_in(slot: Slot) -> bool:
	return slot in slots


func is_equippable() -> bool:
	return not slots.is_empty()


func can_read() -> bool:
	return not read_lines.is_empty()
