class_name Forge
extends Node3D

## Iron and what the smith makes of it. Ore lies in rusty pools in the woods
## and comes back after two days; an order left with Björn is done next day.

const POOLS := [Vector2(-22, -27), Vector2(27, -33), Vector2(44, -14), Vector2(-46, 12)]
const REFILL := 2
const DIG := 2
## good -> [name, what it does, costs, fame it takes]
const WORK := {
	"bearded": ["Sakallı balta", "+5 vuruş gücü", {"iron": 4, "wood": 3, "gold": 15}, 0],
	"broad": ["Geniş balta", "+10 vuruş, daha uzağa yetişir ama daha çok yorar", {"iron": 8, "wood": 4, "hide": 2, "gold": 40}, 50],
	"shield": ["Yuvarlak kalkan", "Darbeleri karşılar", {"wood": 6, "iron": 2, "hide": 1, "gold": 20}, 50],
	"rework": ["Silahını yeniden döv", "Örste sen döversin. İyi vurursan silahın daha iyi olur", {"iron": 2, "wood": 1}, 0],
	"rim": ["Kalkana demir çember", "Karşılanan darbe neredeyse hiç işlemez", {"iron": 4, "gold": 15}, 50],
}
const COLORS := {"red": ["Kırmızı", Color(1.5, 0.45, 0.35)], "blue": ["Mavi", Color(0.45, 1.05, 2.3)], "black": ["Siyah", Color(0.30, 0.29, 0.31)]}
const AXES := {"": [17.0, 0.0, 1.0], "bearded": [22.0, 0.0, 1.0], "broad": [27.0, 0.3, 1.25]}

var _terrain: Node
var _pools: Array = []
var _tick := 1.0


func _ready() -> void:
	add_to_group("forge")
	_terrain = get_node("../Terrain")
	_lay_pools.call_deferred()
	_lay_anvil.call_deferred()


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _lay_pools() -> void:
	# Trees are solid only after the first physics frames.
	for i in 3:
		await get_tree().physics_frame
	for i in POOLS.size():
		var at := _free_spot(POOLS[i])
		var pool := Node3D.new()
		add_child(pool)
		pool.global_position = _ground(at)
		get_tree().call_group("vegetation", "clear_house", Transform3D(Basis(), pool.position), Vector2(1.5, 1.5))
		pool.add_child(Mats.instance(_water(at, i), false))
		pool.add_child(Mats.instance(_reeds(at, i)))
		var ore := Mats.instance(_lumps(at, i))
		pool.add_child(ore)
		var hole := _pit(pool, at, i)
		var p := InteractPoint.create("Demir çıkar", 1.5, _dig.bind(i), 2.4)
		p.toil = "shovel"
		p.strokes = STROKES
		# The pit is dug at the edge, on the side towards the village.
		var way := Vector3(-at.x, 0, -at.y).normalized()
		p.stand = func(_who: Node3D, _n: int) -> Vector3:
			var s: Vector3 = hole[0].global_position + way * 0.74
			return Vector3(s.x, _terrain.get_height(s.x, s.z), s.z)
		p.spot = func(_who: Node3D, n: int) -> Vector3: return hole[0].global_position - Vector3.UP * (0.02 + 0.045 * n)
		p.stroke = _scoop.bind(i)
		p.available = func() -> bool: return fresh(i)
		pool.add_child(p)
		_pools.append([pool, ore, p, hole])
		_show_pit(i, 0.0 if fresh(i) else 1.0)


const STROKES := 6


