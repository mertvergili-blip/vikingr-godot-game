class_name Companions
extends Node3D

## The dog and the falcon: how the hero comes by them, and keeping them about.

## On the rocks at the wood's edge, where the hurt falcon lies.
const FALLEN := Vector2(38, -32)
const PERCH := Vector2(23.4, -21.6)
const FEEDS := 3

var dog: Dog
var falcon: Falcon

var _terrain: Node
var _tick := 0.3
var _bird_use: InteractPoint
var _bird_at := ""


func _ready() -> void:
	add_to_group("companions")
	_terrain = get_node("../Terrain")
	_build_perch()
	SaveGame.loaded.connect(_clear)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _terrain.get_height(p.x, p.y), p.y)


## A block with a padded top, as falconers still use.
func _build_perch() -> void:
	var kit := MeshKit.new()
	kit.tube(Mats.textured("bark"), [Vector3(0, -0.4, 0), Vector3(0, 1.0, 0), Vector3(0, 1.02, 0), Vector3(0, 1.12, 0)], [0.05, 0.045, 0.10, 0.11], 10)
	kit.tube(Mats.textured("cloth", Color(0.45, 0.28, 0.18)), [Vector3(0, 1.10, 0), Vector3(0, 1.15, 0), Vector3(0, 1.16, 0)], [0.118, 0.112, 0.001], 12)
	var post := Mats.instance(kit.commit())
	add_child(post)
	post.global_position = _ground(PERCH)


func _clear() -> void:
	for n: Node in [dog, falcon, _bird_use]:
		if is_instance_valid(n):
			n.queue_free()
	dog = null
	falcon = null
	_bird_use = null
	_bird_at = ""


static func stray_about() -> bool:
	return not Hero.has("dog_tame") and Hero.has("met_halvard") and (GameClock.day >= 1 or QuestManager.current_index >= 1)


static func falcon_down() -> bool:
	return not Hero.flags.has("falcon_fed") and Hero.has("first_hunt")


static func can_feed() -> bool:
	return Hero.flags.has("falcon_fed") and not Hero.has("falcon_tame") and int(Hero.flags.get("falcon_day", -1)) != GameClock.day


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if stray_about():
		out.append("Av sehpasının orada aç bir köpek dolaşıyor")
	if falcon_down():
		out.append("Gunnar kuzeydoğuda yere düşen bir şahin görmüş")
	elif can_feed():
		out.append("Şahin tünekte aç. Bir et götür  (%d / %d)" % [int(Hero.flags["falcon_fed"]), FEEDS])
	return out


func goals() -> Array:
	var out: Array = []
	if is_instance_valid(falcon) and falcon.aloft():
		if falcon.mode == Falcon.Mode.EAT:
			out.append([falcon, "%s: avının başında" % Falcon.called()])
		for d: Variant in falcon.spotted:
			if is_instance_valid(d):
				out.append([d, _kind(d)])
	if is_instance_valid(dog):
		if dog.mode == Dog.Mode.POINT and is_instance_valid(dog.prey) and not out.any(func(g: Array) -> bool: return g[0] == dog.prey):
			out.push_front([dog.prey, _kind(dog.prey)])
		elif dog.mode == Dog.Mode.STRAY:
			out.append([dog, "Aç köpek"])
	if falcon_down() and is_instance_valid(falcon):
		out.append([falcon, "Yaralı şahin"])
	elif can_feed() and is_instance_valid(falcon):
		out.append([falcon, "Şahinin tüneği"])
	return out


static func _kind(d: Node3D) -> String:
	if d is Predator:
		return "Ayı" if d.kind == "bear" else "Kurt"
	return "Tavşan" if d is Hare else "Geyik"


