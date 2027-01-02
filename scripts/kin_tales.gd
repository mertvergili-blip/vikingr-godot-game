class_name KinTales

## What is said on the way to a marriage, at a birth and at a parting, by the
## long enemy, and by those an old choice sends back. Each kind of person
## wants something else, so the same answer does not please them all.

## Suitors by nature: where they like to walk, what they would be given.
const KINDS := {
	"sea": {"x": -21.0, "gift": ["hide", 2], "why": "Yelkenine iki sağlam post"},
	"stranger": {"x": -15.5, "gift": ["wool", 3], "why": "Memleketindeki gibi bir örtü için yün"},
	"hearth": {"x": 15.0, "gift": ["wheat", 8], "why": "Kendi ekmeğini pişirsin diye buğday"},
	"craft": {"x": 18.0, "gift": ["wood", 6], "why": "Oyması için düzgün odun"},
}

const COURT := {
	"sea:walk": {
		"start": {"t": "Herkes bana denizden ne zaman vazgeçeceğimi sorar. Sen sormadın. Neden?", "c": [
			["Çünkü vazgeçmeyeceksin.", "good", {"kin": "love:3"}], ["Fikrini değiştirirsin diye bekliyorum.", "bad", {"kin": "love:0"}], ["Aklıma gelmedi.", "mid", {"kin": "love:1"}]]},
		"good": {"t": "...Doğru. Ve bunu söylerken yüzün asılmadı. Onu da gördüm.", "c": [["Dalgaları say.", "", {}]]},
		"mid": {"t": "Dürüst. Kötü bir başlangıç değil.", "c": [["Yürüyelim.", "", {}]]},
		"bad": {"t": "O zaman çok bekleyeceksin. Kıyıda üşürsün.", "c": [["Anladım.", "", {}]]}},
	"sea:fire": {
		"start": {"t": "Bir gün çok uzağa gitsem, dönmem iki mevsim sürse, ne yapardın?", "c": [
			["Küreğin öbür ucunda olurdum.", "good", {"kin": "love:3"}], ["Ateşi söndürmezdim.", "warm", {"kin": "love:2"}], ["Gitmene izin vermezdim.", "bad", {"kin": "love:-1"}]]},
		"good": {"t": "İki kişilik kürek çekmek zordur. Önce aynı anda nefes almayı öğrenirsin.", "c": [["Öğrenirim.", "", {}]]},
		"warm": {"t": "Karanlıkta tek ışık... Denizden bakınca insanın boğazı düğümlenir, biliyor musun?", "c": [["Biliyorum.", "", {}]]},
		"bad": {"t": "İzin mi? O kelimeyi bir daha bu ateşin başında duymayayım.", "c": [["Haklısın.", "", {}]]}},
	"stranger:walk": {
		"start": {"t": "Beni burada bulmuştun. Ağzımda kum vardı. Gözümü açınca ilk seni gördüm. Ne düşünmüştün?", "c": [
			["Yaşasın diye düşündüm.", "good", {"kin": "love:3"}], ["Ağır olduğunu.", "mid", {"kin": "love:2"}], ["Kaç altın edeceğini.", "bad", {"kin": "love:-1"}]]},
		"good": {"t": "Kısa dua. Bizim rahipler o kadarını bilmez.", "c": [["Gel, rüzgâr dönüyor.", "", {}]]},
		"mid": {"t": "Ha! Su yutmuştum. Yarısı denizdi.", "c": [["Hâlâ ağırsın.", "", {}]]},
		"bad": {"t": "...Şaka mı bu? Gülmeyi sonra denerim.", "c": [["Kötü bir şakaydı.", "", {}]]}},
	"stranger:fire": {
		"start": {"t": "Annem bu saatte mum yakardı. Burada kime yakacağımı bilmiyorum. Senin tanrıların kızar mı?", "c": [
			["Mumu birlikte yakalım.", "good", {"kin": "love:3"}], ["Kızarlarsa benimle konuşsunlar.", "warm", {"kin": "love:2"}], ["Artık bizim gibi yaşa.", "bad", {"kin": "love:0"}]]},
		"good": {"t": "Küçük bir ateş. Ama bu gece ilk kez iki kıyı aynı yerde.", "c": [["Anneni anlat.", "", {}]]},
		"warm": {"t": "Thor'la konuşacak adam. Seninle gemiye binilir.", "c": [["Bindin zaten.", "", {}]]},
		"bad": {"t": "Deniyorum. Her sabah yeniden deniyorum.", "c": [["Görüyorum.", "", {}]]}},
	"hearth:walk": {
		"start": {"t": "Herkes denize bakınca yol görür. Ben balık, tuz ve ıslak çorap görürüm. Sen?", "c": [
			["Akşam yemeği.", "good", {"kin": "love:3"}], ["Batıyı.", "mid", {"kin": "love:1"}], ["Ganimeti.", "bad", {"kin": "love:0"}]]},
		"good": {"t": "Sonunda aklı başında biri. Otur, çorabını kurut.", "c": [["Islak olduğunu nereden bildin?", "", {}]]},
		"mid": {"t": "Batı orada duruyor, kaçmaz. Ama sen yemeğe geç kalırsan ben kaçarım.", "c": [["Geç kalmam.", "", {}]]},
		"bad": {"t": "Altın yenmiyor. Denedim, dişim ağrıdı.", "c": [["Denedin mi gerçekten?", "", {}]]}},
	"hearth:fire": {
		"start": {"t": "Bir ev dediğin kimin sesiyle dolar sence?", "c": [
			["Kavga edip barışanların.", "good", {"kin": "love:3"}], ["Çocukların.", "warm", {"kin": "love:2"}], ["Sessiz ev iyidir.", "bad", {"kin": "love:0"}]]},
		"good": {"t": "Evet! Küsüp giden çok. Küsüp masaya dönen az.", "c": [["Ben dönerim.", "", {}]]},
		"warm": {"t": "Üçü bir arada ağlarken hatırlatırım bunu sana.", "c": [["Hatırlat.", "", {}]]},
		"bad": {"t": "Sessiz evde büyüdüm. Duvarlar insana benzemeye başlıyor.", "c": [["Bilmiyordum.", "", {}]]}},
	"craft:walk": {
		"start": {"t": "Çok konuşmam. Bunu kusur sayan çok oldu.", "c": [
			["Susmak da konuşmaktır.", "good", {"kin": "love:3"}], ["Ben ikimize yeterim.", "warm", {"kin": "love:2"}], ["Biraz kusur.", "bad", {"kin": "love:0"}]]},
		"good": {"t": "...", "c": [["...", "", {}]]},
		"warm": {"t": "O zaman iyi bir iş bölümü.", "c": [["Hangi kuşu oyuyorsun?", "", {}]]},
		"bad": {"t": "Dürüstsün. Tahtanın da budağı olur.", "c": [["Ama sağlam olur.", "", {}]]}},
	"craft:fire": {
		"start": {"t": "Bir şey yaptım. Bak. Hangi yanı sana benziyor: yelken mi, omurga mı?", "c": [
			["Omurga. Görünmez, taşır.", "good", {"kin": "love:3"}], ["Yelken. Duramam.", "warm", {"kin": "love:2"}], ["Biraz yamuk olmuş.", "bad", {"kin": "love:-1"}]]},
		"good": {"t": "Ben de onu oyarken seni düşünmüştüm.", "c": [["Saklayacağım.", "", {}]]},
		"warm": {"t": "O zaman iyi bir omurga lazım sana. Ben buradayım.", "c": [["Duydum.", "", {}]]},
		"bad": {"t": "Elim titremiş demek. Ateşin yanındasın, ondandır.", "c": [["Yine de güzel.", "", {}]]}},
	"again": {
		"start": {"t": "Bugün sadece yürüyelim. Her şeyi konuşmak zorunda değiliz.", "c": [["Yürüyelim.", "", {"kin": "love:2"}]]}},
	"ask": {
		"start": {"t": "Yüzün bembeyaz. Ya hastasın ya da bir şey soracaksın.", "c": [
			["Kalan kışları seninle geçirmek istiyorum.", "hear", {"kin": "ask"}], ["Hava... soğuk bugün.", "", {}]]},
		"hear": {"t": "{answer}", "c": [["{reply}", "", {"kin": "answer"}]]}},
	"vow": {
		"start": {"t": "Halvard ipi bileklerinize sardı. Salon sustu. Sıra sende. Ne söz veriyorsun?", "c": [
			["Ocağımız sönmeyecek.", "", {"kin": "vow:hearth"}], ["Adını gittiğim her kıyıya taşıyacağım.", "", {"kin": "vow:name"}], ["Ne sen benimsin ne ben senin. Yan yanayız.", "", {"kin": "vow:free"}]]}},
}

