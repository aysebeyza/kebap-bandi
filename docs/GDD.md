# Kebap Bandı — Tasarım Dokümanı

Kesinleşen kurallar [PLAN.md](../PLAN.md) içindedir. Bu dosya ayrıntıları ve **onay bekleyen varsayılanları** tutar.

## Zaman, mangal ve bant

- Oyun adımlarla ilerler; her adımda bant bir yuva döner. *Onay bekleyen varsayılan:* x1 hızda adım süresi 0,34 sn (`data/denge.json → bant.adim_suresi`); x2 hızda yarısı.
- Hazırlık tezgâhı 7 yuvadır (`tezgah_kapasite`, bölüm başına `tezgah` ile değişebilir). 7. yuva dolduğu anda, o malzeme bir tarifi tamamlamıyorsa bölüm kaybedilir. Yani son yuvaya yalnızca tarifi tamamlayan malzeme konabilir.
- *Onay bekleyen varsayılan:* Usta, bir tarif tamamlanır tamamlanmaz kendiliğinden pişirir; aynı anda birden çok yemek pişebilir. Pişme süresi 6 adım (1,5 sn, `pisme_adim`).
- *Onay bekleyen varsayılan:* Usta yalnızca hâlâ sipariş edilmiş yemeği pişirir: henüz oturmamış müşterinin siparişi de olabilir; o yemek bantta dönerek bekler. Birden çok tarif tamamsa önce oturan müşterininki, sonra sırası en yakın olanınki pişer.
- Bant 48 yuvalık bir halkadır. Pişen yemek 0. yuvadan (ustanın önü) banda girer; yuva doluysa kısa bir kuyrukta bekler.
- Dört koltuk 5, 19, 29 ve 43. yuvaların önündedir. Bant saat yönünde döner.

## Müşteriler

- Her müşterinin tek bir siparişi vardır: bir yemek türü ve adet.
- Müşteri, istediği yemek önünden geçince onu alır. Her geçişte bir tane alır.
- Siparişi biten müşteri kalkar. 6 adım (1,5 sn) sonra yerine sıradaki sipariş oturur (`musteri_gelis_adim`).
- Siparişler bölüm verisindeki sırayla gelir. Çeşitler torbadan çekilir; her çeşit bir kez gelmeden aynı çeşit tekrar gelmez.

## Bölümler

- Bölümler elle çizilmez. `data/bolumler.json` her bölüm için şu parametreleri tutar: tohum, yemek çeşidi, sipariş sayısı, adet aralığı, karışıklık ve tezgâh yuvası.
- Üretici (`scripts/core/uretici.gd`) siparişleri oluşturur, her siparişin tarif malzemelerini "ne zaman lazım" sırasına göre sütunlara dağıtır: erken lazım olan üstte durur. Karışıklık arttıkça bu sıra bozulur ve oyuncunun malzeme "kazması" gerekir.
- Her üretilen bölüm otomatik oyuncuyla oynanır. Kazanılamazsa bir sonraki tohum denenir. Başsız test 30 bölümün hepsinin çözülebilir olduğunu doğrular.
- *Onay bekleyen varsayılan:* 30 bölüm.
  - Yemek çeşidi 1–10. bölümde 7, sonra 8, 9 ve 25. bölümden itibaren 10.
  - Sipariş sayısı 8'den 24'e çıkar; toplam yemek 13'ten yaklaşık 57'ye, malzeme 31'den yaklaşık 140'a çıkar.
- Denge raporu: `godot --headless --path . -s tools/denge_raporu.gd`. Rastgele dokunan oyuncunun kazanma oranı ilk bölümlerde %30–75, 14. bölümden sonra %0–2.

## Ekran (ilk sürüm)

