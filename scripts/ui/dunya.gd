extends Control
## Dünya turu haritası: şefin uçağı ülkeden ülkeye uçar. Her ülke, tabakta duran imza
## yemeğiyle işaretlenir; kilitli ülkeler gümüş servis kapağının altındadır. Ülkeye
## dokununca o ülkenin bölüm haritası açılır. Kural içermez; scripts/core/harita.gd çağırır.

const Veri = preload("res://scripts/core/veri.gd")
const Harita = preload("res://scripts/core/harita.gd")
const Cizim = preload("res://scripts/ui/cizim.gd")
const HaritaEkrani = preload("res://scripts/ui/harita.gd")

signal ulke_secildi(sira: int)
signal bolum_secildi(no: int)
signal menu_istendi

const HARITA_BOY := 0.78     # haritanın ekran yüksekliğine oranı
const ISARET_YARICAP := 74.0
const PARK := Vector2(0, -150)  # uçağın işaretin üstünde durduğu yer
const UCUS_SURE := 2.8
const BEKLE := 0.7           # açılıştan sonra uçuşa kadar
const KAPAK_SURE := 0.9
const AFIS_SURE := 3.0

## Uçuş animasyonu: bu ülkeden bir sonrakine uçulur (-1 = uçuş yok).
var ucus_kaynak := -1

var veri: Dictionary
var _font: Font
var _ust := 0.0
var _zaman := 0.0
var _kaydirma := 0.0
var _hiz := 0.0
var _surukle := false
var _surukle_mesafe := 0.0
var _hazir := 1
var _harita: Texture2D
var _ucak: Texture2D
var _kapak: Texture2D
var _deniz := Color("1f6aa8")
var _acilis := 0.0
var _ucus_t := -1.0       # 0..1 uçuş; -1 başlamadı
var _varis := -1.0        # varıştan beri geçen süre; -1 varılmadı
var _iz := []             # uçağın arkasındaki duman noktaları [konum, yaş]
var _konfeti := []
var _salla := {}


func _ready() -> void:
	veri = Veri.yukle()
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.9
	_font = fv
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_hazir = HaritaEkrani.hazir_ulke_sayisi(veri)
	_harita = Cizim.doku("dunya")
	_ucak = Cizim.doku("ucak")
	_kapak = Cizim.doku("kapak_tabak")
	if _harita:
		var img := _harita.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			_deniz = img.get_pixel(img.get_width() / 2, 2)
	if ucus_kaynak >= veri.ulkeler.size() - 1:
		ucus_kaynak = -1
	if OS.has_feature("mobile"):
		var g := DisplayServer.get_display_safe_area()
		var p := DisplayServer.window_get_size()
		if p.y > 0:
			_ust = g.position.y * size.y / p.y
	resized.connect(_odakla)
	_odakla.call_deferred()


# --- Konumlar -----------------------------------------------------------------------

func _olcek() -> float:
	return size.y * HARITA_BOY / (_harita.get_size().y if _harita else 768.0)


func _harita_alani() -> Rect2:
	var ts := _harita.get_size() if _harita else Vector2(1376, 768)
	var o := _olcek()
	var boy := ts * o
	return Rect2(Vector2(-_kaydirma, (size.y - boy.y) * 0.5 + 30), boy)


func _harita_genislik() -> float:
	return _harita_alani().size.x


## Ülkenin haritadaki gerçek yeri (ekran).
func _yer(i: int) -> Vector2:
	var r := _harita_alani()
	var k: Array = veri.ulkeler[i].get("dunya", [0.5, 0.5])
	return r.position + Vector2(float(k[0]) * r.size.x, float(k[1]) * r.size.y)


## Ülke işaretinin (tabağın) merkezi: yerin biraz üstünde; yakın ülkeler iki yana açılır.
func _isaret(i: int) -> Vector2:
	var k: Array = veri.ulkeler[i].get("dunya_isaret", [0, -150])
	return _yer(i) + Vector2(float(k[0]), float(k[1]))


func _ulasilan(i: int) -> int:
	return Harita.ulasilan(veri, Oyun.ilerleme, i, _hazir)


func _simdiki() -> int:
	return Harita.simdiki_ulke(veri, Oyun.ilerleme, _hazir)


## Uçağın hangi ülkede durduğu (uçuş bitene dek kaynakta).
func _ucak_ulkesi() -> int:
	if ucus_kaynak >= 0 and _varis < 0.0:
		return ucus_kaynak
	return ucus_kaynak + 1 if ucus_kaynak >= 0 else _simdiki()


