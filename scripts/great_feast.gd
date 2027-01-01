class_name GreatFeast
extends Node3D

## The night the neighbours come: where they sit, what they are given, what
## is drunk to, how Steinar is answered, and whether an oath comes of it.

signal _talked()

const SPOTS := {"right": Vector3(-1.42, 0.24, -6.75), "fire": Vector3(-3.30, 0, 0.2), "door": Vector3(3.30, 0, 3.7)}
const SECOND := {"fire": Vector3(3.30, 0, 0.2), "door": Vector3(-3.30, 0, 3.7)}

var _busy := false
var _rites: Node3D
var _seat: Node3D
var _guests: Dictionary = {}
var _score: Dictionary = {}
var _taken: Dictionary = {}
var _chair: Node3D
var _hud: Node


func _ready() -> void:
	add_to_group("great_feast")
	position = Rites.HALL
	_rites = get_node("../Rites")
	_seat = get_node("../HighSeat")


## A carved stool by the high seat, for the one who is honoured.
func _build_chair() -> Node3D:
	var kit := MeshKit.new()
	var dark := Mats.textured("planks", Color(0.5, 0.43, 0.38))
	kit.box(dark, Transform3D(Basis(), Vector3(0, 0.43, 0)), Vector3(0.62, 0.08, 0.5))
	for x: float in [-0.26, 0.26]:
		kit.beam(dark, Vector3(x, 0, 0.2), Vector3(x, 0.42, 0.2), 0.07)
		kit.tube(dark, [Vector3(x, 0, -0.24), Vector3(x, 1.0, -0.28), Vector3(x, 1.14, -0.22)], [0.045, 0.04, 0.02], 7)
	kit.box(dark, Transform3D(Basis(), Vector3(0, 0.82, -0.27)), Vector3(0.5, 0.34, 0.05))
	kit.box(Mats.textured("fur", Color(0.60, 0.46, 0.34)), Transform3D(Basis(), Vector3(0, 0.48, 0.02)), Vector3(0.56, 0.05, 0.46))
	return Mats.instance(kit.commit())


func begin() -> void:
	var here := Allies.waiting()
	if _busy or here.is_empty() or not Allies.fed():
		return
	_busy = true
	_rites._busy = true
	_hud = Interactable.hud(self)
	var hero := _hero()
	_hud.close_panel()
	hero.set_enabled(false)
	await Curtain.close(1.0)
	GameClock.time_of_day = 0.80
	GameClock.time_changed.emit(0.80)
	GameClock.set_process(false)
	_fill(here)
	_seat._take_seat()
	hero.set_enabled(false)
	_hud.solemn = true
	_hold()
	_seat._view(Vector3(-0.5, 2.5, -0.9), Vector3(0.1, 1.1, -6.2))
	await Curtain.tell(["Boynuz iki kez çaldı. İskeleye köyün tanımadığı bir yelken yanaştı.", "%s salonun eşiğinde durdu. Bütün başlar döndü." % " ile ".join(here)])
	await Curtain.open(1.0)
	_tally()
	await _say("Halvard", "Sağındaki yer onur yeridir, ateşin başı sıcaktır, kapı yanı soğuk. Misafirini iyi dinlediysen gerisi kolay.", 5.2)
	for who: String in here:
		await _ask(who, "seat", who, ":right" if _taken.values().has("right") else "")
	await Curtain.close(0.5)
	for who: String in here:
		_sit(who)
	_seat._view(Vector3(0.0, 2.7, 3.4), Vector3(0, 0.9, -5.0))
	await Curtain.open(0.6)
	Sound.play("cheer", -12.0)
	await get_tree().create_timer(1.8).timeout
	for who: String in here:
		_hero_view()
		await _ask(who, "gift", "Halvard", "")
	# One cup for the whole hall: each hears it their own way.
	_hero_view()
	var cup := await _choose("ally:%s:cup" % here[0], "Halvard")
	Sound.play("cheer", -7.0)
	for who: String in here:
		await _react(who, "cup", cup)
	if _actor("Steinar") and Uprising.fate() == "":
		var target: String = here[0]
		_close(_actor("Steinar"))
		var said := await _choose("ally:%s:hush" % target, "Steinar")
		if said != "laugh":
			Fame.add_steinar_fame(-3.0)
		await _react(target, "hush", said)
		for who: String in here:
			if who != target:
				_gain(who, -1 if said == "laugh" else 1)
	else:
		for who: String in here:
			_gain(who, 1)
	for who: String in here:
		await _part(who)
	await _finish(here)


