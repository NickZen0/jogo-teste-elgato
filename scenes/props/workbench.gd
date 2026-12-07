extends Prop
## Bancada ao lado da cama (metade do abajur). Abre o placeholder da bancada.
## A metade do relógio é outro objeto: BedroomClock.

const PANEL := preload("res://scenes/ui/workbench_placeholder.tscn")


func _on_interacted() -> void:
	var panel := PANEL.instantiate()
	get_tree().root.add_child(panel)
	await panel.closed
