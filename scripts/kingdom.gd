class_name Kingdom
extends Battle

## Once both neighbours have sworn, word of it crosses the sea. A sea-chief
## with black sails wants the whole fjord at one blow. He sends a man ahead,
## then lands with two ships. Whoever beats him is king; life goes on after.

const DAYS := 3
## Days before he tries again after winning.
const AGAIN := 5
const FIELD := Vector3(-9, 15.5, 12.5)
## Nobody more than this on their feet at once, the hero and Thorgrim counted.
const MOST := 12
const BAND := 3
## Where the two keels touch the sand, and how far out they are first seen.
const LANES: Array[float] = [-12.0, -19.0]
const BEACHED := 33.2
const FAR := 96.0
const STAKES := 10
const IRON := 6
const CROWN_SHARE := 40
const LOOK := {"tunic": Color(0.07, 0.07, 0.08), "trim": Color(0.52, 0.50, 0.46), "hair": Color(0.62, 0.60, 0.56), "beard": 1.5, "long_hair": true, "braid": true, "fur": true, "armor": 2, "leather": Color(0.10, 0.09, 0.09), "cape": Color(0.05, 0.05, 0.06), "trousers": Color(0.10, 0.10, 0.11), "years": 48}
const MEN: Array[Dictionary] = [
	{"tunic": Color(0.12, 0.12, 0.14), "trim": Color(0.38, 0.36, 0.32), "hair": Color(0.30, 0.20, 0.11), "beard": 1.2, "helmet": true, "armor": 1},
	{"tunic": Color(0.20, 0.09, 0.08), "trim": Color(0.25, 0.22, 0.20), "hair": Color(0.12, 0.09, 0.07), "beard": 0.8, "long_hair": true, "fur": true, "armor": 1},
	{"tunic": Color(0.15, 0.17, 0.18), "trim": Color(0.42, 0.38, 0.30), "hair": Color(0.58, 0.40, 0.20), "beard": 1.4, "braid": true},
	{"tunic": Color(0.10, 0.10, 0.12), "trim": Color(0.30, 0.28, 0.25), "hair": Color(0.20, 0.14, 0.10), "beard": 1.0, "helmet": true},
]
const CRIES := ["Kalkan duvarı!", "Suya dökün onları!", "Fiyort için!", "Ayağını kuma sağlam bas!", "Solunu kolla!"]
## People from across the water who stand in the king's hall.
const FOLK := {
	"Ketil": ["Silfrvik'in aşçısı", {"tunic": Color(0.50, 0.38, 0.20), "trim": Color(0.3, 0.2, 0.1), "hair": Color(0.24, 0.15, 0.09), "beard": 1.0, "apron": true}, 1.0],
	"Kark": ["Hrafney'in balıkçısı", {"tunic": Color(0.36, 0.34, 0.28), "trim": Color(0.25, 0.2, 0.15), "hair": Color(0.60, 0.42, 0.20), "beard": 1.1}, 1.0],
	"Haki": ["Silfrvik'in gemicisi", {"tunic": Color(0.34, 0.28, 0.20), "trim": Color(0.2, 0.15, 0.1), "hair": Color(0.45, 0.22, 0.08), "beard": 1.2}, 1.0],
	"Inga": ["Gro'nun torunu", {"tunic": Color(0.52, 0.34, 0.20), "trim": Color(0.8, 0.7, 0.4), "hair": Color(0.78, 0.62, 0.34), "beard": 0.0, "long_hair": true, "woman": true, "child": true}, 0.74],
}

var _tick := 0.7
var _rival: Fighter
var _ships: Array[Node3D] = []
## Fighter, ship, place on deck.
var _aboard: Array = []
## Those still to land, a shipload at a time.
var _waves: Array = []
var _gap := 0.0
var _sailing := false
var _rival_in := false
var _late: Array = []
var _shown := ""
var _stood: Array[String] = []
var _stakes: Node3D
var _envoy: Node3D
var _t := 0.0


func _ready() -> void:
	super()
	_from_sea = true
	add_to_group("kingdom")


# --- Before he comes --------------------------------------------------------

static func crowned() -> bool:
	return Hero.has("king") and Hero.has("chief")


static func coming() -> bool:
	return Hero.has("chief") and Hero.flags.has("king_day") and not Hero.has("king")


static func days_left() -> int:
	return maxi(int(Hero.flags.get("king_day", 0)) + DAYS - GameClock.day, 0)


