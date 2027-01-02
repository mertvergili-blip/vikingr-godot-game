class_name Eye
extends Node

## Tells the shaders where the camera is, in every pass: while shadows are
## drawn their own idea of the camera is the sun.


static func open(parent: Node) -> void:
	if not parent.has_node("Eye"):
		var e := Eye.new()
		e.name = "Eye"
		e.process_mode = Node.PROCESS_MODE_ALWAYS
		e.process_priority = 1000
		parent.add_child(e)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		RenderingServer.global_shader_parameter_set("eye_pos", cam.global_position)
