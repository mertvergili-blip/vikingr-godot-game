class_name Raids

## Where a ship can go from here, who rows and what lies in the hold. The plan
## is made on the pier, used up at sea and settled on the way home.

const SPACES := 10
## How much one space of the hold takes: units of a good, or gold.
const UNITS := 4
const WEIGHT := 40
const GOODS := {"wool": ["Yün", 10], "hide": ["Post", 18], "iron": ["Demir", 6], "wood": ["Kereste", 3]}

## days: one way with a fair wind. after: raids behind you before it is known.
const PLACES := {
	"monastery": {"n": "Lindhólm manastırı", "land": "İngiltere kıyısı", "icon": "gold", "days": 1.0, "after": 0, "about": "Taş duvar, çan kulesi, altın sandıklar. Gizlilik işe yarar.",
		"lines": ["Kürekler sustu. Kum, geminin altında iç çekti.", "Yukarıda taştan bir ev. Kulesinde bir çan."]},
	"town": {"n": "Dyflin", "land": "İrlanda kıyısı", "icon": "wool", "days": 1.0, "after": 1, "about": "Kalabalık liman. Yün, post ve demiri iki katına alırlar. Ya da haraç verirler.",
		"lines": ["Önce koku geldi: balık, katran, ekmek.", "Sonra çekiç sesleri. Burada kimse gemiden kaçmıyor."]},
	"isle": {"n": "Hjaltland", "land": "Kuzey adaları", "icon": "fish", "days": 1.0, "after": 1, "about": "Ağaçsız, rüzgârlı, az insanlı. Toprak isteyene açık.",
		"lines": ["Tek bir ağaç yok. Rüzgâr hepsini çoktan götürmüş.", "Üç baca tütüyor. Biri yanık kokuyor."]},
	"fort": {"n": "Thornbury kalesi", "land": "Nehir ağzı", "icon": "iron", "days": 1.5, "after": 2, "about": "Kazıklı sur, demirli kapı. İçeride zincirli kuzeyliler var.",
		"lines": ["Sazlıkların arasından sessizce sokuldunuz.", "Surun ardında biri kuzey dilinde şarkı söylüyor. Kısık sesle."]},
	"mist": {"n": "Kehribar kıyısı", "land": "Doğu denizi", "icon": "gold", "days": 2.0, "after": 3, "about": "Sisli orman. Kutsal korunun altında kehribar yatar. Yolu herkes bulamaz.",
		"lines": ["Sis gemiden önce karaya çıkmıştı.", "Ağaçların arasında bir şey tıkırdadı. Kemik, kemiğe."]},
}

## Everyone who will row: [name, what they bring, looks, weapon].
const CREW := {
	"Hakon": {"n": "Hakon", "what": "Ambarda 1 bölme fazla yer açar", "weapon": "axe", "look": {"tunic": Color(0.30, 0.20, 0.14), "hair": Color(0.45, 0.2, 0.08), "beard": 1.1, "helmet": true, "fur": true, "armor": 2, "braid": true}, "build": Vector3(1.05, 1.03, 1.05)},
	"Svala": {"n": "Svala", "what": "Bir kez yaranı sarar", "weapon": "spear", "look": {"tunic": Color(0.20, 0.30, 0.22), "hair": Color(0.62, 0.42, 0.18), "beard": 0.0, "long_hair": true, "woman": true, "armor": 1}, "build": Vector3(0.88, 0.95, 0.9)},
	"Freydis": {"n": "Freydis", "what": "Yelkeni daha çabuk çevirir", "weapon": "sword", "look": {"cast": "freydis", "tunic": Color(0.16, 0.33, 0.33), "hair": Color(0.72, 0.48, 0.20), "beard": 0.0, "long_hair": true, "woman": true, "armor": 1}, "build": Vector3(0.88, 0.95, 0.9)},
	"Bjorn": {"n": "Björn", "what": "Kapıları iki kat hızlı kırar", "weapon": "axe", "look": {"cast": "bjorn", "tunic": Color(0.26, 0.18, 0.13), "hair": Color(0.40, 0.18, 0.08), "beard": 1.4, "armor": 1}, "build": Vector3(1.06, 1.02, 1.06)},
	"Gunnar": {"n": "Gunnar", "what": "Uzaktan ok atar", "weapon": "bow", "look": {"cast": "gunnar", "tunic": Color(0.24, 0.30, 0.18), "hair": Color(0.36, 0.24, 0.13), "beard": 0.9, "hood": true}, "build": Vector3(1.0, 1.0, 1.0)},
	"Hallbjorn": {"n": "Hallbjörn", "what": "Kıyıları bilir: ganimet beşte bir artar", "weapon": "axe", "look": {"tunic": Color(0.34, 0.30, 0.26), "hair": Color(0.60, 0.50, 0.30), "beard": 1.5, "armor": 1}, "build": Vector3(1.08, 1.05, 1.08)},
}


