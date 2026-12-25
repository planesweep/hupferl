extends RefCounted
## Was der Erzeuger rechnet. Jeder Auftrag: name, shader, groesse (Pixel), welt (x, y unten, Breite, Höhe
## in Spielpixeln), params (Shader-Werte), optional atlas, fuss (Ankerpunkt 0..1), profil.

const WOLKE := "res://shaders/hintergrund/werkzeug/wolke.gdshader"
const HUEGEL := "res://shaders/hintergrund/werkzeug/huegel.gdshader"
const STRUKTUR := "res://shaders/hintergrund/werkzeug/struktur.gdshader"
const DINGE := "res://shaders/hintergrund/werkzeug/dinge.gdshader"

## Arten im Dinge-Shader
enum { BAUM, BAUM_KAHL, BLUME, TURM, MUEHLE, FLUEGEL, VOGEL, FLEDERMAUS, FALTER, DRACHE, BURG, TANNE, SCHNEEMANN, FISCH, WAL,
		KORALLE, HIRNKORALLE, FAECHER, SEETANG, INSEL, BALLON }

const PERIODE := 2048.0   # Breite eines Hügelstreifens in Spielpixeln (wiederholt sich nahtlos)


static func alle() -> Array:
	var a := []
	a.append({"name": "struktur", "shader": STRUKTUR, "groesse": Vector2i(512, 512), "welt": Vector4(0, 0, 512, 512)})
	a.append_array(wolken())
	a.append_array(huegel_wiese())
	a.append_array(dinge_wiese())
	a.append_array(tiere())
	a.append_array(burgen())
	a.append_array(schnee())
	a.append_array(wasser())
	a.append_array(wolkenland())
	return a


# ---------------------------------------------------------------- Schnee

## Weiche Schneehügel (glatter als Filz, mehr Glanz), Berge mit Schneekappen, Tannen, Schneemann
static func schnee() -> Array:
	var a := [
		huegel_streifen("schnee_huegel_fern", {"saat": 21, "anzahl": 8, "top_min": -30.0, "top_max": 80.0,
				"rx": Vector2(200, 320), "unten": 320.0, "dichte": 1.5, "beulen_staerke": 0.05, "glanz": 0.55}),
		huegel_streifen("schnee_huegel_mitte", {"saat": 22, "anzahl": 9, "top_min": 15.0, "top_max": 95.0,
				"rx": Vector2(170, 280), "unten": 260.0, "dichte": 2.0, "beulen_staerke": 0.05, "glanz": 0.55}),
		huegel_streifen("schnee_huegel_nah", {"saat": 23, "anzahl": 10, "top_min": 10.0, "top_max": 80.0,
				"rx": Vector2(150, 250), "unten": 200.0, "dichte": 2.0, "beulen_staerke": 0.05, "glanz": 0.55}),
		huegel_streifen("schnee_berge", {"saat": 24, "anzahl": 8, "top_min": 95.0, "top_max": 185.0,
				"rx": Vector2(110, 170), "unten": 140.0, "dichte": 1.5, "form": 1, "schnee_ab": 60.0,
				"beulen_staerke": 0.08, "vorne": 4, "verschmelzen": 40.0}),
	]
	for i in 3:
		a.append(ding("tanne_%d" % (i + 1), TANNE, 80.0 + i, Vector4(-34, -4, 68, 96), 3.0, "schnee_deko"))
	a.append(ding("schneemann", SCHNEEMANN, 85.0, Vector4(-22, -3, 44, 76), 3.0, "schnee_deko"))
	return a


