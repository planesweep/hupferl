extends RefCounted
## Gelenke und Bewegungen der vier Spielfiguren und der Bewohner (art 4 Hase, 5 Maus, 6 Maulwurf, 7 Yeti, 8 Frosch, 9 Igel, 10 Schwein).
## pose() liefert die 32 Werte "j" für held.gdshaderinc:
##   0 Rumpf (xyz, w = Streckung)   1 Rumpf-Drehung      2 Kopf   3 Kopf-Drehung
##   4/5 Hand links/rechts          6/7 Fuß links/rechts (w = Kippen)
##   8-12 Schwanz                   13 Lid zu, Mund auf, Blick x, Blick y
##   14 Tuchknoten  15 Tuchende (w = Flattern)   16 Ohren, Ohren gegengleich, frohe Augen, Brauen
##   20/21 Strickzeug, Helm, Holzschwert (siehe bewohner_teile.gdshaderinc)

const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")


## Blickwinkel je Bewegung: im Lauf mehr von der Seite, damit man die Schritte sieht
const WINKEL := {"stehen": 0.74, "blinzeln": 0.74, "gehen": 0.92, "rennen": 1.02, "sprung": 0.86, "landen": 0.82,
		"schwimmen": 1.05, "tanzen": 0.45, "wurf": 0.95, "schweben": 0.62, "winken": 0.42, "gag": 0.55, "aua": 0.55,
		"klatsch": 1.05, "platt": 0.50, "pups": 1.12, "drehen": 0.88, "drehen_lauf": 1.02, "drehen_luft": 0.86, "drehen_wasser": 1.05, "drehen_flug": 0.74,
		"graben": 0.55, "husten": 0.80, "kuscheln": 0.45, "niesen": 1.05, "verstecken": 0.62, "werfen": 0.50}
## Welchen Tanz tanzen die Bewohner? 0 Disco, 1 Pirouette, 2 Bauch-Wackeln, 3 Hüpfen (Spielfiguren: ihre eigene Nummer)
const TANZ := {4: 0, 5: 1, 6: 3, 7: 2, 8: 3, 9: 0, 10: 1}
## Umdrehen im Flug-Level: Leo und Panti stehen, Pandi sitzt und mampft, Wuffi fliegt wie ein Superhund
const FLUG_POSE := [["stehen", 0], ["stehen", 0], ["gag", 8], ["schwimmen", 0]]


static func winkel(art: int, anim: String, i: int) -> float:
	if not anim.begins_with("drehen"):
		return WINKEL[anim]
	return (WINKEL[FLUG_POSE[art][0]] if anim == "drehen_flug" else WINKEL[anim]) * Drehung.ANTEIL[i]