## The hole, what comes out of it, and the lumps of ore in the heap.
func _pit(pool: Node3D, at: Vector2, i: int) -> Array:
	var way := Vector3(-at.x, 0, -at.y).normalized()
	var mid := way * (_edge(i, atan2(way.z, way.x)) + 0.25)
	var hole := Toil.pit(0.44)
	pool.add_child(hole)
	hole.position = _rel(at, mid.x, mid.z, 0.055)
	var n := Vector3(_rel(at, mid.x - 0.3, mid.z, 0).y - _rel(at, mid.x + 0.3, mid.z, 0).y, 0.6, _rel(at, mid.x, mid.z - 0.3, 0).y - _rel(at, mid.x, mid.z + 0.3, 0).y).normalized()
	hole.quaternion = Quaternion(Vector3.UP, n)
	# Thrown out to the left of whoever stands facing the water.
	var side := way.cross(Vector3.UP) * 0.86 + way * 0.10
	var heap := Toil.heap()
	pool.add_child(heap)
	heap.position = _rel(at, mid.x + side.x, mid.z + side.z, 0.0)
	var lumps := Node3D.new()
	heap.add_child(lumps)
	for k in 5:
		var l := _lump()
		lumps.add_child(l)
		l.position = Vector3(cos(k * 2.4) * 0.19, 0.20 + 0.02 * k, sin(k * 2.4) * 0.19)
		l.scale = Vector3.ONE * 1.25
	return [hole, heap, lumps]


func _show_pit(i: int, k: float) -> void:
	var hole: Array = _pools[i][3]
	var m: ShaderMaterial = hole[0].material_override
	hole[0].visible = k > 0.0
	m.set_shader_parameter("depth", 0.07 + 0.40 * k)
	m.set_shader_parameter("wide", 0.28 + 0.16 * k)
	m.set_shader_parameter("wet", smoothstep(0.45, 0.9, k))
	hole[1].visible = k > 0.0
	hole[1].scale = Vector3(0.35 + 0.65 * k, 0.2 + 0.8 * k, 0.35 + 0.65 * k)
	for c in 5:
		hole[2].get_child(c).visible = fresh(i) and k * STROKES >= c + 1.5


func _scoop(n: int, i: int) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var hole: Array = _pools[i][3]
	Sound.play_at("dig", hole[0].global_position, -3.0)
	create_tween().tween_method(func(k: float) -> void: _show_pit(i, k), float(n) / STROKES, (n + 1.0) / STROKES, 0.5)
	# And out over the edge, half a second later.
	await get_tree().create_timer(0.85, false).timeout
	if not is_inside_tree() or hero.get("_work") != _pools[i][2]:
		return
	Sound.play_at("harvest", hole[1].global_position, -12.0)
	var p := Structures._particles(Vector3.ZERO, 14, 0.55, 0.07, false, [Color(0.30, 0.18, 0.11), Color(0.28, 0.16, 0.10), Color(0.25, 0.15, 0.1, 0.0)], [1.0, 0.7])
	p.one_shot = true
	p.preprocess = 0.0
	p.explosiveness = 0.9
	p.direction = (hole[1].global_position - hole[0].global_position).normalized() + Vector3.UP * 0.1
	p.spread = 24.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, -8, 0)
	p.emitting = true
	add_child(p)
	p.global_position = hero.rig.tool_end()
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Open, fairly level ground near `p`, clear of trees, stones and targets.
func _free_spot(p: Vector2) -> Vector2:
	var ball := SphereShape3D.new()
	ball.radius = 2.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	q.exclude = [(_terrain as CollisionObject3D).get_rid()]
	for i in 60:
		var at := p + Vector2.from_angle(i * 2.4) * sqrt(float(i)) * 1.5
		q.transform.origin = _ground(at) + Vector3.UP
		if _terrain.slope(at.x, at.y) < 0.16 and _terrain.get_height(at.x, at.y) > 1.1 and get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return at
	return p


func _rel(at: Vector2, x: float, z: float, up: float) -> Vector3:
	return Vector3(x, _terrain.get_height(at.x + x, at.y + z) - _terrain.get_height(at.x, at.y) + up, z)


