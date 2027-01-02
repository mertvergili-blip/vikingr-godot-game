class_name Cases

## What the villagers bring before the high seat. Each side may be asked one
## question; one question out of four turns up the truth and with it a better
## ruling. r: words, e: effects, needs: goods it costs, a/b: what each side
## remembers, sa/sb: what they say, later: what comes of it two days on.

const LIST := {
	# Brought across the water, once there is a king to hear them.
	"shoal": {"a": "Ketil", "b": "Kark", "told": "İki köyden iki adam, ıslak bir ağın iki ucunu tutuyordu.",
		"at": "Hrafney'in güneyindeki sığlıkta balık kaynıyor, kralım. Ağımı attım. Bu adam gece gelmiş, ipini kesmiş! Pazarın çorbası boş kaldı.",
		"aq": [["Orada hep mi avlanırsın?", "...Bu yaz başladım. Bizim taraf boşaldı. Yirmi tezgâh doyuruyorum ben."], ["Sığlığın sahibi olduğunu bilmiyor muydun?", "Suyun sahibi mi olur? Taş gördüm, üst üste üç taş. Ne olduğunu sormadım."]],
		"bt": "Kestim. Saklamam. O sığlık Hrafney'in kışıdır. Ağaç yok, tarla yok, o var.",
		"bq": [["Neden önce konuşmadın?", "Konuştum. Üç gün bağırdım kayıktan. Silfrvik'te rüzgâr hep arkadan eser, duymazlar."], ["O üç taş ne?", "Gro'nun iki oğlunun taşı. Orada battılar. Gro kimseye söylemez. Ben de söylememiş olayım.", true]],
		"rule": [
			{"t": "Taşların içi Hrafney'in, dışı herkesin. Ketil her mevsim taşların önünden başını eğip geçsin.", "truth": true, "e": {"honor": 2, "fame": 8}, "a": "fair", "b": "fair", "sa": "Bilmiyordum... Bilseydim ağ değil ekmek bırakırdım.", "sb": "Gro bunu duyunca susacak. Onun suskunluğu teşekkürdür.", "later": "Ketil üç taşın dibine bir somun ekmek bırakmış. Ertesi sabah kapısında bir sepet balık bulmuş.", "after_goods": {"fish": 4}},
			{"t": "Sığlık Hrafney'in. Silfrvik kendi suyunda avlansın.", "e": {"fame": 3}, "a": "against", "b": "for", "sa": "Peki. Ama pazarda balık pahalanır, haberin olsun.", "sb": "Kış kışımıza kaldı."},
			{"t": "Deniz herkesindir. Kark ağı ödesin.", "e": {"fame": 2}, "a": "for", "b": "against", "sa": "Ben de öyle dedim!", "sb": "Neyle ödeyeyim? Taşla mı?", "later": "Gro üç gündür tepeden inmiyormuş. Kimse nedenini söylemiyor."},
			{"t": "Yeni ağ benden, sığlık nöbetleşe. 4 yün.", "needs": {"wool": 4}, "e": {"wool": -4, "honor": 1, "fame": 5}, "a": "for", "b": "for", "sa": "Kral ağı ha? Balık da kral olur artık.", "sb": "Nöbet olur. Ama ilk gün bizim."}]},
	"mast": {"a": "Haki", "b": "Inga", "told": "Kapıdan önce bir gemici, sonra dizine kadar gelen bir kız girdi.",
		"at": "Fırtına en iyi direğimi aldı, akıntı Hrafney'e vurdu. Gittim, yarısı yok! Yakmışlar. Direksiz gemi kayıktır, kralım.",
		"aq": [["Direğin olduğu belli miydi?", "Üstünde Silfrvik'in damgası vardı. Koca damga."], ["Kalan yarısı ne işe yarar?", "Kısa bir gemiye olur. Ya da on gece ateşe."]],
		"bt": "Onu ben buldum. Kumda yatıyordu. Kocaman bir ağaçtı. Hiç o kadar büyüğünü görmemiştim.",
		"bq": [["Damgayı gördün mü?", "Gördüm. Bir kuş sandım. Kuşlara iyi davranırız biz."], ["Neden yaktınız?", "Ninemin elleri tutmuyordu. Ağacı ben yaktım, o uyurken. Sabah elleri açıldı. Kızmadı ama ağladı.", true]],
		"rule": [
			{"t": "Kalan yarısı Hrafney'in ocağına. Haki'ye yeni direk kralın ormanından. 8 odun.", "truth": true, "needs": {"wood": 8}, "e": {"wood": -8, "honor": 2, "fame": 8}, "a": "fair", "b": "fair", "sa": "...Nineye mi? Söyleseydin be kızım. Öteki yarısını da ben taşırdım.", "sb": "Sana bir kuzgun tüyü getirdim. En büyüğünü.", "later": "Haki her ay Hrafney'e bir kayık odun bırakıyormuş. Inga ona gemiye çizsin diye kuş çizmiş."},
			{"t": "Denizin getirdiği, bulanındır.", "e": {"fame": 2}, "a": "against", "b": "for", "sa": "Damgayı boşuna mı vurduk?", "sb": "Deniz de öyle dedi bana."},
			{"t": "Kalan yarısını geri verin.", "e": {"fame": 2}, "a": "for", "b": "against", "sa": "Hakkım kadarı bu.", "sb": "Peki... Ninem kalın giyinir.", "later": "Hrafney'de bu ay iki gece ateş yanmamış. Arnkel bile yüzünü buruşturmuş."},
			{"t": "Zararı ben öderim. 20 altın.", "needs": {"gold": 20}, "e": {"gold": -20, "honor": 1, "fame": 5}, "a": "for", "b": "for", "sa": "Yeni direk, yeni yelken. Sağ ol kralım.", "sb": "Altın yanmıyor diye ninem sevmez. Ama teşekkür ederim."}]},
	"sheep": {"a": "Ragnhild", "b": "Gunnar", "told": "Ragnhild'in elinde kanlı bir tutam yün var.",
		"at": "En iyi koyunum öldü, reis. Kurt ağıla girmiş, çünkü kapı açıktı. O gece ağıla Gunnar bakıyordu. Koyunumu ödesin.",
		"aq": [["Kapıyı açık gören oldu mu?", "Ben gördüm, sabah. Sürgü yerdeydi. Gunnar'ın gözü de yerdeydi."], ["Kurt başka koyun aldı mı?", "Bir tek onu. En yünlüsünü. Ulf ona isim bile koymuştu."]],
		"bt": "Ağıla ben bakıyordum, doğru. Koyun benim nöbetimde öldü. Başka sözüm yok.",
		"bq": [["Kapıyı sen mi açık bıraktın?", "...Hayır. Ulf koyunu sevmeye girmişti. Sürgüyü unutmuş. Çocuktur reis, annesinin yanında söylemek istemedim.", true], ["Kurdu neden duymadın?", "Duydum. Koştum. Geç kaldım. Bunun neresini anlatayım?"]],
		"rule": [
			{"t": "Ulf yazı ağılda geçirsin, Gunnar ona kurdu öğretsin.", "truth": true, "e": {"honor": 2, "fame": 6}, "a": "fair", "b": "fair", "sa": "Ulf mu? Ah, benim oğlum... Peki reis. Öğrensin.", "sb": "İyi bir çoban çıkar ondan. Gözüm üstünde olur.", "later": "Ulf sürgüyü her gece üç kez yokluyormuş. Gunnar'ın gölgesi olmuş."},
			{"t": "Nöbet senindi, Gunnar. Koyunu öde.", "e": {"fame": 2}, "a": "for", "b": "against", "sa": "Hakkım buydu.", "sb": "Söz reisin.", "later": "Ulf annesine ağlamış: kapıyı açık bırakan oymuş. Gunnar boşuna ödemiş.", "after": ["wrong", "Gunnar"]},
			{"t": "Koyunu ben öderim. 15 altın.", "needs": {"gold": 15}, "e": {"gold": -15, "honor": 1, "fame": 4}, "a": "for", "b": "for", "sa": "Cömertsin, reis.", "sb": "Bunu unutmam."},
			{"t": "Kurdun suçunu insana yüklemem. Kimse ödemeyecek.", "e": {"fame": 1}, "a": "against", "b": "for", "sa": "Kurdu buraya getirip ona mı sorayım?", "sb": "Sağ ol reis."}]},
	"net": {"a": "Torstein", "b": "Freydis", "told": "Torstein yırtık bir ağı sürüye sürüye getirdi.",
		"at": "Bu ağı karımla ördüm. Üç kış sürdü. Freydis sormadan almış, böyle geri getirdi. Bak şuna! Balık değil, adam geçer.",
		"aq": [["Ağı sana sordu mu?", "Sormadı. Uyuyormuşum. Uyandırsaydı ya!"], ["Ne istiyorsun?", "Yenisini. Ya da altınını. Ya da bir özür. Kulağım ağır, duymamış olabilirim."]],
		"bt": "Ağı ben aldım. Yırtan da benim. Yenisini örerim ama elim kılıca alışık, çirkin olur.",
		"bq": [["Ağ neden yırtıldı?", "...Tayfadan biri suya düştü. Akıntı alıyordu. Elimde ip yoktu, ağ vardı. Adını sorma, utanıyor.", true], ["Neden izin istemedin?", "Hava dönüyordu. Denizde sıra beklenmez."]],
		"rule": [
			{"t": "Bu ağ bir can tutmuş. Onu bütün köy onaracak.", "truth": true, "e": {"honor": 2, "fame": 6}, "a": "fair", "b": "fair", "sa": "Can mı? Karım bunu duysa... Ağ kalsın öyle. Duvara asarım.", "sb": "Torstein, ilk ilmeği ben atarım.", "later": "Torstein eski ağı kulübesinin duvarına asmış. Gelene geçene gösteriyor."},
			{"t": "Freydis yeni ağın altınını ödeyecek.", "e": {"fame": 2}, "a": "for", "b": "against", "sa": "Hah. Bunu iyi duydum.", "sb": "Öderim. Ama bir dahaki sefere ağı değil seni ararım.", "later": "Ağla kurtulan tayfa konuşmuş. Köy Freydis'e haksızlık edildiğini söylüyor.", "after": ["wrong", "Freydis"]},
			{"t": "Yünü benden, emeği Freydis'ten. 3 yün.", "needs": {"wool": 3}, "e": {"wool": -3, "honor": 1, "fame": 4}, "a": "for", "b": "for", "sa": "Yumuşak ağ. Balıklar uyuyakalır.", "sb": "Örmeyi sen öğretirsin, ihtiyar."},
			{"t": "Denizde ağ herkesindir, Torstein.", "e": {"fame": 1}, "a": "against", "b": "for", "sa": "Karım herkes için örmemişti.", "sb": "Hızlı karar. Severim."}]},
	"kettle": {"a": "Sigrid", "b": "Bjorn", "told": "Salonun ortasına dibi delik bir kazan kondu.",
		"at": "Kazana yirmi altın verdim, daha iki ay olmadı. Dibi açıldı! Bütün bira yere aktı. Gunnar ağladı, ilk kez gördüm. Björn altınımı geri versin.",
		"aq": [["Kazanı en son ne zaman kullandın?", "Dün gece. Birayı aldım, sonra... Ocakta bıraktım. Boş. Uyuyakalmışım. Aman, yüzüme öyle bakma.", true], ["Bira nasıldı?", "Kimse bilmiyor! Yer içti!"]],
		"bt": "Kazan sağlam çıktı elimden. Demir kendi kendine delinmez.",
		"bq": [["Dövmede bir hata olabilir mi?", "Olabilirdi. Olsaydı söylerdim."], ["Onarabilir misin?", "Yarım günde. Ama suç benimmiş gibi değil."]],
		"rule": [
			{"t": "Björn yamasın. Sigrid de ilk fıçıyı ona versin.", "truth": true, "e": {"honor": 1, "fame": 6}, "a": "fair", "b": "fair", "sa": "Uyuyakaldığımı kimse duymasın ama. Herkes mi duydu? Peki.", "sb": "Fıçı büyük olsun.", "later": "Björn kazanı yamamış, fıçıyı da bitirmiş. Örsün başında türkü söylerken duymuşlar."},
			{"t": "Björn yirmi altını geri verecek.", "e": {"fame": 2}, "a": "for", "b": "against", "sa": "Oh! Yenisini alırım.", "sb": "Alsın. Yenisini başkası döver.", "later": "Gunnar ağzından kaçırmış: kazan boşken ocakta kalmış. Björn bunu duymuş.", "after": ["wrong", "Bjorn"]},
			{"t": "Demirini ben vereyim, iş bitsin. 1 demir.", "needs": {"iron": 1}, "e": {"iron": -1, "honor": 1, "fame": 4}, "a": "for", "b": "for", "sa": "Yaşa reis!", "sb": "Demir gelirse iş kolay."},
			{"t": "Aldığın kazan senindir, Sigrid. Ateşine sahip çık.", "e": {"fame": 1}, "a": "against", "b": "for", "sa": "Bu salona bira getirirken aklıma gelsin.", "sb": "Hm. Doğru."}]},
	"stone": {"a": "Sigrid", "b": "Ragnhild", "told": "İki kadın birbirine bakmadan içeri girdi.",
		"at": "Tarlaların arasındaki sınır taşı üç adım kaymış. Benim tarafa! Üç adım buğday demek, bir aylık ekmek demek.",
		"aq": [["Taş ne zaman kaydı?", "Güzün yerindeydi. Kar kalkınca baktım, orada değil. Yanında toprak kabarmış, yarılmış.", true], ["Ragnhild'i taşın başında gördün mü?", "Görmedim. Ama rüzgâr taş taşımaz."]],
		"bt": "Ben o taşa elimi sürmedim. İki kişi kaldıramaz onu. Dul kadın diye hırsız mı oldum?",
		"bq": [["Kaymış taşın yerine ekin ektin mi?", "Ektim. Taş neredeyse sınır orasıdır dedim. Yanlış mı ettim?"], ["Sana kim yardım edebilirdi?", "Kim edecek? Ulf mu? Kovayı zor kaldırıyor."]],
		"rule": [
			{"t": "Taşı don itmiş. Halvard eski yerini bilir, oraya dönsün.", "truth": true, "e": {"cunning": 1, "fame": 6}, "a": "fair", "b": "fair", "sa": "Don mu? Ragnhild, ben... Akşama ekmek getiririm.", "sb": "Getir. Tereyağı benden.", "later": "Sınır taşı eski yerine dönmüş. Sigrid ile Ragnhild aynı sırada ot yolarken görülmüş."},
			{"t": "Ragnhild üç adımı geri verecek, üstüne 10 altın.", "e": {"fame": 1}, "a": "for", "b": "against", "sa": "Hak yerini buldu.", "sb": "Toprağı al. Sözümü de geri al reis, sana verdiğim sözü.", "later": "Kuzey tarlasında üç taş daha kaymış. Don itmiş. Ragnhild'in suçu yokmuş.", "after": ["wrong", "Ragnhild"]},
			{"t": "Aradaki üç adımı birlikte ekip birlikte biçin.", "e": {"honor": 1, "fame": 3}, "a": "for", "b": "for", "sa": "Yarısı yarısıdır.", "sb": "Kavga etmekten iyidir."},
			{"t": "Taş neredeyse sınır odur.", "e": {"fame": 1}, "a": "against", "b": "for", "sa": "O zaman ben de bu gece bir taş taşıyayım.", "sb": "Sağ ol, reis."}]},
	"debt": {"a": "Steinar", "b": "Torstein", "told": "Steinar iki çentikli çubuğu kürsüye bıraktı.",
		"at": "Geçen kış bu ihtiyara otuz altın borç verdim. Süresi doldu. Altın yoksa kulübesini alırım. Yasa böyle der, reis. Yasayı bilirsin, değil mi?",
		"aq": [["Şahidin var mı?", "Şahit mi? Benim sözüm altından sağlamdır."], ["Kulübeyi ne yapacaksın?", "Yıkarım. Manzaramı kapatıyor."]],
		"bt": "Aldım, inkâr etmem. Karım hastaydı, ot parası lazımdı. Ama otuz değildi. Kulübeyi alırsa nerede öleceğim?",
		"bq": [["Kaç altın aldın?", "On. Çubuğa on çentik attık, ikiye böldük. Bak, benim yarımda on. Onunkinde otuz. Yirmisinin ağacı daha taze, bembeyaz.", true], ["Ödeyebilir misin?", "Her gün iki balık. Yeter mi, bilmem. Kaç günüm var, onu da bilmem."]],
		"rule": [
			{"t": "Yirmi çentik taze, Steinar. On altın alacaksın, fazlası yok.", "truth": true, "e": {"honor": 2, "fame": 9}, "a": "against", "b": "fair", "sa": "Ağaç kurur reis. Ben unutmam.", "sb": "Gözün benimkinden iyi görüyor. Karım da duydu bunu.", "later": "Torstein on altını balıkla ödemiş. Steinar balığı sevmezmiş."},
			{"t": "Borcu ben kapatıyorum. 30 altın.", "needs": {"gold": 30}, "e": {"gold": -30, "honor": 2, "fame": 5}, "a": "for", "b": "for", "sa": "Altın altındır. Kimden geldiği umurumda değil.", "sb": "Bunu nasıl öderim ben sana?"},
			{"t": "Borç borçtur. Kulübe Steinar'ın.", "e": {"honor": -1}, "a": "for", "b": "wrong", "sa": "Yasayı biliyormuşsun.", "sb": "...Kapının kolunu sökebilir miyim? Onu karım yapmıştı.", "later": "Torstein ağların altında uyuyor. Köy bunu gördü."},
			{"t": "[Steinar'ın uzattığı keseyi al] Kulübe onundur.", "e": {"gold": 25, "honor": -3, "cunning": 1}, "a": "for", "b": "wrong", "bribe": true, "sa": "Seninle iş yapılır, reis.", "sb": "O kese neydi? Gözüm zayıf ama o kadar değil.", "later": "Kesenin hikâyesi bütün evleri dolaşmış."}]},
	"iron": {"a": "Bjorn", "b": "Kenneth", "told": "Björn'ün eli hâlâ isli. Kenneth kapının yanında duruyor.",
		"at": "Örsün başından iki külçe demir gitti. Akşam yabancı oradaydı. Sabah demir yoktu.",
		"aq": [["Yerde iz var mıydı?", "Vardı. Geniş bir çizme. Topuğu çivili.", true], ["Onu alırken gördün mü?", "Görsem burada olmazdı. Yerde olurdu."]],
		"bt": "Ben almadım. Ateşin yanında ısındım, teşekkür ettim, gittim. Burada bir şey kaybolunca herkes önce bana bakıyor.",
		"bq": [["Demirle ne yapacaktın?", "Hiç. Ben ağ onarırım. Bana iğne yeter."], ["Birini gördün mü?", "Karanlıktı. Ayak sesi duydum. Ağırdı. Benim ayağımda ip sandalet var."]],
		"rule": [
			{"t": "İz çivili çizmenin. Kenneth'in ayağında ip var. Serbest.", "truth": true, "e": {"cunning": 1, "honor": 1, "fame": 7}, "a": "fair", "b": "fair", "sa": "Ayağına bakmadım. Ayıp ettim, yabancı.", "sb": "Adım Kenneth. Ama olsun. Teşekkür ederim.", "later": "Çivili çizme geçen tüccarın adamınınmış. İskelede yakalanmış, Björn bir külçeyi sana göndermiş.", "after_goods": {"iron": 1}},
			{"t": "Kenneth demiri bulana kadar Björn'e çalışacak.", "e": {"fame": 1}, "a": "for", "b": "against", "sa": "Körüğü çeksin.", "sb": "Yine mi suçlu benim?", "later": "Hırsız tüccarın adamıymış. Kenneth körüğü boşuna çekmiş.", "after": ["wrong", "Kenneth"]},
			{"t": "Demirini ben veriyorum, kapansın. 2 demir.", "needs": {"iron": 2}, "e": {"iron": -2, "honor": 1, "fame": 4}, "a": "for", "b": "for", "sa": "Demir demirdir.", "sb": "Ama ben almadım... Neyse. Sağ ol."},
			{"t": "Kanıt yoksa suç da yok. Dağılın.", "e": {"fame": 1}, "a": "against", "b": "for", "sa": "Örsün başına köpek bağlarım.", "sb": "Teşekkür ederim, reis."}]},
	"ash": {"a": "Gunnar", "b": "Audur", "told": "Auður bastonuna dayandı. Gunnar'ın elinde baltası yok, kapıda bırakmış.",
		"at": "Dikili taşların ardındaki dişbudağı kesmek istiyorum. Çatım göçüyor, bana uzun bir mertek lazım. Auður ağacın önüne oturdu, kalkmıyor.",
		"aq": [["Başka ağaç olmaz mı?", "Olur ama üç gün sürer. Kar üç gün beklemez."], ["Çatın ne kadar dayanır?", "Sigrid'in kazanı şimdiden içeri yağan suyla doluyor."]],
		"bt": "O ağaca dokunan elini geri alamaz. Söylediğim budur.",
		"bq": [["O ağaç neden önemli?", "...Kökünde oğlum yatıyor. Üç günlüktü. Kırk kış oldu. Kimseye söylemedim. Sen sordun.", true], ["Tanrılar ne diyor?", "Tanrılar susuyor. Ben konuşuyorum. Yetmez mi?"]],
		"rule": [
			{"t": "O ağaç kalacak. Gunnar, merteğin benden. 8 odun.", "truth": true, "needs": {"wood": 8}, "e": {"wood": -8, "honor": 2, "fame": 6}, "a": "fair", "b": "fair", "sa": "Ben... bilmiyordum. Baltamı oraya hiç götürmem.", "sb": "Kırk kıştır ilk kez hafifim.", "later": "Gunnar dişbudağın dibine küçük bir çit çekmiş. Kimseye nedenini söylememiş."},
			{"t": "Evdekiler yaşıyor. Ağaç kesilsin.", "e": {"might": 1}, "a": "for", "b": "wrong", "sa": "Çabuk keserim.", "sb": "Kes. Sonra bana bir daha yol sorma.", "later": "Dişbudak devrilmiş. Auður üç gündür ateşini yakmıyor."},
			{"t": "Ağaç kalsın. Gunnar başka ağaç bulsun.", "e": {"fame": 1}, "a": "against", "b": "for", "sa": "Sigrid'e sen anlat.", "sb": "Doğru olanı yaptın, nedenini bilmesen de."},
			{"t": "Gunnar, çatın bitene kadar salonumda uyuyun.", "e": {"honor": 1, "fame": 4}, "a": "for", "b": "for", "sa": "Salonda mı? Sigrid horluyor, baştan söyleyeyim.", "sb": "Ateşin iki evi ısıtsın."}]},
	"boat": {"a": "Dalla", "b": "Toke", "told": "Bir tavuk da onlarla birlikte içeri girdi.",
		"at": "Tavuklarım Toke'nin yarım kayığında yumurtluyor. Her sabah gidiyorum, yuva boş. Toke'nin de bıyığında yumurta sarısı var!",
		"aq": [["Kaç yumurta eksik?", "On bir. Saydım. İsimleri bile vardı."], ["Tavuklar neden orada?", "Kuytu, yumuşak, talaş dolu. Ben de tavuk olsam oraya girerdim."]],
		"bt": "Kayık yapıyorum, kümes değil! Çekici kaldırıyorum, altından tavuk çıkıyor. İş yürümüyor, reis.",
		"bq": [["Yumurtaları ne yaptın?", "Dokuzunu yedim. Affet. İkisini talaşın altına sakladım. Civciv çıkınca Dalla'ya gösterecektim. Şimdi bozuldu sürprizi.", true], ["Kayık ne zaman biter?", "Tavuklar izin verirse baharda."]],
		"rule": [
			{"t": "Kayık kümes olsun. Toke'ye yeni omurga benden. 6 odun.", "truth": true, "needs": {"wood": 6}, "e": {"wood": -6, "honor": 1, "fame": 6}, "a": "fair", "b": "fair", "sa": "Civciv mi? Toke! Bunu bıyığınla mı saklayacaktın?", "sb": "Yeni kayığın adını Gıdak koyacağım.", "later": "İki civciv çıkmış. Dalla birini sana ayırmış, şimdilik yumurtasını göndermiş.", "after_goods": {"egg": 2}},
			{"t": "Toke her sabah Dalla'ya bir balık borçlu.", "e": {"fame": 2}, "a": "for", "b": "against", "sa": "Tavuklar da balık sever.", "sb": "Yumurtadan pahalıya geldi."},
			{"t": "Dalla tavuklarını bağlasın.", "e": {"fame": 1}, "a": "against", "b": "for", "sa": "Tavuk bağlanmaz ki reis. Hiç denedin mi?", "sb": "Nihayet sessizlik."}]},
}
const DEEDS := {"fair": "judged_fair", "for": "judged_for", "against": "judged_against", "wrong": "judged_wrong"}


