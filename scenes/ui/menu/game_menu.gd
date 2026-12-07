extends CanvasLayer
## Menu do jogo, estilo RPG Maker. Registrado como autoload "GameMenu".
## Abre/fecha com "menu" (X). Pausa o jogo enquanto está aberto.
## Setas navegam, "interact" (Z/Enter/E) confirma, "cancel" (X/Esc) volta.
##
## Abas:
##   Personagem: retrato, nome, HP e os 4 slots de equipamento.
##   Itens: lista do inventário, descrição e ações (Ler/Usar, Equipar, Voltar).
## Os dados vêm do GameState; os itens são ItemData (data/items/*.tres).
## As janelas são montadas em código (_build_ui), com o mesmo estilo da
## caixa de diálogo.

enum Focus { SIDE, SLOTS, SLOT_PICK, ITEMS, ITEM_ACTIONS, ITEM_HAND }

const TABS := ["Personagem", "Itens"]
const SLOT_ORDER := [
	ItemData.Slot.MAO_DIREITA,
	ItemData.Slot.MAO_ESQUERDA,
	ItemData.Slot.ROUPA,
	ItemData.Slot.ACESSORIO,
]
const PORTRAIT := preload("res://assets/sprites/portrait.png")

const TEXT := Color(0.86, 0.82, 0.72)
const DIM := Color(0.52, 0.48, 0.42)
const DISABLED := Color(0.34, 0.31, 0.28)
const TITLE := Color(0.72, 0.36, 0.34)
const BORDER := Color(0.55, 0.49, 0.38)
const HP_COLOR := Color(0.55, 0.16, 0.18)

const ROW_H := 26
const ITEM_ROW_H := 34
const VISIBLE_ITEMS := 6

var is_open := false

var _focus := Focus.SIDE
var _tab := 0
var _slot_i := 0
var _item_i := 0
var _item_scroll := 0
var _popup_i := 0
## [{"text": String, "enabled": bool, "on_select": Callable}, ...]
var _popup_entries: Array = []
var _opened_frame := -1

var _root: Control
var _side: Panel
var _content: Panel
var _popup: Panel


func _ready() -> void:
	_build_ui()
	_root.hide()
	GameState.inventory_changed.connect(_on_data_changed)
	GameState.equipment_changed.connect(_on_data_changed)


# --- Abrir / fechar --------------------------------------------------------

func open() -> void:
	is_open = true
	_opened_frame = Engine.get_process_frames()
	get_tree().paused = true
	_focus = Focus.SIDE
	_tab = 0
	_slot_i = 0
	_item_i = 0
	_item_scroll = 0
	_popup.hide()
	_root.show()
	_refresh()


func close() -> void:
	is_open = false
	_root.hide()
	_popup.hide()
	get_tree().paused = false


func _can_open() -> bool:
	return not Dialogue.is_open and not Transition.busy and not get_tree().paused \
		and get_tree().current_scene is GridRoom


# --- Entrada -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		return
	if not is_open:
		if event.is_action_pressed("menu") and _can_open():
			get_viewport().set_input_as_handled()
			open()
		return
	# Com um texto na caixa de diálogo, quem responde é ela.
	if Dialogue.is_open:
		return
	get_viewport().set_input_as_handled()
	if Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed("move_up"):
		_move(-1)
	elif event.is_action_pressed("move_down"):
		_move(1)
	elif event.is_action_pressed("interact"):
		_confirm()
	elif event.is_action_pressed("cancel") or event.is_action_pressed("menu"):
		_back()


func _move(delta: int) -> void:
	match _focus:
		Focus.SIDE:
			_tab = wrapi(_tab + delta, 0, TABS.size())
		Focus.SLOTS:
			_slot_i = wrapi(_slot_i + delta, 0, SLOT_ORDER.size())
		Focus.ITEMS:
			if not GameState.inventory.is_empty():
				_item_i = wrapi(_item_i + delta, 0, GameState.inventory.size())
		_:
			_popup_i = wrapi(_popup_i + delta, 0, _popup_entries.size())
	_refresh()


func _confirm() -> void:
	match _focus:
		Focus.SIDE:
			_focus = Focus.SLOTS if _tab == 0 else Focus.ITEMS
		Focus.SLOTS:
			_open_slot_pick()
		Focus.ITEMS:
			if not GameState.inventory.is_empty():
				_open_item_actions()
		_:
			var entry: Dictionary = _popup_entries[_popup_i]
			entry.on_select.call()
	_refresh()