static func state() -> Dictionary:
	return Hero.flags.get_or_add("shores", {})


## How things stand with a place: "", "raided", "trade", "tribute", "settled", "freed", "blessed", "cursed".
static func stands(id: String) -> String:
	return state().get(id, "")


static func known(id: String) -> bool:
	return Hero.raids >= int(PLACES[id]["after"])


static func first() -> bool:
	return Hero.raids == 0


# --- The plan ----------------------------------------------------------------

static func willing() -> Array:
	var out: Array = []
	for who: String in CREW:
		match who:
			"Hakon", "Svala": out.append(who)
			"Freydis":
				if Perks.allied and Folk.here(who) and not Folk.is_ill(who):
					out.append(who)
			"Hallbjorn":
				if Hero.has("hallbjorn"):
					out.append(who)
			_:
				if Hero.raids > 0 and Folk.here(who) and not Folk.is_ill(who) and not Crime.shunned(who):
					out.append(who)
	for id: String in Kin.kids():
		if Folk.here(id) and Folk.age(id) >= 15 and not Folk.is_ill(id):
			out.append(id)
	return out


static func label(who: String) -> String:
	return CREW[who]["n"] if CREW.has(who) else Folk.label(who)


static func gift(who: String) -> String:
	return CREW[who]["what"] if CREW.has(who) else "Senin kanın. Yanında öğrenir"


static func most() -> int:
	return 4 if Kingdom.crowned() else 3


static func spaces(plan: Dictionary) -> int:
	return SPACES + (1 if "Hakon" in plan["crew"] else 0) + Craft.rank("sea") + (2 if Hero.has("built_naust") else 0)


static func days(plan: Dictionary) -> int:
	return int(ceil(float(PLACES[plan["place"]]["days"]) * 2.0)) + 1


static func meals(plan: Dictionary) -> int:
	return (plan["crew"].size() + 1) * days(plan)


## Spaces of food the trip asks for; one space feeds a mouth for eight days.
static func food_need(plan: Dictionary) -> int:
	return int(ceil(meals(plan) / 8.0))


static func used(plan: Dictionary) -> int:
	var n := int(plan["food"])
	for g: String in GOODS:
		n += int(plan[g])
	return n


static func room(plan: Dictionary) -> int:
	return maxi(spaces(plan) - used(plan), 0) * WEIGHT


static func fresh() -> Dictionary:
	var plan := {"place": "monastery", "crew": [], "food": 0, "wool": 0, "hide": 0, "iron": 0, "wood": 0}
	pack(plan)
	return plan


## What an old hand would load: enough to eat, timber for a storm and, where
## there is a market, whatever sells.
static func pack(plan: Dictionary, crew := true) -> void:
	for who: String in willing():
		if crew and plan["crew"].size() < most() and not who in plan["crew"]:
			plan["crew"].append(who)
	for g: String in GOODS:
		plan[g] = 0
	plan["food"] = mini(food_need(plan), _food_spaces())
	if Inventory.get_amount("wood") >= UNITS:
		plan["wood"] = 1
	if plan["place"] == "town":
		for g: String in ["hide", "wool", "iron"]:
			while used(plan) < spaces(plan) - 3 and Inventory.get_amount(g) >= (int(plan[g]) + 1) * UNITS:
				plan[g] += 1


