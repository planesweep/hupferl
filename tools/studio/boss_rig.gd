extends RefCounted
## Bewegungen der Endgegner für das Studio. pose() liefert die Werte "j" der jeweiligen Form.

const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")


static func pose(figur: String, anim: String, i: int) -> PackedVector4Array:
	if figur == "papabild":
		return _papabild(i)
	if not FigurAnim.BOSS.has(figur):
		# Zubehör: nur ein gleichmäßiger Flügelschlag
		var w := TAU * i / (8.0 if anim != "drehen" else 6.0)
		var leer := _leer()
		leer[0] = Vector4(sin(w), cos(w), i, 0)     # z = Nummer des Bildes
		return leer
	var d: Dictionary = FigurAnim.BOSS[figur].anim[anim]
	var n: int = d.n
	var a := TAU * i / float(n)
	var k := i / maxf(1.0, n - 1)
	if anim == "drehen":
		return _drehen(figur, a, i)
	# Arrays werden in GDScript als Kopie übergeben, deshalb geben die Helfer sie zurück
	match figur:
		"papa":
			return _papa(anim, a, k)
		"papa_hand":
			return _leer()
		"vogel":
			return _vogel(anim, a, i)
		"krake":
			return _krake(anim, a, k)
		"drache":
			return _drache(anim, a, k)
		_:
			return _grumpel(anim, a, i)


## Umdrehen: Grundbewegung läuft weiter, der Kopf schaut voraus
static func _drehen(figur: String, a: float, i: int) -> PackedVector4Array:
	var b := sin(PI * Drehung.mitte(i))
	var j: PackedVector4Array
	match figur:
		"vogel":
			j = _vogel("fliegen", PI * (0.22 + 0.56 * Drehung.mitte(i)), i)   # Flügel oben, sonst ragen sie aus dem Bild
			j[1].z += 0.14 * b
			j[1].y -= 0.16 * b
		"krake":
			j = _krake("schwimmen", a, 0.0)
			j[1].y -= 0.20 * b
		"drache":
			j = _drache("fliegen", a, 0.0)
			j[1].z += 0.10 * b
			j[3].y -= 0.45 * b
		_:
			j = _grumpel("gehen", a, i)
			j[1].y -= 0.18 * b
			j[0].w *= 1.0 - 0.05 * b
			j[6].w = [0.0, 0.5, 1.0, 0.4, 0.0, 0.0][i]
	return j


static func _leer() -> PackedVector4Array:
	var j := PackedVector4Array()
	j.resize(32)
	return j


## Papa auf dem Bild im Schloss: nur die Augen wandern (0 = ganz links ... 8 = ganz rechts), 9 lacht, 10 rümpft die Nase
static func _papabild(i: int) -> PackedVector4Array:
	var j := _papa("mund" if i == 9 else ("aua" if i == 10 else "schweben"), 0.0, 0.75)
	if i < 9:
		var x := (i - 4) / 4.0
		j[0].w = 0.75
		j[1] = Vector4(0.03, 0.10 * x, 0, 0)
		j[2] = Vector4(0.44 * x, -0.10, 0, 0)
	return j


static func _papa(anim: String, a: float, k: float) -> PackedVector4Array:
	var mund := 0.0
	var zu := 0.0
	var glut := 0.0
	var wut := 0.55
	var dreh := Vector3(0.0, 0.10 * sin(a), 0.035 * sin(a))
	var blick := Vector2(0.10 * sin(a), -0.04)
	var schwindel := 0.0
	var wippen := sin(a - 0.8)
	var grins := 1.0
	var back := 0.0
	match anim:
		"mund":
			mund = k
			wut = 0.8
			dreh = Vector3(-0.10 * k, 0, 0)
			grins = 1.0 - 0.6 * k
			blick = Vector2(0, -0.15)
			wippen = -k
		"augen":
			wut = 1.0
			glut = k
			dreh = Vector3(0.10 * k, 0, 0)
			blick = Vector2.ZERO
			wippen = 0.0
		"aua":
			zu = 1.0
			wut = 0.2
			back = 1.0
			grins = -0.5
			dreh = Vector3(0.08 * sin(a), 0, 0.06 * sin(a))
			mund = 0.12
			wippen = 1.5 * sin(a)
		"schwindel":
			schwindel = 1.0
			wut = -0.3
			grins = 0.2
			mund = 0.10
			dreh = Vector3(0.04 * cos(a), 0.10 * sin(a), 0.10 * sin(a))
			blick = Vector2.ZERO
	var j := _leer()
	j[0] = Vector4(mund, zu, glut, wut)
	j[1] = Vector4(dreh.x, dreh.y, dreh.z, 0)
	j[2] = Vector4(blick.x, blick.y, schwindel, a / TAU)
	j[3] = Vector4(wippen, grins, back, 0)
	return j


