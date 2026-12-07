class_name Prop
extends Node2D
## Base dos móveis e objetos do cenário.
## A posição do nó é o canto superior esquerdo da "célula âncora" (a de baixo
## à esquerda do objeto). O Sprite2D desenha para cima a partir dela.
## Se tiver um filho "Interactable", _on_interacted() é chamado ao interagir.

const TILE_SIZE := 16

## Células ocupadas, relativas à âncora. Ex: cama vertical = [(0,0), (0,-1)].
@export var cells: Array[Vector2i] = [Vector2i.ZERO]
## Se bloqueia a passagem.
@export var solid := true


func _ready() -> void:
	var interactable := get_node_or_null("Interactable") as Interactable
	if interactable:
		interactable.interacted.connect(_on_interacted)


## Chave única e estável deste objeto, para lembrar estado no GameState
## (ex: "hallway/Knife"): nome da cena do cômodo + nome do nó.
func state_key() -> String:
	var room_name := owner.scene_file_path.get_file().get_basename() if owner else ""
	return "%s/%s" % [room_name, name]


func get_anchor_cell() -> Vector2i:
	return Vector2i((position / TILE_SIZE).floor())


## Células ocupadas no grid do cômodo (posição relativa ao pai).
func get_grid_cells() -> Array[Vector2i]:
	var anchor := get_anchor_cell()
	var result: Array[Vector2i] = []
	for c in cells:
		result.append(anchor + c)
	return result


## Sobrescreva nos objetos.
func _on_interacted() -> void:
	pass