static func _food_units() -> int:
	return Inventory.get_amount("fish") + Inventory.get_amount("meat") + Inventory.get_amount("wheat")


## The village fills the first ship itself.
static func _food_spaces() -> int:
	return 9 if first() else _food_units() / UNITS


static func can_add(plan: Dictionary, what: String) -> bool:
	if used(plan) >= spaces(plan):
		return false
	if what == "food":
		return int(plan["food"]) < _food_spaces()
	return Inventory.get_amount(what) >= (int(plan[what]) + 1) * UNITS


## Takes the cargo out of the store as the ship leaves.
static func load_up(plan: Dictionary) -> void:
	var left := 0 if first() else int(plan["food"]) * UNITS
	for res: String in ["wheat", "fish", "meat"]:
		var n := mini(left, Inventory.get_amount(res))
		Inventory.add(res, -n)
		left -= n
	for g: String in GOODS:
		Inventory.add(g, -int(plan[g]) * UNITS)


# --- Home again ------------------------------------------------------------------

## What is told on the way back and what it changes; see Journey.settle.
static func settle(plan: Dictionary, outcome: String, lost: bool) -> Array:
	var id: String = plan["place"]
	var lines: Array = []
	for g: String in GOODS:
		var n := int(plan[g]) * UNITS
		if n > 0:
			Inventory.add(g, n / 2 if lost else n)
	match outcome:
		"trade":
			state()[id] = "trade"
			lines = ["Ambar boş gitti, kese dolu döndü.", "Dyflin'de adını kılıçsız öğrendiler."]
			Hero.write("Dyflin'de kılıç çekmeden kazandım.")
			Fame.add_player_fame(14)
			Hero.cunning += 1
		"tribute":
			state()[id] = "tribute"
			lines = ["Gümüşü kendileri taşıdı gemiye.", "Her bahar aynısını yollayacaklar. Korktukları sürece."]
			Hero.write("Dyflin haraç ödedi. Her bahar yine ödeyecek.")
			Fame.add_player_fame(18)
		"settled":
			state()[id] = "settled"
			lines = ["Arkanda bir ocak bıraktın. Hjaltland'da artık senin dilin konuşuluyor.", "Her mevsim oradan bir kayık gelecek."]
			Hero.write("Hjaltland'da yeni bir köy kurdum. İlk ocağı kendim yaktım.")
			Fame.add_player_fame(26)
		"allied":
			state()[id] = "allied"
			lines = ["Yaşlı Thora iskelede değil, suyun içinde el salladı.", "Adanın ağıllarında artık senin hakkın var."]
			Hero.write("Hjaltland'ı korsanlardan korudum. Karşılığında hiçbir şey istemedim.")
			Fame.add_player_fame(22)
		"freed":
			state()[id] = "freed"
			Hero.flags["hallbjorn"] = true
			lines = ["Üç boş kürek vardı giderken. Dönerken üçü de doluydu.", "Hallbjörn denizi görünce ağladı. Kimse bakmadı."]
			Hero.write("Thornbury'nin kafesinden üç kuzeyli çıkardım. Biri Hallbjörn.")
			Fame.add_player_fame(30)
			Hero.honor += 2
		"blessed":
			state()[id] = "blessed"
			lines = ["Avucunda tek bir kehribar. İçinde bir arı uyuyor.", "Dönüşte tek dalga bile gemiye değmedi."]
			Hero.write("Kutsal koruya bir şey bıraktım, bir şey aldım. Kehribarın içinde bir arı var.")
			Fame.add_player_fame(16)
			Hero.flags["amber"] = true
		"visit":
			lines = ["Bu kez kıyı aldı, siz vermediniz. Yine de herkes yerinde."]
		"raided":
			state()[id] = "raided"
		"cursed":
			state()[id] = "cursed"
			Hero.write("Kutsal koruyu soydum. Dönüşte üç gece kimse konuşmadı.")
	for who: String in Journey.fallen:
		if Folk.PEOPLE.has(who):
			Folk.ill[who] = 0
			lines.append("%s yaralı döndü. Yatağa düştü." % label(who))
	if Journey.silk > 0:
		var dear := Kin.spouse() if Kin.spouse() != "" else Kin.promised()
		if dear != "":
			Folk.deed("gift", dear)
			lines.append("İpeği %s'e verdin. Uzun süre konuşmadı, sonra güldü." % Folk.label(dear))
		else:
			Fame.add_player_fame(6)
			lines.append("Omzundaki ipeği bütün köy gördü.")
	return lines


