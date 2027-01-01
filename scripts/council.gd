class_name Council
extends Node3D

## The thing at the standing stones: Halvard lays down his seat, the hero
## speaks, Steinar answers, and seven people say yes or no. Nothing is left to
## chance: a vote is what that person remembers plus what was said today.

signal _talked()

const STONES := Vector2(28, -10)
const FAME := 120
const NEEDED := 4
## Days until the village comes together again after a refusal.
const WAIT := 3
## A heart this warm votes yes.
const WARM := 8.0
const LEADERS := ["Halvard", "Bjorn", "Audur", "Freydis"]
## Two of the common folk also have a voice: the first two who are alive.
const FOLK := ["Torstein", "Ragnhild", "Gunnar", "Sigrid", "Kenneth"]
## Which words each of them likes to hear.
const LEANS := {"Halvard": "honor", "Bjorn": "might", "Audur": "honor", "Freydis": "might", "Torstein": "cunning",
	"Ragnhild": "honor", "Gunnar": "might", "Sigrid": "cunning", "Kenneth": "honor", "Steinar": ""}
const CLOAK := Color(0.40, 0.05, 0.035)

const YES := {
	"Halvard": "Koltuğu ben bırakıyorum, kime bırakacağımı da biliyorum. Evet.",
	"Bjorn": "Demirci az konuşur. Evet.",
	"Audur": "Ateşler söyledi, ben de söylüyorum. Evet.",
	"Freydis": "Aynı gemideyiz. Evet!",
}
const NO := {
	"Halvard": "Seni ben çağırdım ama içim rahat değil. Hayır.",
	"Bjorn": "Seni daha tartamadım. Hayır.",
	"Audur": "Taşlar sustu. Ben de susarım. Hayır.",
	"Freydis": "Bana hiç omuz vermedin. Hayır.",
}

var _terrain: Node
var _busy := false
var _places: Dictionary = {}
var _court := Node3D.new()
var _cam := Camera3D.new()
var _tick := 0.0


func _ready() -> void:
	add_to_group("council")
	_terrain = get_node("../Terrain")
	_cam.fov = 36.0
	_cam.far = 900.0
	add_child(_cam)
	_build_court()


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active:
		return
	_tick = 1.0
	var old := get_node_or_null("../Halvard")
	if old:
		var was: String = old.npc_name
		old.npc_title = "Eski reis" if Hero.has("chief") else "Reis"
		old.npc_name = "Halvard" if Hero.has("chief") else "Reis Halvard"
		if was != old.npc_name:
			old.prompt_text = "%s ile konuş" % old.npc_name


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


## Hazel poles and a rope: inside them nobody draws a blade.
func _build_court() -> void:
	var kit := MeshKit.new()
	var n := 14
	for i in n:
		# Open to the south, where people walk in.
		if i == 3:
			continue
		var a := _ground(STONES + Vector2.from_angle(i * TAU / n) * 8.4)
		kit.tube(Mats.textured("bark"), [a - Vector3.UP * 0.3, a + Vector3.UP * 1.15], [0.05, 0.035], 6)
		if i == 2:
			continue
		var b := _ground(STONES + Vector2.from_angle((i + 1) * TAU / n) * 8.4)
		kit.tube(Mats.flat(Color(0.62, 0.52, 0.36), 0.9), [a + Vector3.UP, (a + b) * 0.5 + Vector3.UP * 0.78, b + Vector3.UP], [0.02, 0.02, 0.02], 5)
	_court.add_child(Mats.instance(kit.commit()))
	for s: float in [-1.0, 1.0]:
		var b := MarketKit.banner(Color(0.42, 0.06, 0.05) if s < 0.0 else Color(0.10, 0.17, 0.30))
		_court.add_child(b)
		b.position = _ground(STONES + Vector2(s * 3.4, -7.4))
	_court.visible = false
	add_child(_court)


# --- When -------------------------------------------------------------------

## Days until they gather again; 0 when nothing stands in the way.
static func days_left() -> int:
	return maxi(int(Hero.flags.get("council_next", 0)) - GameClock.day, 0)


