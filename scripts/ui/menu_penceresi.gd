extends Control
## Bölüm menüsü penceresi: bölümdeki yemekler ve her birinin malzemeleri. Yeni açılan
## yemekte "YENİ" etiketi. Ülke haritasında (isteğe bağlı "Oyna" düğmesiyle) ve oyunda
## kullanılır. Dokununca kapanır. Kural içermez.

const Cizim = preload("res://scripts/ui/cizim.gd")
const Veri = preload("res://scripts/core/veri.gd")
const Harita = preload("res://scripts/core/harita.gd")
const Uretici = preload("res://scripts/core/uretici.gd")

signal kapandi
signal oyna_istendi

const KAHVE := Color("5a3a22")
const SATIR := 116.0

## Bölüm kimliği (Harita.kimlik).
var kimlik := 1
## Altta "Oyna" düğmesi olsun mu (ülke haritasında sıradaki bölüm için).
var oyna_var := false
## Kilitli bölüm (yalnızca göz atılır).
var kilitli := false
## Öğretici: yemeklerin altında gösterilecek kısa açıklama satırları.
var aciklama: Array = []
## Alttaki düğmenin yazısı (oyna_var iken).
var dugme := "Oyna"

var veri: Dictionary
var _font: Font
var _yemekler: Array = []
var _yeniler: Array = []
var _tarif := {}
var _ad := {}
var _acilis := 0.0


func _ready() -> void:
	veri = Veri.yukle()
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.9
	_font = fv
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for y: Dictionary in veri.yemekler:
		_ad[y.id] = y.ad
	for m: Dictionary in veri.malzemeler:
		_ad[m.id] = m.ad
	var sira := Harita.kimlik_ulke(kimlik)
	var no := Harita.kimlik_no(kimlik)
	var p := Uretici.parametre(veri, kimlik)
	_yemekler = p.yemekler
	_tarif = Uretici.tarifler(veri, p)
	_yeniler = Harita.yeni_yemekler(veri, sira, no)
	# yeni yemekler başta
	_yemekler.sort_custom(func(a, b): return (a in _yeniler) and not (b in _yeniler))
	Ses.cal("sayfa", 1.1, -4.0)


func _process(delta: float) -> void:
	_acilis = minf(1.0, _acilis + delta * 5.0)
	queue_redraw()


func _kart() -> Rect2:
	var h := 230.0 + _yemekler.size() * SATIR + (190.0 if oyna_var else 110.0) + _aciklama_boyu()
	var w := minf(940.0, size.x - 60.0)
	return Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)


func _aciklama_boyu() -> float:
	return 0.0 if aciklama.is_empty() else aciklama.size() * 46.0 + 40.0


func _oyna_alani() -> Rect2:
	var k := _kart()
	return Rect2(k.get_center().x - 260, k.end.y - 160, 520, 124)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if oyna_var and _oyna_alani().has_point(event.position):
			Ses.cal("dugme")
			oyna_istendi.emit()
		else:
			Ses.cal("dugme")
			kapandi.emit()
		queue_free()


func _kutu(r: Rect2, renk: Color, yaricap: float, kenar: int = 0, kenar_renk: Color = Color("3b2416")) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = renk
	sb.set_corner_radius_all(int(yaricap))
	if kenar > 0:
		sb.set_border_width_all(kenar)
		sb.border_color = kenar_renk
	sb.anti_aliasing = true
	draw_style_box(sb, r)


