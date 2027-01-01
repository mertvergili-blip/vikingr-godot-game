class_name Uprising
extends Node3D

## A bitter village gives Steinar an ear. First come whispers and strangers at
## his door, which leaves days to win people back. If nobody does, he comes by
## night, and only those who are warm to the hero stand with them.

signal _talked()

## Nights between the first whisper and the blow.
const DAYS := 3
const ANGRY := -2.0
const CALM := 0.0
## Days of peace after he has backed down.
const REST := 8
const BRIBE := 60
const FIELD := Vector3(0, -1, 27)
## Steinar, his men, those who stand with the hero: twelve with the hero.
const HIRED := 4
const TRAITORS := 2
const FRIENDS := 4
## How many come at once; the others follow when these thin out.
const FIRST := 3
const LOYAL := 5.0
const SOUR := -6.0
## Who can hold a weapon, and which one.
const ARMS := {"Bjorn": "axe", "Halvard": "sword", "Freydis": "axe", "Gunnar": "spear", "Toke": "axe", "Kenneth": "spear", "Sigrid": "spear"}
const YARD := Vector3(-22, -7.5, 2.4)
const WHISPERS := [
	"Steinar'ın kapısında yabancı bir at var. Terli, uzaktan gelmiş",
	"Gece Steinar'ın evinde ışık sönmedi. Kapı üç kez çalındı",
	"Biri Björn'e dört balta bileyletmek istemiş. Parası peşinmiş",
	"Köpekler susmuyor. Bu gece bir şey olacak",
]
const STANDS := {
	"Bjorn": "Çekicim hafif geldi, baltayı aldım.",
	"Halvard": "Yaşlıyım. Ama bu koltuk için hâlâ ayağa kalkarım.",
	"Freydis": "Aynı gemideyiz, {name}. Karada da.",
	"Gunnar": "Mızrağım bugün geyiğe değil.",
	"Toke": "Evimi sen kurdun. Yıktırmam.",
	"Kenneth": "Kıyıda bana el uzattın. Şimdi sıra bende.",
	"Sigrid": "Ocağı söndürdüm, geldim. Çabuk bitsin.",
}
const CRIES := ["Kalkan kaldır!", "Köy için!", "Arkana bak!", "Geri basma!", "Bu gece biter bu iş!"]

## True from the horn to the morning; other trouble waits that long.
static var raging := false

var _terrain: Node
var _tick := 0.5
var _cry := 6.0
var _fighting := false
var _rival: Fighter
var _foes: Array[Fighter] = []
var _friends: Array[Fighter] = []
var _hurt: Array[String] = []
var _turned: Array[String] = []
var _stood: Array[String] = []
var _late: Array = []
var _shown := ""
var _held: Array[Fighter] = []
var _hold := 0.0
## Seconds until Steinar joins in whatever happens; below zero once he has.
var _wait := 0.0
var _strangers: Array[Node3D] = []
var _hidden: Array[Node3D] = []
var _cam := Camera3D.new()
var _glow := OmniLight3D.new()


func _ready() -> void:
	add_to_group("uprising")
	raging = false
	_terrain = get_node("../Terrain")
	_cam.fov = 38.0
	_cam.far = 900.0
	add_child(_cam)
	# Someone off to the side holds a torch: faces have to be read.
	_glow.light_color = Color(1.0, 0.72, 0.45)
	_glow.omni_range = 5.0
	_glow.light_energy = 1.1
	_glow.position = Vector3(0.9, 0.5, 0.2)
	_glow.visible = false
	_cam.add_child(_glow)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


# --- The plot ---------------------------------------------------------------

## What became of Steinar: "", "spared", "exiled" or "killed".
static func fate() -> String:
	return Hero.flags.get("steinar_fate", "")


static func plotting() -> bool:
	return Hero.has("chief") and Hero.flags.has("plot_day") and fate() == ""


static func nights_left() -> int:
	return maxi(int(Hero.flags.get("plot_day", 0)) + DAYS - GameClock.day, 0)


static func tonight() -> bool:
	return plotting() and nights_left() == 0


## Bought off for now: nobody gathers yet.
static func waiting() -> bool:
	return plotting() and int(Hero.flags["plot_day"]) > GameClock.day


## The village's own people who would stand with the hero tonight.
static func loyal() -> Array:
	var out: Array = ARMS.keys().filter(func(w: String) -> bool: return Folk.here(w) and not Folk.is_ill(w) and Folk.bond(w) >= LOYAL)
	out.sort_custom(func(a: String, b: String) -> bool: return Folk.bond(a) > Folk.bond(b))
	return out.slice(0, FRIENDS)


