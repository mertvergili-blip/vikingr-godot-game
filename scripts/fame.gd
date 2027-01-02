extends Node

## Central Fame stat. Player Fame is earned through quests/actions; Steinar's
## Fame climbs on its own over time, creating time pressure.

signal player_fame_changed(new_fame: int)
signal steinar_fame_changed(new_fame: float)

var player_fame: int = 0
var steinar_fame: float = 20.0

const STEINAR_FAME_PER_DAY: float = 6.0

const TITLES := [
	[0, "Köylü"],
	[50, "Savaşçı"],
	[120, "Reis Adayı"],
]


func add_player_fame(amount: int) -> void:
	player_fame = max(0, player_fame + amount)
	player_fame_changed.emit(player_fame)


func add_steinar_fame(amount: float) -> void:
	steinar_fame = max(0.0, steinar_fame + amount)
	steinar_fame_changed.emit(steinar_fame)


func get_title() -> String:
	if Hero.has("chief"):
		return "Kral" if Kingdom.crowned() else "Reis"
	var title: String = TITLES[0][1]
	for entry in TITLES:
		if player_fame >= entry[0]:
			title = entry[1]
	return title


func threshold(title: String) -> int:
	# Given by the village, not reached by counting.
	if title in ["Reis", "Kral"]:
		return 1000 if title == "Reis" else 2000
	for entry in TITLES:
		if entry[1] == title:
			return entry[0]
	return 0


## Fame needed for the next title (or the last threshold reached).
func next_goal() -> int:
	for entry in TITLES:
		if player_fame < entry[0]:
			return entry[0]
	return maxi(TITLES[-1][0], player_fame)


func _process(delta: float) -> void:
	if not SaveGame.active:
		return
	add_steinar_fame(rival_per_day() / GameClock.day_length_seconds * delta)


## He climbs fast while the village is new to him, then only creeps on.
func rival_per_day() -> float:
	if Uprising.fate() != "":
		return 0.0
	return STEINAR_FAME_PER_DAY if steinar_fame < 120.0 else 0.8
