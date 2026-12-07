class_name Door
extends Prop
## Porta ou passagem. Confere as travas (filhos ConditionLock), depois:
## - com target_scene: troca de cena com fade, aparecendo na porta target_spawn;
## - sem target_scene: mostra not_implemented_lines.
## spawn_id/exit_dir: quem chega por esta porta aparece na célula exit_dir à
## frente dela, olhando nessa direção.

@export_file("*.tscn") var target_scene := ""
@export var target_spawn := ""
@export var spawn_id := ""
@export var exit_dir := Vector2i.DOWN
@export_multiline var not_implemented_lines: Array[String] = ["Ainda não implementado."]


func _on_interacted() -> void:
	var lock := ConditionLock.first_closed(self)
	if lock:
		await Dialogue.say(lock.locked_lines)
		return
	if target_scene.is_empty():
		await Dialogue.say(not_implemented_lines)
		return
	Transition.change_scene(target_scene, target_spawn)


## Célula onde a personagem aparece ao chegar por esta porta.
func get_spawn_cell() -> Vector2i:
	return get_anchor_cell() + exit_dir
