extends SceneTree
## Yapay zekâyla çizdirilen ham resimleri (assets/ham/) keser, arka planını
## temizler ve oyunun kullandığı tek tek resimlere çevirir (assets/cizimler/).
## Başsız çalışır:
##   godot --headless --path . -s tools/cizim_isle.gd
##   godot --headless --path . -s tools/cizim_isle.gd -- --ham=<klasör> --cikti=<klasör>
## Rehber ve komut metinleri: docs/GORSEL_REHBERI.md

## Izgaralı resimler: dosya → [sütun, satır, [hücre kimlikleri (boş = atla)]]
const IZGARALAR := {
	"malzemeler": [4, 4, ["hamur", "kiyma", "domates", "biber", "lavas", "et", "yogurt", "su",
		"peynir", "sogan", "mercimek", "limon", "kadayif", "fistik", "", ""]],
	"yemekler": [4, 3, ["lahmacun", "adana", "doner", "ayran", "pide", "kofte", "corba", "iskender",
		"kunefe", "baklava", "mangal", "doner_ocagi"]],
	"karakterler": [3, 3, ["usta", "musteri_1", "musteri_2", "musteri_3", "musteri_4", "musteri_5",
		"musteri_6", "musteri_7", "musteri_8"]],
}
## Ek ızgaralar (assets/ham/ek/<ad>.png|jpg): sonradan eklenen yemek ve malzemeler.
## Hücre sırası soldan sağa, yukarıdan aşağı; ızgara boyu kendiliğinden bulunur.
const EKLER := {
	"tr_yemekler_1": ["balik_ekmek", "kumpir", "midye_dolma", "gozleme", "manti", "sarma", "lokma", "turk_kahvesi"],
	"tr_yemekler_2": ["salgam_suyu", "cay", "tavuklu_pilav", "alinazik", "karniyarik", "yuvalama", "keskek", "tarhana_corbasi"],
	"tr_yemekler_3": ["menemen", "kuymak", "asure", "tulumba", "irmik_helvasi", "kabak_tatlisi", "pismaniye", "simit"],
	"tr_malzemeler_1": ["uskumru", "kasar", "rus_salatasi", "midye", "yufka", "ispanak", "un", "asma_yapragi",
		"salgam", "mor_havuc", "kuru_cay", "kuzu"],
	"tr_malzemeler_2": ["patlican", "nohut", "bugday", "tarhana", "misir_unu", "kuru_uzum", "irmik", "balkabagi", "susam"],
	"tr_malzemeler_3": ["yogurt", "cig_simit"],   # markasız yoğurt kabı, pişmemiş susamlı simit
}
## Tek parça resimler: dosya → [arka plan temizlensin mi, en uzun kenar]
const TEKLER := {
	"bant": [true, 1400],
	"arka_plan": [false, 1920],
}
const Veri = preload("res://scripts/core/veri.gd")
const SIMGE_BOYU := 512
const TOLERANS := 0.13


