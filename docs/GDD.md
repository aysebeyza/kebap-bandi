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

- Bölümler elle çizilmez. Her ülkenin sınırsız bölüm sırası vardır; parametreler (yemekler, sipariş sayısı, adet aralığı, karışıklık, bağ, tezgâh) ülke içi bölüm numarasından `data/denge.json` → `bolum_egrisi` ile hesaplanır (`Uretici.parametre`).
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
- *Onay bekleyen varsayılan:* Bölüm kazanılınca "Afiyet olsun!" çıkar ve sonraki bölüme geçilir. Kaybedilince "Tezgâh doldu!" çıkar ve bölüm tekrar oynanır. Kayıt her ülkede ulaşılan bölümü tutar (`ilerleme`: {ülke: bölüm}); eski tek sıralı kayıt açılışta buna çevrilir.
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
- **Öğretici:** 1. bölümde, ilk kez oynayana. Önce bölüm menüsü açılır: yemekler, malzemeleri ve altında üç satırlık açıklama ("Müşteriler bu yemekleri sipariş eder…"), "Başla!" düğmesi. Kapanınca Menü düğmesi 4 sn parlar ("Menüyü buradan yeniden açabilirsin"). Sonra önerilen sütun okla gösterilir ve üç kısa yazı sırayla çıkar: malzemeye dokun → usta pişirir → tezgâh dolarsa yanarsın. 4. servisten sonra biter, bir daha çıkmaz (kayıtta `ogretici`).
- **Başlangıç ekranı:** oyunun adı, seçili ülkenin şefi, restoranı ve sıradaki bölümün yemekleri, sağ üstte altın; ortada ülke kartı (‹ › ile ülkeler arasında gezilir, bayrak, ad; "Yeni yemek: N bölüm sonra" ile sıradaki ülkeye kalan bölüm sırayla görünür; çubuk sıradaki yeni yemeğe ilerlemeyi gösterir, ucunda o yemek); altta Harita düğmesi, "Oyna — Bölüm N" ve Ayarlar (ses efektleri, müzik, "Oyunu sıfırla"). Ekran: `scripts/ui/baslangic.gd`.
- *Onay bekleyen varsayılan:* "Oyunu sıfırla" iki dokunuşla çalışır (ilki "Emin misin? Tekrar dokun", 3 sn içinde ikincisi siler). İlerleme, altın ve öğreticiler silinir; ses ayarları kalır.
- *Onay bekleyen varsayılan:* Menü açılınca oyuncunun şu anki ülkesi seçili gelir; seçim kaydedilmez. "Oyna" seçili ülkenin sıradaki bölümünü açar (eski ülkelerde de bölümler sürer); kilitli/hazır olmayan ülkede gri "Kilitli"/"Yakında" görünür. Ülke kartına dokunmak da ülkenin bölüm haritasını açar. Harita düğmesi şef kitabı açılışından sonra dünya haritasına götürür.
- *Onay bekleyen varsayılan (ileride):* Hediyeler her 5 bölümde bir (`hediye_aralik`), ülke haritasında ilgili taşın yanında durur. İçeriği (altın, yardımcı, restoran süsü?) sahibiyle kararlaştırılacak.
- **Duraklatma:** oyunda sol üstteki "Bölüm N" etiketine dokununca: Devam et, Bölümü baştan başlat, Ana menü.
- **Bölüm menüsü:** ülke haritasında her taşın yanında menü simgesi; taşa ya da simgeye dokununca o bölümün yemekleri ve her yemeğin malzemeleri (simge ve adıyla) açılır, yeni yemekte "YENİ" etiketi. Sıradaki bölümün menüsünde "Oyna" düğmesi var. Oyunda altın göstergesinin altındaki "Menü" düğmesi aynı pencereyi açar ve oyunu durdurur. Ekran: `scripts/ui/menu_penceresi.gd`.
- Biten bölümler yeniden oynanmaz (sahibinin isteği); haritada biten taşa dokununca yalnızca menüsü görünür.
- Menü simgesi Gemini ile çizildi (`assets/ham/dunya/menu_simge.jpg`); resim yoksa kod çizimine düşer.

## Bağlı malzemeler ve hız

