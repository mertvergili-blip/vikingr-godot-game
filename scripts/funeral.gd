class_name Funeral
extends Node3D

## The first thing anyone does in the game: lay the shield on the father's
## breast, give the boat to the sea and set it alight with one arrow.

signal _step_done()

const X := -14.0
## How far out the boat lies when the arrow is wanted.
const OUT := 15.0
## Nobody is kept at this longer than it stays moving.
const PATIENCE := 32.0

var _terrain: Node
var _busy := false
## Who lies in the boat when it is not the first father: see Kin.succeed.
var _whose := {}
var _boat: Node3D
var _t := 0.0
var _afloat := false
var _watching := 0.0
var _lit := false
var _places := {}
var _keep := []


func _ready() -> void:
	add_to_group("funeral")
	_terrain = get_node("../Terrain")


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, _terrain.get_height(x, z), z)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


## Runs with the curtain closed and leaves it closed.
func run(whose := {}) -> void:
	_whose = whose
	_busy = true
	Sound.set_mood(self, "mourn")
	# The bow is only lent: nothing of this evening is written down.
	SaveGame.active = false
	var hud := Interactable.hud(self)
	var hero := _hero()
	var s: float = _terrain.shore_z(X)
	GameClock.set_process(false)
	GameClock.time_of_day = 0.775
	GameClock.time_changed.emit(0.775)
	_build(s)
	_gather(s)
	hero.place(_ground(X + 0.3, s - 6.0) + Vector3.UP * 0.1, PI)
	await Curtain.tell(whose.get("lines", ["Baban {father} son seferinden yaralı döndü. Üç gün dayandı.", "Bu akşam bütün köy kıyıda."]))
	hero.look_aside(PI, -0.2)
	await Curtain.open(1.4)
	hero.set_enabled(true)

	_rows(0)
	_say("Halvard", "Kalkanı onundu. Göğsüne sen koy, {name}.", 5.0)
	var breast := _boat.global_transform * Vector3(0, 0, 1.0)
	await _do("Kalkanı göğsüne koy", breast, 0.9, "Interact")
	Sound.play("block", -14.0)
	_shield()
	_rows(1)
	_say("Audur", "Deniz onu tanır. Yolunu sorar, o da söyler.", 4.5)
	await _do("Kayığı it", _boat.global_transform * Vector3(0, 0.3, 2.3), 2.0, "Push")
	_push(s)
	_rows(2)
	await get_tree().create_timer(2.2).timeout
	_say("Halvard", "Yayımı al. Ateşi senin elinden olsun.", 5.0)
	_lend_bow(true)
	hud.toast("Yay'ı basılı tut, kayığa nişan al, bırak" if UI.touch() else "Sağ tuşu basılı tut, kayığa nişan al, bırak")
	_watching = 0.01
	await _step_done
	_watching = 0.0
	await _burn()
	await _end()


## One thing for the hands, and nothing else counts until it is done.
func _do(text: String, at: Vector3, time: float, clip: String) -> void:
	var p := InteractPoint.create(text, 2.1, func() -> void: _step_done.emit.call_deferred(), time, clip)
	add_child(p)
	p.global_position = at
	Interactable.hud(self).set_goal(p, text)
	await _step_done
	p.queue_free()


func _rows(step: int) -> void:
	var all := ["Kalkanı göğsüne koy", "Kayığı denize it", "Yanan oku kayığa at"]
	var rows := []
	for i in mini(step + 1, 3):
		rows.append([all[i], i < step])
	Interactable.hud(self).set_mission(_whose.get("title", "Babanın cenazesi"), rows)
	if step == 2:
		Interactable.hud(self).set_goal(_boat, "Kayık")


func _say(who: String, text: String, time: float) -> void:
	Interactable.hud(self).caption("Björn" if who == "Bjorn" else "Auður" if who == "Audur" else who, Story.fill(text), time)


# --- What lies on the shore -------------------------------------------------