static func _grumpel(anim: String, a: float, i: int) -> PackedVector4Array:
	var rumpf := Vector3(0, 1.02, 0)
	var streck := 1.0
	var rd := Vector3.ZERO
	var hl := Vector3(1.08, -0.38, 0.22)
	var hr := Vector3(-1.08, -0.38, 0.22)
	var fl := Vector4(0.42, 0.15, 0.10, 0)
	var fr := Vector4(-0.42, 0.15, 0.10, 0)
	var mund := 0.0
	var schwindel := 0.0
	var lid := 0.0
	var blick := Vector2(0.0, -0.08)
	var wind := 0.15 + 0.08 * sin(a)
	match anim:
		"stehen":
			streck = 1.0 + 0.025 * sin(a)
			rumpf.y += 0.02 * sin(a)
			hl.y += 0.04 * sin(a - 0.6)
			hr.y += 0.04 * sin(a - 0.6)
		"gehen":
			for s in 2:
				var b := a + PI * s
				var f := Vector4(0.42 - 0.84 * s, 0.15 + 0.22 * maxf(0.0, -sin(b)), 0.10 + 0.34 * cos(b), 0.3 * maxf(0.0, -sin(b)))
				if s == 0:
					fl = f
				else:
					fr = f
			rumpf.y += 0.06 * absf(sin(a))
			rd = Vector3(0.06, 0.14 * cos(a), 0.09 * sin(a))
			hl = Vector3(1.10, -0.28, 0.20 - 0.36 * cos(a))
			hr = Vector3(-1.10, -0.28, 0.20 + 0.36 * cos(a))
			wind = 0.45
		"sprung":
			# 0 ducken, 1 steigen, 2 fallen, 3 aufprallen
			streck = [0.74, 1.14, 1.06, 0.68][i]
			rumpf.y = [0.80, 1.16, 1.12, 0.74][i]
			mund = [0.0, 0.8, 1.0, 0.3][i]
			if i == 1 or i == 2:
				var y := 0.62 if i == 2 else 0.20
				hl = Vector3(1.12, y, 0.25)
				hr = Vector3(-1.12, y, 0.25)
				fl = Vector4(0.44, 0.24, 0.0, 0.55)
				fr = Vector4(-0.44, 0.24, 0.10, 0.35)
			else:
				hl = Vector3(1.22, -0.40, 0.30)
				hr = Vector3(-1.22, -0.40, 0.30)
				fl.x = 0.52
				fr.x = -0.52
			wind = [0.1, -0.1, 0.9, 0.5][i]
			lid = 0.35 if i == 3 else 0.0
		"schwindel":
			schwindel = 1.0
			streck = 0.95 + 0.03 * sin(2.0 * a)
			rumpf.y = 0.96
			rd = Vector3(0.08 * cos(a), 0.10 * sin(a), 0.13 * sin(a))
			hl = Vector3(1.02, -0.48 + 0.08 * sin(a), 0.34)
			hr = Vector3(-1.02, -0.48 - 0.08 * sin(a), 0.34)
			mund = 0.45
		"wurf":
			# ausholen (0-3), werfen (4-5)
			var t: float = [0.3, 0.7, 1.0, 1.0, -0.5, -0.8][i]
			var vor := maxf(0.0, -t)
			rd = Vector3(-0.16 * t, 0.35 * t, 0.0)
			hr = Vector3(-0.92 + 0.35 * vor, 0.95 * t + 0.15, -0.10 - 0.25 * t + 1.1 * vor)
			mund = 0.9 if t < 0.0 else 0.25
			wind = 0.4
	var kr := Basis.from_euler(rd, EULER_ORDER_YXZ)
	var j := _leer()
	j[0] = Vector4(rumpf.x, rumpf.y, rumpf.z, streck)
	j[1] = Vector4(rd.x, rd.y, rd.z, 0)
	var p := rumpf + kr * hl
	j[2] = Vector4(p.x, p.y, p.z, 0)
	p = rumpf + kr * hr
	j[3] = Vector4(p.x, p.y, p.z, 0)
	j[4] = fl
	j[5] = fr
	j[6] = Vector4(mund, schwindel, a / TAU, lid)
	j[7] = Vector4(blick.x, blick.y, wind, a)
	return j