func _init() -> void:
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		arg[p[0]] = p[1] if p.size() > 1 else ""
	var ham := str(arg.get("ham", ProjectSettings.globalize_path("res://assets/ham")))
	var cikti := str(arg.get("cikti", ProjectSettings.globalize_path("res://assets/cizimler")))
	DirAccess.make_dir_recursive_absolute(cikti)
	var yazilan := 0
	for ad: String in IZGARALAR:
		var yol := ham.path_join(ad + ".png")
		if not FileAccess.file_exists(yol):
			print("yok, atlandı: ", yol)
			continue
		var img := _yukle(yol)
		_arka_plani_sil(img)
		var tanim: Array = IZGARALAR[ad]
		var sutun: int = tanim[0]
		var satir: int = tanim[1]
		var kimlikler: Array = tanim[2]
		var hucreler := _hucrelere_ayir(img, sutun, satir)
		for i in kimlikler.size():
			var kimlik: String = kimlikler[i]
			if kimlik == "":
				continue
			if not hucreler.has(i):
				print("  boş hücre: ", kimlik)
				continue
			var kare := _kirp_kare(hucreler[i])
			if kare == null:
				print("  boş hücre: ", kimlik)
				continue
			kare.resize(SIMGE_BOYU, SIMGE_BOYU, Image.INTERPOLATE_LANCZOS)
			kare.save_png(cikti.path_join(kimlik + ".png"))
			yazilan += 1
		print(ad, ": kesildi")
	for ad: String in TEKLER:
		var yol := ham.path_join(ad + ".png")
		if not FileAccess.file_exists(yol):
			print("yok, atlandı: ", yol)
			continue
		var img := _yukle(yol)
		var tanim: Array = TEKLER[ad]
		if tanim[0]:
			_arka_plani_sil(img)
			var kullanilan := _dolu_alan(img)
			if kullanilan.size.x > 0:
				img = img.get_region(kullanilan)
		var en_uzun: int = tanim[1]
		var oran := float(en_uzun) / maxi(img.get_width(), img.get_height())
		if oran < 1.0:
			img.resize(int(img.get_width() * oran), int(img.get_height() * oran), Image.INTERPOLATE_LANCZOS)
		img.save_png(cikti.path_join(ad + ".png"))
		yazilan += 1
		print(ad, ": hazır")
	yazilan += _ulkeleri_isle(ham, cikti)
	yazilan += _ekleri_isle(ham.path_join("ek"), cikti)
	yazilan += _dunyayi_isle(ham.path_join("dunya"), cikti)
	print("CIZIM ISLE TAMAM: %d resim → %s" % [yazilan, cikti])
	quit()


func _yukle(yol: String) -> Image:
	var img := Image.load_from_file(yol)
	img.convert(Image.FORMAT_RGBA8)
	return img


## Köşeler saydam değilse, kenarlardan başlayıp köşe rengine benzeyen bitişik
## pikselleri saydam yapar (taşma dolgusu). Kenar piksellerini yumuşatır.
func _arka_plani_sil(img: Image, cizgileri_sil: bool = false) -> void:
	var w := img.get_width()
	var h := img.get_height()
	if cizgileri_sil:
		img.set_data(w, h, false, Image.FORMAT_RGBA8, _izgara_cizgilerini_sil(img.get_data(), w, h))
	var koseler := [img.get_pixel(0, 0), img.get_pixel(w - 1, 0), img.get_pixel(0, h - 1), img.get_pixel(w - 1, h - 1)]
	var saydam := 0
	var ort := Color(0, 0, 0, 0)
	for c: Color in koseler:
		if c.a < 0.1:
			saydam += 1
		ort += c / 4.0
	if saydam >= 3:
		return
	var veri := img.get_data()
	var gorulen := PackedByteArray()
	gorulen.resize(w * h)
	var kuyruk := PackedInt32Array()
	for x in w:
		kuyruk.append(x)
		kuyruk.append((h - 1) * w + x)
	for y in h:
		kuyruk.append(y * w)
		kuyruk.append(y * w + w - 1)
	var bas := 0
	var r0 := ort.r * 255.0
	var g0 := ort.g * 255.0
	var b0 := ort.b * 255.0
	var esik := TOLERANS * 255.0 * 1.732
	while bas < kuyruk.size():
		var i := kuyruk[bas]
		bas += 1
		if gorulen[i]:
			continue
		gorulen[i] = 1
		var o := i * 4
		var dr := veri[o] - r0
		var dg := veri[o + 1] - g0
		var db := veri[o + 2] - b0
		var uzaklik := sqrt(dr * dr + dg * dg + db * db)
		if uzaklik > esik:
			continue
		veri[o + 3] = 0
		var x := i % w
		var y := i / w
		if x > 0:
			kuyruk.append(i - 1)
		if x < w - 1:
			kuyruk.append(i + 1)
		if y > 0:
			kuyruk.append(i - w)
		if y < h - 1:
			kuyruk.append(i + w)
	# Saydam alana komşu açık renkli kenar piksellerini yarı saydam yap (beyaz hale kalmasın).
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			var o := i * 4
			if veri[o + 3] == 0:
				continue
			if veri[o - 1] == 0 or veri[o + 7] == 0 or veri[o - w * 4 + 3] == 0 or veri[o + w * 4 + 3] == 0:
				var dr := veri[o] - r0
				var dg := veri[o + 1] - g0
				var db := veri[o + 2] - b0
				var uzaklik := sqrt(dr * dr + dg * dg + db * db)
				if uzaklik < esik * 2.5:
					veri[o + 3] = int(255.0 * clampf(uzaklik / (esik * 2.5), 0.0, 1.0))
	img.set_data(w, h, false, Image.FORMAT_RGBA8, veri)


