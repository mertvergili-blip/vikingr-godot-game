class_name Allies

## The two who lead the neighbours: what they look like, what they care for,
## what they say at a feast, and where they stand with the hero afterwards.
## Both tell it all before they come; the feast only asks if anyone listened.

const MEAT := 8
const WHEAT := 8
## Warmth an oath between equals needs, and one that also brings a tribute.
const OATH := 5
const TRIBUTE := 7
## Below this they leave with a grudge.
const SOUR := 2
## Days until one who left without an oath can be asked again.
const AGAIN := 4

const SEATS := {
	"right": "Sağıma otur, yüksek koltuğun yanına.",
	"fire": "Ateşin başındaki sedir senin.",
	"door": "Kapının yanında yer var.",
}
## words, what it costs
const GIFTS := {
	"hide": ["Bu postları kendi elimle aldım. Senin. 3 post.", {"hide": 3}],
	"wood": ["Kayığına yüklet: 10 odun.", {"wood": 10}],
	"gold": ["Bu kese senin. 20 altın.", {"gold": 20}],
	"word": ["Armağanım dostluğumdur.", {}],
}
const CUPS := {
	"sea": "Denizde kalanlara!",
	"silver": "Dolu limanlara, dolu keselere!",
	"self": "Bana! Bu koltuğu alan adama!",
}
const HUSH := {
	"shield": ["Otur, Steinar. Misafirim benim ekmeğimi yiyor.", {"honor": 1}],
	"joke": ["[Kurnazlık] Kızmayın. Kimse yanına oturmayınca böyle olur.", {"cunning": 1}],
	"laugh": ["[Steinar'la birlikte gül]", {"might": 1}],
}