## Sweet water in the woods, where deer come to drink and blood washes off.
func spring(at: Vector2, i: int) -> Node3D:
	var root := Node3D.new()
	root.position = _ground(at)
	get_tree().call_group("vegetation", "clear_house", Transform3D(Basis(), root.position), Vector2(2.5, 2.5))
	root.add_child(Mats.instance(_water(at, i, true), false))
	root.add_child(Mats.instance(_reeds(at, i, true)))
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + i
	var stone := Mats.textured("rock", Color(0.85, 0.87, 0.84), 1.0, true)
	for k in 13:
		var a := rng.randf() * TAU
		var r := _edge(i, a) * rng.randf_range(0.92, 1.12)
		var s := rng.randf_range(0.10, 0.34)
		var c := _rel(at, cos(a) * r, sin(a) * r, -s * 0.25)
		kit.tube(stone, [c - Vector3(0, 0.05, 0), c + Vector3(0.02, s * 0.25, 0), c + Vector3(-0.02, s * 0.55, 0.02), c + Vector3(0, s * 0.70, 0)], [s * 0.95, s, s * 0.72, 0.01], 9)
	root.add_child(Mats.instance(kit.commit()))
	var wash := InteractPoint.create("Ellerini yıka", 2.6, func() -> void:
		get_tree().get_first_node_in_group("player").wipe(), 2.2, "Fixing_Kneeling")
	wash.work_sound = "splash"
	wash.available = func() -> bool: return get_tree().get_first_node_in_group("player").bloody()
	root.add_child(wash)
	return root


func _edge(i: int, a: float) -> float:
	return (1.75 if i >= 10 else 1.0) * (1.25 + 0.28 * sin(a * 2.0 + i) + 0.16 * sin(a * 5.0 + i * 2.0))


