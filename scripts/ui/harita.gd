extends Control
## Ülke bölüm haritası: bir ülkenin bölgesi, aşağıdan yukarı kıvrılan sınırsız yol ve
## bölüm taşları. Her menünün başında menü tabelası, menü ortası ve sonunda hediye durur;
## sıradaki ülkeyi açan taşın yanında uçak rozeti. Dünya haritasından ya da menüden açılır.
## Kural içermez; scripts/core/harita.gd çağırır.

const Veri = preload("res://scripts/core/veri.gd")
const Harita = preload("res://scripts/core/harita.gd")
const Cizim = preload("res://scripts/ui/cizim.gd")

## no: bölüm kimliği (Harita.kimlik).
signal bolum_secildi(no: int)
signal menu_istendi

const BOLGE := 2000.0         # bir ülkenin harita yüksekliği
const ARALIK := 130.0         # iki bölüm taşı arası
const MENU_ARA := 170.0       # menüler arasındaki tabela boşluğu
const ILERI := 6              # ulaşılan bölümden sonra gösterilen kilitli taş
const ALT_PAY := 380.0
const KAHVE := Color("5a3a22")

var veri: Dictionary
## Gösterilen ülkenin sırası.
var ulke := 0

var _font: Font
var _kaydirma := 0.0
var _hiz := 0.0
var _surukle := false
var _surukle_mesafe := 0.0
var _zaman := 0.0
var _hazir := 1
var _ust := 0.0


func _ready() -> void:
	veri = Veri.yukle()
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.9
	_font = fv
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_hazir = hazir_ulke_sayisi(veri)
	ulke = clampi(ulke, 0, veri.ulkeler.size() - 1)
	if OS.has_feature("mobile"):
		var g := DisplayServer.get_display_safe_area()
		var p := DisplayServer.window_get_size()
		if p.y > 0:
			_ust = g.position.y * size.y / p.y
	resized.connect(_odakla)
	_odakla.call_deferred()


## Çizimleri tam olan ülkeler (sırayla; ilk eksikte durur).
static func hazir_ulke_sayisi(veri: Dictionary) -> int:
	var sayi := 0
	var tarif := {}
	for y: Dictionary in veri.yemekler:
		tarif[y.id] = y.tarif
	for u: Dictionary in veri.ulkeler:
		var tamam := true
		for y in u.yemekler:
			if Cizim.doku(y) == null:
				tamam = false
			for m in tarif.get(y, []):
				if Cizim.doku(m) == null:
					tamam = false
		if not tamam:
			break
		sayi += 1
	return maxi(1, sayi)


func _ulasilan() -> int:
	return Harita.ulasilan(veri, Oyun.ilerleme, ulke, _hazir)


func _dunya_boyu() -> float:
	return ALT_PAY + (_son() - 1) * ARALIK + _menu_payi(_son()) + 520.0


## Bölümün altındaki menü tabelalarının toplam boşluğu.
func _menu_payi(no: int) -> float:
	return ((no - 1) / Harita.menu_boyu(veri)) * MENU_ARA


func _ilk() -> int:
	return 1


## Gösterilen son taş: ulaşılandan biraz ötesi, en az sıradaki ülkeyi açan bölüm.
func _son() -> int:
	return maxi(_ulasilan() + ILERI, Harita.acilis(veri, ulke) + 1)


## Bölüm taşının konumu (y aşağı doğru artar; ülkenin ilk bölümü en altta).
func _tas_konumu(no: int) -> Vector2:
	var j := no - 1
	var y := _dunya_boyu() - ALT_PAY - j * ARALIK - _menu_payi(no)
	var x := size.x * 0.5 + sin((no - 1) * 0.72) * minf(300.0, size.x * 0.3)
	return Vector2(x, y)


func _odakla() -> void:
	var hedef := _tas_konumu(clampi(_ulasilan(), _ilk(), _son())).y - size.y * 0.55
	_kaydirma = clampf(hedef, 0.0, maxf(0.0, _dunya_boyu() - size.y))


func _process(delta: float) -> void:
	_zaman += delta
	if not _surukle and absf(_hiz) > 1.0:
		_kaydirma += _hiz * delta
		_hiz *= pow(0.04, delta)
	_kaydirma = clampf(_kaydirma, 0.0, maxf(0.0, _dunya_boyu() - size.y))
	queue_redraw()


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
		_kaydirma -= m.relative.y
		_surukle_mesafe += absf(m.relative.y)
		_hiz = -m.velocity.y
		accept_event()