## Both oaths given, slept on for a night, and the village itself at peace.
static func _due() -> bool:
	if Hero.has("king") or Hero.flags.has("king_day") or not Hero.has("chief") or Uprising.plotting():
		return false
	for who: String in Allies.LIST:
		if not Allies.sworn(who) or GameClock.day <= int(Hero.flags.get("host_" + who, 0)):
			return false
	return GameClock.day >= int(Hero.flags.get("king_next", 0)) and not GameClock.is_winter() and GameClock.season(GameClock.day + DAYS) != GameClock.WINTER


## Those of the village who go down to the shore with the hero.
static func band() -> Array:
	var out: Array = ["Steinar"] if Uprising.fate() == "spared" and not Folk.is_ill("Steinar") else []
	out.append_array(Uprising.loyal())
	return out.slice(0, BAND)


static func pending(who: String) -> String:
	return "king:envoy" if who == "Elci" and coming() and not Hero.has("king_met") else ""


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if not coming() or Battle.raging:
		return out
	if not Hero.has("king_met"):
		out.append("İskelede kara pelerinli bir elçi seni bekliyor")
	elif GameClock.is_winter():
		out.append("Deniz buz tuttu. Thorgrim baharı bekliyor")
	elif days_left() == 0:
		out.append("Kara yelkenler bugün geliyor. Hazır ol")
	else:
		out.append("Kara yelkenler geliyor  ·  %d gün. Yüksek koltuktan hazırlan" % days_left())
	return out


func goal() -> Array:
	return [_envoy, "Elçi"] if is_instance_valid(_envoy) and not Hero.has("king_met") and not Battle.raging and not Indoors.holds(_hero().global_position) else []


## What can still be readied, from the high seat.
static func seat_rows() -> Array:
	if not coming():
		return []
	var with := band()
	return [
		{"icon": "iron", "title": "Kara yelkenlere karşı  ·  %d gün" % days_left(), "detail": "Yanında: %s, yeminli iki köyün adamları" % _names(with) if not with.is_empty() else "Köyden kimse gelmiyor. Gönüllerini al. Yeminliler gelir", "buttons": []},
		{"icon": "wood", "title": "Kıyıya kazık çak", "detail": "İlk inenler yaralı gelir", "buttons": [["Hazır" if Hero.has("king_stakes") else "%d odun" % STAKES, not Hero.has("king_stakes") and Inventory.get_amount("wood") >= STAKES, _ready_up.bind("king_stakes", "wood", STAKES)]]},
		{"icon": "iron", "title": "Silahları yenile", "detail": "Yanındakiler daha sert vurur", "buttons": [["Hazır" if Hero.has("king_iron") else "%d demir" % IRON, not Hero.has("king_iron") and Inventory.get_amount("iron") >= IRON, _ready_up.bind("king_iron", "iron", IRON)]]}]


static func _ready_up(flag: String, res: String, cost: int) -> void:
	if Hero.has(flag) or Inventory.get_amount(res) < cost:
		return
	Inventory.add(res, -cost)
	Hero.flags[flag] = true
	Sound.play("anvil" if res == "iron" else "chop1", -5.0)
	SaveGame.request()


static func settle(how: String) -> void:
	if how == "sooner":
		Hero.flags["king_day"] = GameClock.day - DAYS + 1
	SaveGame.request()


static func _forget() -> void:
	for key: String in ["king_day", "king_met", "king_secret", "king_turned", "king_dared", "king_stakes", "king_iron"]:
		Hero.flags.erase(key)


## Once a season, from three villages.
static func send_goods() -> void:
	if not crowned():
		return
	Inventory.add("gold", CROWN_SHARE)
	var more := ""
	if Hero.flags.get("king_fate", "") == "sworn":
		Inventory.add("iron", 4)
		more = " Thorgrim'den de 4 demir geldi."
	Folk._tell("Fiyort kral payını gönderdi: %d altın.%s" % [CROWN_SHARE, more])


func _process(delta: float) -> void:
	_t += delta
	_float()
	if _fighting:
		_watch_fight(delta)
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active:
		return
	_tick = 1.0
	if raging or Journey.away():
		return
	_sync_envoy()
	_sync_stakes()
	if _due():
		Hero.flags["king_day"] = GameClock.day
		Folk._tell("İskeleye kara pelerinli bir elçi indi. Thorgrim Karayelken'in adını söyledi", true)
		SaveGame.request()
	elif coming() and days_left() == 0 and not GameClock.is_winter() and GameClock.time_of_day > 0.3 and GameClock.time_of_day < 0.62 and _can_begin():
		begin()