func _odakla() -> void:
	_kaydirma = 0.0
	var x := _isaret(_ucak_ulkesi()).x
	_kaydirma = clampf(x - size.x * 0.5, 0.0, maxf(0.0, _harita_genislik() - size.x))


## İki işaret arasındaki kavisli rota.
func _egri(a: Vector2, b: Vector2, t: float) -> Vector2:
	var c := (a + b) * 0.5 + Vector2(0, -a.distance_to(b) * 0.35 - 60)
	var u := 1.0 - t
	return u * u * a + 2.0 * u * t * c + t * t * b


func _rota(i: int, t: float) -> Vector2:
	return _egri(_isaret(i) + PARK * 0.5, _isaret(i + 1) + PARK * 0.5, t)


# --- Akış ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_zaman += delta
	_acilis = minf(1.0, _acilis + delta / 0.5)
	if ucus_kaynak >= 0:
		if _ucus_t < 0.0 and _zaman > BEKLE:
			_ucus_t = 0.0
			Ses.cal("ucak")
		if _ucus_t >= 0.0 and _ucus_t < 1.0:
			_ucus_t = minf(1.0, _ucus_t + delta / UCUS_SURE)
			var p := _ucak_konumu()
			_iz.append([p, 0.0])
			# kamera uçağı izler
			var hedef := clampf(p.x - size.x * 0.5 + _kaydirma, 0.0, maxf(0.0, _harita_genislik() - size.x))
			_kaydirma = lerpf(_kaydirma, hedef, minf(1.0, delta * 3.0))
			if _ucus_t >= 1.0:
				_varis = 0.0
				Ses.cal("kapak")
				_konfeti_at(_isaret(ucus_kaynak + 1))
				if ucus_kaynak + 1 < _hazir:
					Ses.cal("kazandi")
		elif _varis >= 0.0:
			_varis += delta
	for z in _iz:
		z[1] = z[1] + delta
	while not _iz.is_empty() and _iz[0][1] > 0.8:
		_iz.pop_front()
	for p in _konfeti:
		var v: Vector2 = p[2]
		p[1] = p[1] + v * delta
		v.y += 900.0 * delta
		p[2] = v
		p[3] = p[3] - delta
	_konfeti = _konfeti.filter(func(p): return p[3] > 0.0)
	for k in _salla.keys():
		_salla[k] = maxf(0.0, _salla[k] - delta)
	if not _surukle and absf(_hiz) > 1.0:
		_kaydirma += _hiz * delta
		_hiz *= pow(0.04, delta)
	_kaydirma = clampf(_kaydirma, 0.0, maxf(0.0, _harita_genislik() - size.x))
	queue_redraw()


func _ucuyor() -> bool:
	return ucus_kaynak >= 0 and _varis < 0.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var e := event as InputEventMouseButton
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_kaydirma -= 120.0
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_kaydirma += 120.0
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_surukle = true
				_surukle_mesafe = 0.0
				_hiz = 0.0
			else:
				_surukle = false
				if _surukle_mesafe < 14.0:
					_dokun(e.position)
		accept_event()
	elif event is InputEventMouseMotion and _surukle:
		var m := event as InputEventMouseMotion
		_kaydirma -= m.relative.x
		_surukle_mesafe += m.relative.length()
		_hiz = -m.velocity.x
		accept_event()


func _dokun(p: Vector2) -> void:
	if _ucuyor():
		# uçuşu atla
		if _ucus_t >= 0.0:
			_ucus_t = 0.999
		return
	if _geri_dugmesi().has_point(p):
		Ses.cal("dugme")
		menu_istendi.emit()
		return
	if _oyna_dugmesi().has_point(p):
		Ses.cal("dugme")
		bolum_secildi.emit(Harita.kimlik(_simdiki(), maxi(1, _ulasilan(_simdiki()))))
		return
	for i in veri.ulkeler.size():
		if _isaret(i).distance_to(p) < ISARET_YARICAP + 24 or _serit_alani(i).has_point(p):
			if Harita.ulke_acik(veri, Oyun.ilerleme, i, _hazir):
				Ses.cal("dugme")
				ulke_secildi.emit(i)
			else:
				Ses.cal("uyari", 0.8, -8.0)
				_salla[i] = 0.4
			return


func _geri_dugmesi() -> Rect2:
	return Rect2(24, _ust + 16, 96, 72)


