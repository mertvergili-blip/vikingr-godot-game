extends Node

## Lighter drawing for phones and tablets. Starts modest, then gives up
## sharpness step by step while the picture stays below MIN_FPS.

const MIN_FPS := 40.0
const LOWEST := 0.5

var _time := 0.0
var _frames := 0


func _ready() -> void:
	var view := get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED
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
		sun.directional_shadow_max_distance = 38.0
	var ground := scene.get_node_or_null("Terrain/MeshInstance3D") as MeshInstance3D
	if ground and ground.material_override is ShaderMaterial:
		(ground.material_override as ShaderMaterial).set_shader_parameter("bumps", false)
	# Every other tuft of grass, and only near the hero.
	var green := scene.get_node_or_null("Vegetation")
	if green:
		for c in green.get_children():
			var tufts := c as MultiMeshInstance3D
			if tufts and tufts.visibility_range_end > 0.0:
				tufts.visibility_range_end = minf(tufts.visibility_range_end, 40.0)
				tufts.multimesh.visible_instance_count = tufts.multimesh.instance_count / 2


func _process(delta: float) -> void:
	# A long gap means the page was hidden or loading, not that drawing is slow.
	if delta > 0.5:
		_time = 0.0
		_frames = 0
		return
	_time += delta
	_frames += 1
	if _time < 2.0:
		return
	var view := get_viewport()
	if _frames / _time < MIN_FPS and view.scaling_3d_scale > LOWEST:
		view.scaling_3d_scale = maxf(view.scaling_3d_scale - 0.1, LOWEST)
	elif _frames / _time < MIN_FPS * 0.75:
		# Last thing to go: the glow around lights.
		var world := get_tree().current_scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if world:
			world.environment.glow_enabled = false
	_time = 0.0
	_frames = 0
