extends Control
## Başlangıç ekranı: oyunun adı, seçili ülkenin şefi ve yemekleri, ülke kartı (‹ › ile
## ülkeler arasında gezilir; sıradaki yeni yemeğe ilerleme çubuğu), "Oyna", harita düğmesi ve
## ayarlar. Kural içermez; scripts/core/harita.gd çağırır.

const Cizim = preload("res://scripts/ui/cizim.gd")
const Veri = preload("res://scripts/core/veri.gd")
const Harita = preload("res://scripts/core/harita.gd")
const HaritaEkrani = preload("res://scripts/ui/harita.gd")
const Uretici = preload("res://scripts/core/uretici.gd")

## Seçili ülkenin sıradaki bölümünü oyna.
signal bolum_secildi(no: int)
## Dünya haritasını aç.
signal harita_istendi
## Ülkenin bölüm haritasını aç.
signal ulke_haritasi_istendi(sira: int)

const KAHVE := Color("5a3a22")

## Açılışta seçili ülke (-1: oyuncunun şu anki ülkesi).
var ilk_ulke := -1
var veri: Dictionary
var _font: Font
var _ayarlar: Control
var _efekt_dugme: Button
var _muzik_dugme: Button
var _sifirla_dugme: Button
var _sifirla_onay := 0.0   # >0: "emin misin" bekleniyor (saniye)
var _zaman := 0.0
var _ust := 0.0
var _hazir := 1
var _secili := 0
var _degisim := 0.0     # ülke değişince kısa canlandırma
var _yon := 0
var _bildiri := ""
var _bildiri_sure := 0.0
var _basili := ""        # basılı tutulan düğme (görsel)


func _ready() -> void:
	veri = Veri.yukle()
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.9
	_font = fv
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_hazir = HaritaEkrani.hazir_ulke_sayisi(veri)
	_secili = Harita.simdiki_ulke(veri, Oyun.ilerleme, _hazir)
	if ilk_ulke >= 0:
		_secili = clampi(ilk_ulke, 0, veri.ulkeler.size() - 1)
	if OS.has_feature("mobile"):
		var g := DisplayServer.get_display_safe_area()
		var p := DisplayServer.window_get_size()
		if p.y > 0:
			_ust = g.position.y * size.y / p.y
	_ayarlar_kur()
	Ses.muzik_baslat()


func _process(delta: float) -> void:
	_zaman += delta
	_degisim = maxf(0.0, _degisim - delta)
	_bildiri_sure = maxf(0.0, _bildiri_sure - delta)
	if _sifirla_onay > 0.0:
		_sifirla_onay = maxf(0.0, _sifirla_onay - delta)
		if _sifirla_onay == 0.0:
			_ayar_yazilari()
	queue_redraw()


# --- Durum ---------------------------------------------------------------------------

## Seçili ülkede ulaşılan bölüm (0: kapalı).
func _ulasilan() -> int:
	return Harita.ulasilan(veri, Oyun.ilerleme, _secili, _hazir)


## Seçili ülkenin durumu: "devam", "kilitli" ya da "yakinda".
func _durum(i: int) -> String:
	if i >= _hazir:
		return "yakinda"
	if not Harita.ulke_acik(veri, Oyun.ilerleme, i, _hazir):
		return "kilitli"
	return "devam"


# --- Yerleşim ------------------------------------------------------------------------

func _oyna_alani() -> Rect2:
	return Rect2(size.x * 0.5 - 160, size.y - 476, 510, 160)


func _harita_alani() -> Rect2:
	return Rect2(size.x * 0.5 - 350, size.y - 476, 170, 160)


func _ayar_alani() -> Rect2:
	return Rect2(size.x * 0.5 - 350, size.y - 290, 700, 120)


func _kart_alani() -> Rect2:
	return Rect2(size.x * 0.5 - 410, size.y - 770, 820, 234)


func _ok_alani(sag: bool) -> Rect2:
	var k := _kart_alani()
	var m := Vector2(k.end.x - 62 if sag else k.position.x + 62, k.get_center().y)
	return Rect2(m - Vector2(52, 52), Vector2(104, 104))


func _cubuk_alani() -> Rect2:
	var k := _kart_alani()
	return Rect2(k.get_center().x - 250, k.position.y + 166, 440, 34)


