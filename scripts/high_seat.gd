class_name HighSeat
extends Node3D

## The chief's day: hearing cases from the high seat and naming the share
## every household gives when the season turns.

signal _talked()

const SEAT := Vector3(0, 0.34, -Interior.HL + 1.42)
const FRONT := Vector3(0, 0.1, -Interior.HL + 3.3)
## Days between cases.
const EVERY := 3
## name, gold a head, meals the store gains or loses, what it does.
const SHARES := {
	"light": ["Hafif pay", 1, 8, "Ambara 8 öğün kalır. Köy sever"],
	"fair": ["Hakça pay", 2, 0, "Kimse sevinmez, kimse küsmez"],
	"heavy": ["Ağır pay", 5, -10, "Ambardan 10 öğün eksilir. Köy küser, Steinar güçlenir"],
}

var npc_name := "Yüksek koltuk"
var npc_title := ""
var _busy := false
var _tick := 0.5
var _court := Node3D.new()
var _cam := Camera3D.new()
var _sides: Dictionary = {}


func _ready() -> void:
	add_to_group("high_seat")
	position = Rites.HALL
	add_child(_court)
	_cam.fov = 36.0
	_cam.far = 26.0
	add_child(_cam)
	SaveGame.loaded.connect(_on_loaded)


## A save made on the seat must not wake up inside its boards.
func _on_loaded() -> void:
	var hero := _hero()
	hero.leave_pose = Callable()
	if hero.global_position.distance_to(global_position + SEAT) < 1.6:
		hero.stand()
		hero.place(global_position + FRONT, 0.0)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active or not Hero.has("chief"):
		return
	_tick = 1.0
	_gather_share()
	_bear_fruit()


# --- The village's temper -----------------------------------------------

## How warmly the grown villagers think of their chief, Steinar aside.
static func temper() -> float:
	var sum := 0.0
	var n := 0
	for who: String in Folk.everyone():
		if who != "Steinar" and not Folk.PEOPLE[who].has("small"):
			sum += Folk.bond(who)
			n += 1
	return sum / maxi(n, 1)


static func temper_word() -> String:
	var t := temper()
	return "Köy arkanda" if t >= 8.0 else "Köy sakin" if t >= 0.0 else "Köy homurdanıyor" if t >= -5.0 else "Köy küskün"


# --- The share ----------------------------------------------------------

static func share() -> String:
	return Hero.flags.get("share", "fair")


static func _season_no() -> int:
	return (GameClock.day + GameClock.FIRST) / GameClock.SEASON_DAYS


## Gold one collection brings. A bitter village hides half of what it has.
static func takings(kind: String) -> int:
	var gold: int = Folk.mouths() * int(SHARES[kind][1])
	return gold / 2 if temper() < -5.0 else gold


func _gather_share() -> void:
	var now := _season_no()
	if not Hero.flags.has("share_season"):
		Hero.flags["share_season"] = now
	while int(Hero.flags["share_season"]) < now:
		Hero.flags["share_season"] = int(Hero.flags["share_season"]) + 1
		_collect()
		Allies.send_goods()
		Kingdom.send_goods()


func _collect() -> void:
	var kind := share()
	var gold := takings(kind)
	Inventory.add("gold", gold)
	var meals: int = SHARES[kind][2]
	if meals > 0:
		Folk.gift_of_freyr(meals)
	elif meals < 0:
		Folk.lose_food(-meals)
	if kind == "heavy":
		Folk.deed("share_heavy")
		Fame.add_steinar_fame(6.0)
	else:
		Folk.soften("share_heavy", 3)
		if kind == "light":
			Folk.deed("share_light")
	Folk._tell("%s toplandı: %d altın.%s" % [SHARES[kind][0], gold, {"light": " Kapılar sana açık.", "fair": "", "heavy": " Kimse gözüne bakmadı."}[kind]])


func _name_share(kind: String) -> void:
	Hero.flags["share"] = kind
	Sound.play("talk", -6.0)
	SaveGame.request()


# --- On the seat --------------------------------------------------------

func sit_down() -> void:
	if _busy:
		return
	var hero := _hero()
	if await hero.sit_down(global_position + SEAT, PI, [global_position + FRONT]):
		hero.leave_pose = rise
	elif not hero.enabled or hero.seated or hero.global_position.distance_to(global_position + SEAT) > 3.5:
		return
	else:
		_take_seat()
	npc_title = temper_word()
	Interactable.hud(self).open_panel(self)


func _take_seat() -> void:
	var hero := _hero()
	hero.place(global_position + SEAT, 0.0)
	hero.sit(global_position + SEAT, PI)
	hero.leave_pose = rise


func rise() -> void:
	var hero := _hero()
	hero.leave_pose = Callable()
	hero.get_up(global_position + FRONT)


