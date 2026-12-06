extends RefCounted
## Dünya turu kuralları. Her ülkenin kendi bölüm sırası vardır ve sınırsız sürer.
## Bir ülkede "acilis_bolumu" kadar bölüm bitince sıradaki ülke açılır; eski ülkede
## oynamaya devam edilir. Bölümler menülere ayrılır (data/denge.json → bolum_egrisi.menu_boyu):
## ülkenin menüleri sırayla gelir, sonra "Şefin karışık menüsü"; döngü sürer.
##
## İlerleme sözlüğü (kayıtta): {ülke id: ulaşılan bölüm (oynanabilecek en büyük)}.
## Bölüm kimliği tek tamsayıdır: ülke sırası * KAT + ülke içi bölüm no.

const KAT := 100000
const KARISIK_AD := "Şefin Karışık Menüsü"


static func kimlik(sira: int, no: int) -> int:
	return sira * KAT + no


static func kimlik_ulke(k: int) -> int:
	return k / KAT


static func kimlik_no(k: int) -> int:
	return k % KAT


static func ulke_bul(veri: Dictionary, id: String) -> Dictionary:
	for u: Dictionary in veri.ulkeler:
		if u.id == id:
			return u
	return veri.ulkeler[0]


static func ulke_sira_bul(veri: Dictionary, id: String) -> int:
	for i in veri.ulkeler.size():
		if veri.ulkeler[i].id == id:
			return i
	return 0


## Sıradaki ülkeyi açmak için bitirilecek bölüm sayısı.
static func acilis(veri: Dictionary, sira: int) -> int:
	return int(veri.ulkeler[sira].acilis_bolumu)


static func _ham(veri: Dictionary, ilerleme: Dictionary, sira: int) -> int:
	return int(ilerleme.get(str(veri.ulkeler[sira].id), 1 if sira == 0 else 0))


## Ülke açık mı. hazir: çizimleri hazır olan ilk kaç ülke (gerisi "yakında", oynanamaz).
static func ulke_acik(veri: Dictionary, ilerleme: Dictionary, sira: int, hazir: int) -> bool:
	if sira < 0 or sira >= mini(hazir, veri.ulkeler.size()):
		return false
	return sira == 0 or _ham(veri, ilerleme, sira - 1) > acilis(veri, sira - 1)


## Ülkede ulaşılan (oynanabilecek en büyük) bölüm; 0 = ülke kapalı.
static func ulasilan(veri: Dictionary, ilerleme: Dictionary, sira: int, hazir: int) -> int:
	if not ulke_acik(veri, ilerleme, sira, hazir):
		return 0
	return maxi(1, _ham(veri, ilerleme, sira))


## Ülkede bitirilen bölüm sayısı.
static func bitirilen(veri: Dictionary, ilerleme: Dictionary, sira: int, hazir: int) -> int:
	return maxi(0, ulasilan(veri, ilerleme, sira, hazir) - 1)


## Sıradaki ülkeyi açan bölümler bitti mi.
static func acilis_tamam(veri: Dictionary, ilerleme: Dictionary, sira: int, hazir: int) -> bool:
	return bitirilen(veri, ilerleme, sira, hazir) >= acilis(veri, sira)


## Oyuncunun en son açtığı (en ileri) ülke.
static func simdiki_ulke(veri: Dictionary, ilerleme: Dictionary, hazir: int) -> int:
	var s := 0
	for i in veri.ulkeler.size():
		if ulke_acik(veri, ilerleme, i, hazir):
			s = i
	return s


## Bölüm kazanılınca ilerlemeyi yazar. Bu kazanç yeni bir ülke açtıysa true.
static func ilerle(veri: Dictionary, ilerleme: Dictionary, k: int) -> bool:
	var sira := kimlik_ulke(k)
	var no := kimlik_no(k)
	var id := str(veri.ulkeler[sira].id)
	var once := _ham(veri, ilerleme, sira)
	if no + 1 <= once:
		return false
	ilerleme[id] = no + 1
	return sira < veri.ulkeler.size() - 1 and once <= acilis(veri, sira) and no + 1 > acilis(veri, sira)


## Eski kayıttaki tek sıralı bölüm numarasından (her ülke acilis_bolumu kadar) ilerleme sözlüğü.
static func eski_kayittan(veri: Dictionary, bolum: int) -> Dictionary:
	var sonuc := {}
	var bas := 1
	for i in veri.ulkeler.size():
		var n := acilis(veri, i)
		var son: bool = i == veri.ulkeler.size() - 1
		if bolum >= bas:
			sonuc[str(veri.ulkeler[i].id)] = bolum - bas + 1 if (bolum < bas + n or son) else n + 1
		bas += n
	if sonuc.is_empty():
		sonuc[str(veri.ulkeler[0].id)] = 1
	return sonuc


# --- Menüler -----------------------------------------------------------------------

static func menu_boyu(veri: Dictionary) -> int:
	return int(veri.denge.bolum_egrisi.menu_boyu)


## Bölümün menü döngüsündeki yeri: {"sira": kaçıncı menü (0'dan, sınırsız), "yer": menü
## içinde kaçıncı bölüm (0'dan), "menu": ülkenin menü listesindeki indeks (listede yoksa
## karışık menü = menü sayısı), "tur": döngü turu}.
static func menu_yeri(veri: Dictionary, sira: int, no: int) -> Dictionary:
	var boy := menu_boyu(veri)
	var m := (no - 1) / boy
	var adet: int = (veri.ulkeler[sira].menuler as Array).size()
	return {"sira": m, "yer": (no - 1) % boy, "menu": m % (adet + 1), "tur": m / (adet + 1)}


## Bölümün menüsü: {"ad": String, "yemekler": Array, "karisik": bool}.
static func menu(veri: Dictionary, sira: int, no: int) -> Dictionary:
	var u: Dictionary = veri.ulkeler[sira]
	var y := menu_yeri(veri, sira, no)
	var liste: Array = u.menuler
	if int(y.menu) < liste.size():
		var m: Dictionary = liste[y.menu]
		return {"ad": str(m.ad), "yemekler": m.yemekler, "karisik": false}
	return {"ad": KARISIK_AD, "yemekler": u.yemekler, "karisik": true}


## Menünün ilk bölümü mü (yeni menü başlıyor).
static func menu_basi(veri: Dictionary, no: int) -> bool:
	return (no - 1) % menu_boyu(veri) == 0
