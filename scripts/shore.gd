extends "res://scripts/england.gd"

## The coasts beside the monastery. Every one asks something else of the hero:
## a bargain, a stand beside strangers, a gate to break, a way through fog.

const TITLES := {"town": "Dyflin", "isle": "Hjaltland", "fort": "Thornbury", "mist": "Kehribar kıyısı"}
const HOARDS := {
	"town": [[Vector2(-17.5, -14.0), 0.8, 30, 42, "Tüccar sandığı"], [Vector2(18.0, -14.5), -0.8, 26, 38, "Gemici sandığı"], [Vector2(2.6, -25.0), 0.0, 48, 66, "Gormla'nın sandığı"]],
	"isle": [[Vector2(-15.0, -9.0), 0.6, 8, 14, "Yoksul bir sandık"]],
	"fort": [[Vector2(13.5, -21.0), -0.6, 34, 48, "Silah sandığı"], [Vector2(4.0, -26.5), 0.0, 50, 70, "Vergi sandığı"], [Vector2(-13.5, -3.0), 0.9, 18, 28, "Nöbetçi sandığı"]],
	"mist": [],
}
const GATE := Vector2(0, 6.5)
const CAGE := Vector2(-12.5, -20.0)
const GROVE := Vector2(2, -27)
## Where the fog lets go of the right way: white stones stand there.
const WAY := [Vector2(-1.0, 22.5), Vector2(-7.5, 17.5), Vector2(-14.0, 11.0), Vector2(-9.5, 4.5), Vector2(-4.0, -0.5), Vector2(3.0, -3.8), Vector2(8.0, -7.5), Vector2(6.0, -14.5), Vector2(3.5, -20.5)]

var _id := "town"
var _war := false
## Ends well when the hero boards: a key of Raids.settle.
var _deal := ""
var _folk: Array[Node3D] = []
var _gate: Node3D
var _gate_left := 100.0
var _volley := 4.0
var _whistled := false
var _captives: Array[Actor] = []
var _freed := false
var _landing := 0
var _next_boat := -1.0
var _lord: Actor
var _bones := 5.0
var _share := false


func _ready() -> void:
	_id = Journey.place()
	if not HOARDS.has(_id):
		_id = "town"
	chests = HOARDS[_id]
	title = TITLES[_id]
	super()
	if _id == "mist":
		get_node("../Weather").mist = 0.030


func _build() -> void:
	_beach()
	match _id:
		"town": _town()
		"isle": _isle()
		"fort": _fort()
		"mist": _mist()
	for i in chests.size():
		_chest(i)
	_crew()
	if Mats.plain:
		Joinery.join(self, get_children().filter(func(n: Node) -> bool: return n is Node3D and n.get_script() == null and not n.has_meta("point") and n != _gate))


func _person(called: String, role: String, look: Dictionary, at: Vector2, yaw: float, lines: Array, deal := Callable(), clip := "Idle") -> Foreigner:
	var f := Foreigner.create(called, role, look, clip, lines, deal)
	_put(f, at, yaw)
	_folk.append(f)
	return f


func _leader(look: Dictionary, at: Vector2, yaw: float, text: String, tree: Callable, called: String, role: String) -> void:
	_lord = Actor.of(look)
	_lord.facing = true
	_lord.rotation.y = yaw
	_put(_lord, at, yaw)
	_folk.append(_lord)
	var p := _point(text, _lord.position, 1.9, func() -> void:
		Interactable.hud(self).converse(tree.call(), called, role, _lord))
	p.available = func() -> bool: return not _war and is_instance_valid(_lord) and _lord.visible and tree.call() != "" and not _fighting_near()
	_lord.set_meta("point", p)


func _calm_guard(at: Vector2, patrol: Array[Vector2]) -> Fighter:
	var g := _guard(at, patrol)
	g.sight_scale = 0.0
	return g


# --- Dyflin ------------------------------------------------------------------