static func traitors() -> Array:
	var out: Array = ARMS.keys().filter(func(w: String) -> bool: return w != "Halvard" and Folk.here(w) and not Folk.is_ill(w) and Folk.bond(w) <= SOUR)
	out.sort_custom(func(a: String, b: String) -> bool: return Folk.bond(a) < Folk.bond(b))
	return out.slice(0, TRAITORS)


## Whoever likes the hero best brings the warning.
static func herald() -> String:
	var best := ""
	for who: String in Folk.everyone():
		if who != "Steinar" and not Folk.PEOPLE[who].has("small") and who != "Ulf" and not Folk.is_ill(who) and (best == "" or Folk.bond(who) > Folk.bond(best)):
			best = who
	return best


static func pending(who: String) -> String:
	if not plotting() or waiting() or raging:
		return ""
	if who == "Steinar" and not Hero.has("plot_talked"):
		return "plot:talk"
	if who != "Steinar" and not Hero.has("plot_warned") and who == herald():
		return "plot:warn"
	return ""


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if not plotting() or raging:
		return out
	if waiting():
		out.append("Steinar altınını aldı, bekliyor. Köyü yatıştır")
	elif tonight():
		out.append("Bu gece Steinar geliyor. Hazır ol")
	else:
		out.append("Steinar adam topluyor  ·  %d gece. Köyü yatıştır" % nights_left())
	return out


func goal() -> Array:
	if not plotting() or waiting() or raging or Hero.has("plot_warned") or Indoors.holds(_hero().global_position):
		return []
	var who := herald()
	return [get_node_or_null("../" + who), "%s seni arıyor" % Folk.label(who)] if who != "" else []


## On the high seat: what was taken can be given back, once.
static func seat_rows() -> Array:
	if not plotting() or Hero.has("plot_back"):
		return []
	return [{"icon": "gold", "title": "Payı geri ver  ·  %d altın" % _give_back(), "detail": "Köy yumuşar. Steinar'ın sözü boşa düşer",
		"buttons": [["Dağıt", Inventory.get_amount("gold") >= _give_back(), give_back]]}]


static func _give_back() -> int:
	return Folk.mouths() * 4


static func give_back() -> void:
	if Hero.has("plot_back") or Inventory.get_amount("gold") < _give_back():
		return
	Inventory.add("gold", -_give_back())
	Hero.flags["plot_back"] = true
	Folk.soften("share_heavy", 5)
	Folk.deed("share_back")
	Hero.write("Topladığım payı kapı kapı geri dağıttım. Kimse teşekkür etmedi ama kapılar açıktı.")
	Sound.play("coin", -4.0)
	SaveGame.request()


## From the talk with Steinar.
static func settle(how: String) -> void:
	Hero.flags["plot_day"] = GameClock.day + GameClock.SEASON_DAYS if how == "paid" else GameClock.day - DAYS
	if how == "paid":
		Hero.flags.erase("plot_told")
	SaveGame.request()


static func _forget() -> void:
	for key: String in ["plot_day", "plot_told", "plot_talked", "plot_warned", "plot_back", "men_bought"]:
		Hero.flags.erase(key)


func _process(delta: float) -> void:
	if _fighting:
		_watch_fight(delta)
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active:
		return
	_tick = 1.0
	_sync_rival()
	if raging or Journey.away():
		return
	_sync_strangers()
	if not Hero.has("chief") or fate() != "":
		return
	if not plotting():
		if HighSeat.temper() < ANGRY and GameClock.day >= int(Hero.flags.get("plot_next", 0)) and GameClock.day >= int(Hero.flags.get("chief_day", 0)) + 3:
			Hero.flags["plot_day"] = GameClock.day
			SaveGame.request()
		return
	if HighSeat.temper() >= CALM:
		_fizzle()
		return
	_whisper()
	if tonight() and GameClock.time_of_day > 0.84 and _can_begin():
		begin()


func _whisper() -> void:
	var n := mini(GameClock.day - int(Hero.flags["plot_day"]), WHISPERS.size() - 1)
	if n < 0 or n <= int(Hero.flags.get("plot_told", -1)):
		return
	Hero.flags["plot_told"] = n
	Folk._tell(WHISPERS[n])
	SaveGame.request()