# --- One guest at a time ------------------------------------------------

func _ask(who: String, step: String, speaker: String, more: String) -> void:
	if step == "seat":
		_close(_guests[who])
	var pick := await _choose("ally:%s:%s%s" % [who, step, more], speaker)
	if step == "seat":
		_taken[who] = pick
	await _react(who, step, pick)


func _react(who: String, step: String, pick: String) -> void:
	_close(_guests[who])
	var worth := Allies.worth(who, step, pick)
	_gain(who, worth)
	Sound.play("quest" if worth >= 2 else "fail" if worth < 0 else "talk", -9.0)
	await _say(who, Allies.answer(who, step, pick))


func _gain(who: String, by: int) -> void:
	_score[who] += by
	_tally()


func _tally() -> void:
	var parts: Array = []
	var low := 99
	for who: String in _score:
		parts.append("%s: %s" % [who, Allies.feeling(_score[who])])
		low = mini(low, _score[who])
	_hud.set_count("  ·  ".join(parts), clampf(float(low) / Allies.TRIBUTE, 0.0, 1.0) * 100.0)


## The oath, or a goodbye.
func _part(who: String) -> void:
	var l: Dictionary = Allies.LIST[who]
	var end := "calm" if _score[who] >= Allies.SOUR else "sour"
	var words: String = l[end]
	_close(_guests[who])
	if _score[who] >= Allies.OATH:
		match await _choose("ally:%s:oath" % who, who):
			"oath":
				end = "oath"
				words = l["swear"]
			"tribute":
				end = "tribute" if _score[who] >= Allies.TRIBUTE else "calm"
				words = l["pay"] if end == "tribute" else l["refuse"]
			_:
				end = "calm"
				words = l["wait"]
	Hero.flags["pact_" + l["flag"]] = end
	Hero.flags["host_" + who] = GameClock.day
	Hero.flags.erase("summon_" + who)
	if end in ["oath", "tribute"]:
		# They rise and swear before the high seat.
		var a: Actor = _guests[who]
		var was := [a.position, a.rotation.y]
		await Curtain.close(0.4)
		a.position = Vector3(0, 0, -5.0)
		a.rotation.y = 0.0
		a.clip = "Idle_Talking"
		_seat._view(Vector3(-1.25, 1.75, -2.5), Vector3(0.15, 1.15, -6.0))
		await Curtain.open(0.5)
		Sound.play("clang0", -8.0)
		await _say(who, words)
		Sound.play("cheer", -5.0)
		Folk.deed("allied")
		Fame.add_player_fame(15)
		Hero.write("%s salonumda halkaya el koydu. %s artık dostum." % [who, l["at"]])
		_hud.banner(l["at"], "Yemin edildi  ·  +15 Şöhret")
		await get_tree().create_timer(3.2).timeout
		await Curtain.close(0.4)
		a.position = was[0]
		a.rotation.y = was[1]
		a.clip = "Sitting_Idle"
		_hero_view()
		await Curtain.open(0.4)
		return
	Sound.play("talk" if end == "calm" else "fail", -7.0)
	await _say(who, words)
	if end == "sour":
		Folk.deed("guest_shamed")
		Hero.write("%s soframdan dargın kalktı." % who)


## The talk is over; the feast itself goes on until the hero leaves.
func _finish(here: Array) -> void:
	await Curtain.close(0.8)
	_hud.set_count("", 0.0)
	_hud.solemn = false
	Inventory.add("meat", -Allies.MEAT)
	Inventory.add("wheat", -Allies.WHEAT)
	Hero.flags["feast_day"] = GameClock.day
	Folk.deed("feast")
	Hero.food = 100.0
	Hero.health = Hero.MAX_HEALTH
	for who: String in here:
		if Allies.pact(who) == "sour":
			_rites._seats.erase(_guests[who])
			_guests[who].queue_free()
	for who: String in ["Sigrid", "Gunnar"]:
		if _actor(who):
			_actor(who).clip = "Dance"
	_guests.clear()
	var hero := _hero()
	hero.camera.make_current()
	get_tree().call_group("menu", "close_panel")
	get_tree().call_group("menu", "resume_control")
	_rites._feasting = true
	_rites._busy = false
	_busy = false
	hero.set_enabled(true)
	SaveGame.save()
	await Curtain.open(1.0)


