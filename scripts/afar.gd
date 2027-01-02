class_name Afar
extends Node

## A village seen from across the fjord: its many pieces give way to one mesh
## while the hero is far from it. Made for phones, after Joinery has run.

const FROM := 92.0
const BACK := 82.0

var _mid: Vector2
var _parts: Array = []
var _whole: MeshInstance3D
var _wait := 0.0
var _far := false


## parts: what stands still there, as MeshInstance3D.
static func watch(host: Node3D, mid: Vector2, parts: Array) -> void:
	if parts.is_empty():
		return
	var a := Afar.new()
	a._mid = mid
	a._parts = parts
	a._whole = Joinery.afar(host, parts)
	host.add_child(a)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := Vector2(cam.global_position.x, cam.global_position.z).distance_to(_mid)
	var far := d > (BACK if _far else FROM)
	if far == _far:
		return
	_far = far
	_whole.visible = far
	for m: MeshInstance3D in _parts:
		if is_instance_valid(m):
			m.visible = not far
