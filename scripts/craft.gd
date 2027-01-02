class_name Craft

## What the hero's hands have learnt. Every craft grows by being done, shows in
## a surer and quicker stroke, and decides how good the things are that come
## out of it. Kept in Hero.flags: craft {name: practice}, fine {good: how many},
## q_axe / q_sword / q_shield (0 plain, 1 well made, 2 a master's work).

const NAMES := {"wood": "Ağaç işi", "field": "Tarla", "fish": "Balıkçılık", "hunt": "Avcılık", "herd": "Hayvan bakımı", "cook": "Aşçılık", "smith": "Demircilik", "fight": "Dövüş", "sea": "Denizcilik"}
const RANKS := ["Acemi", "Eli yatkın", "Usta", "Namlı usta"]
const STEPS := [0, 15, 50, 120]
## Which craft a gathered good belongs to, and what one good haul teaches.
const SOURCE := {"wood": ["wood", 4], "wheat": ["field", 3], "fish": ["fish", 3], "meat": ["hunt", 5], "hide": ["hunt", 2], "wool": ["herd", 2], "milk": ["herd", 2], "egg": ["herd", 1], "iron": ["smith", 2]}
## Which craft quickens which work with tools.
const TOILS := {"fell": "wood", "split": "wood", "hammer": "wood", "sickle": "field", "sow": "field", "shears": "herd", "milk": "herd", "knife": "hunt", "shovel": "smith", "stir": "cook", "roast": "cook"}
const GIVES := {
	"wood": "Ağaç daha çabuk iner, kereste düzgün çıkar", "field": "Orak hızlanır, iyi tane artar", "fish": "İri balık daha sık gelir",
	"hunt": "Post temiz yüzülür", "herd": "Yün ve süt iyi cins olur", "cook": "Yemeğin etkisi uzun sürer",
	"smith": "Örste daha iyi silah çıkar", "fight": "Her kademe vuruşuna %5 güç katar", "sea": "Her kademe gemide bir bölme yer açar"}
const LUCK := [0.0, 0.2, 0.4, 0.65]
const MADE := ["", "İyi dövülmüş", "Usta işi"]


static func practice(what: String) -> int:
	return int(Hero.flags.get("craft", {}).get(what, 0))


static func rank(what: String) -> int:
	var n := practice(what)
	var r := 0
	for i in STEPS.size():
		if n >= STEPS[i]:
			r = i
	return r


static func title(what: String) -> String:
	return RANKS[rank(what)]


## The craft the hero is best at, if it is worth speaking of.
static func best() -> String:
	var top := ""
	for w: String in NAMES:
		if rank(w) >= 2 and (top == "" or practice(w) > practice(top)):
			top = w
	return top


static func count(least: int) -> int:
	return NAMES.keys().filter(func(w: String) -> bool: return rank(w) >= least).size()


static func learn(what: String, by: int) -> void:
	var was := rank(what)
	var all: Dictionary = Hero.flags.get("craft", {})
	all[what] = int(all.get(what, 0)) + by
	Hero.flags["craft"] = all
	if rank(what) == was:
		return
	var tree := Engine.get_main_loop() as SceneTree
	var hud := tree.get_first_node_in_group("hud")
	Sound.play("rank", -6.0)
	if hud:
		hud.banner("%s: %s" % [NAMES[what], title(what)], GIVES[what])
	if rank(what) >= 2:
		Hero.write({"wood": "Baltam artık ağacın nereye düşeceğini benden önce biliyor.", "field": "Başağı koparmadan tanesini biliyorum artık.", "fish": "Misinanın ucundaki balığı görmeden tanıyorum.",
			"hunt": "İzi görünce hayvanın ne düşündüğünü biliyorum.", "herd": "Koyunlar beni görünce kaçmıyor, sıraya giriyor.", "cook": "Kazanın başına geçince ateşin etrafında yer kalmıyor.",
			"smith": "Björn çekici bana uzattı ve geri çekildi.", "fight": "Baltayı kaldırınca karşımdakinin ayağı geri gidiyor.", "sea": "Rüzgârı yüzümde değil, avucumda duyuyorum."}[what])
		Fame.add_player_fame(4)
	SaveGame.request()


## How much faster the work goes, for the tool in hand.
static func pace(toil: String) -> float:
	return (1.0 + 0.12 * rank(TOILS[toil]) if TOILS.has(toil) else 1.0) * (1.15 if Kitchen.fed("bread") else 1.0)


# --- Quality ------------------------------------------------------------

## Called for everything that is gathered by hand. Returns how many of them
## are of the better sort.
static func harvest(res: String, amount: int) -> int:
	if not SOURCE.has(res):
		return 0
	var what: String = SOURCE[res][0]
	learn(what, SOURCE[res][1])
	Calling.did(res, amount)
	var n := 0
	for i in amount:
		if randf() < LUCK[rank(what)] + (0.15 if Kitchen.fed("omelette") else 0.0):
			n += 1
	if n > 0:
		var all: Dictionary = Hero.flags.get("fine", {})
		all[res] = fine(res) + n
		Hero.flags["fine"] = all
	return n


## The plain ones are always used up first.
static func fine(res: String) -> int:
	return mini(int(Hero.flags.get("fine", {}).get(res, 0)), Inventory.get_amount(res))


## Called when something leaves the bag.
static func settle(res: String) -> void:
	var all: Dictionary = Hero.flags.get("fine", {})
	if all.has(res):
		all[res] = mini(int(all[res]), maxi(Inventory.get_amount(res), 0))


## What n of them fetch at this price: a good one is worth half as much again.
static func worth(res: String, n: int, price: float) -> int:
	var good := maxi(0, n - (Inventory.get_amount(res) - fine(res)))
	return roundi((n + good * 0.5) * price * (1.15 if Calling.fulfilled("sea") else 1.0))


static func tag(res: String) -> String:
	return ", %d'%s iyi cins" % [fine(res), _suffix(fine(res))] if fine(res) > 0 else ""


static func _suffix(n: int) -> String:
	if n % 10 == 0:
		return {10: "u", 20: "si", 30: "u", 40: "ı", 50: "si", 60: "ı", 70: "i", 80: "i", 90: "ı"}.get(n % 100, "ü")
	return ["", "i", "si", "ü", "ü", "i", "sı", "si", "i", "u"][n % 10]


# --- Weapons ------------------------------------------------------------

static func quality(of: String) -> int:
	return int(Hero.flags.get("q_" + of, 0))


static func in_hand() -> String:
	return "sword" if Forge.wields_sword() else "axe"


static func named(of: String, plain: String) -> String:
	var q := quality(of)
	if q > 0 and plain.begins_with("Babanın"):
		return "%s (%s)" % [plain, MADE[q].to_lower()]
	return plain if q == 0 else "%s %s" % [MADE[q], plain.to_lower()]


## Bonus on every blow: the steel itself and the arm that swings it.
static func edge() -> float:
	return quality(in_hand()) * 2.5


static func arm() -> float:
	return 1.0 + 0.05 * rank("fight")
