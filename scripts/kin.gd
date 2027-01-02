class_name Kin
extends Node3D

## The hero's own people: whom they court and marry, the children who grow up
## in the house, and the one who takes their place when they are gone. All of
## it lives in Hero.flags["kin"], so it is saved with the hero.

const MUND := 40
const FEAST := 5
const DEAR := 6
const MOST := 3
const HEIR_AGE := 16
const CRADLE := Vector3(-0.95, 0, -4.2)
const COT := Vector2(1.55, -3.55)
## [hair, cloth, where they spend the day] of the two who come north in spring.
const STRANGERS := [
	{"woman": true, "type": "hearth", "title": "Kuzeyden gelen", "tunic": [0.42, 0.30, 0.16], "hair": [0.66, 0.46, 0.20], "day": [5.6, 9.4, 1.6], "like": "milk", "make": "wheat"},
	{"woman": false, "type": "craft", "title": "Oymacı", "tunic": [0.22, 0.28, 0.30], "hair": [0.34, 0.20, 0.10], "day": [-4.6, 12.0, 1.4], "like": "wood", "make": "wood"},
]

var _terrain: Node
var _tick := 1.0
var _busy := false
var _out: Node3D
var _spot := Vector3.ZERO
var _cradle: Node3D
var _cot: Node3D
var _cam: Camera3D


# --- What is kept ---------------------------------------------------------

static func st() -> Dictionary:
	if not Hero.flags.has("kin"):
		Hero.flags["kin"] = {"love": {}, "acts": {}, "spouse": "", "kids": [], "line": [], "gen": 1, "people": {}}
	return Hero.flags["kin"]


static func people() -> Dictionary:
	return st()["people"] if Hero.flags.has("kin") else {}


static func spouse() -> String:
	return st()["spouse"] if Hero.flags.has("kin") else ""


static func promised() -> String:
	return st().get("promised", "") if Hero.flags.has("kin") else ""


static func love(who: String) -> int:
	return int(st()["love"].get(who, 0))


static func type(who: String) -> String:
	return "sea" if who == "Freydis" else "stranger" if who == "Kenneth" else String(people().get(who, {}).get("type", ""))


static func is_kid(who: String) -> bool:
	return people().get(who, {}).has("kid")


## Living children of this hero, eldest first.
static func kids() -> Array:
	return [] if not Hero.flags.has("kin") else st()["kids"].filter(func(k: String) -> bool: return Folk.here(k))


static func heir() -> String:
	var all := kids()
	return "" if all.is_empty() else all[0]


static func suits(who: String) -> bool:
	return type(who) != "" and spouse() == "" and Folk.here(who) and absi(Folk.age(who) - Folk.hero_age()) <= 16 and (promised() == "" or promised() == who)


## The look of someone who was not in the village from the start.
static func look(who: String) -> Dictionary:
	var p: Dictionary = people()[who]
	var o := {"tunic": tone(p["tunic"]), "trim": Color(0.70, 0.60, 0.40), "hair": tone(p["hair"]), "beard": 0.0}
	if p["woman"]:
		o["long_hair"] = true
		o["woman"] = true
	elif not p.has("kid"):
		o["beard"] = 0.5
	return o


static func tone(c: Array) -> Color:
	return Color(c[0], c[1], c[2])


static func _raw(c: Color) -> Array:
	return [c.r, c.g, c.b]


static func _join(id: String, p: Dictionary) -> void:
	people()[id] = p
	Folk.join(id)


# --- In their window --------------------------------------------------------

static func rows(npc: Node) -> Array:
	var who := String(npc.name)
	var out: Array = []
	var me: Kin = npc.get_tree().get_first_node_in_group("kin")
	if me == null or Folk.is_ill(who):
		return out
	if is_kid(who) and who in kids():
		return me._kid_rows(who)
	if who == spouse():
		return me._home_rows(npc)
	if not suits(who):
		return out
	if promised() == who:
		var ready: bool = Inventory.get_amount("meat") >= FEAST and Inventory.get_amount("wheat") >= FEAST
		var time := GameClock.time_of_day
		out.append({"icon": "milk", "title": "Düğünü başlat", "detail": "%d et, %d buğday. Gündüz, ertesi günden sonra." % [FEAST, FEAST],
			"buttons": [["Başlat", ready and GameClock.day > int(st()["promised_day"]) and time > 0.27 and time < 0.8 and not GreatFeast_busy(me), me.wed]]})
		return out
	if Folk.bond(who) < 4.0:
		return out
	var acts: Array = st()["acts"].get(who, [])
	var fresh: bool = int(st().get("court_day", -1)) != GameClock.day
	var hour := GameClock.time_of_day
	if not "walk" in acts or ("fire" in acts and love(who) < DEAR):
		var day := hour > 0.27 and hour < 0.76
		out.append({"icon": "fish", "title": "Kıyıda yürümeye çağır", "detail": "Günde bir kez buluşursunuz" if fresh and day else "Yarın" if not fresh else "Gündüz",
			"buttons": [["Çağır", fresh and day, me.walk_with.bind(npc)]]})
	elif not "fire" in acts:
		var dusk := hour > 0.70 or hour < 0.2
		out.append({"icon": "wood", "title": "Akşam yanına otur", "detail": "Güneş alçalınca konuşulacak şeyler var" if fresh else "Yarın",
			"buttons": [["Otur", fresh and dusk, me._by_the_fire.bind(npc)]]})
	if "walk" in acts and not "gift" in acts:
		var g: Array = KinTales.KINDS[type(who)]["gift"]
		out.append({"icon": g[0], "title": KinTales.KINDS[type(who)]["why"], "detail": "%d %s" % [g[1], Interactable.hud(npc).NAMES[g[0]].to_lower()],
			"buttons": [["Ver", Inventory.get_amount(g[0]) >= g[1], me._court_gift.bind(npc)]]})
	if "walk" in acts and "fire" in acts:
		out.append({"icon": "gold", "title": "Evlenme teklif et", "detail": "Başlık parası %d altın" % MUND,
			"buttons": [["Sor", fresh and Inventory.get_amount("gold") >= MUND, me._propose.bind(npc)]]})
	return out


