extends SceneTree
func _init():
    var script = load('res://ui/app.gd')
    if script == null:
        print('Failed to load app.gd')
    else:
        print('Loaded app.gd successfully')
    quit()
