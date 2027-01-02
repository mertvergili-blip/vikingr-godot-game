class_name Training
extends Node3D

## The practice ground by the sea: straw men to strike, four strokes to learn,
## and the village children who come in the mornings and copy the hero.

const SITE := Vector2(13.0, 21.0)
const REACH := 8.5
const POSTS := [Vector2(-2.5, 1.5), Vector2(0.0, 2.3), Vector2(2.5, 1.5)]
const RACK := Vector2(-3.3, -2.2)
## Where the children stand, looking across at the straw men.
const PUPILS := {"Ulf": Vector2(4.7, -1.1), "Tove": Vector2(5.1, 0.4), "Leif": Vector2(4.6, 1.9)}
const HOURS := Vector2(0.37, 0.58)
## Strokes to show the children before they have had their lesson.
const SHOW := 5
const LESSONS := {"chain": "Art arda üç kez vur", "heavy": "Basılı tut, ağır vur", "leap": "Koşarken vur", "low": "Yuvarlan, hemen vur"}
const CHEERS := ["Böyle mi?", "Kolum ağrıdı ama durmam!", "Bir daha göster!", "Bak, saman uçtu!", "Ben de savaşçıyım!"]

var _terrain: Node
var _hero: Node3D
var _posts: Array[StrawMan] = []
var _run := 0
var _last := ""
var _streak := 0
var _since := 0.0
var _shown := 0
var _tick := 0.5
var _dirty := false
var _axe_point: InteractPoint


func _ready() -> void:
	add_to_group("training")
	_terrain = get_node("../Terrain")
	_hero = get_node("../Player")
	_hero.struck_out.connect(_on_strike)
	for p: Vector2 in POSTS:
		var s := StrawMan.new()
		add_child(s)
		s.global_position = _ground(SITE + p)
		s.rotation.y = PI + atan2(p.x, -4.0 - p.y) * 0.5
		s.was_hit.connect(_on_hit)
		_posts.append(s)
	_build_rack()
	SaveGame.loaded.connect(stop)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _build_rack() -> void:
	var kit := MeshKit.new()
	var wood := Mats.textured("bark", Color(1.15, 0.95, 0.8))
	for x: float in [-0.85, 0.85]:
		kit.tube(wood, [Vector3(x, -0.4, 0), Vector3(x, 1.25, 0)], [0.055, 0.045], 7)
		kit.tube(wood, [Vector3(x, 0.75, 0), Vector3(x, 0.0, -0.45)], [0.035, 0.04], 6)
	for y: float in [0.45, 1.12]:
		kit.tube(wood, [Vector3(-1.0, y, 0.03), Vector3(1.0, y, 0.03)], [0.035, 0.035], 7)
	var rack := Node3D.new()
	rack.add_child(Mats.instance(kit.commit()))
	# Things lean on the bars, blades up.
	for it: Array in [[CharacterRig.make_axe(), -0.62, 0.62], [CharacterRig.make_toy_sword(), -0.25, 0.30], [CharacterRig.make_toy_sword(), 0.02, 0.30], [CharacterRig.make_spear(), 0.60, 0.95]]:
		var item: Node3D = it[0]
		rack.add_child(item)
		item.transform = Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(it[1], it[2], 0.18))
	var board := CharacterRig.make_shield(Color(1.3, 1.0, 0.6))
	rack.add_child(board)
	board.transform = Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.28, 0.40, 0.16))
	add_child(rack)
	rack.global_position = _ground(SITE + RACK)
	rack.rotation.y = 0.6
	Structures._solid(rack, Vector3(2.0, 1.4, 0.3), Vector3(0, 0.7, 0))
	_axe_point = InteractPoint.create("", 1.3, _use_rack)
	add_child(_axe_point)
	_axe_point.global_position = rack.global_transform * Vector3(0, 0, 0.9)


func _use_rack() -> void:
	if _hero.drill:
		stop()
	else:
		start()