## Yapay zekâ çizimleri ızgaraya tam oturmaz; bir çizim komşu hücreye taşabilir.
## Bu yüzden önce birbirine bağlı çizim parçaları bulunur (4x4 piksellik bloklarla),
## her parça merkezinin düştüğü hücreye verilir. Dönen: hücre sırası → yalnızca o
## hücrenin parçalarını içeren kırpılmış resim.
func _hucrelere_ayir(img: Image, sutun: int, satir: int) -> Dictionary:
	const K := 4
	var w := img.get_width()
	var h := img.get_height()
	var mw := (w + K - 1) / K
	var mh := (h + K - 1) / K
	var veri := img.get_data()
	var maske := PackedByteArray()
	maske.resize(mw * mh)
	for y in h:
		var satir_bas := y * w
		var my := (y / K) * mw
		for x in w:
			if veri[(satir_bas + x) * 4 + 3] > 60:
				maske[my + x / K] = 1
	# Bağlı parçalar
	var etiket := PackedInt32Array()
	etiket.resize(mw * mh)
	etiket.fill(-1)
	var parcalar := []  # [x0, y0, x1, y1, sayı]
	for basla in mw * mh:
		if maske[basla] == 0 or etiket[basla] >= 0:
			continue
		var no := parcalar.size()
		var p := [mw, mh, -1, -1, 0]
		var kuyruk := PackedInt32Array([basla])
		etiket[basla] = no
		var b := 0
		while b < kuyruk.size():
			var i := kuyruk[b]
			b += 1
			var x := i % mw
			var y := i / mw
			p[0] = mini(p[0], x)
			p[1] = mini(p[1], y)
			p[2] = maxi(p[2], x)
			p[3] = maxi(p[3], y)
			p[4] += 1
			for k: int in [i - 1 if x > 0 else -1, i + 1 if x < mw - 1 else -1, i - mw if y > 0 else -1, i + mw if y < mh - 1 else -1]:
				if k >= 0 and maske[k] == 1 and etiket[k] < 0:
					etiket[k] = no
					kuyruk.append(k)
		parcalar.append(p)
	# Parçaları hücrelere dağıt (kırıntıları at)
	var hucre_parca := {}
	for no in parcalar.size():
		var p: Array = parcalar[no]
		if p[4] < 12:
			continue
		var cx: float = (p[0] + p[2] + 1) * 0.5 * K
		var cy: float = (p[1] + p[3] + 1) * 0.5 * K
		var hucre := mini(int(cx / (float(w) / sutun)), sutun - 1) + mini(int(cy / (float(h) / satir)), satir - 1) * sutun
		if not hucre_parca.has(hucre):
			hucre_parca[hucre] = []
		hucre_parca[hucre].append(no)
	var sonuc := {}
	for hucre: int in hucre_parca:
		var nolar: Array = hucre_parca[hucre]
		var x0 := mw
		var y0 := mh
		var x1 := -1
		var y1 := -1
		for no: int in nolar:
			var p: Array = parcalar[no]
			x0 = mini(x0, p[0])
			y0 = mini(y0, p[1])
			x1 = maxi(x1, p[2])
			y1 = maxi(y1, p[3])
		x0 = maxi(0, x0 - 1)
		y0 = maxi(0, y0 - 1)
		x1 = mini(mw - 1, x1 + 1)
		y1 = mini(mh - 1, y1 + 1)
		var alan := Rect2i(x0 * K, y0 * K, mini(w, (x1 + 1) * K) - x0 * K, mini(h, (y1 + 1) * K) - y0 * K)
		var parca := img.get_region(alan)
		# Bu hücreye ait olmayan (komşudan taşan) pikselleri sil; kenar yumuşaklığı için 1 blok pay bırak.
		var pv := parca.get_data()
		var pw := alan.size.x
		for yy in alan.size.y:
			for xx in pw:
				var bx := (alan.position.x + xx) / K
				var by := (alan.position.y + yy) / K
				var bizim := false
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var nx: int = bx + dx
						var ny: int = by + dy
						if nx >= 0 and ny >= 0 and nx < mw and ny < mh:
							var e := etiket[ny * mw + nx]
							if e >= 0 and e in nolar:
								bizim = true
				if not bizim:
					pv[(yy * pw + xx) * 4 + 3] = 0
		parca.set_data(pw, alan.size.y, false, Image.FORMAT_RGBA8, pv)
		sonuc[hucre] = parca
	return sonuc


