extends RefCounted
## Aufträge für Vulkan, Drachenwelt und Finale. Eigene Liste und eigene Daten (daten_feuer.tres), damit mehrere
## Sitzungen gleichzeitig backen können. Aufruf: shaders/hintergrund/werkzeug/backen_feuer.sh [Namensanfang,...]

const HUEGEL := "res://shaders/hintergrund/werkzeug/huegel_feuer.gdshader"
const DINGE := "res://shaders/hintergrund/werkzeug/dinge_feuer.gdshader"
const PERIODE := 2048.0

enum { VULKAN, NADELN, KRISTALLBERG, SCHWEBEFELS, KRISTALLE, PILZ, SKELETT, LUTSCHER, ZUCKERSTANGE, TORTE, BALLON,
		TOERTCHEN }


static func alle() -> Array:
	var a := []
	# ---- Vulkan: Grate aus Basaltsäulen, vorne dicker
	a.append(streifen("vulkan_huegel_fern", 0, {"saat": 31, "anzahl": 8, "top": Vector2(-20, 78), "rx": Vector2(130, 210),
			"abfall": Vector2(110, 160), "unten": 320.0, "dichte": 1.5, "zelle": 21.34}))
	a.append(streifen("vulkan_huegel_mitte", 0, {"saat": 32, "anzahl": 8, "top": Vector2(10, 92), "rx": Vector2(130, 220),
			"abfall": Vector2(110, 170), "unten": 260.0, "dichte": 2.0, "zelle": 28.05}))
	a.append(streifen("vulkan_huegel_nah", 0, {"saat": 33, "anzahl": 7, "top": Vector2(-5, 72), "rx": Vector2(150, 240),
			"abfall": Vector2(90, 140), "unten": 200.0, "dichte": 2.0, "zelle": 36.57}))
	for i in 3:
		a.append(ding("vulkan_%d" % (i + 1), VULKAN, 100.0 + i, Vector4(-190, -8, 380, 250), 1.8, "vulkan_fern"))
		a.append(ding("nadeln_%d" % (i + 1), NADELN, 110.0 + i, Vector4(-42, -4, 84, 92), 3.0, "vulkan_deko"))
	# ---- Drachenwelt: zerklüfteter Fels mit Kristallnestern
	a.append(streifen("drache_huegel_fern", 1, {"saat": 41, "anzahl": 8, "top": Vector2(-30, 74), "rx": Vector2(150, 250),
			"abfall": Vector2(90, 150), "unten": 320.0, "dichte": 1.5}))
	a.append(streifen("drache_huegel_mitte", 1, {"saat": 42, "anzahl": 8, "top": Vector2(10, 84), "rx": Vector2(140, 240),
			"abfall": Vector2(80, 140), "unten": 260.0, "dichte": 2.0}))
	a.append(streifen("drache_huegel_nah", 1, {"saat": 43, "anzahl": 8, "top": Vector2(0, 70), "rx": Vector2(130, 220),
			"abfall": Vector2(70, 120), "unten": 200.0, "dichte": 2.0}))
	for i in 3:
		a.append(ding("kristallberg_%d" % (i + 1), KRISTALLBERG, 120.0 + i, Vector4(-150, -8, 300, 262), 1.8, "drache_fern"))
		a.append(ding("schwebefels_%d" % (i + 1), SCHWEBEFELS, 130.0 + i, Vector4(-86, -106, 172, 170), 2.0, "drache_fern"))
		a.append(ding("kristalle_%d" % (i + 1), KRISTALLE, 140.0 + i, Vector4(-40, -4, 80, 62), 3.0, "drache_deko"))
		a.append(ding("pilz_%d" % (i + 1), PILZ, 150.0 + i, Vector4(-36, -3, 72, 56), 3.0, "drache_deko"))
	a.append(ding("skelett", SKELETT, 160.0, Vector4(-222, -6, 448, 190), 2.0, "drache_fern"))
	# ---- Finale: Torten mit Sahnehaube
	a.append(streifen("finale_huegel_fern", 2, {"saat": 51, "anzahl": 9, "top": Vector2(-35, 72), "rx": Vector2(120, 200),
			"rz": Vector2(90, 120), "unten": 320.0, "dichte": 1.5}))
	a.append(streifen("finale_huegel_mitte", 2, {"saat": 52, "anzahl": 9, "top": Vector2(0, 84), "rx": Vector2(120, 200),
			"rz": Vector2(90, 120), "unten": 260.0, "dichte": 2.0}))
	a.append(streifen("finale_huegel_nah", 2, {"saat": 53, "anzahl": 9, "top": Vector2(-10, 66), "rx": Vector2(125, 200),
			"rz": Vector2(90, 120), "unten": 200.0, "dichte": 2.0}))
	for i in 3:
		a.append(ding("lutscher_%d" % (i + 1), LUTSCHER, 170.0 + i, Vector4(-30, -4, 60, 134), 2.6, "finale_deko"))
	a.append(ding("zuckerstange", ZUCKERSTANGE, 173.0, Vector4(-8, -4, 46, 90), 3.0, "finale_deko"))
	a.append(ding("toertchen", TOERTCHEN, 174.0, Vector4(-26, -3, 52, 78), 3.0, "finale_deko"))
	a.append(ding("ballon", BALLON, 175.0, Vector4(-24, -66, 48, 116), 2.6, "finale_deko"))
	a.append(ding("riesentorte", TORTE, 176.0, Vector4(-130, -6, 260, 262), 2.0, "finale_fern"))
	return a


