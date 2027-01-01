extends Node3D

## Showers that roll in on some days; also drives storms at sea.

@export var environment_path: NodePath

## -1 follows the calendar; otherwise the scene sets how hard it rains.
var forced := -1.0
var rain := 0.0
var _wet := 0.0
var _drops := CPUParticles3D.new()
var _env: Environment


func _ready() -> void:
	add_to_group("weather")
	_env = (get_node(environment_path) as WorldEnvironment).environment
	var q := QuadMesh.new()
	q.size = Vector2(0.014, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.82, 0.9, 0.34)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	_drops.mesh = q
	_drops.amount = 650
	_drops.lifetime = 0.75
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(13, 1, 13)
	_drops.direction = Vector3(0.1, -1, 0)
	_drops.spread = 1.5
	_drops.initial_velocity_min = 15.0
	_drops.initial_velocity_max = 19.0
	_drops.gravity = Vector3.ZERO
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.visibility_aabb = AABB(Vector3(-16, -16, -16), Vector3(32, 32, 32))
	_drops.emitting = false
	add_child(_drops)


## Roughly every third day brings a shower of a few hours.
func _due() -> float:
	if forced >= 0.0:
		return forced
	if not SaveGame.active:
		return 0.0
	var h := hash(GameClock.day * 7919 + 13) % 1000
	if GameClock.day == 0 or h > 420:
		return 0.0
	var start := 0.3 + (h % 97) / 97.0 * 0.45
	var t := GameClock.time_of_day
	return smoothstep(start, start + 0.02, t) * (1.0 - smoothstep(start + 0.16, start + 0.19, t))


func _process(delta: float) -> void:
	rain = move_toward(rain, _due(), delta * 0.25)
	var cam := get_viewport().get_camera_3d()
	var outside := cam != null and cam.global_position.y < 200.0
	_drops.emitting = rain > 0.05 and outside
	_drops.visible = outside
	if cam:
		_drops.global_position = cam.global_position + Vector3.UP * 7.0 - cam.global_basis.z * 5.0
	_env.fog_density = lerpf(0.0038, 0.011, rain) if outside else 0.0
	# Ground takes a while to soak and longer to dry.
	_wet = move_toward(_wet, rain, delta * (0.12 if rain > _wet else 0.02))
	RenderingServer.global_shader_parameter_set("wetness", _wet)
	Sound.rain = rain * (1.0 if outside else 0.35)