const VOWS := {"hearth": "Ocak gece de yanar: uyandığında tok olursun", "name": "Adın büyür: +15 Şöhret", "free": "Köy bunu konuşur: +3 Onur"}

const YES := {
	"sea": ["Küreği sen soldan çek. Ben sağdan. Evet.", "Evet mi dedin?"],
	"stranger": ["Beni denizden sen çıkardın. Bir daha bırakma. Evet.", "Bırakmam."],
	"hearth": ["Evet. Ama kazan benim kazanım. Bunu baştan konuşalım.", "Kazan senin."],
	"craft": ["...Evet. Beşiğini de yaparım.", "Beşik mi?"],
}
const NO := ["Daha seni tanımıyorum. Sor, ama bugün değil. Biraz daha yürüyelim seninle.", "Beklerim."]

## Said at home and about.
const HOME := {
	"sea": ["Kıyıda uyanmak tuhaf. Ama senin horlaman dalga gibi.", "Yarın hava döner. Kemiklerim değil, martılar söyledi.", "Ne zaman sefer var? Evet, ben de geliyorum diyorum."],
	"stranger": ["Rüyamda iki dil konuştum, ikisini de sen anladın.", "Bu evin kokusu artık benim kokum.", "Bugün kimse bana yabancı demedi."],
	"hearth": ["Çizmeni kapıda çıkar. Son söyleyişim.", "Yemek ateşte. Soğursa suç benim değil.", "Küstüm. Tamam, geçti."],
	"craft": ["Kapının menteşesini düzelttim.", "Sana bir şey oyuyorum. Bakma.", "..."],
}

