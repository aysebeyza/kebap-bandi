# Kebap Bandı — Mobil Yayın Planı

Oyun zaten Godot ile yazılmış gerçek bir Android uygulamasıdır (HTML değil) ve APK üretir.
Bu plan, oyunu telefonda düzgün çalışır hâle getirip Google Play'e çıkarmanın aşamalarıdır.

Simgeler: 🤖 = Claude yapar, 👤 = sahibi yapar.

## Aşama 1 — Mobil cila (telefon gerekmez) 🤖
- Android "geri" tuşu: oyunda mola penceresini açar, menüde çıkışı sorar.
- Uygulama arka plana alınınca oyun durur ve kaydedilir; geri gelince mola penceresiyle döner.
- Titreşim: dokunma, servis, tezgâh doldu (ayarlardan kapatılabilir).
- Açılış ekranı (splash): Godot logosu yerine oyunun kendi görseli.
- APK boyutu (şu an ~72 MB): yalnızca arm64 mimarisi, ham resimler APK'ye girmesin, doku sıkıştırma. Hedef 30 MB altı.
- Uygulama sürüm numarası ve adı (Kebap Bandı 1.0.0).

## Aşama 2 — Gerçek telefonda deneme 👤 + 🤖
1. 👤 Telefonu bilgisayara bağla, `tools\telefona_kur.cmd` çalıştır, oyna.
2. 🤖 Telefondan ekran görüntüsü ve hata günlüğü alınır (adb); dokunma alanları, yazı boyutları, çentik payı, hız, ısınma/pil düzeltilir.
3. Birkaç tur tekrarlanır.

## Aşama 3 — Gerçek reklam (AdMob) 👤 + 🤖
1. 👤 admob.google.com'da hesap aç, uygulamayı ekle, "ödüllü reklam" birimi oluştur, kimlikleri ver.
2. 🤖 Godot AdMob eklentisini kur; Gradle ile derlemeye geç (Android derleme şablonu).
3. 🤖 `scripts/reklam.gd` içindeki deneme reklamını gerçeğiyle değiştir. Geliştirirken Google'ın test reklam kimlikleri kullanılır.
4. 🤖 Avrupa için izin (GDPR/UMP) penceresi.

## Aşama 4 — Google Play hazırlığı 👤 + 🤖
1. 👤 play.google.com/console'da geliştirici hesabı aç (tek seferlik 25 $, kimlik doğrulama birkaç gün sürebilir).
2. 🤖 Yayın imza anahtarı (keystore) üretilir. 👤 Yedeğini güvenli bir yere koyar: kaybolursa güncelleme yayınlanamaz.
3. 🤖 Play'in istediği .aab dosyası üretilir (Gradle derlemesi).
4. 🤖 Gizlilik politikası sayfası (reklam olduğu için zorunlu), GitHub Pages'te.
5. 🤖 Mağaza metinleri (Türkçe + İngilizce), 512x512 simge, 1024x500 tanıtım görseli, ekran görüntüleri.
6. 👤 Konsolda formlar: içerik derecelendirmesi, veri güvenliği (reklam kimliği), hedef kitle (13+ önerilir; çocuk hedeflemek ek kurallar getirir).

## Aşama 5 — Kapalı test ve yayın 👤
- Yeni kişisel geliştirici hesaplarında Google, üretim yayınından önce en az 12 test kullanıcısıyla 14 gün kapalı test ister.
- 👤 12 kişiyi (arkadaş, aile) e-postalarıyla teste ekle; 🤖 test sırasında gelen sorunlar düzeltilir.
- 14 gün sonunda üretim yayını için başvuru.

## Sonra (isteğe bağlı)
- Uygulama içi satın alma: altın paketleri, "reklamları kaldır" (Google Play Billing eklentisi).
- Yıldızlar, bölüm haritası, günlük ödül (oyuncuyu geri getirir).
- iOS: Mac ve Apple geliştirici hesabı (yıllık 99 $) gerektirir; şimdilik plan dışı.
