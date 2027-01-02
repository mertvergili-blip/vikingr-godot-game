extends Node3D

## Showers that roll in on some days; also drives storms at sea.

@export var environment_path: NodePath

## -1 follows the calendar; otherwise the scene sets how hard it rains.
var forced := -1.0
var rain := 0.0
var _wet := 0.0
var _drops := CPUParticles3D.new()
var _flakes := CPUParticles3D.new()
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
	var f := QuadMesh.new()
	f.size = Vector2(0.05, 0.05)
	var fm := m.duplicate() as StandardMaterial3D
	fm.albedo_color = Color(0.95, 0.97, 1.0, 0.85)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var dot := GradientTexture2D.new()
	dot.width = 16
	dot.height = 16
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.gradient = Gradient.new()
	dot.gradient.offsets = PackedFloat32Array([0.0, 0.45, 0.95])
	dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	fm.albedo_texture = dot
	# None right in front of the eyes.
	fm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	fm.distance_fade_min_distance = 1.0
	fm.distance_fade_max_distance = 4.0
	f.material = fm
	_flakes.mesh = f
	_flakes.amount = 420
	_flakes.lifetime = 5.0
	_flakes.preprocess = 5.0
	_flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flakes.emission_box_extents = Vector3(13, 1, 13)
	_flakes.direction = Vector3(0.25, -1, 0.1)
	_flakes.spread = 18.0
	_flakes.initial_velocity_min = 1.3
	_flakes.initial_velocity_max = 2.4
	_flakes.gravity = Vector3.ZERO
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flakes.visibility_aabb = AABB(Vector3(-18, -16, -18), Vector3(36, 32, 36))
	_flakes.emitting = false
	add_child(_flakes)


## Roughly every third day brings a shower of a few hours.
func _due() -> float:
	if forced >= 0.0:
		return forced
	if not SaveGame.active:
		return 0.0
	var h := hash(GameClock.day * 7919 + 13) % 1000
	if GameClock.day == 0 or h > (800 if GameClock.is_winter() else 420):
		return 0.0
	var start := 0.3 + (h % 97) / 97.0 * 0.45
	var t := GameClock.time_of_day
	return smoothstep(start, start + 0.02, t) * (1.0 - smoothstep(start + 0.16, start + 0.19, t))


## A standing fog, as on the eastern coast.
var mist := 0.0


func _process(delta: float) -> void:
	rain = move_toward(rain, _due(), delta * 0.25)
	var cam := get_viewport().get_camera_3d()
	var outside := cam != null and not Indoors.holds(cam.global_position)
	var frozen := forced < 0.0 and GameClock.snow() > 0.15
	_drops.emitting = rain > 0.05 and outside and not frozen
	_drops.visible = outside and not frozen
	_flakes.emitting = rain > 0.05 and outside and frozen
	_flakes.visible = outside and frozen
	if cam:
		_flakes.global_position = cam.global_position + Vector3.UP * 5.0 - cam.global_basis.z * 5.0
		_drops.global_position = cam.global_position + Vector3.UP * 7.0 - cam.global_basis.z * 5.0
	_env.fog_density = lerpf(0.0038, 0.011, rain) + mist if outside else 0.0
	# Ground takes a while to soak and longer to dry.
	_wet = move_toward(_wet, 0.0 if frozen else rain, delta * (0.12 if rain > _wet else 0.02))
	RenderingServer.global_shader_parameter_set("wetness", _wet)
	Sound.rain = 0.0 if frozen else rain * (1.0 if outside else 0.35)