const BOYS := ["Halfdan", "Orm", "Sten", "Arne", "Frode", "Kjell"]
const GIRLS := ["Inga", "Signe", "Ylva", "Asa", "Runa", "Thyra"]
const LATER := [["Gudrid", "Ivar"], ["Helga", "Eskil"], ["Svala", "Vidar"], ["Aslaug", "Trygve"]]

const LESSONS := {"might": ["axe", "Talim yaptır", "Baltayı iki elle tut. Ayağın yere konuşsun.", "Bak! Bu sefer düşürmedim!"],
	"cunning": ["hide", "İz sürmeyi öğret", "Yere değil, otun yatışına bak.", "Burada bir tavşan durmuş. Sonra korkmuş!"],
	"honor": ["wheat", "Ailenin hikâyesini anlat", "Deden sözünden dönmezdi. Bir kere bile.", "Peki o korkmaz mıydı? ...Ben de korkmam."]}
const KID := ["Büyüyünce kalkanı ben taşıyacağım.", "Dün gece ayı gördüm. Peki, köpekti.", "Bana yine o denizi anlat.", "Dişim sallanıyor. Bak. Bak!"]
const GROWN := ["Artık kendi kararımı veriyorum. Ama senin ne diyeceğini de merak ediyorum.", "Gemide yerim hazır mı?", "Sana benzediğimi söylüyorlar. Kızmadım."]


# --- The long enemy -------------------------------------------------------

