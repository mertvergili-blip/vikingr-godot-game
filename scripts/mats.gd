class_name Mats

## Shared, cached materials and mesh helpers for the procedural world.

const TEX := "res://assets/textures/"

static var _cache: Dictionary = {}
## Phones skip the fine surface maps, too small to see there.
## Known from the first moment, before anyone loads the big pictures.
static var plain := DisplayServer.is_touchscreen_available() or OS.has_environment("VIKINGR_TOUCH")


static func tex(file: String) -> Texture2D:
	return load(TEX + file)


static func known() -> Array:
	return _cache.values()


static func go_plain() -> void:
	plain = true
	for m: Material in _cache.values():
		var s := m as StandardMaterial3D
		if s and s.ao_enabled:
			s.ao_enabled = false
			s.roughness_texture = null
			s.roughness = 0.92


static func textured(base: String, tint := Color.WHITE, uv_scale := 1.0, triplanar := false) -> StandardMaterial3D:
	var key := "%s%s%s%s" % [base, tint, uv_scale, triplanar]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex(base + ".jpg")
		m.albedo_color = tint
		if ResourceLoader.exists(TEX + base + "_n.jpg"):
			m.normal_enabled = true
			m.normal_texture = tex(base + "_n.jpg")
			m.normal_scale = 0.8
		m.roughness = 0.92
		m.vertex_color_use_as_albedo = true
		# Red holds shade in the creases, green how dull each spot is.
		if not plain and ResourceLoader.exists(TEX + base + "_orm.jpg"):
			m.roughness = 1.0
			m.roughness_texture = tex(base + "_orm.jpg")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.ao_enabled = true
			m.ao_texture = tex(base + "_orm.jpg")
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.ao_light_affect = 0.45
		m.metallic_specular = 0.4
		m.uv1_scale = Vector3.ONE * uv_scale
		m.uv1_triplanar = triplanar
		_cache[key] = m
	return _cache[key]


## Sheet laid out in metres: one tile covers `size` across and down.
static func sheet(base: String, tint: Color, size: Vector2) -> StandardMaterial3D:
	var key := "sheet%s%s" % [base, tint]
	if not _cache.has(key):
		var m: StandardMaterial3D = textured(base, tint).duplicate()
		m.uv1_scale = Vector3(1.0 / size.x, 1.0 / size.y, 1.0)
		_cache[key] = m
	return _cache[key]


static func flat(color: Color, roughness := 0.9, metallic := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "flat%s%s%s%s" % [color, roughness, metallic, glow]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic = metallic
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_cache[key] = m
	return _cache[key]


## Mud, soot, moss and rain streaks, laid over whatever is there.
static func grime() -> StandardMaterial3D:
	if not _cache.has("grime"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex("grime.png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		m.metallic_specular = 0.1
		_cache["grime"] = m
	return _cache["grime"]


static func snow() -> ShaderMaterial:
	if not _cache.has("snow"):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/snow_cap.gdshader")
		m.set_shader_parameter("noise_tex", tex("noise.jpg"))
		_cache["snow"] = m
	return _cache["snow"]


## Finished blanket of snow, drawn only while there is any.
static func snow_cap(kit: MeshKit) -> MeshInstance3D:
	var mi := instance(kit.commit(), false)
	mi.set_script(load("res://scripts/snow_cap.gd"))
	return mi


static func foliage(file: String, tint := Color.WHITE, sway := 0.06, reach := 0.0) -> ShaderMaterial:
	var key := "fol%s%s%s%s" % [file, tint, sway, reach]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/foliage.gdshader")
		m.set_shader_parameter("tex", tex(file))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("reach", reach)
		m.set_shader_parameter("turns", {"birch.png": 1.0, "far_birch.png": 1.0, "tuft.png": 0.6, "fern.png": 0.55}.get(file, 0.0))
		m.set_shader_parameter("bright", 1.45 if file in ["birch.png", "far_birch.png"] else 1.0)
		m.set_shader_parameter("sinks", 1.0 if file in ["tuft.png", "fern.png"] else 0.0)
		_cache[key] = m
	return _cache[key]


static func instance(mesh: Mesh, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