func _sync_envoy() -> void:
	var want := coming() and not Hero.has("king_met")
	if want and not is_instance_valid(_envoy):
		_envoy = load("res://scenes/npc.tscn").instantiate()
		_envoy.name = "Elci"
		_envoy.terrain_path = NodePath("../Terrain")
		_envoy.npc_name = "Elçi"
		_envoy.npc_title = "Thorgrim'in ağzı"
		_envoy.day_zone = Vector3(-1.8, 19.5, 0.7)
		_envoy.night_zone = _envoy.day_zone
		_envoy.outfit = {"tunic": Color(0.14, 0.13, 0.15), "trim": Color(0.45, 0.42, 0.36), "hair": Color(0.35, 0.26, 0.16), "beard": 0.7, "hood": true, "cape": Color(0.05, 0.05, 0.06)}
		_envoy.dialogue_lines = Array(["Sözümü söyledim."], TYPE_STRING, "", null)
		get_parent().add_child(_envoy)
		_envoy._rig.wear_sword()
	elif not want and is_instance_valid(_envoy) and not Interactable.hud(self).talking():
		_envoy.queue_free()
		_envoy = null


## Sharpened poles along the water, leaning out to sea.
func _sync_stakes() -> void:
	var want := Hero.has("king_stakes")
	if want and _stakes == null:
		var kit := MeshKit.new()
		var wood := Mats.textured("bark", Color(1.15, 1.0, 0.85))
		var cut := Mats.textured("planks", Color(1.2, 1.05, 0.85))
		for i in 7:
			var x := -21.0 + i * 1.95
			for k in 2:
				var at := _ground(Vector2(x + k * 0.55 + sin(i * 3.1) * 0.15, 23.4 + sin(i * 1.7 + k) * 0.35))
				var lean := Vector3(sin(i * 2.3 + k) * 0.12, 1.0, 0.75).normalized()
				kit.beam(wood, at - lean * 0.4, at + lean * 1.25, 0.10)
				kit.beam(cut, at + lean * 1.2, at + lean * 1.55, 0.05)
		_stakes = Node3D.new()
		_stakes.add_child(Mats.instance(kit.commit()))
		add_child(_stakes)
	elif not want and _stakes:
		_stakes.queue_free()
		_stakes = null


# --- Words ------------------------------------------------------------------

static func tree(id: String) -> Dictionary:
	match id.trim_prefix("king:"):
		"envoy":
			var ends: Array = [
				["Bu fiyort satılık değil. Git, böyle söyle.", "", {"flag": "king_met", "honor": 1, "saga": "Thorgrim Karayelken fiyordu istedi. Elçisini eli boş gönderdim."}],
				["[Cesaret] Söyle, üç gün beklemesin. Yarın gelsin.", "", {"flag": "king_met", "might": 2, "king": "sooner", "saga": "Thorgrim Karayelken'i ertesi güne çağırdım. Elçi bir an sustu, sonra güldü."}]]
			var asks: Array = [["Kaç gemiyle geliyor?", "ships", {}], ["Thorgrim nasıl dövüşür?", "how", {}], ["[Kurnazlık] Çizmen delik. Sana payını vermiyor mu?", "pay", {"also": "king_secret"}]]
			return {
				"start": {"t": "Arnkel yemin etmiş, Gro yemin etmiş. Deniz bunu duydu, {name}. Thorgrim Karayelken diyor ki: bir fiyorda bir baş yeter. Diz çök, çatıların yanmasın. Üç gün." if not Hero.has("king_lost") else "Yine ben. Thorgrim diyor ki: geçen sefer ambarınla yetindim. Bu sefer koltuğu istiyorum. Üç gün, {name}.", "c": asks + ends},
				"ships": {"t": "İki. Biri kıyıya vurur, öteki açıkta bekler. Siz yorulunca o da gelir. Bunu saklamam. Bilmek bir işinize yaramaz.", "c": asks.slice(1) + ends},
				"how": {"t": "En arkada durur, yorulmanı bekler. Kızdırırsan öne çıkar. Kızınca kalkanını da unutur.", "c": [asks[0], asks[2]] + ends},
				"pay": {"t": "...İki yazdır vermedi. Hiçbirimize. 'Seneye' diyor. Bunu benden duymadın.", "c": asks.slice(0, 2) + ends}}
		"horn":
			var c: Array = [
				["Üç köy burada duruyor. Sen kimin için duruyorsun?", "stand", {"honor": 1}],
				["[Cesaret] Adamlarının arkasından çık. Sen ve ben.", "dare", {"might": 1, "flag": "king_dared"}]]
			if Hero.has("king_secret"):
				c.append(["[Kurnazlık] Siz kürektekiler! İki yazlık payınız nerede?", "pay", {"cunning": 1, "flag": "king_turned"}])
			return {
				"start": {"t": "Demek fiyordun sahibi bu. Bir çiftçi çocuğu, yanında bir avuç çoban. Son kez soruyorum: diz mi, kılıç mı?", "c": c},
				"stand": {"t": "Güzel söz. Mezar taşına kazdırırım. İnin aşağı!", "c": [["Kalkan kaldırın!", "", {}]]},
				"dare": {"t": "Hah! Peki. Öndekiler ısıtsın seni. Sonra ben gelirim, ötekiler seyretsin.", "c": [["Bekliyorum.", "", {}]]},
				"pay": {"t": "Susun! Oturun yerinize! ...Siz ikiniz, nereye? Bunu ödeyeceksin, {name}!", "c": [["İki kişi eksildin.", "", {}]]}}
		"fate":
			return {
				"start": {"t": "Yirmi yıl kimse bu yelkeni indiremedi. Bir çiftçi çocuğu... Hadi. Ne yapacaksan yap.", "c": [
					["Kalk. Elini halkaya koy. Yelkenin bu fiyordu korusun.", "", {"honor": 3, "fame": 20, "king_fate": "sworn", "saga": "Thorgrim Karayelken diz çökmüştü. Ona bir halka uzattım. Kara yelken artık bizim denizimizi bekliyor."}],
					["Gemilerin bende kalır. Bir kayık al, git.", "", {"fame": 20, "gold": 80, "king_fate": "exiled", "saga": "Thorgrim Karayelken'i kendi kayığıyla denize bıraktım. Gemileri kaldı, sandığı da."}],
					["[Silahını kaldır]", "", {"might": 2, "honor": -2, "fame": 16, "king_fate": "killed", "saga": "Thorgrim Karayelken kıyıda öldü. Yelkenini üstüne örttük."}]]}}
	return {}