const FOE := {
	"claim": {
		"start": {"t": "Ben Sigvald, Kurtdişi. Senin oturduğun ev babamındı. Baban onu zarda aldı. Zar da hileliydi.", "c": [
			["Babam ölü. Sözünü mezarına söyle.", "cold", {"foe": "proud", "might": 1}], ["Kanıtın varsa Halvard'ın önünde konuşalım.", "law", {"foe": "law", "honor": 1}], ["Zar mı? Babam zardan anlamazdı.", "mock", {"foe": "mock", "cunning": 1}]]},
		"cold": {"t": "Ölüler duymaz. Ama evler duyar. Evine iyi bak.", "c": [["Kayığın orada.", "", {}]]},
		"law": {"t": "Halvard babanın dostuydu. O terazinin bir kefesi çivili. Ama sorduğunu unutmam.", "c": [["Kapım açık.", "", {}]]},
		"mock": {"t": "Gül. Babam da güle güle kaybetti. Sonra bir kış boyunca ahırda yattık.", "c": [["...", "", {}]]}},
	"offer": {
		"start": {"t": "{scar}Yaşlanıyoruz, {name}. Sana bir yol getirdim: 50 altın ver, ev senin olsun, kan dursun. Ya da taşların arasında bitirelim.", "c": [
			["Al. Yeter bu kadar yıl.", "peace", {"gold": -50, "honor": 2, "foe": "peace"}, {"gold": 50}], ["Baban yenildi, sen de yenileceksin.", "war", {"foe": "war"}], ["Altınım yok. Ama elim var.", "hand", {"foe": "hand"}]]},
		"peace": {"t": "Ağırmış. Babam bu kadarını bir arada görmedi. ...Artık rüyamda o evi görmem belki.", "c": [["Yolun açık olsun.", "", {}]]},
		"hand": {"t": "{hand}", "c": [["Peki.", "", {}]]},
		"war": {"t": "Oğlum izliyor. Ona nasıl bitirildiğini göstereyim.", "c": [["Taşlara gel.", "", {}]]}},
	"down": {
		"start": {"t": "Yıllarca bunu sen diz çökmüşken düşündüm. Toprak... aynı koku. Bitir hadi. Yoksa yine gelirim.", "c": [
			["Gel o zaman. Kapıdan gir, otur, ye.", "", {"foe": "spared", "honor": 3, "fame": 12}], ["Gelemezsin.", "", {"foe": "killed", "might": 2, "fame": 8, "honor": -1}]]}},
	"son:killed": {
		"start": {"t": "Ben Sigvald'ın oğlu Ulfar. Babamı taşların arasında öldüren elin kanı sende akıyor. Ben o gün sekiz yaşındaydım.", "c": [
			["Kan bedelini ödeyeyim. 40 altın.", "pay", {"gold": -40, "honor": 2, "foe": "son_paid"}, {"gold": 40}], ["O zaman burada bitsin.", "", {"foe": "son_fight"}], ["Anlat onu bana. Kimdi?", "tell", {"cunning": 1}]]},
		"tell": {"t": "Islık çalardı. Ağ onarırken. Kimse bunu bilmez. ...Kimse sormamıştı.", "c": [
			["Evin bir odası senin. Otur, kal.", "stay", {"foe": "son_friend", "honor": 3}], ["Üzgünüm. Ama kılıcını çektiysen kullan.", "", {"foe": "son_fight"}]]},
		"pay": {"t": "Gümüş baba etmez. Ama oğluma bunu miras bırakmak istemiyorum.", "c": [["Ben de.", "", {}]]},
		"stay": {"t": "...O ev. Babamın rüyası. Bir gece. Sonra gideceğim. Ve bir daha kimse gelmeyecek.", "c": [["Ateş yanıyor.", "", {}]]}},
	"son:spared": {
		"start": {"t": "Ben Ulfar, Sigvald'ın oğlu. Babam bu kış öldü. Yatakta, sıcakta. Bunu size borçluymuş. Şunu bırakmamı istedi.", "c": [
			["Kurt dişini boynuma asarım.", "end", {"foe": "son_friend", "honor": 1, "iron": 6, "gold": 30}]]},
		"end": {"t": "Islık çalarak öldü. Benim ıslığım onunki kadar iyi değil.", "c": [["Dene.", "", {}]]}},
}

# --- Those who come back ---------------------------------------------------