func _town() -> void:
	for h: Array in [[-13.0, 4.0, 1.5], [13.5, 4.5, -1.5], [-20.0, -4.0, 1.5], [21.0, -4.0, -1.5], [-10.5, -18.5, 0.3], [10.5, -19.0, -0.3], [-22.0, -18.0, 0.9], [22.5, -19.0, -0.9], [-12.0, 14.5, 1.3], [13.5, 15.0, -1.4]]:
		_put(Saxon.hut(6.4 if h[0] > 0 else 5.6, 4.4), Vector2(h[0], h[1]), h[2])
	_put(Norse.house(13.0, 6.2), Vector2(2.0, -31.0), 0.0)
	for s: Array in [["fur", -6.5, -1.0, PI * 0.5, Color(0.50, 0.12, 0.10)], ["food", 6.5, -1.0, -PI * 0.5, Color(0.62, 0.42, 0.12)], ["iron", -6.5, -7.0, PI * 0.5, Color(0.14, 0.24, 0.36)], ["east", 6.5, -7.0, -PI * 0.5, Color(0.30, 0.16, 0.36)]]:
		_put(MarketKit.stall(s[0], s[4]), Vector2(s[1], s[2]), s[3])
	for p: Vector2 in [Vector2(-4.0, 9.0), Vector2(5.0, 11.0)]:
		_put(MarketKit.banner(Color(0.10, 0.30, 0.18)), p, 0.2)
	_wall(Vector2(-30, 12), Vector2(-30, -30))
	_wall(Vector2(30, -30), Vector2(30, 12))
	for p: Vector2 in [Vector2(-3, 13), Vector2(-4.2, 12.4), Vector2(8.6, 2.4), Vector2(-8.8, -3.6), Vector2(8.8, -10)]:
		_put(Structures.barrel(), p)
	for p: Vector2 in [Vector2(4.5, 13.5), Vector2(-9, 2.5), Vector2(9.3, -3.8)]:
		_put(Structures.crate(0.8), p, p.x)
	for p: Vector2 in [Vector2(-3.0, 6.0), Vector2(3.4, 6.0), Vector2(-3.6, -12.0), Vector2(3.6, -12.0)]:
		_torch(p)
	# A trader from elsewhere, drawn up next to the hero's ship.
	var other := Structures.longship(Color(0.14, 0.32, 0.22))
	other.position = Vector3(-14.0, -0.05, _terrain.shore_z(-14.0) + 3.0)
	other.rotation.y = -0.15
	add_child(other)
	_put(Structures.campfire(), Vector2(0, -4.5))
	_war = Raids.stands("town") == "raided"
	for g: Array in [[-3.4, 10.5, -3.4, 4.0], [4.2, 7.5, 9.0, 8.5], [-16.0, -11.0, -8.0, -11.5], [15.5, -11.0, 8.0, -12.0], [2.6, -21.5, 6.0, -21.0], [-1.5, -21.5, -5.5, -21.0]]:
		_calm_guard(Vector2(g[0], g[1]), [Vector2(g[0], g[1]), Vector2(g[2], g[3])] as Array[Vector2])
	if _war:
		for g: Node in get_tree().get_nodes_in_group("saxon"):
			g.sight_scale = 1.0
		return
	var red := {"tunic": Color(0.42, 0.14, 0.12), "trim": Color(0.8, 0.66, 0.4), "hair": Color(0.50, 0.26, 0.10), "beard": 0.0, "long_hair": true, "woman": true}
	_person("Muirne", "Yün tüccarı", red, Vector2(-8.0, -1.0), -PI * 0.5, ["Kuzey yünü mü? Bulut gibi.", "Islaksa yarı fiyat, kuruysa altın."], _market)
	_person("Colm", "Baharatçı", {"tunic": Color(0.46, 0.36, 0.16), "trim": Color(0.2, 0.14, 0.1), "hair": Color(0.20, 0.12, 0.08), "beard": 1.0}, Vector2(8.0, -1.0), PI * 0.5, ["Tuzun yoksa kışın yok!", "Bir tutamı bir tavuk eder."], _market)
	_person("Frank Odo", "Demirci", {"tunic": Color(0.18, 0.22, 0.30), "trim": Color(0.5, 0.5, 0.5), "hair": Color(0.56, 0.50, 0.42), "beard": 1.3, "apron": true}, Vector2(-8.0, -7.0), -PI * 0.5, ["Ren çeliği. Eğilir, kırılmaz."], _market)
	_person("Yusuf", "İpekçi", {"tunic": Color(0.30, 0.16, 0.36), "trim": Color(0.85, 0.66, 0.24), "hair": Color(0.06, 0.05, 0.04), "beard": 0.9, "hood": true}, Vector2(8.0, -7.0), PI * 0.5, ["Dokunma. ...Peki dokun. Gördün mü?", "Bunu giyen bir daha yüne dönemez."], _market)
	_person("Aed", "Limancı", {"tunic": Color(0.28, 0.30, 0.22), "trim": Color(0.2, 0.15, 0.1), "hair": Color(0.60, 0.34, 0.12), "beard": 1.2}, Vector2(-2.4, 15.0), -0.5, ["Baş başa bağla, kıç tarafı açıkta kalsın!", "Gormla'yı arıyorsan ateşin başında."])
	_person("Niamh", "Çocuk", {"tunic": Color(0.34, 0.26, 0.16), "trim": Color(0.6, 0.5, 0.3), "hair": Color(0.60, 0.30, 0.10), "beard": 0.0, "long_hair": true, "woman": true, "child": true}, Vector2(3.0, -2.2), 1.0, ["Miğferinde boynuz yok! Annem var demişti.", "Sen gerçekten kuzeyli misin?"]).actor.scale = Vector3.ONE * 0.68
	_leader({"tunic": Color(0.10, 0.28, 0.20), "trim": Color(0.85, 0.68, 0.30), "hair": Color(0.64, 0.60, 0.56), "beard": 0.0, "long_hair": true, "woman": true, "fur": true, "years": 50}, Vector2(0, -7.4), PI, "Gormla ile konuş", func() -> String: return "" if _deal != "" else {"trade": "raid:gormla_again", "tribute": "raid:gormla_pays"}.get(Raids.stands("town"), "raid:gormla"), "Gormla", "Dyflin'in hanımı")


