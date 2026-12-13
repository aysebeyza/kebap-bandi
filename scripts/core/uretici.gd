extends RefCounted
## Bölüm üretici. Ülke içi bölüm numarasından parametreleri hesaplar (data/denge.json →
## bolum_egrisi, ülkenin yemek açılış sırası), sonra siparişleri ve malzeme sütunlarını üretir.
## Aynı tohum her zaman aynı bölümü verir. Üretilen bölüm otomatik oyuncuyla denenir;
## kazanılamazsa bir sonraki tohum denenir.

const Veri = preload("res://scripts/core/veri.gd")
const Bolum = preload("res://scripts/core/bolum.gd")
const OtoOyuncu = preload("res://scripts/core/oto_oyuncu.gd")
const Harita = preload("res://scripts/core/harita.gd")

const EN_FAZLA_DENEME := 200
const GEVSEME := 20


## Bölüm kimliğinden (Harita.kimlik) üretim parametreleri. Önceden bulunmuş çözülebilir
## deneme data/bolumler.json içindeyse "deneme" olarak eklenir.
static func parametre(veri: Dictionary, k: int) -> Dictionary:
	var sira := Harita.kimlik_ulke(k)
	var no := maxi(1, Harita.kimlik_no(k))
	var e: Dictionary = veri.denge.bolum_egrisi
	var u: Dictionary = veri.ulkeler[sira]
	var d := maxi(1, no + sira * int(e.ulke_kaymasi))
	# yemekler: bu bölüme kadar açılanlar. Yeni açılan yemek birkaç bölüm hep vardır
	# (yeni_yemek_suresi); gerisi açık yemeklerden rastgele.
	var acik := Harita.acik_yemekler(veri, sira, no)
	var cesit := clampi(int(e.yemek_ilk) + (no - 1) / int(e.yemek_artis_bolum), 1, mini(acik.size(), int(e.yemek_en_fazla)))
	var tohum := 1000 + sira * 50021 + no * 37
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum + 5
	var secilen: Array = []
	var kalan := acik.duplicate()
	var en_yeni: String = acik.back()
	if no - Harita.yemek_bolumu(veri, sira, en_yeni) < int(e.yeni_yemek_suresi):
		secilen.append(en_yeni)
		kalan.erase(en_yeni)
	_karistir(kalan, rng)
	secilen.append_array(kalan.slice(0, cesit - secilen.size()))
	var p := {
		"ulke": str(u.id), "no": no, "tohum": tohum,
		"yemekler": secilen, "yemek_cesidi": cesit,
		"siparis_sayisi": clampi(roundi(float(e.siparis_ilk) + float(e.siparis_artis) * (d - 1)), int(e.siparis_ilk), int(e.siparis_en_fazla)),
		"adet_min": 1,
		"adet_max": 4 if d >= int(e.adet4_bolum) else (3 if d >= int(e.adet3_bolum) else 2),
		"karisiklik": snappedf(minf(float(e.karisiklik_ilk) + float(e.karisiklik_artis) * (d - 1), float(e.karisiklik_en_fazla)), 0.1),
		"bag_sayisi": clampi(floori((d - int(e.bag_bas)) * float(e.bag_artis)) + 1, 0, int(e.bag_en_fazla)) if d >= int(e.bag_bas) else 0,
		"uclu_oran": float(e.uclu_oran) if d >= int(e.uclu_bas) else 0.0,
		"tezgah": int(e.tezgah),
		"malzeme_siniri": malzeme_siniri(veri, no),
	}
	var onbellek: Array = (veri.bolumler as Dictionary).get(str(u.id), [])
	if no <= onbellek.size():
		p["deneme"] = int(onbellek[no - 1])
	return p


## Ülke içi bölümde bir yemeğin en fazla kaç malzemesi istenir (0 = tarifin tamamı).
## data/denge.json → bolum_egrisi.tek_malzeme_son / iki_malzeme_son. Her ülkede aynı.
static func malzeme_siniri(veri: Dictionary, no: int) -> int:
	var e: Dictionary = veri.denge.bolum_egrisi
	if no <= int(e.tek_malzeme_son):
		return 1
	if no <= int(e.iki_malzeme_son):
		return 2
	return 0


## Bölümün tarifleri (malzeme sınırı uygulanmış).
static func tarifler(veri: Dictionary, param: Dictionary) -> Dictionary:
	return Veri.tarifler(veri, int(param.get("malzeme_siniri", 0)))


## Bölümü döner. Veride önceden bulunmuş çözülebilir deneme ("deneme") varsa onu doğrudan
## kurar (telefonda bölüm anında açılsın); yoksa arar. Bulunamazsa boş sözlük.
## Kayıtlı denemeleri tools/bolum_hazirla.gd yazar; testler hepsinin çözülebilir olduğunu doğrular.
static func uret(param: Dictionary, veri: Dictionary) -> Dictionary:
	if param.has("deneme"):
		var sev := taslak(gevset(param, int(param.deneme)), int(param.tohum) + int(param.deneme) * 7919, veri)
		sev["deneme"] = int(param.deneme)
		return sev
	return ara(param, veri)


