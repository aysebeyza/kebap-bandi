extends RefCounted
## Dünya turu kuralları: ülkeler sırayla gezilir, her ülkenin bölümleri art arda gelir.
## Bir ülkenin son bölümü bitince sıradaki ülke açılır. Veri: data/ulkeler.json.


static func toplam_bolum(veri: Dictionary) -> int:
	var t := 0
	for u: Dictionary in veri.ulkeler:
		t += int(u.bolum_sayisi)
	return t


## Bölümün ait olduğu ülkenin sırası (0'dan). Tur bittikten sonraki bölümler son ülkede sayılır.
static func ulke_sirasi(veri: Dictionary, bolum: int) -> int:
	var t := 0
	var liste: Array = veri.ulkeler
	for i in liste.size():
		t += int(liste[i].bolum_sayisi)
		if bolum <= t:
			return i
	return liste.size() - 1


static func ulke(veri: Dictionary, bolum: int) -> Dictionary:
	return veri.ulkeler[ulke_sirasi(veri, bolum)]


static func ulke_bul(veri: Dictionary, id: String) -> Dictionary:
	for u: Dictionary in veri.ulkeler:
		if u.id == id:
			return u
	return veri.ulkeler[0]


## Ülkenin ilk bölüm numarası.
static func ilk_bolum(veri: Dictionary, sira: int) -> int:
	var t := 1
	for i in sira:
		t += int(veri.ulkeler[i].bolum_sayisi)
	return t


## Ülkenin son bölüm numarası.
static func son_bolum(veri: Dictionary, sira: int) -> int:
	return ilk_bolum(veri, sira) + int(veri.ulkeler[sira].bolum_sayisi) - 1


## Bölüm, ülkesi içinde kaçıncı (1'den).
static func ulke_ici_sira(veri: Dictionary, bolum: int) -> int:
	return bolum - ilk_bolum(veri, ulke_sirasi(veri, bolum)) + 1


## Ülke açık mı: ilk bölümüne ulaşıldıysa açıktır.
static func ulke_acik(veri: Dictionary, sira: int, ulasilan: int) -> bool:
	return ulasilan >= ilk_bolum(veri, sira)


## Oynanabilecek en büyük bölüm. hazir_ulke: çizimleri hazır olan ilk kaç ülke
## (çizimi olmayan ülke "yakında" sayılır ve onun bölümleri oynanamaz).
static func oynanabilir_son(veri: Dictionary, ulasilan: int, hazir_ulke: int) -> int:
	if hazir_ulke >= veri.ulkeler.size():
		return ulasilan
	return mini(ulasilan, son_bolum(veri, maxi(0, hazir_ulke - 1)) if hazir_ulke > 0 else 0)


## Bu bölüm bitince yeni bir ülke açılıyor mu (bölüm, ülkesinin son bölümü mü).
static func ulke_bitiriyor(veri: Dictionary, bolum: int) -> bool:
	var sira := ulke_sirasi(veri, bolum)
	return sira < veri.ulkeler.size() - 1 and bolum == son_bolum(veri, sira)


## Ülkede bitirilen bölüm sayısı (0..bölüm sayısı). ulasilan: oynanabilecek en büyük bölüm.
static func ulke_ilerleme(veri: Dictionary, sira: int, ulasilan: int) -> int:
	return clampi(ulasilan - ilk_bolum(veri, sira), 0, int(veri.ulkeler[sira].bolum_sayisi))
