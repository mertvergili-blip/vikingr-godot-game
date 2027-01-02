class_name Neighbours
extends Node3D

## The two places across the water: Silfrvik with its market on the far
## shore, and the treeless fishing isle Hrafney. Prices there move with the
## day, so it pays to know what is wanted where.

const MARKET := Vector2(48, 166)
const ISLE := Vector2(-72, 100)
const NEAR := 62.0
const FAR := 85.0
const BEACON_WOOD := 12
## What each trader in Silfrvik pays on a plain day.
const BUYS := {
	"Yrsa": {"hide": 13, "wool": 7},
	"Ketil": {"fish": 5, "meat": 6, "egg": 5, "milk": 6, "wheat": 3},
	"Orm": {"iron": 4, "wood": 1},
}
## What the isle sells, and how many a day.
const CATCH := {"fish": 2, "wool": 3, "egg": 2}
const STOCK := 10
## What the traders say by their own fire once the stalls are shut.
const NIGHT := {
	"Yrsa": ["Tezgâh sabah açılır. Ama ateş herkese yanar, otur.", "Gündüz post satarım. Gece onları onarırım."],
	"Ketil": ["Kokuya geldin, değil mi? Herkes kokuya gelir.", "Bu saatte satış yok. Çorba var."],
	"Orm": ["Gece demir satmam. Gece satılan demir kan kokar.", "Björn'e selam söyle. Küreğini hâlâ saklıyorum."],
	"Davud": ["Evimde alışveriş yapmam. Evimde misafir ağırlarım.", "Lambayı annem verdi. Dört bin fersah taşıdım."],
	"Kark": ["Rüzgâr kesilmiş. Yarın erken çıkarım.", "Ayakkabını çıkarma. Yer balık."],
}
const PURSE := 70

var _terrain: Terrain
## Details, people and fires, shown only from near by.
var _fine: Array[Node3D] = []
var _people: Array[Array] = [[], []]
var _queue: Array = []
var _look_in := 0.0
var _fire: Node3D
var _beacon: InteractPoint
var _docks: Array[Node3D] = []
## Who sleeps where; filled with things once the hero comes near.
var _homes := {}
var _near := [false, false]
var _night := [false, false]


func _ready() -> void:
	add_to_group("neighbours")
	_terrain = get_tree().get_first_node_in_group("terrain")
	for i in 2:
		var n := Node3D.new()
		n.visible = false
		add_child(n)
		_fine.append(n)
	_build_market()
	_build_isle()
	SaveGame.loaded.connect(_show_fire)
	_show_fire()


func _put(n: Node3D, mid: Vector2, x: float, z: float, yaw: float, into: Node3D = self, up := 0.0) -> Node3D:
	n.position = Vector3(mid.x + x, _terrain.get_height(mid.x + x, mid.y + z) + up, mid.y + z)
	n.rotation.y = yaw
	into.add_child(n)
	return n


## A landing stage that starts on the beach and runs out along `dir`.
func _dock(mid: Vector2, dir: Vector2, length: float) -> void:
	var at := mid
	while _terrain.get_height(at.x, at.y) > 0.55:
		at += dir * 0.25
	var d := Structures.dock(length)
	at -= dir * 1.2
	d.position = Vector3(at.x, 0.62, at.y)
	d.rotation.y = atan2(dir.x, dir.y)
	add_child(d)
	_docks.append(d)


## For phones: stalls, houses and barrels drawn in a few large pieces.
func join_up() -> void:
	Joinery.join(self, get_children().filter(func(n: Node) -> bool: return n is Node3D and not _fine.has(n) and not n is InteractPoint and n.get_script() == null))
	var all := get_children().filter(func(n: Node) -> bool: return n.is_in_group("joined"))
	for i in 2:
		Afar.watch(self, [MARKET, ISLE][i], all.filter(func(m: MeshInstance3D) -> bool: return ((m.global_transform * m.get_aabb()).get_center().x > 0.0) == (i == 0)))
	for near in _fine:
		var was := near.visible
		near.visible = true
		Joinery.join(near, near.get_children().filter(func(n: Node) -> bool: return n.get_script() == null and not n is MultiMeshInstance3D))
		near.visible = was


