class_name Mats

## Shared, cached materials and mesh helpers for the procedural world.

const TEX := "res://assets/textures/"

static var _cache: Dictionary = {}


static func tex(file: String) -> Texture2D:
	return load(TEX + file)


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
		m.metallic_specular = 0.25
		m.uv1_scale = Vector3.ONE * uv_scale
		m.uv1_triplanar = triplanar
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


static func foliage(file: String, tint := Color.WHITE, sway := 0.06) -> ShaderMaterial:
	var key := "fol%s%s%s" % [file, tint, sway]
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/foliage.gdshader")
		m.set_shader_parameter("tex", tex(file))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("sway", sway)
		_cache[key] = m
	return _cache[key]


static func instance(mesh: Mesh, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