## What the stalls take and give once Gormla has nodded.
func _market() -> Array:
	if _deal != "trade":
		return ["Önce Gormla. Onun başı eğilmeden terazi kalkmaz.", []]
	var rows: Array = []
	for g: String in Raids.GOODS:
		var n := int(Journey.plan.get(g, 0))
		if n > 0:
			var each: int = Raids.GOODS[g][1] * Raids.UNITS
			rows.append({"icon": g, "title": "%s  ·  %d bölme" % [Raids.GOODS[g][0], n], "detail": "Bölmesi %d altın. Köyde yarısı eder." % each, "buttons": [["Sat", true, _sell.bind(g, each)]]})
	rows.append({"icon": "wool", "title": "Bir top ipek", "detail": "40 altın. Evde bekleyen biri varsa çok sevinir.", "buttons": [["Al", Journey.loot >= 40 and Journey.silk == 0, func() -> void:
		Journey.loot -= 40
		Journey.silk = 1
		Sound.play("coin", -6.0)]]})
	rows.append({"icon": "iron", "title": "Ren çeliği", "detail": "24 altına 6 demir.", "buttons": [["Al", Journey.loot >= 24, func() -> void:
		Journey.loot -= 24
		Inventory.add("iron", 6)
		Sound.play("coin", -6.0)]]})
	return ["Ambarındakini göster. Kazancın: %d altın." % Journey.loot, rows]


func _sell(g: String, each: int) -> void:
	Journey.plan[g] = int(Journey.plan[g]) - 1
	Journey.loot += each
	Forge.earn(each)
	Sound.play("coin", -4.0)


# --- Hjaltland -----------------------------------------------------------------

func _isle() -> void:
	for h: Array in [[-14.0, -14.0, 3.2, 0.9], [12.5, -12.0, 2.9, -0.8], [-3.0, -20.0, 3.5, 0.0]]:
		_put(Saxon.roundhouse(h[2]), Vector2(h[0], h[1]), h[3])
	if Raids.stands("isle") == "settled":
		_put(Norse.house(11.0, 5.6), Vector2(14.0, 3.0), -1.2)
		_put(Norse.house(9.0, 5.0), Vector2(-15.0, 2.5), 1.2)
	for k: Array in [[-10, 6, -4, 5], [-10, 6, -11, 0], [6, 6, 11, 2], [18, -4, 20, -16], [-22, -4, -22, -18]]:
		add_child(Saxon.wall(_ground(Vector2(k[0], k[1])), _ground(Vector2(k[2], k[3])), 0.9))
	for i in 5:
		var s := _put(Structures.rune_stone(1.6 + 0.5 * sin(i * 2.0), i + 3), Vector2(16.0 + cos(i * 1.25) * 5.0, 14.0 + sin(i * 1.25) * 4.0), i * 1.1)
		s.name = "Stone%d" % i
	for i in 26:
		var a := i * 2.4
		var p := Vector2(cos(a), sin(a) * 0.8) * (14.0 + i * 1.1) + Vector2(0, -6)
		if _terrain.get_height(p.x, p.y) > 1.3 and _terrain.path_amount(p.x, p.y) < 0.05:
			var rock := MeshInstance3D.new()
			rock.mesh = Flora.rock(i % 3)
			rock.scale = Vector3.ONE * (0.35 + 0.4 * absf(sin(i * 1.3)))
			_put(rock, p, a)
	_put(Structures.campfire(), Vector2(-2, -6))
	_put(MarketKit.fish_rack(4.0), Vector2(5.0, -2.0), 0.4)
	_torch(Vector2(-4.5, -9.0))
	_person("Erlend", "Çoban", {"tunic": Color(0.34, 0.32, 0.28), "trim": Color(0.2, 0.18, 0.15), "hair": Color(0.55, 0.45, 0.30), "beard": 0.7, "fur": true}, Vector2(-7.5, 1.5), 2.6, ["Otuz koyun vardı. Dokuz kaldı.", "Rüzgâra sırtını dönme, kırılır."])
	_person("Unn", "Dokumacı", {"tunic": Color(0.30, 0.34, 0.36), "trim": Color(0.6, 0.6, 0.55), "hair": Color(0.70, 0.58, 0.36), "beard": 0.0, "long_hair": true, "woman": true}, Vector2(7.5, -7.0), 1.0, ["Kışın deniz konuşur, yazın susar. Tersi olmalı."])
	_leader({"tunic": Color(0.26, 0.24, 0.30), "trim": Color(0.7, 0.7, 0.66), "hair": Color(0.86, 0.85, 0.82), "beard": 0.0, "long_hair": true, "woman": true, "years": 80}, Vector2(-2.0, -8.6), PI, "Yaşlı kadınla konuş", _thora, "Thora", "Adanın en yaşlısı")
	if Raids.stands("isle") == "raided":
		_turn()
		# They have learnt to keep watch.
		for p: Vector2 in [Vector2(-5.0, 2.0), Vector2(6.0, -4.0), Vector2(-9.0, -8.0)]:
			var g := _guard(p, [] as Array[Vector2])
			g.fighter_name = "Adalı"


func _thora() -> String:
	if _deal == "visit" and Raids.stands("isle") == "":
		return ""
	if Raids.stands("isle") in ["settled", "allied"]:
		return "" if _share else "raid:thora_home"
	if _landing == 0:
		return "raid:thora"
	return "raid:thora_after" if _landing == 3 and _deal == "" else ""


