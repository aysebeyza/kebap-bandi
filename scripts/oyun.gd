extends Node
## Otomatik yüklenen düğüm (Oyun): oyuncunun kalıcı durumunu (ülke ilerlemesi, altın) tutar ve kaydeder.

const Veri = preload("res://scripts/core/veri.gd")
const Ekonomi = preload("res://scripts/core/ekonomi.gd")
const Harita = preload("res://scripts/core/harita.gd")

const YOL := "user://kayit.dat"

signal altin_degisti(altin: int)

## Kalıcı durum: {"ilerleme": {ülke id: ulaşılan bölüm}, "altin": int, ...}. Kayıt bu sözlüğün kendisidir.
var durum := {}
## data/denge.json → "ekonomi"
var ekonomi: Dictionary
## Başsız çalıştırmada ve --kayitsiz argümanıyla oyuncunun kaydına dokunulmaz.
var kayit_acik := true


func _ready() -> void:
	ekonomi = Veri.yukle().denge.ekonomi
	kayit_acik = DisplayServer.get_name() != "headless" and not ("--kayitsiz" in OS.get_cmdline_user_args())
	if kayit_acik and FileAccess.file_exists(YOL):
		var f := FileAccess.open(YOL, FileAccess.READ)
		var v = f.get_var()
		if v is Dictionary:
			durum = v
	if not (durum.get("ilerleme") is Dictionary):
		# eski kayıt: tek sıralı "bolum" numarası
		durum["ilerleme"] = Harita.eski_kayittan(Veri.yukle(), maxi(1, int(durum.get("bolum", 1))))
	durum.erase("bolum")
	Ekonomi.kur(durum, ekonomi)


## {ülke id: ulaşılan bölüm}. Kurallar scripts/core/harita.gd.
var ilerleme: Dictionary:
	get:
		return durum.ilerleme
	set(deger):
		durum.ilerleme = deger


var altin: int:
	get:
		return int(durum.altin)


func altin_ekle(miktar: int) -> void:
	Ekonomi.ekle(durum, miktar)
	altin_degisti.emit(altin)
	kaydet()


## Harcanan altın sonrası (çekirdek düşürdükten sonra) gösterge ve kayıt için.
func altin_harcandi() -> void:
	altin_degisti.emit(altin)
	kaydet()


func kaydet() -> void:
	if not kayit_acik:
		return
	var f := FileAccess.open(YOL, FileAccess.WRITE)
	f.store_var(durum)


## Oyunu baştan başlatır: ilerleme, altın ve öğreticiler silinir; ses ayarları kalır.
func sifirla() -> void:
	var yeni := {}
	for anahtar in ["efekt_acik", "muzik_acik"]:
		if durum.has(anahtar):
			yeni[anahtar] = durum[anahtar]
	yeni["ilerleme"] = Harita.eski_kayittan(Veri.yukle(), 1)
	Ekonomi.kur(yeni, ekonomi)
	durum = yeni
	altin_degisti.emit(altin)
	kaydet()