static func due() -> bool:
	return not QuestManager.is_active() and not Hero.has("chief") and Fame.player_fame >= FAME and days_left() == 0 \
		and GameClock.time_of_day > 0.27 and GameClock.time_of_day < 0.72


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if QuestManager.is_active() or Hero.has("chief"):
		return out
	if days_left() > 0:
		out.append("Meclis %d gün sonra yeniden toplanır. Köylünün gönlünü al" % days_left())
	elif Fame.player_fame < FAME:
		out.append("Meclis için şöhret  %d / %d" % [Fame.player_fame, FAME])
	else:
		out.append("Meclis günü geldi: Halvard'la konuş" if due() else "Meclis gündüz toplanır: sabah Halvard'la konuş")
	return out


# --- Who --------------------------------------------------------------------

static func voters() -> Array:
	var out: Array = LEADERS.duplicate()
	out.append_array(FOLK.filter(func(w: String) -> bool: return Folk.here(w) and not Folk.is_ill(w)).slice(0, 2))
	out.append("Steinar")
	return out


## What they think of the hero before a word is spoken.
static func heart(who: String) -> float:
	var sum := Folk.bond(who)
	match who:
		"Steinar":
			return -99.0
		"Halvard":
			sum += 8.0
		"Bjorn":
			sum += 10.0 if Hero.has("ring_returned") else 0.0
		"Audur":
			sum += 10.0 if Hero.has("dream_done") else 0.0
		"Freydis":
			sum += 10.0 if Perks.allied else 0.0
	return sum


## What the speech and the answer to Steinar are worth to this listener.
static func swayed(who: String, speech: String, answer: String) -> float:
	var sum := 0.0
	var strength: int = {"honor": Hero.honor, "might": Hero.might, "cunning": Hero.cunning}.get(speech, 0)
	if LEANS[who] == speech and speech != "":
		sum += 2.0 + clampf(strength, 0.0, 8.0) * 0.5
	# Fine words from someone known for the opposite.
	if speech == "honor" and Hero.honor < 0:
		sum -= 3.0
	match answer:
		"owned": sum += 1.0
		"denied": sum -= 5.0
		"gave": sum += 3.0
		"boasted": sum += 1.0 if LEANS[who] == "cunning" else -1.0
		"proud": sum += 2.0
		"calm": sum += 1.5 if LEANS[who] == "honor" else 0.5
		"fierce": sum += 2.0 if LEANS[who] == "might" else -0.5
		"sly": sum += 2.0 if LEANS[who] == "cunning" else 0.0
	return sum


static func says_yes(who: String, speech: String, answer: String) -> bool:
	return heart(who) + swayed(who, speech, answer) >= WARM


## Halvard's own count, for the one who asks before the day.
static func reckoning() -> String:
	var sure: Array = []
	var torn: Array = []
	var cold: Array = []
	for who: String in voters():
		if who in ["Halvard", "Steinar"]:
			continue
		var h := heart(who)
		(sure if h >= WARM else torn if h >= 2.0 else cold).append(Folk.label(who))
	var out := ""
	if not sure.is_empty():
		out += "Yanında olan: %s. " % ", ".join(sure)
	if not torn.is_empty():
		out += "İyi bir sözle dönecek olan: %s. " % ", ".join(torn)
	if not cold.is_empty():
		out += "Seni daha tanımayan: %s. " % ", ".join(cold)
	return out + "Steinar'ı hiç sayma."


# --- The day ----------------------------------------------------------------

func convene() -> void:
	if _busy:
		return
	_busy = true
	var hud := Interactable.hud(self)
	var hero := _hero()
	hero.set_enabled(false)
	Hero.flags.erase("speech")
	Hero.flags.erase("answer")
	await Curtain.close(1.0)
	GameClock.set_process(false)
	GameClock.time_of_day = 0.44
	GameClock.time_changed.emit(0.44)
	_gather()
	await Curtain.tell(["Boynuz üç kez çaldı. Köy, taşların arasında toplandı.", "İpin içinde kılıç çekilmez. İpin içinde yalnız söz vardır."])
	hud.solemn = true
	await Curtain.open(1.2)
	await _talk("council_open", "Halvard")
	await _talk(_charge(), "Steinar")
	var yes := await _vote()
	if yes >= NEEDED:
		await Curtain.close(0.9)
		await _crown()
		return
	Hero.flags["council_next"] = GameClock.day + WAIT
	Sound.play("fail", -4.0)
	await _talk("council_lost", "Steinar")
	await Curtain.close(0.9)
	_disperse()
	hud.solemn = false
	if Hero.flags.get("answer", "") == "ring":
		var ring := get_tree().get_first_node_in_group("duel")
		ring.begin(true)
		var won: bool = await ring.decided
		if won:
			# The curtain is still down.
			_gather()
			await _crown()
			return
		_end()
		return
	Hero.write("Meclis toplandı. Evet diyenler yetmedi.")
	hero.place(_ground(STONES + Vector2(0, 9.6)) + Vector3.UP * 0.1, 0.0)
	_end()
	GameClock.set_process(true)
	hero.set_enabled(true)
	SaveGame.save()
	await Curtain.open(1.0)
	hud.toast("Meclis %d gün sonra yeniden toplanır" % WAIT)


