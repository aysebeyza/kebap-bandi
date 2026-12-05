extends SceneTree
## Her bölüm için otomatik oyuncunun kazanabildiği ilk denemeyi bulur ve
## data/bolumler.json içine "deneme" olarak yazar. Bölüm verisi değişince çalıştır:
##   godot --headless --path . -s tools/bolum_hazirla.gd

const Veri = preload("res://scripts/core/veri.gd")
const Uretici = preload("res://scripts/core/uretici.gd")


func _init() -> void:
	var veri := Veri.yukle()
	var satirlar := []
	var sorunlu := 0
	for p: Dictionary in veri.bolumler:
		var arama := p.duplicate()
		arama.erase("deneme")
		var sev := Uretici.ara(arama, veri)
		if sev.is_empty():
			sorunlu += 1
			print("ÇÖZÜLEMEDİ: bölüm ", int(p.no))
		else:
			arama["deneme"] = int(sev.deneme)
		for k in arama.keys():
			if arama[k] is float and arama[k] == floorf(arama[k]) and k != "karisiklik" and k != "uclu_oran":
				arama[k] = int(arama[k])
		satirlar.append("  " + JSON.stringify(arama, "", false))
	var f := FileAccess.open("res://data/bolumler.json", FileAccess.WRITE)
	f.store_string("[\n" + ",\n".join(satirlar) + "\n]\n")
	f.close()
	print("BÖLÜMLER HAZIR: %d bölüm, %d sorunlu" % [satirlar.size(), sorunlu])
	quit()
