class_name Kitchen
extends Node

## What can be cooked over a fire, and what a warm meal is good for. Nobody is
## punished for an empty stomach; who eats well simply has a better day.

const MEALS := {
	"meat": {"n": "Közde et", "needs": {"meat": 1}, "food": 62, "does": "Doyurur"},
	"fish": {"n": "Közde balık", "needs": {"fish": 1}, "food": 45, "does": "Doyurur"},
	"bread": {"n": "Arpa ekmeği", "needs": {"wheat": 3}, "food": 40, "does": "Elin işte daha hızlı"},
	"soup": {"n": "Balık çorbası", "needs": {"fish": 1, "milk": 1}, "food": 55, "does": "Canın iki kat hızlı dolar"},
	"porridge": {"n": "Etli lapa", "needs": {"meat": 1, "wheat": 2}, "food": 75, "does": "Nefesin çabuk toplanır"},
	"omelette": {"n": "Yumurtalı çörek", "needs": {"egg": 2, "wheat": 1}, "food": 50, "does": "Topladığın daha sık iyi cins çıkar"},
	"stew": {"n": "Reis yahnisi", "needs": {"meat": 2, "fish": 1, "wheat": 2, "milk": 1}, "food": 100, "rank": 2, "does": "Dört yemeğin gücü bir arada"},
}

var npc_name := "Ocak"
var npc_title := ""
var fire: Cookfire


static func _now() -> float:
	return GameClock.day + GameClock.time_of_day


## Whether the last meal still gives this strength.
static func fed(what: String) -> bool:
	var m: Array = Hero.flags.get("meal", [])
	return not m.is_empty() and float(m[1]) > _now() and m[0] in [what, "stew"]


## "Balık çorbası: canın iki kat hızlı dolar", or nothing.
static func inside() -> String:
	var m: Array = Hero.flags.get("meal", [])
	if m.is_empty() or float(m[1]) <= _now():
		return ""
	var left := float(m[1]) - _now()
	return "%s: %s (%s)" % [MEALS[m[0]]["n"], String(MEALS[m[0]]["does"]).to_lower(), "akşama kadar" if left < 0.5 else "yarına kadar" if left <= 1.5 else "iki gün"]


static func can(what: String) -> bool:
	var m: Dictionary = MEALS[what]
	return Craft.rank("cook") >= int(m.get("rank", 0)) and m["needs"].keys().all(func(r: String) -> bool: return Inventory.get_amount(r) >= m["needs"][r])


static func choices() -> Array:
	return MEALS.keys().filter(can)


static func known() -> int:
	return (Hero.flags.get("cooked", []) as Array).size()


## Takes what is needed out of the bag and fills the eater.
static func serve(what: String) -> void:
	var m: Dictionary = MEALS[what]
	for r: String in m["needs"]:
		Inventory.add(r, -int(m["needs"][r]))
	Hero.food = minf(Hero.food + m["food"], 100.0)
	Hero.health = minf(Hero.health + m["food"] * 0.3, Hero.MAX_HEALTH)
	if not what in ["meat", "fish"]:
		Hero.flags["meal"] = [what, _now() + (1.0 + 0.25 * Craft.rank("cook")) * (2.0 if Calling.fulfilled("hearth") else 1.0)]
	var list: Array = Hero.flags.get("cooked", [])
	if not list.has(what):
		list.append(what)
	Hero.flags["cooked"] = list
	Craft.learn("cook", 2 if what in ["meat", "fish"] else 6)
	Calling.did("cook", 1)
	Hero.changed.emit()
	SaveGame.request()


# --- The panel over the fire --------------------------------------------

func panel_text() -> String:
	return "Ne pişireceksin?  Aşçılığın: %s" % Craft.title("cook")


func services() -> Array:
	var names: Dictionary = Interactable.hud(fire).NAMES
	var rows: Array = []
	for what: String in MEALS:
		var m: Dictionary = MEALS[what]
		if Craft.rank("cook") < int(m.get("rank", 0)):
			rows.append({"icon": "", "title": m["n"], "detail": "Önce aşçılıkta Usta ol", "buttons": []})
			continue
		var parts: Array[String] = []
		for r: String in m["needs"]:
			parts.append("%d %s" % [m["needs"][r], String(names[r]).to_lower()])
		rows.append({"icon": m["needs"].keys()[0], "title": m["n"], "detail": "%s  ·  %s" % [", ".join(parts), m["does"]], "buttons": [["Pişir", can(what), _start.bind(what)]]})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _ok(a) and not _ok(b))
	return rows


func _ok(row: Dictionary) -> bool:
	return not row["buttons"].is_empty() and row["buttons"][0][1]


func _start(what: String) -> void:
	fire.begin(what)


func panel_closed() -> void:
	pass