func _build_market() -> void:
	var m := MARKET
	for who: String in Homes.ACROSS:
		var h: Dictionary = Homes.ACROSS[who]
		var n := Homes.raise(who, h.build, h.into)
		n.position = Vector3(h.at.x, Homes.floor_over(_terrain, h.at, Homes.room(who).out), h.at.y)
		n.rotation.y = h.at.z
		add_child(n)
		_homes[who] = n.find_children("*", "Dwelling", false, false)[0]
	_dock(m, Vector2(0, -1), 12.0)
	var near := _fine[0]
	_put(MarketKit.stall("fur", Color(0.50, 0.12, 0.10)), m, -5.2, -5.2, PI * 0.5)
	_put(MarketKit.stall("food", Color(0.62, 0.42, 0.12)), m, 5.2, -5.2, -PI * 0.5)
	_put(MarketKit.stall("iron", Color(0.14, 0.24, 0.36)), m, -5.2, 0.6, PI * 0.5)
	_put(MarketKit.stall("east", Color(0.16, 0.34, 0.24)), m, 5.2, 0.6, -PI * 0.5)
	_put(MarketKit.banner(Color(0.50, 0.12, 0.10)), m, -2.6, -11.0, 0.3)
	_put(MarketKit.banner(Color(0.16, 0.26, 0.40)), m, 2.6, -11.0, -0.2)
	# A trading ship drawn up on the beach.
	var ship := Structures.longship()
	_put(ship, m, 15.5, -10.5, 0.55, self, 0.55)
	_put(Structures.campfire(), m, 0, 2.8, 0.0, near)
	_put(Structures.bench(), m, 0, 4.9, 0.0, near)
	for p: Array in [[-3.4, -7.9, 0.0], [-3.1, 2.9, 0.4], [3.5, -8.1, 1.0], [7.6, -2.3, 0.0], [-7.4, -2.5, 0.3], [-8.0, -2.0, 0.9]]:
		_put(Structures.barrel(), m, p[0], p[1], p[2], near)
	for p: Array in [[3.9, -8.9, 0.4, 0.8], [8.3, -2.6, 0.2, 0.7], [-3.9, -8.9, 0.7, 0.65], [1.9, -13.2, 0.3, 0.7]]:
		_put(Structures.crate(p[3]), m, p[0], p[1], p[2], near)
	_put(Structures.boat(), m, -8.5, -14.0, 0.8, near)
	near.add_child(MarketKit.trodden(_terrain, [[m + Vector2(0, -16), m + Vector2(0, 7), 2.6], [m + Vector2(0, -2), m + Vector2(0, -2), 5.5], [m + Vector2(0, 2), m + Vector2(-11, 3), 1.2], [m + Vector2(0, 2), m + Vector2(11, 3.5), 1.2]], Rect2(m - Vector2(14, 19), Vector2(28, 30))))
	_grow(near, m, 17.0, 900)
	_people[0] = [
		["Yrsa", "Kürkçü", {"tunic": Color(0.42, 0.16, 0.14), "trim": Color(0.8, 0.66, 0.4), "hair": Color(0.50, 0.30, 0.14), "beard": 0.0, "long_hair": true, "woman": true, "fur": true}, "Idle", ["Kurt postu mu o? Elini çabuk tut, bugün alıyorum.", "Yünü ıslak getirme, tartarken anlarım."], Vector2(-6.5, -5.2), -PI * 0.5, _trade.bind("Yrsa")],
		["Ketil", "Aşçı", {"tunic": Color(0.50, 0.38, 0.20), "trim": Color(0.3, 0.2, 0.1), "hair": Color(0.24, 0.15, 0.09), "beard": 1.0, "apron": true}, "Idle", ["Taze balık! Bu sabah denizdeydi!", "Aç yola çıkılmaz. Aç pazarlık hiç yapılmaz."], Vector2(6.5, -5.2), PI * 0.5, _trade.bind("Ketil")],
		["Orm", "Silahçı", {"tunic": Color(0.20, 0.24, 0.30), "trim": Color(0.5, 0.5, 0.5), "hair": Color(0.58, 0.55, 0.50), "beard": 1.4, "apron": true, "years": 55}, "Idle", ["Björn'ü tanırım. İyi döver, pahalı satar.", "Bu kürekler dişbudak. Denize küfretmezler."], Vector2(-6.5, 0.6), -PI * 0.5, _trade.bind("Orm")],
		["Davud", "Doğulu tüccar", {"tunic": Color(0.12, 0.30, 0.26), "trim": Color(0.85, 0.66, 0.24), "hair": Color(0.07, 0.05, 0.04), "beard": 0.9, "hood": true}, "Idle_Talking", ["Miklagard'da evlerin damı altın gibi parlar.", "Üç nehir, iki deniz geçtim. Bir bakmadan geçme."], Vector2(6.5, 0.6), PI * 0.5, _trade.bind("Davud")],
		["Arnkel", Allies.LIST["Arnkel"]["role"], Allies.LIST["Arnkel"]["look"], "Idle", ["Bu kıyıdaki her gemi bana selam verir.", "Yüksek koltuğa yakın oturmayan adamı kimse hatırlamaz."], Vector2(2.4, 4.4), 0.5, _arnkel, Vector3(1.05, 1.03, 1.05)],
		["Solveig", "Silfrvikli", {"tunic": Color(0.24, 0.34, 0.44), "trim": Color(0.8, 0.74, 0.5), "hair": Color(0.72, 0.56, 0.30), "beard": 0.0, "long_hair": true, "woman": true}, "Idle_Talking", ["{wanted}", "Karşı köyden misin? Gün batınca ateşinizi görürüz."], Vector2(1.9, -7.6), 2.4, Callable()],
		["Haki", "Gemici", {"tunic": Color(0.34, 0.28, 0.20), "trim": Color(0.2, 0.15, 0.1), "hair": Color(0.45, 0.22, 0.08), "beard": 1.2}, "Idle", ["Hrafney'de tek ağaç yoktur. Odun götüren eli boş dönmez.", "{wanted}"], Vector2(-1.5, -10.4), -0.6, Callable()],
	]


