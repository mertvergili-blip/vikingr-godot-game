extends Node

## Travel between home and the raid, and what the raid brings back.

const HOME := "res://scenes/main.tscn"
const VOYAGE := "res://scenes/voyage.tscn"
const ENGLAND := "res://scenes/england.tscn"

enum Outcome { NONE, VICTORY, EMPTY, WOUNDED }

## "" at the title screen; otherwise why the next scene is being entered.
var arriving := ""
var loot := 0
var chests := 0
var outcome := Outcome.NONE


func away() -> bool:
	return arriving == "voyage" or arriving == "england"


func add_loot(gold: int) -> void:
	loot += gold


func set_sail() -> void:
	SaveGame.save()
	# A few days of rest and dried fish on board.
	Hero.health = maxf(Hero.health, 85.0)
	# Progress is banked at the moment of departure; the raid itself is not.
	SaveGame.active = false
	loot = 0
	chests = 0
	Hero.flags.erase("arrive_night")
	Hero.flags.erase("arrive_dawn")
	_go("voyage", VOYAGE)


func land() -> void:
	_go("england", ENGLAND)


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
			QuestManager.raid_completed = true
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
	outcome = Outcome.NONE
	GameClock.day += 3
	GameClock.time_of_day = 0.74
	return lines
