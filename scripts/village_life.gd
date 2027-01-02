extends Node3D

## Brings the changing village to life in the world: the newer villagers,
## the shared store, graves, and word of what happened.

## day and night zones as (x, z, radius).
const NEW := {
	"Torstein": {"title": "Yaşlı balıkçı", "day": Vector3(-1.8, 17.5, 1.3), "night": Vector3(-5.4, -2.6, 0.6), "build": Vector3(0.95, 0.96, 0.95), "speed": 0.9,
		"outfit": {"cast": "torstein", "tunic": Color(0.25, 0.30, 0.33), "trim": Color(0.5, 0.47, 0.4), "hair": Color(0.74, 0.73, 0.70), "beard": 1.6, "braid": true, "hood": true},
		"lines": ["Deniz kimseye ait değil. Biz ona aitiz.", "Kış uzarsa gökyüzüne değil ambara bak."]},
	"Ragnhild": {"title": "Dokumacı", "day": Vector3(-7.6, -11.6, 1.0), "night": Vector3(-7.7, -12.7, 0.5), "build": Vector3(0.87, 0.94, 0.89), "speed": 1.2,
		"outfit": {"cast": "ragnhild", "tunic": Color(0.40, 0.20, 0.26), "trim": Color(0.78, 0.70, 0.55), "hair": Color(0.34, 0.20, 0.11), "beard": 0.0, "long_hair": true, "apron": true},
		"lines": ["İplik ince ama kopmaz. İnsan da öyle.", "Ulf'u gördün mü? Az önce buradaydı."]},
	"Ulf": {"title": "Ragnhild'in oğlu", "day": Vector3(-2.5, 6.5, 3.6), "night": Vector3(-7.7, -12.7, 0.5), "build": Vector3.ONE, "speed": 2.3,
		"outfit": {"tunic": Color(0.50, 0.38, 0.16), "trim": Color(0.3, 0.2, 0.1), "hair": Color(0.60, 0.40, 0.18), "beard": 0.0},
		"lines": ["Bil bakalım arkamda ne saklıyorum!", "Sence ben kaç kışta reis olurum?"]},
	"Tove": {"title": "Torstein'in torunu", "day": Vector3(-1.0, 13.5, 2.4), "night": Vector3(-6.0, -1.5, 0.5), "build": Vector3(0.95, 0.96, 0.95), "speed": 2.1,
		"outfit": {"tunic": Color(0.44, 0.24, 0.20), "trim": Color(0.74, 0.62, 0.40), "hair": Color(0.72, 0.50, 0.24), "beard": 0.0, "long_hair": true},
		"lines": ["Dedem balıklarla konuşuyor. Ben cevaplarını duyuyorum.", "Kızlar da reis olur. Sordum, kimse hayır diyemedi."]},
	"Leif": {"title": "Sigrid ile Gunnar'ın oğlu", "day": Vector3(14.5, 7.0, 2.0), "night": Vector3(18.0, -2.2, 0.5), "build": Vector3(1.0, 1.0, 1.0), "speed": 2.0,
		"outfit": {"tunic": Color(0.22, 0.30, 0.24), "trim": Color(0.45, 0.34, 0.20), "hair": Color(0.30, 0.18, 0.10), "beard": 0.0},
		"lines": ["Babam iz sürmeyi öğretiyor. Dün kendi izimi takip ettim.", "Ulf'tan bir yaş büyüğüm. Bir yaş çoktur."]},
	"Gunnar": {"title": "Avcı", "day": Vector3(20.0, -16.5, 2.2), "night": Vector3(17.1, 1.0, 0.5), "build": Vector3(1.0, 1.02, 1.0), "speed": 1.4,
		"outfit": {"cast": "gunnar", "tunic": Color(0.20, 0.25, 0.15), "trim": Color(0.35, 0.28, 0.18), "hair": Color(0.28, 0.16, 0.08), "beard": 0.9, "braid": true, "armor": 1, "fur": true, "cape": Color(0.24, 0.19, 0.13)},
		"lines": ["Karda herkesin izi kalır. İyinin de kötünün de.", "Kurt aç değilse selam verir, geçer."]},
	"Sigrid": {"title": "Çiftçi ve biracı", "day": Vector3(21.5, 7.2, 1.5), "night": Vector3(17.1, 2.3, 0.5), "build": Vector3(0.90, 0.95, 0.92), "speed": 1.2,
		"outfit": {"cast": "sigrid", "tunic": Color(0.56, 0.45, 0.22), "trim": Color(0.30, 0.18, 0.10), "hair": Color(0.76, 0.58, 0.30), "beard": 0.0, "long_hair": true, "apron": true},
		"lines": ["Tohum sabırlıdır. Ben değilim.", "Ambarın kapısı açık. Koyan da alan da köy."]},
	"Toke": {"title": "Kayık ustası", "day": Vector3(6.2, 20.6, 1.1), "night": Vector3(2.9, 15.4, 0.6), "build": Vector3(1.03, 1.0, 1.03), "speed": 1.3,
		"outfit": {"tunic": Color(0.24, 0.33, 0.24), "trim": Color(0.62, 0.50, 0.28), "hair": Color(0.66, 0.34, 0.12), "beard": 0.7, "apron": true},
		"lines": ["Evin köşeleri gıcırdamıyor. İyi iş.", "Tahta konuşur. Çatlamadan önce uyarır seni."]},
	"Dalla": {"title": "Kümesçi", "day": Vector3(3.2, 11.6, 0.9), "night": Vector3(3.0, 12.6, 0.5), "build": Vector3(0.88, 0.94, 0.90), "speed": 1.3,
		"outfit": {"tunic": Color(0.30, 0.38, 0.46), "trim": Color(0.82, 0.74, 0.55), "hair": Color(0.20, 0.12, 0.08), "beard": 0.0, "long_hair": true, "apron": true},
		"lines": ["Horoz güneşi kendisi doğurduğunu sanıyor. Bozma keyfini.", "Yuvada iki yumurta bırakırsan sabaha civciv bulabilirsin."]},
}
const STORE := Vector2(8.2, -14.2)
const GRAVES := Vector2(33.5, -16.5)