## Tiere in drei Flügelstellungen (oben, Mitte, unten) und die Burg der Endgegner
static func tiere() -> Array:
	var a := []
	var stellungen := [1.0, 0.1, -0.9]
	for i in 3:
		var f := {"fluegel_stand": stellungen[i], "neigung": 0.0, "sicherheit": 0.6, "schritte": 220}
		a.append(ding("vogel_%d" % (i + 1), VOGEL, 60.0, Vector4(-15, -12, 30, 26), 4.0, "tiere", f))
		a.append(ding("fledermaus_%d" % (i + 1), FLEDERMAUS, 61.0, Vector4(-26, -14, 52, 30), 4.0, "tiere", f))
		a.append(ding("falter_%d" % (i + 1), FALTER, 62.0, Vector4(-12, -10, 24, 22), 4.0, "tiere", f))
		a.append(ding("drache_%d" % (i + 1), DRACHE, 63.0, Vector4(-36, -36, 70, 76), 3.0, "tiere", f))
	for e: Dictionary in a:
		e.fuss = Vector2(0.5, 0.5)
	return a


## Burg der Endgegner, eine Fassung je Welt (gleiche Grundform, andere Anbauten)
static func burgen() -> Array:
	var a := []
	var welten := ["wiese", "schnee", "wasser", "wolken", "vulkan", "drache", "finale"]
	for i in welten.size():
		var hoch := 196.0 + (26.0 if i == 3 else (34.0 if i == 5 else 0.0))
		a.append(ding("burg_" + welten[i], BURG, 70.0 + i, Vector4(-118, -6, 236, hoch + 8.0), 1.6, "burgen",
				{"neigung": 0.1, "variante": i}))
	return a


## Ein Ding: welt = Vector4(links, unten, Breite, Höhe) in Spielpixeln, der Fußpunkt (0, 0) steht auf dem Boden.
static func ding(name: String, art: int, saat: float, welt: Vector4, dichte: float, atlas: String,
		extra: Dictionary = {}) -> Dictionary:
	var params := {"art": art, "saat": saat, "neigung": 0.12, "unterproben": 3}
	params.merge(extra, true)
	return {
		"name": name, "shader": DINGE, "atlas": atlas, "dichte": dichte,
		"groesse": Vector2i(int(welt.z * dichte), int(welt.w * dichte)),
		"welt": welt,
		"fuss": Vector2(-welt.x / welt.z, 1.0 + welt.y / welt.w),
		"params": params,
	}


static func dinge_wiese() -> Array:
	var a := []
	for i in 4:
		a.append(ding("baum_%d" % (i + 1), BAUM, 10.0 + i, Vector4(-30, -4, 60, 80), 3.0, "wiese_deko"))
	for i in 3:
		a.append(ding("baum_kahl_%d" % (i + 1), BAUM_KAHL, 20.0 + i, Vector4(-42, -4, 84, 110), 2.5, "wiese_deko"))
	for i in 3:
		a.append(ding("blume_%d" % (i + 1), BLUME, 30.0 + i, Vector4(-9, -3, 18, 26), 4.0, "wiese_deko"))
	for i in 4:
		a.append(ding("turm_%d" % (i + 1), TURM, 40.0 + i, Vector4(-52, -4, 104, 222), 1.6, "wiese_fern",
				{"umwickeln": 0.25}))
	a.append(ding("muehle", MUEHLE, 50.0, Vector4(-28, -3, 56, 96), 2.4, "wiese_fern"))
	a.append(ding("fluegel", FLUEGEL, 51.0, Vector4(-64, -64, 128, 128), 2.4, "wiese_fern", {"neigung": 0.0}))
	return a


# ---------------------------------------------------------------- Wolken

