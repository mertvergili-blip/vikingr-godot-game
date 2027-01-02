class_name Tales

## Every branching conversation. A tree is {node: {t: text, c: [choice...]}}
## starting at "start"; a choice is [label, next node or "", effects, needs].
## Effects are applied by Story.apply(). {name} is the hero's name.

const TREES := {
	"halvard_meet": {
		"start": {"t": "{name}. Babanın yürüyüşü var sende. Uyandığında evin soğuktu, biliyorum. Ateşi yakacak kimse kalmayınca ev de ölür.", "c": [
			["Ateşi ben yakarım.", "duty", {"honor": 1}], ["Babam bana ne bıraktı?", "left", {}], ["Ne istiyorsun, Halvard?", "blunt", {"might": 1}]]},
		"left": {"t": "Bir balta. Bir çatı. Bir de bana verdiği söz: 'Oğlum da kızım da olsa, köye sırtını dönmez.' Sözü tutmak sana kaldı.", "c": [["Tutarım.", "duty", {"honor": 1}], ["Söz karın doyurmaz.", "blunt", {"cunning": 1}]]},
		"duty": {"t": "İyi. O zaman konuşmayı bırakıp işe başlayalım. Kış kapıda, ambar boş. 10 odun getir. Ormanda ağaç çok.", "c": [["Gidiyorum.", "", {"saga": "Halvard'ın karşısına çıktım ve babamın sözünü üstlendim.", "flag": "met_halvard"}]]},
		"blunt": {"t": "Dişlerin var demek. Güzel. Steinar'ın da var. Aranızdaki farkı görmek isterim. 10 odun getir, sonra konuşuruz.", "c": [["Görürsün.", "", {"saga": "Halvard'la ilk kez konuştum. Sözlerimi yumuşatmadım.", "flag": "met_halvard"}]]},
	},
	"bjorn_meet": {
		"start": {"t": "Elinde babanın baltası. Onu ben dövdüm, {name}. Ağzı körelmiş. Babanınki hiç körelmezdi.", "c": [
			["Bana da öğretir misin?", "teach", {}], ["Babamı iyi tanır mıydın?", "father", {}]]},
		"teach": {"t": "Öğrenmek bedava. Çelik değil. Yün, süt, balık, ne getirirsen altın veririm. Altınla gelirsen baltanı keskinleştiririm.", "c": [["Anlaştık.", "", {"flag": "met_bjorn"}]]},
		"father": {"t": "Kardeşim Torvald'la aynı kürekteydiler. Batıya gittiler. Baban döndü, kardeşim dönmedi. Bileğinde gümüş bir halka vardı. Hâlâ orada bir yerdedir.", "c": [
			["Batıya gidersem halkayı ararım.", "", {"flag": "ring_promised", "honor": 1, "also": "met_bjorn", "saga": "Björn'e söz verdim: Batıya gidersem kardeşinin halkasını arayacağım."}], ["Ölüler gümüş takmaz, Björn.", "", {"flag": "met_bjorn", "might": 1}]]},
	},
	"audur_meet": {
		"start": {"t": "Geleceğini biliyordum, {name}. Hayır, kehanet değil. Çok gürültülü yürüyorsun.", "c": [["Bende ne görüyorsun?", "see", {}], ["Ben kehanete inanmam.", "doubt", {"might": 1}]]},
		"see": {"t": "İki yol. Birinde adın taşa kazınır, ötekinde suya. Hangisinin hangisi olduğunu söylersem yolu değiştirirsin.", "c": [["O zaman söyleme.", "", {"flag": "met_audur", "honor": 1}], ["Söyle. Değiştirmek isterim.", "", {"flag": "met_audur", "cunning": 1}]]},
		"doubt": {"t": "Kurt da ayı da sana inanmaz. Yine de geceleri gelirler. Süt getir, balık getir, tanrılara bir şey fısıldayayım.", "c": [["Belki.", "", {"flag": "met_audur"}]]},
	},
	"freydis_meet": {
		"start": {"t": "Dikkat et, o tahta çürük. Ben Freydis. Sen {name}, değil mi? Herkes senden bahsediyor. Çoğu da iyi şeyler söylemiyor.", "c": [["Ya sen ne diyorsun?", "say", {}], ["Konuşsunlar.", "let", {"might": 1}], ["Kim ne diyor, anlat bakalım.", "who", {"cunning": 1}]]},
		"say": {"t": "Ben görmeden konuşmam. Babam denizde kaldı, ben iskelede. Bir gün bu gemi açılacak ve ben içinde olacağım. Sen de olursan bakarız.", "c": [["Birlikte açılırız.", "", {"flag": "met_freydis", "honor": 1}]]},
		"let": {"t": "Ha! Sevdim bunu. Köydekiler susmayı bilmez, rüzgâr gibi. Sen rüzgâra küsmüyorsun demek.", "c": [["Yelken açıyorum.", "", {"flag": "met_freydis"}]]},
		"who": {"t": "Steinar en çok. 'Çiftçi çocuğu reis olmaz' diyor. Sesi alçak ama herkes duyuyor.", "c": [["Bunu aklımda tutarım.", "", {"flag": "met_freydis"}]]},
	},
	"steinar_meet": {
		"start": {"t": "Ah. Çiftçi. Yolumun üstünde duruyorsun.", "c": [["Yol geniş, Steinar.", "wide", {"honor": 1}], ["O zaman dolan.", "push", {"might": 1}], ["Affedersin, seni fark etmemiştim.", "slight", {"cunning": 1}]]},
		"wide": {"t": "Şimdilik. Halvard gözlerini yumduğunda daralacak. O gün nerede durduğuna dikkat et.", "c": [["Ederim.", "", {"flag": "met_steinar"}]]},
		"push": {"t": "...Cesur. Cesurları severim. Mezarları hep manzaralı olur.", "c": [["Seninki de güzel olur.", "", {"flag": "met_steinar", "saga": "Steinar yolumdan çekilmemi istedi. Çekilmedim."}]]},
		"slight": {"t": "Dilin baltandan keskin. Dikkat et, ikisi de insanın kendi elini keser.", "c": [["Denerim.", "", {"flag": "met_steinar"}]]},
	},
	"steinar_offer": {
		"start": {"t": "Gel, otur. Kavga aptallar içindir. Sana 40 altın vereyim. Karşılığında meclis günü susarsın. Sadece susmak. Ne kolay para.", "c": [
			["Altını al ve kabul et", "take", {"gold": 40, "honor": -2, "rival": 12, "flag": "steinar_offer", "also": "sold_out", "saga": "Steinar'ın altınını aldım. Avucumda ağır geldi."}],
			["[Kurnazlık] Al, ama sözünü tutma", "trick", {"gold": 40, "cunning": 2, "flag": "steinar_offer", "also": "tricked_steinar", "saga": "Steinar bana altın verip sustuğumu sandı."}],
			["Altını ayağının dibine at", "refuse", {"honor": 2, "fame": 6, "flag": "steinar_offer", "also": "refused_gold", "saga": "Steinar sessizliğimi satın almak istedi. Altınını çamura attım."}]]},
		"take": {"t": "Akıllı çocuk. Baban bu kadar akıllı değildi.", "c": [["...", "", {}]]},
		"trick": {"t": "Güzel. El sıkışalım. Elin terliyor, {name}. Heyecandan olmalı.", "c": [["Heyecandan.", "", {}]]},
		"refuse": {"t": "Herkesin önünde mi? Bunu unutmayacağım. Geceleri kapını iyi kapat.", "c": [["Kapım açık, Steinar.", "", {}]]},
	},
	"steinar_duel": {
		"start": {"t": "Herkes senden söz ediyor, {name}. Sözden sıkıldım. Dört fındık dalı, bir ip, iki silah. Halkadan çıkan kaybeder, düşen daha çok kaybeder.", "c": [
			["Halkayı kurun. (Düello)", "", {"duel": true}], ["Bugün değil.", "later", {}]]},
		"later": {"t": "Yarın da burada olacağım. Sen olur musun, bilmem.", "c": [["Görürüz.", "", {}]]}},
	"halvard_council": {
		"start": {"t": "Otur yanıma, {name}. Bu kış merdiveni iki kez dinlenerek çıktım. Bir reis merdivende dinlenmez. Koltuğu bırakıyorum. Kime kalacağını meclis söyler, yedi ses. Dördü seni isterse oturursun.", "c": [
			["Meclisi topla.", "", {"council": true}], ["Kim benden yana?", "count", {}], ["Daha hazır değilim.", "wait", {}]]},
		"count": {"t": "{votes}", "c": [["Meclisi topla.", "", {"council": true}], ["Önce biraz kapı çalayım.", "wait", {}]]},
		"wait": {"t": "Acele etme. Ama yaşlı adamın sabrı uzun, ömrü kısadır. Gündüz gel, boynuzu çalarım.", "c": [["Gelirim.", "", {}]]}},
	"council_open": {
		"start": {"t": "Beni dinleyin! Kırk kış bu koltukta oturdum. Bugün kalkıyorum. {father}'ın çocuğu {name} karşınızda. Söz senin. Neden sen?", "c": [
			["[Onur] Babam her kış bu köyü sayardı. Ben de sayacağım. Kimse eksik kalmayacak.", "", {"speech": "honor"}],
			["[Cesaret] Denizin ötesine gidip döndüm. Kapınıza kim gelirse önce beni bulur.", "", {"speech": "might"}],
			["[Kurnazlık] Komşularımızın ambarı dolu, bizimki yarım. Kılıç çekmeden dolduracağım.", "", {"speech": "cunning"}]]}},
	"council_sold": {
		"start": {"t": "Güzel sözler. Şimdi gerçeği duyun. Bu adam benden 40 altın aldı. Bugün susmak için! Sor bakalım {name}, koltuğu kaça satacak?", "c": [
			["Aldım. Utanıyorum. Yine de karşınızdayım.", "", {"answer": "owned", "honor": 1, "saga": "Mecliste herkesin önünde Steinar'ın altınını aldığımı söyledim."}],
			["Yalan! Bir kuruşunu görmedim.", "", {"answer": "denied", "honor": -2}],
			["O 40 altın burada. Köyün ambarına bırakıyorum.", "", {"answer": "gave", "gold": -40, "fill_store": 20, "saga": "Steinar'ın altınını mecliste ambara bıraktım."}, {"gold": 40}]]}},
	"council_tricked": {
		"start": {"t": "Susacaktın! El sıkıştık! 40 altınımı aldın, {name}!", "c": [
			["Duydunuz. Sessizliğimi satın almaya kalktı.", "", {"answer": "boasted", "cunning": 1, "saga": "Steinar mecliste kendi ağzıyla beni satın almak istediğini söyledi."}],
			["Altının ambarda, Steinar. Kışın herkes yiyecek.", "", {"answer": "gave", "gold": -40, "fill_store": 20}, {"gold": 40}],
			["Ne altını?", "", {"answer": "denied", "honor": -1}]]}},
	"council_refused": {
		"start": {"t": "Bir çiftçi çocuğu! Ben sizi yıllarca besledim. O ne yaptı? Altınımı çamura attı. Kışın o altınla kaç çocuk doyardı?", "c": [
			["Köyün sesi satılık değildi. Hâlâ değil.", "", {"answer": "proud", "honor": 1}],
			["Öyle çok istiyorsan, gel çamurdan al.", "", {"answer": "fierce", "might": 1}],
			["[Kurnazlık] O altınla neyi satın alacaktın, anlatsana.", "", {"answer": "sly", "cunning": 1}]]}},
	"council_plain": {
		"start": {"t": "Bir çiftçi çocuğu! Ben sizi yıllarca besledim. O ne yaptı? Odun taşıdı. Odun taşıyan herkes reis mi olacak?", "c": [
			["Odunu taşıyan, ocağın kimin için yandığını bilir.", "", {"answer": "calm", "honor": 1}],
			["Ellerin yumuşak, Steinar. Uzat da köy görsün.", "", {"answer": "fierce", "might": 1}],
			["[Kurnazlık] Besledin mi? Ambarın anahtarını göster o zaman.", "", {"answer": "sly", "cunning": 1}]]}},
	"council_lost": {
		"start": {"t": "Saydınız mı? Yetmedi! Eski yasa ne der? Söz yetmezse halka konuşur. Gel {name}. Ben kazanırsam bir daha bu taşların arasında ağzını açmazsın, üç gün boyunca.", "c": [
			["Halkayı kurun. Koltuk için.", "", {"answer": "ring"}],
			["Köyün sözü yeter. Üç gün sonra yine geleceğim.", "", {"answer": "waited", "honor": 1}]]}},
	"stranger": {
		"start": {"t": "...su... Lütfen. Gemimiz battı. Ben Kenneth. Denizciyim, savaşçı değil. Beni öldürecek misin?", "c": [
			["Ona süt ver ve ateşin yanına götür", "help", {"milk": -1, "honor": 2, "fame": 5, "flag": "stranger_done", "also": "stranger_saved", "saga": "Kıyıda yarı ölü bir yabancı buldum. Ona süt ve ateş verdim. Adı Kenneth."}, {"milk": 1}],
			["Pelerinini ver, köyü göster", "warm", {"honor": 1, "fame": 2, "flag": "stranger_done", "also": "stranger_saved", "saga": "Kıyıya vuran yabancı Kenneth'i köye aldım."}],
			["[Kurnazlık] Batıyı nasıl savunuyorlar, anlat", "trade", {"cunning": 2, "flag": "stranger_done", "also": "stranger_secret", "saga": "Kenneth'in canı karşılığında batıdaki manastırın gizli geçidini öğrendim."}],
			["Steinar'ın adamlarına sat", "sell", {"gold": 30, "honor": -3, "fame": -4, "flag": "stranger_done", "also": "stranger_sold", "saga": "Yardım isteyen bir adamı 30 altına sattım. Freydis gördü."}]]},
		"help": {"t": "Sen... Seni anlatmışlardı bize. Canavarlar diye. Bunu unutmam. Batıda bir manastır var, duvarının batı köşesi yıkık. Kimseye söyleme.", "c": [["İç, konuşma.", "", {"flag": "stranger_secret"}]]},
		"warm": {"t": "Tanrı seni korusun. Hangisi dinliyorsa artık.", "c": [["Hepsi dinler.", "", {}]]},
		"trade": {"t": "Manastırın batı duvarı yıkık. Nöbetçiler oraya bakmaz. Çanı susturan herkesi susturur. Şimdi... şimdi su verir misin?", "c": [["Al.", "", {}]]},
		"sell": {"t": "Hayır. Hayır, lütfen...", "c": [["Arkana bakma", "", {}]]},
	},
	"kenneth": {"start": {"t": "{name}! Burada herkes bana bakıyor ama kimse taş atmıyor. Bunu sana borçluyum. Ağları onarıyorum, biraz işe yarıyorum.", "c": [["İyi görünüyorsun.", "", {}]]}},
	"audur_dream": {
		"start": {"t": "Dün gece üç ateş gördüm, {name}. Yandıkça taşlar konuştu. Ateşler sönük şimdi. Ormanın ağzında, kıyıda ve kuzey yamacında. Üçünü de bu gece yakar mısın?", "c": [
			["Yakarım.", "yes", {"flag": "dream_started"}], ["Rüyalara yürümem.", "no", {"flag": "dream_refused", "might": 1}]]},
		"yes": {"t": "Karanlık çökünce. Gündüz yanan ateşi ölüler göremez. Bitince bana dön.", "c": [["Karanlığı beklerim.", "", {"saga": "Auður rüyasında üç ateş görmüş. Gece olunca yakmamı istedi."}]]},
		"no": {"t": "Ateşler bekler. Onlar sabırlıdır, sen değilsin.", "c": [["Hoşça kal.", "", {}]]},
	},
	"audur_dream_done": {
		"start": {"t": "Gördüm. Üçü de yandı. Taşlar bir ad söyledi. Senin adını. Ama öteki kelimeyi anlayamadım: 'reis' mi, 'rüzgâr' mı.", "c": [
			["Reis olduğuna inanmak isterim.", "", {"flag": "dream_done", "fame": 8, "might": 1, "bless": "war", "saga": "Üç ateşi yaktım. Taşlar adımı söylemiş."}],
			["Rüzgâr da bana yeter.", "", {"flag": "dream_done", "fame": 8, "honor": 1, "bless": "war", "saga": "Üç ateşi yaktım. Taşlar adımı söylemiş."}]]}},
	"bjorn_ring": {
		"start": {"t": "Bu... Bunu nereden... Torvald. İçindeki çiziği ben yapmıştım, çocukken. {name}, söyleyecek söz bulamıyorum. Demirciler söz bulamaz zaten.", "c": [
			["Evine döndü, Björn.", "gift", {"honor": 2, "flag": "ring_returned", "fame": 6, "saga": "Torvald'ın halkasını Björn'e verdim. Demirci ilk kez çekici bıraktı."}]]},
		"gift": {"t": "Al bunu. Torvald için dövmüştüm. Hiç kan görmedi. Seninle görsün.", "c": [["Onun adıyla taşırım.", "", {"sword": true}]]}},
	"halvard_feast": {
		"start": {"t": "Susun! Bu akşam ateşin başında bir sandalye boş değil. {name} batıya gitti ve döndü! Ne söylemek istersin?", "c": [
			["Zafer hepimizin. İçelim!", "all", {"honor": 2, "fame": 6, "flag": "feast_done", "saga": "Şölende kadehimi köye kaldırdım."}],
			["Beni hatırlayın. Yeter.", "me", {"might": 2, "fame": 8, "flag": "feast_done", "saga": "Şölende adımı söyledim ve kimse gülmedi."}],
			["[Kurnazlık] Steinar'a kadeh kaldır", "st", {"cunning": 2, "rival": -8, "flag": "feast_done", "saga": "Kadehimi Steinar'a kaldırdım. Herkesin önünde içmek zorunda kaldı."}]]},
		"all": {"t": "Duydunuz mu? Böyle konuşan birini en son babasında görmüştüm. Kadehleri kaldırın!", "c": [["Skål!", "", {}]]},
		"me": {"t": "Ha! Gençken ben de böyleydim. Kadehleri kaldırın, kulaklarınız çınlasın!", "c": [["Skål!", "", {}]]},
		"st": {"t": "...Steinar? İç bakalım. Yüzün neden ekşidi, bal likörü bu!", "c": [["Skål, Steinar.", "", {}]]}},
	"monk": {
		"start": {"t": "Lütfen! Bu sandıkta altın yok. Yalnızca kitaplar. Yetmiş yıllık emek. Altın haçı al, ama kitapları bırak.", "c": [
			["Haçı al, kitapları bırak", "cross", {"loot": 35, "honor": 1, "flag": "monk_done"}],
			["Hiçbir şey alma. 'Saklan.'", "spare", {"honor": 3, "fame": 4, "flag": "monk_done", "also": "monk_spared", "saga": "Manastırda yaşlı bir keşişi bağışladım. Bana adını söyledi: Aldhelm."}],
			["Hepsini al. Kitap kapağındaki gümüşü de", "all", {"loot": 60, "honor": -3, "flag": "monk_done", "also": "monk_robbed", "saga": "Bir keşişin yetmiş yıllık kitaplarını kapaklarındaki gümüş için söktüm."}]]},
		"cross": {"t": "...Teşekkür ederim. Bunu söylediğime inanamıyorum.", "c": [["Ben de.", "", {}]]},
		"spare": {"t": "Neden? ...Benim adım Aldhelm. Birinin bunu bilmesini istedim. Mezarlığın yanındaki sandığa bak. Torvald diye bir adamın eşyaları orada. Gömmüştük, dua da etmiştik.", "c": [["Hatırlayacağım, Aldhelm.", "", {}]]},
		"all": {"t": "Kör müsünüz siz? Bunlar... bunlar dünya...", "c": [["Sus artık.", "", {}]]}},
	"storm": {
		"start": {"t": "{name}! Kuzeyden fırtına geliyor! Yelkeni indirirsek gece karaya çıkarız, kimse görmez. Üstüne sürersek gün ağarmadan varırız ama gemi bizi döver!", "c": [
			["[Kurnazlık] Yelkeni indirin. Karanlıkta varırız.", "", {"cunning": 1, "flag": "arrive_night"}],
			["Üstüne sürün! Thor bizi izlesin!", "", {"might": 1, "health": -20, "fame": 3, "flag": "arrive_dawn"}]]}},
	"torstein_meet": {
		"start": {"t": "Dur bakayım. Halfdan'ın yürüyüşü bu. Ben Torstein. Babanla aynı dalgada ıslandım, çocuk.", "c": [
			["Bana onu anlat.", "father", {"honor": 1}], ["Hâlâ balığa çıkıyor musun?", "sea", {}]]},
		"father": {"t": "Kışın denize bakardı, konuşmazdı. Bir gün sordum. 'Köyü sayıyorum' dedi. 'Baharda eksik olmasın.' O yüzden ambarı hiç boş bırakmazdı.", "c": [["Ben de bırakmam.", "", {"flag": "met_torstein", "saga": "Yaşlı Torstein babamı anlattı: Her kış köyü sayarmış, baharda eksik olmasın diye."}]]},
		"sea": {"t": "Deniz beni çağırıyor ama dizlerim başka köyden. Şimdi ağ onarıp gençlerin yalanlarını dinliyorum.", "c": [["Benimkiler doğru çıkar.", "", {"flag": "met_torstein"}]]},
	},
	"ragnhild_meet": {
		"start": {"t": "Ragnhild. Köyün sırtındaki her gömlek bu ellerden geçti. Seninkinin dikişi atmış, biliyor muydun?", "c": [
			["Diker misin?", "sew", {}], ["Tek başına mı çalışıyorsun?", "alone", {"honor": 1}]]},
		"sew": {"t": "Dikerim. Karşılığında oğlum Ulf'a göz kulak ol. Kocam denizde kalalı beri kılıçlı her adamın peşinden gidiyor.", "c": [["Gözüm üstünde olur.", "", {"flag": "met_ragnhild", "honor": 1}]]},
		"alone": {"t": "Ulf var. On bir yaşında, evin erkeği sanıyor kendini. Kışın tezgâh durmuyor. Durursa düşünmeye başlıyorum.", "c": [["Kışın uğrarım.", "", {"flag": "met_ragnhild", "honor": 1}]]},
	},
	"ulf_meet": {
		"start": {"t": "Sen {name} misin? Batıya gidecekmişsin! Beni de götürsene. Çok hafifim, yer kaplamam!", "c": [
			["Önce biraz büyü.", "grow", {}], ["Kılıç tutmayı biliyor musun?", "sword", {"might": 1}]]},
		"grow": {"t": "Büyüyorum zaten! Her kış direğe çizik atıyoruz. Görürsün, bir gün senden uzun olacağım.", "c": [["Bekliyorum.", "", {"flag": "met_ulf"}]]},
		"sword": {"t": "Sopayla biliyorum! Gunnar amca bana 'kurt yavrusu' diyor. Annem duyunca kızıyor.", "c": [["Kurt yavrusu, ha?", "", {"flag": "met_ulf"}]]},
	},
	"gunnar_meet": {
		"start": {"t": "Yavaş bas. Yarım saattir dinlediğim geyiği kaçırdın. Ben Gunnar. Orman benim ambarım.", "c": [
			["Kusura bakma.", "sorry", {"honor": 1}], ["Geyik zaten kaçacaktı.", "joke", {"cunning": 1}]]},
		"sorry": {"t": "Özür avı geri getirmez ama iyi bir huy. Kışın kurtlar köye iner. O gece yanımda sessiz basan biri işime yarar.", "c": [["Haber ver yeter.", "", {"flag": "met_gunnar"}]]},
		"joke": {"t": "Ha! Belki. Karım Sigrid'e böyle konuşma, seni kazana atar.", "c": [["Aklımda tutarım.", "", {"flag": "met_gunnar"}]]},
	},
	"sigrid_meet": {
		"start": {"t": "Ellerin boşsa bir çapa al. Ben Sigrid. Köyün ekmeği bu topraktan, birası bu ellerden çıkar.", "c": [
			["Kışa yetecek mi?", "winter", {"honor": 1}], ["Birayı duyunca geldim.", "beer", {}]]},
		"winter": {"t": "Yetmez. Her ağız günde bir lokma ister, kış dört gün sürer, biz on kişiyiz. Hesabı sen yap. Ambar, büyük evin yanında. Kapısı herkese açık.", "c": [["Payımı koyarım.", "", {"flag": "met_sigrid", "saga": "Sigrid hesabı önüme koydu: Kış dört gün, ağız on. Ambar yetmiyor."}]]},
		"beer": {"t": "Herkes birayı duyunca geliyor. Buğdayı duyunca gelen yok. Farkı görüyor musun?", "c": [["Buğdayla gelirim.", "", {"flag": "met_sigrid"}]]},
	},
	"ragnhild_ulf": {
		"start": {"t": "{name}! Ulf'u gördün mü? Yatağı soğuk. Tahta kılıcı da yok. Dün bütün akşam kurtlardan söz etti...", "c": [
			["Nereye gitmiş olabilir?", "where", {}], ["Çocuktur, döner.", "cold", {"honor": -1}]]},
		"cold": {"t": "Babası da 'dönerim' demişti. Ben onu hâlâ bekliyorum. Bunu bir daha yaşayamam.", "c": [["...Bulurum onu.", "", {"flag": "ulf_lost", "saga": "Ulf kayıp. Ragnhild'in elleri titriyordu."}]]},
		"where": {"t": "Gunnar'ın av sehpasının oradan ormana bakardı hep. Kuzeydoğuya. Lütfen. Hava kararmadan.", "c": [["Onsuz dönmem.", "", {"flag": "ulf_lost", "honor": 1, "saga": "Ulf kayıp. Ragnhild'e oğlunu getirmeden dönmeyeceğimi söyledim."}]]}},
	"ulf_found": {
		"start": {"t": "Ben... ben korkmadım. Azıcık. Kurdu öldürüp postunu anneme getirecektim. Sonra üç tane daha çıktı.", "c": [
			["Korkmak ayıp değil. Kaçmamak cesaret.", "brave", {"honor": 1}], ["Annen seni ölü sanıyor!", "angry", {"might": 1}]]},
		"brave": {"t": "Sen de korkuyor musun? ...Gerçekten mi? O zaman ben de savaşçıyım! {name}, anneme kurtları söyleme. Bir daha dışarı bırakmaz beni. Söz ver.", "c": [["Hadi eve.", "", {"flag": "ulf_back"}]]},
		"angry": {"t": "...Babam gibi mi? Ben öyle istemedim. Ben sadece... Kurtları söyleme ona. Lütfen. Söyleme.", "c": [["Hadi eve.", "", {"flag": "ulf_back"}]]}},
	"ulf_home": {
		"start": {"t": "Ulf! Gel buraya. Gel. ...{name}, neredeydi? Ne oldu orada? Bana doğruyu söyle.", "c": [
			["Kurtlar çevresini sarmıştı. Yetiştim.", "truth", {"honor": 2, "flag": "ulf_truth", "saga": "Ulf'u kurtların arasından aldım ve annesine her şeyi anlattım."}],
			["[Kurnazlık] Ağaca çıkmış, inemiyordu", "cover", {"cunning": 2, "flag": "ulf_cover", "saga": "Ulf'u kurtların arasından aldım. Annesine ağaçta bulduğumu söyledim."}]]},
		"truth": {"t": "Kurtlar... Teşekkür ederim. Bunu bana kimse söylemezdi. 'Korkma' derlerdi. Ulf! Bahara kadar kapının önünden öteye adım atmak yok!", "c": [["Kızma ona. Seni düşünmüş.", "", {"wool": 4}]]},
		"cover": {"t": "Ağaca mı? Dizindeki çamur, gömleğindeki ısırık... Peki. Ağaca. Al şunu, soğukta giyersin. Ulf da sana göz kırpıyor, görmedim sanma.", "c": [["İyi geceler, Ragnhild.", "", {"wool": 4}]]}},
	"halvard_theft": {
		"start": {"t": "Kapıyı ört. Ambardan yiyecek eksiliyor. Her gece biraz. Köy fısıldaşıyor: Kimi yabancı diyor, kimi Steinar. Kışa böyle girersek kavga çıkar.", "c": [
			["Kimin yaptığını bulurum.", "how", {}], ["Kapıya nöbetçi dik.", "guard", {"might": 1}]]},
		"guard": {"t": "Nöbetçi dikersem herkes herkesten şüphelenir. Sessizce bulunsun istiyorum.", "c": [["Peki. Sessizce.", "how", {}]]},
		"how": {"t": "Yere bak. Yer yalan söylemez. Ambarın önünden başla. Ve {name}... Bulduğunda önce düşün, sonra konuş.", "c": [
			["Öyle yaparım.", "", {"flag": "theft_on", "eat_store": 8, "saga": "Ambardan yiyecek çalınıyor. Halvard sessizce bulmamı istedi."}]]}},
	"torstein_thief": {
		"start": {"t": "Ayağıma bakıyorsun. Topal ayağıma. ...Demek buldun. Otur. Yaşlı adamın hırsızlığını dinle.", "c": [
			["Neden, Torstein?", "why", {}], ["Çocukların ekmeğini çaldın.", "why", {"might": 1}]]},
		"why": {"t": "On dokuz kış önce. Ambar boşaldı. Karım payını bana verdi, 'ben yedim' dedi. Baharda kalkmadı. O günden beri her güz bir çuval saklarım. Elim yapıyor, ben değil.", "c": [
			["Halvard bilmeli. Köy karar versin.", "told", {"honor": 1, "flag": "theft_done", "also": "theft_told", "fill_store": 8, "fame": 6, "saga": "Ambarı boşaltan Torstein'dı. Halvard'a söyledim. Doğruydu ama ağır geldi."}],
			["Aramızda kalsın. Eksiği ben koyarım (4 et)", "secret", {"meat": -4, "fill_store": 20, "honor": 2, "flag": "theft_done", "also": "theft_secret", "fame": 3, "saga": "Torstein'ın sırrını sakladım. Ambarın eksiğini kendi etimle doldurdum."}, {"meat": 4}],
			["[Kurnazlık] Herkes Steinar'ı biliyor nasılsa", "blame", {"cunning": 2, "honor": -2, "rival": -15, "flag": "theft_done", "also": "theft_blamed", "fill_store": 8, "saga": "Torstein'ın suçunu Steinar'ın üstüne attım. İşe yaradı. Bu beni korkuttu."}]]},
		"told": {"t": "Öyle olsun. Adalet de açlık gibidir, yaşa bakmaz. Ağlarımı kime bırakacağımı düşünürüm artık.", "c": [["...", "", {}]]},
		"secret": {"t": "Neden? ...Babanın oğlu. Halfdan da bir kış kapıma çuval bırakmış, kim olduğunu söylememişti. Ben biliyordum.", "c": [["Ye, Torstein. Sakla değil, ye.", "", {}]]},
		"blame": {"t": "Steinar'ı sevmem. Ama yapmadığı şey için... Sen iyi bir yalancısın, {name}. Bu bir övgü değil.", "c": [["Kışı atlatalım yeter.", "", {}]]}},
	"groa": {
		"start": {"t": "Yaklaş. Adını biliyorum, yüzünü rüyada gördüm. Ben Gróa. Köyden köye yürürüm, herkes aynı soruyu başka sesle sorar. Sen ne soracaksın?", "c": [
			["Önümde ne var?", "ahead", {}], ["Reis olacak mıyım?", "chief", {}], ["Babam bana bir şey söylüyor mu?", "father", {}]]},
		"ahead": {"t": "...Duman çekiliyor... {omen}", "c": [["Bunu değiştirebilir miyim?", "change", {}], ["Duydum.", "end", {}]]},
		"chief": {"t": "Koltuk bir ağaçtan kesilir, ağaç kimin oturacağını bilmez. Ama sayıyorlar, {name}. Kime el uzattın, kime sırtını döndün. Hepsini sayıyorlar.", "c": [["Peki önümde ne var?", "ahead", {}]]},
		"father": {"t": "Denizin altında konuşmak zordur. Yalnız şunu duyuyorum: 'Kapıyı açık bıraktım.' Ne demek, sen bilirsin.", "c": [["...Biliyorum.", "ahead", {"honor": 1}]]},
		"change": {"t": "Nornlar ipi eğirir, düğümü sen atarsın. Bana bir şey borçlu değilsin. Ama aç gelene ekmek veren evde ip kolay kopmaz.", "c": [["Buğdayımdan al. (3 buğday)", "fed", {"wheat": -3, "honor": 1}, {"wheat": 3}], ["Yolun açık olsun.", "end", {}]]},
		"fed": {"t": "Ellerin cömert. O zaman bir şey daha: Mızraklı adama sırtını dön, sağ yanından geçsin. Anlamadın. Anlayacaksın.", "c": [["Anladığımda seni anarım.", "", {"flag": "groa_gone", "today": "groa_day", "bless": "bounty", "fame": 3, "saga": "Gezgin kâhin Gróa ekmeğimi yedi ve ellerime baktı: {omen}"}]]},
		"end": {"t": "Söz söylendi. Artık senin sırtında, benim değil. Sabah yola çıkarım.", "c": [["Hoşça kal, Gróa.", "", {"flag": "groa_gone", "today": "groa_day", "saga": "Gezgin kâhin Gróa'yı dinledim: {omen}"}]]}},
	"hrafn": {
		"start": {"t": "Halfdan'ın çocuğu sensin. Gözler aynı. Benim adım Hrafn. On sekiz yaz önce baban, kardeşim Ketil'i bir iskelede öldürdü. Böyle bir iskelede. Kan borcu babadan çocuğa geçer.", "c": [
			["Neden öldürdü?", "why", {}], ["Ne istiyorsun?", "want", {}]]},
		"why": {"t": "Bir kadın, bir kupa, bir laf. Kim bilir. Ketil de melek değildi. Ama kardeşimdi.", "c": [["Ne istiyorsun?", "want", {}]]},
		"want": {"t": "Ya altmış altın, kardeşimin bedeli. Ya kılıç. Yasa ikisini de tanır. Ben ikisine de razıyım.", "c": [
			["Kardeşinin bedelini öde (60 altın)", "paid", {"gold": -60, "honor": 2, "fame": 6, "flag": "feud_over", "also": "feud_paid", "saga": "Babamın doğmadan önceki borcunu ödedim. Hrafn parayı saymadı."}, {"gold": 60}],
			["Halvard ara bulsun, yarısını vereyim (30 altın)", "half", {"gold": -30, "cunning": 1, "fame": 3, "flag": "feud_over", "also": "feud_paid", "saga": "Halvard araya girdi. Hrafn bedelin yarısına razı oldu, yarısını saygısına saydı."}, {"gold": 30}],
			["Kılıcını çek.", "", {"might": 1, "feud": true}],
			["Bana zaman ver.", "wait", {}]]},
		"paid": {"t": "...Bu kadar mı? On sekiz yaz bu an için yaşadım. Kılıç bekliyordum. Elim nereye gideceğini bilmiyor. Baban da böyle miydi?", "c": [["Bilmiyorum. Ben böyleyim.", "", {}]]},
		"half": {"t": "Reisinizin saçı beyaz, sözü ağır. Peki. Ketil pazarlık etmeyi severdi. Bu iş bitti, {name}. Denizde karşılaşırsak yelken indiririz.", "c": [["İndiririz.", "", {}]]},
		"wait": {"t": "On sekiz yaz bekledim. Birkaç gün daha beklerim. Kaçarsan evini yakarım.", "c": [["Kaçmam.", "", {}]]}},
	"hrafn_down": {
		"start": {"t": "Yap. Hadi. Ketil'e geldiğimi söylerim. Onu çok beklettim.", "c": [
			["Kılıcını indir, elini uzat", "", {"honor": 3, "fame": 10, "flag": "feud_spared", "saga": "Hrafn diz çöktü. Elimi uzattım. Uzun süre baktı, sonra tuttu."}],
			["Borcu kapat", "", {"might": 2, "honor": -2, "fame": 4, "saga": "Hrafn diz çökmüştü. Bitirdim. Denizin sesi değişmedi."}]]}},
	"feast": {
		"start": {"t": "Susun! Bu etin sahibi burada. İlk kadeh kime, {name}? Salon bekliyor.", "c": [
			["Odin'e, bize verdiği günler için!", "boast", {"might": 1}], ["Aramızda olmayanlara.", "dead", {"honor": 2}], ["Sofrayı kuran ellere!", "hands", {"honor": 1}]]},
		"dead": {"t": "...Torvald. {father}. Denizde kalanlar. Babam derdi ki, ölüler şölende kapının yanında oturur. Yer bırakın.", "c": [["Skål.", "boast", {}]]},
		"hands": {"t": "Duydun mu Sigrid? Bu, seni kraldan önce saydı! Vurun masalara!", "c": [["Skål!", "boast", {}]]},
		"boast": {"t": "Şimdi övünme sırası! Kural belli: Söylediğini yapmış ol ya da yapacağına ant iç. Steinar ayağa kalktı bile. 'Ben bu köyün kılıcıyım' diyor. Ya sen?", "c": [
			["Ben bu köyün çatısıyım.", "roof", {"honor": 2, "fame": 3, "saga": "Şölende Steinar 'kılıcım' dedi. Ben 'çatıyım' dedim. Salon sustu, sonra masalara vurdu."}],
			["Kılıç dediğin bileyi ister. Gel bileyelim!", "blade", {"might": 2, "fame": 3, "rival": -4, "saga": "Şölende Steinar'ın övünmesine güldüm. Salon da güldü."}],
			["[Kurnazlık] Steinar'a içelim! Bu kadar uzun konuşan susamıştır", "drink", {"cunning": 2, "rival": -6, "saga": "Şölende Steinar'a öyle çok içirdim ki övünmesinin sonunu unuttu."}]]},
		"roof": {"t": "...Çatı. Yağmuru yiyen odur, kimse teşekkür etmez. Güzel söz. Çok güzel. Çalın! Sigrid, Gunnar, kalkın!", "c": [["Skål!", "", {}]]},
		"blade": {"t": "Hah! Steinar, yüzün birana düştü! Oturun, oturun. Kılıçlar duvarda kalacak bu gece. Çalın!", "c": [["Skål!", "", {}]]},
		"drink": {"t": "İçti! Bir daha içti! Steinar, kelimelerin ayağına dolanıyor! Çalın, çalın!", "c": [["Skål!", "", {}]]}},
	"gunnar_wolves": {
		"start": {"t": "{name}. Geyiği temiz indirmişsin. Ama geyiğin peşinde olan yalnız sen değilsin. Üç kurt. Dün gece ağılın dibine kadar geldiler. Çit çiğnenmiş.", "c": [
			["Nerede yatıyorlar?", "where", {}], ["Korkuyor musun, Gunnar?", "fear", {"might": 1}]]},
		"fear": {"t": "Korkmayan avcı tanırım. Hepsini gömdüm. Kurt tek geldiğinde bakar, üç geldiğinde sayar.", "c": [["Nerede yatıyorlar?", "where", {}]]},
		"where": {"t": "Kuzeybatıda, kayaların altında. Arkanı açık bırakma. Biri oyalar, öteki ısırır. Atlayacak olan önce yere çöker, o an karşıla.", "c": [
			["Üçünü de bitiririm.", "", {"flag": "wolf_hunt", "saga": "Gunnar'a söz verdim: Ağıla inen üç kurdu bulacağım."}]]}},
	"gunnar_slain": {
		"start": {"t": "Üçü de mi? Karnı şiş dişi de mi? ...Olan olmuş. Ağıl bu kış rahat eder. Orman etmez belki.", "c": [
			["Köy ormandan önce gelir.", "", {"flag": "wolves_told", "might": 1, "fame": 8, "gold": 15, "saga": "Kurtların üçünü de öldürdüm. Gunnar teşekkür etti ama gülmedi."}]]}},
	"gunnar_spared": {
		"start": {"t": "İkisini gördüm, taşa yatırmışsın. Üçüncüsü?", "c": [
			["Yavruluydu. Bıraktım.", "truth", {"honor": 1}], ["Kaçtı, yetişemedim.", "lie", {"cunning": 1}]]},
		"truth": {"t": "Babam da bırakırdı. 'Ormanı boşaltan, oğluna boş orman bırakır' derdi. Al, bu senin.", "c": [["Eyvallah.", "", {"flag": "wolves_told", "fame": 10, "gold": 15, "saga": "Yavrulu kurdu bıraktım. Gunnar bunun için bana daha çok saygı duydu."}]]},
		"lie": {"t": "Kaçtı demek. İzinde yürüdüm, {name}. On adım ötende durmuş, sana bakmış. Neyse. İyi iş.", "c": [["...", "", {"flag": "wolves_told", "fame": 6, "gold": 15}]]}},
	"gunnar_cabin": {
		"start": {"t": "Dağda bir kulübe var. Babanla ikimiz yaptık. İnsan orada bir iki gece tek başına kalınca kendini tanır. Ya da donar. Baban senin yaşındayken gitti.", "c": [
			["Ben de giderim.", "go", {}], ["Ne buldu orada?", "found", {}]]},
		"found": {"t": "Söylemedi. Ama giden çocuktu, inen çocuk değildi.", "c": [["Gidiyorum.", "go", {}]]},
		"go": {"t": "Kuzeye, derenin başına yürü. Baltanı yanından ayırma. Et asarsan kokusu uzağa gider, orada senden büyük olanlar da acıkır.", "c": [
			["Tek başıma.", "", {"flag": "cabin_started", "saga": "Babamın kulübesine gidiyorum. Kimseyi yanıma almadım."}]]}},
	"bear_name": {
		"start": {"t": "Kar yeniden sessiz. Omuzunda derin bir pençe izi, ellerinde buhar. Köy bunu anlatacak. Sana ne diyecekler?", "c": [
			["Ayıpostlu", "", {"nick": "Ayıpostlu", "saga": "Dağdan inerken adım değişmişti: Ayıpostlu."}],
			["Demirpençe", "", {"nick": "Demirpençe", "saga": "Dağdan inerken adım değişmişti: Demirpençe."}],
			["Ayıboğan", "", {"nick": "Ayıboğan", "saga": "Dağdan inerken adım değişmişti: Ayıboğan."}]]}},
	"audur_tattoo": {
		"start": {"t": "{nick}. Evet, duydum. Taşlar bile duydu. Post eskir, güve yer. Derinin altına işlenen kalır. Is ve iğne. Otur.", "c": [
			["Pençe izini işle", "hurt", {"tattoo": "claw", "fame": 4, "saga": "Auður ayının pençesini şakağıma işledi. Ses çıkarmadım."}],
			["Bitmeyen düğümü işle", "hurt", {"tattoo": "knot", "fame": 4, "saga": "Auður alnıma başı sonu olmayan bir düğüm işledi."}],
			["Derim böyle kalsın", "no", {"flag": "tattoo_refused"}]]},
		"hurt": {"t": "...Kıpırdama. Ayının hakkı bu. Sen onun canını aldın, o senin yüzünde yaşayacak. Bitti.", "c": [["Artık ikimiz de buradayız.", "", {}]]},
		"no": {"t": "Peki. Bazı izler zaten görünmez.", "c": [["Öyle.", "", {}]]}},
	"errand_news": {
		"start": {"t": "Bir haber mi? Söyle.", "c": [["{news_from} diyor ki: {news}.", "thanks", {}]]},
		"thanks": {"t": "Ben de onu bekliyordum. Al şunu, ayağına yorgunluk olmasın.", "c": [["Eksik olma.", "", {"news": true}]]}},
	"horse_name": {
		"start": {"t": "At duruyor. Nefesi ikinizin arasında buhar oluyor. Burnunu avucuna dayıyor. Adı ne olsun?", "c": [
			["Fırtına", "end", {"call": "Fırtına"}], ["Kuzgun", "end", {"call": "Kuzgun"}], ["Yele", "end", {"call": "Yele"}], ["Külrengi", "end", {"call": "Külrengi"}]]},
		"end": {"t": "Kulakları sana dönüyor. Evinin önünde seni bekleyecek.", "c": [["Hadi eve.", "", {}]]}},
	"goat_name": {
		"start": {"t": "Keçi avluyu kokluyor, çitin bir dalını ısırıyor, sonra sana bakıyor. Burayı beğendi. Adı ne olsun?", "c": [
			["Gerda", "end", {"goat": "Gerda"}], ["Boncuk", "end", {"goat": "Boncuk"}], ["İnatçı", "end", {"goat": "İnatçı"}]]},
		"end": {"t": "Adını duyunca kulağını oynatıyor. Ya da sinek kondu.", "c": [["Hoş geldin.", "", {"saga": "Kendi keçim var artık."}]]}},
	"dog_name": {
		"start": {"t": "Son lokmayı da yuttu. Sonra gitmedi. Yanına oturdu, sırtını dizine yasladı. Adı ne olsun?", "c": [
			["Garm", "end", {"dog": "Garm"}], ["Duman", "end", {"dog": "Duman"}], ["Sadık", "end", {"dog": "Sadık"}], ["Kurt", "end", {"dog": "Kurt"}]]},
		"end": {"t": "Kulaklarını dikti. Bu adı beğendi. Ya da elindeki et kokusunu.", "c": [["Gel oğlum.", "", {"saga": "Aç bir köpek besledim. Artık gölgem dört ayaklı."}]]}},
	"falcon_name": {
		"start": {"t": "Kanadını açtı, iki kez çırptı, uçmadı. Başını yana eğip sana bakıyor. Adı ne olsun?", "c": [
			["Skadi", "end", {"falcon": "Skadi"}], ["Rüzgâr", "end", {"falcon": "Rüzgâr"}], ["Gölge", "end", {"falcon": "Gölge"}]]},
		"end": {"t": "Koluna geçti. Pençeleri sıkı, ama canını yakmıyor.", "c": [["Gökyüzü senin.", "", {"saga": "Düşen şahin yeniden uçtu. Her seferinde koluma dönüyor."}]]}},
	"toke_meet": {
		"start": {"t": "Bu evi yapan sensin demek. Ben Toke. Kayık yaparım. Köşe geçmelerine baktım, bıçak girmiyor arasına.", "c": [
			["Nereden geldiniz?", "from", {}], ["Kayık mı dedin?", "boat", {}]]},
		"from": {"t": "Kuzeyden. Kışın köyümüzü deniz aldı. Çatı arayan çoktu, çatı yapan yoktu.", "c": [["Burası artık eviniz.", "", {"flag": "met_toke", "honor": 1}]]},
		"boat": {"t": "Ormanın meşesi iyi. Bir gün bana ağaç getirirsen sana suya değince gülen bir kayık yaparım.", "c": [["Sözünü tutarım.", "", {"flag": "met_toke"}]]}},
	"dalla_meet": {
		"start": {"t": "Ayakkabını sil. Şaka, daha yer toprak. Ben Dalla. Yolda üç şey kurtardım: kocamı, kazanımı, tavuklarımı.", "c": [
			["Hangi sırayla?", "order", {}], ["Tavuk mu?", "hens", {}]]},
		"order": {"t": "Kocama sorma. Tavuklar önce bindi kayığa.", "c": [["Hoş geldin Dalla.", "", {"flag": "met_dalla"}]]},
		"hens": {"t": "Yuvada iki yumurta bırakırsan biri sabaha civciv olur. Bir kulüben varsa sana da iki tavukla horoz veririm.", "c": [["Aklımda.", "", {"flag": "met_dalla"}]]}},
	"wait_season": {
		"start": {"t": "Ocağın başına otur. Dışarıda günler geçer, mevsim döner. Ambarda ne varsa köy onunla yaşar, sen de heybendekiyle.", "c": [
			["Mevsim dönene kadar kal", "", {"season": true}], ["Bir yıl geçsin", "", {"years": 1}], ["Beş yıl geçsin", "", {"years": 5}], ["Vazgeç", "", {}]]}},
	"sail": {
		"start": {"t": "Kürekler hazır, rüzgâr batıya esiyor. Açılırsak geri dönüş yok, ta ki ganimetle ya da onsuz dönene kadar. Hazır mısın {name}?", "c": [["Yelken aç!", "", {"sail": true}], ["Henüz değil.", "", {}]]}},
}