## Black sails: two boats of them, the second with their chief.
func _raiders() -> void:
	_landing += 1
	if not _hero.armed:
		_hero._arm(true)
	Sound.play("alarm", -4.0)
	var hud := Interactable.hud(self)
	hud.banner("Kara yelkenler!", "Kıyıda karşıla" if _landing == 1 else "Reisleri de indi")
	for i in 4 if _landing == 1 else 5:
		var x := -12.0 + i * 2.2
		var g := _guard(Vector2(x, _terrain.shore_z(x) - 3.0), [] as Array[Vector2])
		g.fighter_name = "Korsan"
		if _landing == 2 and i == 2:
			g.champion = "Kara Hallvard"
			g.full_health = 190.0
			g.health = 190.0
			g.power = 15.0
			_champion = g
		g.alert(false)
	var ship := get_node_or_null("Pirates") as Node3D
	if ship == null:
		ship = Structures.longship(Color(0.05, 0.05, 0.06), Color(0.12, 0.12, 0.13))
		ship.name = "Pirates"
		ship.position = Vector3(-14.0, -0.05, _terrain.shore_z(-14.0) + 4.0)
		ship.rotation.y = -0.2
		add_child(ship)
	Sound.battle = true


# --- Thornbury -------------------------------------------------------------------

func _stakes(a: Vector2, b: Vector2) -> Node3D:
	var n := Saxon.palisade(_ground(a), _ground(b))
	add_child(n)
	return n


func _fort() -> void:
	var l := -19.0
	var r := 19.0
	var t := -31.0
	var b := GATE.y
	_stakes(Vector2(l, b), Vector2(-2.0, b))
	_stakes(Vector2(2.0, b), Vector2(r, b))
	_stakes(Vector2(r, b), Vector2(r, t))
	_stakes(Vector2(r, t), Vector2(l, t))
	_stakes(Vector2(l, t), Vector2(l, -9.5))
	_stakes(Vector2(l, -7.0), Vector2(l, b))
	var loose := _stakes(Vector2(l, -9.5), Vector2(l, -7.0))
	loose.set_meta("point", true)
	var pry := _point("Çürük kazığı sök", _ground(Vector2(l - 1.0, -8.2)), 1.2, func() -> void:
		loose.queue_free()
		Sound.play("chop1", -8.0)
		Paths.current.redo(Rect2(l - 1.0, -10.0, 2.0, 3.5))
		Interactable.hud(self).toast("Surda bir aralık açıldı"), 4.0, "Fixing_Kneeling")
	pry.available = func() -> bool: return is_instance_valid(loose) and not loose.is_queued_for_deletion()
	_gate = _put(Saxon.gate(), GATE)
	for s: float in [-1.0, 1.0]:
		_tower(Vector2(s * 4.2, b - 1.6))
	for h: Array in [[-12.0, -11.0, 0.3], [12.0, -11.5, -0.2], [12.5, -26.0, 1.5]]:
		_put(Saxon.hut(6.0, 4.4), Vector2(h[0], h[1]), h[2])
	_put(Norse.house(11.0, 5.6), Vector2(0.0, -25.0) + Vector2(-5.0, 1.0), 0.0)
	_put(Structures.campfire(), Vector2(0, -12))
	for p: Vector2 in [Vector2(-3.0, 9.0), Vector2(3.0, 9.0), Vector2(-6.0, -6.0), Vector2(7.0, -17.0), Vector2(-9.5, -18.0)]:
		_torch(p)
	for p: Vector2 in [Vector2(5.5, -3.0), Vector2(6.5, -3.6), Vector2(-15.5, -25.0), Vector2(15.0, -3.5)]:
		_put(Structures.barrel(), p)
	_guard(Vector2(0.0, -2.0), [Vector2(0, -2), Vector2(5, -6)] as Array[Vector2])
	_guard(Vector2(-8.0, -15.5), [Vector2(-8, -15.5), Vector2(-8, -22)] as Array[Vector2])
	_guard(Vector2(8.0, -14.5), [Vector2(8, -14.5), Vector2(3, -9)] as Array[Vector2])
	_guard(Vector2(3.5, -17.5), [] as Array[Vector2])
	_guard(Vector2(9.0, -22.0), [Vector2(9, -22), Vector2(3, -22)] as Array[Vector2])
	_guard(Vector2(-14.5, -6.0), [Vector2(-14.5, -6), Vector2(-5, -5)] as Array[Vector2])
	_champion = _guard(Vector2(1.0, -19.0), [] as Array[Vector2])
	_champion.champion = "Wulfgar, Surun Beyi"
	_champion.health = 200.0
	_champion.full_health = 200.0
	_champion.power = 15.0
	if Raids.stands("fort") == "freed":
		return
	var cage := _put(Saxon.cage(), CAGE)
	cage.set_meta("point", true)
	for i in 3:
		var a := Actor.of([{"tunic": Color(0.34, 0.30, 0.26), "hair": Color(0.60, 0.50, 0.30), "beard": 1.5}, {"tunic": Color(0.30, 0.26, 0.22), "hair": Color(0.3, 0.2, 0.12), "beard": 1.1}, {"tunic": Color(0.26, 0.28, 0.24), "hair": Color(0.52, 0.28, 0.12), "beard": 0.0, "long_hair": true, "woman": true}][i], Vector3.ONE * (1.06 if i == 0 else 0.98))
		a.clip = "Sitting_Idle" if i > 0 else "Idle"
		_put(a, CAGE + Vector2(-0.7 + i * 0.7, -0.4 + 0.4 * (i % 2)), PI + i * 0.5)
		_captives.append(a)
	var p := _point("Kafesi kır", _ground(CAGE + Vector2(0, 2.2)), 1.3, _free, 2.6, "Punch_Cross")
	p.available = func() -> bool: return not _freed and not _fighting_near()
	p.name = "CagePoint"


