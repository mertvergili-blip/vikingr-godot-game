class_name Rites
extends Node3D

## What the village does together: offerings at the stones, feasts in the
## chieftain's hall, and the wandering seeress.

const ALTAR := Vector2(28, -10)
const HALL := Vector3(60, 240, 0)
const HALL_DOOR := Vector2(0, -8.4)
const GODS := {
	"odin": ["Odin", "Zafer", "Üç gün: vuruşların dörtte bir daha sert", "sword"],
	"thor": ["Thor", "Koruma", "Üç gün: daha az yara alırsın, kurtlar köye inmez", "iron"],
	"freyr": ["Freyr", "Bolluk", "Üç gün: topladığın artar, ambara 12 öğün düşer", "wheat"],
	"njord": ["Njord", "Deniz", "Üç gün: balık çabuk vurur, bir fazla gelir", "fish"],
}
const RAM_GOLD := 15
const GUESTS := ["Halvard", "Audur", "Bjorn", "Freydis", "Gunnar", "Sigrid", "Ragnhild", "Torstein", "Ulf", "Steinar", "Kenneth"]

var _terrain: Node
var _busy := false
var _panel := "altar"
var _places: Dictionary = {}
var _party := Node3D.new()
var _feasting := false
var _bark_wait := 4.0
var _next_guest := 0
var _seats: Array = []
var _groa: Node3D
var _cane: Node3D
var _stained: Node3D
var _tick := 0.0
## Outside the hall, for whoever points the way there.
var door: InteractPoint
var _dais: InteractPoint


func _ready() -> void:
	add_to_group("rites")
	_terrain = get_node("../Terrain")
	var room := Interior.great_hall()
	room.position = HALL
	add_child(room)
	_party.position = HALL
	add_child(_party)
	_point("Sunağa adak sun", _ground(ALTAR + Vector2(0, 1.9)), 1.0, _ask.bind("altar"))
	door = _point("Reisin salonuna gir", _ground(HALL_DOOR), 1.0, _enter)
	_point("Dışarı çık", HALL + Vector3(0, 0, Interior.HL - 1.0), 1.0, _leave)
	_dais = _point("Şölen ver", HALL + Vector3(0, 0, -Interior.HL + 2.9), 1.0, _approach)
	_dais.available = func() -> bool: return not _feasting
	_stained = _build_stain()
	_stained.visible = false
	add_child(_stained)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _point(text: String, at: Vector3, radius: float, action: Callable) -> InteractPoint:
	var p := InteractPoint.create(text, radius, action)
	add_child(p)
	p.global_position = at
	return p


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


# --- The window for both ------------------------------------------------

var npc_name := ""
var npc_title := ""


func _ask(what: String) -> void:
	if _busy:
		return
	_panel = what
	npc_name = "Sunak taşı" if what == "altar" else "Reisin salonu"
	npc_title = "Armağan armağan ister" if what == "altar" else "Uzun ateş, uzun gece"
	Interactable.hud(self).open_panel(self)


func panel_text() -> String:
	if _panel == "feast":
		return "Masalar uzun, sedirler boş. Et ve ekmek koyarsan köy gelir." if _feast_open() else "Salon daha geçen şölenin kokusunu taşıyor. Mevsim dönsün."
	if not _blot_open():
		return "Taş henüz kurumadı. Büyük adak her mevsim bir kez verilir. Et ve ekmek her gün bırakılabilir."
	return "Taşın yüzünde eski lekeler var. Tanrılar boş ele bakmaz. Koç adanırsa bütün köy toplanır ve eti birlikte yer."


func services() -> Array:
	var out: Array = []
	if _panel == "feast":
		return feast_rows()
	for god: String in GODS:
		var g: Array = GODS[god]
		out.append({"icon": g[3] if g[3] in ["wheat", "fish"] else ("gold" if god == "odin" else "wool"), "title": "%s  ·  %s" % [g[0], g[1]],
			"detail": g[2] if not Hero.favour(god) else "Şu an seninle",
			"buttons": [["Koç (%d altın)" % RAM_GOLD, _blot_open() and Inventory.get_amount("gold") >= RAM_GOLD, _blot.bind(god)],
				["2 et bırak", _small_open() and Inventory.get_amount("meat") >= 2 and not Hero.favour(god), _leave_meat.bind(god)]]})
	return out