static func GreatFeast_busy(me: Node) -> bool:
	var r := me.get_node("../Rites")
	return r._busy or r._feasting or Uprising.raging


func _home_rows(npc: Node) -> Array:
	var who := String(npc.name)
	var fresh: bool = int(st().get("court_day", -1)) != GameClock.day
	var day := GameClock.time_of_day > 0.27 and GameClock.time_of_day < 0.76
	var out: Array = [{"icon": "fish", "title": "Kıyıda yürüyün", "detail": "Aranız: %s" % ("çok sıcak" if love(who) >= 12 else "sıcak" if love(who) >= 6 else "serin"), "buttons": [["Yürü", fresh and day, walk_with.bind(npc)]]}]
	if not Wounds.lines().is_empty():
		out.append({"icon": "wool", "title": "Yaranı ona göster", "detail": "Temiz bez, sabırlı eller", "buttons": [["Göster", true, _nurse.bind(npc)]]})
	if kids().size() < MOST and not st().has("due"):
		var own := _by_blood()
		out.append({"icon": "milk", "title": "Bir çocuğumuz olsun" if own else "Bir yetime kapımızı açalım", "detail": "Altı gün sonra" if own else "Üç gün sonra",
			"buttons": [["Konuş", true, _wish_child.bind(npc)]]})
	return out


static func _by_blood() -> bool:
	var who := spouse()
	var woman: bool = who == "Freydis" or bool(people().get(who, {}).get("woman", false))
	return woman != Hero.woman and maxi(Folk.age(who), Folk.hero_age()) < 50


func _wish_child(npc: Node) -> void:
	st()["due"] = GameClock.day + (6 if _by_blood() else 3)
	st()["own"] = _by_blood()
	npc.say_next = "Beşiği şimdiden düşün. Ocağa yakın olsun ama çok yakın değil." if _by_blood() else "Hrafney'de bu kış kimsesiz kalan bir bebek var. Haber salayım."
	Sound.play("bless", -10.0)
	SaveGame.request()


func _nurse(npc: Node) -> void:
	for i in 4:
		Wounds.tend()
	Hero.health = Hero.MAX_HEALTH
	npc.say_next = "Kıpırdama. Bir daha böyle gelirsen seni ben döverim."
	_hero().dress()
	Sound.play("bless", -10.0)


func _kid_rows(who: String) -> Array:
	var out: Array = []
	var p: Dictionary = people()[who]
	if Folk.age(who) >= 4 and Folk.age(who) < 40:
		var fresh: bool = int(p.get("lesson_day", -1)) != GameClock.day
		for key: String in KinTales.LESSONS:
			var l: Array = KinTales.LESSONS[key]
			out.append({"icon": l[0] if l[0] != "axe" else "wood", "title": l[1], "detail": "%s: %d" % [{"might": "Cesaret", "cunning": "Kurnazlık", "honor": "Onur"}[key], int(p["taught"].get(key, 0))] if fresh else "Bugünlük yeter",
				"buttons": [["Göster", fresh, _teach.bind(who, key)]]})
	if Folk.age(who) >= HEIR_AGE and Folk.hero_age() >= 35 and who == heir():
		out.append({"icon": "gold", "title": "Yerini ona bırak", "detail": "Hikâye onunla sürer. Geri dönüşü yok.", "buttons": [["Bırak", true, succeed.bind("yerini bıraktı")]]})
	return out


func _teach(who: String, key: String) -> void:
	var p: Dictionary = people()[who]
	p["lesson_day"] = GameClock.day
	p["taught"][key] = mini(int(p["taught"].get(key, 0)) + 1, 8)
	var npc: Node3D = get_node_or_null("../" + who)
	var l: Array = KinTales.LESSONS[key]
	Folk.deed("taught", who)
	Interactable.hud(self).close_panel()
	Interactable.hud(self).bark(_hero(), l[2], 3.0)
	if npc:
		for i in 3:
			if key == "might":
				npc.copy_blow("over", 1.0 + i * 1.5)
		await get_tree().create_timer(3.2).timeout
		if is_instance_valid(npc):
			Interactable.hud(self).bark(npc, l[3], 4.0)
	SaveGame.request()


static func words(who: String) -> Array:
	if who == spouse():
		return KinTales.HOME[type(who)]
	if who in kids():
		return KinTales.GROWN if Folk.age(who) >= HEIR_AGE else KinTales.KID
	return []


# --- Settling what was said -------------------------------------------------

static func tree(key: String) -> Dictionary:
	var name := key.trim_prefix("kin:")
	if name == "name":
		return _naming()
	var t: Dictionary = KinTales.COURT[name].duplicate(true)
	if name == "ask":
		var who: String = st()["dating"]
		var yes: bool = love(who) >= DEAR
		var say: Array = KinTales.YES[type(who)] if yes else KinTales.NO
		t["hear"]["t"] = say[0]
		t["hear"]["c"][0][0] = say[1]
	return t


static func settle(what: String) -> void:
	var s := st()
	var who: String = s.get("dating", "")
	var part := what.split(":")
	match part[0]:
		"love": s["love"][who] = love(who) + int(part[1])
		"answer":
			s["court_day"] = GameClock.day
			if love(who) >= DEAR:
				Inventory.add("gold", -MUND)
				s["promised"] = who
				s["promised_day"] = GameClock.day
				Folk.untold.append("%s ile sözlendin. Salonda düğün için %d et ve %d buğday gerek" % [Folk.label(who), FEAST, FEAST])
				Hero.write("%s evet dedi. Ellerim hâlâ titriyor." % Folk.label(who))
				Sound.play("quest", -6.0)
			else:
				s["love"][who] = love(who) + 1
		"vow":
			s["vow"] = part[1]
			if part[1] == "name":
				Fame.add_player_fame(15)
			elif part[1] == "free":
				Hero.honor += 3
		"name": s["picked"] = part[1]
		"back": Hero.flags["back_" + part[1]] = true
	Hero.changed.emit()