## flag: what the hero once did; years: how long the road was.
const BACK := [
	{"id": "sold", "flag": "stranger_sold", "years": 1.5, "who": "Kenneth", "role": "Bir zamanlar sattığın adam", "news": "İskelede zengin giyimli bir yabancı adını soruyor",
		"look": {"tunic": [0.34, 0.10, 0.12], "trim": [0.80, 0.66, 0.34], "hair": [0.45, 0.2, 0.08], "beard": 0.8, "fur": true, "years": 30}},
	{"id": "sister", "flag": "stranger_saved", "years": 1.25, "who": "Aoife", "role": "Kenneth'in kız kardeşi", "news": "Batıdan bir kadın geldi. Kardeşini arıyor", "needs": "Kenneth",
		"look": {"tunic": [0.22, 0.32, 0.28], "trim": [0.72, 0.62, 0.40], "hair": [0.45, 0.2, 0.08], "beard": 0.0, "long_hair": true, "years": 25}},
	{"id": "book", "flag": "monk_spared", "years": 1.0, "who": "Edmund", "role": "Yaşlı keşişin çırağı", "news": "İskelede kel kafalı, korkudan titreyen bir genç var",
		"look": {"tunic": [0.24, 0.19, 0.14], "trim": [0.20, 0.16, 0.12], "hair": [0.35, 0.24, 0.14], "beard": 0.0, "hood": true, "years": 20}},
	{"id": "curse", "flag": "monk_robbed", "years": 1.0, "who": "Edmund", "role": "Yaşlı keşişin çırağı", "news": "Batıdan gelen bir genç, elinde boş bir kutuyla seni bekliyor",
		"look": {"tunic": [0.24, 0.19, 0.14], "trim": [0.20, 0.16, 0.12], "hair": [0.35, 0.24, 0.14], "beard": 0.0, "hood": true, "years": 20}},
	{"id": "hrafn", "flag": "feud_over", "not": "feud_killed", "years": 1.75, "who": "Hrafn", "role": "Ketil'in kardeşi", "news": "Hrafn geri döndü. Bu kez kucağında bir şey var",
		"look": {"tunic": [0.30, 0.26, 0.20], "trim": [0.46, 0.44, 0.42], "hair": [0.20, 0.18, 0.17], "beard": 1.1, "braid": true, "years": 45}},
	{"id": "steinar", "flag": "steinar_gone", "years": 2.0, "who": "Steinar", "role": "Sürgün", "news": "Kıyıya çürük bir kayık vurdu. İçinden Steinar çıktı",
		"look": {"cast": "steinar", "tunic": [0.24, 0.20, 0.18], "trim": [0.3, 0.26, 0.22], "hair": [0.40, 0.38, 0.36], "beard": 1.6, "years": 55}},
]

