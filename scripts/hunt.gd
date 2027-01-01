class_name Hunt
extends Node3D

## The woods as hunting ground: the hunter's stand with the father's bow, deer
## in two small herds, and the tracks and blood they leave.

const STAND := Vector2(18.5, -20.5)
const BUTT := Vector2(11.5, -27.5)
const PRINTS := 260
const PRINT_LAST := 260.0
const HERDS := [[true, false, false], [false, false]]

var _terrain: Node
var _bow: Node3D
var _herds: Array = []
var _day := -1
var _prints := MultiMesh.new()
var _ink := StandardMaterial3D.new()
var _age := PackedFloat32Array()
var _tone := PackedColorArray()
var _next := 0
var _tick := 0.0
var _trail: InteractPoint
## Points along the fresh trail, and the one the hunter is heading for.
var _way := PackedVector2Array()
var _ahead := Marker3D.new()


func _ready() -> void:
	add_to_group("hunt")
	_terrain = get_node("../Terrain")
	_build_stand()
	_build_prints()
	add_child(_ahead)
	SaveGame.loaded.connect(func() -> void: _day = -1)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


# --- The stand ----------------------------------------------------------

func _build_stand() -> void:
	var root := Node3D.new()
	root.position = _ground(STAND)
	var to := BUTT - STAND
	root.rotation.y = atan2(-to.x, -to.y)
	add_child(root)
	var kit := MeshKit.new()
	var bark := Mats.textured("bark")
	# A rack of two forked posts and a pole, with a hide thrown over it.
	for s: float in [-1.0, 1.0]:
		kit.tube(bark, [Vector3(1.5, -0.3, s * 0.75), Vector3(1.5, 1.35, s * 0.75)], [0.055, 0.045], 7)
		kit.tube(bark, [Vector3(1.5, 1.25, s * 0.75), Vector3(1.5, 1.55, s * 0.84)], [0.035, 0.022], 6)
		kit.tube(bark, [Vector3(1.5, 1.25, s * 0.75), Vector3(1.5, 1.55, s * 0.66)], [0.035, 0.022], 6)
	kit.tube(bark, [Vector3(1.5, 1.40, -1.15), Vector3(1.5, 1.40, 1.15)], [0.038, 0.034], 7)
	var hide := Mats.textured("cloth", Color(0.42, 0.28, 0.18), 2.0)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var z0 := -0.05 + k * 0.17
			var drop0 := 0.62 + 0.12 * sin(k * 2.1)
			var drop1 := 0.62 + 0.12 * sin((k + 1) * 2.1)
			var p := [Vector3(1.5 + s * 0.04, 1.44, z0), Vector3(1.5 + s * 0.04, 1.44, z0 + 0.17), Vector3(1.5 + s * 0.11, 1.44 - drop1, z0 + 0.17), Vector3(1.5 + s * 0.11, 1.44 - drop0, z0)]
			if s < 0.0:
				p.reverse()
			kit.quad(hide, p, [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.7), Vector2(0, 0.7)], Color.WHITE, Vector3(s, 0.2, 0).normalized())
	root.add_child(Mats.instance(kit.commit()))
	var barrel := Structures.barrel()
	barrel.position = Vector3(1.3, 0, -1.55)
	root.add_child(barrel)
	for i in 6:
		var a := Arrow.make()
		a.position = Vector3(1.3 + sin(i * 1.9) * 0.14, 1.42, -1.55 + cos(i * 2.3) * 0.14)
		a.rotation = Vector3(-PI * 0.5 + sin(i * 3.1) * 0.10, 0, cos(i * 1.3) * 0.10)
		root.add_child(a)
	_bow = Bow.new()
	_bow.position = Vector3(1.38, 1.16, -0.42)
	_bow.rotation = Vector3(0, PI * 0.5, PI * 0.46)
	root.add_child(_bow)
	var use := InteractPoint.create("", 1.3, _use_stand)
	use.add_to_group("bow_stand")
	add_child(use)
	use.global_position = root.to_global(Vector3(0.9, 0, -0.6))
	_stand_point = use
	_build_butt()


var _stand_point: InteractPoint