func panel_text() -> String:
	var t := temper()
	var mood := "Ocağın başında adın gülerek anılıyor." if t >= 8.0 else "Köy işinde gücünde." if t >= 0.0 else "Sen geçince sesler kısılıyor." if t >= -5.0 else "Kapılar kapanıyor. Mallarını senden saklıyorlar."
	return "%s Pay her mevsimin ilk günü toplanır: %d gün kaldı." % [mood, GameClock.days_to_next_season()]


func panel_closed() -> void:
	pass


static func due() -> bool:
	return Hero.has("chief") and GameClock.day >= int(Hero.flags.get("case_day", 0)) and Cases.next() != ""


static func daylight() -> bool:
	return GameClock.time_of_day > 0.27 and GameClock.time_of_day < 0.77


func services() -> Array:
	var out: Array = []
	var id := Cases.next()
	if due():
		var c: Dictionary = Cases.LIST[id]
		out.append({"icon": "hide", "title": "Dava: %s ile %s" % [Folk.label(c["a"]), Folk.label(c["b"])],
			"detail": "Kapıda bekliyorlar" if daylight() else "Gece dava görülmez. Sabah gel", "buttons": [["Dinle", daylight(), hear]]})
	else:
		var left := int(Hero.flags.get("case_day", 0)) - GameClock.day
		out.append({"icon": "hide", "title": "Bekleyen dava yok", "detail": "Sıradaki %d gün sonra" % left if left > 0 else "", "buttons": []})
	for kind: String in SHARES:
		var on := share() == kind
		out.append({"icon": "gold", "title": "%s  ·  %d altın" % [SHARES[kind][0], takings(kind)], "detail": SHARES[kind][3],
			"buttons": [["Seçili" if on else "Seç", not on, _name_share.bind(kind)]]})
	out = Kingdom.seat_rows() + Uprising.seat_rows() + out
	out.append_array(get_node("../Rites").feast_rows())
	return out


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if due():
		out.append("Salonda bir dava bekliyor: yüksek koltuğa otur" if daylight() else "Sabah salonda bir dava görülecek")
	return out


func goal() -> Array:
	if not Allies.waiting().is_empty() and Allies.fed() and not Indoors.holds(_hero().global_position):
		return [get_node("../Rites").door, "Misafirler"]
	if not due() or not daylight() or Indoors.holds(_hero().global_position):
		return []
	return [get_node("../Rites").door, "Reisin salonu"]


static func bark() -> String:
	var heavy := share() == "heavy" and int(Hero.flags.get("share_season", 0)) > 0
	if temper() < 0.0:
		return ["Reis geçiyor. Keseni sakla.", "Halvard zamanında böyle değildi.", "Koltuk yükseldikçe köy küçülüyor."].pick_random()
	if heavy:
		return ["Payın ağır, reis. Sırtımız yoruldu.", "Ambarın dibini gördüm bugün."].pick_random()
	return ["Davayı iyi dinledin diyorlar.", "Salonun kapısı açık, içimiz rahat."].pick_random() if not Hero.flags.get("cases_done", []).is_empty() else ""


# --- A case -------------------------------------------------------------

func hear() -> void:
	if _busy or not due():
		return
	_busy = true
	var id := Cases.next()
	var c: Dictionary = Cases.LIST[id]
	var hud := Interactable.hud(self)
	var hero := _hero()
	hud.close_panel()
	hero.set_enabled(false)
	Hero.flags.erase("case_truth")
	Hero.flags.erase("ruling")
	await Curtain.close(0.8)
	GameClock.set_process(false)
	_fill(c)
	_take_seat()
	hero.set_enabled(false)
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	_view(Vector3(-0.5, 2.5, -0.9), Vector3(0.1, 1.1, -6.2))
	await Curtain.tell(["Kapı açıldı. Salon sustu. " + c["told"]])
	await Curtain.open(0.9)
	await _say("Halvard", "%s ile %s karşında, reis. Her birine tek soru sor. Sonra söz senin." % [Folk.label(c["a"]), Folk.label(c["b"])], 4.0)
	for side: String in ["a", "b"]:
		_face(c[side])
		await _talk("case:%s:%s" % [id, side], c[side])
	_view(Vector3(0.0, 1.85, -2.7), Vector3(0, 1.2, SEAT.z))
	await _talk("case:%s:rule" % id, "Halvard")
	var i := int(Hero.flags.get("ruling", 0))
	var r: Dictionary = c["rule"][i]
	Sound.play("quest" if r.get("truth", false) else "clang0", -8.0)
	for side: String in ["a", "b"]:
		_face(c[side])
		await _say(c[side], r["s" + side], 2.2 + r["s" + side].length() * 0.03)
	_settle(id, i)
	await Curtain.close(0.8)
	_clear()
	hud.solemn = false
	GameClock.time_of_day = minf(GameClock.time_of_day + 0.05, 0.9)
	GameClock.set_process(true)
	hero.camera.make_current()
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	hero.set_enabled(true)
	_busy = false
	SaveGame.save()
	await Curtain.open(0.8)
	hud.toast("%s  ·  sıradaki dava %d gün sonra" % [temper_word(), EVERY])