func _build(s: float) -> void:
	_boat = Node3D.new()
	add_child(_boat)
	_boat.add_child(Rowboat.planks(Color(0.86, 0.80, 0.70)))
	# Bow to the sea, keel on the sand.
	_boat.rotation.y = PI
	_boat.global_position = Vector3(X, maxf(_terrain.get_height(X, s - 1.6), 0.0) + 0.05, s - 1.6)
	var kit := MeshKit.new()
	var fur := Mats.textured("fur", Color(0.75, 0.66, 0.56))
	var bark := Mats.textured("bark", Color(1.2, 1.0, 0.85))
	# Kindling under him, and a hide over that.
	for i in 9:
		var z := -1.15 + i * 0.28
		kit.tube(bark, [Vector3(-0.44, 0.13, z), Vector3(0.44, 0.16, z + 0.07)], [0.045, 0.035], 6)
	kit.box(fur, Transform3D(Basis(), Vector3(0, 0.21, 0.05)), Vector3(0.74, 0.07, 2.05), 2)
	_boat.add_child(Mats.instance(kit.commit()))
	var father := CharacterRig.new()
	_boat.add_child(father)
	father.setup(_whose["look"] if _whose.has("look") else {"tunic": Color(0.24, 0.27, 0.33), "trim": Color(0.52, 0.42, 0.24), "hair": Color(0.56, 0.53, 0.49), "beard": 1.3, "long_hair": true, "fur": true, "years": 55})
	# On his back along the keel, head to the bow, arms at his sides.
	father.anim.play("Idle", 0)
	father.anim.seek(0.2, true)
	father.anim.pause()
	father.process_mode = Node.PROCESS_MODE_DISABLED
	father.rotation.x = -PI * 0.5
	father.position = Vector3(0, 0.42, 0.95)
	_boat.add_child(_wall())


## The boat is walked round, not through.
func _wall() -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, 1.4, 3.7)
	cs.shape = box
	cs.position.y = 0.5
	body.add_child(cs)
	# Solid to people, invisible to the camera arm.
	body.collision_layer = 2
	return body


func _shield() -> void:
	var shield := CharacterRig.make_shield(Color(0.45, 0.13, 0.10))
	_boat.add_child(shield)
	shield.rotation = Vector3(-PI * 0.5, 0, 0)
	shield.position = Vector3(0, 0.66, -0.30)


