extends Node

## Halvard's quest chain. Quests 1-4 are resource turn-ins; quest 5 (a raid)
## completes when the hero returns from England with loot.

signal quest_advanced(index: int)
signal all_quests_completed()

var current_index := 0
var raid_completed := false

var quests: Array[Dictionary] = [
	{"title": "Kış Odunu", "needs": {"wood": 10}, "store": {"wood": 20}, "fame": 15,
		"ask": "Kış kapıda ve ambar boş. Bana 10 odun getir. Ormanda ağaç çok, baltan da yanında.",
		"thanks": "İyi odun bu. Ocaklar sönmeyecek."},
	{"title": "Ekmek ve Bira", "needs": {"wheat": 8}, "store": {"wheat": 15}, "fame": 15,
		"ask": "Şimdi 8 buğday lazım. Doğudaki tarlaları ek, başaklar sararınca biç.",
		"thanks": "Köy bu kış aç kalmayacak."},
	{"title": "Denizin Payı", "needs": {"fish": 4}, "store": {"fish": 10}, "fame": 15,
		"ask": "İskeleye in, 4 balık tut. Şamandıra batınca çek, yoksa kaçırırsın.",
		"thanks": "Deniz seni sevmiş."},
	{"title": "Uzun Gemi", "needs": {"wood": 15, "wheat": 8}, "fame": 15,
		"ask": "Gemiyi sefere hazırlayacağız. 15 odun ve yol azığı için 8 buğday getir.",
		"thanks": "Gemi hazır. Adını sen koyarsın."},
	{"title": "Batıya Sefer", "needs": {}, "manual": true, "fame": 20,
		"ask": "Batıda taştan evler ve altın dolu sandıklar var. Gemi iskelede, mürettebat hazır. Karnını doyur, kalkanını al ve yelken aç.",
		"thanks": "Şarkılar artık seni anlatacak."},
]


func is_active() -> bool:
	return current_index < quests.size()


func current_quest() -> Dictionary:
	return quests[current_index] if is_active() else {}


func can_turn_in() -> bool:
	if not is_active():
		return false
	var q := current_quest()
	if q.has("manual"):
		return raid_completed
	return next_missing() == ""


## First resource the active quest still lacks, or "".
func next_missing() -> String:
	for res: String in current_quest().get("needs", {}):
		if Inventory.get_amount(res) < current_quest()["needs"][res]:
			return res
	return ""


func turn_in() -> void:
	if not can_turn_in():
		return
	var q := current_quest()
	for res: String in q["needs"]:
		Inventory.add(res, -q["needs"][res])
	# The fourth task fits out the ship; the first three fill the store, where
	# the neighbours lay down their share beside the hero's.
	if q.has("store"):
		Folk.quest_goods(q["store"])
	current_index += 1
	Fame.add_player_fame(q["fame"])
	quest_advanced.emit(current_index)
	if not is_active():
		all_quests_completed.emit()
