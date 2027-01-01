extends OmniLight3D

var _base := 0.0
var _t := randf() * 10.0
var _next := 0.0


func _ready() -> void:
	_base = light_energy


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.05 if Mats.plain else 0.0
	# In bright day a torch lights nothing, yet costs as much as at night.
	var dim := 1.0
	if Mats.plain and not Indoors.holds(global_position):
		dim = 1.0 - smoothstep(0.15, 0.45, GameClock.sun())
	visible = dim > 0.02
	if visible:
		light_energy = _base * dim * (0.85 + 0.1 * sin(_t * 11.0) + 0.08 * sin(_t * 23.0 + 1.0))