func _dokun(p: Vector2) -> void:
	if _geri_dugmesi().has_point(p):
		Ses.cal("dugme")
		menu_istendi.emit()
		return
	if _oyna_dugmesi().has_point(p):
		Ses.cal("dugme")
		if _ulasilan() > 0:
			bolum_secildi.emit(Harita.kimlik(ulke, _ulasilan()))
		return
	var ulasilan := _ulasilan()
	for no in range(_ilk(), _son() + 1):
		var t := _tas_konumu(no) - Vector2(0, _kaydirma)
		if t.distance_to(p) < 60.0:
			if no <= ulasilan:
				Ses.cal("dugme")
				bolum_secildi.emit(Harita.kimlik(ulke, no))
			else:
				Ses.cal("uyari", 0.8, -8.0)
			return


func _geri_dugmesi() -> Rect2:
	return Rect2(24, _ust + 16, 96, 72)


func _oyna_dugmesi() -> Rect2:
	return Rect2(size.x * 0.5 - 300, size.y - 190, 600, 140)


# --- Çizim -----------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("7ec8e3"))
	var bolge := Rect2(0, -_kaydirma, size.x, _dunya_boyu())
	# bölge resmi yukarı doğru tekrarlanır; her ikinci parça yatay aynalanır ki tekdüze olmasın
	var parca := 0
	var alt := bolge.end.y
	while alt > 0.0:
		if alt - BOLGE < size.y:
			_bolge_ciz(ulke, Rect2(0, alt - BOLGE, size.x, BOLGE), parca % 2 == 1)
		alt -= BOLGE
		parca += 1
	_yol_ciz()
	_isaretler_ciz()
	_taslar_ciz()
	if ulke >= _hazir:
		_yakinda_ciz(ulke, bolge)
	# Ülke şeridi taşların üstünde durur (yapışkan başlık gibi).
	_serit_ciz(ulke, bolge)
	_ust_cubuk()
	_oyna_ciz()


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


func _daire(m: Vector2, r: float, renk: Color) -> void:
	draw_circle(m, r, renk, true, -1.0, true)