func panel_closed() -> void:
	pass


func _blot_open() -> bool:
	return not Hero.flags.has("blot_day") or GameClock.season(int(Hero.flags["blot_day"])) != GameClock.season() or GameClock.day - int(Hero.flags["blot_day"]) >= GameClock.SEASON_DAYS


func _small_open() -> bool:
	return int(Hero.flags.get("gift_to_gods", -1)) != GameClock.day


func _feast_open() -> bool:
	return not Hero.flags.has("feast_day") or GameClock.day - int(Hero.flags["feast_day"]) >= GameClock.SEASON_DAYS


## The chief sits; anyone else only asks for a feast.
func _approach() -> void:
	if Hero.has("chief"):
		get_node("../HighSeat").sit_down()
	else:
		_ask("feast")


func feast_rows() -> Array:
	var guests := Allies.waiting()
	if not guests.is_empty() and Hero.has("chief"):
		return [{"icon": "meat", "title": "Büyük şölen: %s" % " ve ".join(guests), "detail": "Misafirin salonda ağırlanmayı bekliyor",
			"buttons": [["%d et + %d buğday" % [Allies.MEAT, Allies.WHEAT], Allies.fed(), get_node("../GreatFeast").begin]]}]
	var can: bool = _feast_open() and Inventory.get_amount("meat") >= 5 and Inventory.get_amount("wheat") >= 5
	return [{"icon": "meat", "title": "Şölen ver", "detail": "Bütün köy gelir ve unutmaz" if _feast_open() else "Mevsim dönünce yeniden", "buttons": [["5 et + 5 buğday", can, _feast]]}]


# --- Offerings ----------------------------------------------------------

func _favour(god: String, days: int) -> void:
	Hero.flags["favour_" + god] = GameClock.day + days - 1
	if god == "freyr":
		Folk.gift_of_freyr(12 if days > 1 else 3)
	Hero.changed.emit()
	SaveGame.request()


## Without blood: meat laid on the stone, good for a day.
func _leave_meat(god: String) -> void:
	if Inventory.get_amount("meat") < 2 or not _small_open():
		return
	Inventory.add("meat", -2)
	Hero.flags["gift_to_gods"] = GameClock.day
	Sound.play("bless", -5.0)
	_favour(god, 1)
	Interactable.hud(self).close_panel()
	Interactable.hud(self).banner(GODS[god][0], "Bugün seninle")