func _push(s: float) -> void:
	Sound.play("splash", -6.0)
	_hero().shake(0.25)
	var tw := _boat.create_tween()
	tw.tween_property(_boat, "position", Vector3(X, 0.0, s + 1.6), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void: _afloat = true)
	tw.tween_property(_boat, "position:z", s + OUT, 6.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


# --- The arrow --------------------------------------------------------------

func _lend_bow(on: bool) -> void:
	if on:
		_keep = [Hero.bow, Hero.arrows]
		Hero.bow = true
		Hero.arrows = 4
	elif not _keep.is_empty():
		Hero.bow = _keep[0]
		Hero.arrows = _keep[1]
		_keep = []
	_hero().dress()


func _process(delta: float) -> void:
	if not _busy:
		return
	_t += delta
	if _afloat:
		_boat.position.y = sin(_t * 1.1) * 0.03
		_boat.rotation.z = sin(_t * 0.8) * 0.03
	# Nobody walks off from their father's fire.
	var hero := _hero()
	var to := Vector2(hero.global_position.x - X, hero.global_position.z - (_terrain.shore_z(X) - 3.0))
	if hero.enabled and to.length() > 6.0:
		to = to.limit_length(6.0)
		hero.global_position.x = X + to.x
		hero.global_position.z = _terrain.shore_z(X) - 3.0 + to.y


func _physics_process(delta: float) -> void:
	if _watching <= 0.0:
		return
	_watching += delta
	for a: Node in _hero().get_parent().get_children():
		if not a is Arrow:
			continue
		if not a.has_meta("lit"):
			a.set_meta("lit", true)
			a.add_child(Structures.flames(Vector3(0, 0, -0.66), 0.22))
		_try(a)
	# Out of arrows, or out of heart: the old chief has one ready.
	if _watching > PATIENCE or (Hero.arrows <= 0 and _hero()._pull < 0.0 and not _flying()):
		_watching = 0.0
		_say("Halvard", "Birlikte atalım.", 3.0)
		var from: Vector3 = get_node("../Halvard").global_position + Vector3.UP * 1.5
		var at := _boat.global_position + Vector3.UP * 0.3
		var time := from.distance_to(at) / 24.0
		var a := Arrow.new()
		_hero().get_parent().add_child(a)
		a.launch(from, (at - from) / time + Vector3.UP * 0.5 * Arrow.PULL * time, 1.0, _hero())
		a.set_meta("lit", true)
		a.add_child(Structures.flames(Vector3(0, 0, -0.66), 0.22))
		Sound.play("bow_shot", -3.0)
		await get_tree().create_timer(time).timeout
		if is_instance_valid(a):
			a.queue_free()
		_catch()


func _flying() -> bool:
	return _hero().get_parent().get_children().any(func(a: Node) -> bool: return a is Arrow and not a._stuck)


## A wide boat and a kind sea: near enough is a hit.
func _try(a: Arrow) -> void:
	var at := _boat.to_local(a.global_position)
	if absf(at.x) < 1.5 and absf(at.z) < 2.8 and at.y < 1.5:
		a.queue_free()
		_catch()
	elif a.global_position.y < -0.1 and not a._stuck:
		Sound.play_at("splash", a.global_position, -8.0)
		a.queue_free()


func _catch() -> void:
	if _lit:
		return
	_lit = true
	_step_done.emit()


func _burn() -> void:
	var hero := _hero()
	var hud := Interactable.hud(self)
	hud.end_mission()
	hero._pull = -1.0
	hero._loosed = 0.0
	hero.set_enabled(false)
	hud.solemn = true
	get_tree().call_group("touch_controls", "set_playing", false)
	Sound.play_at("arrow_hit", _boat.global_position, 2.0)
	var eye := _boat.global_position - hero.global_position
	hero.look_aside(atan2(-eye.x, -eye.z) - 0.24, -0.06)
	for i in 5:
		_boat.add_child(Structures.flames(Vector3(0, 0.35, [0.2, -0.8, 1.1, -1.6, 1.7][i]), [1.0, 1.3, 1.2, 0.9, 0.8][i]))
		if i == 0:
			_boat.add_child(Structures.fire_light(Vector3(0, 1.4, 0), 16.0, 2.6))
			Sound.loop_at("amb_fire", _boat, Vector3(0, 1, 0), 30.0, 3.0)
		if i == 2:
			_boat.add_child(Structures.smoke(Vector3(0, 1.6, 0), 1.3))
		await get_tree().create_timer(0.55).timeout
	_boat.create_tween().tween_property(_boat, "position:z", _boat.position.z + 7.0, 12.0)
	for line: Array in [["Bjorn", "{father}'a.", 2.0], ["Halvard", "Bu gece Odin'in masasında bir kişi fazla.", 3.4]]:
		_say(line[0], line[1], line[2])
		await get_tree().create_timer(line[2] + 0.2).timeout
	Sound.play("cheer", -12.0)
	await get_tree().create_timer(1.6).timeout


func _end() -> void:
	var hud := Interactable.hud(self)
	await Curtain.close(1.4)
	_lend_bow(false)
	_disperse()
	_busy = false
	Sound.set_mood(self, "")
	_afloat = false
	_boat.queue_free()
	_boat = null
	hud.solemn = false
	get_tree().call_group("touch_controls", "set_playing", UI.touch())
	GameClock.time_of_day = GameClock.START_TIME
	GameClock.time_changed.emit(GameClock.START_TIME)
	GameClock.set_process(true)
	SaveGame.active = true
	Hero.write(Story.fill(_whose.get("saga", "Babamı denize verdik. Oku ben attım.")))


# --- The village ------------------------------------------------------------

## Two rows along the boat, with a lane behind it for the one who pushes.
func _gather(s: float) -> void:
	_places.clear()
	var here: Array = Rites.GUESTS.filter(func(w: String) -> bool: return has_node("../" + w) and get_node("../" + w).visible)
	for i in here.size():
		var n: Node3D = get_node("../" + here[i])
		_places[here[i]] = [n.position, n.collision_layer]
		var k := i / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		n.position = _ground(X + side * (2.3 + 0.35 * (k % 2) + 0.55 * k), s - 1.0 - 0.95 * k)
		n.watching = Vector2(X, s + 2.0)
		# Nobody is spoken to now.
		n.collision_layer = 0


func _disperse() -> void:
	for who: String in _places:
		var n := get_node_or_null("../" + who)
		if n:
			n.position = _places[who][0]
			n.collision_layer = _places[who][1]
			n.watching = Vector2.INF
	_places.clear()