- Bağ verisi bölümde `baglar`: her grup `[[sütun, alttan_sıra], ...]`. Üretici aynı sıradaki yan yana malzemeleri bağlar (`scripts/core/uretici.gd`).
- *Onay bekleyen varsayılan:* Bağlar 8. bölümde başlar: 8–10. bölümde 1, sonra her 3 bölümde bir artar, en çok 8 (`bag_sayisi`). 15. bölümden sonra bağların %35'i üçlüdür (`uclu_oran`).
- Bağlı hamle geri alınabilir; bağ da geri gelir. İlk bağlı bölümde bir kez "Bağlı malzemeler en üste gelince birlikte gider!" yazar.
- Otomatik oyuncu bağları bilir; bağlı bölümlerin hepsi çözülebilir (test). Rastgele dokunan oyuncunun kazanma oranı 15. bölümde %6, 21. bölümden sonra %0.
- *Onay bekleyen varsayılan:* x2 hız 100 altın, 30 dakika (`ekonomi.hizlandirma`); üst üste alınırsa süre uzar. Hız açıkken düğme altın rengindedir ve yanında kalan süre yazar.

## Dünya turu haritası

- Veri: `data/ulkeler.json` (ülke, şehir, renk, bölüm sayısı, yemek listesi). Yemek ve malzemelerde `ulke` alanı. Kurallar `scripts/core/harita.gd`, ekran `scripts/ui/harita.gd`.
- *Onay bekleyen varsayılan:* Sıra Türkiye → İtalya → Meksika → Hindistan. Her ülkenin bölümleri sınırsızdır (sınırı sahibi sonra belirleyecek). Bir ülkede 15 bölüm bitince (`ulkeler.json` → `acilis_bolumu`) sıradaki ülke açılır; eski ülkede oynamaya devam edilir.
- *Onay bekleyen varsayılan:* Ülkenin yemekleri bölüm ilerledikçe birer birer açılır (`ulkeler.json` → `yemekler` sırası ve `yemek_bolumu`). Türkiye: 1. bölümde Ayran, Simit, Çay; 3. bölümde Kumpir, 5. bölümde Lahmacun; sonra 15. bölüme dek her 2 bölümde, sonra her 3 bölümde bir yeni yemek (87. bölümde 34 yemeğin hepsi açık). Benzer yemekler (Adana, Döner, Köfte, İskender) aralıklı açılır. Diğer ülkeler: 3 yemekle başlar, her 2 bölümde bir yemek. Yeni yemek açılınca oyunda "Yeni yemek: …!" yazar; haritada o taşın yanında yemek balonu durur.
- **Malzeme sayısı:** her ülkede 1–3. bölümde yemekler tarifin yalnızca ilk malzemesiyle, 4–9. bölümde ilk iki malzemesiyle, 10. bölümden sonra tam tarifle (en çok 3) yapılır (`denge.json` → `bolum_egrisi.tek_malzeme_son` 3, `iki_malzeme_son` 9). Sahibinin örnek gösterdiği suşi oyunundaki gibi ilk bölümlerin yemekleri tek malzemesinden tanınır: Türkiye Ayran (yoğurt), Simit (çiğ simit; simit hep tek malzemelidir), Çay (çay), Kumpir (patates); İtalya Spagetti (makarna), Risotto (pirinç), Pizza (hamur), Gelato (krema); Meksika Guakamole (avokado), Elote (mısır), Quesadilla (tortilla), Churros (hamur); Hindistan Naan (hamur), Mango Lassi (mango), Dal (mercimek), Biryani (pirinç). Tek malzemeyle anlamsız olan yemekler (Lahmacun, Lazanya, Taco…) 5. bölümden sonra, iki malzemeyle gelir (hamur + kıyma, makarna + kıyma, tortilla + kıyma). Tarifin ilk malzemesi o yemeği tanıtan malzemedir; test, bir bölümde iki yemeğin aynı kısaltılmış tarife düşmediğini doğrular. Menü penceresi bölümün kısaltılmış tarifini gösterir. Dünya haritasında ülke yine tanıtan yemeğiyle görünür (`ulkeler.json` → `vitrin`).
- *Onay bekleyen varsayılan:* sahibin "son 10. bölümlerde 3 malzeme" isteği "10. bölümden itibaren tam tarif" olarak yorumlandı.
- *Onay bekleyen varsayılan:* Bölümün yemek çeşidi 3'ten başlar, her 4 bölümde bir artar (en fazla 8). Yeni açılan yemek 6 bölüm boyunca her bölümde vardır; gerisi açık yemeklerden rastgele seçilir. Zorluk d = bölüm + ülke sırası × 6; sipariş 7 → 20, karışıklık 0,4 → 3,6, bağ 8'den sonra, üçlü bağ 20'den sonra. Türkiye yaklaşık 50. bölümde zorluk tavanına ulaşır, sonrası yemek çeşitliliğiyle sürer.
- Sahibinin Türk yemekleri listesi (Balık Ekmek, Kumpir, Midye, Gözleme, Mantı, Yaprak Sarma, Fıstıklı Baklava, Lokma, Türk Kahvesi, Şalgam, Çay, Tavuklu Pilav, Alinazik, Karnıyarık, Yuvalama, Keşkek, Tarhana Çorbası, Menemen, Kuymak, Aşure, Tulumba, İrmik Helvası, Kabak Tatlısı, Pişmaniye, Simit) malzemeleriyle eklendi. *Onay bekleyen varsayılan:* Pişmaniye'ye tereyağı eklendi (Lokma ile aynı tarif olmasın diye); eski Baklava "Fıstıklı Baklava" oldu (yufka + fıstık); Alinazik'in kuzu eti döner etinden ayrı bir malzeme. Resimler Gemini ile üretildi: `assets/ham/ek/` (tr_yemekler_1-3, tr_malzemeler_1-2).
- *Onay bekleyen varsayılan:* Her ülkenin ilk 150 bölümünün çözülebilir tohumu kayıtlıdır (`hazir_bolum`); sonrası oyunda aranır (Meksika'da bazen birkaç saniye sürebilir). Çok deneme gereken bölümde karışıklık ve bağ her 20 denemede biraz azalır.
- Akış: Başlangıç → (Oyna: doğrudan bölüm; Harita: şef kitabı açılışı → dünya haritası) → ülke bölüm haritası → Bölüm → (kazanınca ödül) → ülke haritası. Ülkenin açılış bölümü (15.) ilk kez bitince dünya haritası açılır, uçak sıradaki ülkeye uçar, gümüş kapak kalkar ve "<ülke> açıldı!" afişi çıkar. Ekranlar: `scripts/ui/kitap_giris.gd`, `scripts/ui/dunya.gd`, `scripts/ui/harita.gd`.
- *Onay bekleyen varsayılan:* Kitap açılışı (yaklaşık 3,5 sn) başlangıç ekranında Harita düğmesine her basışta gösterilir; dokununca geçilir.
- *Onay bekleyen varsayılan:* Ülke işareti: tabakta ülkenin ilk yemeği (Türkiye lahmacun, İtalya pizza, Meksika taco, Hindistan tavuk köri). Kilitli ülke gümüş servis kapağının altında, biten ülkede altın kenar ve yıldız. Konumlar `data/ulkeler.json` içinde `dunya` (haritada 0–1 arası x, y) ve isteğe bağlı `dunya_isaret` (tabağın yerden kayması, piksel; yakın ülkeler İtalya/Türkiye iki yana açılır).
- *Onay bekleyen varsayılan:* Dünya haritasındaki "Oyna" doğrudan sıradaki bölümü açar; ülkeye dokunmak o ülkenin bölüm haritasını açar.
- Dünya turu görselleri (Gemini): `assets/ham/dunya/` → dunya (yazısız dünya haritası), kitap_kapak, kitap_acik, ucak (yukarıdan, burnu yukarı), kapak_tabak (gümüş servis kapağı), harita_simge (menüdeki harita düğmesi), hediye (altın hediye kutusu).
- Çizimi tamamlanmamış ülke (yemek ya da malzeme resmi eksik) haritada "Yakında" görünür ve oynanamaz. Şef (`usta_<ülke>`), restoran (`arka_plan_<ülke>`) ve harita bölgesi (`harita_<ülke>`) resimleri isteğe bağlıdır; yoksa Türkiye'ninki ya da kodla çizilen bölge kullanılır.
- Kodla çizilen bölgeler: kıyı şeridi, ağaçlar, ülkenin simge yapısı (cami, kolezyum, basamaklı piramit, kubbeli saray) ve bayraklı ülke şeridi.
- Ülke çizimlerinin komut metinleri: `docs/ULKE_GORSEL_REHBERI.md` (`python tools/ulke_rehberi.py` üretir).
- Bölümlerin çözülebilir denemesi `data/bolumler.json` içinde ülke başına liste olarak kayıtlıdır ({ülke: [deneme, ...]}); oyun bölümü anında kurar. Eğri, yemek açılışları ya da tarifler değişince `godot --headless --path . -s tools/bolum_hazirla.gd` çalıştırılır; testler her kayıtlı tohumun çözülebilir olduğunu doğrular.

## Henüz karar verilmeyenler (sonraki aşamalar)

- Yıldızlar ve bahşiş (*varsayılan önerisi:* tezgâhın en yüksek doluluğuna göre 1–3 yıldız)
- Yardımcılar: karıştır, geri al, tezgâha +1 yuva
- Gizli yemekler
- Görsel: usta, müşteriler ve restoranı da Blender'da üretmek; yuvarlak hatlı yazı tipi; duman, buhar, sevinç animasyonları
- Ses, reklam, can sistemi (*varsayılan:* ilk sürümde yok)