## The great offering. The village gathers at dusk; the knife itself stays
## behind the curtain.
func _blot(god: String) -> void:
	if _busy or Inventory.get_amount("gold") < RAM_GOLD:
		return
	_busy = true
	var hud := Interactable.hud(self)
	hud.close_panel()
	Inventory.add("gold", -RAM_GOLD)
	Hero.flags["blot_day"] = GameClock.day
	var hero := _hero()
	hero.set_enabled(false)
	await Curtain.close(1.0)
	GameClock.set_process(false)
	GameClock.time_of_day = 0.765
	GameClock.time_changed.emit(0.765)
	_gather(ALTAR, 4.0)
	hero.place(_ground(ALTAR + Vector2(0, 1.9)) + Vector3.UP * 0.1, 0.0)
	var ram: Node3D = load("res://scenes/animal_resource.tscn").instantiate()
	ram.terrain_path = NodePath("../../Terrain")
	ram.roam = 0.0
	ram.position = Vector3(ALTAR.x - 1.7, 0, ALTAR.y + 0.9)
	add_child(ram)
	ram.process_mode = Node.PROCESS_MODE_DISABLED
	ram.position.y = _terrain.get_height(ram.position.x, ram.position.z)
	var torches := _torches(ALTAR, 5.6)
	await Curtain.tell(["Güneş dağın ardına indi. Köy, taşların arasına sessizce toplandı."])
	hud.solemn = true
	hero.look_aside(0.75, -0.16)
	await Curtain.open(1.2)
	var g: Array = GODS[god]
	await _say("Halvard", {"odin": "Odin, zaferin babası! {name} sana geldi. Bize zafer ver!", "thor": "Thor, göğün çekici! Kapılarımızı koru!",
		"freyr": "Freyr, toprağın efendisi! İyi bir yıl ve barış için!", "njord": "Njord, denizin sahibi! Ağlarımızı ve gemilerimizi koru!"}[god], 3.4)
	await _say("Audur", "Armağana armağan. Kan taşa, et sofraya, söz göğe.", 3.0)
	# The act.
	await Curtain.close(0.8)
	Sound.play("sheep0", -8.0)
	await get_tree().create_timer(0.9).timeout
	Sound.play("hit0", -10.0)
	ram.queue_free()
	_stained.visible = true
	Hero.flags["marked_day"] = GameClock.day
	hero.dress()
	await Curtain.tell(["Bıçak hızlıydı. Koç başını eğdi, sonra hiçbir şey.", "Auður dalı kâseye batırdı. Yüzüne sıcak damlalar düştü."])
	await Curtain.open(1.0)
	Sound.play("thunder" if god == "thor" else "bless", -5.0)
	hero.shake(0.4 if god == "thor" else 0.0)
	_favour(god, 3)
	hud.banner(g[0], {"odin": "Üstünüzden bir çift kuzgun geçti", "thor": "Uzakta gök gürledi", "freyr": "Rüzgâr toprak koktu", "njord": "Deniz bir an durdu"}[god])
	await get_tree().create_timer(2.6).timeout
	for t: Array in [["Halvard", "Odin'e!"], ["Sigrid" if Folk.here("Sigrid") else "Freydis", "Njord ile Freyr'e! İyi yıla ve barışa!"], ["Bjorn", "Gidenlere. Torvald'a. {father}'a."]]:
		await _say(t[0], t[1], 2.3)
		Sound.play("cheer", -11.0)
	await Curtain.close(1.0)
	torches.queue_free()
	_disperse()
	GameClock.time_of_day = 0.84
	GameClock.set_process(true)
	Hero.food = 100.0
	Fame.add_player_fame(6)
	Hero.write("%s için bir koç adadım. Kan taşa aktı, eti köy yedi." % g[0])
	Folk.deed("blot")
	await Curtain.tell(["Et büyük kazanda pişti. Herkes aynı kâseden yedi."])
	_busy = false
	hud.solemn = false
	hero.set_enabled(true)
	SaveGame.save()
	await Curtain.open(1.2)
	hud.toast("%s üç gün seninle  ·  +6 Şöhret" % g[0])


func _say(who: String, text: String, time: float) -> void:
	var n := get_node_or_null("../" + who)
	if n:
		Interactable.hud(self).bark(n, Story.fill(text), time)
	await get_tree().create_timer(time + 0.3).timeout


## Everyone in a half circle around a spot, facing it.
func _gather(at: Vector2, radius: float) -> void:
	_places.clear()
	var here: Array = GUESTS.filter(func(w: String) -> bool: return has_node("../" + w) and get_node("../" + w).visible and not Folk.is_ill(w))
	for i in here.size():
		var n: Node3D = get_node("../" + here[i])
		_places[here[i]] = n.position
		var a := lerpf(-PI * 1.06, PI * 0.06, float(i) / maxi(here.size() - 1, 1))
		# Chieftain and seeress by the stone itself.
		var r := radius if i > 1 else 1.9
		if i < 2:
			a = -PI * 0.5 + (0.6 if i == 0 else -0.6)
		n.position = _ground(at + Vector2.from_angle(a) * r)
		n.watching = at


func _disperse() -> void:
	for who: String in _places:
		var n := get_node_or_null("../" + who)
		if n:
			n.position = _places[who]
			n.watching = Vector2.INF
	_places.clear()


func _torches(at: Vector2, radius: float) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	for i in 5:
		var p := _ground(at + Vector2.from_angle(-PI + PI * i / 4.0) * radius)
		var kit := MeshKit.new()
		kit.tube(Mats.textured("bark"), [p - Vector3.UP * 0.2, p + Vector3.UP * 1.7], [0.05, 0.04], 6)
		root.add_child(Mats.instance(kit.commit()))
		root.add_child(Structures.flames(p + Vector3.UP * 1.75, 0.34))
	root.add_child(Structures.fire_light(_ground(at) + Vector3(0, 2.4, -1.2), 10.0, 2.2))
	return root