# --- The day ----------------------------------------------------------------

func begin() -> void:
	if raging:
		return
	raging = true
	var hud := Interactable.hud(self)
	var hero := _hero()
	hud.close_panel()
	hero.set_enabled(false)
	Sound.play("alarm", -3.0)
	await Curtain.close(0.9)
	GameClock.set_process(false)
	GameClock.time_of_day = 0.36
	GameClock.time_changed.emit(0.36)
	hud.clear_alert()
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	Hero.health = Hero.MAX_HEALTH
	Hero.flags["king_met"] = true
	_sync_envoy()
	_sync_stakes()
	_muster()
	if hero.leave_pose.is_valid():
		hero.leave_pose = Callable()
	hero.stand()
	hero.place(_ground(Vector2(-8.5, 17.0)) + Vector3.UP * 0.1, PI)
	await Curtain.tell(["Hrafney'in tepesinde ateş yandı. Sonra Silfrvik'in borusu duyuldu.", "Herkes kıyıya indi. Denizde iki kara yelken vardı."])
	# Over the heads of those on the shore, out to sea.
	_cam.look_at_from_position(_ground(Vector2(-4.5, 10.0)) + Vector3.UP * 3.0, Vector3(-13.5, 2.6, 50.0))
	_cam.make_current()
	_glow.visible = false
	await Curtain.open(0.9)
	_sail(0, 6.0)
	await _say("Köy", "Kara yelkenler!", 2.4)
	await get_tree().create_timer(3.4).timeout
	Sound.play("splash", -2.0)
	_rival.visible = true
	_look(_rival, 2.5)
	await get_tree().create_timer(0.8).timeout
	await _converse("king:horn", "Thorgrim Karayelken", "Denizin reisi")
	if Hero.has("king_turned"):
		for i in 2:
			var gone: Fighter = _waves[-1].pop_back()
			_aboard = _aboard.filter(func(a: Array) -> bool: return a[0] != gone)
			_foes.erase(gone)
			gone.queue_free()
	if _friends.is_empty():
		await _say("Köy", "Kapılar kapalı. Köyden kimse inmedi.", 2.6)
	for f: Fighter in _friends.slice(0, 2):
		_look(f, 2.1)
		var who: String = f.get_meta("who")
		await _say(f.fighter_name, Story.fill("Kılıcımı geri ver, reis. Bugünlük." if who == "Steinar" else Uprising.STANDS[who]), 2.4)
	hero.camera.make_current()
	_glow.visible = false
	hud.solemn = false
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	hero.set_enabled(true)
	hero.arena = FIELD
	hero._arm(true)
	hud.banner("Kara Yelkenler", "Thorgrim'i yere ser" if _friends.is_empty() else "%s yanında" % _names(_friends.map(func(f: Fighter) -> String: return f.fighter_name)))
	hud.set_goal(_rival, "Thorgrim")
	_shown = ""
	_rival_in = false
	_sailing = false
	if Hero.has("king_dared"):
		# Fresh, and with something to prove before his own men.
		_rival.health = 440.0
		_rival.full_health = 440.0
	_late = []
	for f: Fighter in _friends:
		f.set_physics_process(true)
	for f: Fighter in _foes:
		f.set_physics_process(false)
		f.remove_from_group("saxon")
	_rival.remove_from_group("saxon")
	_land(_waves.pop_front())
	_gap = 18.0
	_fighting = true