# --- Courting ----------------------------------------------------------------

func _ready() -> void:
	add_to_group("kin")
	_terrain = get_node("../Terrain")
	_cam = Camera3D.new()
	_cam.fov = 44.0
	add_child(_cam)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, _terrain.get_height(x, z), z)


func _mark(npc: Node, act: String) -> void:
	var who := String(npc.name)
	st()["dating"] = who
	st()["court_day"] = GameClock.day
	var acts: Array = st()["acts"].get(who, [])
	if not act in acts:
		acts.append(act)
	st()["acts"][who] = acts


## They come along to the water's edge.
func walk_with(npc: Node3D) -> void:
	st()["dating"] = String(npc.name)
	Interactable.hud(self).close_panel()
	_out = npc
	npc.visit(_hero(), 1.5)
	var x: float = KinTales.KINDS[type(String(npc.name))]["x"]
	_spot = _ground(x, _terrain.shore_z(x) - 2.2)
	Interactable.hud(self).bark(npc, ["Geliyorum.", "Peki. Ama rüzgâr üşütürse suç senin.", "Yürüyelim."].pick_random(), 3.0)
	Interactable.hud(self).toast("Kıyıya doğru yürü. %s yanında geliyor" % Folk.label(String(npc.name)))


static func goal() -> Array:
	return []


func _stroll() -> void:
	if not is_instance_valid(_out):
		_out = null
		return
	var hero := _hero()
	if _out.mate != hero or GameClock.time_of_day > 0.93 or not Folk.here(String(_out.name)):
		_out.leave()
		_out = null
		return
	var gap := _out.global_position.distance_to(hero.global_position)
	if _out.arrived and gap > 2.6:
		_out.arrived = false
	if hero.global_position.distance_to(_spot) < 3.4 and gap < 5.0:
		_by_the_water()


func _by_the_water() -> void:
	_busy = true
	var npc := _out
	_out = null
	var who := String(npc.name)
	var hero := _hero()
	hero.set_enabled(false)
	await Curtain.close(0.4)
	npc.leave()
	hero.place(_spot + Vector3(-0.42, 0.05, 0), PI)
	npc.position = Vector3(_spot.x + 0.42, _terrain.get_height(_spot.x + 0.42, _spot.z), _spot.z)
	npc.rotation.y = PI
	npc.watching = Vector2(_spot.x, _spot.z + 30.0)
	Interactable.hud(self).solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	_cam.look_at_from_position(_spot + Vector3(-1.5, 1.95, -2.9), _spot + Vector3(0.35, 1.25, 1.5))
	_cam.make_current()
	await Curtain.open(0.6)
	await get_tree().create_timer(1.6).timeout
	var acts: Array = st()["acts"].get(who, [])
	var again: bool = "walk" in acts
	_mark(npc, "walk")
	# The near side of the face for the talk, seen past the hero's shoulder.
	_cam.look_at_from_position(_spot + Vector3(-1.35, 1.72, 1.15), _spot + Vector3(0.30, 1.42, 0.0))
	npc.watching = Vector2(_spot.x - 2.0, _spot.z + 1.2)
	Interactable.hud(self).converse("kin:again" if again else "kin:%s:walk" % type(who), npc.npc_name, npc.npc_title, null, func() -> void: _walked(npc))


func _walked(npc: Node3D) -> void:
	_hero().set_enabled(false)
	await get_tree().create_timer(0.4).timeout
	_hero().camera.make_current()
	npc.watching = Vector2.INF
	Interactable.hud(self).solemn = false
	get_tree().call_group("touch_controls", "set_playing", UI.touch())
	_hero().set_enabled(true)
	_busy = false
	Interactable.hud(self).toast("%s ile aranız %s" % [Folk.label(String(npc.name)), "çok iyi" if love(String(npc.name)) >= DEAR else "ısınıyor"])
	SaveGame.save()


func _by_the_fire(npc: Node3D) -> void:
	Interactable.hud(self).close_panel()
	_mark(npc, "fire")
	Interactable.hud(self).converse("kin:%s:fire" % type(String(npc.name)), npc.npc_name, npc.npc_title, npc)


func _court_gift(npc: Node3D) -> void:
	var who := String(npc.name)
	var g: Array = KinTales.KINDS[type(who)]["gift"]
	if Inventory.get_amount(g[0]) < g[1]:
		return
	var day := int(st().get("court_day", -1))
	Inventory.add(g[0], -int(g[1]))
	_mark(npc, "gift")
	st()["court_day"] = day
	st()["love"][who] = love(who) + 3
	npc.say_next = "Bunu sadece dinleyen biri getirir. Demek dinliyordun."
	Folk.deed("gift", who)
	Sound.play("gain", -6.0)


func _propose(npc: Node3D) -> void:
	st()["dating"] = String(npc.name)
	Interactable.hud(self).close_panel()
	Interactable.hud(self).converse("kin:ask", npc.npc_name, npc.npc_title, npc)


# --- The wedding --------------------------------------------------------------

func _view(from: Vector3, at: Vector3) -> void:
	_cam.look_at_from_position(Rites.HALL + from, Rites.HALL + at)
	_cam.make_current()


func _say(who: String, text: String) -> void:
	text = Story.fill(text)
	var time := 2.0 + text.length() * 0.04
	Interactable.hud(self).caption(who, text, time)
	await get_tree().create_timer(time + 0.2).timeout


