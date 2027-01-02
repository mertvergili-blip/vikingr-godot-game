class_name Street
extends Node3D

## What people say to one another and to the hero without being asked: they
## drop by each other's work, greet by the hour, and see what has changed
## about somebody. Nothing said lately is said again.

## First lines and answers. when: a test, or "" for always.
const CHATS := [
	["", ["Hava döndü gibi.", "Dizim sabahtan beri söylüyor.", "Senin dizin her gün bir şey söylüyor."]],
	["", ["Elindeki iş ne zaman biter?", "Bittiği zaman.", "Sordum, sormaz olaydım."]],
	["", ["Dün gece bir ses duydun mu?", "Rüzgârdır.", "Rüzgâr kapı çalmaz."]],
	["", ["Ekmeğin var mı fazladan?", "Yarım somun var. Akşama uğra.", "Ben de peynir getiririm."]],
	["", ["Bu sene uzun sürdü.", "Hepsi uzun sürüyor artık.", "Yaşlanıyoruz desene."]],
	["", ["Çatıya baktın mı, otu kabarmış.", "Yağmur gelmeden bastırırım.", "Merdiveni ben tutarım."]],
	["", ["Annemin bir türküsü vardı...", "Söyleme, yine aklımda kalır.", "Söyledim bile."]],
	["", ["Rüyamda deniz taştı.", "Auður'a anlat.", "Anlattım. Sustu. O daha kötü."]],
	["", ["Bıçağın körelmiş.", "Bileyi taşı Björn'de.", "Ben de ona gidiyordum."]],
	["", ["Ayağın nasıl oldu?", "Basınca acıyor.", "Basma o zaman."]],
	["morning", ["Erkencisin.", "Uyku tutmadı.", "Ay büyüyor, ondan."]],
	["morning", ["Çiy kalın bugün.", "Gün sıcak olacak demek.", "Ya da yağmur. Çiy de yalan söyler."]],
	["late", ["Gün çabuk bitti.", "İş bitmedi ama.", "İş bitmez zaten."]],
	["late", ["Ateşe geliyor musun?", "Elimi yıkayayım, gelirim.", "Yerini tutarım."]],
	["rain", ["Islanıyorsun.", "Sen kuru musun sanki?", "...Haklısın."]],
	["rain", ["Bu yağmur tarlaya iyi gelir.", "Kemiğe gelmiyor."]],
	["winter", ["Ambarı gördün mü?", "Gördüm. Saymak istemedim.", "Ben saydım. Sen sayma."]],
	["winter", ["Odun yetecek mi?", "Az yakarsak.", "Az yakmaktan öldü dedem."]],
	["winter", ["Nefesin dondu sakalında.", "Çözülünce su içerim.", "Çorba iç, çorba."]],
	["summer", ["Geceler aydınlık, uyuyamıyorum.", "Gözüne bez bağla.", "Bağladım. Horoz bağlamadı."]],
	["young", ["Yarışalım mı?", "Geçen sefer ağladın.", "Ağlamadım! Terdi o."]],
	["young", ["Kurbağa buldum.", "Göster!", "Yedim demedim ki, kaçtı."]],
	["warm", ["Dün için sağ ol.", "Ne yaptım ki?", "Dinledin. Yeter."]],
	["warm", ["Yüzün gülüyor bugün.", "Seni gördüm, ondandır.", "Hadi oradan!"]],
	["warm", ["Sana bir şey ayırdım.", "Ne bu?", "Sabret. Akşam görürsün."]],
	["warm", ["Hatırlıyor musun, kayık devrilmişti...", "Anlatma!", "Ayakkabın hâlâ orada."]],
	["cold", ["Yolumun üstündesin.", "Yol geniş.", "Değilmiş."]],
	["cold", ["Bana mı baktın?", "Arkandaki ağaca baktım.", "Ağaç daha güzel, doğru."]],
]
const SHOUTS := [["Yüzümü görmek istemiyorsan dön arkanı!", "Döndüm bile!"], ["Hâlâ özür bekliyorum!", "Çok beklersin!"], ["Söyleyeceğim var da sana söylemem!", "Söyleme o zaman!"]]
const GOOD_NEWS := [["Halfdan'ın kanı, belli.", "Ben demiştim."], ["Aferin. Beklemezdim.", "Ben beklerdim."], ["Gözümle görsem inanırdım.", "Gören anlattı."]]
const BAD_NEWS := [["Babası duymasın.", "Babası duyamaz artık."], ["Gözüm zaten tutmamıştı.", "Yüzüne söyle o zaman."], ["Yazık. Yüzüne bakınca anlaşılmıyor.", "Anlaşılmaz zaten."]]

## Greetings: by the hour, then by how they feel about the hero.
const HELLO := {
	"morning": ["Günaydın, {name}.", "Erken kalkan yol alır.", "Gün seninle mi doğdu?", "Günaydın. Ateşte çorba var.", "Uykunu almışsın."],
	"noon": ["Kolay gelsin, {name}.", "Selam, {name}.", "Güneş tepede, gölge bul.", "İyi günler sana.", "Nereye böyle?"],
	"evening": ["Gün bitti, otur biraz.", "İyi akşamlar, {name}.", "Yoruldun mu, {name}?", "Akşam serin. Omzunu ört."],
	"night": ["Bu saatte mi, {name}?", "Ay ışığı yeter mi sana?", "Uyu artık. Yarın da gün var.", "Karanlıkta ayağına dikkat."],
}
const DEAR := ["Hah, {name}! Seni görmek iyi geldi.", "Gel bakayım buraya, {name}.", "Dostum! Neredeydin?", "Kapım açık, biliyorsun.", "Seni anıyorduk, kulağın çınladı mı?"]
const SOUR := ["...", "Sen miydin.", "Selam vermeyeceğim. Verdim say.", "Yoluna git.", "İşim var."]

## What is seen on the hero: lines per state.
const SEEN := {
	"blood": ["Üstün başın kan! Senin mi, başkasının mı?", "Kan içindesin. Denize gir önce, sonra konuşuruz.", "Ellerin... Ne yaptın sen?", "Çocuklar görmesin seni böyle. Yıkan."],
	"armed": ["İndir onu. Burada düşman yok.", "Silahını kınına sok, {name}. Köydesin.", "Çelikle selam verilmez."],
	"hurt": ["Ayakta zor duruyorsun. Otur, bir şey ye.", "Yaran açık. Auður baksın.", "Yüzün kireç gibi, {name}."],
	"wet": ["Denize mi düştün?", "Sırılsıklamsın. Ateşe yaklaş."],
	"mount": ["Atın ne güzel. Sen de fena durmuyorsun üstünde.", "Yukarıdan bakmak nasıl?"],
	"back": ["Döndün! Günlerdir yola bakıyorum.", "Günlerdir yoktun. Ateşteki yerin soğudu."],
}
const NEWLY := {
	"pelt": ["O post... Ayı mıydı? Tek başına mı?", "Yeni pelerin! Ayı onu daha iyi taşıyordu ama sana da yakışmış."],
	"tattoo": ["Kolundaki yeni. Acıdı mı?", "O işareti tanıyorum. Hafife alma."],
	"sword": ["Belindeki kılıç mı? Artık çiftçi değilsin desene.", "Kılıç ha. Baban baltayla da idare ederdi."],
	"mail": ["Zırh giymişsin. Ağır mı?", "Halka halka demir... Björn kaç gece uyumadı buna?"],
	"chief": ["O pelerin omzuna oturmuş, reisim.", "Reis pelerini! Dur, bir bakayım."],
	"bow": ["Babanın yayı o. Gerebiliyor musun?"],
	"scar": ["O iz yeni. Nerede aldın?", "Yara izi yakışmış. Karşındakine ne oldu?", "Bir iz daha. Annen görmesin."],
	"grey": ["Saçına ak düşmüş, {name}.", "Yıllar sana da uğramış."],
}

static var current: Street
## The last things said, so that they are not said again soon.
static var _lately: Array = []

var _wait := 14.0
var _pair: Array = []
var _lines: Array = []
var _turn := 0
var _clock := 0.0
var _far_apart := false
var _mood := 0


func _ready() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## One of these that nobody has said for a while.
static func fresh(list: Array) -> String:
	var left := list.filter(func(l: String) -> bool: return not _lately.has(l))
	if left.is_empty():
		# All of them are worn: the one heard longest ago.
		left = [list.reduce(func(a: String, b: String) -> String: return a if _lately.rfind(a) < _lately.rfind(b) else b)]
	var line: String = left.pick_random()
	_lately.append(line)
	if _lately.size() > 90:
		_lately.pop_front()
	return line


# --- a word for the hero --------------------------------------------------

## What this one says as the hero comes by: [line, smile, brow], or [].
static func word(npc: Node3D, hero: Node3D) -> Array:
	var who := String(npc.name)
	var said := _about_state(npc, who, hero)
	if not said.is_empty():
		return [Story.fill(said[0]), said[1], said[2]]
	if Crime.shunned(who):
		return [fresh(["Yasadışıyla konuşmam.", "Önce bedelini öde.", "Sana satacak sözüm yok."]), -0.6, -0.8]
	var b := Folk.bond(who)
	if npc.greeted != GameClock.day and Folk.PEOPLE.has(who):
		npc.greeted = GameClock.day
		var lines: Array = SOUR if b < -3.0 else DEAR if b >= 9.0 and randf() < 0.55 else HELLO[hour()]
		if b >= -3.0:
			npc.salute(b >= 5.0)
		return [Story.fill(fresh(lines)), clampf(b / 14.0, -0.5, 1.0), 0.3 if b >= 0.0 else -0.4]
	for other: String in Folk.at_odds(who):
		if npc.saw.get("odds", -1) != GameClock.day:
			npc.saw["odds"] = GameClock.day
			return [fresh(["Bana %s deme. Duymak istemiyorum.", "%s ile aynı ateşe oturmam.", "%s özür dilemeden yüzüne bakmam."]) % Folk.label(other), -0.5, -0.7]
	return [Story.bark(who), clampf(b / 20.0, -0.4, 0.8), 0.0]


static func hour() -> String:
	var t := GameClock.time_of_day
	return "night" if t < 0.22 or t > 0.88 else "morning" if t < 0.40 else "noon" if t < 0.68 else "evening"


static func _about_state(npc: Node3D, who: String, hero: Node3D) -> Array:
	var day := GameClock.day
	var saw: Dictionary = npc.saw
	var b := Folk.bond(who)
	if hero.bloody() and int(saw.get("blood", -1)) != day:
		saw["blood"] = day
		if who == "Steinar":
			return ["Kan yakışmış. Sonunda bir şeye benzedin.", 0.5, 0.3]
		if npc.tall_as() < 0.9:
			return ["O kan mı? Gerçek kan mı?!", -0.6, 1.0]
		return [fresh(SEEN["blood"]), -0.5, 0.9]
	if hero.armed and not Sound.battle and not Uprising.raging and Time.get_ticks_msec() - int(saw.get("armed", -99999)) > 50000:
		saw["armed"] = Time.get_ticks_msec()
		return [fresh(SEEN["armed"]), -0.6, -0.9 if npc.stout() else 0.8]
	if Hero.health < 38.0 and int(saw.get("hurt", -1)) != day:
		saw["hurt"] = day
		return [fresh(SEEN["hurt"]), -0.3, 0.8] if b > -6.0 else ["Topallıyorsun. Güzel.", 0.4, -0.3]
	if int(saw.get("met", day)) < day - 2:
		saw["met"] = day
		return [fresh(SEEN["back"]), 0.9, 0.7]
	saw["met"] = day
	var news := {"chief": Hero.has("chief"), "pelt": Hero.pelt, "mail": Hero.armor() >= 2, "sword": Hero.sword, "tattoo": Hero.tattoo != "", "bow": Hero.bow, "scar": not Wounds.scars().is_empty(), "grey": Folk.hero_age() >= 42}
	for what: String in news:
		if news[what] and Folk.PEOPLE.has(who) and Folk.first_sight(who, what) and randf() < 0.7:
			return [fresh(NEWLY[what]), 0.5, 1.0]
	if hero.mount and int(saw.get("mount", -1)) != day:
		saw["mount"] = day
		return [fresh(SEEN["mount"]), 0.6, 0.5]
	return []


# --- between themselves ---------------------------------------------------

func _process(delta: float) -> void:
	if not SaveGame.active:
		return
	if not _pair.is_empty():
		_go_on(delta)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 4.0
	var hud := Interactable.hud(self)
	if hud.talking() or hud.solemn or Sound.battle or Uprising.raging or Curtain.is_closed():
		return
	_bring_together()


func _free(v: Node3D) -> bool:
	return v.visible and v.at_leisure()


func _bring_together() -> void:
	var hero: Node3D = get_tree().get_first_node_in_group("player")
	if hero == null or Indoors.sealed(hero.global_position):
		return
	var near := get_tree().get_nodes_in_group("villager").filter(func(v: Node3D) -> bool: return Folk.PEOPLE.has(String(v.name)) and v.global_position.distance_to(hero.global_position) < 34.0 and _free(v))
	near.shuffle()
	for a: Node3D in near:
		for b: Node3D in near:
			var far := a.global_position.distance_to(b.global_position)
			if a == b or far > 17.0 or (a.tall_as() < 0.9) != (b.tall_as() < 0.9):
				continue
			start(a, b)
			return