func _oyna_dugmesi() -> Rect2:
	return Rect2(size.x * 0.5 - 320, size.y - 200, 640, 150)


func _serit_alani(i: int) -> Rect2:
	var m := _isaret(i)
	return Rect2(m.x - 120, m.y + ISARET_YARICAP + 6, 240, 82)


func _ucak_konumu() -> Vector2:
	if ucus_kaynak >= 0 and _ucus_t >= 0.0 and _varis < 0.0:
		return _rota(ucus_kaynak, _yumusak(_ucus_t)) + Vector2(0, -sin(PI * _ucus_t) * 40.0)
	var i := _ucak_ulkesi()
	return _isaret(i) + PARK + Vector2(0, sin(_zaman * 2.4) * 8.0)


func _ucak_acisi() -> float:
	if ucus_kaynak >= 0 and _ucus_t >= 0.0 and _varis < 0.0:
		var t := _yumusak(_ucus_t)
		var a := _rota(ucus_kaynak, maxf(0.0, t - 0.01))
		var b := _rota(ucus_kaynak, minf(1.0, t + 0.01))
		return (b - a).angle() + PI * 0.5
	# park hâlinde bir sonraki ülkeye bakar
	var i := _ucak_ulkesi()
	var yon := 0.0
	if i + 1 < veri.ulkeler.size():
		yon = lerp_angle(0.0, (_isaret(i + 1) - _isaret(i)).angle() + PI * 0.5, 0.35)
	return yon + sin(_zaman * 1.3) * 0.05


static func _yumusak(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _konfeti_at(m: Vector2) -> void:
	var renkler := [Color("f6c33b"), Color("e85d4a"), Color("4caf50"), Color("3d8bd6"), Color("fff3dc")]
	for k in 46:
		var a := randf_range(-PI, 0)
		var h := randf_range(300, 820)
		_konfeti.append([0, m, Vector2(cos(a), sin(a)) * h, randf_range(1.0, 1.8), renkler[k % renkler.size()], randf_range(6, 12)])


# --- Çizim --------------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _deniz)
	var r := _harita_alani()
	if _harita:
		draw_texture_rect(_harita, r, false)
		_kenar_yumusat(r)
	_bulutlar(r)
	_rotalar_ciz()
	for i in veri.ulkeler.size():
		_isaret_ciz(i)
	_iz_ciz()
	_ucak_ciz()
	for p in _konfeti:
		var c: Color = p[4]
		c.a = clampf(p[3], 0.0, 1.0)
		draw_rect(Rect2(p[1], Vector2(p[5], p[5] * 0.6)), c)
	_afis_ciz()
	_ust_cubuk()
	_oyna_ciz()
	if _acilis < 1.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.23, 0.14, 0.09, 1.0 - _yumusak(_acilis)))


## Harita resminin üst ve alt kenarını denizin rengine yumuşakça karıştırır.
func _kenar_yumusat(r: Rect2) -> void:
	var s := 60.0
	var d := _deniz
	var saydam := Color(d, 0.0)
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.position + Vector2(r.size.x, s), r.position + Vector2(0, s)]),
		PackedColorArray([d, d, saydam, saydam]))
	var a := Vector2(r.position.x, r.end.y)
	draw_polygon(PackedVector2Array([a - Vector2(0, s), a + Vector2(r.size.x, -s), a + Vector2(r.size.x, 0), a]),
		PackedColorArray([saydam, saydam, d, d]))