## Opak piksellerin kapladığı dikdörtgen (yarı saydam kırıntılar sayılmaz).
func _dolu_alan(img: Image) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	var veri := img.get_data()
	var x0 := w
	var y0 := h
	var x1 := -1
	var y1 := -1
	for y in h:
		for x in w:
			if veri[(y * w + x) * 4 + 3] > 60:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	if x1 < 0:
		return Rect2i()
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Hücredeki çizimi kırpar ve %8 boşlukla kare bir tuvalin ortasına koyar.
func _kirp_kare(hucre: Image) -> Image:
	var alan := _dolu_alan(hucre)
	if alan.size.x < 8 or alan.size.y < 8:
		return null
	var parca := hucre.get_region(alan)
	var kenar := int(maxi(alan.size.x, alan.size.y) * 1.08)
	var kare := Image.create(kenar, kenar, false, Image.FORMAT_RGBA8)
	kare.fill(Color(0, 0, 0, 0))
	kare.blit_rect(parca, Rect2i(Vector2i.ZERO, alan.size), Vector2i((kenar - alan.size.x) / 2, (kenar - alan.size.y) / 2))
	return kare



# --- Ülke klasörleri: assets/ham/<ülke>/ ----------------------------------------
# malzemeler.png  : o ülkenin YENİ malzemeleri (data/malzemeler.json sırasıyla), ızgara
# yemekler.png    : o ülkenin yemekleri (data/ulkeler.json sırasıyla), ızgara
# usta.png        : ülkenin şefi (tek)        → usta_<ülke>.png
# arka_plan.png   : restoran iç mekânı (tek)  → arka_plan_<ülke>.png
# harita.png      : haritadaki ülke bölgesi   → harita_<ülke>.png
# Izgara boyu izgara_boyu() ile hesaplanır; docs/ULKE_GORSEL_REHBERI.md aynı kuralla yazılır.

## n parça için [sütun, satır].
static func izgara_boyu(n: int) -> Vector2i:
	if n <= 4:
		return Vector2i(n, 1)
	if n <= 6:
		return Vector2i(3, 2)
	if n <= 8:
		return Vector2i(4, 2)
	if n <= 9:
		return Vector2i(3, 3)
	return Vector2i(4, ceili(n / 4.0))