## A still, rusty puddle whose wet mud fades out into the grass.
func _water(at: Vector2, i: int, sweet := false) -> ArrayMesh:
	var mud := StandardMaterial3D.new()
	mud.albedo_texture = Mats.tex("dirt.jpg")
	mud.vertex_color_use_as_albedo = true
	mud.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mud.roughness = 1.0
	mud.metallic_specular = 0.05
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.22
	wet.metallic_specular = 0.35
	wet.render_priority = 1
	var soil := Color(0.46, 0.30, 0.17)
	var rust := Color(0.15, 0.062, 0.018)
	var deep := Color(0.06, 0.022, 0.010)
	var mid := Color(0.10, 0.034, 0.012)
	var rim := Color(0.28, 0.13, 0.04, 0.0)
	var lift := 0.05 if sweet else 0.0
	if sweet:
		soil = Color(0.62, 0.50, 0.34)
		deep = Color(0.012, 0.030, 0.030)
		mid = Color(0.020, 0.048, 0.045)
		rust = Color(0.05, 0.075, 0.060, 0.92)
		rim = Color(0.10, 0.10, 0.07, 0.0)
		wet.roughness = 0.12
	var mesh := ArrayMesh.new()
	# Rings as [share of the radius, height, colour].
	for layer: Array in [
		[mud, [[0.75, 0.035, soil], [1.12, 0.035, soil], [1.32, 0.030, Color(soil, 0.75)], [1.75, 0.025, Color(soil, 0.0)]]],
		[wet, [[0.0, 0.050 + lift, deep], [0.30, 0.050 + lift, deep], [0.55, 0.050 + lift, mid], [0.75, 0.050 + lift, mid], [0.90, 0.050 + lift * 0.6, rust], [1.06, 0.045, rim]]]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var n := 40
		for r in layer[1].size() - 1:
			for k in n:
				var c: Array = []
				for e: Array in [[k, r], [k + 1, r], [k + 1, r + 1], [k, r + 1]]:
					var a: float = TAU * e[0] / n
					var ring: Array = layer[1][e[1]]
					# The fading rim wanders more than the water does.
					var far: float = _edge(i, a) * ring[0] * (1.0 + 0.10 * sin(a * 9.0 + i) * smoothstep(1.0, 1.7, ring[0]))
					c.append([_rel(at, cos(a) * far, sin(a) * far, ring[1]), ring[2]])
				for v: int in [0, 2, 1, 0, 3, 2]:
					st.set_color(c[v][1])
					st.set_uv(Vector2(c[v][0].x, c[v][0].z) * 0.5)
					st.add_vertex(c[v][0])
		st.set_material(layer[0])
		st.commit(mesh)
	return mesh


## Dead rushes round the water: from afar they are what gives the pool away.
func _reeds(at: Vector2, i: int, green := false) -> ArrayMesh:
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + i
	for clump in (4 if green else 7):
		var a := rng.randf() * TAU
		if absf(angle_difference(a, atan2(-at.y, -at.x))) < 0.5:
			a += 1.2
		for k in 9:
			var b := a + rng.randf_range(-0.16, 0.16)
			var r := _edge(i, b) * rng.randf_range(0.98, 1.22)
			var foot := _rel(at, cos(b) * r, sin(b) * r, -0.03)
			var tall := rng.randf_range(0.45, 0.95)
			var lean := Vector3(rng.randf_range(-0.22, 0.22), 0, rng.randf_range(-0.22, 0.22))
			var tone: Color = [Color(0.42, 0.33, 0.15), Color(0.33, 0.29, 0.12), Color(0.52, 0.41, 0.20)][k % 3]
			if green:
				tone = tone.lerp(Color(0.16, 0.26, 0.07), 0.7)
			kit.tube(Mats.flat(tone), [foot, foot + lean * 0.3 + Vector3.UP * tall * 0.55, foot + lean + Vector3.UP * tall], [0.008, 0.006, 0.001], 4)
			if k % 4 == 0:
				var top := foot + lean * 0.8 + Vector3.UP * tall * 0.86
				kit.tube(Mats.flat(Color(0.20, 0.10, 0.045)), [top, top + Vector3.UP * 0.01, top + Vector3.UP * 0.10, top + Vector3.UP * 0.115], [0.004, 0.017, 0.016, 0.003], 6)
	return kit.commit()


## Nodules of ore along the edge.
func _lumps(at: Vector2, i: int) -> ArrayMesh:
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + i
	var rust := Mats.textured("rock", Color(1.05, 0.48, 0.25), 1.5, true)
	for k in 11:
		var a := rng.randf() * TAU
		var r := _edge(i, a) * rng.randf_range(0.55, 1.1)
		var s := rng.randf_range(0.07, 0.17)
		var c := _rel(at, cos(a) * r, sin(a) * r, 0.0)
		kit.tube(rust, [c + Vector3(0, -0.05, 0), c + Vector3(0.01, s * 0.35, 0), c + Vector3(-0.01, s * 0.8, 0.01), c + Vector3(0, s, 0)], [s * 1.1, s * 1.2, s * 0.75, 0.01], 7)
	return kit.commit()


static func _lump() -> Node3D:
	var kit := MeshKit.new()
	kit.tube(Mats.textured("rock", Color(1.05, 0.48, 0.25), 1.5, true), [Vector3(0, -0.04, 0), Vector3(0.006, -0.01, 0), Vector3(-0.005, 0.03, 0.005), Vector3(0, 0.05, 0)], [0.02, 0.055, 0.045, 0.005], 7)
	return Mats.instance(kit.commit())


static func fresh(i: int) -> bool:
	return GameClock.day - int(Hero.flags.get("bog_%d" % i, -9)) >= REFILL


func _dig(i: int) -> void:
	if not fresh(i):
		return
	Hero.flags["bog_%d" % i] = GameClock.day
	(_pools[i][2] as InteractPoint).gain("iron", DIG)
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	for l: Node3D in _pools[i][3][2].get_children():
		var from := l.global_position
		var was := l.transform
		var t := create_tween()
		t.tween_method(func(k: float) -> void: l.global_position = from.lerp(hero.global_position + Vector3.UP * 1.0, k) + Vector3.UP * sin(k * PI) * 0.3, 0.0, 1.0, 0.4)
		t.tween_callback(func() -> void:
			l.visible = false
			l.transform = was)
	if not Hero.has("iron_found"):
		Hero.flags["iron_found"] = true
		Interactable.hud(self).toast("Bataklık demiri. Björn bundan balta döver")
	_show_ore()
	SaveGame.request()


func _show_ore() -> void:
	for i in _pools.size():
		_pools[i][1].visible = fresh(i)
		if fresh(i) and _pools[i][2].begun == 0 and _pools[i][3][0].visible and not _busy(i):
			_show_pit(i, 0.0)


func _process(delta: float) -> void:
	_keep_hot(delta)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		if SaveGame.active and not Interactable.hud(self).talking() and not Curtain.is_closed():
			Calling.check()
		_show_ore()


func _busy(i: int) -> bool:
	return get_tree().get_first_node_in_group("player").get("_work") == _pools[i][2]


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if ready():
		out.append("Björn'ün örsünde işin hazır")
	elif Hero.flags.get("order", "") != "":
		out.append("Örste Björn'ün yerine sen döv")
	elif Hero.has("iron_seek") and range(POOLS.size()).any(fresh):
		out.append("Ormanda pas renkli sularda demir ara")
	return out


## The nearest pool worth digging, once the smith has said what to look for.
func goal() -> Array:
	if ready():
		return [get_node_or_null("../Bjorn"), "Siparişin hazır"]
	if Hero.flags.get("order", "") != "":
		return [_anvil, "Örs"]
	if not Hero.has("iron_seek") or _pools.is_empty():
		return []
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	var best: Node3D = null
	for i in _pools.size():
		if fresh(i) and (best == null or _pools[i][0].global_position.distance_to(hero.global_position) < best.global_position.distance_to(hero.global_position)):
			best = _pools[i][0]
	return [best, "Bataklık demiri"] if best else []


# --- At the anvil ---------------------------------------------------------

const BLOWS := 6
## Seconds from one heating to the next, and how long the iron stays soft.
const HEAT := 4.6
const SOFT := 2.3
var _anvil: InteractPoint
var _iron_bar: MeshInstance3D
var _bar_mat: StandardMaterial3D
var _spark: CPUParticles3D
var _heat_t := 0.0
var _good := 0
var _blow := 0
var _well := false


func _lay_anvil() -> void:
	var s := Transform3D(Basis(Vector3.UP, -1.35), _ground(Vector2(13.5, 3.0)))
	var at := s * Vector3(0.96, 0.86, 0.30)
	_bar_mat = Mats.flat(Color(1.0, 0.36, 0.08), 0.8, 0.0, 2.2).duplicate()
	var kit := MeshKit.new()
	kit.box(_bar_mat, Transform3D(), Vector3(0.26, 0.035, 0.07))
	_iron_bar = Mats.instance(kit.commit(), false)
	add_child(_iron_bar)
	_iron_bar.global_transform = Transform3D(s.basis, at)
	_spark = Structures._particles(at, 18, 0.45, 0.035, true, [Color(1, 0.9, 0.5, 1), Color(1, 0.55, 0.15, 1), Color(0.9, 0.2, 0.0, 0)], [1.0, 0.5])
	_spark.one_shot = true
	_spark.preprocess = 0.0
	_spark.explosiveness = 1.0
	_spark.emitting = false
	_spark.direction = Vector3.UP
	_spark.spread = 80.0
	_spark.initial_velocity_min = 1.0
	_spark.initial_velocity_max = 3.2
	_spark.gravity = Vector3(0, -7.0, 0)
	add_child(_spark)
	_anvil = InteractPoint.create("", 1.05, _after_blow)
	_anvil.toil = "hammer"
	_anvil.strokes = 1
	_anvil.available = func() -> bool: return Hero.flags.get("order", "") != "" and not ready()
	_anvil.stand = func(_who: Node3D, _n: int) -> Vector3:
		var p: Vector3 = s * Vector3(1.66, 0, 0.30)
		return Vector3(p.x, _ground(Vector2(p.x, p.z)).y, p.z)
	_anvil.spot = func(_who: Node3D, _n: int) -> Vector3: return at + Vector3.UP * 0.02
	_anvil.kit = func() -> Array:
		_well = _heat_t < SOFT
		return [Toil.hammer(), Toil.tongs()]
	_anvil.stroke = func(_n: int) -> void:
		Sound.play_at("anvil" if _well else "clang0", at, -3.0 if _well else -12.0)
		if _well:
			_spark.restart()
	add_child(_anvil)
	_anvil.global_position = s * Vector3(1.5, 0, 0.30)


## Björn turns the iron in the coals and lays it back again and again.
func _keep_hot(delta: float) -> void:
	if _anvil == null:
		return
	var on := _anvil.can_interact()
	_iron_bar.visible = on
	if not on:
		_blow = 0
		_good = 0
		return
	_heat_t = fmod(_heat_t + delta, HEAT)
	var hot := smoothstep(HEAT - 0.5, HEAT, _heat_t) if _heat_t > SOFT + 0.4 else 1.0 - 0.85 * smoothstep(SOFT - 0.4, SOFT + 0.4, _heat_t)
	_bar_mat.albedo_color = Color(0.20, 0.15, 0.13).lerp(Color(1.0, 0.42, 0.08), hot)
	_bar_mat.emission = Color(0.5, 0.05, 0.01).lerp(Color(1.0, 0.50, 0.12), hot)
	_bar_mat.emission_energy_multiplier = 2.8 * hot
	_anvil.prompt_text = "%s  %d/%d" % ["Demir kızgın: vur" if _heat_t < SOFT else "Demir soğudu, bekle", _blow, BLOWS]


func _after_blow() -> void:
	_blow += 1
	if _well:
		_good += 1
	else:
		Interactable.hud(self).toast("Soğuk demire vurdun")
	if _blow < BLOWS:
		return
	var score := 0.75 * _good / BLOWS + 0.15 * Craft.rank("smith")
	var made := 2 if score >= 0.85 else 1 if score >= 0.5 else 0
	_blow = 0
	_good = 0
	Craft.learn("smith", 10)
	_hand_over(self, made)


## Money made by trade, for those who walk the way of the sea.
static func earn(gold: int) -> void:
	Hero.flags["earned"] = int(Hero.flags.get("earned", 0)) + gold
	Craft.learn("sea", 1)
	Calling.did("sold", gold)


# --- Orders -------------------------------------------------------------

static func ready() -> bool:
	return not Hero.flags.get("order", "") in ["", "rework"] and GameClock.day > int(Hero.flags.get("order_day", 0))


static func axe() -> String:
	return Hero.flags.get("axe", "")


static func wields_sword() -> bool:
	return Hero.sword and Hero.flags.get("wield", "sword") == "sword"


static func shield_color() -> Color:
	return COLORS[Hero.flags.get("shield_color", "red")][1]


static func rimmed() -> bool:
	return Hero.has("shield_rim")


static func strength() -> float:
	return 26.0 if wields_sword() else AXES[axe()][0]


static func reach() -> float:
	return 0.0 if wields_sword() else AXES[axe()][1]


static func toil() -> float:
	return 1.0 if wields_sword() else AXES[axe()][2]


static func weapon_name() -> String:
	return WORK[axe()][0] if axe() != "" else "Babanın baltası"


static func swap() -> void:
	Hero.flags["wield"] = "axe" if wields_sword() else "sword"
	Sound.play("clang0", -12.0)
	Hero.changed.emit()
	SaveGame.request()


static func _wanted(what: String) -> bool:
	match what:
		"bearded": return axe() == ""
		"broad": return axe() != "broad"
		"shield": return not Hero.shield
		"rim": return Hero.shield and not rimmed()
		"rework": return Craft.quality(Craft.in_hand()) < 2
	return false


static func _can(what: String, smith: Node) -> bool:
	var cost: Dictionary = WORK[what][2]
	return cost.keys().all(func(r: String) -> bool: return Inventory.get_amount(r) >= (smith._price(cost[r]) if r == "gold" else cost[r]))


## Rows for Björn's window.
static func rows(smith: Node) -> Array:
	var out: Array = []
	var hud := Interactable.hud(smith)
	var order: String = Hero.flags.get("order", "")
	if order != "":
		out.append({"icon": "iron", "title": WORK[order][0], "detail": "İşin bitti. Kenarı hâlâ ılık." if ready() else "Örsün üstünde. Kendin döversen hemen biter ve daha iyi olabilir",
			"buttons": [["Al", ready(), take.bind(smith)]] if order != "rework" else []})
	else:
		for what: String in WORK:
			if not _wanted(what):
				continue
			var w: Array = WORK[what]
			var cost: Dictionary = w[2]
			var parts: Array = []
			for r: String in cost:
				parts.append("%d %s" % [smith._price(cost[r]) if r == "gold" else cost[r], hud.NAMES[r].to_lower()])
			var known: bool = Fame.player_fame >= w[3]
			var able := known and _can(what, smith)
			var buttons: Array = [["Sipariş", able, place.bind(what, "", smith)]]
			if what == "shield":
				buttons = COLORS.keys().map(func(c: String) -> Array: return [COLORS[c][0], able, place.bind(what, c, smith)])
			out.append({"icon": "iron" if what != "shield" else "wood", "title": w[0], "detail": "%s\n%s" % [w[1], ", ".join(parts)] if known else "Önce Savaşçı ol (%d şöhret)" % w[3], "buttons": buttons})
	if Hero.shield:
		var now: String = Hero.flags.get("shield_color", "red")
		var others: Array = COLORS.keys().filter(func(c: String) -> bool: return c != now)
		out.append({"icon": "wood", "title": "Kalkanı boyat", "detail": "5 altın, hemen kurur", "buttons": others.map(func(c: String) -> Array: return [COLORS[c][0], Inventory.get_amount("gold") >= 5, paint.bind(c)])})
	if order == "" and WORK.keys().any(_wanted):
		var price: int = smith._price(6)
		out.append({"icon": "iron", "title": "Demir  ×%d" % Inventory.get_amount("iron"), "detail": "Ormanda, pas renkli suların kıyısında bedava",
			"buttons": [["Yerini göster" if not Hero.has("iron_seek") else "İşareti sil", true, seek], ["%d altın" % price, Inventory.get_amount("gold") >= price, _buy.bind(price)]]})
	return out


static func seek() -> void:
	if Hero.has("iron_seek"):
		Hero.flags.erase("iron_seek")
	else:
		Hero.flags["iron_seek"] = true
	SaveGame.request()


static func _buy(price: int) -> void:
	if Inventory.get_amount("gold") < price:
		return
	Inventory.add("gold", -price)
	Inventory.add("iron", 1)
	Sound.play("coin", -6.0)


static func place(what: String, color: String, smith: Node) -> void:
	if Hero.flags.get("order", "") != "" or not _can(what, smith):
		return
	var cost: Dictionary = WORK[what][2]
	for r: String in cost:
		Inventory.add(r, -(smith._price(cost[r]) if r == "gold" else cost[r]))
	Hero.flags["order"] = what
	Hero.flags["order_day"] = GameClock.day
	if color != "":
		Hero.flags["order_color"] = color
	Sound.play("anvil", -6.0)
	Interactable.hud(smith).toast("Örsün başına geç, kendin döv" if what == "rework" else "Yarın gel, al. İstersen örste kendin döv")
	SaveGame.request()


static func _dress() -> void:
	(Engine.get_main_loop() as SceneTree).get_first_node_in_group("player").dress()
	Hero.changed.emit()
	SaveGame.request()


static func take(smith: Node) -> void:
	if ready():
		_hand_over(smith, 0)


static func _hand_over(smith: Node, made: int) -> void:
	var what: String = Hero.flags["order"]
	Hero.flags.erase("order")
	match what:
		"bearded", "broad":
			Hero.flags["axe"] = what
			Hero.flags["wield"] = "axe"
			Hero.flags["q_axe"] = made
		"rework":
			var of := "q_" + Craft.in_hand()
			Hero.flags[of] = maxi(int(Hero.flags.get(of, 0)), made)
		"shield":
			Hero.shield = true
			Hero.flags["q_shield"] = made
			Hero.flags["shield_color"] = Hero.flags.get("order_color", "red")
		"rim":
			Hero.flags["shield_rim"] = true
			Hero.flags["q_shield"] = maxi(Craft.quality("shield"), made)
	Sound.play("anvil", -6.0)
	Hero.write({"bearded": "Björn bana sakallı bir balta dövdü. Çengeli kalkan kenarına göre bükülmüş.", "broad": "Geniş baltayı iki elimle kaldırdım. Björn gülmedi, demek ki iyi kaldırdım.",
		"shield": "Kendi kalkanım oldu. Boyası daha kokuyor.", "rework": "Silahımı örste kendim yeniden dövdüm. Artık onu tanıyorum.", "rim": "Kalkanımın kenarına demir geçti. Artık kılıç dişlemez."}[what])
	Interactable.hud(smith).banner(WORK[what][0] if what != "rework" else Craft.named(Craft.in_hand(), "Kılıç" if wields_sword() else weapon_name()), ["Sade iş", "İyi dövülmüş", "Usta işi"][made] + "  ·  Artık senin")
	_dress()


static func paint(color: String) -> void:
	if Inventory.get_amount("gold") < 5:
		return
	Inventory.add("gold", -5)
	Hero.flags["shield_color"] = color
	Sound.play("gain", -8.0)
	_dress()
