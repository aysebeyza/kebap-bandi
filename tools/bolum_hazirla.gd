extends SceneTree
## Her ülkenin ilk bolum_egrisi.hazir_bolum bölümü için otomatik oyuncunun kazanabildiği
## ilk denemeyi bulur ve data/bolumler.json içine yazar ({ülke: [deneme, ...]}).
## Daha sonraki bölümler oyunda anında aranır. Eğri ya da menüler değişince çalıştır:
##   godot --headless --path . -s tools/bolum_hazirla.gd [-- <bölüm sayısı> [<ülke,ülke>]]
## Ülke verilirse yalnızca onlar yeniden hesaplanır, diğerleri kayıttan aynen kalır.

const Veri = preload("res://scripts/core/veri.gd")
const Uretici = preload("res://scripts/core/uretici.gd")
const Harita = preload("res://scripts/core/harita.gd")


func _init() -> void:
	var veri := Veri.yukle()
	var eski: Dictionary = veri.bolumler
	veri.bolumler = {}
	var adet := int(veri.denge.bolum_egrisi.hazir_bolum)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		adet = int(args[0])
	var secili: Array = []
	if args.size() > 1:
		secili = args[1].split(",")
	var satirlar := []
	var sorunlu := 0
	var t0 := Time.get_ticks_msec()
	for sira in veri.ulkeler.size():
		var id := str(veri.ulkeler[sira].id)
		if not secili.is_empty() and not (id in secili):
			var kayitli := []
			for n in eski.get(id, []):
				kayitli.append(int(n))
			satirlar.append('  "%s": %s' % [id, JSON.stringify(kayitli)])
			print("%s: kayıttan" % id)
			continue
		var liste := []
		for no in range(1, adet + 1):
			var p := Uretici.parametre(veri, Harita.kimlik(sira, no))
			var sev := Uretici.ara(p, veri)
			if sev.is_empty():
				sorunlu += 1
				print("ÇÖZÜLEMEDİ: %s %d" % [id, no])
				break  # önbellek kesintisiz olmalı; sonrası oyunda aranır
			liste.append(int(sev.deneme))
		satirlar.append('  "%s": %s' % [id, JSON.stringify(liste)])
		print("%s: %d bölüm (%d sn)" % [id, liste.size(), (Time.get_ticks_msec() - t0) / 1000])
	var f := FileAccess.open("res://data/bolumler.json", FileAccess.WRITE)
	f.store_string("{\n" + ",\n".join(satirlar) + "\n}\n")
	f.close()
	print("BÖLÜMLER HAZIR: %d ülke, %d sorunlu" % [satirlar.size(), sorunlu])
	quit()