## Ham "yemekler" ızgarasındaki hücre sırası. Oyundaki açılış sırası (ulkeler.json →
## yemekler) sonradan değişti; ham resimler çizildikleri sırayla kalır.
const HAM_YEMEK_SIRASI := {
	"italya": ["pizza", "spagetti", "lazanya", "risotto", "bruschetta", "tiramisu", "gelato", "carbonara"],
	"meksika": ["taco", "burrito", "quesadilla", "guakamole", "enchilada", "elote", "churros", "nachos"],
	"hindistan": ["tavuk_kori", "naan", "samosa", "biryani", "mango_lassi", "dal", "tandir_tavuk", "gulab_camun"],
}


func _ulkeleri_isle(ham: String, cikti: String) -> int:
	var veri := Veri.yukle()
	var yazilan := 0
	for u: Dictionary in veri.ulkeler:
		var klasor := ham.path_join(str(u.id))
		if not DirAccess.dir_exists_absolute(klasor):
			continue
		var yeni_malzeme := []
		for m: Dictionary in veri.malzemeler:
			if m.get("ulke", "") == u.id and u.id != "turkiye":
				yeni_malzeme.append(str(m.id))
		var izgaralar := {"malzemeler": yeni_malzeme, "yemekler": (HAM_YEMEK_SIRASI.get(str(u.id), u.yemekler) as Array).duplicate()}
		for ad: String in izgaralar:
			var yol := _bul(klasor, ad)
			var kimlikler: Array = izgaralar[ad]
			if kimlikler.is_empty() or yol == "":
				continue
			var img := _yukle(yol)
			_arka_plani_sil(img, true)
			var boy := _izgara_sec(img, kimlikler.size())
			if boy != izgara_boyu(kimlikler.size()):
				print("  ızgara %dx%d bulundu (beklenen %s); fazla hücreler atlanır" % [boy.x, boy.y, izgara_boyu(kimlikler.size())])
			var hucreler := _hucrelere_ayir(img, boy.x, boy.y)
			for i in kimlikler.size():
				if not hucreler.has(i):
					print("  boş hücre: ", kimlikler[i])
					continue
				var kare := _kirp_kare(hucreler[i])
				if kare == null:
					continue
				kare.resize(SIMGE_BOYU, SIMGE_BOYU, Image.INTERPOLATE_LANCZOS)
				kare.save_png(cikti.path_join(str(kimlikler[i]) + ".png"))
				yazilan += 1
			print(u.id, "/", ad, ": kesildi")
		for tek: Array in [["usta", true, 512], ["arka_plan", false, 1920], ["harita", false, 2400]]:
			var yol := _bul(klasor, str(tek[0]))
			if yol == "":
				continue
			var img := _yukle(yol)
			if tek[1]:
				_arka_plani_sil(img)
				if _opak_oran(img) > 0.45:
					print("  %s: düz zemin yok, boyalı zemin siliniyor (sonucu kontrol et)" % tek[0])
					_boyali_zemini_sil(img)
				var kare := _kirp_kare(img)
				if kare:
					img = kare
					img.resize(SIMGE_BOYU, SIMGE_BOYU, Image.INTERPOLATE_LANCZOS)
			else:
				if tek[0] == "harita":
					_arka_plani_sil(img)  # beyaz zemin saydam olur, altından haritanın denizi görünür
				var oran := float(tek[2]) / maxi(img.get_width(), img.get_height())
				if oran < 1.0:
					img.resize(int(img.get_width() * oran), int(img.get_height() * oran), Image.INTERPOLATE_LANCZOS)
			img.save_png(cikti.path_join("%s_%s.png" % [tek[0], u.id]))
			yazilan += 1
			print(u.id, "/", tek[0], ": hazır")
	return yazilan


