extends Node
## Estado global do jogo. Registrado como autoload com o nome "GameState".
## Guarda: dia atual, fragmentos, personagem (nome/HP), inventário,
## equipamentos, flags da história e as tarefas do dia.
## Como é autoload, tudo isso se mantém ao trocar de cena.
## (Salvar/carregar e itens da bancada entram em passos futuros.)

signal day_changed(day: int)
signal fragment_changed(night: int, obtained: bool)
signal tasks_changed
signal inventory_changed
signal equipment_changed
signal hp_changed(hp: int, max_hp: int)

const TOTAL_NIGHTS := 3
const ITEMS_DIR := "res://data/items/%s.tres"

const PLAYER_NAME := "Filha"
const START_MAX_HP := 20
## Equipamento inicial: slot (ItemData.Slot) → id do item.
const START_EQUIPMENT := {ItemData.Slot.ROUPA: "vestido_velho"}

var current_day: int = 1
## Um bool por noite: true = fragmento conquistado.
var fragments: Array[bool] = []
var hp := START_MAX_HP
var max_hp := START_MAX_HP
## Itens carregados: [{"id": String, "count": int}, ...] (na ordem em que foram pegos).
var inventory: Array[Dictionary] = []
## Slot (ItemData.Slot) → id do item equipado ("" = vazio).
var equipment: Dictionary = {}
## Flags da história e das tarefas (ex: "tarefa_planta": true).
var flags: Dictionary = {}
## Tarefas do dia: [{"id": String, "description": String, "done": bool}, ...]
var tasks: Array[Dictionary] = []

var _item_cache := {}


func _ready() -> void:
	reset()


func reset() -> void:
	current_day = 1
	fragments.clear()
	fragments.resize(TOTAL_NIGHTS)
	fragments.fill(false)
	hp = START_MAX_HP
	max_hp = START_MAX_HP
	inventory.clear()
	equipment.clear()
	for slot in ItemData.Slot.values():
		equipment[slot] = START_EQUIPMENT.get(slot, "")
	flags.clear()
	tasks.clear()


# --- Dia -----------------------------------------------------------------

func advance_day() -> void:
	current_day += 1
	day_changed.emit(current_day)


# --- Fragmentos ------------------------------------------------------------

## night começa em 1 (noite 1, 2, 3).
func set_fragment(night: int, obtained: bool) -> void:
	var i := night - 1
	if i < 0 or i >= TOTAL_NIGHTS:
		push_error("GameState: noite inválida %d" % night)
		return
	fragments[i] = obtained
	fragment_changed.emit(night, obtained)


func fragment_count() -> int:
	return fragments.count(true)


func has_all_fragments() -> bool:
	return fragment_count() == TOTAL_NIGHTS


# --- Personagem --------------------------------------------------------------

func set_hp(value: int) -> void:
	hp = clampi(value, 0, max_hp)
	hp_changed.emit(hp, max_hp)


# --- Itens -------------------------------------------------------------------

## Carrega o ItemData pelo id (data/items/<id>.tres). null se não existir.
func get_item(item_id: String) -> ItemData:
	if item_id.is_empty():
		return null
	if not _item_cache.has(item_id):
		var path := ITEMS_DIR % item_id
		_item_cache[item_id] = load(path) if ResourceLoader.exists(path) else null
		if _item_cache[item_id] == null:
			push_error("GameState: item '%s' não existe em %s" % [item_id, path])
	return _item_cache[item_id]


func add_item(item_id: String, count: int = 1) -> void:
	var data := get_item(item_id)
	if data == null:
		return
	if data.stackable:
		for entry in inventory:
			if entry.id == item_id:
				entry.count += count
				inventory_changed.emit()
				return
		inventory.append({"id": item_id, "count": count})
	else:
		for i in count:
			inventory.append({"id": item_id, "count": 1})
	inventory_changed.emit()


func remove_item(item_id: String, count: int = 1) -> bool:
	for i in inventory.size():
		var entry: Dictionary = inventory[i]
		if entry.id == item_id:
			entry.count -= count
			if entry.count <= 0:
				inventory.remove_at(i)
			inventory_changed.emit()
			return true
	return false


func has_item(item_id: String) -> bool:
	return inventory.any(func(entry): return entry.id == item_id)


# --- Equipamentos ----------------------------------------------------------

func get_equipped(slot: ItemData.Slot) -> ItemData:
	return get_item(equipment.get(slot, ""))


## O item precisa estar no inventário. Sai do inventário; o que estava no
## slot volta para ele.
func equip(item_id: String, slot: ItemData.Slot) -> bool:
	var data := get_item(item_id)
	if data == null or not data.can_equip_in(slot) or not has_item(item_id):
		return false
	remove_item(item_id)
	var old: String = equipment.get(slot, "")
	if not old.is_empty():
		add_item(old)
	equipment[slot] = item_id
	equipment_changed.emit()
	return true


func unequip(slot: ItemData.Slot) -> void:
	var old: String = equipment.get(slot, "")
	if old.is_empty():
		return
	equipment[slot] = ""
	add_item(old)
	equipment_changed.emit()


# --- Flags -------------------------------------------------------------------

func set_flag(flag_name: String, value: Variant = true) -> void:
	flags[flag_name] = value


func get_flag(flag_name: String, default: Variant = false) -> Variant:
	return flags.get(flag_name, default)


# --- Tarefas do dia --------------------------------------------------------

## Recebe [[id, descrição], ...] e começa todas como não concluídas.
func set_tasks(list: Array) -> void:
	tasks.clear()
	for entry in list:
		tasks.append({"id": entry[0], "description": entry[1], "done": false})
	tasks_changed.emit()


func complete_task(task_id: String) -> void:
	for task in tasks:
		if task.id == task_id:
			task.done = true
	tasks_changed.emit()
