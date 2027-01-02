class_name Crime

## Taking what is not yours and raising a hand against a neighbour. Somebody
## has to see it; then it goes to Halvard, and he names the price.
## Hero.flags: "crimes" [[kind, victim, day, worth, witnesses], ...],
## "unseen" [[victim, day, worth], ...], "outlaw".

const SEES := 15.0


static func open_cases() -> Array:
	return Hero.flags.get("crimes", [])


static func outlawed() -> bool:
	return Hero.has("outlaw")


## Who will have nothing to do with the hero until it is paid for.
static func shunned(who: String) -> bool:
	return outlawed() and who != "Halvard" and Folk.bond(who) < 18.0


## Grown villagers who can see the hero at this moment.
static func witnesses(hero: Node3D) -> Array:
	var out: Array = []
	var room := Indoors.room(hero.global_position)
	var space := hero.get_world_3d().direct_space_state
	for v: Node3D in hero.get_tree().get_nodes_in_group("villager"):
		if not v.visible or not v.awake() or v.tall_as() < 0.9 or Indoors.room(v.global_position) != room:
			continue
		var to := hero.global_position - v.global_position
		var far := to.length()
		var ahead := -v.global_basis.z
		var reach := 5.5 if hero.sneaking else SEES
		if room:
			reach = 8.0
		# Behind their back only the near hear it.
		if far > reach or (ahead.dot(to.normalized()) < -0.1 and far > (1.6 if hero.sneaking else 4.0)):
			continue
		var ray := PhysicsRayQueryParameters3D.create(v.global_position + Vector3.UP * 1.6, hero.global_position + Vector3.UP * 1.3, 1)
		ray.exclude = [(hero as CollisionObject3D).get_rid()]
		if space.intersect_ray(ray).is_empty():
			out.append(v)
	return out


## kind: "stole", "stole_store" or "struck". Returns whether anybody saw it.
static func commit(hero: Node3D, kind: String, victim: String, worth: int, struck: Node3D = null) -> bool:
	var saw := witnesses(hero)
	if struck and not struck in saw:
		saw.append(struck)
	Hero.honor -= 1
	if saw.is_empty():
		var list: Array = Hero.flags.get("unseen", [])
		list.append([victim, GameClock.day, worth])
		Hero.flags["unseen"] = list
		SaveGame.request()
		return false
	var cases := open_cases()
	cases.append([kind, victim, GameClock.day, worth, saw.size()])
	Hero.flags["crimes"] = cases
	for v: Node3D in saw:
		var who := String(v.name)
		if Folk.PEOPLE.has(who) and who != victim:
			Folk._remember(who, kind, -5, "", victim)
		v.shocked(hero)
	Folk.deed(kind, victim if kind != "stole_store" else "")
	var loud: Node3D = saw[0]
	var hud := Interactable.hud(hero)
	hud.bark(loud, {"struck": "Delirdin mi sen! Bana el kaldırdı!" if loud == struck else "Herkes görsün! Komşusuna vurdu!"}.get(kind, ["Hırsız! Gördüm seni!", "Bırak onu yerine! Hırsız!"].pick_random()), 4.5)
	hud.toast("Seni gördüler. Halvard seni çağıracak.")
	Hero.changed.emit()
	return true


## What was taken unseen is missed in the morning.
static func night() -> void:
	var list: Array = Hero.flags.get("unseen", [])
	for c: Array in list:
		var who: String = c[0]
		if who == "":
			Folk._tell("Ambar eksik çıkmış. Halvard iki kez saymış.")
		elif Folk.here(who):
			var blames := Folk.bond(who) < 0.0 or randf() < 0.3
			Folk._tell("%s evinde mal eksildiğini fark etmiş.%s" % [Folk.label(who), " Senden şüpheleniyor." if blames else ""])
			if blames:
				Folk.deed("suspect", who)
	Hero.flags.erase("unseen")
	# A debt to the law grows while it is not paid.
	if not open_cases().is_empty() and not outlawed():
		Hero.honor -= 1


static func price() -> int:
	var sum := 0
	for c: Array in open_cases():
		sum += int(c[3]) * 2 + 8
	return roundi(sum * (1.4 if outlawed() else 1.0))


static func logs() -> int:
	return clampi(ceili(price() * 0.45), 6, 30)


