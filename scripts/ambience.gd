extends Node3D

## Life in the air: gulls over the shore, drifting seeds by day and sparks of
## light in the grass at night.

const GULLS := 14

var _motes: CPUParticles3D
var _bloom := true
var _flies: CPUParticles3D


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Flora.gull()
	mm.instance_count = GULLS
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in GULLS:
		var at := Vector3(rng.randf_range(-30, 34), rng.randf_range(9, 19), rng.randf_range(22, 52))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 0.95)), at))
		mm.set_instance_custom_data(i, Color(rng.randf_range(7, 17), rng.randf_range(0.3, 0.5) * (1 if i % 2 else -1), rng.randf_range(0.6, 2.0), rng.randf()))
	var birds := MultiMeshInstance3D.new()
	birds.multimesh = mm
	birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	birds.custom_aabb = AABB(Vector3(-60, 0, -10), Vector3(130, 40, 100))
	add_child(birds)
	_motes = _drift(46, 0.035, [Color(1.0, 0.95, 0.8, 0.0), Color(1.0, 0.95, 0.8, 0.55), Color(1.0, 0.95, 0.8, 0.0)], 3.2)
	_flies = _drift(22, 0.07, [Color(0.8, 1.0, 0.35, 0.0), Color(0.8, 1.0, 0.35, 0.9), Color(0.8, 1.0, 0.35, 0.0)], 0.9)


func _drift(amount: int, size: float, colors: Array, tall: float) -> CPUParticles3D:
	var p := Structures._particles(Vector3.ZERO, amount, 7.0, size, true, colors, [1.0, 1.0])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, tall, 11)
	p.direction = Vector3(1, 0.1, 0.3)
	p.spread = 60.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.45
	add_child(p)
	return p


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var outside := not Indoors.holds(cam.global_position)
	var t := GameClock.time_of_day
	var bloom := GameClock.season() < GameClock.AUTUMN
	if bloom != _bloom:
		_bloom = bloom
		get_tree().set_group("flowers", "visible", bloom)
	var day := t > 0.27 and t < 0.76
	var clear: bool = Sound.rain < 0.1
	var warm := GameClock.snow() < 0.2
	_motes.emitting = outside and day and clear and warm
	_flies.emitting = outside and not day and clear and GameClock.season() == GameClock.SUMMER
	_motes.visible = outside
	_flies.visible = outside
	var at := cam.global_position - cam.global_basis.z * 8.0
	_motes.global_position = at
	_flies.global_position = Vector3(at.x, cam.global_position.y - 1.6, at.z)
