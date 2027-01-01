extends MeshInstance3D

## Snow on a roof costs nothing outside the winter.


func _ready() -> void:
	_look()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_look)
	add_child(t)


func _look() -> void:
	visible = GameClock.snow() > 0.05 and get_tree().current_scene != null and get_tree().current_scene.name == "Main"
