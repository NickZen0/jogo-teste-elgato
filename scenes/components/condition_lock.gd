class_name ConditionLock
extends Node
## Bloqueio por condição, reutilizável. Coloque como filho de uma Door (ou de
## qualquer objeto que confira travas). Fica aberto quando a flag do GameState
## tem o valor pedido; fechado, o dono mostra locked_lines.

@export var flag := ""
@export var required_value: bool = true
@export_multiline var locked_lines: Array[String] = [
	"Papai deixou um bilhete. Ele fica bravo se eu não ler primeiro.",
]


func is_open() -> bool:
	return GameState.get_flag(flag, false) == required_value


## Devolve a primeira trava fechada entre os filhos de node (ou null).
static func first_closed(node: Node) -> ConditionLock:
	for child in node.get_children():
		if child is ConditionLock and not child.is_open():
			return child
	return null
