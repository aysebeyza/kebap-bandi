extends RefCounted
## data/ altındaki JSON dosyalarını tek sözlükte toplar.

const DOSYALAR := ["ulkeler", "yemekler", "malzemeler", "denge", "bolumler"]


static func yukle() -> Dictionary:
	var v := {}
	for ad: String in DOSYALAR:
		var f := FileAccess.open("res://data/%s.json" % ad, FileAccess.READ)
		v[ad] = JSON.parse_string(f.get_as_text())
	return v


## {yemek: [malzeme, ...]}
static func tarifler(v: Dictionary) -> Dictionary:
	var t := {}
	for y: Dictionary in v.yemekler:
		var liste := []
		for m in y.tarif:
			liste.append(str(m))
		t[str(y.id)] = liste
	return t