func wed() -> void:
	var who := promised()
	var npc: Node3D = get_node_or_null("../" + who)
	if _busy or npc == null:
		return
	_busy = true
	var rites := get_node("../Rites")
	rites._busy = true
	var hud := Interactable.hud(self)
	var hero := _hero()
	hud.close_panel()
	hero.set_enabled(false)
	await Curtain.close(1.0)
	Inventory.add("meat", -FEAST)
	Inventory.add("wheat", -FEAST)
	GameClock.set_process(false)
	GameClock.time_of_day = 0.78
	GameClock.time_changed.emit(0.78)
	rites._fill_hall()
	var mate: Actor = rites._party.get_node_or_null(who)
	if mate == null:
		mate = Actor.double(npc)
		mate.name = who
		rites._party.add_child(mate)
		rites._seats.append(mate)
	mate.position = Vector3(0.40, 0, -4.35)
	mate.rotation.y = PI * 0.5
	mate.clip = "Idle"
	for n: String in ["Sigrid", "Gunnar"]:
		if rites._party.has_node(n) and n != who:
			rites._party.get_node(n).clip = "Idle"
	var elder: Actor = rites._party.get_node_or_null("Halvard")
	if elder:
		elder.position = Vector3(0, 0.24, -5.75)
		elder.rotation.y = PI
		elder.clip = "Idle_Talking"
	hero.place(Rites.HALL + Vector3(-0.40, 0.05, -4.35), -PI * 0.5)
	hero.face(Rites.HALL + Vector3(2, 0, -4.35))
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	Sound.set_mood(self, "rite")
	_view(Vector3(0.0, 1.85, -1.1), Vector3(0, 1.25, -5.0))
	await Curtain.tell(["Sigrid sabahtan kazanı kaynattı. Ragnhild kapıya yeşil dal astı.", "Karanlık çökünce bütün köy salondaydı. %s da." % npc.npc_name])
	await Curtain.open(1.2)
	await _say("Halvard", "Bu salonda çok yemin duydum. Çoğu kılıç içindi. Bu akşamki ocak için.")
	hero.rig.offer = -1
	mate.rig.offer = 1
	await get_tree().create_timer(0.3).timeout
	var band := _band(hero, mate)
	_view(Vector3(-1.15, 1.45, -2.9), Vector3(0.1, 1.12, -4.4))
	Sound.play("bless", -8.0)
	await _say("Auður", "Bu ipi Freyja görür. Düğümü siz çözersiniz ya da kimse çözemez.")
	_view(Vector3(-0.85, 1.62, -3.25), Vector3(0.38, 1.44, -4.35))
	hud.converse("kin:vow", "Halvard", "Düğünü yöneten", null, func() -> void: _wedded(npc, mate, band))


func _wedded(npc: Node3D, mate: Actor, band: Node3D) -> void:
	var who := String(npc.name)
	var hud := Interactable.hud(self)
	var hero := _hero()
	hero.set_enabled(false)
	get_tree().call_group("touch_controls", "set_playing", false)
	await _say(npc.npc_name, {"sea": "Rüzgâr nereye eserse essin, aynı gemideyiz.", "stranger": "İki dilde de aynı söz: evet.", "hearth": "Söz. Yemeğe geç kalma yeter.", "craft": "...Söz."}[type(who)])
	band.queue_free()
	hero.rig.offer = 0
	mate.rig.offer = 0
	var rites := get_node("../Rites")
	_view(Vector3(1.35, 1.95, -1.35), Vector3(-0.15, 0.95, -4.7))
	if rites._party.has_node("Halvard"):
		rites._party.get_node("Halvard").position = Vector3(-1.5, 0.24, -6.0)
	Sound.play("cheer", -3.0)
	# Out on the floor: the two of them first, then whoever can still stand.
	hero.set_physics_process(false)
	hero.rig.play("Dance")
	mate.clip = "Dance"
	for n: String in ["Sigrid", "Gunnar", "Freydis", "Bjorn"]:
		if n != who and rites._party.has_node(n) and n in ["Sigrid", "Gunnar"]:
			rites._party.get_node(n).clip = "Dance"
	hud.banner("%s ve %s" % [Hero.hero_name, npc.npc_name], KinTales.VOWS[st()["vow"]])
	await get_tree().create_timer(6.5).timeout
	await Curtain.close(1.4)
	hero.set_physics_process(true)
	rites._clear_party()
	rites._busy = false
	Sound.set_mood(self, "")
	var s := st()
	s["spouse"] = who
	s.erase("promised")
	s["wed_day"] = GameClock.day
	settle_in()
	for w: String in Folk.everyone():
		if w != "Steinar" and w != who:
			Folk._remember(w, "feast", 3, "", "")
	Folk.deed("wedded", who)
	Fame.add_player_fame(10)
	Hero.write("%s ile evlendim. Bütün köy salondaydı." % npc.npc_name)
	GameClock.day += 1
	GameClock.time_of_day = 0.30
	GameClock.set_process(true)
	Folk.catch_up()
	Hero.food = 100.0
	Hero.health = Hero.MAX_HEALTH
	hero.place(Life.HOME * Vector3(-1.2, 0.1, -1.6), PI + 2.1)
	npc.global_position = Life.HOME * Vector3(0.9, 0, 1.9)
	hero.camera.make_current()
	hud.solemn = false
	get_tree().call_group("touch_controls", "set_playing", UI.touch())
	await Curtain.tell(["Sabah evde iki kişilik ses vardı."])
	hero.set_enabled(true)
	_busy = false
	SaveGame.save()
	await Curtain.open(1.4)
	hud.banner("Evin", "%s artık burada yaşıyor" % npc.npc_name)