## Otomatik oyuncunun kazanabildiği ilk denemeyi arar.
static func ara(param: Dictionary, veri: Dictionary) -> Dictionary:
	var tarif := tarifler(veri, param)
	for deneme in EN_FAZLA_DENEME:
		var sev := taslak(gevset(param, deneme), int(param.tohum) + deneme * 7919, veri)
		if OtoOyuncu.oyna(Bolum.new(sev, veri.denge, tarif)):
			sev["deneme"] = deneme
			return sev
	return {}


## Çok deneme gerekirse bölüm biraz yumuşar: her GEVSEME denemede karışıklık ve bağ azalır.
## Aynı deneme numarası hep aynı sonucu verir (kayıtlı denemeler bozulmaz).
static func gevset(param: Dictionary, deneme: int) -> Dictionary:
	var adim := deneme / GEVSEME
	if adim == 0:
		return param
	var p := param.duplicate()
	p.karisiklik = maxf(0.3, float(p.karisiklik) - 0.3 * adim)
	p.bag_sayisi = maxi(0, int(p.get("bag_sayisi", 0)) - adim)
	return p


## Doğrulanmamış bölüm taslağı.
static func taslak(param: Dictionary, tohum: int, veri: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var tarif := tarifler(veri, param)
	# Bölümün yemekleri (parametre() menüden seçer); yoksa ülkenin ilk "yemek_cesidi" yemeği.
	var turler: Array
	if param.has("yemekler"):
		turler = (param.yemekler as Array).duplicate()
	else:
		var ulke := Harita.ulke_bul(veri, str(param.get("ulke", veri.ulkeler[0].id)))
		turler = (ulke.yemekler as Array).slice(0, int(param.yemek_cesidi))

	# Her çeşit sırayla gelsin: karıştırılmış torbadan çek, bitince yeniden doldur.
	var siparisler := []
	var torba := []
	var onceki := ""
	for i in int(param.siparis_sayisi):
		if torba.is_empty():
			torba = turler.duplicate()
			_karistir(torba, rng)
			if torba.back() == onceki and torba.size() > 1:
				torba.reverse()
		var y: String = torba.pop_back()
		onceki = y
		siparisler.append({"yemek": y, "adet": rng.randi_range(int(param.adet_min), int(param.adet_max))})

	# Her malzemeye "ne zaman lazım" puanı ver; karışıklık bu sırayı bozar.
	var parcalar := []
	for i in siparisler.size():
		for j in int(siparisler[i].adet):
			for m in tarif[siparisler[i].yemek]:
				parcalar.append({"m": m, "t": i + rng.randf() * float(param.karisiklik)})
	parcalar.sort_custom(func(a, b): return a.t < b.t)

	# En geç lazım olan en alta: sondan başlayıp sütunlara dağıt.
	var sutun_sayisi := int(veri.denge.sutun_sayisi)
	var sutunlar := []
	for i in sutun_sayisi:
		sutunlar.append([])
	for k in range(parcalar.size() - 1, -1, -1):
		var en_kisa := 1 << 30
		for s: Array in sutunlar:
			en_kisa = mini(en_kisa, s.size())
		var adaylar := []
		for i in sutun_sayisi:
			if sutunlar[i].size() <= en_kisa + 1:
				adaylar.append(i)
		sutunlar[adaylar[rng.randi() % adaylar.size()]].append(parcalar[k].m)

	# Bağlı malzemeler: yan yana sütunlarda, aynı sıradaki 2 ya da 3 malzeme.
	var baglar := []
	var kullanilan := {}
	var deneme := 0
	while baglar.size() < int(param.get("bag_sayisi", 0)) and deneme < 300:
		deneme += 1
		var n := 3 if rng.randf() < float(param.get("uclu_oran", 0.0)) else 2
		var c0 := rng.randi_range(0, sutun_sayisi - n)
		var derin := rng.randi_range(1, 7)
		var grup := []
		for k in n:
			var st: Array = sutunlar[c0 + k]
			var alt := st.size() - 1 - derin
			if alt < 0 or kullanilan.has(Vector2i(c0 + k, alt)):
				grup = []
				break
			grup.append([c0 + k, alt])
		if grup.is_empty():
			continue
		for u: Array in grup:
			kullanilan[Vector2i(u[0], u[1])] = true
		baglar.append(grup)

	var sev := {"sutunlar": sutunlar, "siparisler": siparisler, "baglar": baglar}
	if param.has("tezgah"):
		sev["tezgah"] = int(param.tezgah)
	return sev


static func _karistir(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var g = a[i]
		a[i] = a[j]
		a[j] = g