func start() -> void:
	Hero.flags["drill_seen"] = true
	_run = 0
	_last = ""
	_streak = 0
	_shown = 0
	_hero.set_drill(true)
	_show()


func stop() -> void:
	if not _hero.drill:
		return
	_hero.set_drill(false)
	Interactable.hud(self).end_mission()


static func learned(which: String) -> bool:
	return Hero.has("drill_" + which)


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if Hero.has("met_halvard") and not Hero.has("drill_seen"):
		out.append("Deniz kıyısında talim alanı var. Raftan baltanı al")
	return out


func goal() -> Array:
	return [_axe_point, "Talim alanı"] if not rumors().is_empty() else []


func _here(n: Node3D) -> bool:
	return Vector2(n.global_position.x, n.global_position.z).distance_to(SITE) < REACH and n.global_position.y < 100.0


func pupils() -> Array:
	return PUPILS.keys().map(func(w: String) -> Node: return get_node_or_null("../" + w)).filter(
		func(n: Node) -> bool: return n != null and n.visible and n.at_station)


func _taught() -> bool:
	return int(Hero.flags.get("taught_day", -1)) == GameClock.day


func _process(delta: float) -> void:
	if _hero.drill:
		_since += delta
		if _since > 2.2 and _streak > 0:
			_streak = 0
			_dirty = true
		if _dirty:
			_dirty = false
			_show()
		if not _here(_hero) or _hero.mount:
			stop()
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	_axe_point.prompt_text = "Talimi bitir" if _hero.drill else "Baltanı al, talim yap"
	var open: bool = SaveGame.active and GameClock.time_of_day > HOURS.x and GameClock.time_of_day < HOURS.y
	for who: String in PUPILS:
		var n := get_node_or_null("../" + who)
		if n:
			var comes: bool = open and Folk.age(who) < 16 and not Folk.is_ill(who) and n.visible
			var at: Vector2 = SITE + PUPILS[who]
			n.attend(Vector3(at.x, at.y, atan2(-(SITE.x - at.x), -(SITE.y + 1.0 - at.y))) if comes else Vector3.ZERO)


## Every stroke of the hero's, whether it lands or not.
func _on_strike(kind: String, heavy: bool) -> void:
	if not _hero.drill or not _here(_hero):
		return
	var kids := pupils()
	for i in kids.size():
		kids[i].copy_blow(kind, 0.30 + i * 0.16 + randf() * 0.12)
	if kids.is_empty() or _taught():
		return
	_shown += 1
	_dirty = true
	if _shown >= SHOW:
		Hero.flags["taught_day"] = GameClock.day
		for k: Node in kids:
			Folk.deed("taught", String(k.name))
		Fame.add_player_fame(2)
		Sound.play("quest", -8.0)
		var hud := Interactable.hud(self)
		hud.toast("Çocuklara ders verdin. Seni daha çok seviyorlar")
		if not Hero.has("taught_once"):
			Hero.flags["taught_once"] = true
			Hero.write("Çocuklara balta tutmayı öğrettim. Ulf benden sert vuruyor, ama söylemedim.")
		var k: Node3D = kids.pick_random()
		hud.bark(k, CHEERS.pick_random())


func _on_hit(heavy: bool) -> void:
	if not _hero.drill:
		return
	var kind: String = _hero.strike
	_since = 0.0
	_streak += 1
	var best := int(Hero.flags.get("drill_best", 0))
	if _streak > best:
		Hero.flags["drill_best"] = _streak
	# The chain counts only when each stroke grows out of the one before.
	_run = 1 if kind == "over" else _run + 1 if (kind == "back" and _last == "over") or (kind == "side" and _last == "back") else 0
	_last = kind
	if _run >= 3:
		_learn("chain")
	if heavy:
		_learn("heavy")
	if kind in ["leap", "low"]:
		_learn(kind)
	_dirty = true


