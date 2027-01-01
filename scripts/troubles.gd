extends Node3D

## Things that go wrong in a village: a child lost in the woods, food gone
## from the store, and a stranger with an old debt of blood.

## Ulf's way into the woods; each trace points to the next.
const TRAIL: Array[Vector2] = [Vector2(23.5, -24.0), Vector2(27.0, -33.0), Vector2(31.5, -43.0)]
const TRACES := ["Küçük ayak izleri. Koşuyormuş.", "Dalda yün ipliği. Ragnhild'in boyası bu.", "Tahta bir kılıç. Yanında kurt izi var."]
const LOST := Vector2(36, -54)
const RAGNHILD_DOOR := Vector2(-9.5, -13.0)
## Where the thief left signs: [flag, place, prompt, what is seen].
const SIGNS := [
	["theft_a", Vector2(9.6, -11.2), "Ambarın önündeki izlere bak", "Çamurda iz var. Sağ ayak derin, sol ayak sürünmüş. Topallayan biri."],
	["theft_b", Vector2(-0.6, 13.2), "Yerdeki parıltıya bak", "Balık pulu. Ama ambarda balık yoktu. Balık kokan biri buradan geçmiş."],
	["theft_c", Vector2(-3.9, 19.6), "Ters duran sepete bak", "Sepetin altında bir çuval buğday. Ağların arasına saklanmış."],
]
const LANDING := Vector2(1.6, 19.0)

var _terrain: Node
var _ulf: Actor
var _wolves: Array = []
var _points: Dictionary = {}
var _tick := 0.0
var _hrafn: Node3D
var _foe: Fighter
var _avengers: Array = []
var _talked := false


func _ready() -> void:
	add_to_group("feud")
	add_to_group("troubles")
	_terrain = get_node("../Terrain")


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


func _hero() -> Node3D:
	return get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or not SaveGame.active or Curtain.is_closed():
		return
	_tick = 0.4
	_child()
	_theft()
	_feud()


## Keeps one point per sign while its condition holds.
func _keep_point(key: String, on: bool, at: Vector2, text: String, action: Callable, mark: Callable = Callable()) -> void:
	if on and not _points.has(key):
		var p := InteractPoint.create(text, 1.1, action, 0.8, "Fixing_Kneeling")
		add_child(p)
		p.global_position = _ground(at)
		p.add_to_group("trace")
		if mark.is_valid():
			p.add_child(mark.call(at))
		_points[key] = p
	elif not on and _points.has(key):
		if is_instance_valid(_points[key]):
			_points[key].queue_free()
		_points.erase(key)


# --- The lost child -----------------------------------------------------

func _child() -> void:
	if not Hero.has("ulf_lost") or Hero.has("ulf_home"):
		return
	var home := get_node_or_null("../Ulf") as Node3D
	if home and home.visible:
		home.visible = false
		home.process_mode = Node.PROCESS_MODE_DISABLED
		home.position = Vector3(0, -80, 0)
	var step := 0
	while step < TRAIL.size() and Hero.has("trace%d" % step):
		step += 1
	for i in TRAIL.size():
		_keep_point("trace%d" % i, i == step, TRAIL[i], "İze bak", _read_trace.bind(i), _trace_look.bind(i))
	if step < TRAIL.size():
		return
	if _ulf == null:
		if home == null:
			return
		_ulf = Actor.double(home)
		_ulf.facing = true
		add_child(_ulf)
		_ulf.add_to_group("lost_ulf")
		_ulf.global_position = _ground(LOST)
		_ulf.clip = "Crouch_Idle"
		if Hero.has("ulf_back"):
			_ulf.clip = "Idle"
			_ulf.global_position = _hero().global_position + Vector3(0, 0, 2)
			_ulf.follow(_hero(), _terrain)
		elif not Hero.has("ulf_safe"):
			var hunt := get_tree().get_first_node_in_group("hunt")
			for i in 2:
				_wolves.append(hunt.release("wolf", LOST + Vector2(3.5 - i * 7.0, 2.0), i == 0))
			Interactable.hud(self).bark(_ulf, "Git! Gidin başımdan!", 6.0)
	_wolves = _wolves.filter(func(w: Variant) -> bool: return is_instance_valid(w) and w.is_alive() and w.act != Predator.Act.RUN)
	var near := _ulf.global_position.distance_to(_hero().global_position)
	if not Hero.has("ulf_safe"):
		if near < 30.0 and not _wolves.is_empty() and not _talked:
			_talked = true
			Interactable.hud(self).bark(_ulf, "{name}! Buradayım! Kurtlar var!".replace("{name}", Hero.hero_name), 6.0)
		if _wolves.is_empty():
			Hero.flags["ulf_safe"] = true
			_ulf.clip = "Idle"
	var safe := Hero.has("ulf_safe") and not Hero.has("ulf_back")
	_keep_point("ulf", safe, LOST, "Ulf ile konuş", func() -> void:
		Interactable.hud(self).converse("ulf_found", "Ulf", "Ragnhild'in oğlu", _ulf))
	if Hero.has("ulf_back"):
		if _ulf.leader == null:
			_ulf.follow(_hero(), _terrain)
		var there := _hero().global_position.distance_to(_ground(RAGNHILD_DOOR)) < 7.0
		if there and not Interactable.hud(self).talking():
			var mother := get_node_or_null("../Ragnhild")
			if mother:
				# She has been waiting outside.
				mother.position = _ground(RAGNHILD_DOOR)
				mother.watching = Vector2(_hero().global_position.x, _hero().global_position.z)
				mother.look_at(_hero().global_position * Vector3(1, 0, 1) + Vector3.UP * mother.global_position.y)
			Interactable.hud(self).converse("ulf_home", "Ragnhild", "Dokumacı", mother, _ulf_is_home)