## Packed straw with painted rings.
func _build_butt() -> void:
	var at := _ground(BUTT)
	var to := STAND - BUTT
	var body := StaticBody3D.new()
	body.set_meta("butt", true)
	body.position = at + Vector3.UP * 1.25
	body.rotation.y = atan2(to.x, to.y)
	add_child(body)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, 1.25, 0.26)
	cs.shape = box
	body.add_child(cs)
	var kit := MeshKit.new()
	var straw := Mats.textured("thatch", Color(1.35, 1.2, 0.9))
	kit.tube(straw, [Vector3(0, 0, 0.13), Vector3(0, 0, 0.125), Vector3(0, 0, -0.12), Vector3(0, 0, -0.13)], [0.001, 0.64, 0.64, 0.001], 24)
	var rings := [[0.50, Color(0.75, 0.71, 0.62)], [0.38, Color(0.46, 0.11, 0.08)], [0.26, Color(0.75, 0.71, 0.62)], [0.13, Color(0.46, 0.11, 0.08)]]
	for i in rings.size():
		var z := 0.134 + i * 0.003
		kit.tube(Mats.flat(rings[i][1]), [Vector3(0, 0, z + 0.001), Vector3(0, 0, z)], [0.001, rings[i][0]], 24)
	for s: float in [-1.0, 1.0]:
		kit.tube(Mats.textured("bark"), [Vector3(s * 0.45, 0.75, -0.16), Vector3(s * 0.62, -1.5, 0.12)], [0.045, 0.055], 7)
	kit.tube(Mats.textured("bark"), [Vector3(0, 0.6, -0.17), Vector3(0, -1.5, -0.95)], [0.045, 0.055], 7)
	body.add_child(Mats.instance(kit.commit()))


func _use_stand() -> void:
	var hud := Interactable.hud(self)
	if not Hero.bow:
		Hero.bow = true
		Hero.arrows = 12
		get_tree().call_group("player", "dress")
		Sound.play("quest", -6.0)
		hud.banner("Babanın yayı", "Yay düğmesini basılı tut, nişan al, bırak" if UI.touch() else "Sağ tıkı basılı tut, nişan al, bırak")
		Hero.write("Gunnar babamın yayını saklamış. Kirişini gerdim, hâlâ sağlam.")
		Hero.changed.emit()
		SaveGame.request()
		return
	if Hero.arrows >= Hero.MAX_ARROWS:
		hud.toast("Sadağın dolu")
	elif Inventory.get_amount("wood") < 1:
		hud.toast("Ok yapmak için odun lazım")
	else:
		Inventory.add("wood", -1)
		Hero.arrows = mini(Hero.arrows + 4, Hero.MAX_ARROWS)
		Sound.play("chop1", -9.0)


# --- Herds --------------------------------------------------------------

func _process(delta: float) -> void:
	_bow.visible = not Hero.bow
	_stand_point.prompt_text = "Babanın yayını al" if not Hero.bow else "Ok yap  (1 odun, 4 ok)"
	_fade_prints(delta)
	if not SaveGame.active:
		return
	if _day != GameClock.day:
		_day = GameClock.day
		_new_day()


## Fresh deer for those taken, and a fresh trail from the wood's edge.
func _new_day() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_herds.resize(HERDS.size())
	for i in HERDS.size():
		var alive: Array = (_herds[i] if _herds[i] else []).filter(func(d: Variant) -> bool: return is_instance_valid(d) and d.state != Deer.State.DOWN)
		if alive.is_empty():
			var at := _pasture(i, hero.global_position)
			for male: bool in HERDS[i]:
				alive.append(_birth(at + Vector2.from_angle(randf() * TAU) * randf_range(1.5, 5.0), male))
		_herds[i] = alive
	_lay_trail()


func _birth(at: Vector2, male: bool) -> Deer:
	var d := Deer.new()
	add_child(d)
	d.setup(self, _terrain, at, male)
	d.add_to_group("game")
	d.bolted.connect(_alarm.bind(d))
	d.fell.connect(_down)
	return d


## One herd feeds in the woods above the stand, the other further west.
func _pasture(i: int, hero: Vector3) -> Vector2:
	for turn in 200:
		var a: float = [-1.1, -2.5][i] + randf_range(-0.45, 0.45)
		var p := Vector2(cos(a), sin(a)) * randf_range(56.0, 78.0)
		var y: float = _terrain.get_height(p.x, p.y)
		if y > 1.6 and y < 24.0 and _terrain.slope(p.x, p.y) < 0.5 and p.distance_to(Vector2(hero.x, hero.z)) > 32.0:
			return p
	return Vector2(cos([-1.1, -2.5][i]), sin([-1.1, -2.5][i])) * 62.0


func _alarm(from: Vector3, who: Deer) -> void:
	for d: Deer in get_tree().get_nodes_in_group("game"):
		if d != who and d.global_position.distance_to(who.global_position) < 22.0:
			d.scare(from)


func _down(d: Deer) -> void:
	d.remove_from_group("game")
	var p := InteractPoint.create("Geyiği yüz", 0.9, Callable(), 2.6, "Fixing_Kneeling")
	p.work_sound = "shear"
	p.action = func() -> void:
		p.gain("meat", 6 if d.stag else 4)
		p.gain.call_deferred("hide", 1)
		Hero.arrows = mini(Hero.arrows + d.arrows_in, Hero.MAX_ARROWS)
		if not Hero.has("first_hunt"):
			Hero.flags["first_hunt"] = true
			Hero.write("İlk geyiğimi vurdum. Ormana eti için teşekkür ettim.")
			Fame.add_player_fame(5)
			Hero.changed.emit()
		p.queue_free()
		d.create_tween().tween_property(d, "position:y", d.position.y - 0.9, 1.6)
		d.get_tree().create_timer(1.7).timeout.connect(d.queue_free)
	add_child(p)
	p.global_position = d.global_position