## Overheard remarks: villager -> [condition, lines]; the last match wins.
const BARKS := {
	"Halvard": {"day": ["Dizlerim kar kokusu alıyor.", "{name}. Baban da bu saatte kalkardı."], "night": ["Ateş insanı genç gösterir."], "raid": ["Batıdan dönen omuzlar başka türlü durur."], "honor": ["Seninle gurur duyuyorum, bunu bir kez söylerim."], "shame": ["Hakkında duyduklarım hoşuma gitmedi."]},
	"Bjorn": {"day": ["Su verme işi sabır ister.", "Elini ateşe yaklaştırma."], "night": ["Kollarım hâlâ çekiç sallıyor."], "raid": ["Kılıç sesi bana kardeşimi hatırlatır."], "honor": ["Selam olsun sana, {name}."], "shame": ["Altının sıcak geliyor bu ara. Nereden buluyorsun?"]},
	"Audur": {"day": ["Kargalar bugün sessiz.", "Ayak izlerin buradan geçmişti, yarın."], "night": ["Ay bir şey saklıyor."], "raid": ["Elindeki kan kurudu ama rüyalarında kurumaz."], "honor": ["Taşlar sana eğiliyor."], "shame": ["Gölgen boyunu geçmiş."]},
	"Freydis": {"day": ["Halatı bırakma dedim, bıraktılar!", "Rüzgâr döndü. Hissettin mi?"], "night": ["Yıldızlar açık. Tam yelken gecesi."], "raid": ["Bir daha ne zaman açılıyoruz?"], "honor": ["Seninle her denize çıkarım."], "shame": ["O yabancıya yaptığını gördüm."]},
	"Steinar": {"day": ["Bak, çiftçimiz uyanmış.", "Yavaş yürü. Düşersin."], "night": ["Karanlıkta herkes aynı boyda."], "raid": ["Birkaç keşiş kovaladın diye..."], "honor": ["İyilik pahalı bir huydur."], "shame": ["Sen de benden farksızmışsın."]},
	"Torstein": {"day": ["Martılar alçaktan uçuyor.", "Bu ağın deliği balıktan çok."], "night": ["Dalga sesi olmadan uyuyamam."], "raid": ["Dönenleri sayarım. Hep."], "honor": ["Baban görse başını sallardı. Çok bile sayılır."], "shame": ["Baban böyle yapmazdı, çocuk."]},
	"Ragnhild": {"day": ["Ulf! Uzağa gitme!", "İplik koptu yine."], "night": ["Gece dikiş göz ister."], "raid": ["Bir daha gidersen yedek gömlek al."], "honor": ["Ulf'a seni örnek gösteriyorum."], "shame": ["Ulf'un yanında dikkat et sözlerine."]},
	"Ulf": {"day": ["Yakala beni!", "Ben Thor'um, sen dev ol!"], "night": ["Uykum yok ki benim."], "raid": ["Orada ejderha var mıydı?"], "honor": ["Ben büyüyünce {name} olacağım!"], "shame": ["Annem seninle konuşma dedi."]},
	"Tove": {"day": ["Tahta kılıcım nerede?", "Dedem bugün üç balık tuttu. Ben saydım!"], "night": ["Yıldızlardan biri göz kırptı."], "raid": ["Bana deniz kabuğu getirdin mi?"], "honor": ["Sen iyi birisin. Dedem öyle diyor."], "shame": ["Dedem seninle konuşma dedi."]},
	"Leif": {"day": ["Yarışalım mı? Ateşe kadar!", "Kolumu sık. Sertleşmiş mi?"], "night": ["Kurt sesi miydi o?"], "raid": ["Kaç kişiydiler? On mu? Yüz mü?"], "honor": ["Ben de {name} gibi vuracağım."], "shame": ["Babam sana güvenmiyor."]},
	"Gunnar": {"day": ["Rüzgâr kokumu taşıyor. Bugün av yok.", "Dün üç kurt izi saydım."], "night": ["Duydun mu? Hayır, sus. Dinle."], "raid": ["İnsan avlamak bana göre değil."], "honor": ["Sırtımı sana dönerim. Az kişiye dönerim."], "shame": ["Ormanda böylesini yalnız bırakırız."]},
	"Sigrid": {"day": ["Toprak yalan söylemez.", "Şu sıra bir uzasın, gör."], "night": ["Mayayı uyandırmayın, yeni daldı."], "raid": ["Altın yenmiyor, söyleyeyim."], "honor": ["Kupanı uzat, {name}."], "shame": ["Ekmek paylaşılır. Sen bunu unuttun galiba."]},
}
