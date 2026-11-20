extends SceneTree
func _init() -> void:
	var save_script := load("res://autoload/save_service.gd")
	quit(0 if save_script != null else 1)