# --- Dokunma -------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT:
		return
	var e := event as InputEventMouseButton
	accept_event()
	if e.pressed:
		_basili = _isabet(e.position)
		return
	var hedef := _isabet(e.position)
	var basili := _basili
	_basili = ""
	if hedef != basili:
		return
	match hedef:
		"oyna": _oyna()
		"harita":
			Ses.cal("dugme")
			harita_istendi.emit()
		"ayar":
			Ses.cal("dugme")
			_ayarlari_ac()
		"sol": _ulke_degistir(-1)
		"sag": _ulke_degistir(1)
		"kart":
			if _durum(_secili) == "devam":
				Ses.cal("dugme")
				ulke_haritasi_istendi.emit(_secili)
			else:
				_kilitli_uyari()


func _isabet(p: Vector2) -> String:
	if _oyna_alani().has_point(p):
		return "oyna"
	if _harita_alani().has_point(p):
		return "harita"
	if _ayar_alani().has_point(p):
		return "ayar"
	if _ok_alani(false).has_point(p):
		return "sol"
	if _ok_alani(true).has_point(p):
		return "sag"
	if _kart_alani().has_point(p):
		return "kart"
	return ""


func _oyna() -> void:
	match _durum(_secili):
		"devam":
			Ses.cal("dugme")
			bolum_secildi.emit(Harita.kimlik(_secili, _ulasilan()))
		_:
			_kilitli_uyari()


func _kilitli_uyari() -> void:
	Ses.cal("uyari", 0.8, -8.0)
	if _durum(_secili) == "yakinda":
		_bildir("%s yakında geliyor!" % veri.ulkeler[_secili].ad)
	else:
		_bildir(_kilit_metni())


## Özel adın yönelme hâli: İtalya'ya, Hindistan'a, Mısır'a.
static func _yonelme(ad: String) -> String:
	var unlu := "aeıioöuüAEIİOÖUÜ"
	var son := ""
	for k in range(ad.length() - 1, -1, -1):
		if unlu.contains(ad[k]):
			son = ad[k].to_lower()
			break
	var ek := "e" if son in ["e", "i", "ö", "ü"] else "a"
	return ad + "'" + ("y" if unlu.contains(ad[ad.length() - 1]) else "") + ek


func _kilit_metni() -> String:
	var onceki := maxi(0, _secili - 1)
	return "Açılması için: %s %d. bölüm" % [veri.ulkeler[onceki].ad, Harita.acilis(veri, onceki)]


func _ulke_degistir(yon: int) -> void:
	var yeni := clampi(_secili + yon, 0, veri.ulkeler.size() - 1)
	if yeni == _secili:
		Ses.cal("uyari", 1.2, -12.0)
		return
	Ses.cal("sayfa", 1.1, -4.0)
	_secili = yeni
	_yon = yon
	_degisim = 0.3


func _bildir(metin: String) -> void:
	_bildiri = metin
	_bildiri_sure = 1.8


# --- Ayarlar ------------------------------------------------------------------------

func _dugme(metin: String, renk: Color, kenar: Color, yukseklik: int, boy: int, cagri: Callable) -> Button:
	var b := Button.new()
	b.text = metin
	b.custom_minimum_size = Vector2(0, yukseklik)
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", boy)
	for durum in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = renk.darkened(0.15) if durum == "pressed" else renk
		sb.set_corner_radius_all(36)
		sb.set_border_width_all(7)
		sb.border_color = kenar
		b.add_theme_stylebox_override(durum, sb)
	b.pressed.connect(func():
		Ses.cal("dugme")
		cagri.call_deferred())
	return b