func _end() -> void:
	Hero.flags.erase("speech")
	Hero.flags.erase("answer")
	Interactable.hud(self).solemn = false
	_busy = false


## What Steinar has to throw at the hero.
func _charge() -> String:
	if Hero.has("sold_out"):
		return "council_sold"
	if Hero.has("tricked_steinar"):
		return "council_tricked"
	return "council_refused" if Hero.has("refused_gold") else "council_plain"


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _talk(tree: String, who: String) -> void:
	var n: Node3D = get_node("../" + who)
	Interactable.hud(self).converse(tree, n.npc_name, n.npc_title, n, func() -> void: _talked.emit.call_deferred())
	await _talked
	# The talk hands the controls back; not yet.
	_hero().set_enabled(false)


## Voters inside the stones, everyone else behind them.
func _gather() -> void:
	_places.clear()
	_court.visible = true
	var inner := voters()
	var outer: Array = Folk.everyone().filter(func(w: String) -> bool: return not inner.has(w) and not Folk.is_ill(w) and has_node("../" + w))
	# Halvard and Steinar stand out in front, left and right of the altar.
	var ring: Array = inner.filter(func(w: String) -> bool: return not w in ["Halvard", "Steinar"] and has_node("../" + w))
	_stand("Halvard", Vector2(-1.5, -1.0))
	_stand("Steinar", Vector2(1.9, -0.7))
	for i in ring.size():
		_stand(ring[i], Vector2.from_angle(lerpf(-PI * 0.97, -PI * 0.03, float(i) / maxi(ring.size() - 1, 1))) * 3.5)
	for i in outer.size():
		_stand(outer[i], Vector2.from_angle(lerpf(-PI * 1.02, PI * 0.02, (i + 0.5) / outer.size())) * 6.3)
	_hero().place(_ground(STONES + Vector2(0, 2.1)) + Vector3.UP * 0.1, 0.0)


func _stand(who: String, off: Vector2) -> void:
	var n: Node3D = get_node("../" + who)
	_places[who] = n.position
	n.position = _ground(STONES + off)
	n.watching = STONES + Vector2(0, 2.1)
	n.rotation.y = atan2(-(n.watching.x - n.position.x), -(n.watching.y - n.position.z))


func _disperse() -> void:
	_court.visible = false
	for who: String in _places:
		var n := get_node_or_null("../" + who)
		if n:
			n.position = _places[who]
			n.watching = Vector2.INF
			n.cheering = false
	_places.clear()


## One face after another; returns how many said yes.
func _vote() -> int:
	var hud := Interactable.hud(self)
	var speech: String = Hero.flags.get("speech", "")
	var answer: String = Hero.flags.get("answer", "")
	var yes := 0
	var no := 0
	get_tree().call_group("touch_controls", "set_playing", false)
	hud.set_count("Evet 0  ·  Hayır 0", 0.0)
	# The one who never wavers goes first, then the folk, the old chief last.
	var order := voters()
	order.reverse()
	for who: String in order:
		var n: Node3D = get_node("../" + who)
		_look_at(n)
		await get_tree().create_timer(0.55).timeout
		var good := says_yes(who, speech, answer)
		hud.caption(n.npc_name, Story.fill(_words(who, good)), 2.7)
		Sound.play("talk", -6.0)
		await get_tree().create_timer(1.5).timeout
		if good:
			yes += 1
			n.cheering = true
			Sound.play("clang%d" % (yes % 2), -9.0)
		else:
			no += 1
			Sound.play("grunt", -12.0)
		hud.set_count("Evet %d  ·  Hayır %d" % [yes, no], minf(float(yes) / NEEDED, 1.0))
		await get_tree().create_timer(1.35).timeout
	hud.set_count("", 0.0)
	_hero().camera.make_current()
	return yes