const LIST := {
	"Arnkel": {
		"role": "Silfrvik'in reisi", "at": "Silfrvik", "flag": "silfrvik",
		"look": {"tunic": Color(0.33, 0.10, 0.09), "trim": Color(0.90, 0.70, 0.30), "hair": Color(0.56, 0.44, 0.32), "beard": 1.5, "long_hair": true, "years": 50, "fur": true, "cape": Color(0.15, 0.24, 0.40)},
		"call": {
			"start": {"t": "Demek Halvard'ın koltuğunda artık sen oturuyorsun. Gençmişsin. Ne istiyorsun?", "c": [
				["Salonuma gel, soframa otur.", "come", {}], ["Seni neyin sevindirdiğini bilmek isterim.", "likes", {}], ["Halvard seni neden hiç çağırmadı?", "past", {}]]},
			"again": {"t": "Yine sen. Geçen sefer iyi ayrılmadık. Söyle.", "c": [
				["Bir şansım daha olsun. Soframa gel.", "come", {}], ["Neyi yanlış yaptım?", "likes", {}], ["Seni kıran neydi?", "past", {}]]},
			"likes": {"t": "Sandığım gümüş dolu, kimse bana altın vermesin. Bacağım sakat, yirmi yıldır avlanamadım. Kendi vurduğun hayvanın postu... işte onu satın alamam.", "c": [
				["Halvard'la aranızda ne geçti?", "past", {}], ["Anladım. Salonuma gel.", "come", {}]]},
			"past": {"t": "Çağırdı. Yirmi yıl önce. Beni ta aşağıya, kapıya yakın oturttu. Yüksek koltuğu göremedim bile. Çorbamı içtim, bir daha da gelmedim.", "c": [
				["Seni ne sevindirir?", "likes", {}], ["Benim salonumda böyle olmaz. Gel.", "come", {}]]},
			"come": {"t": "Gelirim. Yarın suyu geçerim. Ama bil {name}: oturduğum yer, adımın yeridir.", "c": [
				["Bekliyorum.", "", {"summon": "Arnkel"}], ["Daha hazır değilim.", "", {}]]}},
		"hello": "Salonun büyükmüş, {name}. Bakalım içindeki yer de öyle mi. Nereye oturuyorum?",
		"seat": {"right": [2, "Yüksek koltuğun yanı... Halvard'ın bana yirmi yıl çok gördüğü yer."], "fire": [-1, "Ateş başı yaşlılara iyidir. Ben reisim."], "door": [-3, "Yine kapı. Yirmi yıl sonra yine kapı!"]},
		"gift": {"hide": [2, "Bunu sen mi vurdun? Şu ok deliğine bak... Bacağımı unuttum bir an."], "wood": [0, "Odun. Ormanım var ama sağ ol."], "gold": [-1, "Gümüş tüccarına altın mı veriyorsun?"], "word": [-1, "Eli boş dostluk. Hm."]},
		"cup": {"sea": [1, "Denizde kalanlara. Bende de var birkaç isim."], "silver": [2, "Hah! Buna içerim! Silfrvik'e!"], "self": [-1, "Ev sahibi kendine içerse misafire ne kalır?"]},
		"taunt": "Silfrvik'te kılıç sallanmazmış, tartılırmış. Öyle mi, tüccar?",
		"hush": {"shield": [2, "Sözünü tutan bir salon. Halvard bunu hiç yapmadı."], "joke": [1, "Hah! İyi dedin. Oturayım da sırıtsın."], "laugh": [-3, "Gülün. Ben de fiyatlarımı düşünürken gülerim."]},
		"ready": "Yüksek koltuğa yakın oturdum, söz dinledim, iyi içtim. Silfrvik'in reisi sana ne diyeceğini merak ediyor.",
		"swear": "Ateşin sönerse gemilerim yanar gibi koşar. Halkaya elimi koyuyorum: Silfrvik senin dostundur.",
		"pay": "...Bunu başka biri söylese kalkardım. Peki. Her mevsim yirmi altın. Bir de dostluğum.",
		"refuse": "Pay mı? Ben senin köylün müyüm? Kalksın gemim. Yemin falan yok.",
		"wait": "Öyle olsun. Yemin aceleye gelmez.",
		"calm": "Fena değildi. Ama bir yemin için elimi uzatacak kadar değil. Belki başka bir gece.",
		"sour": "Soğuk oturdum, soğuk kalkıyorum. Silfrvik'te fiyatların değiştiğini görürsün.",
		"talk": {"new": "Ben reislerle konuşurum. Sen gümüşünü tezgâhta bırak.", "none": "Koltuk değiştirmiş diyorlar. Karşıdan duman görüyorum, davet görmüyorum.", "called": "Yarın geçiyorum suyu. En iyi kürkümü çıkardım.",
			"ally": "Dostum! Pazarda senden eksik para alan varsa bana söyle.", "sour": "Soğuk sedirini hâlâ hatırlıyorum."},
		"barks": {"ally": "İyi bira bu! Silfrvik'te su katarlar.", "calm": "Sofran dolu. Gözüm de doydu.", "sour": "Gemim hazır mı, biri baksın."}},
	"Gro": {
		"role": "Hrafney'in büyüğü", "at": "Hrafney", "flag": "hrafney",
		"look": {"tunic": Color(0.20, 0.24, 0.32), "trim": Color(0.62, 0.56, 0.44), "hair": Color(0.70, 0.69, 0.67), "beard": 0.0, "long_hair": true, "woman": true, "years": 66, "fur": true},
		"call": {
			"start": {"t": "Reis olmuşsun, {name}. Kuzgunlar söyledi, ben de inandım. Kayıkla buraya laf taşımaya gelmedin ya?", "c": [
				["Salonuma gel, soframa otur.", "come", {}], ["Hrafney'in neye ihtiyacı var?", "likes", {}], ["Bu adada yalnız mısın?", "past", {}]]},
			"again": {"t": "Geçen sefer üşüyerek döndüm, {name}. Yine de dinliyorum.", "c": [
				["Bir şansım daha olsun. Soframa gel.", "come", {}], ["Neyi yanlış yaptım?", "likes", {}], ["Kimleri özlüyorsun?", "past", {}]]},
			"likes": {"t": "Burada ağaç yok. Altın yanmaz, post yanmaz. Odun yanar. Bir de bu kemikler var: rüzgârdan uzak, alevin dibinde bir yer bulsam kalkmam.", "c": [
				["Kimlerin var senin?", "past", {}], ["Anladım. Salonuma gel.", "come", {}]]},
			"past": {"t": "Torunum Inga. Bir de iki oğlum vardı. Deniz verdi, deniz aldı. Artık kimse adlarını anmıyor. Ben anıyorum.", "c": [
				["Ada ne ister?", "likes", {}], ["Bizim sofrada anılırlar. Gel.", "come", {}]]},
			"come": {"t": "Bu yaştan sonra suyu geçmek... Peki. Yarın gelirim. Kark kürek çeker, ben söylenirim.", "c": [
				["Bekliyorum.", "", {"summon": "Gro"}], ["Daha hazır değilim.", "", {}]]}},
		"hello": "Ah, duman kokusu. Ağaç kokusu! Rüzgâr kemiklerime işledi, {name}. Nereye oturayım?",
		"seat": {"right": [0, "Onur büyük, teşekkür ederim. Ama burası esiyor, oğlum da yok ki yaslanayım."], "fire": [2, "Ateşin dibi. Bunu hatırlamışsın. Dur, ellerimi uzatayım."], "door": [-3, "Kapı aralığı. Adada rüzgâr bedavaydı, buraya kadar gelmeme gerek yoktu."]},
		"gift": {"hide": [1, "Yumuşakmış. Inga'yı sararım bununla."], "wood": [2, "On odun! Bu bizim on akşamımız, {name}."], "gold": [-1, "Altın. Adada taş çok, bu da onlardan biri."], "word": [0, "Söz de ısıtır. Biraz."]},
		"cup": {"sea": [2, "...İki oğluma. Onları biri andı. Sağ ol."], "silver": [-1, "Bizim limanımız boş, {name}."], "self": [-1, "Gençsin. Geçer."]},
		"taunt": "Hrafney'in reisi bir nine mi? Adada erkek mi kalmadı?",
		"hush": {"shield": [2, "Bırak, alışığım. Ama sen alışma, böyle kal."], "joke": [1, "Hih. Nine yine de onun yanına oturmaz."], "laugh": [-3, "Oğullarım olsa gülemezdiniz."]},
		"ready": "Ayaklarım ısındı. Yıllardır ilk kez. Söyle bakalım, söylemek istediğin bir şey var, görüyorum.",
		"swear": "Tepedeki ateş artık ikimizin. Sen sönersen biz yakarız. Hrafney söz verdi, kuzgunlar duydu.",
		"pay": "Az olan azdan verir. Her mevsim balığımızın bir kısmı senindir. Peki, {name}.",
		"refuse": "Bizden mi? Balık kılçığından başka neyimiz var? Yok, {name}. Kark, kayığı hazırla.",
		"wait": "Acelesi yok. Deniz yerinde duruyor.",
		"calm": "Karnım doydu. Yemin başka şey, o yürek ister. Yine çağır.",
		"sour": "Evime döneyim. Orada rüzgâr en azından beni tanır.",
		"talk": {"called": "Yarın geliyorum. Inga saçımı ördü, gülme.", "ally": "Ateşin bizim, ateşimiz senin. Hoş geldin {name}.", "sour": "Ayaklarım o geceden beri ısınmadı."},
		"barks": {"ally": "Bu ateşin sesi... ağaç böyle mi konuşurmuş.", "calm": "Çorbanız tuzlu. İyi tuzlu.", "sour": "Bir battaniye isteyeyim mi, istemeyeyim mi..."}},
}