func _ayarlar_kur() -> void:
	_ayarlar = Control.new()
	add_child(_ayarlar)
	_ayarlar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var karart := ColorRect.new()
	karart.color = Color(0, 0, 0, 0.55)
	_ayarlar.add_child(karart)
	karart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var orta := CenterContainer.new()
	orta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ayarlar.add_child(orta)
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var kutu := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fff3dc")
	sb.set_corner_radius_all(40)
	sb.set_border_width_all(8)
	sb.border_color = Color("b9783f")
	sb.set_content_margin_all(50)
	kutu.add_theme_stylebox_override("panel", sb)
	kutu.custom_minimum_size = Vector2(700, 0)
	orta.add_child(kutu)
	var dikey := VBoxContainer.new()
	dikey.add_theme_constant_override("separation", 26)
	kutu.add_child(dikey)
	var baslik := Label.new()
	baslik.text = "Ayarlar"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_override("font", _font)
	baslik.add_theme_font_size_override("font_size", 76)
	baslik.add_theme_color_override("font_color", KAHVE)
	dikey.add_child(baslik)
	_efekt_dugme = _dugme("", Color("3d8bd6"), Color("22548a"), 120, 50, func():
		Ses.efekt_acik = not Ses.efekt_acik
		_ayar_yazilari())
	_muzik_dugme = _dugme("", Color("3d8bd6"), Color("22548a"), 120, 50, func():
		Ses.muzik_acik = not Ses.muzik_acik
		_ayar_yazilari())
	_sifirla_dugme = _dugme("", Color("e0533d"), Color("8f2a1c"), 120, 46, _sifirla_basildi)
	dikey.add_child(_efekt_dugme)
	dikey.add_child(_muzik_dugme)
	dikey.add_child(_sifirla_dugme)
	dikey.add_child(_dugme("Kapat", Color("4caf50"), Color("2e6b31"), 120, 50, func(): _ayarlar.hide()))
	_ayar_yazilari()
	_ayarlar.hide()


func _ayar_yazilari() -> void:
	_efekt_dugme.text = "Ses efektleri: " + ("Açık" if Ses.efekt_acik else "Kapalı")
	_muzik_dugme.text = "Müzik: " + ("Açık" if Ses.muzik_acik else "Kapalı")
	_sifirla_dugme.text = "Emin misin? Tekrar dokun" if _sifirla_onay > 0.0 else "Oyunu sıfırla"


## İlk dokunuş onay ister; 3 sn içinde ikinci dokunuş tüm ilerlemeyi siler.
func _sifirla_basildi() -> void:
	if _sifirla_onay <= 0.0:
		_sifirla_onay = 3.0
		_ayar_yazilari()
		return
	_sifirla_onay = 0.0
	Oyun.sifirla()
	_secili = 0
	_ayar_yazilari()
	_ayarlar.hide()
	_bildir("Oyun sıfırlandı")


func _ayarlari_ac() -> void:
	_sifirla_onay = 0.0
	_ayar_yazilari()
	_ayarlar.show()


# --- Çizim --------------------------------------------------------------------------

func _kutu(r: Rect2, renk: Color, yaricap: float, kenar: int = 0, kenar_renk: Color = Color("3b2416")) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = renk
	sb.set_corner_radius_all(int(yaricap))
	if kenar > 0:
		sb.set_border_width_all(kenar)
		sb.border_color = kenar_renk
	sb.anti_aliasing = true
	draw_style_box(sb, r)


func _yazi(merkez: Vector2, metin: String, boy: int, renk: Color, kontur: int = 0, kontur_renk: Color = Color("3b2416")) -> void:
	var olcu := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy)
	var p := Vector2(merkez.x - olcu.x * 0.5, merkez.y + (_font.get_ascent(boy) - _font.get_descent(boy)) * 0.5)
	if kontur > 0:
		draw_string_outline(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, kontur, kontur_renk)
	draw_string(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)


## Kenarları yumuşatılmış dolu daire (Godot'nun varsayılanı tırtıklı çizer).
func _daire(m: Vector2, r: float, renk: Color) -> void:
	draw_circle(m, r, renk, true, -1.0, true)


## Ülkeye özel resim (ör. arka_plan_italya); yoksa genel olanı.
func _ulke_resmi(ad: String) -> Texture2D:
	var t := Cizim.doku("%s_%s" % [ad, veri.ulkeler[_secili].id])
	return t if t else Cizim.doku(ad)