## A red band from wrist to wrist.
func _band(hero: Node3D, mate: Actor) -> Node3D:
	var a: Vector3 = hero.rig.hand_at("hand_r")
	var b: Vector3 = mate.rig.hand_at("hand_l")
	var kit := MeshKit.new()
	var cloth := Mats.textured("cloth", Color(0.62, 0.12, 0.09))
	var line: Array = []
	var wide: Array = []
	for i in 9:
		var t := i / 8.0
		line.append(a.lerp(b, t) + Vector3.DOWN * 0.10 * sin(t * PI))
		wide.append(0.016)
	kit.tube(cloth, line, wide, 6)
	for end: Vector3 in [a, b]:
		kit.tube(cloth, [end + Vector3(0, 0.03, 0), end + Vector3(0, 0.055, 0), end + Vector3(0, 0.085, 0)], [0.045, 0.048, 0.043], 10)
		kit.tube(cloth, [end, end + Vector3(0.01, -0.16, 0.02), end + Vector3(0.0, -0.28, 0.03)], [0.014, 0.013, 0.011], 5)
	var n := Mats.instance(kit.commit())
	add_child(n)
	n.global_position = Vector3.ZERO
	return n


# --- The house fills -----------------------------------------------------------

## Who sleeps where in the hero's house.
static func settle_in() -> void:
	for who: String in Homes.BEDS.keys():
		if Homes.BEDS[who][0] == "Hero":
			Homes.BEDS.erase(who)
	if spouse() != "":
		Homes.BEDS[spouse()] = ["Hero", Vector2(-2.80, -2.75), -0.66]
	for k: String in kids():
		if Folk.age(k) >= 2 and Folk.age(k) < 18:
			# The youngest who has left the cradle has the cot.
			for other: String in kids():
				Homes.BEDS.erase(other)
			Homes.BEDS[k] = ["Hero", COT, -0.75]


## A bed shared is a bed divided.
static func side() -> float:
	return 0.34 if spouse() != "" and Folk.here(spouse()) else 0.0


func _process(delta: float) -> void:
	if _out:
		_stroll()
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	if not SaveGame.active or _busy or Curtain.is_closed() or Interactable.hud(self).talking() or Uprising.raging:
		return
	_arrivals()
	_sync()
	var hero := _hero()
	if hero.enabled and not Sound.battle:
		if int(st().get("due", 99999)) <= GameClock.day:
			_born()
		elif st().has("fading") and GameClock.day >= int(st()["fading"]) + 2:
			succeed("yaşlılık")


## Two unmarried people come looking for a new start, once in each lifetime.
func _arrivals() -> void:
	var s := st()
	var gen := int(s["gen"])
	if int(s.get("came", 0)) >= gen or spouse() != "" or GameClock.day < int(s.get("since", 2)) + 2 or GameClock.is_winter():
		return
	s["came"] = gen
	for i in 2:
		var d: Dictionary = STRANGERS[i].duplicate(true)
		var id: String = ["Solveig", "Eivind"][i]
		var called := id
		if gen > 1:
			called = KinTales.LATER[(gen - 2) % KinTales.LATER.size()][i]
			id = "%s%d" % [called, gen]
			d["hair"] = [[0.20, 0.12, 0.07], [0.62, 0.32, 0.12], [0.72, 0.56, 0.30]][(gen + i) % 3]
			d["tunic"] = [[0.20, 0.30, 0.22], [0.40, 0.16, 0.14], [0.26, 0.24, 0.34]][(gen + i) % 3]
		d["n"] = called
		d["age"] = clampi(Folk.hero_age() + i * 2 + 1, 18, 40) - Folk.years_passed()
		_join(id, d)
	Folk._tell("Kuzeyden iki kardeş geldi: %s ile %s. Köyde kalacaklar" % [Folk.label(people().keys()[-2]), Folk.label(people().keys()[-1])])


func _sync() -> void:
	for who: String in people():
		var n: Node = get_node_or_null("../" + who)
		var there: bool = Folk.here(who) and not (is_kid(who) and Folk.age(who) < 2) and not people()[who].has("gone")
		if there and n == null:
			_walk_in(who)
		elif not there and n and not n.is_queued_for_deletion():
			n.queue_free()
	_furnish()


func _walk_in(who: String) -> void:
	var p: Dictionary = people()[who]
	var n: Node3D = load("res://scenes/npc.tscn").instantiate()
	n.name = who
	n.terrain_path = NodePath("../Terrain")
	n.npc_name = p["n"]
	n.npc_title = p["title"]
	n.day_zone = Vector3(p["day"][0], p["day"][1], p["day"][2])
	n.night_zone = Vector3(3.6, 4.4, 1.0)
	n.build = Vector3(0.88, 0.94, 0.90) if p["woman"] else Vector3(0.98, 0.99, 0.98)
	n.outfit = look(who)
	n.walk_speed = 2.0 if p.has("kid") and Folk.age(who) < 14 else 1.25
	n.dialogue_lines = Array(KinTales.KID if p.has("kid") else KinTales.HOME[p["type"]].slice(1) if p["type"] != "hearth" else ["Kuzeyde kar kapıdan girerdi. Burada kapı var, ne güzel.", "Bu köyün bir aşçıya ihtiyacı var. Kimseye söyleme, ben ararım."], TYPE_STRING, "", null)
	get_parent().add_child(n)
	if p.has("kid"):
		n.global_position = Life.HOME * Vector3(0.6, 0, 6.8)


## The cradle while someone lies in it, the cot while someone fits it.
func _furnish() -> void:
	var baby := ""
	var small := false
	for k: String in kids():
		if Folk.age(k) < 2:
			baby = k
		elif Folk.age(k) < 18:
			small = true
	if (baby != "") != (_cradle != null):
		if _cradle:
			_cradle.queue_free()
			_cradle = null
		else:
			_cradle = _make_cradle(baby)
	if small != (_cot != null):
		if _cot:
			_cot.queue_free()
			_cot = null
		else:
			_cot = _make_cot()
	if not get_tree().has_group("home_Hero"):
		get_node("../Life").house.add_to_group("home_Hero")
	settle_in()


