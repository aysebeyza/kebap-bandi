extends Control
## Dünya haritasına giriş: şefin tarif kitabı açılır, sayfalar çevrilir, sayfalarda dünya
## haritası belirir ve harita ekranı doldurur. Dokununca atlanır. Kural içermez.

const Cizim = preload("res://scripts/ui/cizim.gd")

signal bitti

## Zaman çizelgesi (saniye)
const BELIR := 0.55
const KAPAK_BAS := 0.7
const KAPAK_SURE := 0.8
const SAYFA_BAS := 1.6
const SAYFA_SURE := 0.3
const SAYFA_SAYISI := 3
const HARITA_BAS := 2.55
const YAKLAS_BAS := 3.0
const YAKLAS_SURE := 0.7

var _t := 0.0
var _font: Font
var _kapak: Texture2D
var _acik: Texture2D
var _dunya: Texture2D
var _bitti := false
var _ses_kapak := false
var _ses_sayfa := 0
var _isiltilar := []


func _ready() -> void:
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.9
	_font = fv
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_kapak = Cizim.doku("kitap_kapak")
	_acik = Cizim.doku("kitap_acik")
	_dunya = Cizim.doku("dunya")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 36:
		_isiltilar.append([rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(0, TAU), rng.randf_range(4, 10)])
	if _kapak == null or _acik == null:
		_bitir.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	if not _ses_kapak and _t >= KAPAK_BAS:
		_ses_kapak = true
		Ses.cal("sayfa", 0.7)
	if _ses_sayfa < SAYFA_SAYISI and _t >= SAYFA_BAS + _ses_sayfa * SAYFA_SURE:
		_ses_sayfa += 1
		Ses.cal("sayfa", 1.0 + _ses_sayfa * 0.08, -3.0)
	if _t >= YAKLAS_BAS + YAKLAS_SURE:
		_bitir()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		_bitir()


func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit()


# --- Yerleşim -----------------------------------------------------------------------
# Açık kitabın boyu; tüm çizim kitap merkezine göre (0,0) yapılır.

func _kitap_boyu() -> Vector2:
	var w := minf(size.x * 0.94, 1040.0)
	var oran := _acik.get_size().y / _acik.get_size().x
	return Vector2(w, w * oran)


## Sayfaların (haritanın çizileceği) alanı, kitap merkezine göre.
func _sayfa_alani(b: Vector2) -> Rect2:
	return Rect2(-b.x * 0.455, -b.y * 0.43, b.x * 0.91, b.y * 0.8)


static func _yumusak(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _geri_sekme(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3) + c * pow(x - 1.0, 2)


# --- Çizim --------------------------------------------------------------------------

func _draw() -> void:
	_zemin()
	if _acik == null or _kapak == null:
		return
	var b := _kitap_boyu()
	var merkez := Vector2(size.x * 0.5, size.y * 0.46)
	var belir := _geri_sekme(_t / BELIR)
	var kapak_u := _yumusak((_t - KAPAK_BAS) / KAPAK_SURE)
	# Kapalıyken kapak ortada dursun; açılırken sırt ortaya kayar.
	var kayma := Vector2(-b.x * 0.25 * (1.0 - kapak_u), 0)
	# Sona doğru sayfalara yaklaş: harita ekranı doldurur.
	var yaklas := _yumusak((_t - YAKLAS_BAS) / YAKLAS_SURE)
	var sayfa := _sayfa_alani(b)
	var hedef_olcek := maxf(size.x / sayfa.size.x, size.y * 0.8 / sayfa.size.y)
	var olcek := lerpf(1.0, hedef_olcek, yaklas) * lerpf(0.6, 1.0, belir)
	var odak := sayfa.get_center() * yaklas
	draw_set_transform(merkez + kayma - odak * olcek, 0.0, Vector2(olcek, olcek))
	var kitap_alfa := 1.0 - _yumusak((_t - YAKLAS_BAS - 0.25) / (YAKLAS_SURE - 0.25))
	# gölge
	draw_colored_polygon(Cizim.elips(Vector2(b.x * 0.25 * (1.0 - kapak_u), b.y * 0.52), b.x * 0.5 * (0.55 + 0.45 * kapak_u), b.y * 0.07), Color(0, 0, 0, 0.35 * kitap_alfa))
	var sol := Rect2(-b.x * 0.5, -b.y * 0.5, b.x * 0.5, b.y)
	var sag := Rect2(0, -b.y * 0.5, b.x * 0.5, b.y)
	var ts := _acik.get_size()
	var sol_kaynak := Rect2(0, 0, ts.x * 0.5, ts.y)
	var sag_kaynak := Rect2(ts.x * 0.5, 0, ts.x * 0.5, ts.y)
	var beyaz := Color(1, 1, 1, kitap_alfa)
	if kapak_u <= 0.0:
		# kapalı kitap: yalnızca kapak
		draw_texture_rect(_kapak, sag, false, beyaz)
	else:
		# sağ sayfa her zaman altta; sol yarı kapak geçtikten sonra görünür
		draw_texture_rect_region(_acik, sag, sag_kaynak, beyaz)
		var aci := PI * kapak_u
		if aci < PI * 0.5:
			var w := sag.size.x * cos(aci)
			_golge_serit(Rect2(w, sag.position.y, sag.size.x - w, sag.size.y), 0.35 * sin(aci) * kitap_alfa)
			draw_texture_rect(_kapak, Rect2(0, sag.position.y, w, sag.size.y), false, Color(1, 1, 1, kitap_alfa).darkened(0.35 * sin(aci)))
		else:
			var w := sol.size.x * -cos(aci)
			draw_texture_rect_region(_acik, Rect2(-w, sol.position.y, w, sol.size.y), sol_kaynak, Color(1, 1, 1, kitap_alfa).darkened(0.3 * sin(aci)))
		# sayfa çevirmeleri
		for k in SAYFA_SAYISI:
			var u := _yumusak((_t - SAYFA_BAS - k * SAYFA_SURE) / SAYFA_SURE)
			if u <= 0.0 or u >= 1.0:
				continue
			var a := PI * u
			var ic := Rect2(sag.position + Vector2(0, sag.size.y * 0.04), sag.size * Vector2(0.94, 0.9))
			var ic_kaynak := Rect2(sag_kaynak.position + Vector2(0, ts.y * 0.04), sag_kaynak.size * Vector2(0.94, 0.9))
			if a < PI * 0.5:
				var w := ic.size.x * cos(a)
				draw_texture_rect_region(_acik, Rect2(0, ic.position.y, w, ic.size.y), ic_kaynak, Color(1, 1, 1, kitap_alfa).darkened(0.25 * sin(a)))
			else:
				var w := ic.size.x * -cos(a)
				var sol_ic := Rect2(Vector2(ts.x * 0.5 - ic_kaynak.size.x, ic_kaynak.position.y), ic_kaynak.size)
				draw_texture_rect_region(_acik, Rect2(-w, ic.position.y, w, ic.size.y), sol_ic, Color(1, 1, 1, kitap_alfa).darkened(0.25 * sin(a)))
		# sayfalarda dünya haritası belirir
		var harita_alfa := _yumusak((_t - HARITA_BAS) / 0.45)
		if _dunya and harita_alfa > 0.0:
			var renk := Color(1, 0.96, 0.88, harita_alfa * lerpf(0.85, 1.0, yaklas))
			draw_texture_rect(_dunya, sayfa, false, renk)
			# sırt gölgesi kitapla birlikte kaybolur
			_golge_serit(Rect2(-b.x * 0.03, sayfa.position.y, b.x * 0.06, sayfa.size.y), 0.25 * kitap_alfa * harita_alfa)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_isilti_ciz(merkez, b, kapak_u, yaklas)
	_yazilar(merkez, b, yaklas)
	# sonda koyulaşır; dünya haritası aynı renkten açılır
	var karar := _yumusak((_t - (YAKLAS_BAS + YAKLAS_SURE - 0.3)) / 0.3)
	if karar > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.23, 0.14, 0.09, karar))