func _build_isle() -> void:
	var m := ISLE
	_dock(m, Vector2(0.62, -0.78).normalized(), 9.0)
	var near := _fine[1]
	_put(Structures.campfire(), m, 2.0, 0.5, 0.0, near)
	_put(Structures.bench(), m, 2.0, 3.0, 0.0, near)
	_put(MarketKit.fish_rack(4.4), m, 9.5, 3.5, 1.2)
	_put(MarketKit.fish_rack(3.6), m, 10.6, -0.5, 1.5)
	_put(Structures.boat(), m, 4.5, -12.5, 0.7, near)
	for p: Array in [[5.2, 6.8, 0.0], [5.9, 7.3, 0.6], [-2.9, -5.4, 0.0]]:
		_put(Structures.barrel(), m, p[0], p[1], p[2], near)
	var top := Vector2(-9, 5)
	var fire := MarketKit.beacon()
	_put(fire, m, top.x, top.y, 0.3)
	_fire = Node3D.new()
	_fire.add_child(Structures.flames(Vector3(0, 1.2, 0), 1.5))
	_fire.add_child(Structures.smoke(Vector3(0, 2.4, 0), 1.4))
	_fire.add_child(Structures.fire_light(Vector3(0, 2.4, 0), 20.0, 2.2))
	fire.add_child(_fire)
	for i in 3:
		_put(Structures.rune_stone(2.0 + i * 0.3, 20 + i), m, top.x - 2.6 + i * 1.5, top.y + 2.9, PI + (i - 1) * 0.3)
	_beacon = InteractPoint.create("İşaret ateşini yak: %d odun" % BEACON_WOOD, 2.9, _light, 2.5)
	_beacon.available = func() -> bool: return Hero.has("isle_asked") and not Hero.has("isle_fire") and Inventory.get_amount("wood") >= BEACON_WOOD
	_put(_beacon, m, top.x, top.y, 0.0)
	near.add_child(MarketKit.trodden(_terrain, [[m + Vector2(2, 0.5), m + Vector2(2, 0.5), 4.0], [m + Vector2(2, 0), m + Vector2(9, -9), 1.1], [m + Vector2(2, 1), m + Vector2(-6, 4), 0.9], [m + Vector2(2, 1), m + Vector2(9, 2), 1.3]], Rect2(m - Vector2(11, 13), Vector2(25, 26))))
	_grow(near, m, 17.0, 800)
	_people[1] = [
		["Gro", "Hrafney'in büyüğü", Allies.LIST["Gro"]["look"], "Idle", ["Bu adada rüzgâr herkesi adıyla çağırır.", "Kuzgunlar geldi mi fırtına arkalarındadır."], Vector2(0.2, -1.6), 2.6, _gro],
		["Kark", "Balıkçı", {"tunic": Color(0.36, 0.34, 0.28), "trim": Color(0.25, 0.2, 0.15), "hair": Color(0.60, 0.42, 0.20), "beard": 1.1}, "Idle", ["Balık çok, ateş az. Çiğ yemeye alıştık.", "Koyunlar dolaşır, kaçacak yerleri yok."], Vector2(7.2, 1.2), -1.2, _kark],
		["Inga", "Gro'nun torunu", {"tunic": Color(0.52, 0.34, 0.20), "trim": Color(0.8, 0.7, 0.4), "hair": Color(0.78, 0.62, 0.34), "beard": 0.0, "long_hair": true, "woman": true, "child": true}, "Idle", ["Senin köyünde ağaç var mı? Kaç tane?", "Ben kuzgunlara ekmek veriyorum. Onlar da bana bakıyor."], Vector2(3.9, -2.4), 0.8, Callable(), Vector3.ONE * 0.74],
	]