func _learn(which: String) -> void:
	if learned(which):
		return
	Hero.flags["drill_" + which] = true
	Sound.play("gain", -5.0)
	if LESSONS.keys().all(learned):
		Hero.might += 1
		Sound.play("rank", -6.0)
		Interactable.hud(self).banner("Talim tamam", "Cesaret +1. Vuruşların güçlendi")
		Hero.write("Saman adamlar bana dört vuruş öğretti. Hiçbiri karşılık vermedi.")
	SaveGame.request()


func _show() -> void:
	var rows: Array = []
	if not LESSONS.keys().all(learned):
		for l: String in LESSONS:
			rows.append([LESSONS[l], learned(l)])
	else:
		rows.append(["Seri: %d  (en iyi %d)" % [_streak, int(Hero.flags.get("drill_best", 0))], false])
	if not pupils().is_empty():
		rows.append(["Çocuklar seni izliyor: vuruş göster  (%d / %d)" % [SHOW if _taught() else _shown, SHOW], _taught()])
	Interactable.hud(self).set_mission("Talim", rows)


## A stake wrapped in straw. Takes any beating and swings back.
class StrawMan extends Node3D:
	signal was_hit(heavy: bool)

	var broken := false
	var _tilt := Vector2.ZERO
	var _speed := Vector2.ZERO
	var _body := Node3D.new()
	var _bits := CPUParticles3D.new()

	func _ready() -> void:
		add_to_group("dummy")
		add_child(_body)
		_build()
		var solid := StaticBody3D.new()
		solid.collision_layer = 2
		solid.collision_mask = 0
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.26
		c.height = 2.0
		cs.shape = c
		cs.position.y = 1.0
		solid.add_child(cs)
		add_child(solid)
		_bits.emitting = false
		_bits.one_shot = true
		_bits.explosiveness = 0.95
		_bits.amount = 16
		_bits.lifetime = 0.9
		_bits.spread = 55.0
		_bits.initial_velocity_min = 1.0
		_bits.initial_velocity_max = 3.0
		_bits.gravity = Vector3(0, -6.0, 0)
		_bits.angular_velocity_min = -400.0
		_bits.angular_velocity_max = 400.0
		_bits.damping_min = 1.0
		_bits.damping_max = 2.0
		var straw := BoxMesh.new()
		straw.size = Vector3(0.008, 0.13, 0.008)
		straw.material = Mats.flat(Color(0.62, 0.48, 0.22))
		_bits.mesh = straw
		_bits.position.y = 1.15
		add_child(_bits)

	func _build() -> void:
		var kit := MeshKit.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = int(global_position.x * 10.0) + get_index() * 7
		var wood := Mats.textured("bark")
		var straw := Mats.textured("thatch", Color(1.15, 1.02, 0.78))
		var rope := Mats.flat(Color(0.34, 0.25, 0.15), 0.95)
		var sack := Mats.textured("cloth", Color(0.62, 0.52, 0.38))
		kit.tube(wood, [Vector3(0, -0.5, 0), Vector3(0, 1.35, 0)], [0.075, 0.06], 8)
		for a: float in [0.4, 2.5, 4.6]:
			kit.tube(wood, [Vector3(0, 0.34, 0), Vector3(cos(a) * 0.42, -0.1, sin(a) * 0.42)], [0.035, 0.04], 6)
		kit.tube(wood, [Vector3(-0.60, 1.40, 0), Vector3(0.60, 1.36, 0)], [0.032, 0.03], 7)
		# Body, pinched where the rope goes round.
		kit.tube(straw, [Vector3(0, 0.60, 0), Vector3(0, 0.70, 0), Vector3(0, 0.84, 0), Vector3(0, 0.90, 0), Vector3(0, 1.08, 0), Vector3(0, 1.26, 0), Vector3(0, 1.32, 0), Vector3(0, 1.46, 0), Vector3(0, 1.52, 0)],
			[0.24, 0.205, 0.175, 0.165, 0.215, 0.205, 0.18, 0.15, 0.06], 12)
		for t: Array in [[0.87, 0.180], [1.30, 0.195]]:
			for k in 2:
				kit.tube(rope, [Vector3(0, t[0] + k * 0.026, 0), Vector3(0, t[0] + k * 0.026 + 0.022, 0)], [t[1], t[1]], 12)
		for s: float in [-1.0, 1.0]:
			kit.tube(straw, [Vector3(s * 0.15, 1.39, 0), Vector3(s * 0.32, 1.385, 0), Vector3(s * 0.46, 1.375, 0), Vector3(s * 0.56, 1.37, 0)], [0.10, 0.082, 0.062, 0.10], 9)
			kit.tube(rope, [Vector3(s * 0.455, 1.375, 0), Vector3(s * 0.485, 1.374, 0)], [0.068, 0.068], 9)
		# Loose ends, so that no edge is clean.
		for i in 54:
			var a := rng.randf() * TAU
			var low := i < 34
			var y := 0.64 if low else rng.randf_range(0.95, 1.45)
			var r := 0.215 if low else 0.19
			var from := Vector3(cos(a) * r, y, sin(a) * r)
			var to := from + Vector3(cos(a + rng.randf_range(-0.5, 0.5)) * (0.06 if low else 0.09), rng.randf_range(-0.20, -0.08) if low else rng.randf_range(-0.05, 0.05), sin(a) * (0.06 if low else 0.09))
			kit.tube(Mats.flat([Color(0.60, 0.47, 0.22), Color(0.50, 0.38, 0.17), Color(0.70, 0.57, 0.30)][i % 3]), [from, to], [0.006, 0.002], 3)
		# A sack for a head, tied at the neck, under a dented old helmet.
		kit.tube(sack, [Vector3(0, 1.49, 0), Vector3(0, 1.54, 0), Vector3(0.005, 1.62, 0), Vector3(0.01, 1.73, 0), Vector3(0.01, 1.82, 0), Vector3(0.01, 1.87, 0)], [0.105, 0.062, 0.115, 0.135, 0.10, 0.01], 12)
		kit.tube(rope, [Vector3(0, 1.53, 0), Vector3(0, 1.556, 0)], [0.074, 0.074], 10)
		var iron := Mats.flat(Color(0.30, 0.27, 0.25), 0.6, 0.7)
		kit.tube(iron, [Vector3(0.01, 1.745, 0), Vector3(0.01, 1.775, 0), Vector3(0.01, 1.84, 0), Vector3(0.012, 1.90, 0), Vector3(0.014, 1.935, 0)], [0.150, 0.147, 0.125, 0.075, 0.004], 14)
		kit.box(iron, Transform3D(Basis(), Vector3(0.01, 1.70, 0.142)), Vector3(0.022, 0.12, 0.012))
		_body.add_child(Mats.instance(kit.commit()))

	func is_alive() -> bool:
		return true

	func hit(power: float, from: Node3D) -> void:
		# Straw teaches only so much.
		if Craft.practice("fight") < 40:
			Craft.learn("fight", 1)
		Calling.did("drill", 1)
		var d := global_position - from.global_position
		var push := Vector2(d.x, d.z).normalized()
		if from.strike in ["side", "back", "low"]:
			push = (push + push.orthogonal() * (-1.2 if from.strike == "back" else 1.2)).normalized()
		_speed += push * clampf(power * 0.055, 1.0, 3.4)
		_bits.direction = Vector3(-d.x, 1.2, -d.z).normalized()
		_bits.restart()
		_bits.emitting = true
		Sound.play_any("chop", 3, -6.0)
		was_hit.emit(from.crushing)

	func _process(delta: float) -> void:
		if _tilt.length() + _speed.length() < 0.002:
			return
		delta = minf(delta, 0.05)
		_speed += (-_tilt * 95.0 - _speed * 5.5) * delta
		_tilt += _speed * delta
		_tilt = _tilt.limit_length(0.34)
		_body.global_basis = Basis(Vector3(_tilt.y, 0, -_tilt.x).normalized(), _tilt.length()) * global_basis if _tilt.length() > 0.0005 else global_basis