func _back() -> void:
	match _focus:
		Focus.SIDE:
			close()
			return
		Focus.SLOTS, Focus.ITEMS:
			_focus = Focus.SIDE
		Focus.SLOT_PICK:
			_close_popup(Focus.SLOTS)
		Focus.ITEM_ACTIONS:
			_close_popup(Focus.ITEMS)
		Focus.ITEM_HAND:
			_open_item_actions()
	_refresh()


# --- Ações ---------------------------------------------------------------------

func _selected_item() -> ItemData:
	if GameState.inventory.is_empty():
		return null
	return GameState.get_item(GameState.inventory[_item_i].id)


## Lista de itens do inventário que cabem no slot (+ Desequipar).
func _open_slot_pick() -> void:
	var slot: ItemData.Slot = SLOT_ORDER[_slot_i]
	var entries := []
	var seen := {}
	for entry in GameState.inventory:
		var data := GameState.get_item(entry.id)
		if data and data.can_equip_in(slot) and not seen.has(data.id):
			seen[data.id] = true
			entries.append(_entry(data.display_name, true, func():
				GameState.equip(data.id, slot)
				_close_popup(Focus.SLOTS)))
	if GameState.get_equipped(slot):
		entries.append(_entry("Desequipar", true, func():
			GameState.unequip(slot)
			_close_popup(Focus.SLOTS)))
	if entries.is_empty():
		entries.append(_entry("(nada para equipar)", false, func(): pass))
	_show_popup(entries, Focus.SLOT_PICK, Vector2(250, 140))


## Usar/Ler, Equipar (apagado se não der) e Voltar.
func _open_item_actions() -> void:
	var data := _selected_item()
	var entries := []
	if data.can_read():
		entries.append(_entry("Ler", true, func(): await Dialogue.say(data.read_lines)))
	else:
		entries.append(_entry("Usar", true, func(): await Dialogue.say(["Não dá para usar isso agora."])))
	entries.append(_entry("Equipar", data.is_equippable(), func(): _equip_from_items(data)))
	entries.append(_entry("Voltar", true, func(): _close_popup(Focus.ITEMS)))
	_show_popup(entries, Focus.ITEM_ACTIONS, Vector2(420, 40))


func _equip_from_items(data: ItemData) -> void:
	if not data.is_equippable():
		await Dialogue.say(["Isso não pode ser equipado."])
		return
	if data.slots.size() == 1:
		GameState.equip(data.id, data.slots[0])
		_close_popup(Focus.ITEMS)
		return
	# Mais de um slot possível (ex: faca): pergunta qual mão.
	var entries := []
	for slot in data.slots:
		var label: String = ItemData.SLOT_NAMES[slot]
		var current := GameState.get_equipped(slot)
		if current:
			label += " (%s)" % current.display_name
		entries.append(_entry(label, true, func():
			GameState.equip(data.id, slot)
			_close_popup(Focus.ITEMS)))
	_show_popup(entries, Focus.ITEM_HAND, Vector2(420, 40))


func _entry(text: String, enabled: bool, on_select: Callable) -> Dictionary:
	return {"text": text, "enabled": enabled, "on_select": on_select}


func _show_popup(entries: Array, focus: Focus, pos: Vector2) -> void:
	_popup_entries = entries
	_popup_i = 0
	_focus = focus
	var width := 200.0
	for e in entries:
		width = maxf(width, e.text.length() * 12 + 48)
	_popup.position = pos
	_popup.size = Vector2(minf(width, 640 - pos.x - 8), entries.size() * ROW_H + 16)
	_popup.show()


func _close_popup(back_to: Focus) -> void:
	_popup.hide()
	_popup_entries = []
	_focus = back_to


func _on_data_changed() -> void:
	if GameState.inventory.is_empty():
		_item_i = 0
	else:
		_item_i = clampi(_item_i, 0, GameState.inventory.size() - 1)
	if is_open:
		_refresh()


# --- Desenho ---------------------------------------------------------------------

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_side = _window(Rect2(8, 8, 164, 76))
	_content = _window(Rect2(180, 8, 452, 344))
	_popup = _window(Rect2(420, 40, 200, 100))
	_popup.hide()


func _window(rect: Rect2) -> Panel:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.04, 0.92)
	style.set_border_width_all(2)
	style.border_color = BORDER
	style.anti_aliasing = false
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	return panel


