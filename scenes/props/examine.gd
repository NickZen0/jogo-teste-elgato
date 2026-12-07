extends Prop
## Objeto que só mostra um texto ao ser examinado (janela, porta, quadro...).
## Os textos ficam no Inspetor (propriedade "Lines"), uma caixa por linha.

@export_multiline var lines: Array[String] = []


func _on_interacted() -> void:
	await Dialogue.say(lines)