func _make_cradle(_who: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_transform = Life.HOME * Transform3D(Basis(Vector3.UP, 0.2), CRADLE)
	var rock := Node3D.new()
	rock.name = "Rock"
	root.add_child(rock)
	var kit := MeshKit.new()
	var wood := Interior.plank(Color(1.15, 0.95, 0.72))
	var linen := Mats.textured("cloth", Color(0.92, 0.88, 0.78))
	for z: float in [-0.42, 0.42]:
		kit.box(wood, Transform3D(Basis(), Vector3(0, 0.44, z)), Vector3(0.52, 0.46, 0.05), 0)
		kit.tube(wood, [Vector3(-0.36, 0.14, z), Vector3(-0.18, 0.05, z), Vector3(0.18, 0.05, z), Vector3(0.36, 0.14, z)], [0.03, 0.035, 0.035, 0.03], 6)
	kit.box(wood, Transform3D(Basis(), Vector3(0, 0.26, 0)), Vector3(0.48, 0.04, 0.84), 2)
	for s: float in [-1.0, 1.0]:
		kit.box(wood, Transform3D(Basis(Vector3.BACK, -s * 0.12), Vector3(s * 0.27, 0.42, 0)), Vector3(0.04, 0.32, 0.84), 2)
	kit.box(Mats.textured("fur", Color(0.66, 0.56, 0.44)), Transform3D(Basis(), Vector3(0, 0.34, 0.06)), Vector3(0.42, 0.14, 0.72), 2)
	# Wrapped tight, as they were: a small round head out of a white bundle.
	kit.tube(linen, [Vector3(0, 0.45, 0.30), Vector3(0, 0.46, 0.27), Vector3(0, 0.48, 0.10), Vector3(0, 0.49, -0.08), Vector3(0, 0.49, -0.13)], [0.02, 0.055, 0.085, 0.095, 0.07], 12)
	for i in 4:
		kit.tube(Mats.textured("cloth", Color(0.62, 0.18, 0.12)), [Vector3(0, 0.475, 0.20 - i * 0.085), Vector3(0, 0.477, 0.185 - i * 0.085)], [0.083 + i * 0.006, 0.084 + i * 0.006], 12)
	var skin := Mats.flat(Color(0.86, 0.60, 0.48), 0.75)
	kit.tube(skin, [Vector3(0, 0.50, -0.11), Vector3(0, 0.505, -0.13), Vector3(0, 0.51, -0.17), Vector3(0, 0.51, -0.21), Vector3(0, 0.51, -0.25), Vector3(0, 0.51, -0.27)], [0.03, 0.058, 0.073, 0.072, 0.045, 0.01], 14)
	kit.tube(linen, [Vector3(0, 0.50, -0.19), Vector3(0, 0.508, -0.23), Vector3(0, 0.51, -0.27), Vector3(0, 0.51, -0.285)], [0.078, 0.074, 0.046, 0.01], 14)
	var face := Mats.flat(Color(0.30, 0.16, 0.12), 0.9)
	for s: float in [-1.0, 1.0]:
		kit.box(face, Transform3D(Basis(Vector3.BACK, s * -0.2), Vector3(s * 0.026, 0.579, -0.172)), Vector3(0.018, 0.003, 0.004), 0)
	kit.tube(skin, [Vector3(0, 0.578, -0.155), Vector3(0, 0.588, -0.153), Vector3(0, 0.592, -0.152)], [0.011, 0.008, 0.002], 7)
	kit.box(Mats.flat(Color(0.70, 0.34, 0.30), 0.8), Transform3D(Basis(), Vector3(0, 0.577, -0.135)), Vector3(0.018, 0.003, 0.005), 0)
	rock.add_child(Mats.instance(kit.commit()))
	var p := InteractPoint.create("Beşiği salla", 1.0, _rock_it.bind(rock))
	root.add_child(p)
	p.position = Vector3(0.5, 0, 0.6)
	return root


func _rock_it(rock: Node3D) -> void:
	Interactable.hud(self).bark(_hero(), ["Şşş. Dışarıda rüzgâr var, içeride biz.", "Gözleri kiminki acaba?", "Parmağımı bırakmıyor."].pick_random(), 4.0)
	var t := rock.create_tween().set_trans(Tween.TRANS_SINE)
	for i in 6:
		t.tween_property(rock, "rotation:z", 0.13 if i % 2 == 0 else -0.13, 0.7)
	t.tween_property(rock, "rotation:z", 0.0, 0.5)
	Sound.say("Sigrid", "greet", rock.global_position, -14.0)


func _make_cot() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_transform = Life.HOME * Transform3D(Basis(), Vector3(COT.x, 0, -3.72))
	var kit := MeshKit.new()
	var dark := Interior.plank(Color(0.62, 0.52, 0.45))
	kit.box(dark, Transform3D(Basis(), Vector3(0, 0.28, 0)), Vector3(0.95, 0.5, 1.8))
	kit.box(Mats.textured("thatch", Color(1.1, 1.0, 0.8)), Transform3D(Basis(), Vector3(0, 0.56, 0)), Vector3(0.84, 0.12, 1.7))
	kit.box(Mats.textured("fur", Color(0.60, 0.46, 0.34)), Transform3D(Basis(), Vector3(0, 0.65, 0.2)), Vector3(0.92, 0.10, 1.2))
	kit.box(Mats.textured("cloth", Color(0.85, 0.78, 0.64)), Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 0.68, -0.62)), Vector3(0.6, 0.14, 0.36))
	kit.box(dark, Transform3D(Basis(), Vector3(0, 0.6, -0.88)), Vector3(0.95, 0.8, 0.07))
	root.add_child(Mats.instance(kit.commit()))
	Structures._solid(root, Vector3(0.95, 1.2, 1.8), Vector3(0, 0.3, 0))
	return root


# --- Birth ------------------------------------------------------------------------

static func _names(girl: bool) -> Array:
	# The first father's name comes first, once.
	return KinTales.GIRLS if girl else [Hero.father] + KinTales.BOYS.filter(func(n: String) -> bool: return n != Hero.father)


