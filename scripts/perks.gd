extends Node

## What the villagers have given the player: Björn's tools, Auður's blessing
## and Freydis's trust.

const BLESSING_TIME := 150.0
const GIFTS_FOR_ALLIANCE := 3

var tools: Dictionary = {"axe": 0, "sickle": 0, "hook": 0, "boots": 0}
## "", "bounty", "wind" or "war".
var blessing := ""
var blessing_left := 0.0
var offering_day := -1
var gifts := 0
var gift_day := -1
var allied := false
## Last day Steinar's theft was settled, one way or the other.
var theft_day := -1


func _process(delta: float) -> void:
	# The war blessing waits for the next raid instead of running out.
	if blessing in ["", "war"] or not SaveGame.active:
		return
	blessing_left -= delta
	if blessing_left <= 0.0:
		blessing = ""


func bless(kind: String) -> void:
	blessing = kind
	blessing_left = BLESSING_TIME
	SaveGame.request()


func yield_of(amount: int) -> int:
	return ceili(amount * 1.5) if blessing == "bounty" or Hero.favour("freyr") else amount


func damage() -> float:
	return (1.4 if blessing == "war" else 1.0) * (1.25 if Hero.favour("odin") else 1.0)


func speed() -> float:
	return 1.2 if blessing == "wind" else 1.0


func to_data() -> Dictionary:
	return {"tools": tools, "blessing": blessing, "left": blessing_left, "offering_day": offering_day,
		"gifts": gifts, "gift_day": gift_day, "allied": allied, "theft_day": theft_day}


func from_data(d: Dictionary) -> void:
	for t: String in tools:
		tools[t] = int(d.get("tools", {}).get(t, 0))
	blessing = d.get("blessing", "")
	blessing_left = d.get("left", 0.0)
	offering_day = int(d.get("offering_day", -1))
	gifts = int(d.get("gifts", 0))
	gift_day = int(d.get("gift_day", -1))
	allied = d.get("allied", false)
	theft_day = int(d.get("theft_day", -1))