# --- Where they stand -------------------------------------------------------

## "" before any feast, then "oath", "tribute", "calm" or "sour".
static func pact(who: String) -> String:
	return Hero.flags.get("pact_" + LIST[who]["flag"], "")


static func sworn(who: String) -> bool:
	return pact(who) in ["oath", "tribute"]


static func called(who: String) -> bool:
	return Hero.flags.has("summon_" + who)


## Called on an earlier day: they have crossed the water.
static func waiting() -> Array:
	return LIST.keys().filter(func(w: String) -> bool: return called(w) and GameClock.day > int(Hero.flags["summon_" + w]))


static func days_left(who: String) -> int:
	return maxi(int(Hero.flags.get("host_" + who, -99)) + AGAIN - GameClock.day, 0)


static func can_call(who: String) -> bool:
	return Hero.has("chief") and not called(who) and not sworn(who) and days_left(who) == 0


static func words(who: String) -> String:
	var t: Dictionary = LIST[who]["talk"]
	var key := "called" if called(who) else "ally" if sworn(who) else "sour" if pact(who) == "sour" else "none" if Hero.has("chief") else "new"
	return t.get(key, "")


## A row for their window across the water, or none.
static func call_row(who: String, action: Callable) -> Array:
	if not Hero.has("chief") or called(who) or sworn(who):
		return []
	var left := days_left(who)
	return [{"icon": "meat", "title": "Salonuna çağır", "detail": "Büyük şölen: %d et, %d buğday. Dinle, ne sevdiğini söylüyor" % [MEAT, WHEAT] if left == 0 else "%d gün sonra yeniden sorabilirsin" % left,
		"buttons": [["Konuş", left == 0, action]]}]


## What a pact is worth in gold at the stalls of Silfrvik.
static func market() -> float:
	return 1.15 if sworn("Arnkel") else 0.75 if pact("Arnkel") == "sour" else 1.0