## Trees for the talk window: "case:<id>:a", ":b" and ":rule".
static func tree(path: String) -> Dictionary:
	var p := path.split(":")
	var c: Dictionary = LIST[p[1]]
	if p[2] == "rule":
		var list: Array = []
		for i in c["rule"].size():
			var r: Dictionary = c["rule"][i]
			if r.get("truth", false) and not Hero.has("case_truth"):
				continue
			var e: Dictionary = r["e"].duplicate()
			e["ruling"] = i
			list.append([r["t"], "", e, r.get("needs", {})])
		return {"start": {"t": "İkisini de duydun. Köy senin sözünü bekliyor, reis.", "c": list}}
	var out := {"start": {"t": c[p[2] + "t"], "c": []}}
	var qs: Array = c[p[2] + "q"]
	for i in qs.size():
		out["start"]["c"].append([qs[i][0], "q%d" % i, {"flag": "case_truth"} if qs[i].size() > 2 else {}])
		out["q%d" % i] = {"t": qs[i][1], "c": [["Anladım.", "", {}]]}
	return out


static func _fit(who: String) -> bool:
	if Kingdom.FOLK.has(who):
		return Kingdom.crowned()
	return Folk.here(who) and not Folk.is_ill(who)


## The next one whose two sides can both come, or "". Once all have been
## heard they start over, oldest first.
static func next() -> String:
	var done: Array = Hero.flags.get("cases_done", [])
	for id: String in LIST:
		if not done.has(id) and _fit(LIST[id]["a"]) and _fit(LIST[id]["b"]):
			return id
	for id: String in done:
		if LIST.has(id) and _fit(LIST[id]["a"]) and _fit(LIST[id]["b"]):
			return id
	return ""