func _tower(at: Vector2) -> void:
	var kit := MeshKit.new()
	var wood := Mats.textured("planks", Color(0.62, 0.55, 0.48))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.beam(wood, Vector3(x * 1.1, -0.4, z * 1.1), Vector3(x, 6.4, z), 0.2)
	kit.box(wood, Transform3D(Basis(), Vector3(0, 4.3, 0)), Vector3(2.4, 0.14, 2.4), 0)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(), Vector3(s * 1.15, 4.85, 0)), Vector3(0.09, 1.0, 2.4), 2)
		kit.box(wood, Transform3D(Basis(), Vector3(0, 4.85, s * 1.15)), Vector3(2.4, 1.0, 0.09), 0)
		kit.box(Norse.sheet("reed"), Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * 0.75, 6.9, 0)), Vector3(1.9, 0.14, 2.9), 0)
	var root := Node3D.new()
	root.add_child(Mats.instance(kit.commit()))
	_put(root, at)
	var archer := Actor.of({"tunic": Color(0.24, 0.30, 0.18), "hair": Color(0.4, 0.3, 0.18), "beard": 0.4, "hood": true})
	archer.clip = "Idle"
	_put(archer, at, PI)
	archer.position.y += 4.38
	archer.rotation.y = PI
	archer.rig.give_bow.call_deferred()
	_folk.append(archer)


## The crew swings a beam at the gate while the hero keeps the arrows off.
func _ram(delta: float) -> void:
	var at := Vector2(_hero.global_position.x, _hero.global_position.z)
	var near := at.distance_to(GATE + Vector2(0, 2.0)) < 6.5 and at.y > GATE.y
	var hud := Interactable.hud(self)
	if not near:
		hud.set_count("", 0.0)
		return
	var rowers := get_tree().get_nodes_in_group("norse").filter(func(n: Node) -> bool: return n is Fighter and n.is_alive())
	var pace := 1.4 + 1.1 * rowers.size()
	if rowers.any(func(n: Node) -> bool: return n.get_meta("who", "") == "Bjorn"):
		pace *= 1.8
	var was := int(_gate_left / 12.5)
	_gate_left -= pace * delta
	if int(_gate_left / 12.5) != was:
		Sound.play_at("chop0", _gate.global_position + Vector3.UP, 4.0, 0.62)
		_hero.shake(0.4)
		var tw := _gate.create_tween()
		tw.tween_property(_gate, "position:z", GATE.y - 0.16, 0.06)
		tw.tween_property(_gate, "position:z", GATE.y, 0.22)
	hud.set_count("Kapı kırılıyor", 100.0 - _gate_left)
	_volley -= delta
	if _volley < 1.1 and not _whistled:
		_whistled = true
		Sound.play("bow_draw", 0.0)
		hud.toast("Ok geliyor! Kalkanını kaldır")
	if _volley <= 0.0:
		_volley = randf_range(3.2, 4.6)
		_whistled = false
		Sound.play("bow_shot", 0.0)
		if _hero.holds_wall() or _hero._rolling > 0.0:
			Sound.play_any("clang", 2, -6.0)
			_hero.shake(0.5)
		else:
			Hero.health = maxf(Hero.health - 13.0, 1.0)
			Hero.hurt.emit(13.0)
			_hero.shake(1.2)
			Sound.play("arrow_hit", 0.0)
	if _gate_left <= 0.0:
		hud.set_count("", 0.0)
		_break_gate()