func _bolge_ciz(i: int, r: Rect2, ters: bool = false) -> void:
	var u: Dictionary = veri.ulkeler[i]
	var resim := Cizim.doku("harita_" + str(u.id))
	if resim:
		var ts := resim.get_size()
		var o := maxf(r.size.x / ts.x, r.size.y / ts.y)
		var hedef := Rect2(r.position + (r.size - ts * o) * 0.5, ts * o)
		if ters:
			draw_set_transform(Vector2(hedef.get_center().x * 2.0, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(resim, hedef, false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_bolge_kodla(i, r)


## Çizimi olmayan ülke için kodla çizilmiş kara parçası, ağaçlar ve simge yapı.
func _bolge_kodla(i: int, r: Rect2) -> void:
	var u: Dictionary = veri.ulkeler[i]
	var zemin := Color(str(u.zemin))
	var kara := PackedVector2Array()
	var adim := 24
	for k in adim + 1:
		var y := r.position.y + r.size.y * k / adim
		kara.append(Vector2(70 + sin(k * 1.3 + i) * 34, y))
	for k in range(adim, -1, -1):
		var y := r.position.y + r.size.y * k / adim
		kara.append(Vector2(r.size.x - 70 + sin(k * 1.1 + i * 2.0) * 34, y))
	draw_colored_polygon(kara, zemin.lightened(0.25))
	var ic := PackedVector2Array()
	for q in kara:
		ic.append(Vector2(lerpf(q.x, r.size.x * 0.5, 0.06), q.y))
	draw_colored_polygon(ic, zemin)
	# ağaçlar / çalılar
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + i
	for k in 26:
		var p := Vector2(rng.randf_range(110, r.size.x - 110), r.position.y + rng.randf_range(120, r.size.y - 60))
		var yol_x := r.size.x * 0.5 + sin(((r.end.y - p.y - ALT_PAY) / ARALIK) * 0.72) * 300
		if absf(p.x - yol_x) < 120:
			continue
		var b := rng.randf_range(16, 28)
		_daire(p + Vector2(0, b * 0.5), b * 1.05, zemin.darkened(0.35))
		_daire(p, b, Color("5aa33c").lerp(zemin, 0.2))
		_daire(p + Vector2(-b * 0.3, -b * 0.3), b * 0.45, Color(1, 1, 1, 0.18))
	# simge yapı
	# yolun en sağa kıvrıldığı yerin soluna (ya da tersine) koy ki yol üstünden geçmesin
	var en_iyi := 4
	var en_uzak := 0.0
	var ilk := int((_dunya_boyu() - r.end.y) / ARALIK) + 1
	for no in range(ilk + 2, ilk + 12):
		var sapma := absf(sin((no - 1) * 0.72))
		if sapma > en_uzak:
			en_uzak = sapma
			en_iyi = no
	var tas := _tas_konumu(en_iyi) - Vector2(0, _kaydirma)
	var sag := tas.x > r.size.x * 0.5
	_yapi_ciz(str(u.id), Vector2(r.size.x * (0.27 if sag else 0.73), tas.y - 40), 0.75)


func _yapi_ciz(id: String, m: Vector2, o: float) -> void:
	var tas := Color("f3e2c4")
	var golge := Color("c9ad86")
	var kenar := Color("6b4a2a")
	draw_colored_polygon(Cizim.elips(m + Vector2(0, 150 * o), 210 * o, 46 * o), Color(0, 0, 0, 0.15))
	match id:
		"turkiye":
			# kubbe ve minareler
			_kutu(Rect2(m + Vector2(-130, 40) * o, Vector2(260, 110) * o), tas, 10 * o, int(4 * o), kenar)
			Cizim.sekil(self, _yarim_daire(m + Vector2(0, 40) * o, 95 * o), Color("8fb6d9"), 4 * o)
			Cizim.sekil(self, _yarim_daire(m + Vector2(-92, 60) * o, 40 * o), Color("8fb6d9"), 3 * o)
			Cizim.sekil(self, _yarim_daire(m + Vector2(92, 60) * o, 40 * o), Color("8fb6d9"), 3 * o)
			for sx: float in [-170.0, 170.0]:
				_kutu(Rect2(m + Vector2(sx - 12, -150) * o, Vector2(24, 300) * o), tas, 6 * o, int(3 * o), kenar)
				Cizim.sekil(self, PackedVector2Array([m + Vector2(sx - 14, -150) * o, m + Vector2(sx + 14, -150) * o, m + Vector2(sx, -205) * o]), Color("8fb6d9"), 3 * o)
			for k in 5:
				_kutu(Rect2(m + Vector2(-100 + k * 44, 95) * o, Vector2(26, 44) * o), golge, 12 * o)
		"italya":
			# kolezyum
			_kutu(Rect2(m + Vector2(-190, -40) * o, Vector2(380, 190) * o), tas, 30 * o, int(4 * o), kenar)
			for sira in 3:
				for k in 8:
					var p := m + Vector2(-165 + k * 47, -20 + sira * 58) * o
					_kutu(Rect2(p, Vector2(30, 44) * o), golge, 14 * o)
			draw_rect(Rect2(m + Vector2(-190, -40) * o, Vector2(380, 10) * o), kenar)
		"meksika":
			# basamaklı piramit
			for k in 5:
				var w := 360 - k * 64
				_kutu(Rect2(m + Vector2(-w * 0.5, 110 - k * 48) * o, Vector2(w, 50) * o), tas.darkened(k * 0.04), 6 * o, int(3 * o), kenar)
			_kutu(Rect2(m + Vector2(-40, -150) * o, Vector2(80, 60) * o), golge, 6 * o, int(3 * o), kenar)
			draw_rect(Rect2(m + Vector2(-14, -20) * o, Vector2(28, 180) * o), golge)
		"hindistan":
			# beyaz kubbeli saray
			_kutu(Rect2(m + Vector2(-160, 30) * o, Vector2(320, 120) * o), Color("fbf6ee"), 10 * o, int(4 * o), kenar)
			Cizim.sekil(self, _sogan_kubbe(m + Vector2(0, 30) * o, 100 * o), Color("fbf6ee"), 4 * o)
			for sx: float in [-200.0, 200.0]:
				_kutu(Rect2(m + Vector2(sx - 12, -110) * o, Vector2(24, 260) * o), Color("fbf6ee"), 6 * o, int(3 * o), kenar)
				Cizim.sekil(self, _sogan_kubbe(m + Vector2(sx, -110) * o, 22 * o), Color("fbf6ee"), 3 * o)
			_kutu(Rect2(m + Vector2(-36, 70) * o, Vector2(72, 80) * o), golge, 36 * o)
		_:
			Cizim.daire(self, m, 80 * o, tas, 4 * o)


func _yarim_daire(m: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 25:
		var a := PI + PI * k / 24.0
		p.append(m + Vector2(cos(a), sin(a)) * r)
	return p


func _sogan_kubbe(m: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 25:
		var t := float(k) / 24.0
		var a := PI + PI * t
		var y := sin(a) * r * 1.15
		var x := cos(a) * r * (1.0 + 0.25 * sin(PI * t))
		p.append(m + Vector2(x, y))
	p.insert(12, m + Vector2(0, -r * 1.75))
	return p


func _bayrak(id: String, r: Rect2) -> void:
	bayrak_ciz(self, id, r)


## Ülke bayrağı (kodla). Dünya haritası da kullanır.
static func bayrak_ciz(ci: CanvasItem, id: String, r: Rect2) -> void:
	match id:
		"turkiye":
			ci.draw_rect(r, Color("e30a17"))
			var h := r.size.y
			var m := r.position + Vector2(h * 0.62, h * 0.5)
			ci.draw_circle(m, h * 0.25, Color.WHITE, true, -1.0, true)
			ci.draw_circle(m + Vector2(h * 0.0625, 0), h * 0.2, Color("e30a17"), true, -1.0, true)
			var y := PackedVector2Array()
			var ym := m + Vector2(h * 0.34, 0)
			for k in 10:
				var a := TAU * k / 10.0
				var rr := h * (0.125 if k % 2 == 0 else 0.05)
				y.append(ym + Vector2(cos(a), sin(a)) * rr)
			ci.draw_colored_polygon(y, Color.WHITE)
		"italya":
			var w := r.size.x / 3.0
			ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), Color("009246"))
			ci.draw_rect(Rect2(r.position + Vector2(w, 0), Vector2(w, r.size.y)), Color.WHITE)
			ci.draw_rect(Rect2(r.position + Vector2(w * 2, 0), Vector2(w, r.size.y)), Color("ce2b37"))
		"meksika":
			var w := r.size.x / 3.0
			ci.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), Color("006847"))
			ci.draw_rect(Rect2(r.position + Vector2(w, 0), Vector2(w, r.size.y)), Color.WHITE)
			ci.draw_rect(Rect2(r.position + Vector2(w * 2, 0), Vector2(w, r.size.y)), Color("ce1126"))
			ci.draw_circle(r.get_center(), r.size.y * 0.18, Color("8b5a2b"), true, -1.0, true)
		"hindistan":
			var hh := r.size.y / 3.0
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, hh)), Color("ff9933"))
			ci.draw_rect(Rect2(r.position + Vector2(0, hh), Vector2(r.size.x, hh)), Color.WHITE)
			ci.draw_rect(Rect2(r.position + Vector2(0, hh * 2), Vector2(r.size.x, hh)), Color("138808"))
			ci.draw_arc(r.get_center(), hh * 0.4, 0, TAU, 20, Color("000080"), 2.5, true)
		_:
			ci.draw_rect(r, Color.GRAY)
	ci.draw_rect(r, Color("3b2416"), false, 3.0)


