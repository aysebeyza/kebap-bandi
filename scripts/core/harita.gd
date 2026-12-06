extends RefCounted
## Dünya turu kuralları. Her ülkenin kendi bölüm sırası vardır ve sınırsız sürer.
## Bir ülkede "acilis_bolumu" kadar bölüm bitince sıradaki ülke açılır; eski ülkede
## oynamaya devam edilir. Ülkenin yemekleri bölüm ilerledikçe birer birer açılır.
##
## İlerleme sözlüğü (kayıtta): {ülke id: ulaşılan bölüm (oynanabilecek en büyük)}.
## Bölüm kimliği tek tamsayıdır: ülke sırası * KAT + ülke içi bölüm no.

const KAT := 100000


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


# --- Yemekler ----------------------------------------------------------------------
## Ülkenin yemekleri sırayla açılır: ulkeler.json → yemek_bolumu[i], yemekler[i]'nin
## ilk göründüğü bölüm.

static func yemek_bolumu(veri: Dictionary, sira: int, yemek: String) -> int:
	var u: Dictionary = veri.ulkeler[sira]
	var i := (u.yemekler as Array).find(yemek)
	return int(u.yemek_bolumu[i]) if i >= 0 else 1 << 30


## Bu bölüme kadar açılmış yemekler (açılış sırasıyla).
static func acik_yemekler(veri: Dictionary, sira: int, no: int) -> Array:
	var u: Dictionary = veri.ulkeler[sira]
	var liste := []
	for i in (u.yemekler as Array).size():
		if int(u.yemek_bolumu[i]) <= no:
			liste.append(u.yemekler[i])
	return liste


## Bu bölümde ilk kez çıkan yemekler (1. bölümdeki başlangıç yemekleri sayılmaz).
static func yeni_yemekler(veri: Dictionary, sira: int, no: int) -> Array:
	var u: Dictionary = veri.ulkeler[sira]
	var liste := []
	if no <= 1:
		return liste
	for i in (u.yemekler as Array).size():
		if int(u.yemek_bolumu[i]) == no:
			liste.append(u.yemekler[i])
	return liste


## Bu bölümden sonra açılacak ilk yemek: {"yemek": id, "bolum": n}; yoksa boş.
static func sonraki_yemek(veri: Dictionary, sira: int, no: int) -> Dictionary:
	var u: Dictionary = veri.ulkeler[sira]
	var en := {}
	for i in (u.yemekler as Array).size():
		var b := int(u.yemek_bolumu[i])
		if b > no and (en.is_empty() or b < int(en.bolum)):
			en = {"yemek": str(u.yemekler[i]), "bolum": b}
	return en


## Önceki yemeğin açıldığı bölüm (ilerleme çubuğunun başı).
static func onceki_yemek_bolumu(veri: Dictionary, sira: int, no: int) -> int:
	var u: Dictionary = veri.ulkeler[sira]
	var en := 1
	for b in u.yemek_bolumu:
		if int(b) <= no:
			en = maxi(en, int(b))
	return en


## Hediye bölümü mü (data/denge.json → bolum_egrisi.hediye_aralik). Hediye içeriği ileride.
static func hediye_bolumu(veri: Dictionary, no: int) -> bool:
	return no % int(veri.denge.bolum_egrisi.hediye_aralik) == 0