## What is remembered of it, and what will come of it.
func _settle(id: String, i: int) -> void:
	var c: Dictionary = Cases.LIST[id]
	var r: Dictionary = c["rule"][i]
	for side: String in ["a", "b"]:
		if Folk.PEOPLE.has(c[side]):
			Folk.deed(Cases.DEEDS[r[side]], c[side])
	if r.has("bribe"):
		Folk.deed("bribed")
	var done: Array = Hero.flags.get("cases_done", [])
	done.erase(id)
	done.append(id)
	Hero.flags["cases_done"] = done
	Hero.flags["case_day"] = GameClock.day + EVERY
	if r.has("later"):
		var later: Array = Hero.flags.get("case_later", [])
		later.append([GameClock.day + 2, id, i])
		Hero.flags["case_later"] = later
	Hero.flags.erase("case_truth")
	Hero.flags.erase("ruling")
	Hero.write("%s ile %s davasını gördüm. Sözüm: \"%s\"" % [Folk.label(c["a"]), Folk.label(c["b"]), r["t"].get_slice("] ", r["t"].get_slice_count("] ") - 1)])


func _bear_fruit() -> void:
	if _busy:
		return
	var left: Array = []
	for e: Array in Hero.flags.get("case_later", []):
		if GameClock.day < int(e[0]) or not Cases.LIST.has(e[1]):
			left.append(e)
			continue
		var r: Dictionary = Cases.LIST[e[1]]["rule"][int(e[2])]
		if r.has("after") and Folk.here(r["after"][1]):
			Folk.deed(Cases.DEEDS[r["after"][0]], r["after"][1])
		for res: String in r.get("after_goods", {}):
			Inventory.add(res, r["after_goods"][res])
		Folk._tell(r["later"])
	Hero.flags["case_later"] = left


# --- People in the hall -------------------------------------------------

func _put(who: String, at: Vector3, yaw: float, clip: String) -> void:
	if Kingdom.FOLK.has(who):
		var k: Array = Kingdom.FOLK[who]
		add_guest(who, k[1], Vector3.ONE * float(k[2]), at, yaw)
		return
	var n := get_node_or_null("../" + who)
	if n == null:
		return
	var a := Actor.double(n)
	a.name = who
	a.clip = clip
	a.position = at
	a.rotation.y = yaw
	_court.add_child(a)
	_sides[who] = a


## Someone who has no place of their own in this village.
func add_guest(who: String, look: Dictionary, build: Vector3, at: Vector3, yaw: float) -> void:
	var a := Actor.of(look, build, 1.62 * build.y)
	a.name = who
	a.position = at
	a.rotation.y = yaw
	_court.add_child(a)
	_sides[who] = a


func _fill(c: Dictionary) -> void:
	_clear()
	_put(c["a"], Vector3(-0.85, 0, -4.2), -0.22, "Idle")
	_put(c["b"], Vector3(0.85, 0, -4.2), 0.22, "Idle")
	_put("Halvard", Vector3(1.4, 0.24, -6.75), PI, "Idle")
	var others: Array = Folk.everyone().filter(func(w: String) -> bool: return not _sides.has(w) and not Folk.is_ill(w))
	for i in mini(others.size(), 5):
		var s := -1.0 if i % 2 == 0 else 1.0
		_put(others[i], Vector3(s * 3.30, 0, -3.3 + i / 2 * 1.5), s * PI * 0.5, "Sitting_Idle")


func _clear() -> void:
	_sides.clear()
	for a in _court.get_children():
		_court.remove_child(a)
		a.queue_free()


func _view(from: Vector3, at: Vector3) -> void:
	_cam.look_at_from_position(global_position + from, global_position + at)
	_cam.make_current()


## Close on one of them, seen from beside the seat.
func _face(who: String) -> void:
	for w: String in _sides:
		if w in ["Halvard", who] or _sides[w].clip == "Idle_Talking":
			_sides[w].clip = "Idle_Talking" if w == who else "Idle"
	look_on(_sides[who])


func look_on(a: Actor) -> void:
	var head: Vector3 = a.position + Vector3.UP * (float(a.get_meta("tall", 1.62)) - 0.12)
	_view(head + Vector3(-a.position.x * 0.45, 0.10, -2.35), head - Vector3.UP * 0.16)


func _talk(tree: String, who: String) -> void:
	var n: Node3D = get_node_or_null("../" + who)
	Interactable.hud(self).converse(tree, n.npc_name if n else who, n.npc_title if n else Kingdom.FOLK[who][0], null, func() -> void: _talked.emit.call_deferred())
	await _talked
	_hero().set_enabled(false)
	get_tree().call_group("touch_controls", "set_playing", false)


func _say(who: String, text: String, time: float) -> void:
	Interactable.hud(self).caption(Folk.label(who), Story.fill(text), time)
	await get_tree().create_timer(time + 0.3).timeout