func _man(i: int, ship: int, slot: int) -> Fighter:
	var f: Fighter
	var at := Vector3([-0.5, 0.5, 0.0][slot], 0.22, [-3.6, -2.7, -1.7][slot])
	if i == 8 and Uprising.fate() == "exiled":
		# Halvard did say there were other chiefs at sea.
		f = _rouse("Steinar", "saxon", Vector3.ZERO)
		f.power = 8.0
	else:
		f = _fighter("Karayelkenli", "saxon", Vector3.ZERO, MEN[i % MEN.size()], ["axe", "spear", "wall", "sword", "great", "axe", "bow", "spear", "sword"][i % 9])
		f.power = 9.0
	f.health = 82.0
	f.full_health = 82.0
	f.defence = 0.3
	f.shield_color = Color(0.16, 0.16, 0.17)
	_foes.append(f)
	_aboard.append([f, ship, at])
	return f


func _muster() -> void:
	_hurt.clear()
	_foes.clear()
	_friends.clear()
	_aboard.clear()
	_ships.clear()
	_waves.clear()
	for i in LANES.size():
		var s := Structures.longship(Color(0.055, 0.055, 0.06), Color(0.20, 0.19, 0.18))
		s.position = Vector3(LANES[i], 0.0, FAR + i * 14.0)
		s.rotation.y = [0.05, -0.07][i]
		add_child(s)
		_ships.append(s)
	for w in 3:
		var load: Array = []
		for k in 3:
			var f := _man(w * 3 + k, 1 if w == 2 else 0, k)
			if w == 0:
				f.health = 50.0 if Hero.has("king_stakes") else 82.0
			elif w == 1:
				# Further back on the same deck.
				_aboard[-1][2] += Vector3(0, 0, 2.6)
			load.append(f)
		_waves.append(load)
	_rival = _fighter("Thorgrim", "saxon", _spot(-15.4, 25.4), LOOK, "sword")
	_rival.build = Vector3(1.1, 1.07, 1.1)
	_rival.rig.scale = _rival.build
	_rival.set_meta("tall", 1.62 * 1.07)
	_rival.visible = false
	_rival.champion = "Thorgrim Karayelken"
	_rival.yields = true
	_rival.health = 340.0
	_rival.full_health = 340.0
	_rival.power = 15.0
	_rival.defence = 0.5
	_rival.shield_color = Color(0.12, 0.12, 0.13)
	_rival.enraged.connect(func() -> void:
		Sound.play("grunt", 2.0)
		Interactable.hud(self).bark(_rival, "Bu deniz benim!", 3.0))
	var near := [-2.0, 2.0, -3.8]
	_stood.assign(band())
	for who: String in _stood:
		var f := _rouse(who, "norse", _spot(-8.0 + near[_friends.size()], 16.0))
		f.health = 140.0
		f.full_health = 140.0
		f.power = 11.0 * _edge()
		f.speed = 4.8
		_friends.append(f)
	_hide_village()


## New iron bites deeper.
func _edge() -> float:
	return 1.3 if Hero.has("king_iron") else 1.0


