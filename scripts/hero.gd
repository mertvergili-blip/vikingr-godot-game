extends Node

## Who the player is: name, looks, body, character and the saga of their deeds.

signal changed()
signal hurt(amount: float)
signal fell()
signal ate(res: String)
signal wrote(text: String)

const MAX_HEALTH := 100.0
## A full stomach lasts a bit over two days.
const HUNGER_PER_SECOND := 0.19
## Food and health given by one unit.
const MEALS := {"fish": [30, 14], "milk": [16, 8], "wheat": [10, 4], "egg": [14, 7], "meat": [36, 18]}
const MAX_ARROWS := 24
const HAIR := [Color(0.36, 0.22, 0.12), Color(0.62, 0.42, 0.18), Color(0.46, 0.17, 0.07), Color(0.09, 0.07, 0.06), Color(0.60, 0.58, 0.54)]
const CLOTH := [Color(0.20, 0.29, 0.36), Color(0.36, 0.13, 0.10), Color(0.19, 0.27, 0.16), Color(0.33, 0.26, 0.17), Color(0.15, 0.15, 0.17)]

## How much blows rock the picture; a wish of the player, not part of a life.
var shaking := 1.0
var hero_name := "Eirik"
var father := "Halfdan"
var woman := false
var hair := 0
## 0 short, 1 shaved sides tied back, 2 long.
var cut := 1
var cloth := 0

var health := MAX_HEALTH
var food := 80.0
var honor := 0
var cunning := 0
var might := 0
var shield := false
var sword := false
var bow := false
## A bear's hide for a cloak, the name it earned, and the marks under the skin.
var pelt := false
var nick := ""
var tattoo := ""
var arrows := 0
var raids := 0
var flags: Dictionary = {}
## [day, text] in the order they happened.
var saga: Array = []


func _process(delta: float) -> void:
	if not SaveGame.active:
		return
	food = maxf(food - HUNGER_PER_SECOND * delta, 0.0)
	if Wounds.bleeding() and health > 35.0:
		health -= 0.35 * delta
	elif health > 0.0:
		# An empty stomach heals slowly, a warm soup twice as fast.
		health = minf(health + (0.55 if food > 25.0 else 0.2) * (2.0 if Kitchen.fed("soup") else 1.0) * delta, MAX_HEALTH)


func full_name() -> String:
	return "%s%s, %s %s" % [hero_name, "" if nick == "" else " " + nick, father, "kızı" if woman else "oğlu"]


## Days left of a god's goodwill after an offering.
func favour(god: String) -> bool:
	return int(flags.get("favour_" + god, -1)) >= GameClock.day


func outfit() -> Dictionary:
	var o := {"tunic": CLOTH[cloth], "trim": Color(0.62, 0.48, 0.25), "hair": Folk.greyed(HAIR[hair], Folk.hero_age()), "fur": true}
	o["beard"] = 0.0 if woman else 0.7
	o["braid"] = not woman
	o["long_hair"] = cut == 2
	o["crest"] = cut == 1
	o["armor"] = armor()
	o["woman"] = woman
	if flags.has("chief"):
		o["cape"] = Council.CLOAK
	if pelt:
		o["pelt"] = true
	if flags.has("marked_day"):
		o["marked"] = true
	if tattoo != "":
		o["tattoo"] = tattoo
	o["scars"] = Wounds.scars()
	o["years"] = Folk.hero_age() / 5 * 5
	if cut == (2 if woman else 1):
		o["cast"] = "heroine" if woman else "hero"
		if cloth > 0:
			o["dye"] = CLOTH[cloth]
	return o


## The father's leather jerkin from the start; mail once a warrior.
func armor() -> int:
	return 2 if Fame.player_fame >= Fame.threshold("Savaşçı") else 1


func build() -> Vector3:
	return Vector3(0.88, 0.95, 0.9) if woman else Vector3.ONE


## How hard life is: 0 for the story, 1 as meant, 2 harsh.
func level() -> int:
	return clampi(int(flags.get("level", 1)), 0, 2)


func take_damage(amount: float) -> void:
	if health <= 0.0:
		return
	amount *= [0.55, 1.0, 1.45][level()]
	health = maxf(health - amount, 0.0)
	hurt.emit(amount)
	if health <= 0.0:
		fell.emit()


func eat(res: String, roasted := false) -> void:
	if Inventory.get_amount(res) <= 0:
		return
	Inventory.add(res, -1)
	food = minf(food + MEALS[res][0] * (1.25 if roasted else 1.0), 100.0)
	health = minf(health + MEALS[res][1] * (1.5 if roasted else 1.0), MAX_HEALTH)
	if not roasted:
		Sound.play("eat", -5.0)
		ate.emit(res)
	changed.emit()


func write(text: String) -> void:
	saga.append([GameClock.day, text])
	wrote.emit(text)
	SaveGame.request()


func has(flag: String) -> bool:
	return flags.get(flag, false)


func reset() -> void:
	from_data({})


func to_data() -> Dictionary:
	return {"name": hero_name, "father": father, "woman": woman, "hair": hair, "cut": cut, "cloth": cloth, "health": health, "food": food,
		"honor": honor, "cunning": cunning, "might": might, "shield": shield, "sword": sword, "bow": bow, "pelt": pelt, "nick": nick, "tattoo": tattoo, "arrows": arrows, "raids": raids, "flags": flags, "saga": saga}


func from_data(d: Dictionary) -> void:
	hero_name = d.get("name", "Eirik")
	father = d.get("father", "Halfdan")
	woman = d.get("woman", false)
	hair = int(d.get("hair", 0))
	cut = int(d.get("cut", 2 if woman else 1))
	cloth = int(d.get("cloth", 0))
	health = d.get("health", MAX_HEALTH)
	food = d.get("food", 80.0)
	honor = int(d.get("honor", 0))
	cunning = int(d.get("cunning", 0))
	might = int(d.get("might", 0))
	shield = d.get("shield", false)
	sword = d.get("sword", false)
	bow = d.get("bow", false)
	pelt = d.get("pelt", false)
	nick = d.get("nick", "")
	tattoo = d.get("tattoo", "")
	arrows = int(d.get("arrows", 0))
	raids = int(d.get("raids", 0))
	flags = d.get("flags", {})
	saga = d.get("saga", []).map(func(e: Array) -> Array: return [int(e[0]), e[1]])