const RETURNS := {
	"sold": {
		"start": {"t": "Yüzümü tanıdın mı? Kumun içindeydi son gördüğünde. Kaça satmıştın beni? Ben unutmadım. Otuz altın.", "c": [
			["O günden utanıyorum. Al, iki katı.", "two", {"gold": -60, "honor": 4, "fame": 6, "kin": "back:sold_paid"}, {"gold": 60}], ["Özür dilerim. Başka sözüm yok.", "sorry", {"honor": 2, "kin": "back:sold_sorry"}], ["Bak, iyi olmuşsun işte.", "cold", {"honor": -3, "fame": -6, "kin": "back:sold_cold"}]]},
		"two": {"t": "Kesenin ağırlığı değil bu. Elin titriyor. Onu alıyorum, altını köyün ambarına bırak.", "c": [["Bırakırım.", "", {"fill_store": 30}]]},
		"sorry": {"t": "Günlerce bu cümleyi bekledim. Kısaymış. ...Yetiyor ama.", "c": [["Yolun açık olsun.", "", {}]]},
		"cold": {"t": "İyi oldum. Sana rağmen. Köyün seni dinlerken bunu da duysun.", "c": [["...", "", {}]]}},
	"sister": {
		"start": {"t": "Kenneth'in burada yaşadığını söylediler. Annemiz her akşam kapıya bir kase koyuyor. Onu geri götürmeye geldim.", "c": [
			["Karar onun. Ben kimseyi tutmam.", "own", {"honor": 2, "kin": "back:sister"}], ["Burada mutlu. Annene bunu götür.", "gift", {"wool": -3, "honor": 1, "kin": "back:sister"}, {"wool": 3}]]},
		"own": {"t": "Sordum. 'Bir kıyıda doğdum, öbüründe uyandım' dedi. Kalıyor. Ama annem artık kaseyi kaldırabilir.", "c": [["Kapımız size açık.", "", {"gold": 25}]]},
		"gift": {"t": "Yün... Kuzey kokuyor. Annem yastığına koyar bunu. Al, babamızın halkası. Onu kurtaran eldesin.", "c": [["Sağ salim var.", "", {"gold": 35}]]}},
	"book": {
		"start": {"t": "B-beni öldürme. Yaşlı keşiş yolladı. 'Kuzeyde beni bırakan biri var' dedi. Ona okumayı bilmediği bir kitap bırakmamı istedi. Bir de merhem.", "c": [
			["Otur, titreme. Ne yazıyor içinde?", "read", {"kin": "back:salve"}], ["Kitabı al, merhemi ver.", "salve", {"kin": "back:salve", "gold": 10}]]},
		"read": {"t": "İlk sayfada senin adın yazıyor. Altında tek satır: 'Bu el bir kez durdu.'", "c": [["...Bir daha oku.", "", {"honor": 2, "fame": 4}]]},
		"salve": {"t": "Yaraya sür. Bir de dua lazım ama onu ben ederim.", "c": [["Et bakalım.", "", {}]]}},
	"curse": {
		"start": {"t": "Yaşlı keşiş o kış öldü. Ocağı satın alacak gümüşü kalmamıştı. Bu kutu onundu. Boş. Sen doldur ya da geri götüreyim.", "c": [
			["Aldığımı geri koyuyorum. 40 altın.", "fill", {"gold": -40, "honor": 4, "kin": "back:curse"}, {"gold": 40}], ["Ölüye gümüş ne yapsın?", "no", {"honor": -2, "kin": "back:curse"}]]},
		"fill": {"t": "Çatıyı onaracağız. Kapının üstüne de adını yazmayacağız. Öyle istedi: 'Utandırmayın.'", "c": [["...Sağ olun.", "", {"fame": 6}]]},
		"no": {"t": "Bu yüzü aklımda tutacağım. Ben yazı yazarım, bilir misin? Yazılan kalır.", "c": [["Yaz.", "", {"fame": -4}]]}},
	"hrafn": {
		"start": {"t": "Bir kızım oldu. Adı Ketil'den geliyor: Katla. Karım 'o adama göster' dedi. 'Seni geri yollayan adama.'", "c": [
			["Kucağıma ver.", "hold", {"honor": 1, "kin": "back:hrafn"}], ["Uzun yol gelmişsiniz. İçeri gelin.", "in", {"kin": "back:hrafn"}]]},
		"hold": {"t": "Parmağını tuttu. Ketil de böyle tutardı, bırakmazdı. ...Artık borç yok aramızda. Sadece yol var.", "c": [["Yolun hep buraya çıksın.", "", {"iron": 6, "fame": 5}]]},
		"in": {"t": "Kılıcımı kapıda bırakırım. Bu kez kendi isteğimle.", "c": [["Ateş yanıyor.", "", {"iron": 6, "fame": 5}]]}},
	"steinar": {
		"start": {"t": "Korkma. Kılıcım yok. Ciğerim de yok artık. Üç kıyı gezdim, hiçbirinde ölmek istemedim. Burada ölmek istiyorum. İzin verir misin?", "c": [
			["Eski evin duruyor. Git, yat.", "yes", {"honor": 4, "fame": 8, "kin": "back:steinar_home"}], ["Sürgün sürgündür.", "no", {"honor": -2, "kin": "back:steinar_away"}]]},
		"yes": {"t": "Hep kazanmanı seyrettim. Bir tek bunu kıskanmadım, {name}. Bir tek bunu.", "c": [["Dinlen, Steinar.", "", {"flag": "steinar_rest"}]]},
		"no": {"t": "Peki. Ben de öyle derdim. ...İşin kötüsü bu.", "c": [["Git.", "", {}]]}},
}