## Watte-Wolken: Kugeln auf einer flachen Unterseite, oben dicker. Dichte 2 Bildpixel je Spielpixel.
static func wolken() -> Array:
	var a := []
	# Breite, Höhe der Kuppel, Anzahl Kugeln
	# 1-6 Haufenwolken (hoch und bauschig), 7-9 flache Bänke für den Horizont
	var formen := [
		[220.0, 110.0, 7], [170.0, 100.0, 6], [260.0, 120.0, 8], [150.0, 95.0, 5],
		[200.0, 125.0, 7], [240.0, 105.0, 8], [420.0, 70.0, 16], [340.0, 60.0, 13], [480.0, 80.0, 18],
	]
	for i in formen.size():
		var f: Array = formen[i]
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + i * 77
		var breite: float = f[0]
		var kuppel: float = f[1]
		var n: int = f[2]
		var puffs := PackedVector4Array()
		# untere Reihe: kleinere Kugeln auf der flachen Unterseite
		var rb := breite / (n * 0.9)
		for k in n:
			var u := (k + 0.5) / n
			var x := (u - 0.5) * (breite - rb * 1.2) + rng.randf_range(-4.0, 4.0)
			var r := rb * rng.randf_range(0.75, 1.0) * lerpf(0.8, 1.15, sin(u * PI))
			puffs.append(Vector4(x, r * 0.55, rng.randf_range(-10.0, 10.0), r))
		# obere Reihe: wenige große Bäusche, die die Silhouette bilden
		var oben := clampi(int(breite / 85.0), 2, 5)
		for k in oben:
			var u := (k + rng.randf_range(0.25, 0.75)) / oben
			var form := sin(u * PI)
			var x := (u - 0.5) * breite * 0.72
			var r := kuppel * rng.randf_range(0.36, 0.5) * lerpf(0.7, 1.0, form)
			puffs.append(Vector4(x, kuppel - r - rng.randf_range(0.0, 14.0) - (1.0 - form) * kuppel * 0.35,
					rng.randf_range(-6.0, 10.0), r))
		var hoehe := kuppel * 1.25 + 30.0
		var b := breite + 70.0
		a.append({
			"name": "wolke_%d" % (i + 1), "shader": WOLKE, "atlas": "wolken",
			"groesse": Vector2i(int(b * 2.0), int(hoehe * 2.0)),
			"welt": Vector4(-b * 0.5, -22.0, b, hoehe),
			"fuss": Vector2(0.5, 0.5), "dichte": 2.0,
			"params": {"puffs": puffs, "puff_anzahl": puffs.size(), "unterkante": -6.0, "saat": float(i)},
		})
	return a


# ---------------------------------------------------------------- Hügel