func _read_trace(i: int) -> void:
	Hero.flags["trace%d" % i] = true
	Interactable.hud(self).toast(TRACES[i])
	Sound.play("page", -6.0)
	_tick = 0.0
	SaveGame.request()


## Small footprints, a thread, a wooden sword.
func _trace_look(spot: Vector2, i: int) -> Node3D:
	var kit := MeshKit.new()
	match i:
		0:
			for k in 8:
				_print(kit, spot, Vector2(0.12 * k + (0.09 if k % 2 == 0 else -0.09), 0.9 - 0.42 * k), Vector2(0.075, 0.16), 0.25)
		1:
			kit.tube(Mats.textured("bark"), [Vector3(-0.4, 0, 0), Vector3(-0.1, 0.8, 0), Vector3(0.5, 1.25, 0.1)], [0.045, 0.03, 0.01], 6)
			kit.tube(Mats.flat(Color(0.62, 0.14, 0.20), 0.9), [Vector3(0.1, 0.98, 0), Vector3(0.14, 0.72, 0.05), Vector3(0.10, 0.50, 0.02)], [0.016, 0.012, 0.004], 5)
		_:
			var wood := Mats.textured("bark", Color(2.0, 1.6, 1.1))
			kit.beam(wood, Vector3(-0.3, 0.05, 0), Vector3(0.35, 0.05, 0.1), 0.05, 0.02)
			kit.beam(wood, Vector3(-0.20, 0.06, -0.09), Vector3(-0.14, 0.06, 0.12), 0.04, 0.03)
	return Mats.instance(kit.commit())


