extends Node

## Lighter drawing for phones and tablets. Starts modest, then gives up
## sharpness step by step while the picture stays below MIN_FPS.

const MIN_FPS := 40.0
const LOWEST := 0.5
## Well above this there is strength left for a sharper picture.
const EASY := 56.0
const SHARPEST := 1.0

var _time := 0.0
var _frames := 0
## Easy spells in a row, and whether sharpening has once been too much.
var _calm := 0
var _ceiling := SHARPEST
var _check := 0.0


func _ready() -> void:
	var view := get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED
	# People and animals lose detail a little sooner with distance.
	view.mesh_lod_threshold = 3.0
	view.scaling_3d_scale = clampf(640.0 / maxf(get_window().size.y, 1.0), LOWEST, 1.0)
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	Mats.go_plain()
	_lighten.call_deferred()


func _lighten() -> void:
	var scene := get_tree().current_scene
	var sun := scene.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 30.0
	# The glow takes eight passes over the whole picture for very little.
	var world := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world:
		world.environment.glow_enabled = false
	# Pots, stools and fence rails need no shadow of their own.
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null and m.mesh and m.get_aabb().get_longest_axis_size() * m.global_basis.get_scale().x < 2.6:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# People are a handful of dots beyond this, and every one is a body to bend.
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if m.skin and m.visibility_range_end == 0.0:
			m.visibility_range_end = 72.0
	var ground := scene.get_node_or_null("Terrain/MeshInstance3D") as MeshInstance3D
	if ground:
		# No hill throws its shadow within the thirty metres that have any.
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ground and ground.material_override is ShaderMaterial:
		(ground.material_override as ShaderMaterial).set_shader_parameter("bumps", false)
	var village := scene.get_node_or_null("Village")
	if village and village.has_method("fixed"):
		Joinery.join(village, village.fixed())
		Afar.watch(village, Vector2.ZERO, village.get_children().filter(func(n: Node) -> bool: return n.is_in_group("joined")))
	var cabin := scene.get_node_or_null("Cabin") as Node3D
	if cabin:
		Joinery.join(cabin, [cabin])
	get_tree().call_group("neighbours", "join_up")
	for part: String in ["Training", "Forge"]:
		if scene.has_node(part):
			for m: MeshInstance3D in scene.get_node(part).find_children("*", "MeshInstance3D", true, false):
				Joinery.fold(m)
	_forget_small(scene)
	# Every other tuft of grass, and only near the hero.
	var green := scene.get_node_or_null("Vegetation")
	if green:
		for c in green.get_children():
			var tufts := c as MultiMeshInstance3D
			if tufts and tufts.visibility_range_end > 0.0 and tufts.visibility_range_end < 80.0:
				tufts.visibility_range_end = minf(tufts.visibility_range_end, 40.0)
				tufts.multimesh.visible_instance_count = tufts.multimesh.instance_count / 2

	WarmUp.start(scene)


## A pail or a shield is a speck long before the edge of the village.
func _forget_small(scene: Node) -> void:
	for m: GeometryInstance3D in scene.find_children("*", "GeometryInstance3D", true, false):
		if m.visibility_range_end > 0.0 or m.visibility_range_begin > 0.0 or m is MultiMeshInstance3D or m.is_in_group("joined") or not (m is MeshInstance3D or m is CPUParticles3D):
			continue
		if m is MeshInstance3D and (m.skin or m.mesh == null or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY):
			continue
		if m is CPUParticles3D:
			m.visibility_range_end = 62.0
			continue
		var wide: float = m.get_aabb().get_longest_axis_size() * m.global_basis.get_scale().x
		if wide < 4.5:
			m.visibility_range_end = clampf(wide * 24.0, 26.0, 75.0)


func _process(delta: float) -> void:
	# A long gap means the page was hidden or loading, not that drawing is slow.
	if delta > 0.5:
		_time = 0.0
		_frames = 0
		return
	_time += delta
	_check -= delta
	if _check <= 0.0:
		_check = 0.4
		_trim_shadows()
	_frames += 1
	if _time < 2.0:
		return
	var view := get_viewport()
	# When only thirty are asked for, thirty are enough.
	var least := 25.0 if Engine.max_fps == 30 else MIN_FPS
	Heed.strain = clampf(Heed.strain + (0.35 if _frames / _time < least else -0.1), 1.0, 2.5)
	if _frames / _time < least and view.scaling_3d_scale > LOWEST:
		view.scaling_3d_scale = maxf(view.scaling_3d_scale - 0.1, LOWEST)
		_ceiling = view.scaling_3d_scale
		_calm = 0
	elif _frames / _time > EASY and view.scaling_3d_scale < _ceiling - 0.05:
		_calm += 1
		if _calm >= 3:
			_calm = 0
			view.scaling_3d_scale = minf(view.scaling_3d_scale + 0.1, _ceiling)
	elif _frames / _time < least * 0.75:
		# Then the shadows cast by the sun, and sharpness once more.
		var sun := get_tree().current_scene.get_node_or_null("Sun") as DirectionalLight3D
		if sun and sun.shadow_enabled:
			sun.shadow_enabled = false
		else:
			view.scaling_3d_scale = 0.4
	_time = 0.0
	_frames = 0


## Only people close by throw a shadow worth drawing.
func _trim_shadows() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for r: CharacterRig in get_tree().get_nodes_in_group("rigs"):
		r.shade(r.global_position.distance_to(cam.global_position) < 15.0)