## A bowl on the altar and what ran from it; rain and days wash it away.
func _build_stain() -> Node3D:
	var root := Node3D.new()
	root.position = _ground(ALTAR)
	var kit := MeshKit.new()
	var red := Mats.flat(Color(0.22, 0.015, 0.012), 0.35)
	var wood := Mats.textured("bark", Color(1.5, 1.2, 0.9))
	kit.tube(wood, [Vector3(0.15, 0.40, 0.1), Vector3(0.15, 0.44, 0.1), Vector3(0.15, 0.54, 0.1), Vector3(0.15, 0.53, 0.1)], [0.08, 0.15, 0.19, 0.17], 12)
	kit.tube(red, [Vector3(0.15, 0.505, 0.1), Vector3(0.15, 0.506, 0.1)], [0.165, 0.002], 12)
	kit.tube(Mats.textured("bark", Color(0.8, 0.75, 0.6)), [Vector3(0.06, 0.50, 0.15), Vector3(0.38, 0.62, 0.02), Vector3(0.52, 0.66, -0.06)], [0.008, 0.006, 0.003], 5)
	root.add_child(Mats.instance(kit.commit()))
	return root


# --- The hall -----------------------------------------------------------

func _go(to: Vector3, yaw: float) -> void:
	var hero := _hero()
	hero.set_enabled(false)
	Sound.play("door", -6.0)
	await Curtain.close(0.35)
	hero.place(to, yaw)
	await Curtain.open(0.45)
	hero.set_enabled(true)


func _enter() -> void:
	if not _busy:
		_go(HALL + Vector3(0, 0.1, Interior.HL - 1.9), 0.0)


func _leave() -> void:
	if _busy:
		return
	if _feasting:
		_end_feast()
	_go(_ground(HALL_DOOR + Vector2(0, 0.6)) + Vector3(0, 0.15, 0), PI)


func _feast() -> void:
	if _busy or not _feast_open():
		return
	_busy = true
	var hud := Interactable.hud(self)
	hud.close_panel()
	Inventory.add("meat", -5)
	Inventory.add("wheat", -5)
	Hero.flags["feast_day"] = GameClock.day
	var hero := _hero()
	hero.set_enabled(false)
	await Curtain.close(1.0)
	GameClock.time_of_day = 0.80
	GameClock.time_changed.emit(0.80)
	GameClock.set_process(false)
	_fill_hall()
	if Hero.has("chief"):
		get_node("../HighSeat")._take_seat()
	else:
		hero.place(HALL + Vector3(0, 0.1, -3.9), 0.0)
	await Curtain.tell(["Haber çabuk yayıldı. Karanlık çökmeden salon doldu.", "Duman, et kokusu, ıslak yün. Ve herkes aynı anda konuşuyor."])
	Sound.play("cheer", -8.0)
	hero.set_enabled(true)
	await Curtain.open(1.2)
	var toaster: Node3D = _seats[0] if not _seats.is_empty() else null
	if Hero.has("chief"):
		# Seen from the seat itself; the talk keeps this view.
		if toaster:
			get_node("../HighSeat").look_on(toaster)
		toaster = null
	hud.converse("feast" if Uprising.fate() == "" else "plot:feast", "Halvard", "Eski reis" if Hero.has("chief") else "Reis", toaster, func() -> void:
		_busy = false
		if Hero.has("chief"):
			hero.camera.make_current()
		Sound.play("cheer", -5.0)
		Hero.food = 100.0
		Hero.health = Hero.MAX_HEALTH
		Fame.add_player_fame(8)
		Folk.deed("feast")
		hud.toast("Köy bu geceyi konuşacak  ·  +8 Şöhret"))
	_feasting = true


