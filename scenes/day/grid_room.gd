@tool
class_name GridRoom
extends Node2D
## Base dos cômodos em grid (quarto, corredor...).
## Cada cômodo herda deste script e só devolve o seu mapa em get_map().
## O chão e as paredes são pintados no TileMapLayer a partir do texto
## (@tool: o cômodo também aparece no editor).
##   X = escuro (borda)   T = topo da parede   W = papel de parede
##   B = papel de parede com rodapé   . = chão de madeira   R = tapete
## Os objetos ficam em Room/Objects. Cada um (Prop) diz que células ocupa.
##
## Estrutura esperada da cena:
##   Room (Node2D) / Floor (TileMapLayer)
##   Room / Objects (Node2D, y_sort) / Player / Camera (Camera2D)

const TILE_SIZE := 16
## Espaço extra (px do mundo) embaixo, para a caixa de diálogo não cobrir o chão.
const DIALOGUE_MARGIN := 46

## Coluna de cada tile no atlas tiles.png (gerado por tools/gen_sprites.py).
const T_FLOOR := [0, 1, 0, 1, 0, 1, 0, 1, 0, 2, 1]
const T_FLOOR_SHADOW := [3, 4]
const T_WALL := [5, 5, 5, 6, 7]
const T_WALL_BASE := [8, 8, 9]
const T_TOP := 10
const T_DARK := 11
const T_RUG := 12

## Onde ela aparece se a cena abrir sem vir de uma porta (F5/F6).
@export var player_start := Vector2i(2, 5)
@export var player_start_facing := Vector2i.DOWN

var _props_by_cell := {}

@onready var room: Node2D = $Room
@onready var floor_layer: TileMapLayer = $Room/Floor
@onready var objects: Node2D = $Room/Objects
@onready var player: Node2D = $Room/Objects/Player
@onready var camera: Camera2D = $Room/Objects/Player/Camera


## Sobrescreva: o mapa do cômodo, uma String por linha.
func get_map() -> Array[String]:
	return []


func _ready() -> void:
	_paint_map()
	if Engine.is_editor_hint():
		return
	_register_props()
	player.is_walkable = is_walkable
	player.interact_requested.connect(_on_player_interact_requested)
	player.bumped.connect(_on_player_bumped)
	_place_player()
	_fit_camera()


func is_walkable(cell: Vector2i) -> bool:
	var data := floor_layer.get_cell_tile_data(cell)
	if data == null or data.get_custom_data("solid"):
		return false
	var prop: Prop = _props_by_cell.get(cell)
	return prop == null or not prop.solid


# --- Objetos e interação ---------------------------------------------------

func _register_props() -> void:
	_props_by_cell.clear()
	for child in objects.get_children():
		if child is Prop:
			for cell in child.get_grid_cells():
				_props_by_cell[cell] = child


func _interactable_at(cell: Vector2i) -> Interactable:
	var prop: Prop = _props_by_cell.get(cell)
	if prop == null:
		return null
	return prop.get_node_or_null("Interactable") as Interactable


func _on_player_interact_requested(cell: Vector2i) -> void:
	var interactable := _interactable_at(cell)
	if interactable:
		interactable.interact()


func _on_player_bumped(cell: Vector2i) -> void:
	var interactable := _interactable_at(cell)
	if interactable and interactable.on_touch:
		interactable.interact()


# --- Chegada e câmera --------------------------------------------------------

## Se veio por uma porta (Transition), aparece na frente da porta de chegada.
func _place_player() -> void:
	var spawn := Transition.take_spawn()
	if not spawn.is_empty():
		for child in objects.get_children():
			if child is Door and child.spawn_id == spawn:
				player.place_at(child.get_spawn_cell())
				player.face(child.exit_dir)
				return
		push_warning("GridRoom: nenhuma porta com spawn_id '%s'" % spawn)
	player.place_at(player_start)
	player.face(player_start_facing)


## Limites da câmera a partir do tamanho do mapa. Centraliza quando o mapa é
## menor que a tela e deixa espaço embaixo para a caixa de diálogo.
func _fit_camera() -> void:
	var map := get_map()
	var view := get_viewport_rect().size / camera.zoom
	var left := room.position.x
	var top := room.position.y
	var width := float(map[0].length() * TILE_SIZE)
	var height := float(map.size() * TILE_SIZE + DIALOGUE_MARGIN)
	if width < view.x:
		left -= (view.x - width) / 2.0
		width = view.x
	if height < view.y:
		top -= (view.y - height) / 2.0
		height = view.y
	camera.limit_left = floori(left)
	camera.limit_top = floori(top)
	camera.limit_right = floori(left + width)
	camera.limit_bottom = floori(top + height)
	camera.reset_smoothing()


# --- Mapa -----------------------------------------------------------------

func _paint_map() -> void:
	if floor_layer == null:
		return
	var map := get_map()
	floor_layer.clear()
	for y in map.size():
		var row := map[y]
		for x in row.length():
			var column := _tile_for(map, row[x], x, y)
			floor_layer.set_cell(Vector2i(x, y), 0, Vector2i(column, 0))


func _tile_for(map: Array[String], ch: String, x: int, y: int) -> int:
	# Variação "aleatória" mas sempre igual para a mesma célula.
	var h := absi(hash(Vector2i(x, y)))
	match ch:
		".":
			if y > 0 and map[y - 1][x] == "B":
				return T_FLOOR_SHADOW[h % T_FLOOR_SHADOW.size()]
			return T_FLOOR[h % T_FLOOR.size()]
		"R":
			return T_RUG
		"W":
			return T_WALL[h % T_WALL.size()]
		"B":
			return T_WALL_BASE[h % T_WALL_BASE.size()]
		"T":
			return T_TOP
	return T_DARK
