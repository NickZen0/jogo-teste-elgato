extends Node2D
## Personagem que anda em grid com as ações move_up/down/left/right.
## Segurar a tecla faz ela continuar andando, uma célula por vez.
## Apertar "interact" pede para examinar a célula à frente (sinal).
## Andar contra algo bloqueado emite bumped (uma vez por toque).

signal moved(cell: Vector2i)
signal interact_requested(cell: Vector2i)
signal bumped(cell: Vector2i)

const TILE_SIZE := 16
const NO_CELL := Vector2i(-99999, -99999)
## Linha da folha de sprites para cada direção.
const DIR_ROW := {
	Vector2i.DOWN: 0,
	Vector2i.LEFT: 1,
	Vector2i.RIGHT: 2,
	Vector2i.UP: 3,
}

## Tempo (s) para atravessar uma célula.
@export var step_time := 0.2

## Célula atual no grid (em células, não pixels).
var cell := Vector2i.ZERO
## Para onde ela está olhando.
var facing := Vector2i.DOWN
## Quem instancia o player define isto: func(cell: Vector2i) -> bool.
## Se ficar vazio, qualquer célula é andável.
var is_walkable: Callable

var _moving := false
var _left_foot := false
## Última célula em que ela esbarrou; só esbarra de novo depois de soltar a
## direção, andar ou virar para outro lado.
var _bump_cell := NO_CELL
## Depois de aparecer numa cena, só esbarra quando a direção for solta uma vez
## (senão, segurar ↑ ao entrar por uma porta já a faria voltar).
var _bump_locked := false

@onready var sprite: Sprite2D = $Sprite


func place_at(new_cell: Vector2i) -> void:
	cell = new_cell
	position = Vector2(cell * TILE_SIZE)
	_bump_locked = true


func face(dir: Vector2i) -> void:
	facing = dir
	_set_frame(0)


func _process(_delta: float) -> void:
	if _moving or not _can_act():
		return
	var dir := _read_direction()
	if dir == Vector2i.ZERO:
		_bump_cell = NO_CELL
		_bump_locked = false
		return
	_try_move(dir)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not _moving and _can_act():
		get_viewport().set_input_as_handled()
		interact_requested.emit(cell + facing)


func _can_act() -> bool:
	return not Dialogue.is_open and not Transition.busy and not get_tree().paused


func _read_direction() -> Vector2i:
	# Uma direção por vez (sem diagonal).
	if Input.is_action_pressed("move_up"):
		return Vector2i.UP
	if Input.is_action_pressed("move_down"):
		return Vector2i.DOWN
	if Input.is_action_pressed("move_left"):
		return Vector2i.LEFT
	if Input.is_action_pressed("move_right"):
		return Vector2i.RIGHT
	return Vector2i.ZERO


func _try_move(dir: Vector2i) -> void:
	facing = dir
	var target := cell + dir
	if is_walkable.is_valid() and not is_walkable.call(target):
		# Bloqueado: só vira para aquele lado (como no RPG Maker).
		_set_frame(0)
		if target != _bump_cell and not _bump_locked:
			_bump_cell = target
			bumped.emit(target)
		return
	_bump_cell = NO_CELL
	cell = target
	_moving = true
	# Ciclo passo A / parada / passo B / parada.
	_left_foot = not _left_foot
	_set_frame(1 if _left_foot else 2)
	var tween := create_tween()
	tween.tween_property(self, "position", Vector2(cell * TILE_SIZE), step_time)
	tween.parallel().tween_callback(_set_frame.bind(0)).set_delay(step_time * 0.5)
	tween.finished.connect(_on_step_finished)


func _on_step_finished() -> void:
	_moving = false
	moved.emit(cell)


func _set_frame(column: int) -> void:
	sprite.frame = DIR_ROW[facing] * sprite.hframes + column
