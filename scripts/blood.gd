class_name Blood
extends Node3D

## Blood on the ground: drops, splashes and slow pools. One of these lives in
## every scene where somebody has bled. Turned off in the menu, nothing of it
## is ever drawn.

const DROPS := 150
const LAST := 240.0
const POOLS := 7

## Set by the menu and kept with the other settings.
static var shown := true

var _mesh := MultiMesh.new()
var _next := 0
var _age := PackedFloat32Array()
var _tone := PackedColorArray()
var _tick := 0.0
var _pools: Array = []
var _terrain: Node


static func of(node: Node) -> Blood:
	var scene := node.get_tree().current_scene
	var b := scene.get_node_or_null("Blood") as Blood
	if b == null:
		b = Blood.new()
		b.name = "Blood"
		scene.add_child(b)
	return b


static func clear(node: Node) -> void:
	var b := node.get_tree().current_scene.get_node_or_null("Blood")
	if b:
		b.name = "OldBlood"
		b.queue_free()


func _ready() -> void:
	_terrain = get_node_or_null("../Terrain")
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _splash()
	m.roughness = 0.5
	m.metallic_specular = 0.2
	m.render_priority = -1
	quad.material = m
	_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_mesh.use_colors = true
	_mesh.mesh = quad
	_mesh.instance_count = DROPS
	_age.resize(DROPS)
	_age.fill(LAST)
	_tone.resize(DROPS)
	for i in DROPS:
		_mesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
		_mesh.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 400, 400))
	add_child(mi)


static var _blot: ImageTexture

## One blot with flecks thrown out round it.
static func _splash() -> ImageTexture:
	if _blot:
		return _blot
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots: Array = []
	for i in 7:
		var a := i * 0.9 + rng.randf_range(-0.3, 0.3)
		spots.append([Vector2(cos(a), sin(a)) * rng.randf_range(0.10, 0.26), rng.randf_range(0.16, 0.26)])
	for i in 15:
		var a := rng.randf() * TAU
		var far := rng.randf_range(0.48, 0.92)
		spots.append([Vector2(cos(a), sin(a)) * far, rng.randf_range(0.025, 0.075) * (1.3 - far * 0.6)])
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2((x - 31.5) / 31.5, (y - 31.5) / 31.5)
			var a := 0.0
			for s: Array in spots:
				a = maxf(a, smoothstep(1.12, 0.78, p.distance_to(s[0]) / s[1]))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	_blot = ImageTexture.create_from_image(img)
	return _blot


## The floor under `at`: earth, or the planks of a deck or a hall.
func _floor(at: Vector3) -> float:
	var y: float = _terrain.get_height(at.x, at.z) if _terrain else -INF
	if at.y > y + 0.9:
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at - Vector3.UP * 3.0, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			return maxf(y, hit.position.y)
	return y


func _up(x: float, z: float, y: float) -> Vector3:
	if _terrain == null or y > _terrain.get_height(x, z) + 0.1:
		return Vector3.UP
	return Vector3(_terrain.get_height(x - 0.15, z) - _terrain.get_height(x + 0.15, z), 0.3, _terrain.get_height(x, z - 0.15) - _terrain.get_height(x, z + 0.15)).normalized()


## One blot on the ground below `at`, `size` metres across.
func drop(at: Vector3, size: float, stretch := Vector3.ZERO) -> void:
	if not shown:
		return
	var y := _floor(at)
	# The sea keeps nothing.
	if y < 0.05 or y == -INF:
		return
	var n := _up(at.x, at.z, y)
	var yaw := atan2(stretch.x, stretch.z) if stretch.length() > 0.1 else randf() * TAU
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	var side := ahead.cross(n).normalized()
	ahead = n.cross(side).normalized()
	var long := 1.0 + clampf(stretch.length() * 0.35, 0.0, 1.2)
	_mesh.set_instance_transform(_next, Transform3D(Basis(side * size, n, -ahead * size * long), Vector3(at.x, y + 0.014 + 0.012 * randf() + size * 0.02, at.z)))
	var tone := Color(0.105, 0.006, 0.004, randf_range(0.84, 0.97))
	_mesh.set_instance_color(_next, tone)
	_tone[_next] = tone
	_age[_next] = 0.0
	_next = (_next + 1) % DROPS