func _break_gate() -> void:
	_gate_left = 0.0
	Sound.play("tree_fall", 0.0)
	_hero.shake(1.8)
	for c: Node in _gate.find_children("*", "StaticBody3D", true, false):
		c.queue_free()
	for side: String in ["Left", "Right"]:
		var leaf := _gate.get_node(side)
		leaf.create_tween().tween_property(leaf, "rotation", Vector3(-1.35 if side == "Left" else 0.0, 1.9 if side == "Right" else -0.3, 0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Paths.current.redo(Rect2(-3, GATE.y - 2, 6, 4))
	Interactable.hud(self).banner("Kapı düştü!", "İçeri!")
	Hero.write("Thornbury'nin kapısını kırdık. Oklar kalkanımda kaldı.")
	for g: Node in get_tree().get_nodes_in_group("saxon"):
		if g.global_position.distance_to(_gate.global_position) < 20.0:
			g.alert(false)


func _free() -> void:
	_freed = true
	_deal = "freed"
	Sound.play("chop1", -2.0)
	for a in _captives:
		a.clip = "Idle"
		a.follow(_hero, _terrain)
	var hud := Interactable.hud(self)
	hud.bark(_captives[0], "Kuzey... Kuzeyin sesi bu!", 4.0)
	hud.banner("Tutsaklar kurtuldu", "Onları gemiye götür")


# --- The amber coast ---------------------------------------------------------------

func _mist() -> void:
	var wood := [[], [], [], []]
	for i in 900:
		var p := Vector2(fposmod(i * 17.31, 60.0) - 30.0, fposmod(i * 7.77, 70.0) - 42.0)
		if wood[3].size() + wood[0].size() + wood[1].size() + wood[2].size() >= 110:
			break
		if _terrain.path_amount(p.x, p.y) > 0.01 or _terrain.get_height(p.x, p.y) < 1.5 or p.distance_to(GROVE) < 9.0 or wood.any(func(l: Array) -> bool: return l.any(func(x: Transform3D) -> bool: return Vector2(x.origin.x, x.origin.z).distance_to(p) < 3.0)):
			continue
		var kind := 3 if i % 5 == 0 else i % 3
		wood[kind].append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * (0.8 + 0.4 * absf(sin(i * 0.9)))), _ground(p)))
		Structures._solid(self, Vector3(0.6, 4.0, 0.6), _ground(p) + Vector3.UP * 2.0)
	for kind in 4:
		if not wood[kind].is_empty():
			add_child(Flora.multimesh(Flora.tree_mesh(kind, Mats.plain), wood[kind]))
	# White stones on the right way, bones over the wrong ones.
	for i in WAY.size():
		var m := MeshInstance3D.new()
		m.mesh = Flora.rock(i % 3)
		m.material_override = Mats.flat(Color(0.92, 0.91, 0.86), 0.9)
		m.scale = Vector3(0.42, 0.34, 0.42)
		_put(m, WAY[i], i * 1.3)
	for p: Vector2 in [Vector2(6.0, 18.5), Vector2(13.0, 15.0), Vector2(-12.0, -4.5), Vector2(-18.0, -9.5), Vector2(15.0, -9.0), Vector2(21.0, -12.5)]:
		_bone_pole(p)
	for i in 7:
		var a := i / 7.0 * TAU + PI * 0.5 + PI / 7.0
		_put(Structures.rune_stone(2.2 + 0.4 * sin(i * 1.9), i + 11), GROVE + Vector2(cos(a), sin(a)) * 6.4, -a)
	_sacred_tree()
	_torch(GROVE + Vector2(-3.0, 2.2))
	_torch(GROVE + Vector2(3.4, 1.8))
	for g: Array in [[14.0, 14.0, 8.0, 17.0], [-19.0, -10.0, -12.0, -5.0], [20.0, -12.0, 13.0, -8.0], [-3.0, 6.0, -13.0, 12.0]]:
		var f := _guard(Vector2(g[0], g[1]), [Vector2(g[0], g[1]), Vector2(g[2], g[3])] as Array[Vector2])
		f.sight_scale = 0.6
	_leader({"tunic": Color(0.84, 0.82, 0.74), "trim": Color(0.72, 0.44, 0.10), "hair": Color(0.88, 0.86, 0.80), "beard": 0.0, "long_hair": true, "woman": true, "years": 60}, GROVE + Vector2(0.4, 1.6), PI, "Korunun kadınıyla konuş", func() -> String: return "" if _deal != "" else "raid:laima_again" if Raids.stands("mist") == "blessed" else "raid:laima", "Laima", "Korunun bekçisi")


func _bone_pole(p: Vector2) -> void:
	var kit := MeshKit.new()
	var bone := Mats.flat(Color(0.86, 0.82, 0.70), 0.8)
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.4, 0), Vector3(0.1, 2.4, 0)], [0.07, 0.05], 6)
	kit.beam(Mats.textured("bark"), Vector3(-0.7, 2.25, 0), Vector3(0.8, 2.35, 0), 0.06)
	for i in 5:
		var x := -0.55 + i * 0.28
		kit.beam(Mats.flat(Color(0.3, 0.24, 0.17), 0.95), Vector3(x, 2.28, 0), Vector3(x, 1.95 - 0.12 * (i % 2), 0), 0.012)
		kit.beam(bone, Vector3(x, 1.95 - 0.12 * (i % 2), 0), Vector3(x + 0.03, 1.62 - 0.12 * (i % 2), 0.02), 0.045)
	kit.tube(bone, [Vector3(0.1, 2.36, 0.06), Vector3(0.1, 2.55, 0.05), Vector3(0.1, 2.68, 0.0)], [0.07, 0.12, 0.05], 8)
	var root := Node3D.new()
	root.add_child(Mats.instance(kit.commit()))
	_put(root, p, p.x)