static func ding(name: String, art: int, saat: float, welt: Vector4, dichte: float, atlas: String) -> Dictionary:
	return {
		"name": name, "shader": DINGE, "atlas": atlas, "dichte": dichte, "kachel": 256,
		"groesse": Vector2i(int(welt.z * dichte), int(welt.w * dichte)), "welt": welt,
		"fuss": Vector2(-welt.x / welt.z, 1.0 + welt.y / welt.w),
		"params": {"art": art, "saat": saat, "neigung": 0.12, "unterproben": 3, "schritte": 220, "sicherheit": 0.75},
	}


static func streifen(name: String, stil: int, o: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = o.saat
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var unten: float = o.unten
	var top: Vector2 = o.top
	var rx: Vector2 = o.rx
	var rz: Vector2 = o.get("rz", Vector2(90, 150))
	var ab: Vector2 = o.get("abfall", Vector2(100, 150))
	var anzahl: int = o.anzahl
	# hinten die Silhouette, davor zwei niedrigere Reihen: Tiefe und Überschneidungen
	for reihe in 3:
		var n := anzahl if reihe == 0 else anzahl + reihe
		var tiefer: float = [0.0, 74.0, 150.0][reihe]
		for i in n:
			a.append(Vector4((i + rng.randf_range(-0.28, 0.28) + 0.5 * reihe) * PERIODE / n,
					[-130.0, -20.0, 90.0][reihe] + rng.randf_range(-20.0, 20.0),
					rng.randf_range(top.x, top.y) * (1.0 if reihe == 0 else 0.6) - tiefer, rng.randf()))
			b.append(Vector4(rng.randf_range(rx.x, rx.y), rng.randf_range(rz.x, rz.y), rng.randf_range(ab.x, ab.y), rng.randf()))
	var oben := top.y + 34.0
	var dichte: float = o.dichte
	return {
		"name": name, "shader": HUEGEL, "profil": true, "kachel": 256,
		"groesse": Vector2i(int(PERIODE * dichte), int((oben + unten) * dichte)),
		"welt": Vector4(0.0, -unten, PERIODE, oben + unten),
		"params": {"stil": stil, "huegel_a": a, "huegel_b": b, "huegel_anzahl": a.size(), "periode": PERIODE,
				# Säulen brauchen eine ganze Zahl je Streifen, sonst passt die Naht nicht
				"zelle": PERIODE / roundf(PERIODE / o.get("zelle", 32.0)), "unten": -unten - 30.0,
				"neigung": 0.16, "saat": float(o.saat), "unterproben": 2, "schritte": 420, "sicherheit": 0.7},
	}