static func pose(art: int, anim: String, i: int) -> PackedVector4Array:
	# Umdrehen: bekannte Bewegung als Grundlage, dazu geht der Kopf voraus und Arme und Schwanz schwingen nach
	var dt := -1.0
	var bremse := false
	if anim.begins_with("drehen"):
		dt = Drehung.mitte(i)
		match anim:
			"drehen":
				anim = "gehen"
				i = i * 2
			"drehen_lauf":
				anim = "rennen"
				bremse = true
			"drehen_luft":
				anim = "sprung"
				i = 2
			"drehen_wasser":
				anim = "schwimmen"
			"drehen_flug":
				anim = FLUG_POSE[art][0]
				i += FLUG_POSE[art][1]
	var n: int = FigurAnim.HELD[anim].n if FigurAnim.HELD.has(anim) else FigurAnim.BEWOHNER_EXTRA[FigurAnim.BEWOHNER_NAMEN[art - 4]][anim].n
	var f := float(i) / float(n)          # für Schleifen
	var k := float(i) / maxf(1.0, n - 1)  # für einmalige Abläufe
	var a := TAU * f

	var rumpf := Vector3(0, 0.66, 0)
	var streck := 1.0
	var rd := Vector3.ZERO
	var kopf := Vector3(0, 0.72, 0.05)    # relativ zum Rumpf
	var kd := Vector3.ZERO
	var hl := Vector3(0.40, -0.13, 0.17)  # Hände relativ zum Rumpf
	var hr := Vector3(-0.40, -0.13, 0.17)
	var fl := Vector4(0.19, 0.115, 0.02, 0)
	var fr := Vector4(-0.19, 0.115, 0.02, 0)
	var lid := 0.0
	var mund := 0.0
	var blick := Vector2(-0.06, 0.02)
	var ohr := 0.0
	var ohr2 := 0.0
	var froh := 0.0
	var braue := 0.0
	var wedel := sin(a) * 0.5
	var schweif := 0.0        # Schwanz weht nach hinten/oben
	var wind := 0.10          # Tuch weht nach hinten
	var flatter := a
	var schwindel := 0.0
	var schielen := 0.0
	var dreh := 0.0           # Drehung um die eigene Achse
	var bambus := Vector4.ZERO
	var bambus_r := Vector3.UP
	var helm := 0.0           # Igel: 1 = Helm über die Augen gerutscht
	var helm_kipp := 0.0
	var schwert := Vector3(-0.30, 1.0, 0.35)
	var klapper := 0.0        # Yeti: Nadeln

	match anim:
		"stehen", "blinzeln":
			var atem := sin(a)
			rumpf.y += 0.010 * atem
			streck = 1.0 + 0.020 * atem
			kopf.y += 0.012 * sin(a - 0.5)
			kd = Vector3(0.02 * sin(a - 0.4), 0.05 * sin(a), 0.025 * sin(a))
			hl += Vector3(0.012 * atem, 0.015 * atem, 0)
			hr += Vector3(-0.012 * atem, 0.015 * atem, 0)
			ohr = 0.05 * sin(a - 0.9)
			mund = 0.42
			if anim == "blinzeln":
				lid = [0, 0, 0, 0.55, 1.0, 1.0, 0.45, 0, 0, 0, 0, 0][i]
			if art == 3:
				wedel = sin(a * 3.0)
		"gehen", "rennen":
			var r := anim == "rennen"
			var weit := 0.52 if r else 0.30
			var hoch := 0.30 if r else 0.15
			for s in 2:
				var b := a + PI * s
				var z := cos(b) * weit
				var y := maxf(0.0, -sin(b)) * hoch
				var kipp := (0.55 if r else 0.35) * maxf(0.0, -sin(b - 0.7)) - (0.35 if r else 0.25) * maxf(0.0, cos(b)) * maxf(0.0, -sin(b + 0.6))
				var fuss := Vector4(0.17 if s == 0 else -0.17, 0.115 + y, z + (-0.04 if r else 0.0), kipp)
				if s == 0:
					fl = fuss
				else:
					fr = fuss
			var hub := absf(sin(a + 0.3))
			rumpf.y += (0.085 if r else 0.035) * hub - (0.03 if r else 0.012)
			streck = 1.0 + (0.05 if r else 0.025) * cos(2.0 * a + 0.6)
			rd = Vector3(0.30 if r else 0.10, 0.16 * cos(a) * (1.0 if r else 0.7), 0.05 * sin(a))
			kopf = Vector3(0.0, 0.68, 0.14 if r else 0.08)
			kopf.y += 0.022 * sin(2.0 * a - 0.9) * (1.6 if r else 1.0)
			kd = Vector3(-0.04 if r else 0.0, -0.08 * cos(a), 0.04 * sin(a))
			var arm := 0.36 if r else 0.22
			hl = Vector3(0.37, -0.06 + 0.10 * absf(cos(a)), 0.10 - cos(a) * arm)
			hr = Vector3(-0.37, -0.06 + 0.10 * absf(cos(a)), 0.10 + cos(a) * arm)
			ohr = 0.30 * sin(2.0 * a - 1.4) * (1.0 if r else 0.5) + (0.30 if r else 0.08)
			ohr2 = 0.08 * sin(a)
			mund = 0.85 if r else 0.0
			schweif = 0.55 if r else 0.25
			wedel = sin(a) * 0.6
			wind = 0.95 if r else 0.45
			braue = 0.4 if r else 0.0
		"sprung":
			# 0 abdrücken, 1 steigen, 2 oben, 3 fallen a, 4 fallen b
			var auf: float = [1.0, 0.75, 0.1, -0.75, -0.85][i]
			streck = 1.0 + 0.10 * absf(auf)
			rumpf.y += 0.10
			rd = Vector3(0.10 * auf, 0.10, 0)
			kopf.y += 0.02
			kd = Vector3(-0.22 * auf, 0, 0.03)
			hl = Vector3(0.60, 0.34 + 0.16 * auf, 0.42)
			hr = Vector3(-0.62, 0.30 + 0.24 * auf, 0.40)
			if auf < 0.0:
				var fw := 0.10 if i == 3 else -0.06
				hl = Vector3(0.68, 0.36 + fw, 0.26)
				hr = Vector3(-0.72, 0.36 + fw, 0.24)
			fl = Vector4(0.18, 0.13 - 0.02 * auf, -0.16 * auf + 0.02, 0.5 * auf)
			fr = Vector4(-0.18, 0.27, 0.16 + 0.03 * auf, -0.15)
			if auf < 0.0:
				fr = Vector4(-0.18, 0.20, 0.10, -0.25)
				fl = Vector4(0.18, 0.15, -0.04, 0.15)
			mund = [0.8, 1.0, 1.0, 0.65, 0.75][i]
			blick = Vector2(-0.06, 0.12 * auf)
			ohr = -0.55 * auf
			schweif = -0.5 * auf
			wind = 0.35
			flatter = i * 1.7
			braue = 0.8
		"landen":
			var t: float = [1.0, 0.45][i]
			streck = 1.0 - 0.20 * t
			rumpf.y -= 0.15 * t
			kopf = Vector3(0, 0.70 - 0.12 * t, 0.09)
			kd = Vector3(0.12 * t, 0, 0)
			hl = Vector3(0.52, -0.02, 0.12)
			hr = Vector3(-0.52, -0.02, 0.12)
			fl.x = 0.25
			fr.x = -0.25
			ohr = 0.35 * t
			lid = 0.35 * t
		"schwimmen":
			rumpf = Vector3(0, 0.82, 0)
			rd = Vector3(0.95 + 0.06 * sin(a), 0.10 * sin(a), 0)
			kopf = Vector3(0, 0.74, -0.06)
			kd = Vector3(-0.16 + 0.05 * sin(a), 0, 0.03 * sin(a))
			var zug := sin(a)
			hl = Vector3(0.42 + 0.14 * cos(a), 0.02 + 0.10 * cos(a), 0.34 - 0.34 * zug)
			hr = Vector3(-0.42 - 0.14 * cos(a), 0.02 + 0.10 * cos(a), 0.34 - 0.34 * zug)
			fl = Vector4(0.16, 0.52 + 0.16 * sin(2.0 * a), -0.52, 1.1)
			fr = Vector4(-0.16, 0.52 - 0.16 * sin(2.0 * a), -0.52, 1.1)
			mund = 0.6 + 0.3 * maxf(0.0, zug)
			ohr = 0.35 + 0.2 * sin(a - 1.0)
			schweif = 0.3
			wind = 0.8
		"winken":
			# ein Arm hoch, Hand wedelt, Kopf legt sich schief
			var w := sin(a * 2.0)
			hr = Vector3(-0.66 - 0.13 * w, 0.62 + 0.05 * absf(w), 0.34)
			hl = Vector3(0.42, -0.10, 0.20)
			rd = Vector3(0, 0, 0.05 * sin(a))
			kd = Vector3(-0.05, 0.05 * w, -0.13 + 0.03 * w)
			mund = 0.75
			braue = 1.0
			ohr = 0.12 * w
			wedel = sin(a * 2.0)
			rumpf.y += 0.02 * absf(w)
			lid = 0.0
		"klatsch":
			# abklatschen: ausholen, patsch, nachfedern
			var t: float = [0.0, 0.6, 1.0, 0.85, 0.4][i]
			rd = Vector3(0.10 * t, 0.25 * t, 0)
			hl = Vector3(0.34, 0.10 + 0.50 * t, 0.20 + 0.72 * t)
			rumpf.y += 0.06 * t
			mund = 0.9
			braue = 1.0
			froh = 1.0 if i in [2, 3] else 0.0
		"aua":
			# Treffer: Arme und Beine weg, Zunge raus, Augen drehen sich
			schwindel = 1.0 if i % 6 > 1 else 0.0
			schielen = 0.34 if i % 6 <= 1 else 0.0
			var z := sin(a * 2.0)
			rumpf.y += 0.10
			streck = 0.94
			rd = Vector3(-0.30, 0.0, 0.10 * z)
			kopf = Vector3(0, 0.80, 0.02)
			kd = Vector3(-0.16, 0, -0.14 * z)
			hl = Vector3(0.66, 0.26 + 0.08 * z, 0.16)
			hr = Vector3(-0.66, 0.26 - 0.08 * z, 0.16)
			fl = Vector4(0.30, 0.22, 0.26, -0.7)
			fr = Vector4(-0.30, 0.26, 0.22, -0.7)
			mund = 1.0
			braue = 1.4
			ohr = -0.6 + 0.2 * z
		"platt":
			# nach tiefem Fall: platt wie ein Pfannkuchen, dann hochploppen
			var t: float = [1.0, 0.8, 0.35][i]
			streck = 1.0 - 0.42 * t
			rumpf.y -= 0.32 * t
			kopf = Vector3(0, 0.70 - 0.26 * t, 0.12)
			kd = Vector3(0.10 * t, 0, 0.05)
			hl = Vector3(0.70, 0.02 - 0.10 * t, 0.16)
			hr = Vector3(-0.70, 0.02 - 0.10 * t, 0.16)
			fl = Vector4(0.36, 0.115, 0.10, 0)
			fr = Vector4(-0.36, 0.115, 0.10, 0)
			schielen = 0.34
			mund = 0.5
			braue = 1.2
			ohr = 0.8 * t
		"tanzen":
			mund = 0.9
			braue = 1.0
			wedel = sin(a * 2.0)
			match TANZ.get(art, art):
				0:
					# Leo: Disco! Arm schräg hoch, Hüfte raus, Takt wechselt
					var s := signf(sin(a)) * pow(absf(sin(a)), 0.35)
					rumpf += Vector3(0.12 * s, 0.05 * absf(sin(a * 2.0)), 0)
					rd = Vector3(0, 0.22 * s, 0.14 * s)
					hr = Vector3(-0.72, 0.62, 0.30) if s < 0.0 else Vector3(-0.46, -0.28, 0.34)
					hl = Vector3(0.72, 0.62, 0.30) if s > 0.0 else Vector3(0.46, -0.28, 0.34)
					kd = Vector3(-0.08, -0.10 * s, -0.16 * s)
					froh = 1.0 if absf(s) > 0.8 else 0.0
				1:
					# Panti: Pirouette auf einer Pfote
					dreh = TAU * f
					rumpf.y += 0.10 + 0.05 * sin(a * 2.0)
					streck = 1.08
					hl = Vector3(0.36, 0.78, 0.26)
					hr = Vector3(-0.36, 0.78, 0.26)
					fl = Vector4(0.10, 0.16, 0.0, 0.6)
					fr = Vector4(-0.20, 0.42, 0.18, 0.5)
					kd = Vector3(-0.14, 0, 0)
					froh = 1.0
				2:
					# Pandi: Bauch-Wackeln
					var s := sin(a * 2.0)
					rumpf += Vector3(0.13 * s, -0.04 + 0.04 * absf(s), 0)
					streck = 1.0 + 0.08 * cos(a * 4.0)
					rd = Vector3(-0.08, 0.10 * s, 0.20 * s)
					kd = Vector3(0, 0, -0.26 * s)
					hl = Vector3(0.52, 0.10 + 0.14 * s, 0.34)
					hr = Vector3(-0.52, 0.10 - 0.14 * s, 0.34)
					fl.x = 0.26
					fr.x = -0.26
					froh = 1.0
				_:
					# Wuffi: hüpft im Kreis und wedelt mit dem ganzen Po
					var h := absf(sin(a * 2.0))
					rumpf.y += 0.20 * h
					fl.y += 0.20 * h
					fr.y += 0.20 * h
					rd = Vector3(0.10, 0.45 * sin(a * 2.0), 0.10 * sin(a * 2.0))
					hl = Vector3(0.52, 0.30 + 0.16 * h, 0.34)
					hr = Vector3(-0.52, 0.30 + 0.16 * h, 0.34)
					ohr = 0.9 * sin(a * 4.0 - 1.0)
					kd = Vector3(-0.12, 0, 0.16 * sin(a * 2.0))
					wedel = sin(a * 6.0)
		"gag":
			match art:
				0:
					# Leo: tief Luft holen, BRÜLL ... und vor sich selbst erschrecken
					if i < 7:
						var t := i / 6.0
						streck = 1.0 + 0.12 * t
						rumpf.y += 0.04 * t
						rd = Vector3(-0.22 * t, 0, 0)
						kd = Vector3(-0.22 * t, 0, 0)
						lid = 0.9 * t
						hl = Vector3(0.50, -0.02, -0.06 * t)
						hr = Vector3(-0.50, -0.02, -0.06 * t)
					elif i < 14:
						var z := sin(i * 2.6)
						rd = Vector3(0.26, 0, 0.02 * z)
						kd = Vector3(-0.10, 0, 0.05 * z)
						kopf += Vector3(0, 0, 0.10)
						mund = 1.45 + 0.12 * z
						braue = -0.7
						hl = Vector3(0.62, 0.10, -0.10)
						hr = Vector3(-0.62, 0.10, -0.10)
						ohr = 0.3
						wind = 0.7
					elif i < 20:
						var t := minf(1.0, (i - 13) / 2.0)
						rumpf += Vector3(0, 0.14 * sin(PI * minf(1.0, (i - 13) / 4.0)), -0.10 * t)
						rd = Vector3(-0.18 * t, 0, 0)
						hl = Vector3(0.24, 0.42, 0.62)
						hr = Vector3(-0.24, 0.42, 0.62)
						braue = 1.6
						ohr = -0.3
						blick = Vector2(0.22 * (1 if i % 4 < 2 else -1), 0.05)
						schweif = -0.9
					else:
						var t := (i - 20) / 3.0
						lid = [0.0, 1.0, 0.0, 0.0][i - 20]
						kd = Vector3(0.06, 0, 0.14 * (1.0 - t))
						braue = 0.8
				1:
					# Panti: Pfote ablecken und übers Ohr putzen
					var p := fmod(i, 12.0) / 12.0
					var z := sin(p * TAU * 2.0)
					if p < 0.5:
						hr = Vector3(-0.16, 0.44 + 0.05 * z, 0.62)
						kd = Vector3(0.12 + 0.07 * z, 0.0, 0.10)
						mund = 0.55 + 0.25 * z
						lid = 0.45
					else:
						var u := (p - 0.5) * 2.0
						hr = Vector3(-0.44 + 0.10 * u, 0.62 + 0.46 * sin(u * PI), 0.52)
						kd = Vector3(0.16, -0.10, -0.24 * sin(u * PI))
						lid = 1.0
						ohr = 0.4 * sin(u * PI)
				2:
					# Pandi: hinsetzen, Bambus mampfen, zufrieden sein
					var t := minf(1.0, i / 3.0) * minf(1.0, (23 - i) / 2.0)
					rumpf.y = lerpf(0.66, 0.42, t)
					rd = Vector3(-0.14 * t, 0, 0)
					fl = Vector4(0.30, lerpf(0.115, 0.17, t), 0.44 * t + 0.02, -1.15 * t)
					fr = Vector4(-0.30, lerpf(0.115, 0.17, t), 0.44 * t + 0.02, -1.15 * t)
					if i >= 3 and i <= 21:
						var kau := sin(i * 2.4)
						hl = Vector3(0.24, 0.30, 0.56)
						hr = Vector3(-0.22, 0.24, 0.58)
						mund = 0.35 + 0.35 * maxf(0.0, kau)
						kd = Vector3(0.10 + 0.05 * kau, 0, 0.05 * kau)
						var rest := 1.0 - (i - 3) / 22.0
						bambus = Vector4(0.10, 0.92 - 0.10 * (1.0 - rest), 0.66, 0.85 * rest)
						bambus_r = Vector3(0.72, 0.62, 0.18)
						froh = 1.0 if i % 8 > 4 else 0.0
				_:
					# Wuffi: jagt den eigenen Schwanz und wird schwindelig
					if i < 16:
						dreh = TAU * 2.0 * i / 16.0
						rd = Vector3(0.30, 0.30, 0.12)
						kd = Vector3(0.10, 0.60, 0.0)
						rumpf.y += 0.06 * absf(sin(i * 1.6)) - 0.04
						fl = Vector4(0.20, 0.115 + 0.12 * maxf(0.0, sin(i * 1.6)), 0.16, 0)
						fr = Vector4(-0.20, 0.115 + 0.12 * maxf(0.0, -sin(i * 1.6)), 0.10, 0)
						hl = Vector3(0.42, 0.02, 0.40)
						hr = Vector3(-0.34, 0.02, 0.44)
						mund = 1.0
						ohr = 0.9
						schweif = 0.4
						wedel = 1.4
						blick = Vector2(0.25, 0.0)
					else:
						var z := sin((i - 16) * PI / 2.0)
						schwindel = 1.0
						rd = Vector3(0, 0, 0.14 * z)
						kd = Vector3(0.05, 0, 0.18 * z)
						hl = Vector3(0.58, -0.02, 0.10)
						hr = Vector3(-0.58, -0.02, 0.10)
						fl.x = 0.27
						fr.x = -0.27
						mund = 0.7
						ohr = 0.1 * z
						braue = 1.0
		"pups":
			# bücken und drücken (0-3), PFFFT (4-6), erleichtert kichern (7-9)
			var druck: float = [0.45, 0.85, 1.0, 1.0, 0.75, 0.65, 0.5, 0.15, 0.0, 0.0][i]
			var los: float = [0.0, 0.0, 0.0, 0.0, 1.0, 0.8, 1.0, 0.25, 0.0, 0.0][i]
			var zitter := 0.02 * (1.0 if i % 2 == 0 else -1.0) * druck
			rumpf += Vector3(zitter, -0.09 * druck + 0.12 * los, -0.10 * druck - 0.03 * los)
			streck = 1.0 - 0.10 * druck + 0.10 * los
			rd = Vector3(0.62 * druck + 0.10 * los, 0.0, zitter * 2.0)
			kopf = Vector3(0, 0.70, 0.12 * druck)
			kd = Vector3(-0.42 * druck, 0.10 * los, 0.03)
			hl = Vector3(0.40, -0.18, 0.34)
			hr = Vector3(-0.40, -0.18, 0.34)
			fl = Vector4(0.24, 0.115, 0.12, 0)
			fr = Vector4(-0.24, 0.115, -0.02, 0)
			schweif = -1.1 * maxf(druck, los)
			wedel = 1.2 * los * (1.0 if i % 2 == 0 else -1.0)
			lid = [0.3, 0.7, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][i]
			mund = [0.1, 0.0, 0.0, 0.0, 1.0, 1.1, 1.0, 0.8, 1.0, 1.0][i]
			braue = [-0.2, -0.6, -0.8, -0.8, 1.6, 1.6, 1.5, 1.0, 1.0, 1.0][i]
			ohr = -0.5 * los + 0.25 * druck
			wind = 0.3 * los
			if i >= 7:
				# Pfote wedelt vor der Nase
				var z := 0.14 * (1.0 if i % 2 == 0 else -1.0)
				hr = Vector3(-0.10 + z, 0.42, 0.66)
				froh = 1.0
				kd = Vector3(-0.08, 0.0, 0.08 + z * 0.5)
		"graben":
			# Buddel: Schaufelpfoten im Wechsel, Kopf nach unten
			rd = Vector3(0.42, 0.10 * sin(a), 0)
			rumpf.y += 0.05 * absf(sin(a))
			kd = Vector3(0.16, 0.06 * sin(a), 0.05 * sin(a))
			hl = Vector3(0.32, 0.18 + 0.30 * sin(a), 0.50 + 0.10 * cos(a))
			hr = Vector3(-0.32, 0.18 - 0.30 * sin(a), 0.50 - 0.10 * cos(a))
			mund = 0.5
			braue = -0.4
			wedel = sin(a * 2.0)
		"husten":
			# Buddel: hust, hust! Pfote vor dem Mund, Augen zu
			var z: float = [0.2, 1.0, 0.5, 0.2, 1.0, 0.5, 0.1, 0.0, 0.0, 0.0][i]
			rd = Vector3(0.06 + 0.34 * z, 0.0, 0.0)
			kd = Vector3(0.20 * z, 0.0, 0.04)
			rumpf.y -= 0.05 * z
			streck = 1.0 - 0.06 * z
			hr = Vector3(-0.12, 0.24, 0.64)
			hl = Vector3(0.40, -0.14, 0.26)
			lid = 1.0 if i < 7 else [0.5, 1.0, 0.3][i - 7]
			mund = [0.4, 1.3, 0.8, 0.4, 1.3, 0.8, 0.4, 0.5, 0.5, 0.5][i]
			braue = 1.2
			ohr = 0.4 * z
		"kuscheln":
			# Oma Yeti: Arme weit auf, komm her!
			var s := sin(a)
			rd = Vector3(-0.06, 0.0, 0.09 * s)
			kd = Vector3(0.04, 0.0, 0.10 * s)
			rumpf.y += 0.03 * absf(s)
			hl = Vector3(0.64, 0.24 + 0.05 * s, 0.46)
			hr = Vector3(-0.64, 0.24 - 0.05 * s, 0.46)
			mund = 0.95
			braue = 0.9
			froh = 1.0 if i >= 4 and i <= 9 else 0.0
			ohr = 0.3 * s
		"niesen":
			# Löschi: ha ... ha ... HATSCHI!
			if i < 8:
				var t: float = [0.15, 0.40, 0.25, 0.55, 0.40, 0.75, 0.95, 1.0][i]
				rd = Vector3(-0.24 * t, 0, 0)
				kd = Vector3(-0.42 * t, 0, 0.04)
				streck = 1.0 + 0.07 * t
				hl = Vector3(0.52, 0.18 * t, 0.34)
				hr = Vector3(-0.52, 0.18 * t, 0.34)
				lid = 0.85 * t
				mund = 0.25 + 0.65 * t
				braue = 1.5 * t
			elif i < 11:
				var t: float = [1.0, 1.0, 0.8][i - 8]
				rd = Vector3(0.46 * t, 0, 0)
				kd = Vector3(0.10 * t, 0, 0.02 * (i % 2))
				kopf = Vector3(0, 0.70, 0.16)
				rumpf += Vector3(0, -0.05, 0.05)
				hl = Vector3(0.50, -0.10, -0.24)
				hr = Vector3(-0.50, -0.10, -0.24)
				lid = 1.0
				mund = 1.35
				braue = -0.6
				wind = 0.6
			else:
				var t: float = [0.5, 0.2, 0.0][i - 11]
				rd = Vector3(0.20 * t, 0, 0)
				lid = [1.0, 0.0, 0.0][i - 11]
				mund = 0.5
				braue = 1.5
		"verstecken":
			# Ritter Igel: Helm runter, klein machen, zittern (ab Bild 4 Schleife)
			var t: float = [0.25, 0.70, 1.0, 1.0][i] if i < 4 else 1.0
			var z := (0.022 if i % 2 == 0 else -0.022) * (1.0 if i >= 3 else 0.0)
			helm = t
			helm_kipp = 0.10 * z / 0.022 * 0.3 if i >= 3 else 0.0
			streck = 1.0 - 0.16 * t
			rumpf += Vector3(z, -0.14 * t, 0)
			rd = Vector3(0.16 * t, 0, z)
			kopf = Vector3(0, 0.72 - 0.13 * t, 0.07)
			kd = Vector3(0.10 * t, 0, z * 2.0)
			hl = Vector3(lerpf(0.40, 0.20, t), lerpf(-0.13, 0.08, t), lerpf(0.17, 0.48, t))
			hr = Vector3(lerpf(-0.40, -0.30, t), lerpf(-0.13, 0.12, t), lerpf(0.17, 0.36, t))
			schwert = Vector3(0.50, 1.0, 0.20)
			mund = 0.0 if i > 1 else 0.6
			fl.x = 0.15
			fr.x = -0.15
		"werfen":
			# Schweini: Schwung holen und hoch damit
			var t: float = [0.5, 1.0, 0.6, -0.6, -1.0, -0.9, -0.5, -0.2][i]
			rumpf.y += -0.10 * maxf(0.0, t) + 0.09 * maxf(0.0, -t)
			streck = 1.0 - 0.09 * t
			rd = Vector3(0.20 * maxf(0.0, t) - 0.08 * maxf(0.0, -t), 0, 0)
			kd = Vector3(-0.26 * maxf(0.0, -t), 0, 0.04)
			var hoch := clampf(-t * 1.4, 0.0, 1.0)     # Arme neben dem Kopf hoch, sonst verdeckt er sie
			hl = Vector3(lerpf(0.28, 0.66, hoch), lerpf(-0.16, 0.46, hoch), lerpf(0.50, 0.30, hoch))
			hr = Vector3(lerpf(-0.28, -0.66, hoch), lerpf(-0.16, 0.46, hoch), lerpf(0.50, 0.42, hoch))
			mund = 0.4 if t > 0.0 else 1.0
			braue = 1.0
			blick = Vector2(-0.04, -0.16 if t > 0.0 else 0.26)
			ohr = -0.7 * t
		"wurf":
			var t: float = [0.0, 0.7, 1.0][i]
			rd = Vector3(0.10 * t, lerpf(-0.35, 0.40, t), 0)
			hr = Vector3(lerpf(-0.44, -0.20, t), 0.14, lerpf(-0.05, 0.56, t))
			hl = Vector3(0.42, -0.05, lerpf(0.30, -0.08, t))
			mund = 0.7
			braue = -0.4
			wind = 0.3
		"schweben":
			# in der Blase: zusammengekuschelt, schaut sich um
			rumpf.y += 0.10
			rd = Vector3(-0.12, 0, 0.05 * sin(a))
			kd = Vector3(0.08, 0.16 * sin(a), 0.06 * cos(a))
			fl = Vector4(0.20, 0.24 + 0.03 * sin(a), 0.30, -0.6)
			fr = Vector4(-0.20, 0.24 - 0.03 * sin(a), 0.30, -0.6)
			hl = Vector3(0.40, 0.02 + 0.03 * sin(a), 0.32)
			hr = Vector3(-0.40, 0.02 - 0.03 * sin(a), 0.32)
			blick = Vector2(0.14 * sin(a), 0.10)
			mund = 0.25
			braue = 0.7
			ohr = 0.10 * sin(a)

	if dt >= 0.0:
		var b := sin(PI * dt)
		if bremse:
			# aus vollem Lauf: Beine breit, zurücklehnen, rutschen, dann in die neue Richtung abdrücken
			var vor := cos(PI * dt)
			fl = Vector4(0.24, 0.115, 0.36 * vor, -0.18 * vor)
			fr = Vector4(-0.24, 0.115 + 0.05 * b, -0.34 * vor, 0.25 * vor)
			rumpf = Vector3(0, 0.66 - 0.09 * b, -0.10 * vor)
			rd = Vector3(-0.30 * maxf(0.0, vor) - 0.06 * b + 0.26 * maxf(0.0, -vor), 0.0, 0.10 * b)
			kopf = Vector3(0, 0.70, 0.06)
			hl = Vector3(0.60, 0.14 + 0.10 * b, 0.12)
			hr = Vector3(-0.58, 0.10 + 0.16 * b, 0.16)
			ohr = 0.5 * vor
			mund = 0.7
			wind = 0.7
		streck *= 1.0 - 0.07 * b
		kd.y -= 0.42 * b
		kd.z += 0.05 * b
		rd.y += 0.10 * cos(PI * dt)
		if anim != "schwimmen" and anim != "gag" and not bremse:
			hl += Vector3(0.12, 0.10, 0.02) * b
			hr += Vector3(-0.12, 0.10, 0.02) * b
		blick.x += -0.12 * b
		lid = maxf(lid, [0.0, 0.5, 1.0, 0.45, 0.0, 0.0][clampi(int(dt * 6.0), 0, 5)])
		wedel = 1.7 * b
		ohr2 += 0.35 * b
		wind = maxf(wind, 0.55 * b)
	if art == 7:
		# Oma strickt immer: im Stehen mit beiden Händen, sonst hält sie das Strickzeug links
		klapper = sin(a * 3.0)
		if anim in ["stehen", "blinzeln", "gehen"]:
			hl = Vector3(0.30, 0.03 + 0.030 * klapper, 0.46)
			hr = Vector3(-0.30, 0.03 - 0.030 * klapper, 0.46)
			kd.x += 0.10
			blick = Vector2(0.0, -0.10) if anim == "stehen" and i > 5 else blick
	var kr := Basis.from_euler(rd, EULER_ORDER_YXZ)
	var j := PackedVector4Array()
	j.resize(32)
	j[0] = _v(rumpf, streck)
	j[1] = _v(rd)
	var kp := rumpf + kr * kopf
	j[2] = _v(kp)
	j[3] = _v(kd + Vector3(rd.x * 0.25, rd.y * 0.5, rd.z * 0.5))
	j[4] = _v(rumpf + kr * hl)
	j[5] = _v(rumpf + kr * hr)
	j[6] = fl
	j[7] = fr
	# Schwanz: Kette ab dem Po
	var p0 := rumpf + kr * Vector3(0, -0.20, -0.30)
	if art == 10:
		# Ringelschwanz
		for q in range(8, 13):
			var u := (q - 8) / 4.0
			var w := u * TAU * 1.15 + 0.4 + 0.25 * wedel
			j[q] = _v(rumpf + kr * Vector3(0.115 * cos(w) - 0.05, -0.10 + 0.115 * sin(w), -0.36 - 0.20 * u))
	elif art == 2 or art == 4:
		j[8] = _v(rumpf + kr * Vector3(0, -0.18, -0.40))
		for q in range(9, 13):
			j[q] = j[8]
	else:
		var lang: float = 0.34 if art == 6 else [0.72, 1.05, 1.0, 0.52][art % 4]
		var pt := p0
		j[8] = _v(pt)
		for q in 4:
			var u := (q + 1) / 4.0
			var steil: float = [1.05, 1.0, 1.0, 1.0][art % 4] * (0.25 + 1.05 * u) - schweif * (0.9 - 0.3 * u)
			if art == 1:
				steil += 0.55 * sin(u * PI) - 0.25
			var seite := wedel * (0.55 if art == 3 else 0.30) * u + (0.10 if art != 3 else 0.0)
			var ri := Vector3(sin(seite), sin(steil), -cos(steil)).normalized()
			pt += kr.orthonormalized() * ri * lang / 4.0 if anim == "schwimmen" else ri * lang / 4.0
			j[9 + q] = _v(pt)
	j[13] = Vector4(lid, mund, blick.x, blick.y)
	# Halstuch: Knoten hinten im Nacken, Enden wehen nach hinten
	var kn := rumpf + kr * Vector3(-0.10, 0.31 * streck, -0.36)
	j[14] = _v(kn)
	var weh := Vector3(-0.10, -0.30 + 0.26 * wind + 0.05 * sin(flatter * 2.0) * wind, -0.10 - 0.26 * wind)
	j[15] = _v(kn + weh, flatter * 2.0)
	j[16] = Vector4(ohr, ohr2, froh, braue)
	j[17] = Vector4(schwindel, schielen, dreh, f * 2.0)
	j[18] = bambus
	j[19] = _v(bambus_r)
	if art == 7:
		var mitte := (hl + hr) * 0.5 + Vector3(0, 0.05, 0.10) if anim in ["stehen", "blinzeln", "gehen"] else hl + Vector3(0.02, 0.02, 0.14)
		j[20] = _v(rumpf + kr * mitte, 1.0)
		j[21] = Vector4(klapper, a, 0, 0)
	elif art == 9:
		j[20] = Vector4(helm, helm_kipp, 0, 0)
		j[21] = _v(kr * schwert, 1.0)
	return j


static func _v(p: Vector3, w: float = 0.0) -> Vector4:
	return Vector4(p.x, p.y, p.z, w)