func _bulutlar(r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 10:
		var ust := k % 2 == 0
		var x := fmod(rng.randf_range(0, r.size.x) + _zaman * rng.randf_range(6, 14), r.size.x + 400) - 200 + r.position.x
		var y := (r.position.y - 40 + rng.randf_range(-30, 40)) if ust else (r.end.y + 30 + rng.randf_range(-40, 30))
		var b := rng.randf_range(50, 90)
		var renk := Color(1, 1, 1, 0.85)
		for j in 4:
			draw_circle(Vector2(x + j * b * 0.7, y + sin(j * 1.7) * b * 0.25), b * (0.75 + 0.25 * sin(j * 2.3)), renk, true, -1.0, true)


func _rotalar_ciz() -> void:
	var simdiki := _simdiki()
	for i in veri.ulkeler.size() - 1:
		var noktalar := PackedVector2Array()
		for k in 41:
			noktalar.append(_rota(i, k / 40.0))
		var bitmis: bool = i < simdiki and not (ucus_kaynak == i and _varis < 0.0)
		if ucus_kaynak == i and _ucus_t >= 0.0:
			# uçuş süren rota: uçağın geçtiği kısım altın
			var son := int(_yumusak(_ucus_t) * 40.0)
			if son >= 1:
				var gecen := noktalar.slice(0, son + 1)
				draw_polyline(gecen, Color(1, 0.85, 0.35, 0.35), 20, true)
				draw_polyline(gecen, Color("f6c33b"), 9, true)
			_kesikli(noktalar.slice(son), Color(1, 1, 1, 0.75), 7)
		elif bitmis:
			draw_polyline(noktalar, Color(1, 0.85, 0.35, 0.35), 20, true)
			draw_polyline(noktalar, Color("f6c33b"), 9, true)
			# rota boyunca akan ışık
			var t := fmod(_zaman * 0.35 + i * 0.3, 1.0)
			draw_circle(_rota(i, t), 9, Color(1, 1, 0.85, 0.9), true, -1.0, true)
		else:
			_kesikli(noktalar, Color(1, 1, 1, 0.7), 7)


func _kesikli(noktalar: PackedVector2Array, renk: Color, kalinlik: float) -> void:
	var dolu := 26.0
	var bos := 18.0
	var kayma := fmod(_zaman * 40.0, dolu + bos)
	var konum := -kayma
	for k in noktalar.size() - 1:
		var a := noktalar[k]
		var b := noktalar[k + 1]
		var boy := a.distance_to(b)
		var s := 0.0
		while s < boy:
			var faz := fposmod(konum + s, dolu + bos)
			var kalan := (dolu - faz) if faz < dolu else (dolu + bos - faz)
			var adim := minf(kalan, boy - s)
			if faz < dolu:
				draw_line(a.lerp(b, s / boy), a.lerp(b, (s + adim) / boy), renk, kalinlik, true)
			s += maxf(adim, 0.5)
		konum += boy


func _isaret_ciz(i: int) -> void:
	var u: Dictionary = veri.ulkeler[i]
	var acik := Harita.ulke_acik(veri, Oyun.ilerleme, i, _hazir)
	var yeni := ucus_kaynak >= 0 and i == ucus_kaynak + 1
	var kapali := not acik or (yeni and _varis < 0.0)
	var tam: bool = Harita.acilis_tamam(veri, Oyun.ilerleme, i, _hazir) and i < veri.ulkeler.size() - 1
	var simdiki: bool = i == _simdiki() and acik and not tam
	var titre: float = sin(_zaman * 50.0) * 8.0 * _salla.get(i, 0.0) / 0.4
	var m := _isaret(i) + Vector2(titre, 0)
	if simdiki and not _ucuyor():
		m.y += -absf(sin(_zaman * 3.0)) * 6.0
	# yerdeki nokta ve sap
	var yer := _yer(i)
	draw_colored_polygon(Cizim.elips(yer, 16, 7), Color(0, 0, 0, 0.3))
	draw_line(yer, m + Vector2(0, ISARET_YARICAP - 4), Color("5a3a22"), 6, true)
	draw_circle(yer, 9, Color(str(u.renk)), true, -1.0, true)
	draw_circle(yer, 9, Color("3b2416"), false, 3.0, true)
	# gölge
	draw_colored_polygon(Cizim.elips(m + Vector2(0, ISARET_YARICAP * 0.75), ISARET_YARICAP * 1.05, ISARET_YARICAP * 0.3), Color(0, 0, 0, 0.3))
	if simdiki:
		var nabiz := 0.5 + 0.5 * sin(_zaman * 4.0)
		draw_circle(m, ISARET_YARICAP + 14 + nabiz * 10, Color(1, 0.95, 0.6, 0.35), true, -1.0, true)
	# tabak
	var kenar := Color("f6c33b") if tam else Color("fdf6e8")
	draw_circle(m, ISARET_YARICAP + 4, Color("3b2416"), true, -1.0, true)
	draw_circle(m, ISARET_YARICAP, kenar, true, -1.0, true)
	draw_circle(m, ISARET_YARICAP * 0.8, Color("efe2c8") if not tam else Color("fbe7a8"), true, -1.0, true)
	var yemek: String = str(u.get("vitrin", u.yemekler[0]))  # ülkeyi tanıtan yemek
	if not kapali or (yeni and _varis >= 0.0):
		Cizim.ciz(self, yemek, m, ISARET_YARICAP * 0.86)
	# gümüş servis kapağı (kilitli ya da yeni açılmak üzere)
	if kapali or (yeni and _varis >= 0.0 and _varis < KAPAK_SURE):
		var kalk := 0.0 if _varis < 0.0 or not yeni else _yumusak(_varis / KAPAK_SURE)
		var renk := Color(1, 1, 1, 1.0 - kalk)
		if i >= _hazir and not yeni:
			renk = Color(0.75, 0.75, 0.78, 1.0)
		if _kapak:
			var ks := _kapak.get_size()
			var w := ISARET_YARICAP * 2.5
			var h := w * ks.y / ks.x
			draw_texture_rect(_kapak, Rect2(m + Vector2(-w * 0.5, -h * 0.62 - kalk * 140.0), Vector2(w, h)), false, renk)
		else:
			draw_circle(m + Vector2(0, -10 - kalk * 140.0), ISARET_YARICAP * 0.9, Color(0.85, 0.86, 0.9, renk.a), true, -1.0, true)
		if kalk <= 0.0:
			_kilit(m + Vector2(ISARET_YARICAP * 0.72, ISARET_YARICAP * 0.45), 1.1)
	if tam:
		# yıldız rozeti
		var y := m + Vector2(ISARET_YARICAP * 0.75, -ISARET_YARICAP * 0.7)
		draw_colored_polygon(_yildiz(y, 30, 13), Color("8a5a12"))
		draw_colored_polygon(_yildiz(y, 25, 11), Color("ffd54a"))
	# isim şeridi
	var s := _serit_alani(i)
	s.position.x += titre
	_kutu(Rect2(s.position + Vector2(0, 6), s.size), Color(0.2, 0.1, 0.03, 0.35), 22)
	_kutu(s, Color(str(u.renk)).darkened(0.1) if acik else Color("7a6e62"), 22, 4, Color("fff3dc"))
	_bayrak(str(u.id), Rect2(s.position + Vector2(14, 14), Vector2(54, 36)))
	_yazi(Vector2(s.get_center().x + 30, s.position.y + 28), str(u.ad), 34, Color.WHITE, 6, Color(0.2, 0.08, 0.03))
	var alt := "Bölüm %d" % _ulasilan(i) if acik else ("Yakında" if i >= _hazir else "Kilitli")
	_yazi(Vector2(s.get_center().x + 30, s.position.y + 60), alt, 24, Color("fff3dc"))


func _yildiz(m: Vector2, dis: float, ic: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + PI * k / 5.0
		p.append(m + Vector2(cos(a), sin(a)) * (dis if k % 2 == 0 else ic))
	return p


func _iz_ciz() -> void:
	for z in _iz:
		var a: float = 1.0 - z[1] / 0.8
		draw_circle(z[0] + Vector2(0, 30), 10 * a + 3, Color(1, 1, 1, 0.45 * a), true, -1.0, true)


func _ucak_ciz() -> void:
	var p := _ucak_konumu()
	var aci := _ucak_acisi()
	var yukseklik := sin(PI * clampf(_ucus_t, 0.0, 1.0)) if _ucuyor() and _ucus_t >= 0.0 else 0.0
	var boy := 130.0 * (1.0 + 0.3 * yukseklik)
	if _ucak:
		var golge := p + Vector2(22, 34) * (1.0 + yukseklik * 1.5)
		draw_set_transform(golge, aci, Vector2.ONE * (0.8 - 0.15 * yukseklik))
		draw_texture_rect(_ucak, Rect2(Vector2(-boy, -boy) * 0.5, Vector2(boy, boy)), false, Color(0, 0, 0, 0.28))
		draw_set_transform(p, aci, Vector2.ONE)
		draw_texture_rect(_ucak, Rect2(Vector2(-boy, -boy) * 0.5, Vector2(boy, boy)), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -40).rotated(aci), p + Vector2(28, 30).rotated(aci), p + Vector2(-28, 30).rotated(aci)]), Color.WHITE)
	# park hâlinde uçağın üstünde şef şapkası kartı yok; yalnızca küçük bir ışık
	if not _ucuyor():
		draw_circle(p + Vector2(0, 70), 6, Color(1, 1, 1, 0.5 + 0.3 * sin(_zaman * 4.0)), true, -1.0, true)


