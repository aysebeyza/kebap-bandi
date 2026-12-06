extends Node
## Ana sahne. Akış: başlangıç (Oyna → seçili ülkenin sıradaki bölümü; Harita →
## şef kitabı açılışı) → dünya haritası → ülke bölüm
## haritası → oyun → ülke haritası; ülke bitince dünya haritasında uçak sıradakine uçar.
## Geliştirici argümanları verilirse (bölüm, oto, panel) doğrudan oyun açılır.
## Geliştirici argümanları (`--` sonrasında):
##   --menu                  başlangıç ekranını zorla (ekran görüntüsü için)
##   --kitap                 şef kitabı açılış animasyonunu aç
##   --dunya[=<ülke sırası>]   dünya haritasını aç (sayı verilirse o ülkeden sıradakine uçuşla)
##   --harita[=<ülke sırası>]  ülkenin bölüm haritasını aç (verilmezse şu anki ülke)
##   --ulke=<sıra>           menüde seçili ülke / --bolum ve --oto için ülke
##   --ilerleme=<n | ülke:n,...>  (deneme) ilerlemeyi ayarla (sayı: eski tek sıralı bölüm); --kayitsiz ile
##   --pencere               (oyun ya da ülke haritasında) bölüm menüsü penceresini aç
##   --ayarlar               (menüde) ayarlar penceresini aç
##   --x2                    10 dakikalık hızlandırmayla başlar (deneme)
##   --kayitsiz              oyuncunun kaydını okumaz/yazmaz
##   --bolum=<n>             (--ulke=<sıra> ile) o ülkenin bu bölümünden başlar
##   --oto                   otomatik oyuncu dokunur
##   --hiz=<x>               zaman çarpanı
##   --duman=<n>             (--oto ile) n bölüm bitince "DUMAN TAMAM" yazıp çıkar
##   --ekran=<dosya.png> --bekle=<saniye>   ekran görüntüsü alıp çıkar
##   --panel=<doldu|kazanc|kayip|hiz|ekyuva>  pencereyi doğrudan açar (doldu: tezgâh gerçekten doldurulur)

const OyunEkrani = preload("res://scripts/ui/oyun_ekrani.gd")
const OtoOyuncu = preload("res://scripts/core/oto_oyuncu.gd")
const Baslangic = preload("res://scripts/ui/baslangic.gd")
const HaritaEkrani = preload("res://scripts/ui/harita.gd")
const DunyaEkrani = preload("res://scripts/ui/dunya.gd")
const KitapGiris = preload("res://scripts/ui/kitap_giris.gd")
const Harita = preload("res://scripts/core/harita.gd")
const Veri = preload("res://scripts/core/veri.gd")

var _biten := 0
## Son kazanılan bölüm yeni bir ülke açtı mı (dünya haritasında uçuş için).
var _yeni_ulke := false
var _arg := {}
var _ekran: Control


func _ready() -> void:
	var arg := _argumanlar()
	_arg = arg
	if arg.has("ilerleme"):
		Oyun.ilerleme = _ilerleme_oku(str(arg.ilerleme))
	if arg.has("x2"):
		Oyun.durum["hiz_bitis"] = Time.get_unix_time_from_system() + 600.0
	var dogrudan := (arg.has("bolum") or arg.has("oto") or arg.has("panel")) and not arg.has("menu")
	if arg.has("kitap"):
		_kitabi_ac()
	elif arg.has("dunya"):
		_dunyayi_ac(int(arg.dunya) if str(arg.dunya) != "" else -1)
	elif arg.has("harita"):
		_haritayi_ac(int(arg.harita) if str(arg.harita) != "" else _simdiki_ulke())
	elif dogrudan:
		var sira := int(arg.get("ulke", str(_simdiki_ulke())))
		var no := int(arg.bolum) if arg.has("bolum") else maxi(1, Harita.ulasilan(Veri.yukle(), Oyun.ilerleme, sira, 99))
		_oyunu_ac(Harita.kimlik(sira, no))
	else:
		_menuyu_ac()
	Ses.muzik_baslat()
	if arg.has("panel"):
		await get_tree().create_timer(0.5).timeout
		_panel_ac(_ekran, str(arg.panel))
	if arg.has("pencere"):
		# bölüm menüsü penceresini aç (ekran görüntüsü için)
		await get_tree().create_timer(0.4).timeout
		var ekran := get_child(get_child_count() - 1)
		if ekran.has_method("_menuyu_goster"):
			ekran._menuyu_goster()
		elif ekran.has_method("_menu_ac"):
			ekran._menu_ac(maxi(1, ekran._ulasilan()))
	if arg.has("ayarlar"):
		await get_tree().create_timer(0.4).timeout
		var menu := get_child(get_child_count() - 1)
		if menu.has_method("_ayarlari_ac"):
			menu._ayarlari_ac()

	if arg.has("ekran"):
		await get_tree().create_timer(float(arg.get("bekle", "2"))).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(arg.ekran))
		print("Ekran görüntüsü: ", arg.ekran)
		get_tree().quit()


func _temizle() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_ekran = null