func _zemin() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("3b2416"))
	var m := Vector2(size.x * 0.5, size.y * 0.46)
	for k in 8:
		var r := size.y * (0.55 - k * 0.06)
		draw_circle(m, r, Color(0.95, 0.65, 0.3, 0.05), true, -1.0, true)
	# ahşap masa çizgileri
	for k in 14:
		var y := size.y * (0.04 + k * 0.075)
		draw_line(Vector2(0, y), Vector2(size.x, y + 6), Color(0, 0, 0, 0.12), 3.0, true)


func _golge_serit(r: Rect2, alfa: float) -> void:
	if r.size.x <= 0.5 or alfa <= 0.0:
		return
	var renkler := PackedColorArray([Color(0, 0, 0, alfa), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, alfa)])
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), renkler)


func _isilti_ciz(merkez: Vector2, b: Vector2, kapak_u: float, yaklas: float) -> void:
	var guc := clampf(kapak_u * 2.0, 0.0, 1.0) * (1.0 - yaklas)
	if guc <= 0.0:
		return
	for p: Array in _isiltilar:
		var faz: float = p[2] + _t * 3.0
		var pos := merkez + Vector2(p[0] * b.x * 0.6, p[1] * b.y * 0.7 - fmod(_t * 40.0 + p[2] * 30.0, 80.0))
		var r: float = p[3] * (0.6 + 0.4 * sin(faz))
		var renk := Color(1, 0.85, 0.4, 0.8 * guc * (0.5 + 0.5 * sin(faz)))
		draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r * 2), pos + Vector2(r * 0.5, 0), pos + Vector2(0, r * 2), pos + Vector2(-r * 0.5, 0)]), renk)
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-r * 2, 0), pos + Vector2(0, r * 0.5), pos + Vector2(r * 2, 0), pos + Vector2(0, -r * 0.5)]), renk)


func _yazilar(merkez: Vector2, b: Vector2, yaklas: float) -> void:
	var a := _yumusak((_t - 0.3) / 0.5) * (1.0 - clampf(yaklas * 3.0, 0.0, 1.0))
	if a <= 0.0:
		return
	_yazi(Vector2(size.x * 0.5, merkez.y - b.y * 0.5 - 150), "Şefin Dünya Turu", 72, Color(1, 0.95, 0.82, a), 10, Color(0.25, 0.12, 0.05, a))
	_yazi(Vector2(size.x * 0.5, merkez.y - b.y * 0.5 - 75), "Tarif defteri açılıyor...", 34, Color(1, 0.85, 0.6, a * 0.9))
	_yazi(Vector2(size.x * 0.5, size.y - 120), "Geçmek için dokun", 30, Color(1, 0.9, 0.75, a * 0.6))


func _yazi(m: Vector2, metin: String, boy: int, renk: Color, kontur: int = 0, kontur_renk: Color = Color.BLACK) -> void:
	var olcu := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy)
	var p := Vector2(m.x - olcu.x * 0.5, m.y + (_font.get_ascent(boy) - _font.get_descent(boy)) * 0.5)
	if kontur > 0:
		draw_string_outline(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, kontur, kontur_renk)
	draw_string(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