- 10 yemek ve 14 malzeme Blender'da 3D modellenip simgeye çevrilir (`tools/blender/simgeler.py`, `docs/simgeler.png`): yumuşak ışık, sıcak ortam rengi, koyu kahve kontur. Simgelerin altında yumuşak gölge çizilir.
- Asıl görseller yapay zekâyla çizdirilen el çizimi resimlerdir (`docs/GORSEL_REHBERI.md`, ham hâlleri `assets/ham/`, kesilmiş hâlleri `assets/cizimler/`): 14 malzeme, 10 yemek, usta, 8 müşteri, mangal, döner ocağı, bant ve restoran arka planı. Blender simgeleri ve kod çizimleri yalnızca yedektir.
- Tezgâh yuvaları, sütun panosu ve sipariş balonları hâlâ kodla çiziliyor.
- Mangalda pişen yemeğin çevresindeki sarı halka pişme süresini gösterir.
- Tezgâhın son iki yuvası kalınca son yuva kırmızılaşır ve üstünde "!" çıkar.
- Müşteriler bandın üst ve alt kenarında, köşelere yakın oturur. Sipariş balonu dış yanda durur.
- Sütunda en üstteki malzemenin arkasında açık renkli bir daire, dokunulabilir olduğunu gösterir.
- *Onay bekleyen varsayılan:* Bölüm kazanılınca "Afiyet olsun!" çıkar ve sonraki bölüme geçilir. Kaybedilince "Tezgâh doldu!" çıkar ve bölüm tekrar oynanır. Kayıt yalnızca ulaşılan bölümü tutar.
- *Onay bekleyen varsayılan:* 30. bölümden sonra son bölümün ayarları yeni tohumlarla sonsuza kadar sürer.

## Altın ve reklam

Ayarlar `data/denge.json → ekonomi`, kurallar `scripts/core/ekonomi.gd` ve `scripts/core/bolum.gd`.
- *Onay bekleyen varsayılan:* Başlangıç altını 100.
- *Onay bekleyen varsayılan:* Ek yuva 60 altın (`yuva_bedeli`); bölümde en fazla 1 ek yuva (`en_fazla_ek_yuva`), reklamla da açılabilir.
- *Onay bekleyen varsayılan:* Ödül çubuğundan sonra "Reklam izle" ile kazanılan altın 2 katına çıkar.
- Ödül çubuğu saniyede 1,4 uç-uç geçiş hızıyla gidip gelir (`cubuk_hizi`).
- Reklam hizmeti `scripts/reklam.gd` (otomatik yüklenen `Reklam`). Gerçek reklam ağı bağlanana kadar 3 sn'lik deneme reklamı gösterir. Gerçek ağ (ör. AdMob) için bir hesap, Godot Android eklentisi ve yayın imzası gerekir; yalnızca `odullu_goster()` içi değişir.
- Altın ek yuvaya, geri almaya ve x2 hıza harcanır.

## Ses

- Tüm sesler `tools/ses_uret.py` ile sentezlenir (dışarıdan ses dosyası yok, lisans sorunu yok): dokunma, mangal cızırtısı, maşa tıngırtısı, servis zili, sevinç, uyarı, tezgâh doldu, kazanma, kaybetme, altın, düğme.
- Müzik: Hicaz makamında saz benzeri telli ezgi, dem ve maksum usulünde darbuka; 19 sn'lik döngü.
- Çalan: `scripts/ses.gd` (otomatik yüklenen `Ses`). Oyunda sağ üstteki hoparlör düğmesi sesi açıp kapatır; ayar kayıtta tutulur.
- *Onay bekleyen varsayılan:* Sesler geçicidir; beğenilmezse ücretsiz (CC0) ses paketleriyle değiştirilebilir, dosya adları aynı kalırsa kod değişmez.

## Yardımcılar, öğretici, menü

