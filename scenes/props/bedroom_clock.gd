extends Prop
## Relógio da bancada do quarto (o desenho está no sprite da bancada).
## Mostra um horário normal, sorteado ao entrar no quarto.

var _time_text := ""


func _ready() -> void:
	super()
	_time_text = "%d:%02d" % [randi_range(7, 11), randi_range(0, 59)]


func _on_interacted() -> void:
	await Dialogue.say(["O relógio marca %s." % _time_text])