func _fizzle() -> void:
	_forget()
	Hero.flags["plot_next"] = GameClock.day + REST
	Fame.add_player_fame(6)
	Fame.add_steinar_fame(-15.0)
	Hero.write("Steinar adam toplamıştı. Köy arkasından gitmedi. Atlar geldikleri yoldan döndü.")
	Interactable.hud(self).banner("Ayaklanma söndü", "Yabancı atlar gitti. Steinar kapısında tek başına  ·  +6 Şöhret")
	Sound.play("quest", -5.0)
	SaveGame.request()


## Not in the middle of something else.
func _can_begin() -> bool:
	var hero := _hero()
	var hud := Interactable.hud(self)
	if not hero.enabled or hero.beaten or hero.boat or hero.arena.z > 0.0 or hud.talking() or hud.solemn or Curtain.is_closed():
		return false
	for b: Node3D in hero._foes():
		if b.is_alive() and b.global_position.distance_to(hero.global_position) < 50.0 and (b.angry() if b is Predator else b.state != Fighter.State.POST):
			return false
	return true


## Gone from the village, or back in it: his node stays, others look for it.
func _sync_rival() -> void:
	var n := get_node_or_null("../Steinar")
	if n and not raging and n.visible != Folk.here("Steinar") and not _hidden.has(n) and (not Folk.here("Steinar") or n.position.y < -50.0):
		_show_npc(n, Folk.here("Steinar"))


func _show_npc(n: Node3D, on: bool) -> void:
	n.visible = on
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	n.position.y = _terrain.get_height(n.position.x, n.position.z) if on else -60.0


const MEN := [
	{"tunic": Color(0.30, 0.27, 0.22), "trim": Color(0.24, 0.20, 0.16), "hair": Color(0.20, 0.14, 0.09), "beard": 1.1, "long_hair": true, "fur": true, "armor": 1},
	{"tunic": Color(0.25, 0.19, 0.17), "trim": Color(0.40, 0.34, 0.26), "hair": Color(0.50, 0.30, 0.14), "beard": 1.4, "braid": true, "helmet": true},
	{"tunic": Color(0.19, 0.22, 0.24), "trim": Color(0.34, 0.33, 0.30), "hair": Color(0.32, 0.25, 0.18), "beard": 0.6, "hood": true},
	{"tunic": Color(0.33, 0.25, 0.15), "trim": Color(0.20, 0.17, 0.14), "hair": Color(0.12, 0.09, 0.07), "beard": 0.9, "helmet": true, "armor": 1},
]
const MEN_SAY := ["Yolcuyum. Steinar'ın misafiriyim. Hepsi bu.", "Köyünüz güzelmiş. Koltuğu da öyle diyorlar.", "Bana bakma. Ben sadece parasını alırım."]


## One more stranger in his yard for every day of whispers.
func _sync_strangers() -> void:
	var want := clampi(GameClock.day - int(Hero.flags["plot_day"]) + 1, 0, 3) if plotting() else 0
	while _strangers.size() > want:
		var gone: Node3D = _strangers.pop_back()
		gone.queue_free()
	while _strangers.size() < want:
		var i := _strangers.size()
		var n: Node3D = load("res://scenes/npc.tscn").instantiate()
		n.name = "Yabanci%d" % (i + 1)
		n.terrain_path = NodePath("../Terrain")
		n.npc_name = "Yabancı"
		n.npc_title = "Steinar'ın misafiri"
		n.day_zone = YARD
		n.night_zone = YARD
		n.outfit = MEN[i]
		n.dialogue_lines = Array([MEN_SAY[i]], TYPE_STRING, "", null)
		get_parent().add_child(n)
		n._rig.wear_sword()
		_strangers.append(n)


# --- Words ------------------------------------------------------------------

static func _names(list: Array) -> String:
	var said: Array = list.map(func(w: String) -> String: return Folk.label(w))
	return said[0] if said.size() == 1 else ", ".join(said.slice(0, -1)) + " ve " + said[-1]


static func _count() -> String:
	var with := loyal()
	var against := traitors()
	var out := "Bu gece olsa yanında %s durur." % _names(with) if not with.is_empty() else "Bu gece olsa yanında kimse durmaz."
	if not against.is_empty():
		out += " Ama %s onunla birlikte gelir." % _names(against)
	var men: Array = Allies.LIST.keys().filter(Allies.sworn)
	if not men.is_empty():
		out += " Yeminliler de boruyu duyar."
	return out