## Why, if there is a reason worth saying; then yes or no.
func _words(who: String, good: bool) -> String:
	if who == "Steinar":
		return "Çiftçi çocuğuna mı? Hayır!"
	for m: Array in Folk.known(who):
		if m[1] == good and not "(" in m[0] and m[0] != Folk.DEEDS["met"]["own"]:
			return "%s. %s" % [m[0], "Evet!" if good else "Hayır."]
	if good:
		return YES.get(who, "Bugün iyi konuştun. Evet.")
	return NO.get(who, "Seni daha tanımıyorum. Hayır.")


func _look_at(n: Node3D) -> void:
	var tall: float = n.get_meta("tall", 1.62)
	var out := Vector3(-sin(n.rotation.y), 0, -cos(n.rotation.y))
	var head := n.global_position + Vector3.UP * tall
	_cam.look_at_from_position(head + out * 2.3 + out.cross(Vector3.UP) * 0.7 + Vector3.UP * 0.05, head - Vector3.UP * 0.12)
	_cam.make_current()


# --- The high seat ----------------------------------------------------------

## Begins and ends with the curtain down; everyone is in place.
func _crown() -> void:
	var hud := Interactable.hud(self)
	var hero := _hero()
	hero.set_enabled(false)
	GameClock.set_process(false)
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	for who: String in _places:
		get_node("../" + who).cheering = false
	hud.hold_title = true
	Hero.flags["chief"] = true
	Hero.flags["chief_day"] = GameClock.day
	Hero.flags.erase("council_next")
	hero.place(_ground(STONES + Vector2(0, 2.1)) + Vector3.UP * 0.1, 0.0)
	hero.dress()
	await Curtain.tell(["Halvard pelerinini çıkardı. Omuzları bir anda yaşlandı.", "Kırmızı yün ağırdı. İçinde başka birinin kırk kışı vardı."])
	# From the far side, so that the new cloak and the crowd both show.
	hero.rig.global_rotation.y = 0.0
	var at := hero.global_position
	_cam.look_at_from_position(at + Vector3(1.7, 1.75, -3.1), at + Vector3(-0.1, 1.25, 0))
	_cam.make_current()
	await Curtain.open(1.2)
	await _say("Halvard", "{name}. Baban köyü sayardı. Bundan sonra sen say.", 3.2)
	_cam.look_at_from_position(at + Vector3(2.0, 2.3, 4.4), at + Vector3(-0.2, 2.0, -1.6))
	for who: String in _places:
		if who != "Steinar":
			get_node("../" + who).cheering = true
	Sound.play("cheer", -3.0)
	for i in 4:
		get_tree().create_timer(i * 0.32).timeout.connect(Sound.play.bind("clang%d" % (i % 2), -7.0))
	hud.caption("Köy", Story.fill("Reis {name}! Reis {name}!"), 3.6)
	# The new title is announced by itself.
	hud.hold_title = false
	Fame.add_player_fame(30)
	Folk.deed("chosen")
	await get_tree().create_timer(4.6).timeout
	await _say("Steinar", "Bir koltuk dört bacaklıdır, reis. Saymayı unutma.", 3.0)
	Hero.write("Meclis beni reis seçti. Halvard'ın pelerini artık omuzlarımda.")
	await Curtain.close(1.0)
	_disperse()
	hero.place(_ground(STONES + Vector2(0, 9.6)) + Vector3.UP * 0.1, 0.0)
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	hero.camera.make_current()
	GameClock.set_process(true)
	_end()
	SaveGame.save()
	await Curtain.open(1.2)
	hud.toast("Artık bu köyün reisisin")


func _say(who: String, text: String, time: float) -> void:
	Interactable.hud(self).caption(get_node("../" + who).npc_name, Story.fill(text), time)
	await get_tree().create_timer(time + 0.3).timeout