## A blow lands: red in the air, and on the ground where it comes down.
func burst(at: Vector3, way: Vector3, force: float) -> void:
	if not shown:
		return
	var flat := (way * Vector3(1, 0, 1)).normalized()
	var p := Structures._particles(at, 12 if Mats.plain else 20, 0.55, 0.055, false, [Color(0.36, 0.015, 0.010, 1.0), Color(0.30, 0.012, 0.008, 1.0), Color(0.22, 0.01, 0.006, 0.0)], [1.0, 0.55])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.94
	p.direction = (flat + Vector3.UP * 0.45).normalized()
	p.spread = 34.0
	p.initial_velocity_min = 0.8 + force
	p.initial_velocity_max = 2.0 + force * 2.2
	p.gravity = Vector3(0, -9.8, 0)
	p.emitting = true
	add_child(p)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	var count := clampi(int(1.0 + force * 1.6), 1, 6)
	get_tree().create_timer(0.30).timeout.connect(func() -> void:
		for i in count:
			var far := flat.rotated(Vector3.UP, randf_range(-0.55, 0.55)) * randf_range(0.15, 0.45 + force * 0.5)
			drop(at + far, randf_range(0.12, 0.26) + force * 0.05, far))


## Spreads for `time` seconds to `size` metres across, then dries.
func pool(at: Vector3, size: float, time := 6.0) -> void:
	if not shown:
		return
	var y := _floor(at)
	if y < 0.08 or y == -INF:
		return
	if _pools.size() >= POOLS:
		(_pools.pop_front()[0] as Node).queue_free()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/blood_pool.gdshader")
	mat.render_priority = -1
	mat.set_shader_parameter("seed", randf() * 40.0)
	var mi := MeshInstance3D.new()
	mi.mesh = lie(_terrain, Vector3(at.x, y, at.z), Vector2(size, size) * 1.3, 0.0, 7)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(at.x, y + 0.020, at.z)
	var grow := create_tween()
	grow.tween_method(func(k: float) -> void: mat.set_shader_parameter("grown", k), 0.08, 1.0, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_pools.append([mi, mat, 0.0])


## A sheet that follows the ground round `at`, in its own space.
static func lie(terrain: Node, at: Vector3, size: Vector2, yaw: float, cells: int) -> ArrayMesh:
	var earth: bool = terrain != null and at.y < terrain.get_height(at.x, at.z) + 0.15
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in cells + 1:
		for i in cells + 1:
			var uv := Vector2(float(i) / cells, float(j) / cells)
			var p := Vector3((uv.x - 0.5) * size.x, 0, (uv.y - 0.5) * size.y)
			var w := p.rotated(Vector3.UP, yaw)
			if earth:
				p.y = terrain.get_height(at.x + w.x, at.z + w.z) - at.y
			st.set_uv(uv)
			st.add_vertex(p)
	for j in cells:
		for i in cells:
			var a := j * (cells + 1) + i
			for v: int in [a, a + 1, a + cells + 2, a, a + cells + 2, a + cells + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


func _process(delta: float) -> void:
	_tick += delta
	if _tick < 0.5:
		return
	for i in DROPS:
		if _age[i] < LAST:
			_age[i] += _tick
			var old := _age[i] / LAST
			var c := _tone[i].lerp(Color(0.045, 0.012, 0.007, _tone[i].a * 0.85), smoothstep(0.05, 0.35, old))
			c.a *= 1.0 - smoothstep(0.7, 1.0, old)
			_mesh.set_instance_color(i, c)
	for p: Array in _pools.duplicate():
		p[2] += _tick
		(p[1] as ShaderMaterial).set_shader_parameter("dry", smoothstep(20.0, 120.0, p[2]))
		(p[1] as ShaderMaterial).set_shader_parameter("fade", 1.0 - smoothstep(LAST * 1.2, LAST * 1.5, p[2]))
		if p[2] > LAST * 1.5:
			(p[0] as Node).queue_free()
			_pools.erase(p)
	_tick = 0.0


# --- On weapons ----------------------------------------------------------

## Blood on the working end of a weapon, 0..1; it stays until it is wiped.
static func smear(weapon: Node3D, amount: float, from := 0.1, to := 0.9) -> void:
	if weapon == null:
		return
	if not shown:
		amount = 0.0
	var all := weapon.find_children("*", "MeshInstance3D", true, false)
	if weapon is MeshInstance3D:
		all.append(weapon)
	for m: MeshInstance3D in all:
		var coat := m.material_overlay as ShaderMaterial
		if amount <= 0.0:
			m.material_overlay = null
			continue
		if coat == null:
			coat = ShaderMaterial.new()
			coat.shader = load("res://assets/shaders/gore_coat.gdshader")
			coat.set_shader_parameter("from", from)
			coat.set_shader_parameter("to", to)
			m.material_overlay = coat
		coat.set_shader_parameter("amount", maxf(amount, float(coat.get_meta("amount", 0.0))))
		coat.set_meta("amount", maxf(amount, float(coat.get_meta("amount", 0.0))))
