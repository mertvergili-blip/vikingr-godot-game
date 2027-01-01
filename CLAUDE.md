# VIKINGR çalışma kuralları

Oyunun sahibi kod yazmıyor: Türkçe, kısa ve sade anlat. Görmediğin veya çalıştırmadığın şeyi "oldu" deme.

## Prototip ve kapsam
- Yeni bir parçada önce tek temel mekaniği, sade görüntüyle oynanır hale getir. Süs sonra gelir.
- Büyük değişiklikten önce kısa plan yaz ve onay al. Onaydan sonra kodla.

## Adım adım ilerleme
- Fizik, kontrol, kamera ve görseli ayrı adımlarda ayarla. Her adımı ayrı dene.
- Görsel değişiklikte aynı kameradan önce/sonra ekran görüntüsüne bak.
- Hata anlatırken ne yapınca olduğu, ne beklendiği ve ne olduğu yazılsın.
- Belgede "şöyle veya böyle" kalmasın. Belirsizse tek karar yaz ya da sor.

## Gerçekçilik ve ses
- Sıra: hareket ve kamera oranı, malzeme, ışık, en son mercek ve gren.
- Animasyonun temas anını ölç. Darbe, ses ve hasar aynı ana bağlansın.
- Çarpışma ve takılınca kurtulma kurallarını en baştan dene.
- Ses dinlenemiyor: süre, seviye, kırpılma ve döngü eki ölçülür. Kulağa nasıl geldiğine oyunun sahibi karar verir.

## Güvenlik ve kayıt
- Kritik adımdan önce ve sonra commit at. Yarım işi gönderme: bu dala giden her şey canlı sayfada yayınlanır.

## Teknik
- Web çıktısı Godot 4.3, GL Compatibility. 4.4'e özgü özellik kullanma.
- Görseller kodla üretilir (`scripts/mesh_kit.gd`, `structures.gd`, `flora.gd`).
