# Kebap Bandı

Mobil (önce Android) bant sıralama bulmacası; Türk yemekleri teması. Dikey ekran, sabit kamera.

## Kurallar

- Oyun tasarımı [PLAN.md](PLAN.md) dosyasındadır. "Kesinleşen kararlar" bölümünü sahibinin onayı olmadan değiştirme.
- Açık konularda seçilen varsayılanlar [docs/GDD.md](docs/GDD.md) içinde "onay bekleyen varsayılan" olarak durur.
- Sayısal değerleri (bant hızı, kapasite, sipariş adetleri, bölümler) koda gömme; `data/` içinde tut.
- Oyun kuralları yalnızca `scripts/core/` içinde olur; `scripts/ui/` ve `scripts/world/` çekirdeği çağırır.
- Başka bir oyunun görselini, karakterini, adını ya da bölüm verisini kullanma; tüm varlıklar bizim üretimimizdir.
- Her özellikten sonra testleri çalıştır, sonra küçük ve anlamlı bir commit at.
- Her bölümün kazanılabilir olduğu başsız testte bir çözücüyle doğrulanır.

## Teknoloji

- Godot 4.7.2 (standart, GDScript). Görüntüleyici: Mobile. Dikey, 1080x1920 temel çözünürlük.
- Git Bash'te: `G=/d/Araclar/Godot/Godot_v4.7.2-stable_win64_console.exe`
- Testler: `$G --headless --path . -s tests/calistir.gd` (çıkış kodu 0 = başarılı).
- İçe aktarım: `$G --headless --path . --import`
- Duman testi (pencereli, kayda dokunmaz): `$G --path . -- --kayitsiz --ulke=1 --bolum=13 --oto --hiz=12 --duman=3` → çıktıda `DUMAN TAMAM` olmalı, `SCRIPT ERROR` olmamalı.
- Ekran görüntüsü: `$G --path . --resolution 540x1170 -- --kayitsiz --ulke=0 --bolum=8 --oto --ekran=<dosya.png> --bekle=7`. Diğer argümanlar `scripts/ana.gd` başında.
- Denge raporu: `$G --headless --path . -s tools/denge_raporu.gd`. Uygulama simgesi: `$G --path . -s tools/simge_uret.gd`.
- Telefona kur: `tools\telefona_kur.cmd` (APK üretir, kurar, açar).
- Linkle paylaşım: GitHub Releases. `git tag vX.Y.Z && git push origin vX.Y.Z`, sonra github.com/aysebeyza/kebap-bandi/releases/new?tag=vX.Y.Z sayfasını doldur; APK'yı (105 MB, tarayıcı aracı 10 MB sınırlı) sahibi sürükler, dosya adı **KebapBandi.apk** olmalı. Sabit link: https://github.com/aysebeyza/kebap-bandi/releases/latest/download/KebapBandi.apk (her zaman en yeni sürüm). Yeni sürümde `export_presets.cfg` → `version/code` artır.
- Betikler `class_name` yerine `preload` kullanır.
- Blender 5.3: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` — modeller ve yemek simgeleri `tools/blender/` betikleriyle üretilir.
- Simgeler: `blender --background --python tools/blender/simgeler.py [-- kimlik ...]` → `assets/simgeler/<kimlik>.png` (512x512, saydam). Yeni malzeme/yemek eklerken betikteki `SIMGELER` sözlüğüne bir model işlevi ekle; simge yoksa oyun `scripts/ui/cizim.gd` içindeki kod çizimine düşer. Tümünü görmek için: `$G --path . -s tools/simge_sayfasi.gd` → `docs/simgeler.png`.
- El çizimleri (yapay zekâ): sahibi `docs/GORSEL_REHBERI.md` ile 5 ham resim üretip `assets/ham/` içine koyar (Godot bu klasörü içe aktarmaz). `$G --headless --path . -s tools/cizim_isle.gd` keser, beyaz zemini siler, `assets/cizimler/` altına yazar. Oyun önce `assets/cizimler`, sonra `assets/simgeler`, en son kod çizimini kullanır (`Cizim.doku`). Izgara sırası `tools/cizim_isle.gd` içindeki `IZGARALAR` ile rehberdeki sırayla aynı olmalı.
- Bölümler ülke başına sınırsızdır; parametreler `data/denge.json` → `bolum_egrisi` ve `ulkeler.json` → `yemek_bolumu`/`acilis_bolumu` ile hesaplanır (`Uretici.parametre`). İlk bölümlerde tarifler kısalır (`malzeme_siniri`); bölüm kurarken tarifleri `Uretici.tarifler(veri, param)` ile al, `Veri.tarifler` ile değil. Bölüm kimliği tek tamsayı: `Harita.kimlik(ülke sırası, bölüm)`. Eğri, yemek açılışları ya da tarifler değişince: `$G --headless --path . -s tools/bolum_hazirla.gd` (her ülkenin ilk 150 bölümünün çözülebilir denemesini `data/bolumler.json` içine yazar, ~10 dk). Yeni ülke eklerken ülke çizim rehberini yenile: `python tools/ulke_rehberi.py`.
- Ülke çizimleri `assets/ham/<ülke>/` (malzemeler, yemekler, usta, arka_plan, harita) → `tools/cizim_isle.gd` → `assets/cizimler/`. Ham resim .png ya da .jpg olabilir. Araç fazla çizilmiş ızgarayı (ör. 4x2 yerine 4x3) kendisi bulur ve fazla hücreleri atlar, gri ızgara çizgilerini siler; şefin arkası düz renk değilse boyalı zemini renk geçişini izleyerek siler. Kesimden sonra sonucu gözle kontrol et.
- Ekran görüntüsü argümanları: `--kitap` (kitap açılışı; `--bekle` ile an seç), `--dunya[=<kaynak ülke>]` (sayı verilirse sıradakine uçuş), `--harita[=<ülke>]` (ülke bölüm haritası), `--ilerleme=<n>` ya da `--ilerleme=turkiye:23,italya:4` (ilerlemeyi ayarla, `--kayitsiz` ile). Menüde ülke seçmek için `--menu --ulke=<sıra>`.
- Dünya turu resimleri `assets/ham/dunya/` (dunya, kitap_kapak, kitap_acik, ucak, kapak_tabak, harita_simge, hediye) → `tools/cizim_isle.gd` (`DUNYA`). Ülkenin dünya haritasındaki yeri `data/ulkeler.json` → `dunya` [x, y] (0–1); yeni dünya resmi gelirse konumları yeniden işaretle.
- Sonradan eklenen yemek/malzeme ızgaraları `assets/ham/ek/<ad>.jpg` → `tools/cizim_isle.gd` (`EKLER`: ad → hücre sırasıyla kimlikler; sonraki ek aynı kimliği yazarsa eskisinin yerine geçer). Ülke yemek ızgaralarının hücre sırası `HAM_YEMEK_SIRASI` içindedir, `ulkeler.json` açılış sırası değil. Tek ülkenin bölüm önbelleği: `bolum_hazirla.gd -- 150 turkiye`. Bölüm menüsü penceresini görmek için `--pencere` (oyunda ya da `--harita` ile).
- Sesler yalnızca seçilerek de üretilir: `python tools/ses_uret.py sayfa ucak kapak` (hepsini yeniden üretmek müziği değiştirir).
- Sesler: `python tools/ses_uret.py` → `assets/sesler/*.wav`; çalan `scripts/ses.gd` (`Ses.cal(ad)`).
- Yeni PNG içe aktarıldıktan sonra `.import` dosyasında `mipmaps/generate=true` yap ve yeniden içe aktar; yoksa küçültülen simgeler tırtıklı görünür.
- Android: `$G --headless --path . --export-debug "Android" build/kebap-bandi.apk` (JDK 17: `D:\Araclar\jdk-17.0.21+9`, SDK: `%LOCALAPPDATA%\Android\Sdk`). Deneme telefonu Redmi Note 9; `adb install --no-incremental -r`.
- Yeni veri dosyası türü eklersen `export_presets.cfg` içindeki `include_filter`'a ekle.
- Ayrıntılı tuzak listesi: `E:\projeler\kariyer-yasam-sim\docs\YENI_OYUN_REHBERI.md`