## Places in `kept` stay empty.
func _fill_hall(kept: Array = []) -> void:
	_seats.clear()
	_clear_party()
	var side := 0
	for who: String in GUESTS:
		var n := get_node_or_null("../" + who)
		if n == null or not n.visible or Folk.is_ill(who):
			continue
		var a := Actor.double(n)
		a.name = who
		_party.add_child(a)
		if who == "Halvard" and Hero.has("chief"):
			# The old chief stands before the new one and calls the toast.
			a.position = Vector3(0.55, 0, -4.3)
			a.rotation.y = 0.15
			a.clip = "Idle_Talking"
		elif who == "Halvard":
			a.position = Vector3(0, 0.34, -Interior.HL + 1.42)
			a.rotation.y = PI
			a.clip = "Sitting_Talking"
		elif who in ["Sigrid", "Gunnar"]:
			# These two are already dancing.
			a.position = Vector3(-0.55 if who == "Sigrid" else 0.55, 0, 5.0)
			a.rotation.y = -PI * 0.5 if who == "Sigrid" else PI * 0.5
			a.clip = "Dance"
		else:
			while kept.any(func(k: Vector3) -> bool: return k.distance_to(_bench(side)) < 0.3):
				side += 1
			var s := -1.0 if side % 2 == 0 else 1.0
			a.position = _bench(side)
			a.rotation.y = -s * -PI * 0.5
			a.clip = "Sitting_Talking" if side % 3 != 1 else "Sitting_Idle"
			side += 1
		_seats.append(a)
	_bark_wait = 6.0


static func _bench(i: int) -> Vector3:
	return Vector3(-3.62 if i % 2 == 0 else 3.62, 0, -3.3 + (i / 2) * 1.75)


func _clear_party() -> void:
	for c in _party.get_children():
		_party.remove_child(c)
		c.queue_free()


func _end_feast() -> void:
	_feasting = false
	GameClock.time_of_day = 0.93
	GameClock.set_process(true)
	Hero.write("Reisin salonunda şölen verdim. Masada boş yer kalmadı.")
	SaveGame.request()
	await get_tree().create_timer(0.6).timeout
	_clear_party()


const TABLE_TALK := {
	"Halvard": ["Bu salon en son babanın zamanında böyle doluydu.", "Yiyin! Kış nasıl olsa gelecek."],
	"Bjorn": ["Bu eti kim pişirdi? Örsüm daha yumuşak.", "Torvald bu sıranın ucunda otururdu."],
	"Audur": ["Ateşe bakma çok. O da sana bakar.", "Üçüncü kadehten sonra herkes kâhin olur."],
	"Freydis": ["Masanın üstünde yürürüm, iddiasına var mısın?", "Bir gün bu hikâyeleri başka kıyıda anlatacağız."],
	"Torstein": ["Dişim yok ama iştahım var.", "Bir balık vardı, bu masa kadar! Kimse inanmadı."],
	"Ragnhild": ["Ulf, dirseğini tabaktan çek.", "Gülmeyi özlemişim."],
	"Ulf": ["Ben de bira içebilir miyim? ...Peki. Süt.", "Bana ayıyı anlat! Yok, bir daha anlat!"],
	"Steinar": ["Etle dost satın alınır. Bir geceliğine.", "Güzel şölen. Babamınki daha uzundu."],
	"Gunnar": ["Sigrid'in ayağına üçüncü basışım. Hâlâ gülüyor."],
	"Sigrid": ["Birayı ben yaptım! Övebilirsiniz!"],
	"Kenneth": ["Bizde de böyle şarkı var. Sözleri daha hüzünlü."],
}


# --- The seeress --------------------------------------------------------

