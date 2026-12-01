extends Node2D
## Herramienta temporal: recorre los tres niveles, salidas, jefe y capturas.

const SHOT_DIR := "C:/Users/johan/AppData/Local/Temp/opencode/shots/flow/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	var mon := Node.new()
	mon.set_script(load("res://scripts/verify_monitor.gd"))
	get_tree().root.add_child.call_deferred(mon)


func _process(_delta: float) -> void:
	pass