func _ekleri_isle(klasor: String, cikti: String) -> int:
	var yazilan := 0
	if not DirAccess.dir_exists_absolute(klasor):
		return 0
	for ad: String in EKLER:
		var yol := _bul(klasor, ad)
		if yol == "":
			continue
		var kimlikler: Array = EKLER[ad]
		var img := _yukle(yol)
		_arka_plani_sil(img, true)
		var boy := _izgara_sec(img, kimlikler.size())
		if boy != izgara_boyu(kimlikler.size()):
			print("  ızgara %dx%d bulundu (beklenen %s); fazla hücreler atlanır" % [boy.x, boy.y, izgara_boyu(kimlikler.size())])
		var hucreler := _hucrelere_ayir(img, boy.x, boy.y)
		for i in kimlikler.size():
			if not hucreler.has(i):
				print("  boş hücre: ", kimlikler[i])
				continue
			var kare := _kirp_kare(hucreler[i])
			if kare == null:
				continue
			kare.resize(SIMGE_BOYU, SIMGE_BOYU, Image.INTERPOLATE_LANCZOS)
			kare.save_png(cikti.path_join(str(kimlikler[i]) + ".png"))
			yazilan += 1
		print("ek/", ad, ": kesildi")
	return yazilan


## Klasördeki resim yolu (.png, .jpg ya da .jpeg); yoksa "".
func _bul(klasor: String, ad: String) -> String:
	for uzanti in ["png", "jpg", "jpeg", "webp"]:
		var yol := klasor.path_join(ad + "." + uzanti)
		if FileAccess.file_exists(yol):
			return yol
	return ""


## Yapay zekâ bazen istenenden fazla hücre çizer (ör. 4x2 yerine 4x3). Büyük çizim
## parçalarının merkezlerine bakıp her hücreye tam bir çizim düşen ızgarayı seçer.
## Eşitlikte beklenen ızgara kazanır. Dönen ızgaranın ilk n hücresi kullanılır.
func _izgara_sec(img: Image, n: int) -> Vector2i:
	var beklenen := izgara_boyu(n)
	var merkezler := _buyuk_parca_merkezleri(img)
	if merkezler.size() <= n:
		return beklenen
	var en_iyi := beklenen
	var en_puan := _izgara_puani(merkezler, beklenen, img.get_size())
	for s in range(2, 6):
		for r in range(1, 5):
			if s * r < n:
				continue
			var puan := _izgara_puani(merkezler, Vector2i(s, r), img.get_size())
			if puan > en_puan:
				en_puan = puan
				en_iyi = Vector2i(s, r)
	return en_iyi


## Tam bir büyük parça düşen hücre sayısı; boş kalan ya da kalabalık hücre ceza.
func _izgara_puani(merkezler: Array, boy: Vector2i, olcu: Vector2i) -> int:
	var sayac := {}
	for m: Vector2 in merkezler:
		var h := mini(int(m.x / (float(olcu.x) / boy.x)), boy.x - 1) + mini(int(m.y / (float(olcu.y) / boy.y)), boy.y - 1) * boy.x
		sayac[h] = sayac.get(h, 0) + 1
	var puan := 0
	for h: int in sayac:
		puan += 1 if sayac[h] == 1 else -sayac[h]
	return puan - (boy.x * boy.y - sayac.size())


## Saydam olmayan büyük parçaların (en büyüğün %15'inden büyük) merkezleri.
func _buyuk_parca_merkezleri(img: Image) -> Array:
	const K := 8
	var w := img.get_width()
	var h := img.get_height()
	var mw := (w + K - 1) / K
	var mh := (h + K - 1) / K
	var veri := img.get_data()
	var maske := PackedByteArray()
	maske.resize(mw * mh)
	for y in h:
		for x in w:
			if veri[(y * w + x) * 4 + 3] > 60:
				maske[(y / K) * mw + x / K] = 1
	var gorulen := PackedByteArray()
	gorulen.resize(mw * mh)
	var parcalar := []
	for basla in mw * mh:
		if maske[basla] == 0 or gorulen[basla]:
			continue
		gorulen[basla] = 1
		var kuyruk := PackedInt32Array([basla])
		var b := 0
		var x0 := mw
		var y0 := mh
		var x1 := -1
		var y1 := -1
		while b < kuyruk.size():
			var i := kuyruk[b]
			b += 1
			var x := i % mw
			var y := i / mw
			x0 = mini(x0, x)
			y0 = mini(y0, y)
			x1 = maxi(x1, x)
			y1 = maxi(y1, y)
			for k: int in [i - 1 if x > 0 else -1, i + 1 if x < mw - 1 else -1, i - mw if y > 0 else -1, i + mw if y < mh - 1 else -1]:
				if k >= 0 and maske[k] == 1 and not gorulen[k]:
					gorulen[k] = 1
					kuyruk.append(k)
		parcalar.append([kuyruk.size(), Vector2((x0 + x1 + 1) * 0.5 * K, (y0 + y1 + 1) * 0.5 * K)])
	var en_buyuk := 0
	for p: Array in parcalar:
		en_buyuk = maxi(en_buyuk, p[0])
	var sonuc := []
	for p: Array in parcalar:
		if p[0] >= en_buyuk * 0.15:
			sonuc.append(p[1])
	return sonuc