func _serit_ciz(i: int, r: Rect2) -> void:
	var u: Dictionary = veri.ulkeler[i]
	# Şerit, bölge görünür kaldıkça üst çubuğun altına yapışır (altınla çakışmaz).
	var y := clampf(_ust + 104, r.position.y + 40, r.end.y - 170)
	var s := Rect2(r.size.x * 0.5 - 330, y, 660, 120)
	_kutu(Rect2(s.position + Vector2(0, 8), s.size), Color(0.2, 0.1, 0.03, 0.35), 40)
	_kutu(s, Color(str(u.renk)).darkened(0.1), 40, 6, Color("fff3dc"))
	_bayrak(str(u.id), Rect2(s.position + Vector2(36, 30), Vector2(96, 64)))
	_yazi(Vector2(s.get_center().x + 50, s.position.y + 48), str(u.ad), 58, Color.WHITE, 8, Color(0.2, 0.08, 0.03))
	var alt: String = u.sehir
	if _ulasilan() > 0:
		alt = "%s  ·  %s" % [u.sehir, Harita.menu(veri, i, _ulasilan()).ad]
	_yazi(Vector2(s.get_center().x + 50, s.position.y + 96), alt, 30, Color("fff3dc"))


func _yol_ciz() -> void:
	var noktalar := PackedVector2Array()
	for no in range(_ilk(), _son() + 1):
		var p := _tas_konumu(no) - Vector2(0, _kaydirma)
		noktalar.append(p)
	if noktalar.size() < 2:
		return
	var yumusak := PackedVector2Array()
	for k in noktalar.size() - 1:
		var a := noktalar[maxi(0, k - 1)]
		var b := noktalar[k]
		var c := noktalar[k + 1]
		var d := noktalar[mini(noktalar.size() - 1, k + 2)]
		for s in 8:
			var t := s / 8.0
			var t2 := t * t
			var t3 := t2 * t
			yumusak.append(0.5 * ((2.0 * b) + (-a + c) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t2 + (-a + 3.0 * b - 3.0 * c + d) * t3))
	yumusak.append(noktalar[noktalar.size() - 1])
	draw_polyline(yumusak, Color("6b4426"), 46, true)
	draw_polyline(yumusak, Color("e8c48a"), 34, true)
	for k in range(0, yumusak.size(), 2):
		_daire(yumusak[k], 4, Color(1, 1, 1, 0.55))