func _label(parent: Control, text: String, pos: Vector2, color := TEXT, width := 0.0) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_color_override("font_color", color)
	if width > 0.0:
		label.custom_minimum_size = Vector2(width, 0)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Linha com cursor: "> texto" no item ativo da lista com foco.
func _row_text(text: String, selected: bool, focused: bool) -> String:
	return ("> " if selected and focused else "  ") + text


func _refresh() -> void:
	_draw_side()
	if _tab == 0:
		_draw_character()
	else:
		_draw_items()
	_draw_popup()


func _draw_side() -> void:
	_clear(_side)
	for i in TABS.size():
		var selected := i == _tab
		var color := TEXT if selected else DIM
		_label(_side, _row_text(TABS[i], selected, _focus == Focus.SIDE), Vector2(8, 8 + i * ROW_H), color)


func _draw_character() -> void:
	_clear(_content)
	var portrait := TextureRect.new()
	portrait.texture = PORTRAIT
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.position = Vector2(16, 16)
	portrait.size = Vector2(96, 96)
	_content.add_child(portrait)
	_label(_content, GameState.PLAYER_NAME, Vector2(128, 18))
	_label(_content, "HP", Vector2(128, 52), DIM)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.12, 0.09, 0.09)
	bar_bg.position = Vector2(160, 60)
	bar_bg.size = Vector2(170, 10)
	_content.add_child(bar_bg)
	var bar := ColorRect.new()
	bar.color = HP_COLOR
	bar.position = bar_bg.position
	bar.size = Vector2(170.0 * GameState.hp / maxf(1, GameState.max_hp), 10)
	_content.add_child(bar)
	_label(_content, "%d/%d" % [GameState.hp, GameState.max_hp], Vector2(342, 52))
	_label(_content, "Equipamento", Vector2(16, 128), TITLE)
	for i in SLOT_ORDER.size():
		var slot: ItemData.Slot = SLOT_ORDER[i]
		var y := 158 + i * ROW_H
		var selected := i == _slot_i and _focus in [Focus.SLOTS, Focus.SLOT_PICK]
		var focused := _focus == Focus.SLOTS
		_label(_content, _row_text(ItemData.SLOT_NAMES[slot], selected, focused), Vector2(12, y),
			TEXT if selected else DIM)
		var item := GameState.get_equipped(slot)
		_label(_content, item.display_name if item else "—", Vector2(200, y), TEXT if item else DIM)


func _draw_items() -> void:
	_clear(_content)
	var inv := GameState.inventory
	if inv.is_empty():
		_label(_content, "Nada.", Vector2(16, 16), DIM)
		return
	# Rolagem simples: mantém o selecionado visível.
	if _item_i < _item_scroll:
		_item_scroll = _item_i
	elif _item_i >= _item_scroll + VISIBLE_ITEMS:
		_item_scroll = _item_i - VISIBLE_ITEMS + 1
	var focused := _focus == Focus.ITEMS
	for row in range(_item_scroll, mini(inv.size(), _item_scroll + VISIBLE_ITEMS)):
		var data := GameState.get_item(inv[row].id)
		var y := 10 + (row - _item_scroll) * ITEM_ROW_H
		var selected := row == _item_i and _focus != Focus.SIDE
		_label(_content, ">" if selected and focused else " ", Vector2(10, y + 6))
		var icon := TextureRect.new()
		icon.texture = data.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.position = Vector2(28, y)
		icon.size = Vector2(32, 32)
		_content.add_child(icon)
		_label(_content, data.display_name, Vector2(70, y + 6), TEXT if selected else DIM)
		if inv[row].count > 1:
			_label(_content, "x%d" % inv[row].count, Vector2(396, y + 6), DIM)
	var line := ColorRect.new()
	line.color = BORDER
	line.position = Vector2(12, 222)
	line.size = Vector2(428, 2)
	_content.add_child(line)
	var sel := _selected_item()
	var text := sel.description
	if sel.type == ItemData.Type.ARMA:
		text += "\nAtaque: %d" % sel.attack
	_label(_content, text, Vector2(16, 232), TEXT, 420)


func _draw_popup() -> void:
	_clear(_popup)
	if not _popup.visible:
		return
	for i in _popup_entries.size():
		var entry: Dictionary = _popup_entries[i]
		var selected := i == _popup_i
		var color := TEXT if selected else DIM
		if not entry.enabled:
			color = DISABLED
		_label(_popup, _row_text(entry.text, selected, true), Vector2(8, 8 + i * ROW_H), color)