## Bazı çizimlerde hücreler arasında açık gri ızgara çizgileri olur; çizgiler bütün
## çizimleri birbirine bağlar. Neredeyse tamamı açık renkli olan satır ve sütunlardaki
## açık pikseller beyaza boyanır (resmin kenarındaki çerçeve de).
func _izgara_cizgilerini_sil(veri: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var zr := 255
	var zg := 255
	var zb := 255
	var acik := func(o: int) -> bool:
		var a := mini(veri[o], mini(veri[o + 1], veri[o + 2]))
		var b := maxi(veri[o], maxi(veri[o + 1], veri[o + 2]))
		return a > 165 and b - a < 30
	# Çizgi pikseli: beyazdan belirgin koyu, renksiz gri. Beyaz tabak kenarları sayılmaz.
	var gri := func(o: int) -> bool:
		var a := mini(veri[o], mini(veri[o + 1], veri[o + 2]))
		var b := maxi(veri[o], maxi(veri[o + 1], veri[o + 2]))
		return a > 150 and b < 238 and b - a < 20
	var satirlar := []
	for y in h:
		var say := 0
		for x in w:
			if gri.call((y * w + x) * 4):
				say += 1
		if say > w * 0.6:
			satirlar.append(y)
	var sutunlar := []
	for x in w:
		var say := 0
		for y in h:
			if gri.call((y * w + x) * 4):
				say += 1
		if say > h * 0.6:
			sutunlar.append(x)
	for y: int in satirlar:
		for x in w:
			var o := (y * w + x) * 4
			if acik.call(o):
				veri[o] = zr
				veri[o + 1] = zg
				veri[o + 2] = zb
	for x: int in sutunlar:
		for y in h:
			var o := (y * w + x) * 4
			if acik.call(o):
				veri[o] = zr
				veri[o + 1] = zg
				veri[o + 2] = zb
	return veri


func _opak_oran(img: Image) -> float:
	var veri := img.get_data()
	var say := 0
	for i in range(3, veri.size(), 4):
		if veri[i] > 60:
			say += 1
	return float(say) / (veri.size() / 4)


## Karakterin arkası düz renk değilse (boyalı oda vb.): kenarlardan başlayıp renk
## geçişlerini adım adım takip ederek zemini siler; koyu dış çizgide durur. Sonra
## yalnızca ortadaki en büyük parça (karakter) kalır.
func _boyali_zemini_sil(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var veri := img.get_data()
	var gorulen := PackedByteArray()
	gorulen.resize(w * h)
	var kuyruk := PackedInt32Array()
	for x in w:
		kuyruk.append(x)
		kuyruk.append((h - 1) * w + x)
	for y in h:
		kuyruk.append(y * w)
		kuyruk.append(y * w + w - 1)
	for i in kuyruk:
		gorulen[i] = 1
	const ADIM := 20.0
	var b := 0
	while b < kuyruk.size():
		var i := kuyruk[b]
		b += 1
		var o := i * 4
		veri[o + 3] = 0
		var x := i % w
		var y := i / w
		for k: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w if y > 0 else -1, i + w if y < h - 1 else -1]:
			if k < 0 or gorulen[k]:
				continue
			var q := k * 4
			var parlak := (veri[q] + veri[q + 1] + veri[q + 2]) / 3.0
			if parlak < 70.0:
				continue  # dış çizgi
			var dr := veri[q] - veri[o]
			var dg := veri[q + 1] - veri[o + 1]
			var db := veri[q + 2] - veri[o + 2]
			if sqrt(dr * dr + dg * dg + db * db) < ADIM:
				gorulen[k] = 1
				kuyruk.append(k)
	img.set_data(w, h, false, Image.FORMAT_RGBA8, veri)
	_ortadaki_parcayi_birak(img)


## Ortadaki en büyük opak parçayı bırakır, diğerlerini siler.
func _ortadaki_parcayi_birak(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var veri := img.get_data()
	var etiket := PackedInt32Array()
	etiket.resize(w * h)
	etiket.fill(-1)
	var boylar := []
	var orta_puan := []
	for basla in w * h:
		if veri[basla * 4 + 3] <= 60 or etiket[basla] >= 0:
			continue
		var no := boylar.size()
		etiket[basla] = no
		var kuyruk := PackedInt32Array([basla])
		var b := 0
		var orta := 0
		while b < kuyruk.size():
			var i := kuyruk[b]
			b += 1
			var x := i % w
			var y := i / w
			if absi(x - w / 2) < w / 6 and absi(y - h / 2) < h / 4:
				orta += 1
			for k: int in [i - 1 if x > 0 else -1, i + 1 if x < w - 1 else -1, i - w if y > 0 else -1, i + w if y < h - 1 else -1]:
				if k >= 0 and etiket[k] < 0 and veri[k * 4 + 3] > 60:
					etiket[k] = no
					kuyruk.append(k)
		boylar.append(kuyruk.size())
		orta_puan.append(orta)
	var sec := -1
	for no in boylar.size():
		if sec < 0 or orta_puan[no] > orta_puan[sec]:
			sec = no
	if sec < 0:
		return
	for i in w * h:
		if etiket[i] != sec:
			veri[i * 4 + 3] = 0
	img.set_data(w, h, false, Image.FORMAT_RGBA8, veri)


# --- Dünya turu: assets/ham/dunya/ ------------------------------------------------
## dosya → [arka plan silinsin mi, en uzun kenar]
const DUNYA := {
	"dunya": [false, 2400],        # dünya haritası (geniş)
	"kitap_kapak": [true, 1100],   # kapalı şef kitabı, önden
	"kitap_acik": [true, 1600],    # açık kitap, yukarıdan
	"ucak": [true, 400],           # uçak, yukarıdan, burnu yukarı
	"kapak_tabak": [true, 400],    # gümüş servis kapağı (kilitli ülke)
	"harita_simge": [true, 400],   # menüdeki harita düğmesi
	"hediye": [true, 300],         # ülke ilerleme hediyesi
	"menu_simge": [true, 300],     # bölüm menüsü simgesi
}


func _dunyayi_isle(klasor: String, cikti: String) -> int:
	var yazilan := 0
	for ad: String in DUNYA:
		var yol := _bul(klasor, ad)
		if yol == "":
			continue
		var img := _yukle(yol)
		var tanim: Array = DUNYA[ad]
		if tanim[0]:
			_arka_plani_sil(img)
			var alan := _dolu_alan(img)
			if alan.size.x > 0:
				img = img.get_region(alan)
		var oran := float(tanim[1]) / maxi(img.get_width(), img.get_height())
		if oran < 1.0:
			img.resize(int(img.get_width() * oran), int(img.get_height() * oran), Image.INTERPOLATE_LANCZOS)
		img.save_png(cikti.path_join(ad + ".png"))
		yazilan += 1
		print("dunya/", ad, ": hazır")
	return yazilan