static func tree(id: String) -> Dictionary:
	match id.trim_prefix("plot:"):
		"warn":
			var end := ["Sağ ol. Bunu duymamış ol.", "", {"flag": "plot_warned"}]
			return {
				"start": {"t": "Dur. Yüksek sesle konuşma. Steinar adam topluyor, {name}. Paralı, yabancı. Köy sana kırgın, o da bunu biliyor.", "c": [
					["Nasıl durdururum?", "how", {}], ["Kim benimle?", "who", {}], ["Gelsin. Bekliyorum.", "come", {}]]},
				"how": {"t": "Köy arkanda olursa kimse onun peşinden gelmez. Aldığın payı yüksek koltuktan geri dağıt. Kapılara git, armağan götür. Bir de sofra kur.", "c": [["Kim benimle?", "who", {}], end]},
				"who": {"t": _count(), "c": [["Nasıl durdururum?", "how", {}], end]},
				"come": {"t": "Gelecek. O gece kimin gönlünü aldıysan yanında onu bulursun. Başkasını değil.", "c": [["Kim benimle?", "who", {}], end]}}
		"talk":
			return {
				"start": {"t": "Reis. Ta kapıma kadar geldin. Misafirlerimi mi merak ettin?", "c": [
					["Derdin ne, Steinar?", "why", {}],
					["Bu kese senin. Adamlarını gönder. %d altın." % BRIBE, "paid", {"gold": -BRIBE, "honor": -1, "plot": "paid", "flag": "plot_talked", "saga": "Steinar'a susması için altın verdim. Bir mevsim susacak."}, {"gold": BRIBE}],
					["[Cesaret] Bekletme beni. Bu gece gel.", "dare", {"might": 1, "plot": "tonight", "flag": "plot_talked", "saga": "Steinar'ın kapısına gidip onu o geceye çağırdım."}],
					["Yolumun üstündeydin.", "", {}]]},
				"why": {"t": "Derdim sensin. Sen payı sayarken ben kapıları saydım. Yarısı sana kapanmış. Gerisi de uykuda.", "c": [
					["Bu kese senin. Adamlarını gönder. %d altın." % BRIBE, "paid", {"gold": -BRIBE, "honor": -1, "plot": "paid", "flag": "plot_talked", "saga": "Steinar'a susması için altın verdim. Bir mevsim susacak."}, {"gold": BRIBE}],
					["[Cesaret] Bekletme beni. Bu gece gel.", "dare", {"might": 1, "plot": "tonight", "flag": "plot_talked", "saga": "Steinar'ın kapısına gidip onu o geceye çağırdım."}],
					["O kapıları yeniden açacağım.", "", {"flag": "plot_talked"}]]},
				"paid": {"t": "Altmış. Demek koltuğun fiyatı bu. Peki. Bir mevsim beklerim. Sonra yeniden sayarım.", "c": [["Say.", "", {}]]},
				"dare": {"t": "...Bunu iki şahit duydu. Karanlık çökünce, meydanda. Uyumaya kalkma.", "c": [["Uyumam.", "", {}]]}}
		"horn":
			return {
				"start": {"t": "Köy ayakta, {name}! Koltuktan in, kimse ölmesin. Halvard'ın pelerinini ateşe at, yürü git!", "c": [
					["Koltuk burada. Gel de al.", "", {"might": 1}],
					["Bu köyde kardeş kanı istemiyorum. Kılıcını indir.", "blood", {"honor": 1}],
					["[Kurnazlık] Siz ikiniz! Ne verdiyse iki katı. 30 altın.", "buy", {"gold": -30, "cunning": 1, "flag": "men_bought"}, {"gold": 30}]]},
				"blood": {"t": "Kardeş mi? Babam öldüğünde neredeydi bu kardeşler? Yürüyün!", "c": [["O halde gel.", "", {}]]},
				"buy": {"t": "Nereye?! Dönün! ...Köpekler. Bana onlar lazım değil. Yürüyün!", "c": [["İki kişi eksildin, Steinar.", "", {}]]}}
		"fate":
			return {
				"start": {"t": "Bitir. Bütün köy bakıyor. Ben senin yerinde olsam bir an durmazdım.", "c": [
					["Kalk. Kılıcını bana ver, evine dön.", "", {"honor": 3, "fame": 12, "steinar_fate": "spared", "saga": "Steinar diz çökmüştü. Elimi uzattım. Koltuğun dört bacağı olduğunu o söylemişti. Biri de merhametmiş."}],
					["Şafakta gemiye bin. Bir daha dönme.", "", {"fame": 14, "steinar_fate": "exiled", "saga": "Steinar'ı denize sürdüm. Şafakta küreğin sesi uzun süre kesilmedi."}],
					["[Kılıcını kaldır]", "", {"might": 2, "honor": -3, "fame": 8, "steinar_fate": "killed", "saga": "Steinar diz çökmüştü. Kılıcı kaldırdım. Köy sustu, hâlâ susuyor."}]]}}
		"feast":
			# The same feast without Steinar's boast.
			var calm: Dictionary = Tales.TREES["feast"].duplicate(true)
			calm["boast"]["t"] = "Şimdi övünme sırası! Kural belli: Söylediğini yapmış ol ya da yapacağına ant iç. Eskiden biri hep önce kalkardı. Bu gece sıra sende, {name}."
			calm["boast"]["c"] = [
				["Ben bu köyün çatısıyım.", "roof", {"honor": 2, "fame": 3, "saga": "Şölende 'çatınızım' dedim. Salon sustu, sonra masalara vurdu."}],
				["Bu kapıdan içeri düşman girmedi, girmeyecek!", "roof", {"might": 2, "fame": 3, "saga": "Şölende kapıyı bekleyeceğime ant içtim."}]]
			return calm
	return {}


