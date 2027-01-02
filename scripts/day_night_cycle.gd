extends DirectionalLight3D

## Drives sun/moon, sky dome, fog and ambient light from GameClock.

@export var environment_path: NodePath

## [sky top, horizon, light color, light energy, ambient energy]
const DAY := [Color(0.20, 0.38, 0.60), Color(0.66, 0.74, 0.80), Color(1.0, 0.93, 0.80), 1.25, 0.72]
const FROST := [Color(0.42, 0.53, 0.66), Color(0.80, 0.84, 0.88), Color(0.96, 0.95, 0.95), 0.66, 0.55]
const GOLD := [Color(0.24, 0.31, 0.48), Color(0.90, 0.62, 0.42), Color(1.0, 0.62, 0.34), 1.15, 0.5]
const NIGHT := [Color(0.015, 0.03, 0.075), Color(0.07, 0.11, 0.18), Color(0.50, 0.64, 0.95), 1.0, 2.3]

var _sky: MeshInstance3D
var _sky_mat := ShaderMaterial.new()
var _env: Environment
var _water: ShaderMaterial
## The same sky in a form that lights the world and shows in reflections.
var _light_sky := ShaderMaterial.new()
var _lit_at := -1.0
var _ambient := 0.5


func _ready() -> void:
	_env = (get_node(environment_path) as WorldEnvironment).environment
	_sky_mat.shader = load("res://assets/shaders/sky.gdshader")
	# The far fells belong to Norway; England is low.
	if owner and owner.name == &"England":
		_sky_mat.set_shader_parameter("ranges", 0.16)
	# Drawn before any other see-through surface, or it paints over open water.
	_sky_mat.render_priority = -128
	_sky_mat.set_shader_parameter("noise_tex", Mats.tex("noise.jpg"))
	var dome := SphereMesh.new()
	dome.radius = 700.0
	dome.height = 1400.0
	dome.radial_segments = 32
	dome.rings = 24
	dome.material = _sky_mat
	_sky = Mats.instance(dome, false)
	_sky.top_level = true
	add_child(_sky)
	_set_look()
	get_parent().add_child.call_deferred(preload("res://scripts/ambience.gd").new())
	GameClock.time_changed.connect(_on_time_changed)
	_on_time_changed(GameClock.time_of_day)


## Sky light, haze towards the sun, glow and the final colour balance.
func _set_look() -> void:
	_light_sky.shader = load("res://assets/shaders/light_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _light_sky
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.fog_sun_scatter = 0.22
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 0.92
	_env.glow_hdr_scale = 2.0
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.06
	_env.adjustment_saturation = 0.96
	# Cool shadows, warm lights.
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	g.colors = PackedColorArray([Color(0.008, 0.014, 0.026), Color(0.235, 0.25, 0.262), Color(0.72, 0.70, 0.668), Color(1.0, 0.985, 0.94)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	_env.adjustment_color_correction = ramp


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		_sky.global_position = cam.global_position
		# Walls of a room throw firelight around; eyes take a moment.
		var want := maxf(_ambient, 0.55) * 1.7 if Indoors.holds(cam.global_position) else _ambient
		_env.ambient_light_energy = lerpf(_env.ambient_light_energy, want, 1.0 - exp(-7.0 * delta))
		# Behind a shut door neither the sun nor the village need be drawn.
		var shut := Indoors.sealed(cam.global_position)
		visible = not shut
		if not cam.has_meta("far"):
			cam.set_meta("far", cam.far)
		cam.far = minf(26.0, cam.get_meta("far")) if shut else cam.get_meta("far")


func _mix(a: Array, b: Array, t: float) -> Array:
	var out := []
	for i in a.size():
		out.append(lerp(a[i], b[i], t))
	return out


func _on_time_changed(time_of_day: float) -> void:
	if not is_inside_tree():
		return
	var elevation := GameClock.sun() * 62.0
	var night := elevation < 0.0
	var dark := smoothstep(0.0, 14.0, -elevation)
	var look: Array
	if night:
		look = _mix(GOLD, NIGHT, smoothstep(0.0, 14.0, -elevation))
	else:
		look = _mix(GOLD, _mix(DAY, FROST, GameClock.snow()), smoothstep(4.0, 26.0, elevation))
	# At night the same light plays the moon, so it must stay above the horizon.
	var lit := maxf(absf(elevation), 5.0)
	rotation_degrees = Vector3(-lit, lerpf(-65.0, 65.0, GameClock.sky_progress()) + 200.0, 0.0)
	light_color = look[2]
	light_energy = look[3] * smoothstep(0.0, 5.0, absf(elevation)) + 0.02
	_ambient = look[4] * lerpf(1.2, 1.7, dark)
	# Rebuilding the light from the sky costs a little, so only when it moved.
	if absf(time_of_day - _lit_at) > (0.02 if Mats.plain else 0.005):
		_lit_at = time_of_day
		# Eyes get used to the dark, so moonlight is lifted a little.
		_light_sky.set_shader_parameter("top", (look[0] as Color).lightened(0.16 * dark))
		_light_sky.set_shader_parameter("horizon", (look[1] as Color).lightened(0.16 * dark))
		_light_sky.set_shader_parameter("sun_color", look[2])
		_light_sky.set_shader_parameter("sun_dir", global_transform.basis.z)
		_light_sky.set_shader_parameter("night", dark)
	_env.fog_light_color = (look[1] as Color).lerp(look[0], 0.15)
	_sky_mat.set_shader_parameter("top", look[0])
	_sky_mat.set_shader_parameter("horizon", look[1])
	_sky_mat.set_shader_parameter("sun_color", look[2])
	_sky_mat.set_shader_parameter("sun_dir", global_transform.basis.z)
	_sky_mat.set_shader_parameter("night", smoothstep(0.0, 14.0, -elevation))
	if _water == null:
		var w := get_node_or_null("../Terrain/Water") as MeshInstance3D
		_water = w.material_override if w else null
	if _water:
		var b := clampf(look[3] * 0.75 + 0.1, 0.25, 1.0)
		_water.set_shader_parameter("sky_color", (look[1] as Color).lerp(look[0], 0.45))
		_water.set_shader_parameter("deep", Color(0.03, 0.10, 0.13) * b)
		_water.set_shader_parameter("shallow", Color(0.13, 0.30, 0.29) * b)
