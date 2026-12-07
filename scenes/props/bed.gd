extends Prop
## Cama. Por enquanto dormir só mostra uma mensagem (a noite vem depois).

const QUESTION := "O lençol tem cheiro de remédio. Dormir?"
const TEXT_NOT_YET := ["Ainda não. O relógio diz que é cedo demais."]


func _on_interacted() -> void:
	var choice: int = await Dialogue.ask(QUESTION, ["Sim", "Não"])
	if choice == 0:
		await Dialogue.say(TEXT_NOT_YET)