func _draw() -> void:
	var u: Dictionary = veri.ulkeler[_secili]
	var durum := _durum(_secili)
	var arka := _ulke_resmi("arka_plan")
	if arka:
		var ts := arka.get_size()
		var o := maxf(size.x / ts.x, size.y / ts.y)
		draw_texture_rect(arka, Rect2((size - ts * o) * 0.5, ts * o), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("f1d6a4"))
	var cx := size.x * 0.5
	# oyunun adı
	var ad_y := size.y * 0.15 + sin(_zaman * 1.6) * 6.0
	_kutu(Rect2(cx - 430, ad_y - 110, 860, 220), Color(0.3, 0.16, 0.06, 0.82), 60)
	_yazi(Vector2(cx, ad_y - 34), "KEBAP", 120, Color("ffd54a"), 18, Color("5e2a12"))
	_yazi(Vector2(cx, ad_y + 60), "BANDI", 96, Color("fff3dc"), 16, Color("5e2a12"))
	# seçili ülkenin şefi ve yemekleri; ülke değişince yandan kayarak gelir
	var kay := -_yon * 160.0 * (_degisim / 0.3)
	var solgun := Color(1, 1, 1, 1.0 - _degisim / 0.3 * 0.7)
	var uy := size.y - 770 - 300
	var usta := _ulke_resmi("usta")
	if usta:
		var us := usta.get_size()
		var boy := 580.0
		var w := boy * us.x / us.y if us.y > us.x else boy
		var h := boy if us.y > us.x else boy * us.y / us.x
		draw_texture_rect(usta, Rect2(cx - w * 0.5 + kay, uy + 200 - h, w, h), false, solgun)
	# ustanın önünde tahta tezgâh
	var tz := Rect2(cx - 320, uy + 186, 640, 70)
	_kutu(Rect2(tz.position + Vector2(0, 18), tz.size), Color("7a4520"), 26)
	_kutu(tz, Color("b9783f"), 26)
	_kutu(Rect2(tz.position + Vector2(14, 10), Vector2(tz.size.x - 28, 12)), Color("d9a066"), 6)
	# sıradaki bölümün yemekleri (6'ya ülkenin diğer yemekleriyle tamamlanır)
	var yemekler: Array = []
	var ul := maxi(1, _ulasilan())
	for y in (Uretici.parametre(veri, Harita.kimlik(_secili, ul)).yemekler as Array) + (u.yemekler as Array):
		if not yemekler.has(y) and yemekler.size() < 6:
			yemekler.append(y)
	for i in yemekler.size():
		var sol := i < 3
		var sira := i % 3
		var p := Vector2(cx + (-1 if sol else 1) * (330 + (sira % 2) * 50) + kay,
			uy - 190 + sira * 160 + sin(_zaman * 2.0 + i * 1.3) * 10.0)
		Cizim.ciz(self, yemekler[i], p, 58.0)
	_kart_ciz(u, durum)
	_alt_dugmeler(durum)
	_altin_ciz()
	if _bildiri_sure > 0.0:
		var a := clampf(_bildiri_sure * 3.0, 0.0, 1.0)
		var r := Rect2(cx - 360, _kart_alani().position.y - 110, 720, 84)
		_kutu(r, Color(0.2, 0.1, 0.03, 0.85 * a), 42)
		_yazi(r.get_center(), _bildiri, 36, Color(1, 0.95, 0.85, a))