static func tree() -> Dictionary:
	var cases := open_cases()
	if cases.is_empty():
		return {"start": {"t": "Yok bir şey. Yoluna git.", "c": [["Peki.", "", {}]]}}
	var c: Array = cases.back()
	var what: String = {"stole": "%s evinde eli malına uzanmış birini görmüş. O el seninmiş." % Folk.label(c[1]), "stole_store": "Ambar köyün karnıdır. Sen gece gündüz demeden ona elini soktun.",
		"struck": "%s yüzünde morlukla geldi kapıma. Silahını komşuna kaldırmışsın." % Folk.label(c[1])}[c[0]]
	var many := "" if cases.size() == 1 else " Üstelik tek sefer de değil, %d kez." % cases.size()
	var alone: bool = cases.size() == 1 and int(c[4]) == 1 and c[0] != "struck"
	var gold := price()
	var wood := logs()
	var intro := "Otur. %s%s Yasamız kısa: alan iki katını verir, vuran gümüşle sarar. {name}, söyle bakalım." % [what, many]
	if Hero.has("chief"):
		intro = "Koltukta sen otursan da yasa aynı yasa. %s%s Reis bedelini iki kez düşünmeden öder." % [what, many]
	if outlawed():
		intro = "Hâlâ buradasın. Kimse sana ekmek satmıyor, kimse selam vermiyor. Bedel arttı ama kapı açık: %d altın, ya da %d odun." % [gold, wood]
	var list: Array = [
		["Bedeli ödüyorum. (%d altın)" % gold, "paid", {"gold": -gold, "crime": "pay"}, {"gold": gold}],
		["Altınım yok. Köyün odununu taşırım. (%d odun)" % wood, "worked", {"wood": -wood, "crime": "pay", "fill_store": 2}, {"wood": wood}]]
	if alone and not outlawed():
		list.append(["[Kurnazlık] Yanlış görmüşler. Ben değildim.", "lied" if Hero.cunning >= 4 else "caught", {"crime": "lie"} if Hero.cunning >= 4 else {}])
	list.append(["Kimseye hesap vermem." if not outlawed() else "Daha değil.", "defied" if not outlawed() else "", {"crime": "defy"} if not outlawed() else {}])
	return {"start": {"t": intro, "c": list},
		"paid": {"t": "Gümüş soğuktur ama yarayı kapatır. Bu iş burada bitti. Yarın yüzüne bakacaklar, sen de onlarınkine bak.", "c": [["Bakacağım.", "", {}]]},
		"worked": {"t": "Sırtınla ödedin. Babam derdi ki, terle ödenen borç ikinci kez yapılmaz.", "c": [["Yapılmayacak.", "", {}]]},
		"lied": {"t": "...Tek göz, loş ışık. Olabilir. Öyle diyorsan öyle olsun. Ama ben altmış kış gördüm, {name}. Yalanın sesi incedir.", "c": [["Gidebilir miyim?", "", {"cunning": 1}]]},
		"caught": {"t": "Yalan söylerken sol elini sıkıyorsun. Baban da öyle yapardı. Bedeli öde, yalanı unutayım.", "c": list.slice(0, 2) + [["Kimseye hesap vermem.", "defied", {"crime": "defy"}]]},
		"defied": {"t": "O zaman yasanın dışındasın. Bugünden sonra kimse sana mal satmaz, kimse ateşinin başında yer açmaz. Dönmek istersen bedel burada, ben de buradayım.", "c": [["...", "", {}]]}}


static func settle(how: String) -> void:
	var cases := open_cases()
	match how:
		"pay":
			for c: Array in cases:
				if Folk.here(c[1]):
					Folk.deed("atoned", c[1])
			for key: String in ["stole", "stole_store", "struck", "defied"]:
				Folk.soften(key, 4)
			Hero.flags.erase("crimes")
			Hero.flags.erase("outlaw")
			Hero.honor += 1
			Hero.write("Suçumun bedelini ödedim. Köy gördü.")
		"lie":
			Hero.flags.erase("crimes")
			Hero.write("Halvard'a yalan söyledim. İnandı ya da inanmak istedi.")
		"defy":
			Hero.flags["outlaw"] = true
			Hero.honor -= 3
			Fame.add_player_fame(-8)
			Folk.deed("defied")
			Hero.write("Halvard'ın hükmünü tanımadım. Köyde artık kimse yüzüme bakmıyor.")


# --- where there is something to take -------------------------------------

## Under the bed is where people keep what they have.
static func stash(who: String, bed: Vector2) -> InteractPoint:
	var p := InteractPoint.create("Yatağın altını karıştır", 0.75, Callable(), 1.6, "Fixing_Kneeling")
	p.position = Vector3(bed.x * 0.82, 0, bed.y + 1.45)
	p.available = func() -> bool: return Folk.here(who) and int(Hero.flags.get("robbed_" + who, -99)) < GameClock.day - 3
	p.action = func() -> void:
		var hero: Node3D = p.get_tree().get_first_node_in_group("player")
		Hero.flags["robbed_" + who] = GameClock.day
		var n := randi_range(6, 12) + (8 if who == "Steinar" else 4 if who == "Bjorn" else 0)
		Inventory.add("gold", n)
		Interactable.hud(p).pop_gain("gold", n, p.global_position + Vector3.UP)
		Sound.play("coin", -10.0)
		if not commit(hero, "stole", who, n):
			Interactable.hud(p).toast("Kimse görmedi. Ama sabah eksik sayılır.")
	return p
