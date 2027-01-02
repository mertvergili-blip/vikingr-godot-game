extends Node

## Travel between home and the raid, and what the raid brings back.

const HOME := "res://scenes/main.tscn"
const VOYAGE := "res://scenes/voyage.tscn"
const ENGLAND := "res://scenes/england.tscn"
const SHORE := "res://scenes/shore.tscn"

enum Outcome { NONE, VICTORY, EMPTY, WOUNDED }

## "" at the title screen; otherwise why the next scene is being entered.
var arriving := ""
var loot := 0
var chests := 0
var outcome := Outcome.NONE
## See Raids: where to, with whom and with what.
var plan: Dictionary = {}
## What came of it beside plunder: a key of Raids.settle.
var deal := ""
var fallen: Array = []
var silk := 0
## How well the sail was trimmed on the way, 0..1.
var trim := 0.6


func place() -> String:
	return plan.get("place", "monastery")


## Gold the empty part of the hold still takes.
func hold() -> int:
	return Raids.room(plan) if not plan.is_empty() else 999


## Short of food: the crew rows and fights on half a stomach.
func hungry() -> bool:
	return not plan.is_empty() and int(plan["food"]) < Raids.food_need(plan)


func away() -> bool:
	return arriving == "voyage" or arriving == "england"


func add_loot(gold: int) -> void:
	if gold > 0 and "Hallbjorn" in plan.get("crew", []):
		gold = int(gold * 1.2)
	var all := loot + gold
	loot = mini(all, hold())
	if all > hold():
		Interactable.hud(get_tree().current_scene).toast("Ambar dolu. Gerisi kıyıda kaldı")


func set_sail() -> void:
	SaveGame.save()
	# A few days of rest and dried fish on board.
	Hero.health = maxf(Hero.health, 85.0)
	# Progress is banked at the moment of departure; the raid itself is not.
	SaveGame.active = false
	loot = 0
	chests = 0
	deal = ""
	fallen = []
	silk = 0
	trim = 0.6
	if plan.is_empty():
		plan = Raids.fresh()
	Raids.load_up(plan)
	if hungry():
		Hero.health = minf(Hero.health, 65.0)
	Hero.flags.erase("arrive_night")
	Hero.flags.erase("arrive_dawn")
	_go("voyage", VOYAGE)


func land() -> void:
	_go("england", ENGLAND if place() == "monastery" else SHORE)


func go_home(result: Outcome) -> void:
	outcome = result
	_go("home", HOME)


func _go(why: String, scene: String) -> void:
	arriving = why
	Engine.time_scale = 1.0
	get_tree().paused = false
	if not Curtain.is_closed():
		await Curtain.close(0.8)
	get_tree().change_scene_to_file(scene)


## Called once home is loaded; returns the lines to tell over the arrival.
func settle() -> Array:
	var lines: Array = []
	match outcome:
		Outcome.VICTORY:
			Inventory.add("gold", loot)
			Hero.raids += 1
			Craft.learn("sea", 12)
			QuestManager.raid_completed = true
			if deal == "":
				Fame.add_player_fame(20)
				Hero.write("Batıdan %d altın ganimetle döndüm." % loot)
			lines = ["Üç gün üç gece rüzgâr arkadaydı.", "Gemi ağır, omuzlar hafifti.", "Köy ateşi daha uzaktan göründü. Bu gece senin için yanıyor."]
		Outcome.EMPTY:
			Fame.add_player_fame(-12)
			Hero.write("Batıya gittim ve boş ellerle döndüm.")
			lines = ["Kimse konuşmadı dönüş yolunda.", "İskelede bekleyenler ellerine baktı. Boştu."]
		Outcome.WOUNDED:
			Inventory.add("gold", loot / 3)
			Fame.add_player_fame(-10)
			Hero.health = 35.0
			Hero.write("Batıda yere düştüm. Beni gemiye taşıdılar. Ölmedim.")
			lines = ["Karanlık. Sonra tuz kokusu.", "Birileri seni kürekler arasına yatırmıştı.", "Yaşıyorsun. Bu da bir başlangıç."]
	if deal != "" and outcome == Outcome.VICTORY:
		lines = []
	if not plan.is_empty() and outcome == Outcome.VICTORY:
		var seen: Array = Hero.flags.get("places_seen", [])
		if not seen.has(place()):
			seen.append(place())
		Hero.flags["places_seen"] = seen
	if not plan.is_empty():
		if outcome == Outcome.VICTORY and deal == "":
			deal = "raided"
		lines.append_array(Raids.settle(plan, deal, outcome == Outcome.WOUNDED))
		# A well trimmed sail brings them home sooner.
		GameClock.day += maxi(int(round(float(Raids.PLACES[place()]["days"]) * 2.0 * lerpf(1.6, 0.9, trim))) + 1, 2)
	else:
		GameClock.day += 3
	plan = {}
	outcome = Outcome.NONE
	GameClock.time_of_day = 0.74
	return lines