# --- People and views ---------------------------------------------------

func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _actor(who: String) -> Actor:
	return _rites._party.get_node_or_null(who)


func _fill(here: Array) -> void:
	_guests.clear()
	_score.clear()
	_taken.clear()
	# The places a guest may be given stay free.
	_rites._fill_hall([SPOTS["fire"], SPOTS["door"], SECOND["fire"], SECOND["door"]])
	_chair = _build_chair()
	_chair.position = SPOTS["right"]
	_rites._party.add_child(_chair)
	for who: String in ["Sigrid", "Gunnar"]:
		if _actor(who):
			_actor(who).clip = "Idle"
	if _actor("Halvard"):
		_actor("Halvard").position = Vector3(1.4, 0.24, -6.75)
		_actor("Halvard")._yaw = PI
		_actor("Halvard").rotation.y = PI
	for i in here.size():
		var a := Actor.of(Allies.LIST[here[i]]["look"], Vector3(1.05, 1.03, 1.05) if here[i] == "Arnkel" else Vector3.ONE)
		a.name = here[i]
		a.position = Vector3(0.0 if here.size() == 1 else -0.8 + i * 1.6, 0, -4.2)
		a.rotation.y = 0.0 if here.size() == 1 else -0.2 + i * 0.4
		_rites._party.add_child(a)
		_rites._seats.append(a)
		_guests[here[i]] = a
		_score[here[i]] = Allies.before(here[i])


func _sit(who: String) -> void:
	var a: Actor = _guests[who]
	var at: String = _taken[who]
	var spot: Vector3 = SPOTS[at]
	for other: String in _guests:
		if other != who and _guests[other].position == spot:
			spot = SECOND[at]
	a.position = spot
	a.rotation.y = PI if at == "right" else signf(spot.x) * PI * 0.5
	a.clip = "Sitting_Idle"


func _hero_view() -> void:
	_seat._view(Vector3(0.0, 1.85, -2.7), Vector3(0, 1.2, HighSeat.SEAT.z))


## Close on a face, from whichever way it looks.
func _close(a: Actor) -> void:
	for who: String in _guests:
		var g: Actor = _guests[who]
		if g.clip.begins_with("Sitting"):
			g.clip = "Sitting_Talking" if g == a else "Sitting_Idle"
		else:
			g.clip = "Idle_Talking" if g == a else "Idle"
	var ahead := Basis(Vector3.UP, a.rotation.y) * Vector3.FORWARD
	var sitting := a.clip.begins_with("Sitting")
	var head := a.position + Vector3.UP * (1.18 if sitting else 1.5)
	var off := ahead.cross(Vector3.UP) * 0.7
	if a.position.x < 0.0 and sitting:
		off = -off
	_seat._view(head + ahead * 2.1 + off + Vector3.UP * 0.12, head - Vector3.UP * 0.16)


func _hold() -> void:
	get_tree().call_group("touch_controls", "set_playing", false)


func _choose(path: String, speaker: String) -> String:
	Hero.flags.erase("host")
	var title: String = Allies.LIST[speaker]["role"] if Allies.LIST.has(speaker) else get_node("../" + speaker).npc_title
	_hud.converse(path, speaker, title, null, func() -> void: _talked.emit.call_deferred())
	await _talked
	_hero().set_enabled(false)
	_hold()
	var pick: String = Hero.flags.get("host", "")
	Hero.flags.erase("host")
	return pick


func _say(who: String, text: String, time := 0.0) -> void:
	text = Story.fill(text)
	if time <= 0.0:
		time = 1.8 + text.length() * 0.035
	_hud.caption(who, text, time)
	await get_tree().create_timer(time + 0.2).timeout
