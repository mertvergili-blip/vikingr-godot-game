class_name Calling

## Three ways to live a life up here. One is chosen in the book; each has five
## steps that are read off what the hero has really done, something small for
## today, and a mark the village sets up at the end.

const WAYS := {
	"sword": {"n": "Kılıcın yolu", "say": "Adını savaşta duyur, köyü sen yönet.", "end": "Kılıç Ulusu", "gift": "Cesaret +2", "day": ["drill", "meat", "fight"]},
	"sea": {"n": "Denizin yolu", "say": "Yelken aç, mal taşı, uzak kıyıları dost yap.", "end": "Deniz Ulusu", "gift": "Her malın %15 fazla eder", "day": ["fish", "sold", "wood"]},
	"hearth": {"n": "Ocağın yolu", "say": "Kur, ek, pişir. Köyü ellerinle büyüt.", "end": "Ocak Ulusu", "gift": "Yemeklerin etkisi iki kat sürer", "day": ["wood", "wheat", "cook"]},
}
## What can be asked for a day: words and how much.
const DAYS := {"drill": ["Saman adama 8 kez vur", 8], "meat": ["Ava çık, 4 et getir", 4], "fight": ["Bir düşman ya da yırtıcı devir", 1], "fish": ["4 balık tut", 4],
	"sold": ["15 altınlık mal sat", 15], "wood": ["10 odun topla", 10], "wheat": ["8 buğday biç", 8], "cook": ["Ateşte bir yemek pişir", 1]}


static func way() -> String:
	return Hero.flags.get("calling", "")


static func open() -> bool:
	return Hero.has("met_halvard") and (not QuestManager.is_active() or QuestManager.current_index >= 2 or GameClock.day >= 4)


static func choose(which: String) -> void:
	Hero.flags["calling"] = which
	Hero.flags.erase("today")
	Hero.write("%s seçtim. %s" % [{"sword": "Kılıcın yolunu", "sea": "Denizin yolunu", "hearth": "Ocağın yolunu"}[which], WAYS[which]["say"]])
	(Engine.get_main_loop() as SceneTree).call_group("steading", "sync")
	# What was done long ago is ticked off without a word.
	var told: Array = Hero.flags.get("way_told", [])
	var all := steps(which)
	for i in all.size():
		if done(all[i]) and not told.has("%s%d" % [which, i]):
			told.append("%s%d" % [which, i])
	Hero.flags["way_told"] = told


static func places() -> int:
	return (Hero.flags.get("places_seen", []) as Array).size()


## [words, how far, how much is needed]
static func steps(which: String) -> Array:
	var f := Hero.flags
	match which:
		"sword":
			return [["Dövüşte eli yatkın ol", Craft.practice("fight"), Craft.STEPS[1]], ["Örste kendi silahını döv", maxi(Craft.quality("axe"), Craft.quality("sword")), 1],
				["Gözcü kulesini dik", int(Hero.has("built_tower")), 1], ["Üç sefere çık", Hero.raids, 3], ["Köyün reisi ol", int(Hero.has("chief")), 1]]
		"sea":
			return [["Mal satıp 80 altın kazan", int(f.get("earned", 0)), 80], ["İskeleyi uzat", int(Hero.has("built_dock")), 1],
				["Kızakhaneyi kur", int(Hero.has("built_naust")), 1], ["Üç ayrı kıyıya git", places(), 3], ["Denizcilikte Usta ol", Craft.practice("sea"), Craft.STEPS[2]]]
		"hearth":
			return [["Üç ayrı yemek pişir", Kitchen.known(), 3], ["Kulübeyi ve avluyu kur", int(Hero.has("built_hut")), 1],
				["Bir işte Usta ol", Craft.count(2), 1], ["Fırını kur", int(Hero.has("built_oven")), 1], ["Köye tarla ve ev kat", int(Hero.has("built_field")) + int(Hero.has("built_house")), 2]]
	return []


static func done(step: Array) -> bool:
	return int(step[1]) >= int(step[2])


static func fulfilled(which: String) -> bool:
	return Hero.has("way_" + which)


static func title() -> String:
	for w: String in WAYS:
		if fulfilled(w) and (w == way() or way() == ""):
			return WAYS[w]["end"]
	return ""


## Something the hero did counts for today and may end a step.
static func did(what: String, n: int) -> void:
	if way() == "" or Journey.away() and what != "fight":
		return
	var t := today()
	if t[1] == what and int(t[2]) < int(DAYS[what][1]):
		t[2] = mini(int(t[2]) + n, int(DAYS[what][1]))
		Hero.flags["today"] = t
		if int(t[2]) >= int(DAYS[what][1]):
			Inventory.add("gold", 5)
			Fame.add_player_fame(1)
			_hud().toast("Günün işi bitti: +5 altın")
			Sound.play("gain", -6.0)
		Hero.changed.emit()


## [day, what, how far]
static func today() -> Array:
	if way() == "":
		return [GameClock.day, "wood", 0]
	var t: Array = Hero.flags.get("today", [])
	if t.is_empty() or int(t[0]) != GameClock.day:
		var list: Array = WAYS[way()]["day"]
		var pick: String = list[GameClock.day % list.size()]
		# Nothing grows under the snow.
		if GameClock.is_winter() and pick == "wheat":
			pick = "cook"
		t = [GameClock.day, pick, 0]
		Hero.flags["today"] = t
	return t


static func _hud() -> Node:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group("hud")


## Tells of every step that has been finished since the last look.
static func check() -> void:
	var w := way()
	if w == "" or Journey.away():
		return
	var told: Array = Hero.flags.get("way_told", [])
	var all := steps(w)
	var n := 0
	for i in all.size():
		if not done(all[i]):
			continue
		n += 1
		var key := "%s%d" % [w, i]
		if told.has(key):
			continue
		told.append(key)
		Hero.flags["way_told"] = told
		Fame.add_player_fame(3)
		Sound.play("quest", -6.0)
		_hud().banner("%s  %d/%d" % [WAYS[w]["n"], all.filter(done).size(), all.size()], all[i][0])
		SaveGame.request()
		return
	if n == all.size() and not fulfilled(w):
		Hero.flags["way_" + w] = true
		if w == "sword":
			Hero.might += 2
		Fame.add_player_fame(20)
		Sound.play("cheer", -3.0)
		Hero.write("Köy meydanına adımı taşıyan bir taş dikildi. Artık bana %s diyorlar." % WAYS[w]["end"])
		_hud().banner(WAYS[w]["end"], "%s  ·  Meydana taşın dikildi" % WAYS[w]["gift"])
		(Engine.get_main_loop() as SceneTree).call_group("steading", "raise_stone")
		SaveGame.request()


## The next step still open, as words.
static func next() -> String:
	for s: Array in steps(way()):
		if not done(s):
			return s[0] + ("  %d/%d" % [s[1], s[2]] if int(s[2]) > 1 else "")
	return ""


## For the corner of the screen: today and the step after it.
static func lines() -> Array[String]:
	var out: Array[String] = []
	if way() == "":
		if open():
			out.append("Yolunu seç: defterde Yol sayfası")
		return out
	var t := today()
	if int(t[2]) < int(DAYS[t[1]][1]):
		out.append("Bugün: %s%s" % [DAYS[t[1]][0], "  %d/%d" % [t[2], DAYS[t[1]][1]] if int(DAYS[t[1]][1]) > 1 else ""])
	if next() != "":
		out.append("Yolun: " + next())
	return out
