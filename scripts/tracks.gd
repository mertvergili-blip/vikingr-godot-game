class_name Tracks
extends Node3D

## Footprints in snow and wet earth, and the snow kicked up by quick feet.

const COUNT := 110
const LAST := 70.0

static var current: Tracks

var _mesh := MultiMesh.new()
var _next := 0
var _age := PackedFloat32Array()
var _tone := PackedColorArray()
var _puffs: Array[CPUParticles3D] = []
var _tick := 0.0


func _ready() -> void:
	current = self
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.15, 0.33)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _sole()
	m.roughness = 1.0
	m.render_priority = -1
	quad.material = m
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.mesh = quad
	_mesh.instance_count = COUNT
	_age.resize(COUNT)
	_age.fill(LAST)
	_tone.resize(COUNT)
	for i in COUNT:
		_mesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
		_mesh.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	add_child(mi)
	for i in 4:
		var p := Structures._particles(Vector3.ZERO, 9, 0.55, 0.10, false, [Color(0.95, 0.97, 1.0, 0.75), Color(0.95, 0.97, 1.0, 0.0)], [0.6, 1.3])
		p.one_shot = true
		p.emitting = false
		p.preprocess = 0.0
		p.explosiveness = 0.95
		p.direction = Vector3.UP
		p.spread = 60.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 1.7
		p.gravity = Vector3(0, -5, 0)
		add_child(p)
		_puffs.append(p)


func _exit_tree() -> void:
	if current == self:
		current = null


## Heel and sole with soft edges.
static func _sole() -> ImageTexture:
	var img := Image.create(32, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 32:
			var u := (x - 15.5) / 15.5
			var v := (y - 31.5) / 31.5
			var front := Vector2(u / 0.80, (v + 0.38) / 0.56).length()
			var heel := Vector2(u / 0.62, (v - 0.62) / 0.33).length()
			var a := maxf(smoothstep(1.05, 0.72, front), smoothstep(1.05, 0.70, heel))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## A foot came down at `at`, heading `yaw`, at `speed`.
func step(at: Vector3, yaw: float, left: bool, speed: float, size := 1.0) -> void:
	var terrain: Node = get_node_or_null("../Terrain")
	if terrain == null or Indoors.holds(at):
		return
	var y: float = terrain.get_height(at.x, at.z)
	# Not on planks, steps or in the water.
	if y < 0.12 or at.y > y + 0.42:
		return
	var snow: float = GameClock.snow()
	var mud: float = smoothstep(0.35, 0.75, terrain.path_amount(at.x, at.z))
	var tone := Color(0.05, 0.035, 0.025, 0.20 * mud)
	if snow > 0.25:
		tone = Color(0.24, 0.30, 0.42, 0.62 * snow * (1.0 - 0.7 * mud))
		if speed > 3.2 and mud < 0.6:
			var p := _puffs[_next % _puffs.size()]
			p.position = Vector3(at.x, y + 0.05, at.z)
			p.restart()
	if tone.a < 0.05:
		return
	var n := Vector3(terrain.get_height(at.x - 0.15, at.z) - terrain.get_height(at.x + 0.15, at.z), 0.3, terrain.get_height(at.x, at.z - 0.15) - terrain.get_height(at.x, at.z + 0.15)).normalized()
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := ahead.cross(n).normalized()
	ahead = n.cross(side).normalized()
	var flip := -1.0 if left else 1.0
	var b := Basis(side * size * flip, n, -ahead * size)
	_mesh.set_instance_transform(_next, Transform3D(b, Vector3(at.x, y + 0.022, at.z) + ahead * 0.06))
	_mesh.set_instance_color(_next, tone)
	_tone[_next] = tone
	_age[_next] = 0.0
	_next = (_next + 1) % COUNT


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 0.5:
		return
	for i in COUNT:
		if _age[i] < LAST:
			_age[i] += _tick
			var c := _tone[i]
			c.a *= 1.0 - smoothstep(LAST * 0.5, LAST, _age[i])
			_mesh.set_instance_color(i, c)
	_tick = 0.0