func _process(delta: float) -> void:
	# She leans on the staff: upright whatever the arm does.
	if is_instance_valid(_cane) and _cane.is_inside_tree():
		_cane.global_basis = Basis.IDENTITY.rotated(Vector3.RIGHT, 0.06)
	if _feasting and not _busy:
		_bark_wait -= delta
		if _bark_wait <= 0.0 and not _seats.is_empty():
			_bark_wait = 5.5
			_next_guest = (_next_guest + 1) % _seats.size()
			var a: Actor = _seats[_next_guest]
			if Allies.LIST.has(String(a.name)):
				Interactable.hud(self).bark(a, Allies.LIST[String(a.name)]["barks"]["ally" if Allies.sworn(String(a.name)) else "calm"], 5.0)
			elif TABLE_TALK.has(String(a.name)):
				Interactable.hud(self).bark(a, TABLE_TALK[String(a.name)].pick_random(), 5.0)
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active:
		return
	_tick = 1.0
	_dais.prompt_text = "Yüksek koltuğa otur" if Hero.has("chief") else "Şölen ver"
	_stained.visible = int(Hero.flags.get("blot_day", -9)) >= GameClock.day - 1
	if Hero.flags.has("marked_day") and int(Hero.flags["marked_day"]) != GameClock.day and not Curtain.is_closed():
		Hero.flags.erase("marked_day")
		get_tree().call_group("player", "dress")
	_seeress()


func _seeress() -> void:
	if Hero.has("groa_gone"):
		if is_instance_valid(_groa) and not Interactable.hud(self).talking() and int(Hero.flags.get("groa_day", 0)) < GameClock.day:
			_groa.queue_free()
			_groa = null
			Folk.untold.append("Gróa gün ağarmadan yola çıkmış. Ardında iz yok.")
		return
	if GameClock.day < 3 or is_instance_valid(_groa) or _busy:
		return
	_groa = load("res://scenes/npc.tscn").instantiate()
	_groa.name = "Groa"
	_groa.terrain_path = NodePath("../Terrain")
	_groa.npc_name = "Gróa"
	_groa.npc_title = "Gezgin kâhin"
	_groa.day_zone = Vector3(4.6, -4.4, 0.4)
	_groa.night_zone = Vector3(4.6, -4.4, 0.4)
	_groa.walk_speed = 0.8
	_groa.build = Vector3(0.92, 0.98, 0.92)
	_groa.outfit = {"cast": "groa", "tunic": Color(0.10, 0.14, 0.24), "trim": Color(0.72, 0.56, 0.26), "hair": Color(0.72, 0.70, 0.68), "beard": 0.0, "long_hair": true, "hood": true, "woman": true, "years": 60, "cape": Color(0.07, 0.10, 0.19), "fur": true}
	_groa.dialogue_lines = Array(["Yolum uzun. Söylenecek olan söylendi.", "Asam yere değdiğinde toprak konuşur. Ben yalnız tekrar ederim."], TYPE_STRING, "", null)
	get_parent().add_child(_groa)
	_cane = _staff()
	_groa._rig.hold("hand_r", _cane)
	if not Hero.has("groa_seen"):
		Hero.flags["groa_seen"] = true
		Folk.untold.append("Köye mavi pelerinli yaşlı bir kadın gelmiş. Elinde pirinç başlı bir asa")


func _staff() -> Node3D:
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark", Color(1.2, 1.0, 0.8)), [Vector3(0, -0.85, 0), Vector3(0, 0.75, 0)], [0.016, 0.018], 7)
	var brass := Mats.flat(Color(0.78, 0.58, 0.24), 0.35, 0.8)
	kit.tube(brass, [Vector3(0, 0.72, 0), Vector3(0, 0.77, 0), Vector3(0, 0.82, 0), Vector3(0, 0.87, 0), Vector3(0, 0.90, 0)], [0.022, 0.045, 0.055, 0.040, 0.004], 10)
	return Mats.instance(kit.commit())


## What she sees depends on what is still to come.
static func omen() -> String:
	if Hero.has("ulf_lost") and not Hero.has("ulf_back"):
		return "Ormanda küçük ayaklar. Çevresinde sarı gözler. Burada ne oturuyorsun?"
	if not Hero.has("bear_slain"):
		return "Karın ortasında kürklü biri seni bekliyor. İkinizden biri ötekinin postunu giyecek."
	if not Hero.has("ulf_lost"):
		return "Küçük ayak izleri görüyorum. Köyden çıkıyorlar. Geri döneni göremiyorum, sis var."
	if not Hero.has("feud_over"):
		return "Denizden bir adam geliyor. Babanın adını biliyor. Elinde senin doğmadığın bir günün borcu var."
	return "Boş bir koltuk görüyorum. İki adam ona bakıyor. Biri sensin."