func _sacred_tree() -> void:
	var tree := MeshInstance3D.new()
	tree.mesh = Flora.tree_mesh(3, Mats.plain)
	tree.scale = Vector3.ONE * 2.1
	_put(tree, GROVE + Vector2(0, -2.2))
	Structures._solid(self, Vector3(1.0, 4.0, 1.0), _ground(GROVE + Vector2(0, -2.2)) + Vector3.UP * 2.0)
	# Amber among its roots, lit from within.
	var kit := MeshKit.new()
	var amber := Mats.flat(Color(1.0, 0.56, 0.10), 0.15, 0.0, 0.7)
	for i in 16:
		var a := i * 2.4
		var at := Vector3(cos(a) * (0.9 + 0.06 * i), 0.08, sin(a) * (0.9 + 0.05 * i))
		kit.tube(amber, [at, at + Vector3(0.02, 0.07, 0), at + Vector3(0, 0.15, 0)], [0.07 + 0.02 * (i % 3), 0.10 + 0.02 * (i % 3), 0.02], 7)
	var heap := Node3D.new()
	heap.name = "Amber"
	heap.add_child(Mats.instance(kit.commit()))
	heap.add_child(Structures.fire_light(Vector3(0, 0.7, 0.9), 5.0, 1.0))
	heap.set_meta("point", true)
	_put(heap, GROVE + Vector2(0, -2.2))


# --- What was decided -----------------------------------------------------------------

## Called through Story.apply with the "raid" effect of a talk.
func settle(what: String) -> void:
	var hud := Interactable.hud(self)
	match what:
		"deal":
			_deal = "trade"
			hud.toast("Tezgâhlar açık: ambarındakini sat")
		"tribute":
			_deal = "tribute"
			Journey.add_loot(70)
			hud.toast("Muhafızlar sandığı gemiye taşıyor")
		"war":
			_deal = ""
			_turn()
		"nothing": _deal = "visit"
		"defend": _raiders.call_deferred()
		"settled":
			_deal = "settled"
			Journey.plan["wood"] = int(Journey.plan["wood"]) - 1
			hud.banner("Yeni bir ocak", "Hjaltland artık senin de evin")
		"allied":
			_deal = "allied"
			hud.banner("Dost kıyı", "Hjaltland seni unutmaz")
		"share":
			_share = true
			_deal = "visit"
			Inventory.add("wool", 6)
			Inventory.add("fish", 4)
			hud.toast("+6 yün, +4 balık")
		"blessed":
			_deal = "blessed"
			Hero.health = Hero.MAX_HEALTH
			Sound.play("bless", -4.0)
			hud.banner("Arı uyuyor", "Koru seni bıraktı")
		"amber":
			_deal = "blessed"
			Journey.add_loot(60)
		"rob":
			_deal = "cursed"
			Journey.add_loot(160)
			get_node("Amber").visible = false
			Sound.play("howl", -4.0)
			hud.banner("Kemikler bağırıyor", "Gemiye koş!")
			for g: Node in get_tree().get_nodes_in_group("saxon"):
				g.sight_scale = 1.0
				g.alert(false)
			_riders_in = 14.0


## Those who cannot fight run; those who can, turn.
func _turn() -> void:
	_war = true
	if _hero and not _hero.armed:
		_hero._arm(true)
	for p in _folk:
		if is_instance_valid(p):
			p.hide()
			p.process_mode = Node.PROCESS_MODE_DISABLED
			for c: Node in p.find_children("*", "CollisionShape3D", true, false):
				c.set_deferred("disabled", true)
			if p is Foreigner:
				(p as Foreigner).monitorable = false
	for g: Node in get_tree().get_nodes_in_group("saxon"):
		g.sight_scale = 1.0
		if _id == "town" and _hero:
			g.alert(false)


func _on_alerted(who: Fighter) -> void:
	for g: Node in get_tree().get_nodes_in_group("saxon"):
		if g != who and g.global_position.distance_to(who.global_position) < (30.0 if _id == "town" else 13.0):
			g.alert(false)
	Sound.battle = true
	if _id == "town" and not _war:
		_deal = ""
		_turn()
	if not _raised:
		_raised = true
		Interactable.hud(self).toast("Seni gördüler!")


func _champion_down() -> void:
	Interactable.hud(self).set_champion("", 0.0)
	Hero.might += 1
	Journey.add_loot(40)
	Interactable.hud(self).banner("%s düştü" % _champion.champion.get_slice(",", 0), "+40 altın, +1 cesaret")
	Sound.play("cheer", -2.0)


func _on_enraged() -> void:
	_hero.shake(1.2)
	Sound.play("grunt", 2.0)
	Interactable.hud(self).toast("%s öfkelendi!" % _champion.champion.get_slice(",", 0))


func _send_wave() -> void:
	if _id != "mist" or _wave >= 3:
		_riders_in = -1.0
		return
	_wave += 1
	_riders_in = 22.0
	for i in 2:
		var at: Vector2 = [Vector2(16, 14), Vector2(-18, -10), Vector2(20, -12)][(_wave + i) % 3]
		var g := _guard(at, [] as Array[Vector2])
		g.health = 46.0
		g.alert(false)


