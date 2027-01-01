class_name Portrait
extends Control

## The hero's face in a braided ring. Rendered only when looks change.

const SIZE := 108.0

var _view := SubViewport.new()
var _rig: CharacterRig
var _pic := TextureRect.new()


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.size = Vector2i(216, 216)
	_view.own_world_3d = true
	_view.transparent_bg = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.11, 0.10, 0.09)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.66, 0.75)
	env.environment.ambient_light_energy = 0.55
	_view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 205, 0)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.5
	_view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24.0
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(-0.42, 1.72, -1.45), Vector3(0, 1.63, 0))
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type canvas_item;\nvoid fragment() { COLOR = texture(TEXTURE, UV); COLOR.a = 1.0 - smoothstep(0.485, 0.5, distance(UV, vec2(0.5))); }"
	_pic.material = mat
	_pic.texture = _view.get_texture()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.position = Vector2(9, 9)
	_pic.size = Vector2(SIZE - 18, SIZE - 18)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	var ring := TextureRect.new()
	ring.texture = load("res://assets/ui/ring.png")
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ring)


func refresh() -> void:
	if _rig:
		_rig.queue_free()
	_rig = CharacterRig.new()
	_view.add_child(_rig)
	_rig.setup(Hero.outfit())
	_rig.scale = Hero.build()
	_rig.position.y = (1.0 - Hero.build().y) * 1.65
	_rig.play("Idle")
	# A few frames so the first pose is in place.
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await get_tree().create_timer(0.4).timeout
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
