class_name WarmUp
extends Node3D

## The browser builds the drawing program of a material the first time it comes
## into view, and the game stands still for that long: up to half a second on
## a turn of the head. Here every material is shown once, a speck before the
## lens while the title is up, so that all is built before the first step.

const AT_ONCE := 6

var _left: Array = []
var _box := BoxMesh.new()
var _shown: Array[Node] = []
var _lamp := OmniLight3D.new()
var _seen := {}


static func start(scene: Node) -> void:
	var w := WarmUp.new()
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	scene.add_child(w)


func _ready() -> void:
	_box.size = Vector3.ONE * 0.002
	_lamp.omni_range = 3.0
	_lamp.light_energy = 0.02
	add_child(_lamp)
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		var many := g is MultiMeshInstance3D or g is CPUParticles3D
		var mesh: Mesh = null
		if g is MultiMeshInstance3D:
			mesh = g.multimesh.mesh if g.multimesh else null
		elif g is CPUParticles3D or g is MeshInstance3D:
			mesh = g.mesh
		_note(g.material_override, many)
		if mesh:
			for i in mesh.get_surface_count():
				_note((g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)), many)
	for m: Variant in Mats.known():
		_note(m as Material, false)
		_note(m as Material, true)


func _note(m: Material, many: bool) -> void:
	while m:
		var key: Variant = _key(m, many)
		if not _seen.has(key):
			_seen[key] = true
			_left.append([m, many])
		m = m.next_pass


## Materials that end up as the same program count as one.
func _key(m: Material, many: bool) -> Variant:
	if m is ShaderMaterial:
		return [m.shader, many]
	if m is BaseMaterial3D:
		return [m.transparency, m.blend_mode, m.cull_mode, m.shading_mode, m.diffuse_mode, m.specular_mode, m.normal_enabled, m.emission_enabled, m.rim_enabled, m.uv1_triplanar, m.uv1_world_triplanar, m.vertex_color_use_as_albedo, m.vertex_color_is_srgb, m.billboard_mode, m.billboard_keep_scale, m.ao_enabled, m.backlight_enabled, m.no_depth_test, m.disable_receive_shadows, m.texture_filter, m.texture_repeat, m.proximity_fade_enabled, m.distance_fade_mode, m.heightmap_enabled, m.clearcoat_enabled, m.grow, m.particles_anim_loop, m.emission_operator, m.metallic_texture_channel, m.roughness_texture_channel, m.depth_draw_mode, m.fixed_size, m.use_point_size, many]
	return [m, many]


func _process(_delta: float) -> void:
	for n in _shown:
		n.queue_free()
	_shown.clear()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _left.is_empty():
		queue_free()
		return
	global_position = cam.global_position - cam.global_basis.z * 0.6
	for i in mini(AT_ONCE, _left.size()):
		var e: Array = _left.pop_back()
		# In the lamp's light, and out of it: each is a program of its own.
		for lit: bool in [true, false]:
			var g: GeometryInstance3D
			if e[1]:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.mesh = _box
				mm.instance_count = 1
				mm.set_instance_transform(0, Transform3D())
				g = MultiMeshInstance3D.new()
				g.multimesh = mm
			else:
				g = MeshInstance3D.new()
				g.mesh = _box
			g.material_override = e[0]
			g.extra_cull_margin = 0.05
			add_child(g)
			g.global_position = global_position + (Vector3.ZERO if lit else -cam.global_basis.z * 6.0)
			_shown.append(g)