## One footprint pressed into the ground at an offset from a place.
func _print(kit: MeshKit, at: Vector2, off: Vector2, size: Vector2, yaw: float) -> void:
	var mid := _ground(at)
	var ahead := Vector2(-sin(-yaw), -cos(yaw))
	var side := Vector2(-ahead.y, ahead.x)
	var ring: Array = []
	for i in 12:
		var a := TAU * i / 12.0
		# Narrow at the arch, round at heel and toes.
		var q := off + ahead * cos(a) * size.y * 0.5 + side * sin(a) * size.x * (0.5 if absf(cos(a)) > 0.3 else 0.38)
		ring.append(_ground(at + q) - mid + Vector3.UP * 0.045)
	var c := _ground(at + off) - mid + Vector3.UP * 0.04
	var mud := Mats.flat(Color(0.10, 0.066, 0.040), 1.0)
	for i in 12:
		kit.quad(mud, [c, ring[i], ring[(i + 1) % 12], c], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _ulf_is_home() -> void:
	Hero.flags["ulf_home"] = true
	var mother := get_node_or_null("../Ragnhild")
	if mother:
		mother.watching = Vector2.INF
	if _ulf:
		_ulf.queue_free()
		_ulf = null
	var home := get_node_or_null("../Ulf") as Node3D
	if home:
		home.process_mode = Node.PROCESS_MODE_INHERIT
		home.visible = true
		home.position = _ground(RAGNHILD_DOOR + Vector2(0.8, 0.5))
	Sound.play("quest", -6.0)
	Fame.add_player_fame(12)
	SaveGame.save()


# --- The store ----------------------------------------------------------

func _theft() -> void:
	var open := Hero.has("theft_on") and not Hero.has("theft_found")
	for s: Array in SIGNS:
		_keep_point(s[0], open and not Hero.has(s[0]), s[1], s[2], _read_sign.bind(s), _sign_look.bind(s[0]))


func _read_sign(s: Array) -> void:
	Hero.flags[s[0]] = true
	var hud := Interactable.hud(self)
	hud.bark(_hero(), s[3], 7.0)
	Sound.play("page", -6.0)
	var n := SIGNS.filter(func(x: Array) -> bool: return Hero.has(x[0])).size()
	if n == SIGNS.size():
		Hero.flags["theft_found"] = true
		Folk.untold.append("Topallayan, balık kokan, ağların başında oturan biri... Torstein")
	else:
		Folk.untold.append("İz %d / 3" % n)
	_tick = 0.0
	SaveGame.request()


func _sign_look(spot: Vector2, key: String) -> Node3D:
	var kit := MeshKit.new()
	match key:
		"theft_a":
			for k in 7:
				var left := k % 2 == 0
				_print(kit, spot, Vector2(-0.13 if left else 0.13, 0.9 - 0.34 * k), Vector2(0.10, 0.44 if left else 0.25), 0.0)
		"theft_b":
			for k in 9:
				var a := k * 2.4
				var at := Vector3(cos(a) * 0.07 * k * 0.6, 0.035, sin(a) * 0.07 * k * 0.6)
				kit.tube(Mats.flat(Color(0.80, 0.86, 0.90), 0.15, 0.6), [at, at + Vector3(0, 0.006, 0)], [0.022, 0.016], 6)
		_:
			var reed := Mats.textured("thatch", Color(0.95, 0.85, 0.6))
			kit.tube(reed, [Vector3(0, 0, 0), Vector3(0, 0.22, 0), Vector3(0, 0.38, 0), Vector3(0, 0.40, 0)], [0.34, 0.33, 0.24, 0.02], 12)
			kit.tube(Mats.textured("cloth", Color(0.72, 0.60, 0.42)), [Vector3(0.36, 0.06, 0.1), Vector3(0.52, 0.12, 0.16), Vector3(0.62, 0.08, 0.2)], [0.06, 0.12, 0.03], 8)
	return Mats.instance(kit.commit())


# --- Blood --------------------------------------------------------------

func _feud() -> void:
	if Uprising.raging:
		return
	if Hero.has("feud_over"):
		_send_off()
		return
	if Hero.has("feud_killed"):
		_send_off()
		_night_of_kin()
		return
	if GameClock.day < 7 or Hero.raids < 1 or not Hero.has("met_halvard"):
		return
	# Nobody rows in through the winter ice.
	if GameClock.is_winter() and not Hero.has("hrafn_seen"):
		return
	if not is_instance_valid(_hrafn) and not is_instance_valid(_foe):
		_land_hrafn()


func _land_hrafn() -> void:
	_hrafn = load("res://scenes/npc.tscn").instantiate()
	_hrafn.name = "Hrafn"
	_hrafn.terrain_path = NodePath("../Terrain")
	_hrafn.npc_name = "Hrafn"
	_hrafn.npc_title = "Ketil'in kardeşi"
	_hrafn.day_zone = Vector3(LANDING.x, LANDING.y, 0.8)
	_hrafn.night_zone = Vector3(LANDING.x, LANDING.y, 0.8)
	_hrafn.outfit = _look()
	_hrafn.build = Vector3(1.05, 1.03, 1.05)
	_hrafn.dialogue_lines = Array(["Yarına kadar beklerim. Fazlasını değil."], TYPE_STRING, "", null)
	get_parent().add_child(_hrafn)
	_hrafn._rig.wear_sword()
	_hrafn.add_to_group("hrafn")
	if not Hero.has("hrafn_seen"):
		Hero.flags["hrafn_seen"] = true
		Folk.untold.append("İskeleye yabancı bir kayık yanaştı. İçindeki adam seni soruyor")


func _look() -> Dictionary:
	return {"tunic": Color(0.16, 0.15, 0.17), "trim": Color(0.46, 0.44, 0.42), "hair": Color(0.10, 0.08, 0.07), "beard": 1.1, "braid": true, "leather": true, "cape": Color(0.11, 0.10, 0.11), "years": 40}


func _send_off() -> void:
	if is_instance_valid(_hrafn) and not Interactable.hud(self).talking():
		_hrafn.queue_free()
		_hrafn = null


## Called from the talk: swords, here and now.
func begin_feud_fight() -> void:
	Hero.flags.erase("feud_down")
	var at := _hrafn.global_position if is_instance_valid(_hrafn) else _ground(LANDING)
	if is_instance_valid(_hrafn):
		_hrafn.queue_free()
		_hrafn = null
	_foe = _fighter("Hrafn", at, _look(), 260.0, 15.0)
	_foe.champion = "Hrafn"
	_foe.yields = true
	_foe.enraged.connect(func() -> void: Interactable.hud(self).bark(_foe, "Ketil!", 3.0))
	_foe.died.connect(func(_w: Fighter) -> void: _after_blood(false))
	Interactable.hud(self).banner("Hrafn", "Kardeşinin kanı için")


func _fighter(called: String, at: Vector3, look: Dictionary, health: float, power: float) -> Fighter:
	var f := Fighter.new()
	f.side = "saxon"
	f.fighter_name = called
	f.health = health
	f.power = power
	f.defence = 0.4
	f.outfit = look
	f.shield_color = Color(0.32, 0.30, 0.30)
	add_child(f)
	f.global_position = at + Vector3.UP * 0.1
	f.alert(false)
	return f


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_foe) or Hero.has("feud_down"):
		return
	Interactable.hud(self).set_champion("Hrafn", _foe.health / _foe.full_health)
	# On his knees he can still be spared.
	if _foe.health < _foe.full_health * 0.28 and _foe.is_alive():
		Hero.flags["feud_down"] = true
		_foe.set_physics_process(false)
		_foe.remove_from_group("saxon")
		_foe.rig.guard = 0.0
		_foe.rig.play("Crouch_Idle")
		_foe.set_meta("head", 1.05)
		Interactable.hud(self).set_champion("", 0.0)
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			Interactable.hud(self).converse("hrafn_down", "Hrafn", "Kılıcı yerde", _foe, func() -> void: _after_blood(Hero.has("feud_spared"))))