func _process(delta: float) -> void:
	if not SaveGame.active:
		return
	if Input.is_action_just_pressed("falcon") and is_instance_valid(falcon) and Hero.has("falcon_out"):
		var hero: Node3D = get_tree().get_first_node_in_group("player")
		if hero.enabled and not hero.armed and not hero.seated:
			falcon.send()
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.4
	if not is_instance_valid(dog) and (Hero.has("dog_tame") or stray_about()):
		dog = Dog.new()
		add_child(dog)
		dog.setup(get_node("../Hunt"), _terrain, Dog.HAUNT, false)
		if Hero.has("dog_tame"):
			var hero: Node3D = get_tree().get_first_node_in_group("player")
			dog.settle(Vector2(hero.global_position.x, hero.global_position.z) + Vector2(1.5, 1.5) if not Indoors.holds(hero.global_position) else Horse.HITCH + Vector2(1.5, 2.0))
	_keep_falcon()


func _keep_falcon() -> void:
	var at := ""
	if Hero.has("falcon_out"):
		at = "wrist"
	elif Hero.flags.has("falcon_fed"):
		at = "perch"
	elif falcon_down():
		at = "fallen"
	if at == "" or at == _bird_at:
		return
	_bird_at = at
	if not is_instance_valid(falcon):
		falcon = Falcon.new()
		add_child(falcon)
	if is_instance_valid(_bird_use):
		_bird_use.queue_free()
	_bird_use = InteractPoint.create("", 1.1, _touch_bird, 1.2, "Interact")
	_bird_use.available = _may_touch_bird
	add_child(_bird_use)
	match at:
		"wrist":
			_bird_use.global_position = _ground(PERCH)
			falcon.take()
		"perch":
			_bird_use.global_position = _ground(PERCH)
			falcon.rest_at(Transform3D(Basis(Vector3.UP, 2.6), _ground(PERCH) + Vector3.UP * 1.16))
		"fallen":
			var p: Vector2 = get_tree().get_first_node_in_group("errands")._room(FALLEN, 1.2)
			_bird_use.global_position = _ground(p)
			falcon.rest_at(Transform3D(Basis(Vector3.UP, 0.6), _ground(p) + Vector3.UP * 0.02), true)


func _may_touch_bird() -> bool:
	match _bird_at:
		"fallen":
			_bird_use.prompt_text = "Yaralı şahini pelerinine sar"
		"wrist":
			_bird_use.prompt_text = "%s: tüneğe bırak" % Falcon.called()
			return falcon.mode == Falcon.Mode.WRIST
		"perch":
			if Hero.has("falcon_tame"):
				_bird_use.prompt_text = "%s: koluna al" % Falcon.called()
			elif can_feed():
				_bird_use.prompt_text = "Şahine et ver  (1 et)"
			else:
				_bird_use.prompt_text = "Karnı tok. Yarın yine gel"
	return true


func _touch_bird() -> void:
	var hud := Interactable.hud(self)
	match _bird_at:
		"fallen":
			Hero.flags["falcon_fed"] = 0
			Hero.write("Kanadı incinmiş bir şahin buldum. Pelerinime sardım.")
			hud.toast("Onu av sehpasının yanındaki tüneğe koydun. Üç gün etle besle")
			Sound.play_at("kee", falcon.global_position, -4.0)
		"wrist":
			Hero.flags.erase("falcon_out")
		"perch":
			if Hero.has("falcon_tame"):
				Hero.flags["falcon_out"] = true
				_how(hud)
			elif not can_feed():
				return
			elif Inventory.get_amount("meat") < 1:
				hud.toast("Et lazım. Tavşan ya da geyik avla")
				return
			else:
				Inventory.add("meat", -1)
				Sound.play("eat", -8.0)
				Hero.flags["falcon_day"] = GameClock.day
				var fed := int(Hero.flags["falcon_fed"]) + 1
				Hero.flags["falcon_fed"] = fed
				if fed < FEEDS:
					hud.toast(["Eti pençenin ucundan kaptı", "Kanadını açıp kapadı. İyileşiyor"][fed - 1])
				else:
					Hero.flags["falcon_tame"] = true
					hud.converse("falcon_name", "Şahin", "Kanadı iyileşti", falcon, func() -> void:
						Hero.flags["falcon_out"] = true
						Hero.changed.emit()
						_how(hud)
						SaveGame.save())
	Hero.changed.emit()
	SaveGame.request()


func _how(hud: Node) -> void:
	hud.banner(Falcon.called(), "Şahin düğmesiyle havalandır" if UI.touch() else "V ile havalandır")