- **Geri al** (tezgâhın solu): son dokunulan malzeme tezgâhtan geldiği sütunun üstüne döner. Malzeme bir tarifte pişirildiyse geri alınamaz. Tezgâh doluyken "Tezgâh doldu" penceresinden de kullanılabilir.
- *Onay bekleyen varsayılan:* Geri al 30 altın (`ekonomi.geri_al_bedeli`). İpucu düğmesi sahibinin isteğiyle kaldırıldı (öğreticideki ok gösterimi kaldı). "Karıştır" bilerek yok: sütun sırasını bozmak bölümün çözülebilir olduğu garantisini bozar.
- **Öğretici:** 1. bölümde, ilk kez oynayana. Önerilen sütun okla gösterilir ve üç kısa yazı sırayla çıkar: malzemeye dokun → usta pişirir → tezgâh dolarsa yanarsın. 4. servisten sonra biter, bir daha çıkmaz (kayıtta `ogretici`).
- **Başlangıç ekranı:** oyunun adı, seçili ülkenin şefi, restoranı ve yemekleri, sağ üstte altın; ortada ülke kartı (‹ › ile ülkeler arasında gezilir, bayrak, ad, "x/15" ilerleme çubuğu ve hediyeler); altta Harita düğmesi, "Oyna — Bölüm N" ve Ayarlar (ses efektleri, müzik). Ekran: `scripts/ui/baslangic.gd`.
- *Onay bekleyen varsayılan:* Menü açılınca oyuncunun şu anki ülkesi seçili gelir; seçim kaydedilmez. "Oyna" seçili ülkenin sıradaki bölümünü açar; ülke bittiyse "Bölümler — Tekrar oyna" olur ve ülkenin bölüm haritasını açar; kilitli/hazır olmayan ülkede gri "Kilitli"/"Yakında" görünür. Ülke kartına dokunmak da ülkenin bölüm haritasını açar. Harita düğmesi şef kitabı açılışından sonra dünya haritasına götürür.
- *Onay bekleyen varsayılan (ileride):* Ülke hediyeleri ülke içinde 5., 10. ve 15. bölümde (`HEDIYELER`). Şimdilik yalnızca çubukta görünür, ulaşılanlar zıplar; dokununca "Ülke hediyeleri yakında geliyor!" yazar. Hediyenin içeriği (altın, yardımcı, restoran süsü?) sahibiyle kararlaştırılacak.
- **Duraklatma:** oyunda sol üstteki "Bölüm N" etiketine dokununca: Devam et, Bölümü baştan başlat, Ana menü.

## Bağlı malzemeler ve hız

- Bağ verisi bölümde `baglar`: her grup `[[sütun, alttan_sıra], ...]`. Üretici aynı sıradaki yan yana malzemeleri bağlar (`scripts/core/uretici.gd`).
- *Onay bekleyen varsayılan:* Bağlar 8. bölümde başlar: 8–10. bölümde 1, sonra her 3 bölümde bir artar, en çok 8 (`bag_sayisi`). 15. bölümden sonra bağların %35'i üçlüdür (`uclu_oran`).
- Bağlı hamle geri alınabilir; bağ da geri gelir. İlk bağlı bölümde bir kez "Bağlı malzemeler en üste gelince birlikte gider!" yazar.
- Otomatik oyuncu bağları bilir; bağlı bölümlerin hepsi çözülebilir (test). Rastgele dokunan oyuncunun kazanma oranı 15. bölümde %6, 21. bölümden sonra %0.
- *Onay bekleyen varsayılan:* x2 hız 100 altın, 30 dakika (`ekonomi.hizlandirma`); üst üste alınırsa süre uzar. Hız açıkken düğme altın rengindedir ve yanında kalan süre yazar.

## Dünya turu haritası