# --- The night --------------------------------------------------------------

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
	GameClock.time_of_day = 0.9
	GameClock.time_changed.emit(0.9)
	hud.clear_alert()
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	Hero.health = Hero.MAX_HEALTH
	_muster()
	if hero.leave_pose.is_valid():
		hero.leave_pose = Callable()
	hero.stand()
	hero.place(_ground(Vector2(0, 6.4)) + Vector3.UP * 0.1, 0.0)
	await Curtain.tell(["Bir boru sesi. Sonra köpekler. Sonra köpekler de sustu.", "Meydanda meşaleler var. Steinar eve girmeni beklememiş."])
	_look(_rival, 2.6)
	await Curtain.open(0.9)
	await _converse("plot:horn", "Steinar", "Kılıcı elinde")
	if Hero.has("men_bought"):
		for i in 2:
			_run_off(_foes.pop_back())
	if _friends.is_empty():
		await _say("Köy", "Kapılar kapalı. Kimse çıkmadı.", 2.6)
	for f: Fighter in _friends.slice(0, 2):
		_look(f, 2.1)
		await _say(f.fighter_name, Story.fill(STANDS[f.get_meta("who")]), 2.4)
	hero.camera.make_current()
	_glow.visible = false
	hud.solemn = false
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	hero.set_enabled(true)
	hero.arena = FIELD
	hero._arm(true)
	hud.banner("Ayaklanma", "Steinar'ı yere ser" if _friends.is_empty() else "%s yanında" % _names(_friends.map(func(f: Fighter) -> String: return f.get_meta("who"))))
	hud.set_goal(_rival, "Steinar")
	_shown = ""
	for f: Fighter in _friends + _foes:
		f.set_physics_process(true)
		f.alert(false)
	# He lets others bleed first: three come on, the rest hold back with him.
	_held.assign(_foes.slice(FIRST))
	for f: Fighter in _held + [_rival] as Array[Fighter]:
		f.set_physics_process(false)
		f.remove_from_group("saxon")
	_hold = 14.0
	_wait = 40.0
	_late = []
	for who: String in Allies.LIST:
		if Allies.sworn(who) and _friends.size() + _late.size() < FRIENDS + 1:
			_late.append([11.0 + 6.0 * _late.size(), who])
	_fighting = true