## Tufts of grass off the trodden ground.
func _grow(into: Node3D, mid: Vector2, radius: float, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(mid.x)
	var list: Array = []
	for i in count:
		var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (radius + 6.0)
		var y := _terrain.get_height(mid.x + p.x, mid.y + p.y)
		if y < 1.0 or p.length() < 5.5 or absf(p.x) < 2.6:
			continue
		var s := rng.randf_range(0.6, 1.3)
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, y - 0.04, p.y)))
	var mi := Flora.multimesh(Flora.tuft("tuft.png", 0.62, Color(0.44, 0.52, 0.36)), list)
	mi.position = Vector3(mid.x, 0, mid.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	into.add_child(mi)


# --- coming and going --------------------------------------------------------

func _process(delta: float) -> void:
	# One house or person a frame, so arriving never stutters.
	if not _queue.is_empty():
		_settle(_queue.pop_front())
	var eye := get_viewport().get_camera_3d()
	var shut := eye != null and Indoors.sealed(eye.global_position)
	for i in 2:
		_fine[i].visible = _near[i] and not shut
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.5
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero == null:
		return
	var at := Vector2(hero.global_position.x, hero.global_position.z)
	for i in 2:
		var far := at.distance_to([MARKET, ISLE][i])
		if not _near[i] and far < NEAR:
			_near[i] = true
			_gather(i)
		elif _near[i] and far > FAR:
			_near[i] = false
			_queue.clear()
			_send_off(i)
		elif _near[i] and _queue.is_empty() and _night[i] != (GameClock.get_period() == "night") and (far > 30.0 or _alone(hero.global_position)):
			# Out to the stalls in the morning, home to the fire at dusk,
			# while nobody is looking.
			_send_off(i)
			_gather(i)
		if far < 20.0 and not Hero.has(["seen_market", "seen_isle"][i]) and hero.get("enabled"):
			_arrive(i)


func _gather(i: int) -> void:
	_night[i] = GameClock.get_period() == "night"
	for who: String in _homes:
		if (_homes[who] as Dwelling).is_bare() and (Homes.ACROSS[who].at.x > 0.0) == (i == 0):
			_queue.append([i, who])
	for who: Array in _people[i]:
		_queue.append([i, who])


func _send_off(i: int) -> void:
	for f: Node in get_tree().get_nodes_in_group("across%d" % i):
		f.queue_free()


## Behind a shut door with nobody else in the room.
func _alone(at: Vector3) -> bool:
	var r := Indoors.room(at)
	return r != null and r.is_shut() and not get_tree().get_nodes_in_group("across").any(func(f: Node3D) -> bool: return r.holds(f.global_position))


func _settle(job: Array) -> void:
	if job[1] is String:
		(_homes[job[1]] as Dwelling).furnish(Homes.inside(job[1]))
		return
	var w: Array = job[1]
	var said: Array = w[4].map(func(l: String) -> String: return l.replace("{wanted}", "Bugün pazarda en çok %s aranıyor." % _name(wanted()).to_lower()))
	var f := Foreigner.create(w[0], w[1], w[2], w[3], said, w[7], w[8] if w.size() > 8 else Vector3.ONE)
	f.add_to_group("across")
	f.add_to_group("across%d" % job[0])
	var host: String = "Gro" if w[0] == "Inga" else w[0]
	if _night[job[0]] and _homes.has(host):
		if NIGHT.has(host):
			f.deals = Callable()
			f.lines = NIGHT[host]
		f.position = Homes.AT_HOME if host == w[0] else Vector3(-0.6, 0, 1.7)
		f.rotation.y = PI if host == w[0] else 0.9
		(_homes[host] as Dwelling).take_in(f)
		return
	_put(f, [MARKET, ISLE][job[0]], w[5].x, w[5].y, w[6], _fine[job[0]])


func _arrive(i: int) -> void:
	Hero.flags[["seen_market", "seen_isle"][i]] = true
	Fame.add_player_fame(3)
	var hud := Interactable.hud(self)
	if i == 0:
		hud.banner("Silfrvik", "Dört tezgâh, her gün değişen fiyatlar")
		Hero.write("Fiyordu kürekle geçtim. Silfrvik pazarında dört dil duydum.")
	else:
		hud.banner("Hrafney", "Kuzgunlar Adası. Burada tek bir ağaç yok")
		Hero.write("Kuzgunlar Adası'na çıktım. Rüzgâr orada hiç susmuyor.")


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if not Rowboat.mended():
		return out
	if Hero.has("isle_asked") and not Hero.has("isle_fire"):
		out.append("Hrafney'in işaret ateşi: odun %d/%d" % [mini(Inventory.get_amount("wood"), BEACON_WOOD), BEACON_WOOD])
	if not Hero.has("seen_market"):
		out.append("Kayıkla karşı kıyıya, Silfrvik pazarına git")
	elif not Hero.has("seen_isle"):
		out.append("Batıdaki Hrafney adasını gör")
	return out


func goal() -> Array:
	if not Rowboat.mended():
		return []
	if Hero.has("isle_asked") and not Hero.has("isle_fire") and Inventory.get_amount("wood") >= BEACON_WOOD:
		return [_beacon, "İşaret ateşi"]
	if not Hero.has("seen_market"):
		return [_docks[0], "Silfrvik"]
	if not Hero.has("seen_isle"):
		return [_docks[1], "Hrafney"]
	if Allies.waiting().is_empty() and not Allies.called("Arnkel") and not Allies.called("Gro"):
		for who: String in Allies.LIST:
			if Allies.can_call(who):
				return [_docks[0 if who == "Arnkel" else 1], "Arnkel" if who == "Arnkel" else "Gro"]
	return []


# --- trade -------------------------------------------------------------------

static func _name(res: String) -> String:
	return {"wood": "Odun", "wheat": "Buğday", "fish": "Balık", "wool": "Yün", "milk": "Süt", "egg": "Yumurta", "meat": "Et", "hide": "Post", "iron": "Demir"}[res]


## The good everyone in Silfrvik wants today.
static func wanted() -> String:
	return ["hide", "fish", "wool", "meat", "egg", "iron", "milk"][absi(hash("wanted%d" % GameClock.day)) % 7]


static func _today(res: String) -> float:
	if res == wanted():
		return 1.8
	return 0.85 + (absi(hash("%s%d" % [res, GameClock.day])) % 46) * 0.01


static func _mark(who: String, what: String) -> int:
	var v: Array = Hero.flags.get("trade_%s_%s" % [who, what], [-1, 0])
	return int(v[1]) if int(v[0]) == GameClock.day else 0


static func _set_mark(who: String, what: String, value: int) -> void:
	Hero.flags["trade_%s_%s" % [who, what]] = [GameClock.day, value]


## 1 after a good bargain today, -1 after a bad one.
static func price(who: String, res: String) -> int:
	var bargain := _mark(who, "haggle")
	return maxi(1, roundi(BUYS[who][res] * _today(res) * (1.2 if bargain > 0 else 0.9 if bargain < 0 else 1.0) * Allies.market()))


static func odds() -> float:
	return clampf(0.40 + 0.08 * Hero.cunning, 0.15, 0.90)


func _trade(who: String) -> Array:
	if GameClock.get_period() == "night":
		return ["Tezgâh kapandı. Gün doğunca gel.", []]
	var rows: Array = []
	var words: String = {"Yrsa": "Postu göster, gerisini konuşuruz.", "Ketil": "Ne avladıysan tencerede yeri var.", "Orm": "Demir alırım, demir satarım.", "Davud": "Uzaktan geldim, uzağı satarım."}[who]
	if BUYS.has(who):
		var purse := PURSE - _mark(who, "spent")
		if Allies.market() > 1.0:
			words = "Arnkel'in dostu bizim dostumuzdur."
		elif Allies.market() < 1.0:
			words = "Arnkel senden hoşnut değil. Fiyatlar da değil."
		words += "\nBugün verecek %d altını var. En çok aranan: %s" % [purse, _name(wanted())]
		if _mark(who, "haggle") == 0:
			rows.append({"icon": "gold", "title": "Pazarlık et", "detail": "Günde bir kez. Tutma ihtimali %%%d (kurnazlık). Tutarsa %%20 fazla öder, tutmazsa %%10 az" % roundi(odds() * 100.0), "buttons": [["Dene", true, _haggle.bind(who)]]})
		for res: String in BUYS[who]:
			var have: int = Inventory.get_amount(res)
			if have > 0:
				var each := price(who, res)
				var most := mini(have, purse / each)
				while most > 0 and Craft.worth(res, most, each) > purse:
					most -= 1
				rows.append({"icon": res, "title": "%s  ×%d%s" % [_name(res), have, Craft.tag(res)], "detail": "Tanesi %d altın%s" % [each, "  ·  bugün çok aranıyor" if res == wanted() else ""],
					"buttons": [["1 sat", most > 0, _sell.bind(who, res, 1)], ["%d sat" % most if most > 1 else "Hepsi", most > 1, _sell.bind(who, res, most)]]})
	var gold: int = Inventory.get_amount("gold")
	if who == "Orm":
		rows.append({"icon": "iron", "title": "Demir satın al", "detail": "Björn'den ucuz", "buttons": [["5 altın", gold >= 5, _buy.bind("iron", 5)]]})
		if not Hero.has("long_oars"):
			rows.append({"icon": "wood", "title": "Dişbudak kürekler", "detail": "Kayığın dörtte bir daha hızlı gider", "buttons": [["45 altın", gold >= 45, _own.bind("long_oars", 45, "Dişbudak kürekler", "Orm'dan dişbudak kürekler aldım. Kayık artık suyu yarıyor.")]]})
	if who == "Davud":
		if not Hero.has("arm_ring"):
			rows.append({"icon": "gold", "title": "Gümüş kol halkası", "detail": "Koluna takarsın. Şöhret +10", "buttons": [["70 altın", gold >= 70, _ring]]})
		if not Hero.has("eastern_cloth"):
			rows.append({"icon": "wool", "title": "Doğu kumaşı", "detail": "Auður'un yıllardır istediği mavi. Köyde seni daha çok sever", "buttons": [["30 altın", gold >= 30, _cloth]]})
		rows.append({"icon": "gold", "title": "Uzak diyarları anlat", "detail": "", "buttons": [["Dinle", true, _tale]]})
	return [words, rows]


func _haggle(who: String) -> void:
	var won := randf() < odds()
	_set_mark(who, "haggle", 1 if won else -1)
	Sound.play("coin" if won else "fail", -6.0)
	Interactable.hud(self).toast("El sıkıştınız: %20 fazla ödeyecek" if won else "Kaşları çatıldı: bugün %10 az ödeyecek")
	SaveGame.request()


func _sell(who: String, res: String, amount: int) -> void:
	var sum := Craft.worth(res, amount, price(who, res))
	if Inventory.get_amount(res) < amount or sum > PURSE - _mark(who, "spent"):
		return
	_set_mark(who, "spent", _mark(who, "spent") + sum)
	Inventory.add(res, -amount)
	Inventory.add("gold", sum)
	Forge.earn(sum)
	Sound.play("coin", -6.0)


func _pay(gold: int) -> bool:
	if Inventory.get_amount("gold") < gold:
		return false
	Inventory.add("gold", -gold)
	Sound.play("coin", -6.0)
	return true


func _buy(res: String, gold: int) -> void:
	if _pay(gold):
		Inventory.add(res, 1)


func _own(flag: String, gold: int, label: String, saga: String) -> void:
	if Hero.has(flag) or not _pay(gold):
		return
	Hero.flags[flag] = true
	Hero.write(saga)
	Interactable.hud(self).toast("%s artık senin" % label)
	SaveGame.request()


func _ring() -> void:
	if Hero.has("arm_ring"):
		return
	_own("arm_ring", 70, "Gümüş kol halkası", "Kolumda Doğu gümüşü var. İnsan önce koluma, sonra yüzüme bakıyor.")
	if Hero.has("arm_ring"):
		Fame.add_player_fame(10)
		get_tree().call_group("player", "dress")


func _cloth() -> void:
	if Hero.has("eastern_cloth"):
		return
	_own("eastern_cloth", 30, "Doğu kumaşı", "Auður için karşı kıyıdan mavi kumaş getirdim.")
	if Hero.has("eastern_cloth"):
		Folk.deed("cloth")


func _tale() -> void:
	var tales := ["Miklagard'ın surları üç kat. İçinde bizim bütün fiyort kadar insan uyur.", "Kumdan bir deniz gördüm. Gemiler dört ayaklıydı ve su içmiyorlardı.", "Bir kral bana sordu: kuzeyde güneş gerçekten hiç batmaz mı? Yazın, dedim. İnanmadı.", "Nehirde gemiyi sırtımızda taşıdık. Yedi gün. Sekizinci gün şarkı söylüyorduk."]
	var k := int(Hero.flags.get("davud_tale", 0))
	Hero.flags["davud_tale"] = (k + 1) % tales.size()
	Interactable.hud(self).toast(tales[k])
	Sound.say("Davud", "talk", null, -5.0)


# --- Hrafney -----------------------------------------------------------------

static func _friend() -> bool:
	return Hero.has("isle_fire")


func _gro() -> Array:
	var rows: Array = []
	var words := "Adada tek ağaç yok, {name}. Odun getirene altın veririz."
	if not Hero.has("isle_asked"):
		words = "Geçen kış iki kayık sisin içinde kayayı buldu. Tepedeki ateş yansaydı evlerini bulurlardı. Ama yakacak odunumuz yok."
		rows.append({"icon": "wood", "title": "İşaret ateşi için odun getir", "detail": "%d odun. Tepedeki taş çembere yığacaksın" % BEACON_WOOD, "buttons": [["Söz ver", true, _promise]]})
	elif not Hero.has("isle_fire"):
		words = "Tepedeki çember hâlâ soğuk. %d odun yeter." % BEACON_WOOD
	else:
		words = "Ateşini her gece görüyoruz, {name}. Hrafney'de sana kapı kapanmaz."
	if Allies.words("Gro") != "":
		words = Allies.words("Gro")
	if Hero.has("isle_asked"):
		rows.append_array(Allies.call_row("Gro", _call.bind("Gro")))
	var left := 20 - _mark("Gro", "wood")
	var have: int = Inventory.get_amount("wood")
	var each := _wood_price()
	var most := mini(have, left)
	rows.append({"icon": "wood", "title": "Odun  ×%d" % have, "detail": "Tanesi %d altın. Bugün %d tane daha alır" % [each, left],
		"buttons": [["1 sat", most > 0, _sell_wood.bind(1)], ["%d sat" % most if most > 1 else "Hepsi", most > 1, _sell_wood.bind(most)]]})
	return [Story.fill(words), rows]


static func _wood_price() -> int:
	return 3 + (1 if _friend() else 0) + (1 if Allies.sworn("Gro") else 0) - (1 if Allies.pact("Gro") == "sour" else 0)


static func _stock() -> int:
	return STOCK * 2 if Allies.sworn("Gro") else STOCK


func _arnkel() -> Array:
	return [Story.fill(Allies.words("Arnkel")), Allies.call_row("Arnkel", _call.bind("Arnkel"))]


## Asking one of the two leaders to the hall.
func _call(who: String) -> void:
	var hud := Interactable.hud(self)
	hud.close_panel()
	var at: Foreigner = null
	for f: Foreigner in get_tree().get_nodes_in_group("across"):
		if f.npc_name == who:
			at = f
	hud.converse("ally:%s:call" % who, who, Allies.LIST[who]["role"], at, func() -> void:
		if Allies.called(who):
			Sound.play("quest", -8.0)
			hud.toast("%s yarın geliyor  ·  %d et, %d buğday hazırla" % [who, Allies.MEAT, Allies.WHEAT]))


func _promise() -> void:
	Hero.flags["isle_asked"] = true
	Interactable.hud(self).toast("Gro'ya söz verdin: %d odun" % BEACON_WOOD)
	Hero.changed.emit()
	SaveGame.request()


func _sell_wood(amount: int) -> void:
	if Inventory.get_amount("wood") < amount or _mark("Gro", "wood") + amount > 20:
		return
	_set_mark("Gro", "wood", _mark("Gro", "wood") + amount)
	Inventory.add("wood", -amount)
	Inventory.add("gold", amount * _wood_price())
	Forge.earn(amount * _wood_price())
	Sound.play("coin", -6.0)


func _kark() -> Array:
	var rows: Array = []
	var gold: int = Inventory.get_amount("gold")
	for res: String in CATCH:
		var each: int = maxi(CATCH[res] - (1 if _friend() or Allies.sworn("Gro") else 0) + (1 if Allies.pact("Gro") == "sour" else 0), 1)
		var left := _stock() - _mark("Kark", res)
		var most := mini(left, gold / each)
		rows.append({"icon": res, "title": "%s satın al" % _name(res), "detail": "Tanesi %d altın. Bugün %d tane var" % [each, left],
			"buttons": [["1 al", most > 0, _take.bind(res, 1, each)], ["%d al" % most if most > 1 else "Hepsi", most > 1, _take.bind(res, most, each)]]})
	return ["Balık da yün de burada bol. Silfrvik'te iki katına satarlar.", rows]


func _take(res: String, amount: int, each: int) -> void:
	if _mark("Kark", res) + amount > _stock() or not _pay(amount * each):
		return
	_set_mark("Kark", res, _mark("Kark", res) + amount)
	Inventory.add(res, amount)


func _light() -> void:
	if Hero.has("isle_fire") or Inventory.get_amount("wood") < BEACON_WOOD:
		return
	Inventory.add("wood", -BEACON_WOOD)
	Hero.flags["isle_fire"] = true
	Fame.add_player_fame(10)
	Hero.write("Hrafney'in işaret ateşini ben yaktım. Artık sis kimseyi yutamaz.")
	Folk.deed("beacon")
	Sound.play("quest", -5.0)
	Interactable.hud(self).banner("İşaret ateşi yandı", "Köyünün kıyısından da görünür")
	_show_fire()
	Hero.changed.emit()
	SaveGame.request()


func _show_fire() -> void:
	var on := Hero.has("isle_fire")
	_fire.visible = on
	for p: Node in _fire.find_children("*", "CPUParticles3D", true, false):
		p.emitting = on