## Streifen aus Buckeln. o: Einstellungen (siehe Standardwerte unten).
static func huegel_streifen(name: String, o: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = o.get("saat", 1)
	var anzahl: int = o.get("anzahl", 10)
	var top_min: float = o.get("top_min", 20.0)
	var top_max: float = o.get("top_max", 100.0)
	var rx: Vector2 = o.get("rx", Vector2(140, 240))
	var rz: Vector2 = o.get("rz", Vector2(90, 150))
	var unten: float = o.get("unten", 320.0)
	var dichte: float = o.get("dichte", 2.0)
	var vorne: int = o.get("vorne", 5)
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var tief := -unten - 40.0   # Mittelpunkte unter dem Bildrand: kein Buckel schwebt
	# hintere Reihe: groß und hoch, bildet die Silhouette
	for i in anzahl:
		var x := (i + rng.randf_range(-0.25, 0.25)) * PERIODE / anzahl
		var top := rng.randf_range(top_min, top_max)
		var hx := rng.randf_range(rx.x, rx.y)
		var cy := tief + rng.randf_range(0.0, 60.0)
		a.append(Vector4(x, cy, rng.randf_range(-140.0, -60.0), rng.randf()))
		b.append(Vector4(hx, top - cy, rng.randf_range(rz.x, rz.y), 0.0))
	# vordere Reihe: niedriger, gibt Mulden und Überschneidungen
	for i in vorne:
		var x := (i + rng.randf_range(0.2, 0.8)) * PERIODE / vorne
		var top := rng.randf_range(top_min - unten * 0.45, top_min - unten * 0.15)
		var hx := rng.randf_range(rx.x * 0.7, rx.y * 0.9)
		var cy := tief + rng.randf_range(0.0, 40.0)
		a.append(Vector4(x, cy, rng.randf_range(10.0, 70.0), rng.randf()))
		b.append(Vector4(hx, top - cy, rng.randf_range(rz.x, rz.y) * 0.8, 0.0))
	var oben := top_max + 24.0
	return {
		"name": name, "shader": HUEGEL, "profil": true,
		"groesse": Vector2i(int(PERIODE * dichte), int((oben + unten) * dichte)),
		"welt": Vector4(0.0, -unten, PERIODE, oben + unten),
		"params": {
			"huegel_a": a, "huegel_b": b, "huegel_anzahl": a.size(), "periode": PERIODE,
			"boden_y": o.get("boden", -unten - 30.0), "verschmelzen": o.get("verschmelzen", 50.0),
			"beulen": o.get("beulen", 64.0), "beulen_staerke": o.get("beulen_staerke", 0.12),
			"neigung": o.get("neigung", 0.12), "saat": float(o.get("saat", 1)), "unterproben": 3,
			"form": o.get("form", 0), "schnee_ab": o.get("schnee_ab", 100000.0), "risse": o.get("risse", 0.0),
			"glanz": o.get("glanz", 0.35),
		},
	}


static func huegel_wiese() -> Array:
	return [
		huegel_streifen("wiese_huegel_fern", {"saat": 11, "anzahl": 9, "top_min": -40.0, "top_max": 75.0,
				"rx": Vector2(180, 300), "unten": 320.0, "dichte": 1.5}),
		huegel_streifen("wiese_huegel_mitte", {"saat": 12, "anzahl": 10, "top_min": 20.0, "top_max": 90.0,
				"rx": Vector2(150, 260), "unten": 260.0, "dichte": 2.0}),
		huegel_streifen("wiese_huegel_nah", {"saat": 13, "anzahl": 11, "top_min": 10.0, "top_max": 80.0,
				"rx": Vector2(130, 230), "unten": 200.0, "dichte": 2.0}),
	]


# ---------------------------------------------------------------- Wasser

## Meeresboden aus Sand-Filz, ferne Felsriffe, Korallen, Seetang, Fische und ein Wal (keine Quallen: die sind Gegner)
static func wasser() -> Array:
	var a := [
		huegel_streifen("wasser_huegel_fern", {"saat": 31, "anzahl": 8, "top_min": -40.0, "top_max": 70.0,
				"rx": Vector2(200, 320), "unten": 320.0, "dichte": 1.5, "beulen_staerke": 0.1}),
		huegel_streifen("wasser_huegel_mitte", {"saat": 32, "anzahl": 9, "top_min": 10.0, "top_max": 85.0,
				"rx": Vector2(170, 280), "unten": 260.0, "dichte": 2.0, "beulen_staerke": 0.1}),
		huegel_streifen("wasser_huegel_nah", {"saat": 33, "anzahl": 10, "top_min": 5.0, "top_max": 70.0,
				"rx": Vector2(150, 250), "unten": 200.0, "dichte": 2.0, "beulen_staerke": 0.1}),
		huegel_streifen("wasser_riff", {"saat": 34, "anzahl": 9, "top_min": 70.0, "top_max": 170.0,
				"rx": Vector2(60, 120), "unten": 140.0, "dichte": 1.5, "form": 1, "beulen_staerke": 0.2,
				"vorne": 5, "verschmelzen": 30.0}),
	]
	var stand := [1.0, -1.0]
	for i in 2:
		a.append(ding("fisch_%d" % (i + 1), FISCH, 90.0, Vector4(-24, -11, 42, 22), 4.0, "wasser_tiere",
				{"fluegel_stand": stand[i], "neigung": 0.0}))
	a.append(ding("wal", WAL, 95.0, Vector4(-108, -36, 196, 66), 2.0, "wasser_tiere", {"neigung": 0.0}))
	for e: Dictionary in a.slice(4):	# Tiere: Mitte als Bezugspunkt
		e.fuss = Vector2(0.5, 0.5)
	for i in 3:
		a.append(ding("koralle_%d" % (i + 1), KORALLE, 100.0 + i, Vector4(-34, -3, 68, 64), 3.0, "wasser_deko"))
	a.append(ding("hirnkoralle", HIRNKORALLE, 104.0, Vector4(-20, -3, 40, 26), 3.0, "wasser_deko"))
	a.append(ding("faecher", FAECHER, 105.0, Vector4(-24, -3, 48, 48), 3.0, "wasser_deko"))
	for i in 2:
		a.append(ding("seetang_%d" % (i + 1), SEETANG, 106.0 + i, Vector4(-24, -3, 48, 128), 2.5, "wasser_deko"))
	return a


# ---------------------------------------------------------------- Wolken

## Wolkenhügel aus runden Bauschen, schwebende Inseln und Heißluftballone
static func wolkenland() -> Array:
	var a := [
		wolken_streifen("wolkenland_huegel_fern", {"saat": 51, "anzahl": 6, "vorne": 3, "top_min": -10.0,
				"top_max": 80.0, "rx": Vector2(220, 300), "unten": 300.0, "dichte": 1.5, "bausch": Vector2(46, 74)}),
		wolken_streifen("wolkenland_huegel_mitte", {"saat": 52, "anzahl": 6, "vorne": 3, "top_min": 0.0,
				"top_max": 70.0, "rx": Vector2(220, 300), "unten": 260.0, "dichte": 2.0, "bausch": Vector2(42, 68)}),
		wolken_streifen("wolkenland_huegel_nah", {"saat": 53, "anzahl": 6, "vorne": 3, "top_min": -10.0,
				"top_max": 55.0, "rx": Vector2(230, 320), "unten": 200.0, "dichte": 2.0, "bausch": Vector2(38, 62)}),
	]
	for i in 3:
		a.append(ding("insel_%d" % (i + 1), INSEL, 120.0 + i, Vector4(-56, -56, 112, 86), 2.5, "wolkenland_deko",
				{"neigung": 0.18}))
	for i in 2:
		a.append(ding("ballon_%d" % (i + 1), BALLON, 125.0 + i, Vector4(-26, -3, 52, 78), 3.0, "wolkenland_deko",
				{"neigung": 0.05}))
	return a


## Wie huegel_streifen, aber auf jedem Buckel sitzen vier runde Bausche (Kugeln) – ergibt Haufenwolken.
## Höchstens 48 Formen: anzahl + vorne Körper, dazu je vier Bausche.
static func wolken_streifen(name: String, o: Dictionary) -> Dictionary:
	o = o.duplicate()
	o["beulen_staerke"] = o.get("beulen_staerke", 0.02)
	o["glanz"] = o.get("glanz", 0.6)
	o["verschmelzen"] = o.get("verschmelzen", 16.0)
	var auftrag := huegel_streifen(name, o)
	var p: Dictionary = auftrag.params
	var a: PackedVector4Array = p.huegel_a
	var b: PackedVector4Array = p.huegel_b
	var rng := RandomNumberGenerator.new()
	rng.seed = int(o.get("saat", 1)) * 31 + 7
	var bausch: Vector2 = o.get("bausch", Vector2(40, 64))
	var koerper := a.size()
	for i in koerper:
		var m: Vector4 = a[i]
		var r: Vector4 = b[i]
		for j in 4:
			# außen tiefer an der Schulter und kleiner, innen groß und hoch
			var t: float = [-0.78, -0.3, 0.22, 0.72][j] + rng.randf_range(-0.1, 0.1)
			var px := m.x + t * r.x
			var py := m.y + r.y * sqrt(maxf(1.0 - t * t, 0.0))
			var rad := rng.randf_range(bausch.x, bausch.y) * lerpf(1.25, 0.7, absf(t)) * rng.randf_range(0.85, 1.1)
			var ton := clampf(m.w + rng.randf_range(-0.3, 0.3), 0.0, 1.0)
			a.append(Vector4(px, py - rad * 0.5, m.z + rng.randf_range(0.0, 30.0), ton))
			b.append(Vector4(rad, rad, rad, 0.0))
	assert(a.size() <= 48, "zu viele Formen im Wolkenstreifen")
	p.huegel_a = a
	p.huegel_b = b
	p.huegel_anzahl = a.size()
	# Bausche ragen über die Körper hinaus: Bild oben höher machen
	var plus := bausch.y * 0.7
	var w: Vector4 = auftrag.welt
	auftrag.welt = Vector4(w.x, w.y, w.z, w.w + plus)
	var dichte: float = o.get("dichte", 2.0)
	auftrag.groesse = Vector2i(auftrag.groesse.x, int(auftrag.welt.w * dichte))
	return auftrag
