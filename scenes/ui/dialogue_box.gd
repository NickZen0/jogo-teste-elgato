extends CanvasLayer
## Caixa de diálogo estilo RPG Maker. Registrada como autoload "Dialogue".
##
## Uso (sempre com await):
##   await Dialogue.say(["Linha 1", "Linha 2"])
##   var escolha: int = await Dialogue.ask("Dormir?", ["Sim", "Não"])
##
## "interact" mostra o texto inteiro / avança / confirma.
## Na escolha, cima/baixo trocam a opção e "cancel" escolhe a última (o "Não").

signal opened
signal closed
signal _advance
signal _chosen(index: int)

enum State { HIDDEN, TYPING, WAITING, CHOOSING }

const TEXT_COLOR := Color(0.86, 0.82, 0.72)
const DIM_COLOR := Color(0.5, 0.46, 0.4)

@export var chars_per_second := 32.0
@export var beep_enabled := true
@export var beep_volume_db := -16.0

## true enquanto a caixa estiver na tela (o player usa para não andar).
var is_open: bool:
	get:
		return _state != State.HIDDEN

var _state := State.HIDDEN
var _choose_after_typing := false
var _options: Array = []
var _choice := 0
var _shown := 0.0
var _pause := 0.0
var _blink := 0.0
var _opened_frame := -1
var _beep: AudioStreamPlayer

@onready var box: Panel = $Box
@onready var text_label: Label = $Box/Text
@onready var arrow: Polygon2D = $Box/Arrow
@onready var choices_box: Panel = $Choices
@onready var choices_list: VBoxContainer = $Choices/List


func _ready() -> void:
	box.hide()
	choices_box.hide()
	_beep = AudioStreamPlayer.new()
	_beep.stream = _make_beep()
	_beep.volume_db = beep_volume_db
	add_child(_beep)


# --- API -------------------------------------------------------------------

func say(lines: Array) -> void:
	while is_open:
		await closed
	_open()
	for line in lines:
		_show_text(str(line), false)
		await _advance
	_close()


func ask(question: String, options: Array) -> int:
	while is_open:
		await closed
	_open()
	_options = options
	_show_text(question, true)
	var index: int = await _chosen
	_close()
	return index


# --- Estados -----------------------------------------------------------------

func _open() -> void:
	_opened_frame = Engine.get_process_frames()
	box.show()
	opened.emit()


func _close() -> void:
	box.hide()
	choices_box.hide()
	_state = State.HIDDEN
	closed.emit()


func _show_text(text: String, choose_after: bool) -> void:
	text_label.text = text
	text_label.visible_characters = 0
	_shown = 0.0
	_pause = 0.0
	_choose_after_typing = choose_after
	arrow.hide()
	choices_box.hide()
	_state = State.TYPING


func _finish_typing() -> void:
	text_label.visible_characters = -1
	if _choose_after_typing:
		_show_choices()
	else:
		_state = State.WAITING
		_blink = 0.0
		arrow.show()


func _show_choices() -> void:
	for child in choices_list.get_children():
		child.queue_free()
	for option in _options:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 22)
		choices_list.add_child(label)
	_choice = 0
	_refresh_choices()
	choices_box.offset_top = choices_box.offset_bottom - (_options.size() * 24 + 12)
	choices_box.show()
	_state = State.CHOOSING


func _refresh_choices() -> void:
	for i in _options.size():
		var label := choices_list.get_child(i) as Label
		var selected := i == _choice
		label.text = ("> " if selected else "   ") + str(_options[i])
		label.add_theme_color_override("font_color", TEXT_COLOR if selected else DIM_COLOR)


# --- Loop ------------------------------------------------------------------

func _process(delta: float) -> void:
	match _state:
		State.TYPING:
			_type(delta)
		State.WAITING:
			_blink += delta
			arrow.visible = fmod(_blink, 0.8) < 0.5


func _type(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		return
	var text := text_label.text
	var before := int(_shown)
	_shown = minf(_shown + delta * chars_per_second, text.length())
	var now := int(_shown)
	for i in range(before, now):
		var ch := text[i]
		if beep_enabled and ch != " " and i % 2 == 0:
			_beep.pitch_scale = randf_range(0.92, 1.06)
			_beep.play()
		# Pausas na pontuação deixam o texto mais lento e pesado.
		if ch in ".?!" or ch == ",":
			_pause = 0.12 if ch == "," else 0.3
			now = i + 1
			_shown = now
			break
	text_label.visible_characters = now
	if now >= text.length():
		_finish_typing()


func _unhandled_input(event: InputEvent) -> void:
	if _state == State.HIDDEN:
		return
	if event is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	# A mesma tecla que abriu a caixa não pode já pular o texto.
	if Engine.get_process_frames() == _opened_frame:
		return
	match _state:
		State.TYPING:
			if event.is_action_pressed("interact"):
				_finish_typing()
		State.WAITING:
			if event.is_action_pressed("interact"):
				_advance.emit()
		State.CHOOSING:
			if event.is_action_pressed("move_up"):
				_choice = wrapi(_choice - 1, 0, _options.size())
				_refresh_choices()
			elif event.is_action_pressed("move_down"):
				_choice = wrapi(_choice + 1, 0, _options.size())
				_refresh_choices()
			elif event.is_action_pressed("interact"):
				_chosen.emit(_choice)
			elif event.is_action_pressed("cancel"):
				_chosen.emit(_options.size() - 1)


# --- Som -------------------------------------------------------------------

## "Bip" curtinho de onda quadrada, gerado em código (sem arquivo de áudio).
func _make_beep() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.03)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var envelope := 1.0 - float(i) / count
		var wave := 1.0 if fmod(t * 330.0, 1.0) < 0.5 else -1.0
		data.encode_s16(i * 2, int(wave * envelope * 0.3 * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream
