extends Node

## The village as a living memory: who lives here, what each of them knows
## about the hero, who told them, and how the shared store carries everyone
## through the winter.

signal news(text: String)
signal aged()
signal changed()

## like: what pleases them; make: what they give back to a friend.
const FOLK := {
	"Halvard": {"n": "Halvard", "age": 61, "like": "milk", "make": "wood", "core": true},
	"Bjorn": {"n": "Björn", "age": 44, "like": "fish", "make": "gold", "core": true},
	"Audur": {"n": "Auður", "age": 58, "like": "milk", "make": "milk", "core": true},
	"Freydis": {"n": "Freydis", "age": 21, "like": "fish", "make": "fish", "core": true},
	"Steinar": {"n": "Steinar", "age": 38, "like": "gold", "make": "gold", "core": true},
	"Torstein": {"n": "Torstein", "age": 66, "like": "milk", "make": "fish"},
	"Ragnhild": {"n": "Ragnhild", "age": 42, "like": "wool", "make": "wool"},
	"Ulf": {"n": "Ulf", "age": 11, "like": "milk", "make": "wood"},
	"Tove": {"n": "Tove", "age": 10, "like": "egg", "make": "wool", "small": true},
	"Leif": {"n": "Leif", "age": 12, "like": "fish", "make": "wood", "small": true},
	"Gunnar": {"n": "Gunnar", "age": 35, "like": "wheat", "make": "wood"},
	"Sigrid": {"n": "Sigrid", "age": 31, "like": "wheat", "make": "wheat"},
	"Kenneth": {"n": "Kenneth", "age": 27, "like": "fish", "make": "fish", "guest": true},
	"Toke": {"n": "Toke", "age": 29, "like": "fish", "make": "wood", "needs": "house_folk"},
	"Dalla": {"n": "Dalla", "age": 26, "like": "wheat", "make": "egg", "needs": "house_folk"},
}

## Everyone above and those who came or were born since; see Kin.
var PEOPLE: Dictionary = FOLK.duplicate()

## own: said by the one it happened to; heard: by those who were told. {o} is
## the one it happened to. who: what it means to them; spread: to the others.
const DEEDS := {
	"quest": {"own": "Köyün işini kendi işin bildin", "heard": "Reisin verdiği işi yarım bırakmamışsın", "who": {"Halvard": 4}, "spread": 1},
	"ring": {"own": "Kardeşimin halkasını geri getirdin", "heard": "Björn'e kardeşinin halkasını getirmişsin", "who": {"Bjorn": 10}, "spread": 3},
	"stranger_saved": {"own": "Kıyıda bana el uzattın", "heard": "Kıyıya vuran yabancıya sahip çıkmışsın", "who": {"Kenneth": 10, "Freydis": 5, "Steinar": -2}, "spread": 2},
	"stranger_sold": {"own": "O yabancıyı altına sattın", "heard": "Yardım isteyen bir adamı satmışsın", "who": {"Freydis": -8, "Steinar": 2}, "spread": -4},
	"monk_spared": {"own": "O yaşlı keşişe dokunmadın", "heard": "Batıda yaşlı bir keşişi bağışlamışsın", "who": {"Freydis": 3, "Steinar": -2}, "spread": 2},
	"monk_robbed": {"own": "O yaşlı keşişin her şeyini aldın", "heard": "Batıda yaşlı bir keşişi soymuşsun", "who": {"Freydis": -4, "Steinar": 2}, "spread": -2},
	"sold_out": {"own": "Altınımı aldın", "heard": "Steinar'ın altınını cebine koymuşsun", "who": {"Steinar": 4}, "spread": -5},
	"refused_gold": {"own": "Altınımı çamura attın", "heard": "Steinar'ın altınını ayağının dibine atmışsın", "who": {"Steinar": -8}, "spread": 3},
	"duel": {"own": "Beni herkesin önünde yere serdin", "heard": "Steinar'ı halkada yenmişsin", "who": {"Steinar": -8}, "spread": 3},
	"thief": {"own": "Beni ambarında yakaladın", "heard": "Steinar'ı hırsızlık yaparken yakalamışsın", "who": {"Steinar": -5}, "spread": 2},
	"gift": {"own": "Bana armağan getirdin", "heard": "", "who": {}, "self": 3, "spread": 0},
	"kept": {"own": "Bana verdiğin sözü tuttun", "heard": "{o} için verdiğin sözü tutmuşsun", "who": {}, "self": 6, "spread": 2},
	"broken": {"own": "Bana söz verdin, getirmedin", "heard": "{o} boşuna beklemiş, sözünü tutmamışsın", "who": {}, "self": -6, "spread": -3},
	"healed": {"own": "Hastayken başımda sen vardın", "heard": "{o} hastayken başında beklemişsin", "who": {}, "self": 9, "spread": 3},
	"store": {"own": "Ambara kendi payından koydun", "heard": "Ambara kendi payından koymuşsun", "who": {"Halvard": 3, "Sigrid": 3}, "spread": 1},
	"bear": {"own": "Ayıyı tek başına devirdin", "heard": "Dağda bir ayıyla tek başına dövüşmüşsün", "who": {"Gunnar": 6, "Halvard": 3, "Steinar": -2}, "spread": 3},
	"wolves": {"own": "Kurtları ağıldan uzak tuttun", "heard": "Ağıla inen kurtları avlamışsın", "who": {"Gunnar": 5, "Torstein": 2}, "spread": 2},
	"horse": {"own": "Yabani atı eğersiz evcilleştirdin", "heard": "Batı çayırının atına binmişsin", "who": {"Gunnar": 4, "Freydis": 3, "Ulf": 5, "Halvard": 3, "Steinar": -2}, "spread": 3},
	"herbs": {"own": "Otları sapından koparıp getirdin", "heard": "", "who": {"Audur": 4}, "spread": 0},
	"blot": {"own": "Tanrılara köy için koç adadın", "heard": "", "who": {"Halvard": 4, "Audur": 6, "Bjorn": 2, "Freydis": 2, "Gunnar": 3, "Sigrid": 3, "Ragnhild": 2, "Torstein": 3, "Kenneth": -2}, "spread": 0},
	"feast": {"own": "Salonda hepimizi doyurdun", "heard": "", "who": {"Halvard": 4, "Audur": 2, "Bjorn": 4, "Freydis": 4, "Gunnar": 4, "Sigrid": 4, "Ragnhild": 4, "Torstein": 4, "Ulf": 4, "Kenneth": 4, "Steinar": 1}, "spread": 0},
	"ulf_truth": {"own": "Oğlumu kurtlardan aldın ve bana doğruyu söyledin", "heard": "Ulf'u ormandan sırtında getirmişsin", "who": {"Ragnhild": 14, "Gunnar": 3}, "spread": 3},
	"ulf_cover": {"own": "Sözünü tuttun, anneme söylemedin", "heard": "Ulf'u ormandan sırtında getirmişsin", "who": {"Ulf": 14, "Ragnhild": 7}, "spread": 3},
	"theft_told": {"own": "Aç kalmaktan korktuğumu herkese duyurdun", "heard": "Ambarı boşaltanı bulup reise söylemişsin", "who": {"Torstein": -12, "Halvard": 5, "Sigrid": 3, "Steinar": 2}, "spread": 1},
	"theft_secret": {"own": "Ayıbımı örttün, ambarı cebinden doldurdun", "heard": "Ambarın eksiğini kendi payından doldurmuşsun", "who": {"Torstein": 14, "Halvard": 2}, "spread": 2},
	"theft_blamed": {"own": "Yapmadığım hırsızlığı üstüme attın", "heard": "Ambarı Steinar'ın boşalttığını söylemişsin", "who": {"Steinar": -14, "Torstein": -2, "Halvard": 2}, "spread": 1},
	"feud_paid": {"own": "Kan borcunu gümüşle kapattın", "heard": "Hrafn'a babanın borcunu ödemişsin", "who": {"Halvard": 6, "Audur": 3, "Steinar": -1}, "spread": 2},
	"feud_spared": {"own": "Yerdeki adama el uzattın", "heard": "Hrafn'ı yenip canını bağışlamışsın", "who": {"Halvard": 5, "Freydis": 6, "Bjorn": 3}, "spread": 3},
	"feud_killed": {"own": "Diz çökmüş adamı öldürdün", "heard": "Hrafn'ı iskelede öldürmüşsün", "who": {"Freydis": -5, "Halvard": -3, "Steinar": 3}, "spread": -2},
	"built_field": {"own": "Tarlayı iki katına çıkardın", "heard": "", "who": {"Sigrid": 7, "Gunnar": 3, "Halvard": 3}, "spread": 0},
	"built_house": {"own": "Köye kendi ellerinle bir ev yaptın", "heard": "", "who": {"Halvard": 5, "Bjorn": 3, "Ragnhild": 3, "Sigrid": 2, "Steinar": -2}, "spread": 0},
	"built_dock": {"own": "İskeleyi derin suya uzattın", "heard": "", "who": {"Torstein": 7, "Freydis": 4, "Halvard": 2}, "spread": 0},
	"built_oven": {"own": "Köye fırın yaptın, sabahlar ekmek kokuyor", "heard": "", "who": {"Sigrid": 7, "Ragnhild": 4, "Dalla": 3, "Halvard": 3}, "spread": 0},
	"built_tower": {"own": "Kuleyi diktin, gece daha rahat uyuyoruz", "heard": "", "who": {"Gunnar": 6, "Halvard": 5, "Freydis": 3, "Audur": 2}, "spread": 0},
	"built_naust": {"own": "Gemilere ev yaptın", "heard": "", "who": {"Torstein": 7, "Toke": 5, "Freydis": 4, "Halvard": 3}, "spread": 0},
	"fed": {"own": "Kazanından bana da sıcak yemek verdin", "heard": "", "who": {}, "self": 2, "spread": 0},
	"home_given": {"own": "Başımızın üstündeki çatıyı sen kurdun", "heard": "", "who": {"Toke": 8, "Dalla": 8}, "spread": 0},
	"cloth": {"own": "Denizin öte yanından bana mavi kumaş getirdin", "heard": "Auður'a karşı kıyıdan kumaş getirmişsin", "who": {"Audur": 9}, "spread": 1},
	"beacon": {"own": "Hrafney'in ateşini yaktın, artık denizde yolumu bulurum", "heard": "", "who": {"Torstein": 6, "Freydis": 4, "Halvard": 4, "Audur": 2}, "spread": 0},
	"chosen": {"own": "Mecliste adını söyledik, artık reisimizsin", "heard": "", "who": {"Halvard": 4, "Audur": 2, "Bjorn": 2, "Freydis": 3, "Torstein": 2, "Ragnhild": 2, "Gunnar": 2, "Sigrid": 2, "Ulf": 4, "Steinar": -6}, "spread": 0},
	"judged_for": {"own": "Davamda beni haklı buldun", "heard": "", "who": {}, "self": 5, "spread": 0},
	"judged_against": {"own": "Davamda bana yüz çevirdin", "heard": "", "who": {}, "self": -4, "spread": 0},
	"judged_fair": {"own": "Davamda doğruyu sen buldun", "heard": "{o} davasında doğruyu bulmuşsun", "who": {}, "self": 6, "spread": 2},
	"judged_wrong": {"own": "Davamda bana haksızlık ettin", "heard": "{o} davasında haksızlık etmişsin", "who": {}, "self": -9, "spread": -2},
	"bribed": {"own": "Koltukta otururken altın aldın", "heard": "Davada Steinar'ın kesesini almışsın", "who": {"Halvard": -6, "Freydis": -5}, "spread": -4},
	"share_light": {"own": "Payı hafif tuttun, ambarda yiyecek kaldı", "heard": "", "who": {"Halvard": 1, "Bjorn": 2, "Audur": 2, "Freydis": 2, "Torstein": 2, "Ragnhild": 2, "Gunnar": 2, "Sigrid": 2, "Kenneth": 2, "Toke": 2, "Dalla": 2}, "spread": 0},
	"share_heavy": {"own": "Payı ağır tuttun, soframız küçüldü", "heard": "", "who": {"Halvard": -4, "Bjorn": -5, "Audur": -5, "Freydis": -4, "Torstein": -5, "Ragnhild": -5, "Gunnar": -5, "Sigrid": -5, "Kenneth": -5, "Toke": -5, "Dalla": -5}, "spread": 0},
	"share_back": {"own": "Payımızı kapımıza geri getirdin", "heard": "", "who": {"Halvard": 3, "Bjorn": 4, "Audur": 4, "Freydis": 4, "Torstein": 4, "Ragnhild": 4, "Gunnar": 4, "Sigrid": 4, "Kenneth": 4, "Toke": 4, "Dalla": 4}, "spread": 0},
	"crowned": {"own": "Fiyordu kara yelkenden kurtardın, kralımızsın", "heard": "", "who": {"Halvard": 6, "Audur": 4, "Bjorn": 4, "Freydis": 4, "Gunnar": 4, "Sigrid": 4, "Ragnhild": 4, "Torstein": 4, "Ulf": 5, "Kenneth": 4, "Toke": 4, "Dalla": 4, "Steinar": 2}, "spread": 0},
	"stood_by": {"own": "O gece yan yana dövüştük", "heard": "", "who": {}, "self": 6, "spread": 0},
	"mercy": {"own": "Sana silah çektim, beni bağışladın", "heard": "", "who": {}, "self": 9, "spread": 0},
	"steinar_spared": {"own": "Steinar'ı yendin ama öldürmedin", "heard": "", "who": {"Halvard": 6, "Audur": 6, "Freydis": 4, "Sigrid": 4, "Ragnhild": 4, "Torstein": 4, "Kenneth": 4, "Toke": 2, "Dalla": 3, "Ulf": 3, "Bjorn": 1, "Gunnar": 1, "Steinar": 14}, "spread": 0},
	"steinar_exiled": {"own": "Steinar'ı denize sürdün", "heard": "", "who": {"Halvard": 3, "Bjorn": 5, "Gunnar": 5, "Freydis": 3, "Sigrid": 3, "Torstein": 4, "Ragnhild": 2, "Audur": 1, "Toke": 3, "Dalla": 3}, "spread": 0},
	"steinar_killed": {"own": "Diz çökmüş Steinar'ı öldürdün", "heard": "", "who": {"Halvard": -5, "Audur": -6, "Freydis": -4, "Ragnhild": -5, "Sigrid": -3, "Torstein": -3, "Kenneth": -5, "Ulf": -5, "Dalla": -4, "Toke": -2, "Bjorn": 2, "Gunnar": 2}, "spread": 0},
	"allied": {"own": "Denizin öte yakasını dost yaptın", "heard": "", "who": {"Halvard": 5, "Freydis": 4, "Torstein": 3, "Bjorn": 2, "Audur": 2, "Sigrid": 2, "Steinar": -3}, "spread": 0},
	"guest_shamed": {"own": "Misafiri soframızdan küstürdün", "heard": "", "who": {"Halvard": -4, "Sigrid": -3, "Torstein": -2, "Steinar": 2}, "spread": 0},
	"taught": {"own": "Bana balta tutmayı gösterdin", "heard": "{o} ile talim yapmışsın", "who": {}, "self": 3, "spread": 1},
	"peace": {"own": "Küslüğümü sen bitirdin", "heard": "İki küsü barıştırmışsın", "who": {"Halvard": 2}, "self": 5, "spread": 2},
	"stole": {"own": "Elini malıma uzattığını gördüm", "heard": "{o} adlı komşunu soymuşsun", "who": {}, "self": -9, "spread": -4},
	"stole_store": {"own": "Ambardan gizlice aldığını gördüm", "heard": "Köyün ambarından gizlice almışsın", "who": {"Halvard": -5, "Sigrid": -5}, "spread": -4},
	"suspect": {"own": "Evimden mal eksildi. Aklıma sen geliyorsun", "heard": "", "who": {}, "self": -3, "spread": 0},
	"struck": {"own": "Bana durduk yere vurdun", "heard": "{o} adlı komşuna el kaldırmışsın", "who": {"Halvard": -3}, "self": -10, "spread": -4},
	"atoned": {"own": "Suçunun bedelini ödedin", "heard": "", "who": {"Halvard": 4}, "self": 6, "spread": 0},
	"defied": {"own": "Köyün yasasına sırt çevirdin", "heard": "Halvard'ın hükmünü tanımamışsın", "who": {"Halvard": -8, "Audur": -4, "Bjorn": -3, "Steinar": 2}, "spread": -3},
	"wedded": {"own": "Bana söz verdin, ben de sana", "heard": "", "who": {"Halvard": 2, "Audur": 2}, "self": 12, "spread": 0},
	"met": {"own": "Halimi hatırımı sordun", "heard": "", "who": {}, "self": 1, "spread": 0},
}
const FLAGS := {"ring_returned": "ring", "stranger_saved": "stranger_saved", "stranger_sold": "stranger_sold", "monk_spared": "monk_spared",
	"monk_robbed": "monk_robbed", "sold_out": "sold_out", "refused_gold": "refused_gold", "bear_slain": "bear", "wolves_told": "wolves", "ulf_truth": "ulf_truth", "ulf_cover": "ulf_cover", "theft_told": "theft_told", "theft_secret": "theft_secret",
	"theft_blamed": "theft_blamed", "feud_paid": "feud_paid", "feud_spared": "feud_spared", "feud_killed": "feud_killed"}

## What people ask for: [good, amount, asking, thanking].
const WISHES := {
	"Torstein": [["wood", 6, "Kulübem rüzgâr alıyor. Altı odun bulsan bu kemikler ısınır.", "Ateş yanınca karım da yanımda oturuyor gibi olur. Sağ ol."],
		["wool", 2, "Ellerim ağ tutmuyor artık. İki tutam yün olsa eldiven örerim.", "Sıcacık. Denize bir kış daha bakarım bunlarla."]],
	"Ragnhild": [["wool", 3, "Ulf'un gömleği kısaldı. Üç tutam yün getirirsen ona bir şey dokurum.", "Bunun kumaşı benden çok yaşar. Ulf senin adını söyleyip duruyor."],
		["fish", 4, "Evde balık kokmuyor artık. Kocam öldüğünden beri. Dört balık yeter.", "Bu akşam sofrada üç kişi varmış gibi olacak."]],
	"Ulf": [["wood", 3, "Bana üç odun lazım. Kılıç yapacağım. Anneme söyleme!", "Gerçek kılıç gibi oldu! Ben de senin gibi olacağım."],
		["milk", 1, "Annem süt içersem büyürüm diyor. Süt yok ki. Bir tane bulur musun?", "Bak, şimdiden uzadım. Ölç istersen."]],
	"Gunnar": [["wheat", 6, "Ormanda ekmek bitmiyor. Altı buğday bulursan üç gün iz sürerim.", "Ekmek tamam. Kurtlar bu kış başka vadiye baksın."],
		["wool", 2, "Kar gelince çizmem su alıyor. İki tutam yün işimi görür.", "Ayağı kuru adam geyikten hızlı koşar."]],
	"Sigrid": [["wheat", 8, "Kazan boş duruyor. Sekiz buğday getir, köyün yüzü gülsün.", "Bira üç güne hazır. İlk kupa senin."],
		["wood", 5, "Ocağın altı sönmesin diye beş odun lazım.", "Kazan kaynıyor. Gunnar kokusunu ormandan alır."]],
	"Toke": [["wood", 8, "Bir kayık omurgası düşünüyorum. Sekiz düzgün odun bulur musun?", "Bak şu damara. Bu ağaç zaten kayık olmak istiyormuş."],
		["hide", 1, "Yağmurda çalışacağım. Bir post olsa sırtım kuru kalır.", "Artık yağmur düşünsün."]],
	"Dalla": [["wheat", 5, "Kümes yeni, yem az. Beş buğday getirirsen kışı çıkarırız.", "Hepsine senin adını koyacaktım, karıştı."],
		["wool", 2, "Yuvalara sermek için iki tutam yün lazım.", "Yumuşacık oldu. Keşke benim yatağım da böyle olsa."]],
}

## How they stand with one another, without the hero. What is not listed is 1.
const TIES := {"Dalla|Toke": 9, "Gunnar|Sigrid": 8, "Ragnhild|Ulf": 9, "Torstein|Tove": 9, "Gunnar|Leif": 8, "Leif|Sigrid": 8, "Leif|Ulf": 7, "Tove|Ulf": 6, "Leif|Tove": 5,
	"Audur|Halvard": 5, "Bjorn|Halvard": 4, "Freydis|Torstein": 5, "Gunnar|Torstein": 3, "Ragnhild|Sigrid": 3, "Bjorn|Steinar": -4, "Gunnar|Steinar": -3, "Freydis|Steinar": -2, "Freydis|Kenneth": 3, "Bjorn|Toke": 2}
## What they fall out over: what the one says, what the other says.
const QUARRELS := [
	["Baltamı ödünç aldı, ağzı kırık getirdi. Bir özür çok mu?", "O baltanın ağzı zaten kırıktı. Suçu bana atıyor."],
	["Keçim bahçesine girmiş. Taşla kovalamış hayvanı!", "O keçi bir mevsimlik lahanamı yedi. Taş az bile."],
	["Ona bir sır verdim. Ertesi gün bütün köy biliyordu.", "Sır olduğunu söylemedi ki. Söyleseydi susardım."],
	["Üç balık borcu var, unutmuş gibi yapıyor.", "Borcumu ödedim. Sayı saymayı bilmiyor."],
	["Ateş başında babama laf etti. Gülerek, hem de.", "Şakaydı. Babasını ben de severdim."],
]
const MADE_UP := ["%s ile %s barışmış. Dün gece aynı kupadan içmişler.", "%s ile %s yeniden konuşuyor. Kimse kimin başladığını bilmiyor."]

const SPOUSE := {"Toke": "Dalla", "Dalla": "Toke", "Gunnar": "Sigrid", "Sigrid": "Gunnar", "Ulf": "Ragnhild", "Ragnhild": "Ulf"}
## Who falls ill first when the store runs dry.
const FRAIL := ["Torstein", "Ulf", "Audur", "Halvard", "Ragnhild", "Kenneth", "Sigrid", "Gunnar", "Bjorn", "Freydis", "Dalla", "Toke", "Steinar"]
const FOOD_VALUE := {"wheat": 1, "milk": 1, "egg": 1, "fish": 2, "meat": 3}
const MAX_FOOD := 120
const MAX_WOOD := 80
const WOOD_A_DAY := 6
const KEEP := 12

var food := 12
var wood := 6
## name -> [[deed, day, weight, told by, about], ...]
var memory: Dictionary = {}
## name -> days ill
var ill: Dictionary = {}
## name -> [day, age, cause]
var dead: Dictionary = {}
## name -> [good, amount, last day, index]
var promises: Dictionary = {}
var _wish: Dictionary = {}
var _gift_day: Dictionary = {}
var _store_day := -1
var _given := 0
var _last_day := 0
## "A|B" -> how warm they are, -10..10
var ties: Dictionary = {}
## "A|B" -> [which quarrel, since day, heard A, heard B]
var feuds: Dictionary = {}
## name -> {what they have already seen on the hero: day}
var noticed: Dictionary = {}
## Things to be told once the hero can listen.
var untold: Array = []
## While whole years are let go by the village looks after itself.
var skipping := false


func _ready() -> void:
	reset()
	QuestManager.quest_advanced.connect(func(_i: int) -> void: deed("quest"))


func reset() -> void:
	from_data({})


func _process(_delta: float) -> void:
	if SaveGame.active and GameClock.day > _last_day:
		catch_up()


# --- People -------------------------------------------------------------

func here(who: String) -> bool:
	return PEOPLE.has(who) and not dead.has(who) and (who != "Steinar" or not Hero.flags.get("steinar_fate", "") in ["exiled", "killed"]) and (not PEOPLE[who].has("guest") or Hero.has("stranger_saved")) and (not PEOPLE[who].has("needs") or Hero.has(PEOPLE[who]["needs"]))


func everyone() -> Array:
	return PEOPLE.keys().filter(here)


func label(who: String) -> String:
	return PEOPLE[who]["n"] if PEOPLE.has(who) else who


## Everybody turns a year older with the first day of spring.
func years_passed(at := -1) -> int:
	return GameClock.year(at) - 1


func age(who: String) -> int:
	var years: int = int(PEOPLE[who]["age"]) + years_passed()
	# The old ones the village cannot do without carry their years lightly.
	return mini(years, 84) if PEOPLE[who].has("core") else years


func join(who: String) -> void:
	PEOPLE[who] = Kin.people()[who]
	if not memory.has(who):
		memory[who] = []


func hero_age() -> int:
	return int(Hero.flags.get("born", 18)) + years_passed()


static func greyed(hair: Color, years: int) -> Color:
	return hair.lerp(Color(0.66, 0.65, 0.62), smoothstep(42.0, 68.0, years) * 0.9)


## How tall someone of this age stands.
static func growth(years: int) -> float:
	if years < 10:
		return lerpf(0.46, 0.72, clampf((years - 2) / 8.0, 0.0, 1.0))
	return lerpf(0.72, 1.0, clampf((years - 11) / 7.0, 0.0, 1.0))


func is_ill(who: String) -> bool:
	return ill.has(who)


# --- Memory -------------------------------------------------------------

## Something the hero did. about: the villager it concerns, if any.
func deed(key: String, about := "") -> void:
	var d: Dictionary = DEEDS[key]
	if about != "":
		_remember(about, key, d["self"], "", about)
	for who: String in d["who"]:
		if here(who):
			_remember(who, key, d["who"][who], "", about)
	changed.emit()
	SaveGame.request()


## A grudge over something that has stopped wears off a little.
func soften(key: String, by: int) -> void:
	for who: String in memory:
		for m: Array in memory[who].duplicate():
			if m[0] == key:
				m[2] = move_toward(m[2], 0, by) as int
				if m[2] == 0:
					memory[who].erase(m)


func on_flag(flag: String) -> void:
	if FLAGS.has(flag):
		deed(FLAGS[flag])


func _knows(who: String, key: String, about: String) -> bool:
	return memory[who].any(func(m: Array) -> bool: return m[0] == key and m[4] == about)


func _remember(who: String, key: String, weight: int, teller: String, about: String) -> void:
	var list: Array = memory[who]
	# The same kindness twice counts again, but ever less.
	for m: Array in list:
		if m[0] == key and m[4] == about:
			m[1] = GameClock.day
			if teller == "":
				m[2] = clampi(m[2] + ceili(absi(weight) / 2.0) * signi(weight), -12, 12)
				m[3] = ""
			return
	list.append([key, GameClock.day, weight, teller, about])
	if list.size() > KEEP:
		list.sort_custom(func(a: Array, b: Array) -> bool: return absf(_felt(a)) > absf(_felt(b)))
		list.pop_back()


## Good and bad both soften over the years but never quite vanish.
func _felt(m: Array) -> float:
	return m[2] * maxf(0.3, 1.0 - 0.25 * float(GameClock.day - m[1]) / GameClock.YEAR_DAYS)


func bond(who: String) -> float:
	var sum := 0.0
	for m: Array in memory.get(who, []):
		sum += _felt(m)
	return sum


func mood(who: String) -> String:
	var b := bond(who)
	return "Dost" if b >= 12.0 else "Yakın" if b >= 5.0 else "Tanıdık" if b > -3.0 else "Soğuk" if b > -9.0 else "Küskün"


func _phrase(m: Array) -> String:
	var d: Dictionary = DEEDS[m[0]]
	var text: String = d["own"] if m[3] == "" else d["heard"]
	return text.replace("{o}", label(m[4]))


## Something this villager has on their mind about the hero, or "".
func remark(who: String) -> String:
	var list: Array = memory.get(who, []).filter(func(m: Array) -> bool: return absi(m[2]) >= 1 and m[0] != "met")
	if list.is_empty():
		return ""
	list.sort_custom(func(a: Array, b: Array) -> bool: return absf(_felt(a)) > absf(_felt(b)))
	var m: Array = list[randi() % mini(3, list.size())]
	var ends: Array = ["Unutmadım.", "Bunu herkes yapmaz.", "Aklımda."] if m[2] > 0 else ["Unuttum sanma.", "Bunu kolay silemezsin.", "Yüzüme bakabiliyor musun?"]
	if who == "Steinar":
		ends = ["Güzel gösteriydi.", "Köy bunu konuşuyor. Şimdilik."] if m[3] != "" else ends
	var line := "%s. %s" % [_phrase(m), ends.pick_random()]
	return line if m[3] == "" else "%s söyledi. %s" % [label(m[3]), line]


## For the book: [[text, good, when], ...], strongest first.
func known(who: String) -> Array:
	var list: Array = memory.get(who, []).duplicate()
	list.sort_custom(func(a: Array, b: Array) -> bool: return absf(_felt(a)) > absf(_felt(b)))
	return list.map(func(m: Array) -> Array: return [_phrase(m) + ("" if m[3] == "" else " (%s anlatmış)" % label(m[3])), m[2] > 0, m[1]])


## Evening talk: each of them passes one thing on to one or two others.
func _gossip() -> void:
	var people := everyone()
	for teller: String in people:
		# Steinar keeps what shames him to himself.
		var worth: Array = memory[teller].filter(func(m: Array) -> bool: return DEEDS[m[0]]["spread"] < 0 if teller == "Steinar" else DEEDS[m[0]]["spread"] != 0)
		if worth.is_empty():
			continue
		var m: Array = worth.pick_random()
		for i in randi_range(1, 2):
			var ear: String = people.pick_random()
			if ear == teller or _knows(ear, m[0], m[4]):
				continue
			var weight: int = DEEDS[m[0]]["spread"]
			# Steinar hears praise for the hero with a sour face.
			if ear == "Steinar":
				weight = -1 if weight > 0 else 1
			_remember(ear, m[0], weight, teller, m[4])


# --- Among themselves ----------------------------------------------------

static func pair(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func tie(a: String, b: String) -> int:
	return int(ties.get(pair(a, b), TIES.get(pair(a, b), 1)))


func warm(a: String, b: String, by: int) -> void:
	ties[pair(a, b)] = clampi(tie(a, b) + by, -10, 10)


## Those this one does not speak to just now.
func at_odds(who: String) -> Array:
	var out: Array = []
	for key: String in feuds:
		var two := key.split("|")
		if who in two:
			var other := two[1] if two[0] == who else two[0]
			if here(other) and here(who):
				out.append(other)
	return out


## Life goes on between them: evenings at one fire, and words that cannot be
## taken back.
func _among_themselves(day: int) -> void:
	for key: String in feuds.keys():
		var two := key.split("|")
		if day - int(feuds[key][1]) > 9 and randf() < 0.25:
			feuds.erase(key)
			warm(two[0], two[1], 4)
			_tell(MADE_UP.pick_random() % [label(two[0]), label(two[1])])
	var grown := everyone().filter(func(w: String) -> bool: return age(w) >= 16 and not is_ill(w))
	if grown.size() < 4:
		return
	for i in 2:
		var a: String = grown.pick_random()
		var b: String = grown.pick_random()
		if a == b or feuds.has(pair(a, b)):
			continue
		var t := tie(a, b)
		# Like grows on like; only the few who never got on drift apart.
		if randf() < 0.62 + t * 0.03:
			warm(a, b, 1)
		elif t < 7:
			warm(a, b, -2)
			if feuds.size() < 2 and tie(a, b) <= 1 and randf() < 0.55:
				fall_out(a, b)


func fall_out(a: String, b: String) -> void:
	var key := pair(a, b)
	feuds[key] = [randi() % QUARRELS.size(), GameClock.day, 0, 0]
	warm(a, b, -4)
	_tell("%s ile %s küsmüş. Aynı yoldan yürümüyorlar." % [label(key.get_slice("|", 0)), label(key.get_slice("|", 1))])


func _make_peace_rows(npc: Node, out: Array) -> void:
	var who := String(npc.name)
	for other: String in at_odds(who):
		var f: Array = feuds[pair(who, other)]
		var mine := 2 if who < other else 3
		var theirs := 5 - mine
		if int(f[mine]) == 0:
			out.append({"icon": "", "title": "%s ile küs" % label(other), "detail": "Barıştırmak istersen önce ikisini de dinle.",
				"buttons": [["Dinle", true, _hear_out.bind(npc, other, mine)]]})
		elif int(f[theirs]) == 0:
			out.append({"icon": "honor", "title": "%s ile küs" % label(other), "detail": "Bu tarafı dinledin. Şimdi %s ile konuş." % label(other), "buttons": []})
		else:
			var trusted := bond(who) + bond(other) >= 6.0 or Hero.honor >= 5
			out.append({"icon": "honor", "title": "%s ile küs" % label(other), "detail": "İkisini de dinledin. Sözün geçer." if trusted else "İkisini de dinledin. Sözün yetmez, 10 altın gönül alır.",
				"buttons": [["Barıştır", trusted or Inventory.get_amount("gold") >= 10, _reconcile.bind(npc, other, trusted)]]})


func _hear_out(npc: Node, other: String, mine: int) -> void:
	var f: Array = feuds[pair(String(npc.name), other)]
	f[mine] = 1
	npc.say_next = "%s mi? %s" % [label(other), QUARRELS[int(f[0]) % QUARRELS.size()][mine - 2]]
	changed.emit()


func _reconcile(npc: Node, other: String, trusted: bool) -> void:
	var who := String(npc.name)
	if not feuds.has(pair(who, other)):
		return
	if not trusted:
		Inventory.add("gold", -10)
	feuds.erase(pair(who, other))
	warm(who, other, 7)
	npc.say_next = "Haklısın. Ömür, bir baltaya küsecek kadar uzun değil. Bu akşam kapısını çalarım."
	Hero.honor += 1
	Fame.add_player_fame(4)
	Sound.play("quest", -8.0)
	Hero.write("%s ile %s küstü. İkisini de dinledim, barıştırdım." % [label(who), label(other)])
	deed("peace", who)
	deed("peace", other)


## First sight of something new about the hero; true only once.
func first_sight(who: String, what: String) -> bool:
	var seen: Dictionary = noticed.get_or_add(who, {})
	if seen.has(what):
		return false
	seen[what] = GameClock.day
	return true


# --- Gifts, wishes and care ---------------------------------------------

## Good things to offer this villager, as service rows.
func rows(npc: Node) -> Array:
	var who := String(npc.name)
	if not PEOPLE.has(who):
		return []
	var names: Dictionary = Interactable.hud(npc).NAMES
	var out: Array = []
	if Crime.shunned(who):
		return [{"icon": "honor", "title": "Seninle alışveriş yok", "detail": "Halvard'a git, suçunun bedelini öde.", "buttons": []}]
	out.append_array(Kin.rows(npc))
	_make_peace_rows(npc, out)
	if is_ill(who):
		out.append({"icon": "milk", "title": "Hastaya sıcak süt ver", "detail": "2 süt. Sabaha ayağa kalkar.",
			"buttons": [["Ver", Inventory.get_amount("milk") >= 2, _heal.bind(who)]]})
	if promises.has(who):
		var p: Array = promises[who]
		out.append({"icon": p[0], "title": "Sözün: %d %s" % [p[1], names[p[0]].to_lower()], "detail": _days_left(p[2]),
			"buttons": [["Getirdim", Inventory.get_amount(p[0]) >= p[1], _keep.bind(npc)]]})
	elif wish(who) != []:
		var w := wish(who)
		out.append({"icon": w[0], "title": "%d %s istiyor" % [w[1], names[w[0]].to_lower()], "detail": "Söz verirsen üç günün olur. Tutmazsan unutmaz.",
			"buttons": [["Söz ver", true, _promise.bind(npc)]]})
	if who != "Freydis":
		var good: String = PEOPLE[who]["like"]
		var n := 2 if good != "gold" else 15
		var fresh: bool = _gift_day.get(who, -1) != GameClock.day
		out.append({"icon": good, "title": "%d %s armağan et" % [n, names[good].to_lower()], "detail": "Sevdiği şey" if fresh else "Bugünlük yeter",
			"buttons": [["Ver", fresh and Inventory.get_amount(good) >= n, _gift.bind(who, good, n)]]})
	return out


func _days_left(until: int) -> String:
	var d := until - GameClock.day
	return "Son gün bugün" if d <= 0 else "%d gün kaldı" % d


func wish(who: String) -> Array:
	if not WISHES.has(who) or promises.has(who) or is_ill(who) or GameClock.day < int(_wish.get(who, [0, 0])[1]):
		return []
	return WISHES[who][int(_wish.get(who, [0, 0])[0]) % WISHES[who].size()]


func _promise(npc: Node) -> void:
	var who := String(npc.name)
	var w := wish(who)
	promises[who] = [w[0], w[1], GameClock.day + 3]
	Interactable.hud(npc).toast("%s için söz verdin" % label(who))
	changed.emit()
	SaveGame.request()


func _keep(npc: Node) -> void:
	var who := String(npc.name)
	var p: Array = promises[who]
	if Inventory.get_amount(p[0]) < p[1]:
		return
	Inventory.add(p[0], -p[1])
	var i := int(_wish.get(who, [0, 0])[0])
	npc.say_next = WISHES[who][i % WISHES[who].size()][3]
	promises.erase(who)
	_wish[who] = [i + 1, GameClock.day + 3]
	Fame.add_player_fame(3)
	Sound.play("quest", -8.0)
	Hero.honor += 1
	deed("kept", who)


func _gift(who: String, good: String, n: int) -> void:
	if Inventory.get_amount(good) < n or _gift_day.get(who, -1) == GameClock.day:
		return
	Inventory.add(good, -n)
	_gift_day[who] = GameClock.day
	Sound.play("gain", -6.0)
	deed("gift", who)


func _heal(who: String) -> void:
	if Inventory.get_amount("milk") < 2 or not is_ill(who):
		return
	Inventory.add("milk", -2)
	ill.erase(who)
	Sound.play("bless", -8.0)
	Hero.write("%s hastaydı. Başında bekledim, ayağa kalktı." % label(who))
	deed("healed", who)


# --- The store ----------------------------------------------------------

func mouths() -> int:
	# The little ones eat from their parents' bowl.
	return everyone().filter(func(w: String) -> bool: return not PEOPLE[w].has("small")).size()


## Food and wood a whole winter asks for.
func winter_food() -> int:
	return mouths() * GameClock.SEASON_DAYS


func winter_wood() -> int:
	return WOOD_A_DAY * GameClock.SEASON_DAYS


func store(res: String, amount: int) -> void:
	amount = mini(amount, Inventory.get_amount(res))
	if amount <= 0:
		return
	Inventory.add(res, -amount)
	_put(res, amount)
	_given += amount
	while _given >= 8:
		_given -= 8
		Fame.add_player_fame(1)
	Sound.play("gain", -6.0)
	if _store_day != GameClock.day:
		_store_day = GameClock.day
		deed("store")
	changed.emit()


func _put(res: String, amount: int) -> void:
	if res == "wood":
		wood = mini(wood + amount, MAX_WOOD)
	elif FOOD_VALUE.has(res):
		food = mini(food + amount * FOOD_VALUE[res], MAX_FOOD)


func gift_of_freyr(meals: int) -> void:
	food = mini(food + meals, MAX_FOOD)
	changed.emit()


## Torstein helped himself before anyone noticed.
func lose_food(meals: int) -> void:
	food = maxi(food - meals, 0)
	changed.emit()


## What Halvard collects for the village ends up in the store.
func quest_goods(needs: Dictionary) -> void:
	for res: String in needs:
		_put(res, needs[res])


# --- Days ---------------------------------------------------------------

func catch_up() -> void:
	while _last_day < GameClock.day:
		_last_day += 1
		_day_passed(_last_day)
	changed.emit()
	SaveGame.request()


func _tell(text: String, saga := false) -> void:
	untold.append(text)
	news.emit(text)
	if saga:
		Hero.write(text)


func _day_passed(day: int) -> void:
	_gossip()
	_among_themselves(day)
	Crime.night()
	var healing := Wounds.night()
	if healing != "":
		_tell(healing)
		get_tree().call_group("player", "dress")
	for who: String in promises.keys():
		if skipping:
			promises.erase(who)
		elif day > promises[who][2]:
			promises.erase(who)
			_wish[who] = [int(_wish.get(who, [0, 0])[0]) + 1, day + 4]
			Hero.honor -= 1
			deed("broken", who)
			_tell("%s için verdiğin sözü tutmadın." % label(who))
	if GameClock.season(day) == GameClock.WINTER:
		_winter_day(day)
	else:
		# A wider field and a longer pier feed more mouths.
		food = mini(food + 2 + (3 if Steading.built("field") else 0) + (2 if Steading.built("dock") else 0) + (4 if Steading.built("oven") else 0), MAX_FOOD)
		wood = mini(wood + 1, MAX_WOOD)
		for who: String in ill.keys():
			ill.erase(who)
	if GameClock.season_day(day) == 1:
		_season_turned(day)
	var friends := everyone().filter(func(w: String) -> bool: return bond(w) >= 12.0 and not is_ill(w) and w != "Steinar")
	if not friends.is_empty() and not skipping and randf() < 0.4:
		var who: String = friends.pick_random()
		var good: String = PEOPLE[who]["make"]
		var n := 8 if good == "gold" else 3
		Inventory.add(good, n)
		_tell("Kapında bir armağan: %d %s. %s bırakmış." % [n, get_tree().get_first_node_in_group("hud").NAMES[good].to_lower(), label(who)])


func _winter_day(_day: int) -> void:
	if skipping:
		food = maxi(food, mouths() + 4)
		wood = maxi(wood, WOOD_A_DAY + 4)
	food -= mouths()
	wood -= WOOD_A_DAY
	var hungry := food < 0
	var cold := wood < 0
	food = maxi(food, 0)
	wood = maxi(wood, 0)
	for who: String in ill.keys():
		ill[who] += 1
		# With bread and fire people mend on their own.
		if not hungry and not cold and ill[who] >= 2:
			ill.erase(who)
		elif hungry and ill[who] >= 2 and not PEOPLE[who].has("core"):
			_bury(who, "kışın açlığı")
	if hungry or cold or randf() < 0.2:
		for who: String in FRAIL:
			if here(who) and not ill.has(who):
				ill[who] = 0
				_tell("%s hastalandı.%s" % [label(who), " Ambarda yiyecek kalmadı." if hungry else " Ambarda odun kalmadı." if cold else ""])
				break


func _season_turned(day: int) -> void:
	Raids.season(GameClock.season(day) == GameClock.SPRING)
	match GameClock.season(day):
		GameClock.SPRING:
			_tell("Buzlar çözüldü. %d yaşındasın." % hero_age(), true)
			Kin.spring()
			for who in everyone():
				if not PEOPLE[who].has("core") and age(who) >= 70 and randf() < 0.3:
					_bury(who, "yaşlılık")
			# Nothing keeps for ever: each year has to be earned again.
			if food > 20 or wood > 20:
				_tell("Ambarda artanın çoğu bozuldu. Yeni yıl, yeni emek.")
				food = mini(food, 20 + (food - 20) / 5)
				wood = mini(wood, 20 + (wood - 20) / 3)
			aged.emit()
		GameClock.WINTER:
			_tell("Kar yağdı. Köy bundan sonra ambarla yaşayacak.")


func _bury(who: String, cause: String) -> void:
	dead[who] = [_last_day, age(who), cause]
	ill.erase(who)
	promises.erase(who)
	Kin.lost(who)
	_tell("%s öldü. %d yaşındaydı. Köy onu dikili taşların yanına gömdü." % [label(who), age(who)], true)


# --- Saving -------------------------------------------------------------

func to_data() -> Dictionary:
	return {"food": food, "wood": wood, "memory": memory, "ill": ill, "dead": dead, "promises": promises, "wish": _wish,
		"gift_day": _gift_day, "store_day": _store_day, "given": _given, "last": _last_day,
		"ties": ties, "feuds": feuds, "noticed": noticed}


func from_data(d: Dictionary) -> void:
	food = int(d.get("food", 12))
	wood = int(d.get("wood", 6))
	PEOPLE = FOLK.duplicate()
	PEOPLE.merge(Kin.people())
	memory = {}
	for who: String in PEOPLE:
		memory[who] = d.get("memory", {}).get(who, []).map(func(m: Array) -> Array: return [m[0], int(m[1]), int(m[2]), m[3], m[4]])
	ill = _ints(d.get("ill", {}))
	dead = {}
	for who: String in d.get("dead", {}):
		var e: Array = d["dead"][who]
		dead[who] = [int(e[0]), int(e[1]), e[2]]
	promises = {}
	for who: String in d.get("promises", {}):
		var e: Array = d["promises"][who]
		promises[who] = [e[0], int(e[1]), int(e[2])]
	_wish = {}
	for who: String in d.get("wish", {}):
		_wish[who] = d["wish"][who].map(func(v: Variant) -> int: return int(v))
	_gift_day = _ints(d.get("gift_day", {}))
	_store_day = int(d.get("store_day", -1))
	_given = int(d.get("given", 0))
	_last_day = int(d.get("last", GameClock.day))
	ties = _ints(d.get("ties", {}))
	feuds = {}
	for key: String in d.get("feuds", {}):
		feuds[key] = d["feuds"][key].map(func(v: Variant) -> int: return int(v))
	noticed = {}
	for who: String in d.get("noticed", {}):
		noticed[who] = _ints(d["noticed"][who])
	untold.clear()


func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = int(d[k])
	return out