static func _vogel(anim: String, a: float, i: int) -> PackedVector4Array:
	var hub := 0.15 + 0.85 * sin(a)
	var rumpf := Vector3(0, 1.12 - 0.09 * sin(a), 0)
	var rd := Vector3(0.10, 0, 0)
	var streck := 1.0
	var schwindel := 0.0
	var schnabel := 0.0
	var bein := 1.0
	match anim:
		"sturz":
			hub = 0.95 + 0.10 * sin(a)
			rd = Vector3(0.55, 0, 0.03 * sin(a))
			schnabel = 1.0
			streck = 1.08
		"schwindel":
			hub = -0.85 + 0.08 * sin(a)
			rumpf.y = 1.02
			rd = Vector3(0.04 * cos(a), 0.10 * sin(a), 0.15 * sin(a))
			schwindel = 1.0
			schnabel = 0.5
			bein = 0.0
			streck = 0.95
	var j := _leer()
	j[0] = Vector4(rumpf.x, rumpf.y, rumpf.z, streck)
	j[1] = Vector4(rd.x, rd.y, rd.z, 0)
	j[2] = Vector4(hub, schwindel, a / TAU, 0)
	j[3] = Vector4(0.0, -0.06, schnabel, bein)
	return j


static func _krake(anim: String, a: float, k: float) -> PackedVector4Array:
	var kopf := Vector3(0, 1.30 + 0.05 * sin(a), 0)
	var rd := Vector3(0, 0.08 * sin(a), 0.05 * sin(a))
	var streck := 1.0 + 0.05 * sin(a + 0.6)
	var mund := 0.15
	var schwindel := 0.0
	var aus := 1.0
	match anim:
		"spritzen":
			# Backen aufblasen, dann los
			var t := sin(k * PI)
			streck = 1.0 + 0.14 * t
			kopf.y += 0.08 * t
			mund = clampf((k - 0.35) * 2.4, 0.0, 1.0)
			rd = Vector3(-0.10 * t, 0, 0)
			aus = 1.5
		"schwindel":
			schwindel = 1.0
			kopf.y = 1.12 + 0.02 * sin(a)
			streck = 0.93
			rd = Vector3(0.05 * cos(a), 0.08 * sin(a), 0.16 * sin(a))
			mund = 0.7
			aus = 0.4
	var j := _leer()
	j[0] = Vector4(kopf.x, kopf.y, kopf.z, streck)
	j[1] = Vector4(rd.x, rd.y, rd.z, 0)
	j[2] = Vector4(mund, schwindel, a / TAU, 0)
	j[3] = Vector4(0.0, -0.05, a, aus)
	return j


static func _drache(anim: String, a: float, k: float) -> PackedVector4Array:
	var hub := 0.95 * sin(a)
	var rumpf := Vector3(0, 1.28 - 0.07 * sin(a), 0)
	var rd := Vector3(0.10, 0, 0)
	var kopf := Vector3(0, 1.02, 0.42)
	var kd := Vector3(0.05 + 0.05 * sin(a - 0.8), 0.0, 0.0)
	var maul := 0.12
	var glut := 0.0
	var schwindel := 0.0
	var bein := 0.8
	var lid := 0.0
	var schweif := 0.35
	match anim:
		"feuer":
			hub = 0.55 * sin(a)
			maul = 0.6 + 0.4 * absf(sin(a))
			glut = 0.7 + 0.3 * sin(a * 2.0)
			kopf = Vector3(0, 0.96, 0.62)
			kd = Vector3(0.20, 0, 0)
		"sturz":
			hub = 1.15 + 0.08 * sin(a)
			rd = Vector3(0.55, 0, 0)
			kd = Vector3(0.15, 0, 0)
			maul = 0.8
			schweif = 0.9
		"schwindel":
			hub = -0.75 + 0.07 * sin(a)
			rumpf.y = 1.14
			rd = Vector3(0.0, 0.05 * sin(a), 0.08 * sin(a))
			kopf = Vector3(0.10 * sin(a), 0.92, 0.46)
			kd = Vector3(0.16, 0.10 * sin(a), 0.22 * sin(a))
			maul = 0.45
			schwindel = 1.0
			bein = 0.0
			schweif = -0.1
	var kr := Basis.from_euler(rd, EULER_ORDER_YXZ)
	var j := _leer()
	j[0] = Vector4(rumpf.x, rumpf.y, rumpf.z, 1.0)
	j[1] = Vector4(rd.x, rd.y, rd.z, 0)
	var p := rumpf + kr * kopf
	j[2] = Vector4(p.x, p.y, p.z, 0)
	j[3] = Vector4(kd.x, kd.y, kd.z, 0)
	j[4] = Vector4(hub, maul, schwindel, a / TAU)
	j[5] = Vector4(lid, glut, bein, 0)
	var pt := rumpf + kr * Vector3(0, -0.36, -0.34)
	j[8] = Vector4(pt.x, pt.y, pt.z, 0)
	for q in 4:
		var u := (q + 1) / 4.0
		var w := -0.35 + 1.15 * u * schweif + 0.22 * sin(a - u * 2.0)
		var ri := Vector3(0.45 * u + 0.25 * sin(a - u * 2.5), sin(w), -cos(w)).normalized()
		pt += ri * 0.36
		j[9 + q] = Vector4(pt.x, maxf(pt.y, 0.10), pt.z, 0)
	return j