## a walks over to b, or shouts across if they have fallen out.
func start(a: Node3D, b: Node3D) -> void:
	_mood = Folk.tie(String(a.name), String(b.name))
	_far_apart = Folk.feuds.has(Folk.pair(String(a.name), String(b.name)))
	_pair = [a, b]
	_turn = 0
	_clock = 0.0
	_lines = _what_about(a, b)
	a.visit(b, 5.0 if _far_apart else 1.15 + 0.25 * randf())


func _what_about(a: Node3D, b: Node3D) -> Array:
	if _far_apart:
		return SHOUTS.pick_random()
	var who := String(a.name)
	var ear := String(b.name)
	# News of the hero comes first, and now the other one knows it too.
	var worth: Array = Folk.memory.get(who, []).filter(func(m: Array) -> bool: return String(Folk.DEEDS[m[0]]["heard"]) != "" and m[4] != ear and not Folk._knows(ear, m[0], m[4]))
	if not worth.is_empty() and randf() < 0.45 and who != "Steinar":
		var m: Array = worth.pick_random()
		var weight: int = Folk.DEEDS[m[0]]["spread"]
		if weight != 0:
			Folk._remember(ear, m[0], weight if ear != "Steinar" else -signi(weight), who, m[4])
			var end: Array = (GOOD_NEWS if weight > 0 else BAD_NEWS).pick_random()
			return ["Duydun mu? " + told(String(Folk.DEEDS[m[0]]["heard"]).replace("{o}", Folk.label(m[4]))), end[0], end[1]]
	var fits := CHATS.filter(func(c: Array) -> bool: return _holds(c[0], a) and not _lately.has(c[1][0]))
	if fits.is_empty():
		_lately.clear()
		fits = CHATS.filter(func(c: Array) -> bool: return _holds(c[0], a))
	# What belongs to the moment is likelier than the weather.
	var apt := fits.filter(func(c: Array) -> bool: return c[0] != "")
	var c: Array = (apt if not apt.is_empty() and randf() < 0.6 else fits).pick_random()
	_lately.append(c[1][0])
	return c[1]


## "getirmişsin" is said to the hero; to others it is "getirmiş".
static func told(heard: String) -> String:
	var re := RegEx.create_from_string("(m[iıuü]ş)s[iıuü]n\\b")
	return Hero.hero_name + ", " + heard.left(1).to_lower() + re.sub(heard.substr(1), "$1", true) + "."


func _holds(when: String, a: Node3D) -> bool:
	if a.tall_as() < 0.9:
		return when == "young"
	match when:
		"": return true
		"morning": return hour() == "morning"
		"late": return hour() == "evening"
		"rain": return Sound.rain > 0.25
		"winter": return GameClock.is_winter()
		"summer": return GameClock.season() == 1
		"warm": return _mood >= 5
		"cold": return _mood <= -2
	return false


func _go_on(delta: float) -> void:
	var a: Node3D = _pair[0] if is_instance_valid(_pair[0]) else null
	var b: Node3D = _pair[1] if is_instance_valid(_pair[1]) else null
	_clock += delta
	if a == null or b == null or not a.still_with(b) or not b.can_host(a) or _clock > 40.0:
		_part(a, b)
		return
	if not a.arrived:
		return
	b.host(a)
	if _turn >= _lines.size():
		if _clock > 0.0:
			if not _far_apart and _mood > -2 and randf() < 0.3:
				Folk.warm(String(a.name), String(b.name), 1)
			_part(a, b)
		return
	if _clock < 0.0:
		return
	var who := a if _turn % 2 == 0 else b
	var line: String = _lines[_turn]
	var time := 1.5 + line.length() * 0.055
	_clock = -time - 0.35
	var ease := -0.5 if _far_apart or _mood <= -2 else clampf(0.15 + _mood * 0.08, 0.0, 0.9)
	a.air(who == a, ease, -0.8 if _far_apart else 0.2)
	b.air(who == b, ease, -0.8 if _far_apart else 0.1)
	if who == a and _turn == 0 and not _far_apart:
		b.nod()
	_turn += 1
	Story.may_speak()
	Interactable.hud(self).bark(who, line, time)


func _part(a: Node3D, b: Node3D) -> void:
	for v: Node3D in [a, b]:
		if v:
			v.leave()
	_pair.clear()
	_wait = randf_range(16.0, 34.0)