func _yazi(p: Vector2, metin: String, boy: int, renk: Color, ortala := true, kontur: int = 0, kontur_renk: Color = Color("3b2416")) -> float:
	var olcu := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy)
	var q := Vector2(p.x - (olcu.x * 0.5 if ortala else 0.0), p.y + (_font.get_ascent(boy) - _font.get_descent(boy)) * 0.5)
	if kontur > 0:
		draw_string_outline(_font, q, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, kontur, kontur_renk)
	draw_string(_font, q, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
	return olcu.x


func _draw() -> void:
	var a := _acilis
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55 * a))
	var k := _kart()
	var olcek := lerpf(0.85, 1.0, a)
	draw_set_transform(k.get_center() * (1.0 - olcek), 0.0, Vector2(olcek, olcek))
	var sira := Harita.kimlik_ulke(kimlik)
	var u: Dictionary = veri.ulkeler[sira]
	_kutu(Rect2(k.position + Vector2(0, 12), k.size), Color(0.15, 0.08, 0.03, 0.4), 44)
	_kutu(k, Color("fff3dc"), 44, 8, Color("8f5729"))
	# başlık şeridi
	var b := Rect2(k.position + Vector2(40, 34), Vector2(k.size.x - 80, 112))
	_kutu(b, Color(str(u.renk)).darkened(0.1), 30, 5, Color("fff3dc"))
	_yazi(b.get_center() + Vector2(0, -16), "Bölüm %d Menüsü" % Harita.kimlik_no(kimlik), 50, Color.WHITE, true, 7, Color(0.2, 0.08, 0.03))
	_yazi(b.get_center() + Vector2(0, 34), str(u.ad), 28, Color("fff3dc"))
	# yemek satırları
	var y0 := k.position.y + 200.0
	for i in _yemekler.size():
		var yemek: String = _yemekler[i]
		var m := Vector2(k.position.x + 100, y0 + i * SATIR + SATIR * 0.5)
		if i % 2 == 0:
			_kutu(Rect2(k.position.x + 34, m.y - SATIR * 0.5 + 4, k.size.x - 68, SATIR - 8), Color(0.93, 0.85, 0.7, 0.55), 22)
		Cizim.ciz(self, yemek, m, 48.0)
		var ad: String = _ad.get(yemek, yemek)
		var w := _yazi(Vector2(m.x + 66, m.y - 18), ad, 34, KAHVE, false)
		if yemek in _yeniler:
			var e := Rect2(m.x + 78 + w, m.y - 38, 92, 40)
			_kutu(e, Color("e53935"), 20)
			_yazi(e.get_center(), "YENİ", 24, Color.WHITE)
		# malzemeler
		var x := m.x + 66.0
		var tarif: Array = _tarif.get(yemek, [])
		for j in tarif.size():
			var mm := Vector2(x + 30, m.y + 28)
			draw_circle(mm, 31, Color(1, 1, 1, 0.8), true, -1.0, true)
			Cizim.ciz(self, tarif[j], mm, 27.0)
			x += 66.0
			if j < tarif.size() - 1:
				_yazi(Vector2(x + 2, m.y + 28), "+", 30, Color("8f5729"))
				x += 22.0
		# malzeme adları
		var adlar := []
		for t in tarif:
			adlar.append(_ad.get(t, t))
		_yazi(Vector2(x + 18, m.y + 28), " · ".join(adlar), 24, Color("8f5729"), false)
	# öğretici açıklaması
	if not aciklama.is_empty():
		var ay := y0 + _yemekler.size() * SATIR + 20.0
		var ar := Rect2(k.position.x + 34, ay, k.size.x - 68, _aciklama_boyu() - 20.0)
		_kutu(ar, Color("ffe1a8"), 24, 4, Color("e0a13a"))
		for i in aciklama.size():
			_yazi(Vector2(k.get_center().x, ay + 34 + i * 46.0), str(aciklama[i]), 31, KAHVE)
	# alt
	if oyna_var:
		var r := _oyna_alani()
		_kutu(Rect2(r.position + Vector2(0, 8), r.size), Color(0.2, 0.1, 0.03, 0.35), 40)
		_kutu(r, Color("4caf50"), 40, 7, Color("2e6b31"))
		_yazi(r.get_center(), dugme, 60, Color.WHITE, true, 8, Color("1e4d21"))
	else:
		_yazi(Vector2(k.get_center().x, k.end.y - 58), "Kilitli bölüm — kapatmak için dokun" if kilitli else "Kapatmak için dokun", 28, Color("8f5729"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