func _kart_ciz(u: Dictionary, durum: String) -> void:
	var k := _kart_alani()
	var acik := durum == "devam"
	var renk := Color(str(u.renk)).darkened(0.15) if acik else Color("6e6255")
	_kutu(Rect2(k.position + Vector2(0, 10), k.size), Color(0.2, 0.1, 0.03, 0.4), 50)
	_kutu(k, renk, 50, 7, Color("fff3dc"))
	# oklar
	for sag: bool in [false, true]:
		var o := _ok_alani(sag)
		var var_mi: bool = (_secili < veri.ulkeler.size() - 1) if sag else (_secili > 0)
		var m := o.get_center() + Vector2(0, 4 if _basili == ("sag" if sag else "sol") else 0)
		_daire(m + Vector2(0, 5), 44, Color(0, 0, 0, 0.25))
		_daire(m, 44, Color("fff3dc") if var_mi else Color(1, 0.95, 0.86, 0.35))
		var s := 1.0 if sag else -1.0
		draw_polyline(PackedVector2Array([m + Vector2(-10 * s, -18), m + Vector2(12 * s, 0), m + Vector2(-10 * s, 18)]),
			KAHVE if var_mi else Color(0.35, 0.23, 0.13, 0.4), 9, true)
	# bayrak ve ad
	var kay := -_yon * 40.0 * (_degisim / 0.3)
	var ust := Vector2(k.get_center().x + kay, k.position.y + 58)
	var ad_olcu := _font.get_string_size(str(u.ad), HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	var bayrak := Rect2(Vector2(ust.x - (ad_olcu + 100) * 0.5, ust.y - 30), Vector2(84, 56))
	HaritaEkrani.bayrak_ciz(self, str(u.id), bayrak)
	_yazi(Vector2(bayrak.end.x + 16 + ad_olcu * 0.5, ust.y), str(u.ad), 54, Color.WHITE, 8, Color(0.2, 0.08, 0.03))
	# ilerleme çubuğu ya da kilit
	var c := _cubuk_alani()
	if acik:
		# sıradaki yeni yemeğe kalan bölüm (çubuk) ve sıradaki ülkeye kalan bölüm
		var ul := _ulasilan()
		var sonraki := Harita.sonraki_yemek(veri, _secili, ul)
		var parcalar := []
		if not sonraki.is_empty():
			var kalan_y := int(sonraki.bolum) - ul
			parcalar.append("Yeni yemek: %s" % ("bu bölümden sonra" if kalan_y <= 1 else "%d bölüm sonra" % kalan_y))
		else:
			parcalar.append("Tüm yemekler açıldı")
		var kalan := Harita.acilis(veri, _secili) - (ul - 1)
		if kalan > 0 and _secili < veri.ulkeler.size() - 1:
			parcalar.append("%s %d bölüm kaldı" % [_yonelme(str(veri.ulkeler[_secili + 1].ad)), kalan])
		# iki bilgi varsa birkaç saniyede bir sırayla, yumuşak geçişle gösterilir
		var dongu := fmod(_zaman, 3.5 * parcalar.size())
		var hangi := int(dongu / 3.5)
		var saydam := clampf(minf(fmod(dongu, 3.5), 3.5 - fmod(dongu, 3.5)) * 4.0, 0.0, 1.0)
		_yazi(Vector2(k.get_center().x + kay, k.position.y + 112), parcalar[hangi], 30, Color(1, 0.95, 0.86, saydam), 5, Color(0.2, 0.08, 0.03, 0.6 * saydam))
		var oran := 1.0
		if not sonraki.is_empty():
			var bas := Harita.onceki_yemek_bolumu(veri, _secili, ul)
			oran = clampf(float(ul - bas) / float(maxi(1, int(sonraki.bolum) - bas)), 0.0, 1.0)
		_kutu(c, Color(0.15, 0.08, 0.03, 0.55), 17)
		var dolu := c.size.x * oran
		if dolu > 0.0:
			_kutu(Rect2(c.position, Vector2(maxf(dolu, 34.0), c.size.y)), Color("ffcf3f"), 17)
			_kutu(Rect2(c.position + Vector2(8, 5), Vector2(maxf(dolu - 16, 10.0), 8)), Color(1, 1, 1, 0.45), 4)
		# çubuğun ucunda sıradaki yemek
		if not sonraki.is_empty():
			var m := Vector2(c.end.x + 52, c.get_center().y)
			var zip := absf(sin(_zaman * 3.0)) * 5.0
			_daire(m + Vector2(0, 4 - zip), 46, Color(0.2, 0.08, 0.03, 0.35))
			_daire(m - Vector2(0, zip), 46, Color("fff3dc"))
			Cizim.ciz(self, str(sonraki.yemek), m - Vector2(0, zip), 38.0)
			_kutu(Rect2(m + Vector2(-40, 26 - zip), Vector2(80, 30)), Color("e53935"), 15)
			_yazi(m + Vector2(0, 41 - zip), "YENİ", 20, Color.WHITE)
	else:
		var metin := "Yakında" if durum == "yakinda" else _kilit_metni()
		var mg := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		var bas := c.get_center().x - (mg + 70) * 0.5
		_kilit(Vector2(bas + 26, c.get_center().y), 1.0)
		_yazi(Vector2(bas + 70 + mg * 0.5, c.get_center().y), metin, 32, Color("fff3dc"))
	# ülke noktaları
	var n: int = veri.ulkeler.size()
	for i in n:
		var p := Vector2(k.get_center().x + (i - (n - 1) * 0.5) * 34, k.end.y + 30)
		_daire(p, 11 if i == _secili else 8, Color("fff3dc") if i == _secili else Color(1, 0.95, 0.86, 0.45))


func _alt_dugmeler(durum: String) -> void:
	# harita düğmesi
	var h := _harita_alani()
	var hb := 6.0 if _basili == "harita" else 0.0
	_kutu(Rect2(h.position + Vector2(0, 10), h.size), Color(0.1, 0.2, 0.35, 0.45), 40)
	_kutu(Rect2(h.position + Vector2(0, hb), h.size), Color("3d8bd6"), 40, 7, Color("22548a"))
	var simge := Cizim.doku("harita_simge")
	if simge:
		var ss := simge.get_size()
		var w := 130.0
		var y := w * ss.y / ss.x
		var sallan := sin(_zaman * 2.0) * 0.05
		draw_set_transform(h.get_center() + Vector2(0, -16 + hb), sallan, Vector2.ONE)
		draw_texture_rect(simge, Rect2(Vector2(-w, -y) * 0.5, Vector2(w, y)), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_yazi(Vector2(h.get_center().x, h.end.y - 26 + hb), "Harita", 30, Color.WHITE, 6, Color("1d3f66"))
	# oyna
	var r := _oyna_alani()
	var ob := 6.0 if _basili == "oyna" else 0.0
	var acik := durum == "devam"
	var renk := Color("4caf50") if acik else Color("8f877e")
	var kenar := Color("2e6b31") if acik else Color("5e574f")
	_kutu(Rect2(r.position + Vector2(0, 10), r.size), Color(0.2, 0.1, 0.03, 0.4), 44)
	var rr := Rect2(r.position + Vector2(0, ob), r.size)
	_kutu(rr, renk, 44, 7, kenar)
	var ust := ""
	var alt := ""
	match durum:
		"devam":
			ust = "Oyna"
			alt = "Bölüm %d" % _ulasilan()
		"kilitli":
			ust = "Kilitli"
			alt = "Önceki ülkede ilerle"
		_:
			ust = "Yakında"
			alt = "Hazırlanıyor"
	_yazi(rr.get_center() + Vector2(0, -22), ust, 64, Color.WHITE, 8, kenar.darkened(0.2))
	_yazi(rr.get_center() + Vector2(0, 40), alt, 32, Color(1, 1, 1, 0.92), 5, kenar.darkened(0.2))
	# ayarlar
	var a := _ayar_alani()
	var ab := 6.0 if _basili == "ayar" else 0.0
	_kutu(Rect2(a.position + Vector2(0, 8), a.size), Color(0.2, 0.1, 0.03, 0.3), 36)
	_kutu(Rect2(a.position + Vector2(0, ab), a.size), Color("f2b33d"), 36, 7, Color("a8701a"))
	_yazi(a.get_center() + Vector2(0, ab), "Ayarlar", 52, Color.WHITE, 6, Color("8a5a12"))


func _altin_ciz() -> void:
	var ar := Rect2(size.x - 250, _ust + 24, 226, 72)
	_kutu(ar, Color(0.35, 0.22, 0.12, 0.88), 36)
	var para := ar.position + Vector2(40, 36)
	_daire(para, 28, Color("8a5a12"))
	_daire(para, 24, Color("f6c33b"))
	_daire(para, 16, Color("e0a422"))
	_yazi(Vector2(ar.position.x + 136, ar.get_center().y), str(Oyun.altin), 42, Color.WHITE, 6, Color(0.25, 0.15, 0.08))


func _kilit(m: Vector2, o: float) -> void:
	_daire(m, 26 * o, Color("fff3dc"))
	draw_arc(m + Vector2(0, -6) * o, 9 * o, PI, TAU, 12, Color("4a4038"), 5 * o, true)
	_kutu(Rect2(m + Vector2(-13, -3) * o, Vector2(26, 20) * o), Color("4a4038"), 5 * o)