func _taslar_ciz() -> void:
	var ulasilan := _ulasilan()
	for no in range(_ilk(), _son() + 1):
		var p := _tas_konumu(no) - Vector2(0, _kaydirma)
		if p.y < -100 or p.y > size.y + 100:
			continue
		if no < ulasilan:
			_daire(p + Vector2(0, 7), 47, Color(0.2, 0.1, 0.03, 0.35))
			_daire(p, 47, Color("8a5a12"))
			_daire(p, 41, Color("f6c33b"))
			_daire(p + Vector2(0, 8), 33, Color("e0a422"))
			_yazi(p, str(no), 36, Color.WHITE, 6, Color("6b3e0a"))
			_daire(p + Vector2(30, -30), 15, Color("2e7d32"))
			draw_polyline(PackedVector2Array([p + Vector2(23, -30), p + Vector2(28, -24), p + Vector2(37, -36)]), Color.WHITE, 4, true)
		elif no == ulasilan:
			var nabiz := 0.5 + 0.5 * sin(_zaman * 4.0)
			_daire(p, 66 + nabiz * 8, Color(1, 1, 1, 0.35))
			_daire(p + Vector2(0, 8), 57, Color(0.2, 0.1, 0.03, 0.35))
			_daire(p, 57, Color("3b2416"))
			_daire(p, 51, Color("4caf50"))
			_daire(p + Vector2(0, 9), 42, Color("3d8f40"))
			_yazi(p, str(no), 44, Color.WHITE, 7, Color("1e4d21"))
			var usta := Cizim.doku("usta_" + str(veri.ulkeler[ulke].id))
			if usta == null:
				usta = Cizim.doku("usta")
			var b := 150.0
			var y := p.y - 150 - sin(_zaman * 3.0) * 8
			if usta:
				draw_texture_rect(usta, Rect2(Vector2(p.x - b * 0.5, y - b * 0.5), Vector2(b, b)), false)
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 14, y + 62), Vector2(p.x + 14, y + 62), Vector2(p.x, y + 84)]), Color("fff3dc"))
		else:
			_daire(p + Vector2(0, 6), 42, Color(0.2, 0.1, 0.03, 0.3))
			_daire(p, 42, Color("6e6255"))
			_daire(p, 36, Color("a89a8a"))
			_kilit(p, 1.0)