static func _naming() -> Dictionary:
	var girl: bool = st()["girl"]
	var taken: Array = people().values().map(func(p: Dictionary) -> String: return p["n"])
	var names: Array = _names(girl).filter(func(n: String) -> bool: return not n in taken).slice(0, 3)
	var own: bool = st().get("own", true)
	return {"start": {"t": ("%s ağlıyor, sonra susuyor, sonra sana bakıyor. Bir %s. Adı ne olsun?" if own else "Hrafney'den gelen kayıkta bir sepet. İçindeki %s: bir %s. Ona yeni bir ad lazım.") % (["Bebek", "kız" if girl else "oğlan"] if own else ["bebek gülüyor", "kız" if girl else "oğlan"]),
		"c": names.map(func(n: String) -> Array: return [n + (", babam gibi." if n == Hero.father else "."), "", {"kin": "name:" + n}])}}


func _born() -> void:
	_busy = true
	var hero := _hero()
	hero.set_enabled(false)
	await Curtain.close(1.0)
	st()["girl"] = randf() < 0.5
	_cradle = _make_cradle("") if _cradle == null else _cradle
	hero.place(Life.HOME * (CRADLE + Vector3(0.95, 0.1, 0.75)), 0.0)
	hero.face(Life.HOME * CRADLE)
	var eye: Vector3 = Life.HOME * (CRADLE + Vector3(0.75, 1.35, 0.95))
	_cam.look_at_from_position(eye, Life.HOME * (CRADLE + Vector3(0.05, 0.45, -0.05)))
	_cam.make_current()
	hero.visible = false
	var mate := spouse()
	await Curtain.tell((["Gece boyunca Auður kimseyi içeri almadı.", "Şafakta kapı açıldı."] if st().get("own", true) else ["Kayık sisin içinden çıktı. Gro'nun kucağında bir sepet vardı."]))
	await Curtain.open(1.0)
	Interactable.hud(self).converse("kin:name", Folk.label(mate) if mate != "" else "Auður", "Yeni doğan", null, func() -> void:
		add_child_named(st()["picked"], st()["girl"])
		hero.visible = true
		hero.camera.make_current()
		hero.set_enabled(true)
		_busy = false
		Sound.play("quest", -6.0)
		Interactable.hud(self).banner(st()["picked"], "%s %s" % [Hero.hero_name, "kızı" if st()["girl"] else "oğlu"])
		SaveGame.save())


static func add_child_named(called: String, girl: bool) -> void:
	var s := st()
	s["count"] = int(s.get("count", 0)) + 1
	var id := "Child%d" % int(s["count"])
	var other := Hero.HAIR[Hero.hair] as Color
	if s["spouse"] != "" and people().has(s["spouse"]):
		other = tone(people()[s["spouse"]]["hair"])
	elif s["spouse"] == "Freydis":
		other = Color(0.62, 0.40, 0.18)
	var hair: Color = Hero.HAIR[Hero.hair].lerp(other, randf())
	s["kids"].append(id)
	_join(id, {"n": called, "age": -Folk.years_passed(), "woman": girl, "kid": true, "type": "", "title": "Kızın" if girl else "Oğlun", "like": "milk", "make": "egg", "small": true,
		"tunic": [[0.44, 0.24, 0.20], [0.24, 0.34, 0.30], [0.50, 0.38, 0.16]][int(s["count"]) % 3], "hair": _raw(hair), "day": [-6.5, 6.5, 2.4], "taught": {}})
	s.erase("due")
	Hero.write("Bir %s oldu. Adını %s koyduk." % ["kızım" if girl else "oğlum", called])


## Word each morning from the one who shares the house.
static func morning() -> String:
	var who := spouse()
	if who == "" or not Folk.here(who):
		return ""
	if st().get("vow", "") == "hearth" or love(who) >= 12:
		Hero.food = maxf(Hero.food, 85.0)
		return "%s sıcak çorba bırakmış" % Folk.label(who)
	return ""


# --- Years, and the end of them ---------------------------------------------------

## Spring by spring. True when this one is the last.
static func spring() -> void:
	var s := st()
	var years := Folk.hero_age()
	if years >= 60 and not s.has("fading") and randf() < 0.12 + (years - 60) * 0.07:
		s["fading"] = GameClock.day
		Folk._tell("Bu bahar kemiklerine ağır geldi. Vedalaşma vakti yakın", true)


## While years are let go by in one breath.
static func quiet_year() -> void:
	if spouse() != "" and kids().size() < MOST and _by_blood() and randf() < 0.45:
		var girl := randf() < 0.5
		var taken: Array = people().values().map(func(p: Dictionary) -> String: return p["n"])
		var names: Array = _names(girl).filter(func(n: String) -> bool: return not n in taken)
		if not names.is_empty():
			add_child_named(names[0], girl)
			Folk.untold.append("Evde yeni bir ses: %s" % names[0])
	for k: String in kids():
		if Folk.age(k) >= 4 and Folk.age(k) < 20:
			var t: Dictionary = people()[k]["taught"]
			var key: String = ["might", "cunning", "honor"].pick_random()
			t[key] = mini(int(t.get(key, 0)) + 1, 8)


static func lost(who: String) -> void:
	if who == spouse():
		st()["spouse"] = ""
		st()["since"] = GameClock.day
		Hero.write("%s gitti. Ev yine büyüdü, yine sessiz." % Folk.label(who))


