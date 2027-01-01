extends Interactable

## Farm plot: sow -> grows -> harvest.

enum State { EMPTY, GROWING, READY }

@export var grow_time := 40.0
@export var yield_amount := 8

var _state := State.EMPTY
var _grown := 0.0
var _frozen := false
var _crop: MultiMeshInstance3D
const W := 3.4
const L := 7.0


func _ready() -> void:
	add_to_group("source_wheat")
	work_clip = "Fixing_Kneeling"
	work_time = 1.5
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(W, 2, L)
	cs.shape = shape
	add_child(cs)

	var kit := MeshKit.new()
	for i in 5:
		var x := -W * 0.5 + 0.34 + i * 0.68
		kit.tube(Mats.textured("dirt", Color(0.75, 0.68, 0.62)), [Vector3(x, -0.12, -L * 0.5), Vector3(x, -0.06, -L * 0.5 + 0.3), Vector3(x, -0.06, L * 0.5 - 0.3), Vector3(x, -0.12, L * 0.5)], [0.05, 0.3, 0.3, 0.05], 10, 0.5)
	add_child(Mats.instance(kit.commit()))
	# Snow settles into the furrows.
	var snow := MeshKit.new()
	snow.quad(Mats.snow(), [Vector3(-W * 0.5, 0.13, L * 0.5), Vector3(-W * 0.5, 0.13, -L * 0.5), Vector3(W * 0.5, 0.13, -L * 0.5), Vector3(W * 0.5, 0.13, L * 0.5)], [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)])
	add_child(Mats.snow_cap(snow))

	var xf: Array = []
	for i in 5:
		for k in 13:
			var at := Vector3(-W * 0.5 + 0.34 + i * 0.68 + sin(k * 9.1 + i) * 0.08, 0.14, -L * 0.5 + 0.5 + k * 0.5)
			xf.append(Transform3D(Basis(Vector3.UP, k * 2.4 + i).scaled(Vector3.ONE * (0.9 + 0.2 * sin(k * 3.7 + i * 5.0))), at))
	_crop = Flora.multimesh(Flora.tuft("wheat.png", 1.15, Color.WHITE, 0.09), xf)
	_crop.material_override = Mats.foliage("wheat.png", Color.WHITE, 0.09).duplicate()
	add_child(_crop)
	_refresh()


func _process(delta: float) -> void:
	# Frost takes whatever is still standing.
	if GameClock.is_winter() != _frozen:
		_frozen = not _frozen
		if _frozen and _state != State.EMPTY:
			_state = State.EMPTY
		_refresh()
	if _state == State.GROWING:
		_grown = minf(_grown + delta / grow_time, 1.0)
		if _grown >= 1.0:
			_state = State.READY
		_refresh()


func _refresh() -> void:
	_crop.visible = _state != State.EMPTY
	_crop.scale.y = lerpf(0.12, 1.0, _grown)
	(_crop.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.36, 0.62, 0.32).lerp(Color(0.92, 0.86, 0.76), smoothstep(0.55, 1.0, _grown)))
	match _state:
		State.EMPTY:
			prompt_text = "Toprak donmuş, baharı bekle" if _frozen else "Buğday ek"
			work_sound = "dig"
			reaches = 2
			grasp = func(who: Node3D, n: int) -> Vector3: return at_hand(who, global_position, 0.12, 0.3 * n - 0.15)
			held = Callable()
		State.READY:
			prompt_text = "Hasat et"
			work_sound = "harvest"
			reaches = 3
			grasp = func(who: Node3D, n: int) -> Vector3: return at_hand(who, global_position, 0.42, 0.22 * (n - 1))
			held = _sheaf
		_: prompt_text = "Büyüyor  %%%d" % int(_grown * 100)


static func _sheaf() -> Node3D:
	var kit := MeshKit.new()
	var straw := Mats.flat(Color(0.82, 0.66, 0.32), 0.9)
	var ear := Mats.flat(Color(0.90, 0.72, 0.36), 0.9)
	for i in 9:
		var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(float(i)) * 0.014
		var top := out * 3.0 + Vector3(0, 0.38 + 0.03 * sin(i * 3.1), 0)
		kit.tube(straw, [out * 1.6 - Vector3(0, 0.20, 0), out, top], [0.004, 0.004, 0.003], 4)
		kit.tube(ear, [top, top + Vector3(0, 0.04, 0) + out * 0.3, top + Vector3(0, 0.10, 0) + out], [0.005, 0.012, 0.002], 5)
	return Mats.instance(kit.commit())


func get_state() -> Array:
	return [_state, _grown]


func set_state(saved: Array) -> void:
	_state = int(saved[0]) as State
	_grown = float(saved[1])
	_refresh()


func can_interact() -> bool:
	return _state != State.GROWING and not _frozen


func interact(_player: Node) -> void:
	if _state == State.EMPTY:
		_state = State.GROWING
		_grown = 0.0
		SaveGame.request()
	elif _state == State.READY:
		_state = State.EMPTY
		gain("wheat", yield_amount + 4 * Perks.tools["sickle"])
	_refresh()