static func standing() -> String:
	var out: Array = []
	for who: String in LIST:
		if pact(who) != "":
			out.append("%s: %s." % [LIST[who]["at"], {"oath": "yeminli dost", "tribute": "dost, pay veriyor", "calm": "tanıdık", "sour": "dargın"}[pact(who)]])
	return " ".join(out)


## Once a season, with the village's own share.
static func send_goods() -> void:
	if pact("Arnkel") == "tribute":
		Inventory.add("gold", 20)
		Folk._tell("Silfrvik payını gönderdi: 20 altın.")
	elif pact("Arnkel") == "oath":
		Inventory.add("iron", 3)
		Folk._tell("Arnkel'den dost armağanı geldi: 3 demir.")
	if pact("Gro") == "tribute":
		Inventory.add("fish", 10)
		Folk._tell("Hrafney payını gönderdi: 10 balık.")
	elif pact("Gro") == "oath":
		Inventory.add("wool", 4)
		Folk._tell("Gro'dan dost armağanı geldi: 4 yün.")


static func rumors() -> Array[String]:
	var out: Array[String] = []
	if not Hero.has("chief"):
		return out
	var here := waiting()
	if not here.is_empty():
		var who := " ve ".join(here)
		if fed():
			out.append("%s seni bekliyor: yüksek koltuğa otur" % who)
		else:
			out.append("%s geldi. Sofra için et %d/%d, buğday %d/%d" % [who, mini(Inventory.get_amount("meat"), MEAT), MEAT, mini(Inventory.get_amount("wheat"), WHEAT), WHEAT])
		return out
	for who: String in LIST:
		if called(who):
			out.append("%s yarın geliyor. Sofraya %d et, %d buğday gerek" % [who, MEAT, WHEAT])
			return out
	if Rowboat.mended():
		for who: String in LIST:
			if can_call(who):
				out.append("%s %s çağır" % ["Silfrvik'in reisini" if who == "Arnkel" else "Hrafney'den Gro'yu", "salonuna"])
				return out
	return out


static func fed() -> bool:
	return Inventory.get_amount("meat") >= MEAT and Inventory.get_amount("wheat") >= WHEAT


# --- The feast --------------------------------------------------------------

static func worth(who: String, step: String, pick: String) -> int:
	return int(LIST[who][step][pick][0])


static func answer(who: String, step: String, pick: String) -> String:
	return LIST[who][step][pick][1]


## What they bring along: a lit beacon is not forgotten, nor a great name.
static func before(who: String) -> int:
	if who == "Gro":
		return 2 if Hero.has("isle_fire") else 0
	return 1 if Fame.player_fame >= 200 else 0


static func feeling(score: int) -> String:
	return "kırgın" if score < 0 else "mesafeli" if score < SOUR else "tartıyor" if score < OATH else "yanında" if score < TRIBUTE else "hayran"


## Trees for the talk window: "ally:<who>:<step>[:<seats already given>]".
static func tree(path: String) -> Dictionary:
	var p := path.split(":")
	var who := p[1]
	var list: Array = []
	match p[2]:
		"call":
			var out: Dictionary = LIST[who]["call"].duplicate()
			if pact(who) != "":
				out["start"] = out["again"]
			return out
		"seat":
			for s: String in SEATS:
				if not (p.size() > 3 and p[3] == s and s == "right"):
					list.append([SEATS[s], "", {"host": s}])
			return {"start": {"t": LIST[who]["hello"], "c": list}}
		"gift":
			for g: String in GIFTS:
				var e: Dictionary = {"host": g}
				for res: String in GIFTS[g][1]:
					e[res] = -GIFTS[g][1][res]
				list.append([GIFTS[g][0], "", e, GIFTS[g][1]])
			return {"start": {"t": "Armağan vakti. Herkes eline bakıyor, {name}. %s için ne hazırladın?" % who, "c": list}}
		"cup":
			for c: String in CUPS:
				list.append([CUPS[c], "", {"host": c}])
			return {"start": {"t": "Kadehler doldu. İlk sözü ev sahibi söyler. Kime içiyoruz?", "c": list}}
		"hush":
			for h: String in HUSH:
				var e: Dictionary = HUSH[h][1].duplicate()
				e["host"] = h
				list.append([HUSH[h][0], "", e])
			return {"start": {"t": LIST[who]["taunt"], "c": list}}
	return {"start": {"t": LIST[who]["ready"], "c": [
		["Eşit iki dost olalım. Halkaya yemin edelim.", "", {"host": "oath"}],
		["Yemin edelim. Sen de bana her mevsim pay gönder.", "", {"host": "tribute"}],
		["Bu gece yalnız içelim.", "", {"host": "wait"}]]}}