## Menü tabelaları, hediyeler ve sıradaki ülkeyi açan bölümün uçak rozeti.
func _isaretler_ciz() -> void:
	var boy := Harita.menu_boyu(veri)
	var ulasilan := _ulasilan()
	var hediye := Cizim.doku("hediye")
	for no in range(_ilk(), _son() + 1):
		var p := _tas_konumu(no) - Vector2(0, _kaydirma)
		if p.y < -260 or p.y > size.y + 160:
			continue
		var sag := p.x < size.x * 0.5   # işaret yolun boş tarafına
		var yan := Vector2(230 if sag else -230, 0)
		if Harita.menu_basi(veri, no):
			# menü tabelası: önceki taşla bu taş arasındaki boşlukta, yolun üstünde
			var m := Harita.menu(veri, ulke, no)
			var alt_y := (_tas_konumu(no - 1).y - _kaydirma) if no > 1 else p.y + 230.0
			var orta := Vector2(size.x * 0.5, (alt_y + p.y) * 0.5)
			var t := Rect2(orta - Vector2(270, 62), Vector2(540, 124))
			for dx: float in [-200.0, 200.0]:
				draw_line(orta + Vector2(dx, 40), orta + Vector2(dx, 90), Color("6b4426"), 10)
			_kutu(Rect2(t.position + Vector2(0, 7), t.size), Color(0.2, 0.1, 0.03, 0.35), 26)
			_kutu(t, Color("fff3dc"), 26, 6, Color("8f5729"))
			_yazi(t.position + Vector2(270, 32), ("Menü: " if no > 1 else "") + str(m.ad), 32, KAHVE)
			var liste: Array = m.yemekler
			var n := mini(liste.size(), 8)
			var ara := minf(62.0, 480.0 / n)
			for k in n:
				Cizim.ciz(self, liste[k], t.position + Vector2(270 + (k - (n - 1) * 0.5) * ara, 86), 26.0)
		elif (no % boy) == 0 or (no % boy) == boy / 2:
			if hediye:
				var acik := no < ulasilan
				var zip := absf(sin(_zaman * 3.0 + no)) * 6.0 if not acik and no <= ulasilan + boy else 0.0
				draw_texture_rect(hediye, Rect2(p + yan * 0.62 - Vector2(40, 52 + zip), Vector2(80, 80)), false,
					Color(1, 1, 1, 0.45) if acik else Color.WHITE)
		if no == Harita.acilis(veri, ulke) and ulke < veri.ulkeler.size() - 1:
			var ucak := Cizim.doku("ucak")
			var q := p + yan * 0.75 + Vector2(0, -20)
			_kutu(Rect2(q - Vector2(96, 34), Vector2(192, 68)), Color(str(veri.ulkeler[ulke + 1].renk)).darkened(0.1), 34, 4, Color("fff3dc"))
			if ucak:
				draw_set_transform(q + Vector2(-62, 0), PI * 0.5, Vector2.ONE)
				draw_texture_rect(ucak, Rect2(-24, -24, 48, 48), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_yazi(q + Vector2(22, 0), str(veri.ulkeler[ulke + 1].ad), 26, Color.WHITE, 5, Color(0.2, 0.08, 0.03))


func _kilit(m: Vector2, o: float) -> void:
	draw_arc(m + Vector2(0, -6) * o, 11 * o, PI, TAU, 12, Color("4a4038"), 5 * o, true)
	_kutu(Rect2(m + Vector2(-15, -4) * o, Vector2(30, 24) * o), Color("4a4038"), 5 * o)
	_daire(m + Vector2(0, 7) * o, 4 * o, Color("a89a8a"))


func _yakinda_ciz(i: int, r: Rect2) -> void:
	draw_rect(r, Color(0.1, 0.06, 0.04, 0.55))
	var m := Vector2(r.size.x * 0.5, r.position.y + r.size.y * 0.5)
	var s := Rect2(m - Vector2(240, 80), Vector2(480, 160))
	_kutu(s, Color("fff3dc"), 40, 6, Color("8f5729"))
	_kilit(m + Vector2(-150, 0), 2.0)
	_yazi(m + Vector2(40, -22), "Yakında", 54, KAHVE)
	_yazi(m + Vector2(40, 34), "%s yolda!" % veri.ulkeler[i].ad, 30, Color("8f5729"))


func _ust_cubuk() -> void:
	var g := _geri_dugmesi()
	_kutu(g, Color(0.35, 0.22, 0.12, 0.9), 26, 4, Color("fff3dc"))
	var m := g.get_center()
	draw_polyline(PackedVector2Array([m + Vector2(12, -18), m + Vector2(-10, 0), m + Vector2(12, 18)]), Color.WHITE, 8, true)
	var ar := Rect2(size.x * 0.5 - 110, _ust + 18, 220, 68)
	_kutu(ar, Color(0.35, 0.22, 0.12, 0.9), 34)
	var para := ar.position + Vector2(38, 34)
	_daire(para, 27, Color("8a5a12"))
	_daire(para, 23, Color("f6c33b"))
	_daire(para, 15, Color("e0a422"))
	_yazi(Vector2(ar.position.x + 132, ar.get_center().y), str(Oyun.altin), 42, Color.WHITE, 6, Color(0.25, 0.15, 0.08))


func _oyna_ciz() -> void:
	var r := _oyna_dugmesi()
	_kutu(Rect2(r.position + Vector2(0, 8), r.size), Color(0.2, 0.1, 0.03, 0.4), 44)
	_kutu(r, Color("4caf50"), 44, 7, Color("2e6b31"))
	var no := _ulasilan()
	var metin := "Oyna  —  Bölüm %d" % no if no > 0 else "Kilitli"
	_yazi(r.get_center(), metin, 54, Color.WHITE, 8, Color("1e4d21"))

