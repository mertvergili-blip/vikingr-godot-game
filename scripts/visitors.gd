class_name Visitors
extends Node3D

## Old choices come back by sea, years after they were made: one visitor at a
## time waits on the pier until they have been heard.

const PIER := Vector3(2.6, 18.2, 0.8)
const APART := 5

var _terrain: Node
var _tick := 2.0
var _npc: Node3D
var _id := ""


func _ready() -> void:
	add_to_group("visitors")
	_terrain = get_node("../Terrain")


static func _made(b: Dictionary) -> bool:
	if b["flag"] == "steinar_gone":
		return Hero.flags.get("steinar_fate", "") == "exiled"
	return Hero.has(b["flag"]) and not (b.has("not") and Hero.has(b["not"])) and (not b.has("needs") or Folk.here(b["needs"]))


## Who is on the way, or waiting: {} or one of KinTales.BACK.
static func due() -> Dictionary:
	if not Hero.flags.has("met_halvard"):
		return {}
	var when: Dictionary = Hero.flags.get_or_add("when", {})
	var out: Dictionary = {}
	for b: Dictionary in KinTales.BACK:
		if not _made(b) or Hero.has("heard_" + b["id"]):
			continue
		# Counted from the day the choice was first noticed.
		if not when.has(b["id"]):
			when[b["id"]] = GameClock.day
		if out.is_empty() and GameClock.day - int(when[b["id"]]) >= int(b["years"] * GameClock.YEAR_DAYS) and GameClock.day >= int(Hero.flags.get("last_visit", -99)) + APART:
			out = b
	return out


static func pending(who: String) -> String:
	return "back:" + String(Hero.flags.get("visitor", "")) if who == "Visitor" and Hero.flags.get("visitor", "") != "" else ""


static func tree(key: String) -> Dictionary:
	return KinTales.RETURNS[key.trim_prefix("back:")]


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if Hero.flags.get("visitor", "") != "":
		out.append("İskelede eski bir günden gelen biri var")
	return out


func goal() -> Array:
	return [_npc, "Ziyaretçi"] if is_instance_valid(_npc) else []


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	if not SaveGame.active or Curtain.is_closed() or Interactable.hud(self).talking() or Uprising.raging:
		return
	if is_instance_valid(_npc):
		for b: String in Hero.flags:
			if b.begins_with("back_" + _id):
				_heard()
				return
		return
	var b: Dictionary = {}
	for k: Dictionary in KinTales.BACK:
		if k["id"] == Hero.flags.get("visitor", ""):
			b = k
	# The last one is still on the way back to the boat.
	if get_parent().has_node("Visitor"):
		return
	if b.is_empty():
		if GameClock.is_winter() or LongFoe.st().get("here", false):
			return
		b = due()
		if b.is_empty():
			return
		Hero.flags["visitor"] = b["id"]
		Folk.untold.append(b["news"])
	_land(b)


func _land(b: Dictionary) -> void:
	_id = b["id"]
	var look: Dictionary = b["look"].duplicate()
	for c: String in ["tunic", "trim", "hair"]:
		look[c] = Kin.tone(look[c])
	_npc = load("res://scenes/npc.tscn").instantiate()
	_npc.name = "Visitor"
	_npc.terrain_path = NodePath("../Terrain")
	_npc.npc_name = b["who"]
	_npc.npc_title = b["role"]
	_npc.day_zone = PIER
	_npc.night_zone = PIER
	_npc.outfit = look
	_npc.dialogue_lines = Array(["Rüzgâr dönmeden gideceğim."], TYPE_STRING, "", null)
	get_parent().add_child(_npc)


func _heard() -> void:
	Hero.flags["heard_" + _id] = true
	Hero.flags["visitor"] = ""
	Hero.flags["last_visit"] = GameClock.day
	match _id:
		"sold": Hero.write("Bir zamanlar sattığım adam geri geldi. Yüzüme baktı.")
		"sister": Hero.write("Kenneth'in kız kardeşi geldi. İki kıyı arasında artık bir yol var.")
		"book":
			Hero.write("Batıdaki keşişin çırağı bana içinde adım yazan bir kitap getirdi.")
			for i in 4:
				Wounds.tend()
			Hero.health = Hero.MAX_HEALTH
		"curse": Hero.write("Boş bir kutu batıdan beni bulmaya geldi.")
		"hrafn": Hero.write("Hrafn kızını gösterdi. Ketil'in adını taşıyor.")
		"steinar":
			if Hero.has("steinar_rest"):
				Hero.write("Steinar eski evinde öldü. Son gece kapısını açık bıraktırdı.")
				Folk.untold.append("Steinar eski evinde, kendi ateşinin yanında öldü")
			else:
				Hero.write("Steinar'ı ikinci kez denize yolladım. Kayık su alıyordu.")
	var n := _npc
	_npc = null
	SaveGame.request()
	await get_tree().create_timer(9.0).timeout
	if is_instance_valid(n):
		n.queue_free()