func _land() -> void:
	_hero.place(_ground(Vector2(3.2, _terrain.shore_z(3.0) - 6.0)) + Vector3.UP * 0.2, 0.0)
	# In a market nobody walks about with a drawn sword.
	if _id in ["town", "isle"] and not _war:
		_hero._arm(false)
	_hero.set_enabled(false)
	_refresh()
	await Curtain.tell(Raids.PLACES[_id]["lines"])
	_hero.set_enabled(true)
	await Curtain.open(1.6)
	var hud := Interactable.hud(self)
	hud.banner(Raids.PLACES[_id]["n"], Raids.PLACES[_id]["land"])
	await get_tree().create_timer(5.0).timeout
	hud.bark(_hero, {"town": "Kılıç kında. Önce konuşulur.", "isle": "Burada alınacak bir şey yok. Bakalım ne verilecek.", "fort": "Ön kapı ya da arka kazıklar. Seçmek bana kaldı.", "mist": "Beyaz taşlar... Biri yol bırakmış."}[_id], 6.0)


func _process(delta: float) -> void:
	super(delta)
	if _over:
		return
	if _id == "fort" and _gate_left > 0.0 and _hero.enabled:
		_ram(delta)
	if _id == "isle" and _landing in [1, 2] and not Interactable.hud(self).talking():
		var left := get_tree().get_nodes_in_group("saxon").filter(func(f: Fighter) -> bool: return f.is_alive()).size()
		if left == 0:
			if _landing == 1:
				if _next_boat < 0.0:
					_next_boat = 7.0
					Interactable.hud(self).toast("Ufukta bir yelken daha...")
				_next_boat -= delta
				if _next_boat <= 0.0:
					_raiders()
			else:
				_landing = 3
				_hero._arm(false)
				Sound.battle = false
				Sound.play("cheer", -2.0)
				Interactable.hud(self).banner("Ada ayakta", "Thora seni bekliyor")
	if _id == "mist":
		_bones -= delta
		if _bones <= 0.0:
			_bones = randf_range(5.0, 9.0)
			# Bones knock where no one should go.
			var poles := [Vector2(13.0, 15.0), Vector2(-18.0, -9.5), Vector2(21.0, -12.5)]
			Sound.play_at("click", _ground(poles.pick_random()) + Vector3.UP * 2.0, 2.0, randf_range(0.6, 0.8))


func _refresh() -> void:
	var hud := Interactable.hud(self)
	var rows: Array = []
	var goal: Node3D = _ship
	var word := "Gemi"
	var all: bool = chests.size() > 0 and _opened == chests.size()
	match _id:
		"town":
			if _war:
				rows.append(["Sandıklar  %d / %d" % [_opened, chests.size()], all])
			elif _deal == "trade":
				rows.append(["Ambarındakini tezgâhlarda sat", Raids.GOODS.keys().all(func(g: String) -> bool: return int(Journey.plan.get(g, 0)) == 0)])
			elif _deal == "":
				rows.append(["Gormla ile konuş", false])
				goal = _lord
				word = "Gormla"
		"isle":
			if _landing in [1, 2]:
				rows.append(["Korsanları karşıla", false])
				goal = null
			elif _thora() != "" and not _war:
				rows.append(["Thora ile konuş", false])
				goal = _lord
				word = "Thora"
		"fort":
			if _gate_left > 0.0 and absf(_hero.global_position.x) < 30.0 and _hero.global_position.z > GATE.y:
				rows.append(["Kapıyı kır: yaklaş, kalkanını kaldır", false])
				rows.append(["Ya da batı surundaki çürük kazığı sök", false])
				goal = _gate
				word = "Kapı"
			elif not _captives.is_empty() and not _freed:
				rows.append(["Tutsakları kurtar", false])
				goal = get_node("CagePoint")
				word = "Kafes"
			rows.append(["Sandıklar  %d / %d" % [_opened, chests.size()], all])
		"mist":
			if _deal == "":
				rows.append(["Beyaz taşları izle, koruyu bul", false])
				goal = _lord if _hero.global_position.distance_to(_lord.global_position) < 12.0 else null
				word = "Koru"
	if _deal == "trade":
		rows.append(["Kese  %d altın" % Journey.loot, Journey.loot > 0])
	elif _id != "isle" or Journey.loot > 0:
		rows.append(["Ambar  %d / %d altın" % [Journey.loot, Journey.hold()], Journey.loot > 0])
	if _deal != "" or Journey.loot > 0:
		rows.append(["Gemiye dön", false])
	hud.set_mission(title, rows)
	hud.set_goal(goal, word)


func _board() -> void:
	if _over:
		return
	var hud := Interactable.hud(self)
	if _landing in [1, 2]:
		hud.bark(_hero, "Söz verdim. Onları burada bırakamam.", 4.0)
		return
	if Journey.loot == 0 and _deal == "" and not _ship.has_meta("warned"):
		_ship.set_meta("warned", true)
		hud.bark(_hero, "Ellerim boş. Böyle mi döneceğim?", 4.0)
		return
	if _freed and _captives.any(func(a: Actor) -> bool: return a.global_position.distance_to(_hero.global_position) > 14.0):
		hud.bark(_hero, "Tutsaklar geride kaldı!", 4.0)
		return
	_over = true
	if _war and _id != "fort":
		_deal = ""
	Journey.deal = _deal
	_finish(Journey.Outcome.VICTORY if Journey.loot > 0 or _deal != "" else Journey.Outcome.EMPTY, 0.0)