func _menuyu_ac() -> void:
	_temizle()
	var menu := Baslangic.new()
	if _arg.has("ulke"):
		menu.ilk_ulke = int(_arg.ulke)
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.bolum_secildi.connect(func(no: int): _oyunu_ac.call_deferred(no))
	menu.harita_istendi.connect(func(): _kitabi_ac.call_deferred())
	menu.ulke_haritasi_istendi.connect(func(sira: int): _haritayi_ac.call_deferred(sira))
	if _arg.has("oto"):
		# duman testi: menüden "Oyna"ya basılmış gibi devam et
		var sira := _simdiki_ulke()
		var k := Harita.kimlik(sira, maxi(1, Harita.ulasilan(Veri.yukle(), Oyun.ilerleme, sira, 99)))
		get_tree().create_timer(0.5).timeout.connect(func(): menu.bolum_secildi.emit(k))


func _simdiki_ulke() -> int:
	var veri := Veri.yukle()
	return Harita.simdiki_ulke(veri, Oyun.ilerleme, HaritaEkrani.hazir_ulke_sayisi(veri))


## "--ilerleme=22" (eski tek sıralı bölüm) ya da "--ilerleme=turkiye:30,italya:4".
func _ilerleme_oku(metin: String) -> Dictionary:
	if metin.is_valid_int():
		return Harita.eski_kayittan(Veri.yukle(), int(metin))
	var sonuc := {}
	for parca in metin.split(","):
		var kv := parca.split(":")
		if kv.size() == 2:
			sonuc[kv[0]] = int(kv[1])
	return sonuc


func _kitabi_ac() -> void:
	_temizle()
	var kitap := KitapGiris.new()
	add_child(kitap)
	kitap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kitap.bitti.connect(func(): _dunyayi_ac.call_deferred(-1))


## ucus: bu ülkeden sıradakine uçuş animasyonu (-1 yok).
func _dunyayi_ac(ucus: int) -> void:
	_temizle()
	var dunya := DunyaEkrani.new()
	dunya.ucus_kaynak = ucus
	add_child(dunya)
	dunya.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dunya.ulke_secildi.connect(func(sira: int): _haritayi_ac.call_deferred(sira))
	dunya.bolum_secildi.connect(func(no: int): _oyunu_ac.call_deferred(no))
	dunya.menu_istendi.connect(func(): _menuyu_ac.call_deferred())


func _haritayi_ac(sira: int) -> void:
	_temizle()
	var harita := HaritaEkrani.new()
	harita.ulke = sira
	add_child(harita)
	harita.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	harita.bolum_secildi.connect(func(no: int): _oyunu_ac.call_deferred(no))
	harita.menu_istendi.connect(func(): _dunyayi_ac.call_deferred(-1))


func _oyunu_ac(no: int) -> void:
	_temizle()
	var ekran := OyunEkrani.new()
	add_child(ekran)
	ekran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ekran.oto = _arg.has("oto")
	ekran.hiz = float(_arg.get("hiz", "1"))
	ekran.bolum_bitti.connect(_bolum_bitti.bind(int(_arg.get("duman", "0"))))
	var veri := Veri.yukle()
	ekran.ana_menu_istendi.connect(func(): _haritayi_ac.call_deferred(Harita.kimlik_ulke(no)))
	ekran.haritaya_don.connect(func(bitti_no: int):
		# Bu kazanç yeni bir ülke açtıysa dünya haritasında uçak sıradaki ülkeye uçar.
		if _yeni_ulke:
			_yeni_ulke = false
			_dunyayi_ac.call_deferred(Harita.kimlik_ulke(bitti_no))
		else:
			_haritayi_ac.call_deferred(Harita.kimlik_ulke(bitti_no)))
	ekran.baslat(no)
	_ekran = ekran


func _bolum_bitti(no: int, kazandi: bool, duman: int) -> void:
	print("Bölüm %d/%d: %s" % [Harita.kimlik_ulke(no), Harita.kimlik_no(no), "kazanıldı" if kazandi else "kaybedildi"])
	if kazandi:
		_yeni_ulke = Harita.ilerle(Veri.yukle(), Oyun.ilerleme, no)
		Oyun.kaydet()
	_biten += 1
	if duman > 0 and _biten >= duman:
		print("DUMAN TAMAM")
		get_tree().quit()


func _panel_ac(ekran, tur: String) -> void:
	match tur:
		"doldu":
			# Her seferinde en işe yaramaz malzemeyi seç ki tezgâh dolsun.
			var b = ekran.bolum
			var deneme := 0
			while b.d.sonuc == "" and deneme < 200:
				deneme += 1
				var liste := OtoOyuncu._gereken_yemekler(b)
				var eksik := []
				for y: String in liste:
					eksik.append(b.eksikler(y, b.d.tezgah))
				var en_kotu: int = -1
				var en_puan: int = -1000000
				for s: int in b.d.sutunlar.size():
					if not b.d.sutunlar[s].is_empty():
						var puan: int = OtoOyuncu._puan(b.d.sutunlar[s].back(), eksik)
						if puan > en_puan:
							en_puan = puan
							en_kotu = s
				if en_kotu < 0:
					break
				ekran._dokun(en_kotu)
		"kazanc":
			ekran._kazanc_paneli()
			ekran._panel.show()
		"kayip":
			ekran._kayip_paneli()
			ekran._panel.show()
		"hiz":
			ekran._hiz_paneli()
		"ekyuva":
			ekran._ek_yuva_paneli()


func _argumanlar() -> Dictionary:
	var sonuc := {}
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			continue
		var parca := a.substr(2).split("=", true, 1)
		sonuc[parca[0]] = parca[1] if parca.size() > 1 else ""
	return sonuc
