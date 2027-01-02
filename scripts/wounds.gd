class_name Wounds

## Where the hero was cut, what it costs until it closes, and the marks that
## stay for good. Kept among the hero's flags, so it is saved with them.

const PLACES := {"leg": "bacağın", "arm": "kolun", "side": "böğrün", "head": "alnın"}
const COST := {"leg": "Topallıyorsun, koşman ağır", "arm": "Vuruşun zayıf, kalkan ağır geliyor", "side": "Çabuk soluksuz kalıyorsun", "head": "Başın dönüyor, darbeyi geç görüyorsun"}
const SCARS := {"head": ["brow", "cheek", "jaw"]}
const LIGHT := 2
const DEEP := 4


static func _all() -> Dictionary:
	if not Hero.flags.has("wounds"):
		Hero.flags["wounds"] = {}
	return Hero.flags["wounds"]


static func any() -> bool:
	return not (Hero.flags.get("wounds", {}) as Dictionary).is_empty()


## 0 whole .. 1 deep and open.
static func sev(place: String) -> float:
	var w: Dictionary = (Hero.flags.get("wounds", {}) as Dictionary).get(place, {})
	if w.is_empty():
		return 0.0
	return (1.0 if w["deep"] else 0.5) * (0.5 if w["bound"] else 1.0)


static func open() -> bool:
	return (Hero.flags.get("wounds", {}) as Dictionary).values().any(func(w: Dictionary) -> bool: return not w["bound"])


static func bleeding() -> bool:
	return (Hero.flags.get("wounds", {}) as Dictionary).values().any(func(w: Dictionary) -> bool: return w["deep"] and not w["bound"])


static func fever() -> bool:
	return int(Hero.flags.get("fever_day", -1)) >= GameClock.day


static func speed() -> float:
	return (1.0 - 0.24 * sev("leg")) * (0.9 if fever() else 1.0)


static func force() -> float:
	return 1.0 - 0.22 * sev("arm")


static func burden() -> float:
	return 1.0 + 0.6 * sev("arm")


static func breath() -> float:
	return (1.0 - 0.38 * sev("side")) * (0.8 if fever() else 1.0)


static func wits() -> float:
	return 1.0 - 0.35 * sev("head")


static func take(place: String, deep: bool) -> void:
	var all := _all()
	var had: bool = all.has(place)
	all[place] = {"deep": deep or had, "bound": false, "day": GameClock.day}
	Hero.changed.emit()


static func bind() -> void:
	if not open() or Inventory.get_amount("wool") < 1:
		return
	Inventory.add("wool", -1)
	_close(0)


## Washed and sewn by someone who knows how: a day is won, and no fever comes.
static func tend() -> void:
	_close(1)
	Hero.flags.erase("fever_day")


static func _close(won: int) -> void:
	for p: String in _all():
		var w: Dictionary = _all()[p]
		w["bound"] = true
		w["day"] = int(w["day"]) - won
	Hero.changed.emit()
	SaveGame.request()


## Once a night. Gives what there is to tell.
static func night() -> String:
	var all := _all()
	var said := ""
	for p: String in all.keys():
		var w: Dictionary = all[p]
		var age: int = GameClock.day - int(w["day"])
		if w["deep"] and not w["bound"] and age >= 1 and randf() < 0.45 and not fever():
			Hero.flags["fever_day"] = GameClock.day + 1
			said = "Sarılmayan yaran ateş yaptı. Auður'a git."
		if age < (DEEP if w["deep"] else LIGHT) + (0 if w["bound"] else 1):
			continue
		all.erase(p)
		if not w["deep"]:
			continue
		_mark(p)
		said = "%s kapandı. İzi kalacak." % (PLACES[p] as String).capitalize()
	Hero.changed.emit()
	return said


static func _mark(place: String) -> void:
	if not Hero.flags.has("scars"):
		Hero.flags["scars"] = []
	var list: Array = Hero.flags["scars"]
	var kind := place
	for k: String in SCARS.get(place, []):
		if not k in list:
			kind = k
			break
	if kind in list:
		return
	list.append(kind)
	Hero.flags["scar_day"] = GameClock.day
	Hero.write("%s açılan yara kapandı, izi kaldı. Her ize bir hikâye düşer." % {"leg": "Bacağımda", "arm": "Kolumda", "side": "Böğrümde", "head": "Alnımda"}[place])


static func scars() -> Array:
	return Hero.flags.get("scars", [])


## For the book: one line for each wound.
static func lines() -> Array[String]:
	var out: Array[String] = []
	var all: Dictionary = Hero.flags.get("wounds", {})
	for p: String in all:
		var w: Dictionary = all[p]
		out.append("%s %s, %s. %s." % [(PLACES[p] as String).capitalize(), "derin yarık" if w["deep"] else "çizik", "sarılı" if w["bound"] else "açık", COST[p]])
	if fever():
		out.append("Ateşin var.")
	return out