func _after_blood(spared: bool) -> void:
	Interactable.hud(self).set_champion("", 0.0)
	Hero.flags.erase("feud_down")
	var f := _foe
	_foe = null
	if spared:
		Hero.flags["feud_over"] = true
		if is_instance_valid(f):
			f.queue_free()
	else:
		Hero.flags["feud_killed"] = true
		Hero.flags["feud_day"] = GameClock.day
		Folk.on_flag("feud_killed")
		if is_instance_valid(f):
			if f.is_alive():
				f.rig.play("Death01")
			get_tree().create_timer(5.0).timeout.connect(f.queue_free)
	SaveGame.request()


## Blood calls for blood: two nights later his cousins come.
func _night_of_kin() -> void:
	_avengers = _avengers.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.is_alive())
	if Hero.has("kin_came"):
		if _avengers.is_empty():
			Hero.flags["feud_over"] = true
			Fame.add_player_fame(6)
			Hero.write("Ketil'in kuzenleri gece geldi. Sabah iki mezar daha vardı. Bu iş burada bitsin.")
			Folk.untold.append("Ketil'in soyundan kimse kalmadı. Kan borcu kapandı")
			SaveGame.request()
		return
	var hero := _hero()
	if GameClock.day < int(Hero.flags.get("feud_day", 0)) + 2 or GameClock.get_period() != "night" or Indoors.holds(hero.global_position) or not hero.enabled:
		return
	Hero.flags["kin_came"] = true
	Interactable.hud(self).banner("Gece ziyaretçileri", "Ketil'in kuzenleri kan istiyor")
	Sound.play("alarm", -4.0)
	for i in 2:
		var a := randf() * TAU
		var p := Vector2(hero.global_position.x, hero.global_position.z) + Vector2.from_angle(a + i * 0.7) * 11.0
		for turn in 12:
			if _terrain.get_height(p.x, p.y) > 0.8 and (Paths.current == null or not Paths.current.ready_to_use or Paths.current.is_free(p)):
				break
			a += 0.52
			p = Vector2(hero.global_position.x, hero.global_position.z) + Vector2.from_angle(a) * 11.0
		var f := _fighter("Kuzen", _ground(p), _look(), 62.0, 11.0)
		if i == 1:
			f.power = 9.0
		_avengers.append(f)


## The hero fell to someone: what those who find them say, and what follows.
func lines() -> Array:
	if is_instance_valid(_foe):
		return ["Kılıç boğazında durdu. Sonra geri çekildi.", "'Babanın oğlu yerde yatıyor,' dedi Hrafn. 'Ketil bunu görsün. Bu bana yeter.'"]
	if not _avengers.is_empty():
		return ["Ayak sesleri, bağırışlar. Björn'ün çekici.", "Köy uyanmış. Kuzenler kaçmış. Seni eve taşımışlar."]
	return []


func abandon() -> void:
	if is_instance_valid(_foe):
		_foe.queue_free()
		_foe = null
		Hero.flags["feud_over"] = true
		Hero.flags["feud_lost"] = true
		Fame.add_player_fame(-10)
		Hero.write("Hrafn beni yere serdi ve canımı bana bıraktı. Ağır bir armağan.")
	for f in _avengers:
		if is_instance_valid(f):
			f.queue_free()
	_avengers.clear()
	Interactable.hud(self).set_champion("", 0.0)