func _afis_ciz() -> void:
	if ucus_kaynak < 0 or _varis < 0.0 or _varis > AFIS_SURE:
		return
	var i := ucus_kaynak + 1
	var u: Dictionary = veri.ulkeler[i]
	var a := clampf(minf(_varis * 3.0, (AFIS_SURE - _varis) * 2.0), 0.0, 1.0)
	var hazir := i < _hazir
	var s := Rect2(size.x * 0.5 - 380, size.y * 0.16, 760, 230)
	_kutu(Rect2(s.position + Vector2(0, 10), s.size), Color(0.2, 0.1, 0.03, 0.35 * a), 48)
	_kutu(s, Color(1, 0.95, 0.86, a), 48, 8, Color(0.56, 0.34, 0.16, a))
	_bayrak(str(u.id), Rect2(s.position + Vector2(40, 64), Vector2(132, 88)))
	_yazi(Vector2(s.get_center().x + 70, s.position.y + 88), ("%s açıldı!" if hazir else "%s yakında!") % u.ad, 60, Color(0.35, 0.22, 0.12, a))
	_yazi(Vector2(s.get_center().x + 70, s.position.y + 160), "Yeni yemekler seni bekliyor" if hazir else "Yemekleri hazırlanıyor", 32, Color(0.56, 0.34, 0.16, a))