var _terrain: Node
var _tick := 1.0
var _quiet := 0.0
var _graves := 0


func _ready() -> void:
	add_to_group("village_life")
	_terrain = get_node("../Terrain")
	_build_store()


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


## A small log store raised on stone feet, out of reach of mice and snow.
func _build_store() -> void:
	var root := Node3D.new()
	root.position = _ground(STORE)
	root.rotation.y = 0.35
	add_child(root)
	var kit := MeshKit.new()
	var dark := Norse.timber()
	var warm := Norse.timber(true)
	var stone := Mats.textured("rock", Color(0.8, 0.78, 0.74), 0.8, true)
	# Mushroom stones: no mouse climbs past the cap.
	for x: float in [-1.25, 1.25]:
		for z: float in [-1.25, 1.25]:
			kit.tube(stone, [Vector3(x, -0.4, z), Vector3(x, 0.34, z), Vector3(x, 0.36, z), Vector3(x, 0.44, z), Vector3(x, 0.54, z), Vector3(x, 0.58, z)], [0.30, 0.2, 0.34, 0.40, 0.33, 0.05], 10)
	kit.box(dark, Transform3D(Basis(), Vector3(0, 0.66, 0)), Vector3(3.1, 0.18, 3.1), 0)
	var gap := 0.27
	for i in 8:
		var y := 0.88 + i * gap
		for s: float in [-1.0, 1.0]:
			if i < 7:
				Norse.timber_log(kit, Vector3(s * 1.3, y, -1.66), Vector3(s * 1.3, y, 1.66), 0.15, 0.95 + 0.12 * sin(i * 2.3 + s))
			Norse.timber_log(kit, Vector3(-1.66, y + gap * 0.5, s * 1.3), Vector3(1.66, y + gap * 0.5, s * 1.3), 0.15, 0.95 + 0.12 * sin(i * 3.1 + s))
	for i in 4:
		var half := 1.5 - (i + 1) * 0.33
		for s: float in [-1.0, 1.0]:
			Norse.timber_log(kit, Vector3(-half, 3.18 + i * gap, s * 1.3), Vector3(half, 3.18 + i * gap, s * 1.3), 0.15)
	var snow := MeshKit.new()
	var profile := [Vector2(0, 4.28), Vector2(0.7, 3.73), Vector2(1.4, 3.18), Vector2(2.1, 2.62)]
	Norse.roof(kit, snow, profile, 1.95, "turf", 4.0)
	Norse._barge(kit, profile, 1.95, false, 4.28)
	# Birch bark peeps out under the turf.
	for s: float in [-1.0, 1.0]:
		kit.box(Mats.textured("bark", Color(3.2, 2.9, 2.6)), Transform3D(Basis(), Vector3(s * 2.13, 2.36, 0)), Vector3(0.08, 0.09, 3.8), 2)
		kit.box(warm, Transform3D(Basis(), Vector3(s * 2.13, 2.24, 0)), Vector3(0.1, 0.16, 3.9), 2)
		kit.beam(warm, Vector3(s * 0.56, 0.75, 1.5), Vector3(s * 0.56, 2.45, 1.5), 0.18)
		kit.box(Structures._iron(), Transform3D(Basis(), Vector3(-0.08, 1.58 + s * 0.45, 1.53)), Vector3(0.72, 0.06, 0.03))
	root.add_child(Norse._grass_on(profile, 1.95))
	kit.box(Norse.sheet("tar", Color(1.25, 0.98, 0.76)), Transform3D(Basis(), Vector3(0, 1.6, 1.46)), Vector3(0.95, 1.6, 0.1), 1, 1.0)
	kit.box(warm, Transform3D(Basis(), Vector3(0, 2.5, 1.5)), Vector3(1.5, 0.2, 0.22), 0)
	for i in 3:
		kit.box(warm, Transform3D(Basis(), Vector3(0, 0.16 + i * 0.2, 2.2 - i * 0.28)), Vector3(1.0, 0.1, 0.3), 0)
	for s: float in [-1.0, 1.0]:
		kit.beam(warm, Vector3(s * 0.34, -0.05, 2.3), Vector3(s * 0.34, 0.62, 1.55), 0.1)
	root.add_child(Mats.instance(kit.commit()))
	root.add_child(Mats.snow_cap(snow))
	Structures._solid(root, Vector3(3.3, 4.0, 3.3), Vector3(0, 1.8, 0))
	var at := root.to_global(Vector3(0, 0, 2.9))
	var p := InteractPoint.create("Ambara bak", 1.0, _open_store)
	add_child(p)
	p.global_position = _ground(Vector2(at.x, at.z))