- Veri: `data/ulkeler.json` (ülke, şehir, renk, bölüm sayısı, yemek listesi). Yemek ve malzemelerde `ulke` alanı. Kurallar `scripts/core/harita.gd`, ekran `scripts/ui/harita.gd`.
- *Onay bekleyen varsayılan:* Sıra Türkiye → İtalya → Meksika → Hindistan; her ülke 15 bölüm (toplam 60). Yeni ülkelerde 8 yemek.
- *Onay bekleyen varsayılan:* Yemek çeşidi her ülkede 7'den başlayıp ülkenin tüm yemeklerine çıkar; sipariş sayısı, karışıklık ve bağlar tüm tur boyunca artar. Yeni ülkenin ilk bölümlerinde karışıklık biraz düşük başlar.
- Akış: Başlangıç → (Oyna: doğrudan bölüm; Harita: şef kitabı açılışı → dünya haritası) → ülke bölüm haritası → Bölüm → (kazanınca ödül) → ülke haritası. Ülkenin son bölümü bitince dünya haritası açılır, uçak sıradaki ülkeye uçar, gümüş kapak kalkar ve "<ülke> açıldı!" afişi çıkar. Ekranlar: `scripts/ui/kitap_giris.gd`, `scripts/ui/dunya.gd`, `scripts/ui/harita.gd`.
- *Onay bekleyen varsayılan:* Kitap açılışı (yaklaşık 3,5 sn) başlangıç ekranında Harita düğmesine her basışta gösterilir; dokununca geçilir.
- *Onay bekleyen varsayılan:* Ülke işareti: tabakta ülkenin ilk yemeği (Türkiye lahmacun, İtalya pizza, Meksika taco, Hindistan tavuk köri). Kilitli ülke gümüş servis kapağının altında, biten ülkede altın kenar ve yıldız. Konumlar `data/ulkeler.json` içinde `dunya` (haritada 0–1 arası x, y) ve isteğe bağlı `dunya_isaret` (tabağın yerden kayması, piksel; yakın ülkeler İtalya/Türkiye iki yana açılır).
- *Onay bekleyen varsayılan:* Dünya haritasındaki "Oyna" doğrudan sıradaki bölümü açar; ülkeye dokunmak o ülkenin bölüm haritasını açar.
- Dünya turu görselleri (Gemini): `assets/ham/dunya/` → dunya (yazısız dünya haritası), kitap_kapak, kitap_acik, ucak (yukarıdan, burnu yukarı), kapak_tabak (gümüş servis kapağı), harita_simge (menüdeki harita düğmesi), hediye (altın hediye kutusu).
- Çizimi tamamlanmamış ülke (yemek ya da malzeme resmi eksik) haritada "Yakında" görünür ve oynanamaz. Şef (`usta_<ülke>`), restoran (`arka_plan_<ülke>`) ve harita bölgesi (`harita_<ülke>`) resimleri isteğe bağlıdır; yoksa Türkiye'ninki ya da kodla çizilen bölge kullanılır.
- Kodla çizilen bölgeler: kıyı şeridi, ağaçlar, ülkenin simge yapısı (cami, kolezyum, basamaklı piramit, kubbeli saray) ve bayraklı ülke şeridi.
- Ülke çizimlerinin komut metinleri: `docs/ULKE_GORSEL_REHBERI.md` (`python tools/ulke_rehberi.py` üretir).
- Bölümlerin çözülebilir tohumu (`deneme`) `data/bolumler.json` içinde kayıtlıdır; oyun bölümü anında kurar. Bölüm verisi değişince `godot --headless --path . -s tools/bolum_hazirla.gd` çalıştırılır; testler her kayıtlı tohumun çözülebilir olduğunu doğrular.

## Henüz karar verilmeyenler (sonraki aşamalar)

- Yıldızlar ve bahşiş (*varsayılan önerisi:* tezgâhın en yüksek doluluğuna göre 1–3 yıldız)
- Yardımcılar: karıştır, geri al, tezgâha +1 yuva
- Gizli yemekler
- Görsel: usta, müşteriler ve restoranı da Blender'da üretmek; yuvarlak hatlı yazı tipi; duman, buhar, sevinç animasyonları
- Ses, reklam, can sistemi (*varsayılan:* ilk sürümde yok)