func _spot(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	for i in 12:
		if Paths.current == null or not Paths.current.ready_to_use or Paths.current.is_free(p):
			break
		p = Vector2(x, z) + Vector2.from_angle(i * 1.9) * (0.5 + i * 0.12)
	return _ground(p) + Vector3.UP * 0.05


func _fighter(called: String, side: String, at: Vector3, look: Dictionary, arm: String) -> Fighter:
	var f := Fighter.new()
	f.side = side
	f.fighter_name = called
	f.outfit = look
	f.weapon = arm
	f.position = at
	f.rotation.y = PI if side == "saxon" else 0.0
	add_child(f)
	f.set_physics_process(false)
	f.rig.play("Sword_Idle")
	return f


## A villager steps out armed, with their own face.
func _rouse(who: String, side: String, at: Vector3) -> Fighter:
	var n: Node3D = get_node("../" + who)
	var look: Dictionary = n.outfit.duplicate()
	look["hair"] = Folk.greyed(n.outfit["hair"], Folk.age(who))
	look["years"] = Folk.age(who) / 5 * 5
	var f := _fighter(n.npc_name, side, at, look, ARMS.get(who, "sword"))
	f.rig.scale = n.build
	f.set_meta("who", who)
	f.set_meta("tall", 1.62 * n.build.y)
	# Nobody of the village dies by the hand of another tonight.
	f.yields = true
	return f


func _muster() -> void:
	for n: Node3D in _strangers:
		n.queue_free()
	_strangers.clear()
	for b: Node3D in get_tree().get_nodes_in_group("beast"):
		if b.kind == "wolf" and not Hero.has("wolf_hunt"):
			b.queue_free()
	var with := loyal()
	var against := traitors()
	_hurt.clear()
	_turned.assign(against)
	_stood.assign(with)
	_rival = _rouse("Steinar", "saxon", _spot(0, -6.0))
	_rival.champion = "Steinar"
	_rival.health = 190.0
	_rival.full_health = 190.0
	_rival.power = 12.0
	_rival.defence = 0.5
	_rival.enraged.connect(func() -> void:
		Sound.play("grunt", 2.0)
		Interactable.hud(self).bark(_rival, "Bu koltuk benim hakkımdı!", 3.0))
	_foes.clear()
	_friends.clear()
	var xs := [-3.4, 3.4, -6.4, 1.8, -1.9, 4.9]
	for who: String in against:
		var f := _rouse(who, "saxon", _spot(xs[_foes.size()], -7.2))
		f.power = 6.5
		_foes.append(f)
	for i in HIRED:
		var f := _fighter("Paralı asker", "saxon", _spot(xs[_foes.size()], -7.2), MEN[i], ["axe", "spear", "sword", "axe"][i])
		f.health = 62.0
		f.full_health = 62.0
		f.defence = 0.3
		f.power = 7.0
		f.shield_color = Color(0.30, 0.27, 0.24)
		_foes.append(f)
	var near := [-1.8, 1.8, -3.5, 3.5]
	for who: String in with:
		var f := _rouse(who, "norse", _spot(near[_friends.size()], 6.0))
		f.health = 130.0
		f.full_health = 130.0
		f.power = 11.0
		f.speed = 4.8
		_friends.append(f)
	_hidden.clear()
	for n: Node3D in get_tree().get_nodes_in_group("villager"):
		if n.get_parent() == get_parent() and not n.is_queued_for_deletion() and n.visible:
			if n.get("_theft"):
				n._theft = 0
			_show_npc(n, false)
			_hidden.append(n)


func _look(f: Fighter, back: float) -> void:
	var head := f.global_position + Vector3.UP * float(f.get_meta("tall", 1.62))
	var out := Vector3(-sin(f.rotation.y), 0, -cos(f.rotation.y))
	# The one who kneels looks up at whoever stands over him.
	var low := 0.42 if f.has_meta("head") else 0.0
	_cam.look_at_from_position(head + out * back + out.cross(Vector3.UP) * 0.8 + Vector3.UP * (0.05 - low), head - Vector3.UP * (0.42 + low))
	_cam.make_current()
	_glow.visible = true
	if low > 0.0:
		f.rig.gaze = _cam.global_position


func _converse(id: String, who: String, role: String, focus: Node3D = null) -> void:
	Interactable.hud(self).converse(id, who, role, focus, func() -> void: _talked.emit.call_deferred())
	await _talked
	_hero().set_enabled(false)
	get_tree().call_group("touch_controls", "set_playing", false)


func _say(who: String, text: String, time: float) -> void:
	Interactable.hud(self).caption(who, text, time)
	await get_tree().create_timer(time + 0.3).timeout


static func _up(f: Fighter) -> bool:
	return is_instance_valid(f) and f.is_alive() and f.is_in_group(f.side)


func _watch_fight(delta: float) -> void:
	var hud := Interactable.hud(self)
	if _hero().beaten:
		_fighting = false
		_lose()
		return
	for f: Fighter in _friends + _foes:
		if _up(f) and f.yields and f.health < f.full_health * 0.22:
			_kneel(f)
			if f.side == "norse":
				if f.has_meta("who"):
					_hurt.append(f.get_meta("who"))
				hud.toast("%s yaralandı, geri çekildi" % f.fighter_name)
			else:
				hud.toast("%s silahını bıraktı" % f.fighter_name)
	var left := _foes.filter(_up).size()
	if not _held.is_empty():
		_hold -= delta
		if left <= 1 or _hold <= 0.0 or _held.any(func(f: Fighter) -> bool: return f.health < f.full_health):
			for f: Fighter in _held:
				_loose(f)
			_held.clear()
			left = _foes.filter(_up).size()
			hud.toast("Arkadakiler de geliyor!")
			Sound.play("alarm", -8.0)
	left += _held.size()
	if _wait >= 0.0:
		_wait -= delta
		_rival.look_at(_hero().global_position * Vector3(1, 0, 1) + Vector3.UP * _rival.global_position.y)
		if left <= 1 or _rival.health < _rival.full_health:
			_wait = -1.0
		if _wait < 0.0:
			_step_up()
	else:
		hud.set_champion("Steinar", _rival.health / _rival.full_health)
	var rows := "%d" % left
	if rows != _shown:
		_shown = rows
		hud.set_mission("Ayaklanma", [["Steinar'ı yere ser", false], ["Adamları: %d kaldı" % left if left > 0 else "Adamları bitti", left == 0]])
		hud.set_goal(_rival, "Steinar")
	for e: Array in _late.duplicate():
		e[0] -= delta
		if e[0] <= 0.0:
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


func _loose(f: Fighter) -> void:
	f.add_to_group(f.side)
	f.set_physics_process(true)
	f.alert(false)


func _step_up() -> void:
	_loose(_rival)
	Sound.play("alarm", -7.0)
	Interactable.hud(self).banner("Steinar öne çıktı", "Korunmayı vuruş gelirken başlat, sonra bitir")
	Interactable.hud(self).bark(_rival, "Çekilin! O benim!", 3.0)


func _kneel(f: Fighter) -> void:
	f.set_physics_process(false)
	f.remove_from_group(f.side)
	f.collision_layer = 0
	f._mark.text = ""
	f.rig.guard = 0.0
	f.rig.cut = ""
	f.rig.thrust = 0.0
	f.rig.play("Crouch_Idle")
	f.set_meta("head", 1.05)


## Oaths are kept: a neighbour's man comes running up from the shore.
func _arrive(who: String) -> void:
	var d: Dictionary = Allies.LIST[who]
	var f := _fighter("%s'in adamı" % who if who == "Arnkel" else "%s'nun adamı" % who, "norse", _spot(2.0 + _friends.size() * 0.8, 13.5),
		{"tunic": d["look"]["tunic"], "trim": d["look"]["trim"], "hair": Color(0.42, 0.28, 0.15), "beard": 0.9, "helmet": true, "armor": 1}, "axe" if who == "Arnkel" else "spear")
	f.yields = true
	f.health = 90.0
	f.full_health = 90.0
	f.power = 12.0
	f.speed = 5.2
	_friends.append(f)
	f.set_physics_process(true)
	Sound.play("alarm", -8.0)
	Interactable.hud(self).banner("%s yeminini tuttu" % who, "Kıyıdan biri koşarak geliyor")


## Away into the dark, by the shortest way out of the light.
func _run_off(f: Fighter) -> void:
	if not is_instance_valid(f):
		return
	f.set_physics_process(false)
	f.remove_from_group(f.side)
	f.collision_layer = 0
	f._mark.text = ""
	f.rig.guard = 0.0
	f.rig.cut = ""
	var from := Vector2(f.global_position.x, f.global_position.z)
	var way := Vector2(-1.0, -0.25).normalized() if from.x < 0.0 else Vector2(1.0, 0.35).normalized()
	f.rotation.y = atan2(-way.x, -way.y)
	f.rig.travel("Jog_Fwd", 5.0)
	var tw := f.create_tween()
	tw.tween_method(func(d: float) -> void: f.global_position = _ground(from + way * d), 0.0, 20.0, 4.0)
	tw.tween_callback(f.queue_free)


func _still() -> void:
	Sound.battle = false
	var hud := Interactable.hud(self)
	hud.set_champion("", 0.0)
	for f: Fighter in _friends:
		if _up(f):
			f.set_physics_process(false)
			f.rig.guard = 0.0
			f.rig.cut = ""
			f.rig.play("Idle")


func _win() -> void:
	var hud := Interactable.hud(self)
	var hero := _hero()
	_late.clear()
	_kneel(_rival)
	Sound.play("clang0", -2.0)
	_still()
	for f: Fighter in _foes:
		if _up(f) or _held.has(f):
			if f.has_meta("who"):
				_kneel(f)
			else:
				_run_off(f)
	_held.clear()
	hud.toast("Steinar diz çöktü")
	await get_tree().create_timer(1.3).timeout
	hero.set_enabled(false)
	hud.solemn = true
	_look(_rival, 1.9)
	await _converse("plot:fate", "Steinar", "Dizlerinin üstünde")
	var end := fate()
	if end == "killed":
		_rival.rig.play("Death01")
		Sound.play("hit1", 0.0)
		hero.shake(0.6)
	elif end == "spared":
		_rival.rig.play("Idle")
		Sound.play("cheer", -5.0)
	await get_tree().create_timer(1.9).timeout
	await Curtain.close(1.0)
	_pay_out(end)
	_clear()
	var lines: Array = {
		"spared": ["Steinar kılıcını iki eliyle uzattı. Kimse gülmedi.", "Sabah evinin önünü süpürüyordu. Yanından geçince başını eğdi."],
		"exiled": ["Şafakta bir kayık. İçinde bir adam, bir sandık, bir kürek.", "Kıyıda el sallayan olmadı. Denizde başka reisler de var, dedi Halvard. Onu dinleyecek reisler."],
		"killed": ["Köy onu dikili taşların yanına gömdü. Kimse konuşmadı.", "O günden sonra sen geçince sesler değil, nefesler kesiliyor."],
	}[end]
	if not _hurt.is_empty():
		lines.append("%s senin için yaralandı. Sıcak süt iyi gelir." % _names(_hurt))
	await Curtain.tell(lines)
	await _morning("Ayaklanma bitti", {"spared": "Steinar artık sana kılıç çekmez", "exiled": "Steinar köyden sürüldü", "killed": "Steinar öldü. Köy bunu unutmayacak"}[end])


func _pay_out(end: String) -> void:
	_forget()
	Hero.flags["uprising_won"] = GameClock.day
	Folk.soften("share_heavy", 4)
	Folk.deed("steinar_" + end)
	for who: String in _stood:
		Folk.deed("stood_by", who)
	for who: String in _turned:
		Folk.deed("mercy", who)
	if end == "killed":
		Folk._bury("Steinar", "senin kılıcın")
	elif end == "exiled":
		Inventory.add("gold", 30)
		Folk._tell("Steinar'ın sandığından 30 altın köye kaldı, köy sana verdi")


## The seat is lost but not for good: the thing decides again.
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
	for key: String in ["chief", "share_season", "uprising_won"]:
		Hero.flags.erase(key)
	for who: String in Allies.LIST:
		Hero.flags.erase("summon_" + who)
	Hero.flags["council_next"] = GameClock.day + 1 + Council.WAIT
	Hero.flags["plot_next"] = GameClock.day + REST
	Hero.flags["share"] = "fair"
	# Anger has had its night; what is left can be mended before the thing.
	Folk.soften("share_heavy", 8)
	for who: String in _stood:
		Folk.deed("stood_by", who)
	Fame.add_player_fame(maxi(Council.FAME - Fame.player_fame, -15))
	Hero.write("Steinar gece geldi ve beni yere serdi. Halvard araya girdi. Koltuk boş, pelerin yine onda.")
	_clear()
	hero.recover()
	Hero.health = 50.0
	await Curtain.tell(["Toprak. Meşaleler. Steinar'ın çizmesi.", "Halvard araya girdi: 'Yeter! Koltuk gece kılıçla alınmaz. Kimin oturacağını meclis söyler.'", "Pelerini omuzlarından aldılar. Üç gün sonra yeniden sorulacak."])
	await _morning("Koltuk boş", "Köyün gönlünü al. Meclis %d gün sonra" % Council.WAIT)


func _clear() -> void:
	_glow.visible = false
	for f: Node in get_children():
		if f is Fighter:
			f.queue_free()
	_foes.clear()
	_friends.clear()
	_rival = null
	for n: Node3D in _hidden:
		if is_instance_valid(n):
			_show_npc(n, n.name != "Steinar" or Folk.here("Steinar"))
	_hidden.clear()
	var hero := _hero()
	hero.arena = Vector3.ZERO
	hero._arm(false)
	hero.dress()
	Interactable.hud(self).end_mission()


func _morning(title: String, sub: String) -> void:
	var hud := Interactable.hud(self)
	var hero := _hero()
	GameClock.day += 1
	GameClock.time_of_day = 0.29
	GameClock.time_changed.emit(0.29)
	Folk.catch_up()
	for who: String in _hurt:
		if Folk.here(who):
			Folk.ill[who] = 0
	hero.place(_ground(Vector2(0, 6.4)) + Vector3.UP * 0.1, 0.0)
	hero.camera.make_current()
	hud.solemn = false
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	GameClock.set_process(true)
	hero.set_enabled(true)
	raging = false
	SaveGame.save()
	await Curtain.open(1.2)
	hud.banner(title, sub)