func _sail(i: int, time: float) -> void:
	var tw := _ships[i].create_tween()
	tw.tween_property(_ships[i], "position:z", BEACHED, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Ships ride the swell, and whoever is aboard rides with them.
func _float() -> void:
	for i in _ships.size():
		var s := _ships[i]
		var aground := clampf((s.position.z - BEACHED) / 6.0, 0.25, 1.0)
		s.position.y = 0.02 + sin(_t * 0.9 + i * 2.0) * 0.07 * aground
		s.rotation.z = sin(_t * 0.7 + i) * 0.03 * aground
	for a: Array in _aboard:
		if is_instance_valid(a[0]):
			a[0].global_transform = Transform3D(Basis(Vector3.UP, _ships[a[1]].rotation.y), _ships[a[1]].to_global(a[2]))


## Over the side and up the sand.
func _land(load: Array) -> void:
	for k in load.size():
		var f: Fighter = load[k]
		var ship := LANES[0]
		for a: Array in _aboard:
			if a[0] == f:
				ship = LANES[a[1]]
		_aboard = _aboard.filter(func(a: Array) -> bool: return a[0] != f)
		var from := f.global_position
		var to := _spot(ship + [-2.0, 2.0, 0.6][k], 25.6)
		var tw := f.create_tween()
		tw.tween_interval(k * 0.25)
		tw.tween_callback(f.rig.replay.bind("Jump", 1.0))
		tw.tween_method(func(u: float) -> void: f.global_position = from.lerp(to, u) + Vector3.UP * sin(u * PI) * 1.1, 0.0, 1.0, 0.75)
		tw.tween_callback(func() -> void:
			Sound.play_at("splash", f.global_position, -6.0)
			if _fighting:
				_loose(f))


func _on_feet() -> int:
	return 1 + _friends.filter(_up).size() + _foes.filter(_up).size() + (0 if _rival_in else 1)


func _watch_fight(delta: float) -> void:
	var hud := Interactable.hud(self)
	if _hero().beaten:
		_fighting = false
		_lose()
		return
	for f: Fighter in _friends + _foes:
		if _up(f) and f.yields and f.health < f.full_health * 0.22:
			_kneel(f)
			if f.side == "norse" and f.has_meta("who"):
				_hurt.append(f.get_meta("who"))
			hud.toast(("%s yaralandı, geri çekildi" if f.side == "norse" else "%s silahını bıraktı") % f.fighter_name)
		elif f.state == Fighter.State.DEAD and not f.has_meta("gone"):
			_bury(f)
	_gap -= delta
	var left := _foes.filter(_up).size()
	var dared := Hero.has("king_dared")
	if not _waves.is_empty() and (left <= 1 or _gap <= 0.0) and _gap < 14.0:
		if not dared and _on_feet() + _waves[0].size() <= MOST and (_waves.size() > 1 or (_sailing and _ships[1].position.z < BEACHED + 0.3)):
			_next_wave()
		elif dared and _rival_in and _rival.furious and _waves.size() > 1:
			_next_wave()
	if not _rival_in:
		_rival.look_at(_hero().global_position * Vector3(1, 0, 1) + Vector3.UP * _rival.global_position.y)
		if _rival.health < _rival.full_health or (left <= 1 and (dared or _waves.is_empty()) and _gap < 14.0):
			_step_up()
	else:
		hud.set_champion("Thorgrim Karayelken", _rival.health / _rival.full_health)
	var landing := left == 0 and _gap > 14.0
	var rows := "%d%s%d%s" % [left, _sailing, _waves.size(), landing]
	if rows != _shown:
		_shown = rows
		hud.set_mission("Kara Yelkenler", [["Thorgrim'i yere ser", false], ["Kıyıda: %d adam" % left if left > 0 else "Gemiden atlıyorlar" if landing else "Kıyı temiz", left == 0 and not landing],
			["Adamları seyrediyor" if dared else "Gemide bekleyen var" if _waves.size() > 1 else "İkinci gemi geliyor" if _waves.size() == 1 else "İki gemi de boşaldı", _waves.is_empty()]])
		hud.set_goal(_rival, "Thorgrim")
	for e: Array in _late.duplicate():
		e[0] -= delta
		if e[0] <= 0.0 and _on_feet() < MOST:
			_late.erase(e)
			_arrive(e[1])
	_cry -= delta
	if _cry <= 0.0:
		_cry = randf_range(6.0, 11.0)
		var up := _friends.filter(_up)
		if not up.is_empty():
			hud.bark(up.pick_random(), CRIES.pick_random(), 2.4)
	if _rival.health < _rival.full_health * 0.25:
		_fighting = false
		_win()


func _next_wave() -> void:
	var hud := Interactable.hud(self)
	_land(_waves.pop_front())
	_gap = 20.0
	Sound.play("alarm", -8.0)
	if _sailing:
		hud.toast("İkinci gemi kıyıya vurdu!")
		return
	_sailing = not Hero.has("king_dared")
	hud.toast("Gemidekiler atlıyor!")
	if _sailing:
		_sail(1, 11.0)
	# Oaths are kept when it costs something.
	for who: String in Allies.LIST:
		if Allies.sworn(who):
			_late.append([2.5 + 3.5 * _late.size(), who])


func _step_up() -> void:
	_rival_in = true
	_loose(_rival)
	Sound.play("alarm", -7.0)
	Interactable.hud(self).banner("Thorgrim öne çıktı", "Korunmayı vuruş gelirken başlat, sonra bitir")
	Interactable.hud(self).bark(_rival, "Açılın! Bunu ben alırım!", 3.0)


func _arrive(who: String) -> void:
	var d: Dictionary = Allies.LIST[who]
	var silver := who == "Arnkel"
	var f := _fighter("Arnkel'in adamı" if silver else "Kark", "norse", _spot(1.4 if silver else 2.8, 15.5),
		{"tunic": d["look"]["tunic"], "trim": d["look"]["trim"], "hair": Color(0.42, 0.28, 0.15), "beard": 0.9, "helmet": true, "armor": 1} if silver else FOLK["Kark"][1], "axe" if silver else "spear")
	f.yields = true
	f.health = 110.0
	f.full_health = 110.0
	f.power = 12.0 * _edge()
	f.speed = 5.2
	_friends.append(f)
	f.set_physics_process(true)
	Sound.play("alarm", -8.0)
	Interactable.hud(self).banner("%s yeminini tuttu" % who, "Silfrvik'ten bir savaşçı yetişti" if silver else "Kark zıpkınıyla koşuyor")


## The sand takes the fallen after a while, so the shore never fills up.
func _bury(f: Fighter) -> void:
	f.set_meta("gone", true)
	var tw := f.create_tween()
	tw.tween_interval(9.0)
	tw.tween_property(f, "position:y", f.position.y - 0.7, 2.5)
	tw.tween_callback(f.hide)


## Back to the ships.
func _way(from: Vector2) -> Vector2:
	return (Vector2(LANES[0] if from.x > -15.5 else LANES[1], 30.0) - from).normalized()


func _win() -> void:
	var hud := Interactable.hud(self)
	var hero := _hero()
	_late.clear()
	_kneel(_rival)
	Sound.play("clang0", -2.0)
	_still()
	for f: Fighter in _foes:
		if _up(f):
			if f.has_meta("who"):
				_kneel(f)
			else:
				_run_off(f)
	hud.toast("Thorgrim diz çöktü")
	await get_tree().create_timer(1.3).timeout
	hero.set_enabled(false)
	hud.solemn = true
	_look(_rival, 1.9)
	await _converse("king:fate", "Thorgrim Karayelken", "Dizlerinin üstünde")
	var end: String = Hero.flags.get("king_fate", "")
	if end == "killed":
		_rival.rig.play("Death01")
		Sound.play("hit1", 0.0)
		hero.shake(0.6)
	elif end == "sworn":
		_rival.rig.play("Idle")
		Sound.play("cheer", -5.0)
	await get_tree().create_timer(1.9).timeout
	await Curtain.close(1.0)
	_forget()
	for who: String in _stood:
		if Folk.PEOPLE.has(who):
			Folk.deed("stood_by", who)
	_clear()
	var lines: Array = [{
		"sworn": "Thorgrim halkaya elini koydu. Kara yelken indi, katlandı, omuzda salona taşındı.",
		"exiled": "Küçük bir kayık ufukta nokta oldu. İki büyük gemi kıyıda kaldı.",
		"killed": "Onu kendi yelkenine sardılar. Deniz o gün hiç ses çıkarmadı."}.get(end, "")]
	lines.append("O akşam üç köy aynı kapıdan girdi. Kimse nereye oturacağını sormadı.")
	await Curtain.tell(lines)
	await _crown(end)
	if not _hurt.is_empty():
		await Curtain.tell(["%s senin için yaralandı. Sıcak süt iyi gelir." % _names(_hurt)])
	await _morning("Fiyordun kralı", "Davalar, şölenler ve seferler seni bekliyor")


## In the hall, before three villages. Begins and ends with the curtain down.
func _crown(end: String) -> void:
	var hud := Interactable.hud(self)
	var hero := _hero()
	var seat: HighSeat = get_node("../HighSeat")
	seat._busy = true
	GameClock.time_of_day = 0.72
	GameClock.time_changed.emit(0.72)
	seat._clear()
	seat._put("Halvard", Vector3(1.4, 0.24, -6.75), PI, "Idle")
	for who: String in Allies.LIST:
		var big := who == "Arnkel"
		seat.add_guest(who, Allies.LIST[who]["look"], Vector3(1.05, 1.03, 1.05) if big else Vector3.ONE, Vector3(-0.95 if big else 0.95, 0, -4.2), -0.22 if big else 0.22)
	if end == "sworn":
		seat.add_guest("Thorgrim", LOOK, Vector3(1.1, 1.07, 1.1), Vector3(-2.3, 0, -3.4), -0.5)
	var others: Array = Folk.everyone().filter(func(w: String) -> bool: return w != "Halvard" and not Folk.is_ill(w))
	for i in mini(others.size(), 5):
		var s := 1.0 if i % 2 == 0 else -1.0
		seat._put(others[i], Vector3(s * 3.30, 0, -3.3 + i / 2 * 1.5 + (1.5 if s < 0.0 else 0.0)), s * PI * 0.5, "Sitting_Idle")
	hero.set_enabled(true)
	seat._take_seat()
	hero.set_enabled(false)
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	seat._view(Vector3(-0.5, 2.5, -0.9), Vector3(0.1, 1.1, -6.2))
	await Curtain.open(1.0)
	await _say("Halvard", "Kırk kış bir köy saydım. Bu akşam üç köy sayıyorum.", 3.4)
	seat._face("Arnkel")
	await _say("Arnkel", "Halvard beni kapıya oturtmuştu. Sen kıyıda yanımda durdun. Silfrvik'in gemileri senindir.", 4.2)
	seat._face("Gro")
	await _say("Gro", "Kuzgunlar bu sabah sustu. Bir baş arıyorlardı, buldular. Hrafney evet diyor.", 4.0)
	if end == "sworn":
		seat._face("Thorgrim")
		await _say("Thorgrim", "Denizde kral olmaz derdim. Yanılmışım. Bir kere.", 3.0)
	await Curtain.close(0.5)
	hud.hold_title = true
	Hero.flags["king"] = true
	Hero.flags["king_since"] = GameClock.day
	hero.dress()
	seat._take_seat()
	hero.set_enabled(false)
	for who: String in seat._sides:
		if seat._sides[who].clip == "Idle_Talking":
			seat._sides[who].clip = "Idle"
	await Curtain.tell(["Halvard altın halkayı ateşin üstünden üç kez geçirdi. Sonra başına koydu. Hâlâ sıcaktı."])
	seat._view(Vector3(0.55, 1.62, -4.75), Vector3(0.0, 1.30, HighSeat.SEAT.z))
	await Curtain.open(0.8)
	Sound.play("cheer", -3.0)
	for i in 5:
		get_tree().create_timer(i * 0.3).timeout.connect(Sound.play.bind("clang%d" % (i % 2), -7.0))
	hud.caption("Üç köy", Story.fill("Kral {name}! Kral {name}!"), 3.8)
	# A clear look at the crown first, then the words over it.
	await get_tree().create_timer(4.2).timeout
	seat._view(Vector3(-0.5, 2.5, -0.9), Vector3(0.1, 1.1, -6.2))
	hud.hold_title = false
	Fame.add_player_fame(60)
	Folk.deed("crowned")
	await get_tree().create_timer(3.2).timeout
	Hero.write("Üç köy bana kral dedi. Babam tarla sürerdi. Tacı başıma koyduklarında onun ellerini düşündüm.")
	await _say("Halvard", "Şimdi asıl iş başlıyor. Yarın biri koyununu kaybeder, kapına gelir.", 3.6)
	await Curtain.close(1.0)
	seat._clear()
	seat._busy = false
	hero.leave_pose = Callable()
	hero.stand()


## He takes what he can carry and goes; the seat stays, and so does the grudge.
func _lose() -> void:
	var hero := _hero()
	_late.clear()
	_still()
	for f: Fighter in _foes + [_rival] as Array[Fighter]:
		if _up(f):
			f.set_physics_process(false)
			f.rig.play("Idle")
	Sound.play("fail", -3.0)
	await get_tree().create_timer(2.2).timeout
	hero.set_enabled(false)
	await Curtain.close(1.0)
	_forget()
	Hero.flags["king_next"] = GameClock.day + AGAIN
	Hero.flags["king_lost"] = true
	var gold := mini(Inventory.get_amount("gold") / 2, 80)
	Inventory.add("gold", -gold)
	Folk.lose_food(10)
	for who: String in _stood:
		if Folk.PEOPLE.has(who):
			Folk.deed("stood_by", who)
	Fame.add_player_fame(-10)
	Hero.write("Thorgrim Karayelken beni kıyıda yere serdi. Ambarı boşaltıp gitti. Geri gelecek.")
	_clear()
	hero.recover()
	Hero.health = 50.0
	await Curtain.tell(["Kum. Tuz. Kara bir çizme.", "Arnkel'in gemileri burnu dönünce Thorgrim'in adamları küreğe koştu. Giderken %s ve ambardan on öğün aldılar." % ("%d altın" % gold if gold > 0 else "bulduklarını")])
	await _morning("Kıyı yandı, köy duruyor", "Thorgrim %d gün sonra yeniden gelecek. Hazırlan" % (AGAIN + DAYS))


func _clear() -> void:
	super()
	_rival = null
	_aboard.clear()
	_waves.clear()
	for s: Node3D in _ships:
		s.queue_free()
	_ships.clear()
	_sync_stakes()