func _ust_cubuk() -> void:
	var g := _geri_dugmesi()
	_kutu(g, Color(0.35, 0.22, 0.12, 0.9), 26, 4, Color("fff3dc"))
	var m := g.get_center()
	draw_polyline(PackedVector2Array([m + Vector2(12, -18), m + Vector2(-10, 0), m + Vector2(12, 18)]), Color.WHITE, 8, true)
	var baslik := Rect2(size.x * 0.5 - 250, _ust + 14, 500, 80)
	_kutu(Rect2(baslik.position + Vector2(0, 6), baslik.size), Color(0.2, 0.1, 0.03, 0.35), 40)
	_kutu(baslik, Color("8f5729"), 40, 5, Color("fff3dc"))
	_yazi(baslik.get_center(), "Şefin Dünya Turu", 44, Color.WHITE, 7, Color(0.25, 0.12, 0.05))
	var ar := Rect2(size.x - 230, _ust + 18, 206, 68)
	_kutu(ar, Color(0.35, 0.22, 0.12, 0.9), 34)
	var para := ar.position + Vector2(38, 34)
	draw_circle(para, 27, Color("8a5a12"), true, -1.0, true)
	draw_circle(para, 23, Color("f6c33b"), true, -1.0, true)
	draw_circle(para, 15, Color("e0a422"), true, -1.0, true)
	_yazi(Vector2(ar.position.x + 126, ar.get_center().y), str(Oyun.altin), 40, Color.WHITE, 6, Color(0.25, 0.15, 0.08))


func _oyna_ciz() -> void:
	if _ucuyor():
		return
	var r := _oyna_dugmesi()
	var sira := _simdiki()
	var no := maxi(1, _ulasilan(sira))
	var u: Dictionary = veri.ulkeler[sira]
	_kutu(Rect2(r.position + Vector2(0, 8), r.size), Color(0.2, 0.1, 0.03, 0.4), 48)
	_kutu(r, Color("4caf50"), 48, 7, Color("2e6b31"))
	_yazi(r.get_center() + Vector2(0, -20), "Oyna", 62, Color.WHITE, 8, Color("1e4d21"))
	_yazi(r.get_center() + Vector2(0, 38), "%s  ·  Bölüm %d" % [u.ad, no], 32, Color("eaffea"), 5, Color("1e4d21"))


# --- Yardımcılar --------------------------------------------------------------------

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
	var taban := merkez.y + (_font.get_ascent(boy) - _font.get_descent(boy)) * 0.5
	var p := Vector2(merkez.x - olcu.x * 0.5, taban)
	if kontur > 0:
		draw_string_outline(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, kontur, kontur_renk)
	draw_string(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)


func _kilit(m: Vector2, o: float) -> void:
	draw_circle(m, 22 * o, Color("fff3dc"), true, -1.0, true)
	draw_circle(m, 22 * o, Color("4a4038"), false, 3.0 * o, true)
	draw_arc(m + Vector2(0, -5) * o, 8 * o, PI, TAU, 12, Color("4a4038"), 4 * o, true)
	_kutu(Rect2(m + Vector2(-11, -3) * o, Vector2(22, 17) * o), Color("4a4038"), 4 * o)


func _bayrak(id: String, r: Rect2) -> void:
	HaritaEkrani.bayrak_ciz(self, id, r)
