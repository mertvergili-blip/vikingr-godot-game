extends Node3D

## Gentle movement of a moored ship.

var _t := 0.0
@onready var _y := position.y
@onready var _sea: ShaderMaterial = get_node("../../Terrain/Water").material_override


func _process(delta: float) -> void:
	_t += delta
	position.y = _y + sin(_t * 0.9) * 0.06
	rotation.z = sin(_t * 0.7) * 0.02
	rotation.x = sin(_t * 0.55 + 1.0) * 0.012
	Structures.keep_dry(self, _sea)
