extends "res://scenes/ui/modal_panel.gd"
## Bilhete aberto na tela (papel, texto com BBCode).
## Se o texto começar com [s]palavra[/s], a palavra ganha um rabisco grosso
## feito à mão por cima (o [s] do RichTextLabel sozinho é fino demais).

const STRIKE_COLOR := Color(0.12, 0.08, 0.07, 0.9)

@onready var text: RichTextLabel = $Paper/Text


func show_text(bbcode: String) -> void:
	text.text = bbcode
	if bbcode.begins_with("[s]") and bbcode.contains("[/s]"):
		var word := bbcode.substr(3, bbcode.find("[/s]") - 3)
		_scribble_over_first_word(word)


func _scribble_over_first_word(word: String) -> void:
	var font := text.get_theme_font("normal_font")
	var size := text.get_theme_font_size("normal_font_size")
	var width := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var middle := font.get_ascent(size) * 0.62
	for i in 2:
		var line := Line2D.new()
		line.width = 1.0
		line.default_color = STRIKE_COLOR
		line.antialiased = false
		var y := middle - 2.0 + i * 4.0
		line.points = PackedVector2Array([
			Vector2(-2, y + 1), Vector2(width * 0.4, y - 1),
			Vector2(width * 0.7, y + 1), Vector2(width + 2, y - 1),
		])
		text.add_child(line)