# --- Tracks -------------------------------------------------------------

func _build_prints() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.25, 0.32)
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.vertex_color_use_as_albedo = true
	_ink.albedo_texture = Mats.tex("hoof.png")
	_ink.roughness = 1.0
	_ink.render_priority = -1
	_ink.emission_enabled = true
	_ink.emission = Color(1.0, 0.72, 0.30)
	_ink.emission_energy_multiplier = 0.0
	quad.material = _ink
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	_prints.use_colors = true
	_prints.mesh = quad
	_prints.instance_count = PRINTS
	_age.resize(PRINTS)
	_age.fill(PRINT_LAST)
	_tone.resize(PRINTS)
	for i in PRINTS:
		_prints.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
		_prints.set_instance_color(i, Color(0, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _prints
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))
	add_child(mi)


func print_hoof(at: Vector2, yaw: float, blood := false) -> void:
	var side := Vector2(cos(yaw), -sin(yaw)) * (0.10 if _next % 2 == 0 else -0.10)
	_mark(at + side, yaw, Color(0.07, 0.045, 0.03, 0.80), 1.0)
	if blood:
		_mark(at - side * randf_range(0.2, 1.6), randf() * TAU, Color(0.34, 0.015, 0.01, 0.92), randf_range(0.7, 1.5))


func _mark(p: Vector2, yaw: float, tone: Color, size: float) -> void:
	var y: float = _terrain.get_height(p.x, p.y)
	var n := Vector3(_terrain.get_height(p.x - 0.2, p.y) - _terrain.get_height(p.x + 0.2, p.y), 0.4, _terrain.get_height(p.x, p.y - 0.2) - _terrain.get_height(p.x, p.y + 0.2)).normalized()
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := ahead.cross(n).normalized()
	ahead = n.cross(side).normalized()
	_prints.set_instance_transform(_next, Transform3D(Basis(side * size, n, -ahead * size), Vector3(p.x, y + 0.03, p.y)))
	_prints.set_instance_color(_next, tone)
	_tone[_next] = tone
	_age[_next] = 0.0
	_next = (_next + 1) % PRINTS


## Crouching, the hunter reads the ground: tracks catch the eye.
func _fade_prints(delta: float) -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	_ink.emission_energy_multiplier = move_toward(_ink.emission_energy_multiplier, 1.8 if hero and hero.sneaking and Hero.bow else 0.0, delta * 2.5)
	if hero and not _way.is_empty():
		_ahead.global_position = _ground(_way[0])
		if _ahead.global_position.distance_to(hero.global_position) < 5.0 and Hero.has("read_tracks"):
			_way.remove_at(0)
	_tick += delta
	if _tick < 1.0:
		return
	for i in PRINTS:
		if _age[i] < PRINT_LAST:
			_age[i] += _tick
			var c := _tone[i]
			c.a *= 1.0 - smoothstep(PRINT_LAST * 0.7, PRINT_LAST, _age[i])
			_prints.set_instance_color(i, c)
	_tick = 0.0


## Hoof prints lead from near the stand to where the nearer herd feeds now.
func _lay_trail() -> void:
	if is_instance_valid(_trail):
		_trail.queue_free()
	var herd: Array = _herds[0]
	if herd.is_empty():
		return
	var goal: Vector2 = herd[0].home
	var p := goal.normalized() * 35.0
	_trail = InteractPoint.create("İzlere bak", 1.2, _read_trail)
	_trail.available = func() -> bool: return Hero.bow
	_trail.add_to_group("fresh_tracks")
	add_child(_trail)
	_trail.global_position = _ground(p)
	_way.clear()
	var count := int(p.distance_to(goal) / 0.62)
	for i in mini(count, 110):
		var on := atan2(p.x - goal.x, p.y - goal.y) + sin(i * 0.16) * 0.5
		p += Vector2(-sin(on), -cos(on)) * 0.62
		print_hoof(p, on)
		if i % 14 == 13:
			_way.append(p)


func _read_trail() -> void:
	var goal: Vector2 = _herds[0][0].home if is_instance_valid(_herds[0][0]) else Vector2(0, -60)
	var far := Vector2(_trail.position.x, _trail.position.z).distance_to(goal)
	Interactable.hud(self).toast("Taze geyik izi. %d adım ötede otluyorlar. Eğil, yavaş git" % (roundi(far / 7.5) * 10))
	Hero.flags["read_tracks"] = true
	Hero.changed.emit()
	_trail.queue_free()