## One life ends and another takes up the axe: the old one is given to the sea
## as their own father was, and the eldest child shoots the arrow.
func succeed(cause: String) -> void:
	if _busy and not Curtain.is_closed():
		return
	_busy = true
	SaveGame.save()
	var hud := Interactable.hud(self)
	hud.close_panel()
	var hero := _hero()
	hero.set_enabled(false)
	if not Curtain.is_closed():
		await Curtain.close(1.6)
	var s := st()
	var old := {"name": Hero.hero_name, "full": Hero.full_name(), "age": Folk.hero_age(), "year": GameClock.year(), "title": Fame.get_title(), "raids": Hero.raids - int(s.get("raids_before", 0)), "spouse": Folk.label(spouse()) if spouse() != "" else "", "kids": s["kids"].size(), "cause": cause}
	var dead_look := Hero.outfit()
	var was_woman := Hero.woman
	var eldest := heir()
	# A child is waited for until they can carry it.
	var wait := 0 if eldest == "" else maxi(0, HEIR_AGE - Folk.age(eldest))
	s["line"].append(old)
	var taught := {}
	if eldest != "":
		var p: Dictionary = people()[eldest]
		taught = p["taught"]
		Hero.hero_name = p["n"]
		Hero.woman = p["woman"]
		Hero.hair = _nearest(tone(p["hair"]))
		p["gone"] = true
	else:
		# Blood finds its way: a brother's child comes north.
		Hero.hero_name = "Sigurd"
		Hero.woman = false
	Hero.father = old["name"]
	Hero.cut = 2 if Hero.woman else 1
	Hero.flags["born"] = (Folk.age(eldest) + wait if eldest != "" else 18) - Folk.years_passed() - wait
	Hero.nick = ""
	Hero.tattoo = ""
	Hero.honor = Hero.honor / 2 + int(taught.get("honor", 0))
	Hero.cunning = int(taught.get("cunning", 1))
	Hero.might = int(taught.get("might", 1))
	for f: String in ["wounds", "scars", "scar_day", "fever_day", "marked_day", "tattoo_refused"]:
		Hero.flags.erase(f)
	# Half of what the hands knew is handed down; the road is one's own.
	var hands: Dictionary = Hero.flags.get("craft", {})
	for c: String in hands:
		hands[c] = int(hands[c]) / 2
	for f: String in ["calling", "today", "meal"]:
		Hero.flags.erase(f)
	Fame.player_fame = int(Fame.player_fame * 0.6)
	s["raids_before"] = Hero.raids
	s["elder"] = spouse()
	s["gen"] = int(s["gen"]) + 1
	s["spouse"] = ""
	s["kids"] = []
	s["love"] = {}
	s["acts"] = {}
	s["since"] = GameClock.day + wait * GameClock.YEAR_DAYS
	for k: String in ["fading", "due", "promised", "vow", "dating"]:
		s.erase(k)
	settle_in()
	for who: String in Folk.memory:
		for m: Array in Folk.memory[who]:
			m[2] = int(m[2] / 2.0)
	Hero.health = Hero.MAX_HEALTH
	Hero.food = 80.0
	hero.dress()
	# The name and the face in the corner.
	hud._on_loaded()
	var parent := "Annen" if was_woman else "Baban"
	await get_node("../Funeral").run({"look": dead_look, "scale": Vector3(0.88, 0.95, 0.9) if was_woman else Vector3.ONE, "title": "Annenin cenazesi" if was_woman else "Babanın cenazesi",
		"lines": [("%s {father} gecenin içinde sessizce gitti. Eli baltasının sapındaydı." if cause == "yaşlılık" else "%s {father} baltayı sana uzattı ve o bahar uyanmadı.") % parent, "Bu akşam bütün köy kıyıda. Yay senin elinde."],
		"saga": "%s {father}'ı denize verdik. Oku ben attım. Artık sıra bende." % ("Annem" if was_woman else "Babam")})
	hero.set_enabled(false)
	if wait > 0:
		await Curtain.tell(["Küçüktün. Köy sana baktı. %d kış geçti." % wait])
		get_node("../Life").let_go(wait, true)
	hero.place(Life.HOME * Vector3(-1.5, 0.1, -1.6), PI + 2.1)
	await Curtain.tell(["Sabah oldu. Duvarda artık iki kalkan var.", "Bu köyde seni {father}'ın kanı diye tanıyorlar: {name}.", "Bugün kendi adını kazanmaya başlıyorsun."])
	Hero.write("%s öldü, %d yaşındaydı. Ben %s. Hikâye bende." % [old["full"], old["age"], Hero.hero_name])
	_busy = false
	hero.set_enabled(true)
	SaveGame.save()
	await Curtain.open(1.6)
	hud.banner(Hero.full_name(), "%d. kuşak" % int(s["gen"]))


static func _nearest(c: Color) -> int:
	var best := 0
	var gap := INF
	for i in 4:
		var h: Color = Hero.HAIR[i]
		var d := Vector3(h.r - c.r, h.g - c.g, h.b - c.b).length()
		if d < gap:
			gap = d
			best = i
	return best


## For the book.
static func lines() -> Array[String]:
	var out: Array[String] = []
	if not Hero.flags.has("kin"):
		return out
	for l: Dictionary in st()["line"]:
		out.append("%s: %s, %d akın, %d çocuk. %d yaşında öldü." % [l["full"], l["title"], int(l["raids"]), int(l["kids"]), int(l["age"])])
	if spouse() != "":
		out.append("Eşin: %s" % Folk.label(spouse()))
	elif promised() != "":
		out.append("Sözlün: %s" % Folk.label(promised()))
	for k: String in kids():
		var t: Dictionary = people()[k]["taught"]
		out.append("%s, %d yaşında%s" % [Folk.label(k), Folk.age(k), "" if t.is_empty() else ". Ona öğrettiğin: cesaret %d, kurnazlık %d, onur %d" % [int(t.get("might", 0)), int(t.get("cunning", 0)), int(t.get("honor", 0))]])
	return out


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if promised() != "":
		out.append("Düğün: %s ile konuş (%d et, %d buğday)" % [Folk.label(promised()), FEAST, FEAST])
	if Hero.flags.has("kin") and st().has("due"):
		out.append("Evde bir beklenen var  ·  %d gün" % maxi(int(st()["due"]) - GameClock.day, 0))
	if Hero.flags.has("kin") and st().has("fading"):
		out.append("Son günlerin. Vedalaş")
	return out