## Far friends and payers remember every season.
static func season(spring: bool) -> void:
	if stands("isle") in ["settled", "allied"]:
		var mine := stands("isle") == "settled"
		Folk.food += 10 if mine else 4
		Inventory.add("wool", 6 if mine else 3)
		Folk.untold.append("Hjaltland'dan kayık geldi: kuru balık ve yün")
	if spring and stands("town") == "tribute":
		Inventory.add("gold", 45)
		Folk.untold.append("Dyflin'in haracı geldi: 45 altın")


static func tree(key: String) -> Dictionary:
	return TALKS[key.trim_prefix("raid:")]


const TALKS := {
	"gormla": {
		"start": {"t": "Ben Gormla. Bu limanda herkes konuşur, ben dinlerim. Omzunda kalkan, ambarında yün var. Hangisi için geldin?", "c": [
			["Yün için. Satmaya geldim.", "deal", {"raid": "deal"}],
			["[Cesaret 3] Kalkan için. Yetmiş altın ver, kalkan inik kalsın.", "pay", {"raid": "tribute"}, {"might": 3}],
			["İkisi için de değil. Her şeyi alacağız.", "war", {"raid": "war"}],
			["Önce etrafa bakayım.", "", {}]]},
		"deal": {"t": "Bak sen. Kuzeyliler saymayı öğrenmiş. Tezgâhlar senin. Muhafızlarım seni görmeyecek.", "c": [["Görüşürüz Gormla.", "", {}]]},
		"pay": {"t": "...Kardeşimi senin gibi biri öldürmüştü. O da gülmüyordu. Al. Her bahar yenisini yollarım. Ama o gün benim gibi biri gelirse, şaşırma.", "c": [["Bahara kadar.", "", {}]]},
		"war": {"t": "Yazık. Yünün iyi yündü. Muhafızlar!", "c": [["Skjaldborg!", "", {}]]}},
	"gormla_again": {
		"start": {"t": "Kuzeyli tüccarım geldi. Rüzgâr mı getirdi, borç mu?", "c": [["Dolu bir ambar getirdi.", "", {"raid": "deal"}], ["Bu kez her şeyi alacağız.", "war", {"raid": "war", "honor": -3}]]},
		"war": {"t": "Soframa oturmuştun. Muhafızlar!", "c": [["...", "", {}]]}},
	"gormla_pays": {
		"start": {"t": "Haracın yolda sanıyordum. Kendin mi taşıyacaksın?", "c": [["Hayır. Ticarete geldim.", "", {"raid": "deal"}], ["Az geldi. Hepsini alacağız.", "war", {"raid": "war", "honor": -2}]]},
		"war": {"t": "Demek kâğıt tutmuyormuş. Muhafızlar!", "c": [["...", "", {}]]}},
	"thora": {
		"start": {"t": "Alacak bir şey kalmadı. Dün gece Kara Yelkenliler geldi, ağılı yaktılar. 'Yarın yine geliriz' dediler. Yarın bugün. Sen de mi onlardansın?", "c": [
			["Hayır. Kalkanlarımız yanınızda.", "stand", {"raid": "defend", "honor": 2}],
			["Yalnızca su alıp gideceğiz.", "water", {"raid": "nothing"}],
			["Kalanı da ben alırım.", "take", {"raid": "war", "honor": -4}]]},
		"stand": {"t": "Kalkan mı? Bize mi? ...Çocukları kuleye kapatın! Kıyıya ateş yakın, gelsinler!", "c": [["Duvar kurun!", "", {}]]},
		"water": {"t": "Kuyu orada. Kovayı geri as. Gelenler onu da isteyecek.", "c": [["Dikkatli ol, ihtiyar.", "", {}]]},
		"take": {"t": "Demek deniz iki kere aynı yüzü yolluyor.", "c": [["...", "", {}]]}},
	"thora_after": {
		"start": {"t": "Gittiler. Sahiden gittiler. Burada rüzgârdan başka verecek bir şeyimiz yok. Ama toprak çok, el az. Ne istersin?", "c": [
			["Burada bir ocak yakayım. Adamlarım kalsın, köy kuralım. (1 bölme kereste)", "settle", {"raid": "settled"}, {"timber": 1}],
			["Hiçbir şey. Bir gün siz de bize bakarsınız.", "ally", {"raid": "allied", "honor": 2}]]},
		"settle": {"t": "O zaman yabancı değilsin. İlk taşı sen koy. Burada evler taştan olur, çünkü rüzgâr kıskançtır.", "c": [["İlk taş bu.", "", {}]]},
		"ally": {"t": "Ben seksen kış gördüm. Bunu söyleyen ikinci kişisin. Birincisi kocamdı.", "c": [["Kal sağlıcakla Thora.", "", {}]]}},
	"thora_home": {
		"start": {"t": "Ocağın hiç sönmedi. Çocuklar sırayla bekliyor başını. Ağıldan payını al, geminin ambarı aç kalmasın.", "c": [["Sağ ol Thora.", "", {"raid": "share"}]]}},
	"laima": {
		"start": {"t": "Sis seni buraya kadar bıraktı. Demek bir şey arıyorsun ya da bir şey taşıyorsun. Ağacın altında kehribar var. Herkes görür. Ağaç da alanı görür.", "c": [
			["Kendimden bir şey bırakmak istiyorum. (15 altın)", "give", {"raid": "blessed", "gold": -15, "honor": 1}, {"gold": 15}],
			["Ağaç görsün. Hepsini alıyorum.", "rob", {"raid": "rob", "honor": -3}],
			["Bu kemikler neden asılı?", "bones", {"cunning": 1}]]},
		"bones": {"t": "Yolu unutanlar sesi duysun diye. Kuş iyi ölüdür, uçmayı unutmaz. Şimdi söyle: bırakacak mısın, alacak mısın?", "c": [
			["Bırakacağım. (15 altın)", "give", {"raid": "blessed", "gold": -15, "honor": 1}, {"gold": 15}], ["Alacağım.", "rob", {"raid": "rob", "honor": -3}], ["Düşüneceğim.", "", {}]]},
		"give": {"t": "Ağaç saymaz, tartar. Al şunu. İçindeki arı bin yaz önce bir çiçekten dönüyordu. Sen de dönersin.", "c": [["Dönerim.", "", {}]]},
		"rob": {"t": "Koş o zaman. Ben bağırmam. Kemikler bağırır.", "c": [["...", "", {}]]}},
	"laima_again": {
		"start": {"t": "Arı hâlâ uyuyor mu? Ağaç seni tanıdı. Bu kez kehribarı pazardaki gibi alabilirsin.", "c": [["30 altına kehribar al, evde iki katına satılır", "", {"gold": -30, "raid": "amber"}, {"gold": 30}], ["Yalnızca selam vermeye geldim.", "", {"raid": "blessed"}]]}},
}
