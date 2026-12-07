class_name Interactable
extends Node
## Componente reutilizável: coloque como filho de qualquer objeto que a
## personagem possa examinar. Quem cuida da reação é o dono (conecta o sinal).

signal interacted

@export var enabled := true
## Se true, também dispara quando a personagem encosta (anda contra o objeto),
## sem precisar apertar o botão. Bom para portas e passagens.
@export var on_touch := false


func interact() -> void:
	if enabled:
		interacted.emit()