# --- The store window ---------------------------------------------------

var npc_name := "Köyün ambarı"
var npc_title := "Herkesin payı, herkesin kışı"


func _open_store() -> void:
	Interactable.hud(self).open_panel(self)


func panel_text() -> String:
	var text := "Yiyecek %d  (bir kış %d ister)\nOdun %d  (bir kış %d ister)\n" % [Folk.food, Folk.winter_food(), Folk.wood, Folk.winter_wood()]
	if GameClock.is_winter():
		return text + "Kışın bitmesine %d gün var." % GameClock.days_to_next_season()
	return text + "Köyde %d kişi bu ambara bakıyor." % Folk.mouths()


func services() -> Array:
	var out: Array = []
	for res: String in ["wheat", "fish", "milk", "egg", "meat", "wood"]:
		var have: int = Inventory.get_amount(res)
		if have > 0:
			out.append({"icon": res, "title": "%s  ×%d" % [Interactable.hud(self).NAMES[res], have],
				"detail": "Tanesi %d öğün" % Folk.FOOD_VALUE[res] if res != "wood" else "Günde %d odun yanar" % Folk.WOOD_A_DAY,
				"buttons": [["5 koy", have >= 5, Folk.store.bind(res, 5)], ["Hepsi", true, Folk.store.bind(res, have)]]})
	if Folk.food >= 6 and int(Hero.flags.get("robbed_store", -9)) != GameClock.day:
		out.append({"icon": "wheat", "title": "Gizlice al", "detail": "3 buğday. Köyün payından eksilir, gören olursa suçtur.",
			"buttons": [["Al", true, _pilfer]]})
	if out.is_empty():
		out.append({"icon": "wheat", "title": "Koyacak bir şeyin yok", "detail": "Buğday, balık, et, süt ve odun işe yarar", "buttons": []})
	return out


func _pilfer() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	Hero.flags["robbed_store"] = GameClock.day
	Folk.lose_food(6)
	Inventory.add("wheat", 3)
	Sound.play("gain", -12.0)
	if not Crime.commit(hero, "stole_store", "", 4):
		Interactable.hud(self).toast("Kimse görmedi.")


func panel_closed() -> void:
	pass


# --- People come and go -------------------------------------------------

func _process(delta: float) -> void:
	_tick -= delta
	_quiet = maxf(_quiet - delta, 0.0)
	if _tick > 0.0:
		return
	_tick = 0.5
	if not SaveGame.active:
		return
	var hud := Interactable.hud(self)
	if not hud.talking():
		_sync_people()
	while _graves < Folk.dead.size():
		_dig(_graves)
		_graves += 1
	if not Folk.untold.is_empty() and _quiet <= 0.0 and not Curtain.is_closed() and not hud.talking() and not hud.solemn and not Uprising.raging:
		_quiet = 4.0
		hud.toast(Folk.untold.pop_front())


func _sync_people() -> void:
	for who: String in NEW:
		var there := has_node("../" + who)
		if Folk.here(who) and not there:
			_settle(who)
	for who: String in Folk.dead:
		var gone := get_node_or_null("../" + who)
		# Steinar's own node is kept, hidden: see Uprising.
		if gone and who != "Steinar":
			gone.queue_free()


func _settle(who: String) -> void:
	var d: Dictionary = NEW[who]
	var n: Node3D = load("res://scenes/npc.tscn").instantiate()
	n.name = who
	n.terrain_path = NodePath("../Terrain")
	n.npc_name = Folk.label(who)
	n.npc_title = d["title"]
	n.day_zone = d["day"]
	n.night_zone = d["night"]
	n.build = d["build"]
	n.walk_speed = d["speed"]
	n.outfit = d["outfit"]
	n.dialogue_lines = Array(d["lines"], TYPE_STRING, "", null)
	get_parent().add_child(n)


func _dig(i: int) -> void:
	var who: String = Folk.dead.keys()[i]
	var at := _ground(GRAVES + Vector2(-(i % 3) * 1.9, (i / 3) * 2.2))
	var stone := Structures.rune_stone(1.2, 20 + i)
	stone.position = at
	add_child(stone)
	var e: Array = Folk.dead[who]
	var p := InteractPoint.create("Mezar taşını oku", 0.9, func() -> void:
		Interactable.hud(self).toast("%s. %d yaşında öldü, %d. yılın %s mevsiminde." % [Folk.label(who), e[1], GameClock.year(e[0]), ["ilkbahar", "yaz", "sonbahar", "kış"][GameClock.season(e[0])]]))
	add_child(p)
	p.global_position = at + Vector3(0, 0, 0.8)
