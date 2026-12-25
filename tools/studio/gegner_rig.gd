extends RefCounted
## Gelenke und Bewegungen der Gegner. pose() liefert die 32 Werte "j", siehe gegner_basis.gdshaderinc.

const Bogen := preload("res://art/gegner/bogen.gd")
const Drehung := preload("res://scripts/drehung.gd")

## Blickwinkel je Art: 0 = von vorne, 1.57 = genau von der Seite
const WINKEL := {"walker": 0.66, "spiky": 0.66, "flyer": 0.70, "bee": 0.70, "dragonling": 0.80, "cloud": 0.38,
		"fish": 0.98, "jelly": 0.40, "urchin": 0.32, "hopper": 0.62, "salamander": 1.00, "snowman": 0.62,
		"penguin": 0.66, "cannon": 0.80, "feuerspeier": 0.88, "cannonball": 0.72}


static func pose(art: String, anim: String, i: int) -> PackedVector4Array:
	var n: int = Bogen.ARTEN[art].anim[anim][0]
	var a := TAU * float(i) / float(n)             # für Schleifen
	var k := float(i) / maxf(1.0, n - 1)           # für einmalige Abläufe
	var j := PackedVector4Array()
	j.resize(32)
	j[2] = Vector4(0, 0.35, 0.10, 0.0)
	j[3] = Vector4(0.55, 0, 0, a)
	if anim == "besiegt":
		j[3] = Vector4(-0.6, 1, 0, 0)
		j[2] = Vector4(0, 0.6, 0, 0)
	elif anim == "gefangen":
		# schaut sich verdutzt um
		j[3].x = -0.8
		j[2] = Vector4(0, 0.55 + 0.2 * sin(a), 0.20 * sin(a), 0.10)
	if anim == "blinzeln":
		# die ersten Bilder der Laufschleife noch einmal mit geschlossenen Augen
		n = Bogen.ARTEN[art].anim["lauf"][0]
		j = pose(art, "lauf", i)
		j[2].x = 1.0 if i == 1 or Bogen.ARTEN[art].anim[anim][0] == 1 else 0.65
		return j
	if anim == "drehen":
		# Laufbewegung geht weiter, Augen und Kopf schauen schon in die neue Richtung, dazu ein Blinzeln
		var b := sin(PI * Drehung.mitte(i))
		n = Bogen.ARTEN[art].anim["lauf"][0]
		j = pose(art, "lauf", (i * 2) % n)
		j[2].x = maxf(j[2].x, [0.0, 0.5, 1.0, 0.4, 0.0, 0.0][i])
		j[2].z -= 0.22 * b
		j[0].w *= 1.0 - 0.05 * b
		if art in ["dragonling", "salamander", "snowman"]:
			j[5].y -= 0.40 * b
		return j
	match art:
		"walker", "spiky":
			_grumpel(j, anim, a, art == "spiky")
		"flyer":
			_flatterling(j, anim, a)
		"bee":
			_biene(j, anim, a)
		"dragonling":
			_drachling(j, anim, a, k)
		"cloud":
			_wolke(j, anim, a, k)
		"fish":
			_fisch(j, anim, a)
		"jelly":
			_qualle(j, anim, a)
		"urchin":
			_seeigel(j, anim, a)
		"hopper":
			_hopsi(j, anim, a, k)
		"salamander":
			_molch(j, anim, a, k)
		"snowman":
			_schneemann(j, anim, a, k)
		"penguin":
			_pinguin(j, anim, a)
		"cannon", "feuerspeier":
			_kanone(j, anim, a, k, art == "feuerspeier")
		"cannonball":
			_kugel(j, anim, a)
	return j


# ---------------------------------------------------------------- Grumpel

static func _grumpel(j: PackedVector4Array, anim: String, a: float, stachel: bool) -> void:
	var rumpf := Vector3(0, 0.575, 0)
	var streck := 1.0
	var rd := Vector3.ZERO
	var hl := Vector3(0.63, -0.16, 0.22)
	var hr := Vector3(-0.63, -0.16, 0.22)
	j[6] = Vector4(0.24, 0.10, 0.06, 0)
	j[7] = Vector4(-0.24, 0.10, 0.06, 0)
	match anim:
		"lauf":
			for s in 2:
				var b := a + PI * s
				var y := maxf(0.0, -sin(b)) * 0.17
				var kipp := 0.45 * maxf(0.0, -sin(b - 0.7)) - 0.30 * maxf(0.0, cos(b)) * maxf(0.0, -sin(b + 0.6))
				j[6 + s] = Vector4(0.23 * (1 - 2 * s), 0.10 + y, 0.05 + cos(b) * 0.24, kipp)
			rumpf.y += 0.045 * absf(sin(a + 0.3))
			streck = 1.0 + 0.045 * cos(2.0 * a + 0.6)
			# stapft wichtigtuerisch von einem Bein aufs andere
			rd = Vector3(0.05, 0.10 * cos(a), (0.10 if not stachel else 0.07) * sin(a))
			hl += Vector3(0.02, 0.05 * absf(cos(a)), -cos(a) * 0.20)
			hr += Vector3(-0.02, 0.05 * absf(cos(a)), cos(a) * 0.20)
			j[2].y = 0.35 + 0.12 * sin(2.0 * a)
		"gefangen":
			rumpf.y += 0.10
			rd = Vector3(-0.08, 0.15 * sin(a), 0.10 * cos(a))
			j[6] = Vector4(0.25, 0.13 + 0.05 * sin(a), 0.16, -0.5 + 0.2 * sin(a))
			j[7] = Vector4(-0.25, 0.13 - 0.05 * sin(a), 0.16, -0.5 - 0.2 * sin(a))
			hl = Vector3(0.68, 0.16 + 0.10 * sin(2.0 * a), 0.20)
			hr = Vector3(-0.68, 0.16 - 0.10 * sin(2.0 * a), 0.20)
		"besiegt":
			hl = Vector3(0.74, -0.10, 0.25)
			hr = Vector3(-0.74, -0.10, 0.25)
			j[6].x = 0.34
			j[7].x = -0.34
	_rumpf(j, rumpf, streck, rd, hl, hr)


# ---------------------------------------------------------------- Flieger

static func _flatterling(j: PackedVector4Array, anim: String, a: float) -> void:
	var rumpf := Vector3(0, -0.05 * sin(a + 0.5), 0)
	var rd := Vector3(0.10, 0, 0.05 * sin(a))
	j[10] = Vector4(0.10 + 0.85 * sin(a), 0.25 * cos(a), 0.18 * sin(a - 0.8), 0)
	j[2].y = 0.25
	j[2].z = 0.12
	if anim == "gefangen":
		rd = Vector3(-0.10, 0.15 * sin(a), 0.12 * cos(a))
		j[10] = Vector4(-0.15 + 0.35 * sin(2.0 * a), 0, 0, 0)
		j[2].y = 0.8
	elif anim == "besiegt":
		rumpf.y = -0.05
		rd = Vector3.ZERO
		j[10] = Vector4(0.15, 0, 0, 0)
		j[2].y = 0.7
	_rumpf(j, rumpf, 1.0 + 0.03 * sin(a - 0.6) * float(anim == "lauf"), rd)
	for s in 2:
		j[6 + s] = Vector4(0.15 * (1 - 2 * s), rumpf.y - 0.53 - 0.02 * sin(a + s), -0.03 + 0.04 * sin(a + 0.6 + s), 0)


static func _biene(j: PackedVector4Array, anim: String, a: float) -> void:
	# drei Flügelschläge je Schleife, dazu ein sanftes Wiegen
	var rumpf := Vector3(0, 0.025 * sin(a), 0)
	var rd := Vector3(0.10 + 0.06 * sin(a + 1.0), 0, 0.05 * cos(a))
	j[10] = Vector4(0.62 * sin(a * 3.0), 0.035 * sin(a - 0.8), 0, 0)
	j[2] = Vector4(0, 0.55, 0.10, 0.0)
	j[3].x = 0.38
	if anim == "gefangen":
		j[10].x = -0.35 + 0.15 * sin(2.0 * a)
		rd = Vector3(-0.10, 0.15 * sin(a), 0.12 * cos(a))
		j[3].x = -0.8
	elif anim == "besiegt":
		rumpf = Vector3.ZERO
		rd = Vector3.ZERO
		j[10].x = -0.6
		j[3].x = -0.6
	_rumpf(j, rumpf, 1.0, rd)
	for s in 2:
		j[6 + s] = Vector4(0.13 * (1 - 2 * s), rumpf.y - 0.45, -0.05 + 0.05 * sin(a + s * 1.2), 0)


static func _drachling(j: PackedVector4Array, anim: String, a: float, k: float) -> void:
	var rumpf := Vector3(0, -0.19 - 0.045 * sin(a + 0.6), -0.06)
	var rd := Vector3(0.18, 0, 0.03 * sin(a))
	var kopf := Vector3(0, 0.42, 0.12)
	var kd := Vector3(0.02 * sin(a), -0.05, 0.03 * sin(a))
	var schlag := 0.42 + 0.70 * sin(a)
	var backen := 0.0
	j[2] = Vector4(0, 0.35, 0.12, 0.02)
	match anim:
		"spucken":
			# Bilder 0-4 Luft holen, 5-7 pusten
			var i := roundi(k * 7.0)
			var luft: float = [0.2, 0.5, 0.8, 1.0, 1.1, 0.1, 0.0, 0.0][i]
			var pust: float = [0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.8, 0.35][i]
			backen = luft
			kd.x = -0.38 * luft + 0.22 * pust
			kopf.z += -0.07 * luft + 0.12 * pust
			j[2].y = [0.1, 0.05, 0.10, 0.20, 0.30, 1.0, 1.0, 0.6][i]
			j[3].z = [0.0, 0.2, 0.5, 0.75, 1.0, 1.0, 0.8, 0.3][i]
			j[3].x = 0.75
		"gefangen":
			schlag = -0.10 + 0.25 * sin(2.0 * a)
			rd = Vector3(-0.05, 0.10 * sin(a), 0.10 * cos(a))
			kd = Vector3(-0.05, 0.18 * sin(a), 0.05 * cos(a))
			j[2].y = 0.7
		"besiegt":
			schlag = -0.05
			kopf = Vector3(0, 0.36, 0.20)
			j[2].y = 0.6
	_rumpf(j, rumpf, 1.0, rd, Vector3(0.24, -0.04 + 0.03 * sin(a), 0.30), Vector3(-0.24, -0.04 - 0.03 * sin(a), 0.30))
	j[4] = _v(rumpf + kopf + Vector3(0, 0.012 * sin(a - 0.8), 0))
	j[5] = _v(kd)
	for s in 2:
		j[6 + s] = Vector4(0.19 * (1 - 2 * s), rumpf.y - 0.33 + 0.02 * sin(a + s), 0.10 + 0.04 * sin(a + s), 0)
	var pt := rumpf + Vector3(0, -0.18, -0.16)
	j[10] = _v(pt)
	for q in 3:
		var u := (q + 1) / 3.0
		var steil := -0.35 + 1.25 * u + 0.18 * sin(a - u * 2.0)
		pt += Vector3(0.10 * sin(a - u), sin(steil), -cos(steil)).normalized() * 0.24
		j[11 + q] = _v(pt)
	j[14] = Vector4(schlag, backen, 0, 0)


static func _wolke(j: PackedVector4Array, anim: String, a: float, k: float) -> void:
	var streck := 1.0 + 0.030 * sin(a)
	var rd := Vector3(0, 0, 0.03 * sin(a))
	if anim == "lauf":
		j[2] = Vector4(0.10, 0.10, 0.06, -0.10)
		j[3].x = 0.70
	elif anim == "laden":
		# Bilder 0-3 anschwellen, 4-7 blitzen (Schleife)
		var i := roundi(k * 7.0)
		j[3].z = [0.25, 0.5, 0.75, 0.95, 1.0, 1.0, 1.0, 1.0][i]
		j[10] = Vector4([0.3, 0.6, 0.85, 1.0, 1.0, 0.9, 1.0, 0.9][i], [0.0, 0.0, 0.35, 0.7, 1.0, 0.86, 1.05, 0.92][i], 0, 0)
		streck = [0.98, 0.95, 0.92, 0.90, 0.92, 0.90, 0.92, 0.90][i]
		rd.z = [0.0, 0.0, 0.0, 0.0, 0.03, -0.03, 0.03, -0.03][i]
		j[2] = Vector4(0.15, 0.0, 0.04, -0.12)
		j[3].x = 1.0
		j[3].w = 0.0
	elif anim == "gefangen":
		rd = Vector3(-0.05, 0.12 * sin(a), 0.08 * cos(a))
	_rumpf(j, Vector3.ZERO, streck, rd)


# ---------------------------------------------------------------- Wasser

static func _fisch(j: PackedVector4Array, anim: String, a: float) -> void:
	var rd := Vector3(0, -0.10 * sin(a + 0.7), 0.04 * sin(a))
	if anim == "lauf":
		j[2] = Vector4(0, 0.45 + 0.35 * sin(a), 0.10, 0.02)
		j[3].x = 0.50
		j[10] = Vector4(0.62 * sin(a), 0.30 * sin(a + 0.7), 0.35 * sin(a * 2.0), 0)
	elif anim == "gefangen":
		rd = Vector3(-0.10, 0.12 * sin(a), 0.14 * cos(a))
		j[10] = Vector4(0.45 * sin(2.0 * a), 0.2 * sin(2.0 * a), 0.4 * sin(2.0 * a), 0)
		j[2].y = 0.9
	elif anim == "besiegt":
		rd = Vector3.ZERO
		j[10] = Vector4(0.2, 0, 0, 0)
	_rumpf(j, Vector3.ZERO, 1.0, rd)


static func _qualle(j: PackedVector4Array, anim: String, a: float) -> void:
	# Schirm zieht sich zusammen und geht wieder auf
	var zug := sin(a) + 0.25 * sin(2.0 * a)
	var rd := Vector3(0, 0, 0.03 * sin(a))
	j[10] = Vector4(-zug, 0, 0, 0)
	if anim == "lauf":
		j[2] = Vector4(0.05, 0.25 + 0.15 * sin(a), 0.05, -0.02)
		j[3].x = 0.65
	elif anim == "gefangen":
		rd.z = 0.10 * sin(a)
		j[2].y = 0.8
	elif anim == "besiegt":
		j[10].x = 0.6
	_rumpf(j, Vector3(0, 0.04 + 0.03 * sin(a - 0.8) * float(anim == "lauf"), 0), 1.0 + 0.075 * zug * float(anim != "besiegt"), rd)


static func _seeigel(j: PackedVector4Array, anim: String, a: float) -> void:
	if anim == "lauf":
		j[2] = Vector4(0.10, 0.25, 0.05, -0.04)
		j[3].x = 0.70
	_rumpf(j, Vector3.ZERO, 1.0 + 0.025 * sin(a), Vector3(0, 0.04 * sin(a), 0.05 * sin(a)))


# ---------------------------------------------------------------- Boden

static func _hopsi(j: PackedVector4Array, anim: String, a: float, k: float) -> void:
	var rumpf := Vector3(0, 0.50, 0)
	var streck := 1.0
	var rd := Vector3(-0.08, 0, 0)
	var hl := Vector3(0.36, -0.42, 0.42)
	var hr := Vector3(-0.36, -0.42, 0.42)
	j[6] = Vector4(0.52, 0.065, 0.06, 0)
	j[7] = Vector4(-0.52, 0.065, 0.06, 0)
	if anim in ["lauf", "ausholen", "sprung", "landen"]:
		j[2] = Vector4(0, 0.35, 0.14, 0.0)
		j[3].x = 0.35
	match anim:
		"lauf":
			# sitzt und atmet mit der Kehle
			streck = 1.0 + 0.025 * sin(a)
			rumpf.y += 0.012 * sin(a)
			j[10].x = maxf(0.0, sin(a * 2.0))
			hl.y -= 0.012 * sin(a)
			hr.y -= 0.012 * sin(a)
		"ausholen":
			var t: float = [0.35, 0.75, 1.0, 0.92][roundi(k * 3.0)]
			streck = 1.0 - 0.24 * t
			rumpf.y -= 0.15 * t
			rd.x = -0.08 - 0.10 * t
			hl = Vector3(0.44, -0.42 + 0.17 * t, 0.42)
			hr = Vector3(-0.44, -0.42 + 0.17 * t, 0.42)
			j[2] = Vector4(0.12 * t, 0.1, 0.14, 0.18 * t)
			j[3].x = 0.75
		"sprung":
			# 0 abstoßen, 1 steigen, 2 oben, 3 fallen
			var i := roundi(k * 3.0)
			streck = [1.20, 1.13, 1.0, 1.06][i]
			rumpf.y = [0.80, 0.72, 0.62, 0.68][i]
			rd.x = [-0.40, -0.28, -0.05, 0.12][i]
			var f: Vector4 = [Vector4(0.36, 0.08, -0.34, 1.0), Vector4(0.42, 0.10, -0.36, 1.1), Vector4(0.56, 0.16, -0.05, 0.4), Vector4(0.52, 0.10, 0.20, -0.25)][i]
			j[6] = f
			j[7] = Vector4(-f.x, f.y, f.z, f.w)
			hl = [Vector3(0.48, 0.06, 0.40), Vector3(0.56, 0.12, 0.34), Vector3(0.64, 0.10, 0.28), Vector3(0.60, -0.02, 0.44)][i]
			hr = Vector3(-hl.x, hl.y, hl.z)
			j[2].y = [0.9, 1.0, 0.8, 0.6][i]
			j[2].w = [0.14, 0.12, 0.0, -0.16][i]
			j[3].x = 0.0
		"landen":
			var t: float = [1.0, 0.4][roundi(k)]
			streck = 1.0 - 0.20 * t
			rumpf.y -= 0.13 * t
			hl = Vector3(0.46, -0.42 + 0.14 * t, 0.42)
			hr = Vector3(-0.46, -0.42 + 0.14 * t, 0.42)
			j[2].x = 0.4 * t
		"gefangen":
			rumpf.y = 0.60
			rd = Vector3(-0.05, 0.12 * sin(a), 0.10 * cos(a))
			j[6] = Vector4(0.52, 0.12 + 0.05 * sin(a), 0.10, 0.4 + 0.3 * sin(a))
			j[7] = Vector4(-0.52, 0.12 - 0.05 * sin(a), 0.10, 0.4 - 0.3 * sin(a))
			hl = Vector3(0.60, 0.05 + 0.08 * sin(2.0 * a), 0.34)
			hr = Vector3(-0.60, 0.05 - 0.08 * sin(2.0 * a), 0.34)
			j[2].y = 0.8
		"besiegt":
			rd.x = 0
			j[6].x = 0.62
			j[7].x = -0.62
	_rumpf(j, rumpf, streck, rd, hl, hr)


static func _molch(j: PackedVector4Array, anim: String, a: float, k: float) -> void:
	var rumpf := Vector3(0, 0.375, -0.06)
	var rd := Vector3(-0.06, 0, 0)
	var kopf := Vector3(0, 0.30, 0.60)     # relativ zum Rumpf
	var kd := Vector3(0.05, -0.08, 0)
	var hoch := 0.0
	var backen := 0.0
	if anim in ["lauf", "spucken"]:
		j[2] = Vector4(0, 0.25, 0.10, 0.0)
		j[3].x = 0.45
	for i in 4:
		var links := 1.0 if i % 2 == 0 else -1.0
		j[6 + i] = Vector4(0.31 * links, 0.060, 0.24 if i < 2 else -0.36, 0)
	match anim:
		"lauf":
			for i in 4:
				# Kreuzgang: links vorn mit rechts hinten
				var b := a + (0.0 if i == 0 or i == 3 else PI)
				j[6 + i].z += 0.14 * cos(b)
				j[6 + i].y += 0.10 * maxf(0.0, -sin(b))
			rd.y = 0.10 * sin(a)
			rd.z = 0.05 * sin(a + 0.5)
			rumpf.y += 0.015 * sin(2.0 * a)
			kd.y += -0.10 * sin(a)
			kopf.y += 0.015 * sin(2.0 * a - 0.8)
		"spucken":
			# Bilder 0-5 aufrichten und Backen füllen, 6-9 pusten
			var i := roundi(k * 9.0)
			hoch = [0.25, 0.6, 0.9, 1.0, 1.0, 1.0, 0.75, 0.6, 0.4, 0.15][i]
			backen = [0.1, 0.35, 0.65, 0.9, 1.05, 1.1, 0.1, 0.0, 0.0, 0.0][i]
			var pust: float = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.9, 0.6, 0.2][i]
			j[2].y = [0.1, 0.05, 0.05, 0.10, 0.18, 0.28, 1.0, 1.0, 0.8, 0.4][i]
			j[3].z = [0.0, 0.0, 0.3, 0.5, 0.8, 1.0, 1.0, 0.8, 0.45, 0.0][i]
			j[3].x = 0.7
			kd.x = -0.30 * backen + 0.18 * pust
			kopf.z += 0.10 * pust - 0.06 * backen
		"gefangen":
			for i in 4:
				j[6 + i].y += 0.06 + 0.05 * sin(a + i * 1.6)
			rd = Vector3(-0.10, 0.10 * sin(a), 0.10 * cos(a))
			kd = Vector3(-0.10, 0.18 * sin(a), 0)
			j[2].y = 0.7
		"besiegt":
			for i in 4:
				j[6 + i].x *= 1.35
			kopf = Vector3(0, 0.22, 0.62)
	# Aufrichten: um die Hinterbeine drehen
	var dreh := Basis.from_euler(Vector3(-0.42 * hoch, 0, 0))
	var pol := Vector3(0, 0.16, -0.36)
	rumpf = pol + dreh * (rumpf - pol)
	rd.x -= 0.42 * hoch
	kopf = dreh * kopf
	j[0] = _v(rumpf, 1.0)
	j[1] = _v(rd)
	j[4] = _v(rumpf + kopf)
	j[5] = _v(kd)
	for i in 2:
		# Vorderfüße heben mit ab
		var f := Vector3(j[6 + i].x, j[6 + i].y, j[6 + i].z)
		j[6 + i] = _v(pol + dreh * (f - pol) + Vector3(0, 0.03, 0.08) * hoch)
	var pt := rumpf + Basis.from_euler(rd, EULER_ORDER_YXZ) * Vector3(0, -0.02, -0.42)
	pt.y = maxf(pt.y, 0.25)
	j[10] = _v(pt)
	for q in 4:
		var u := (q + 1) / 4.0
		var steil := -0.45 + 2.6 * u * u + 0.12 * sin(a - u * 2.0)
		pt += Vector3(0.28 * sin(a - u * 2.2) * u, sin(steil), -cos(steil)).normalized() * 0.215
		pt.y = maxf(pt.y, 0.12)
		j[11 + q] = _v(pt)
	j[15] = Vector4(backen, 0, 0, 0)


static func _schneemann(j: PackedVector4Array, anim: String, a: float, k: float) -> void:
	var rumpf := Vector3(0, 0.45, 0)
	var streck := 1.0
	var rd := Vector3.ZERO
	var kopf := Vector3(0, 0.78, 0.02)
	var kd := Vector3.ZERO
	var hl := Vector3(0.84, 0.10, 0.16)
	var hr := Vector3(-0.84, 0.10, 0.16)
	var weh := 0.0
	if anim in ["lauf", "werfen"]:
		j[2] = Vector4(0, 0.0, 0.10, 0.0)
		j[3].x = 0.65
	match anim:
		"lauf":
			# schaukelt von einer Seite auf die andere und rutscht dabei vorwärts
			rd = Vector3(0.05, 0.12 * sin(a), 0.09 * sin(a))
			rumpf.x = 0.03 * sin(a)
			streck = 1.0 + 0.035 * cos(2.0 * a)
			kd = Vector3(0, -0.06 * sin(a), -0.07 * sin(a - 0.6))
			kopf.y += 0.015 * cos(2.0 * a - 0.7)
			hl += Vector3(0, 0.08 * sin(a + 0.4), 0.10 * sin(a))
			hr += Vector3(0, -0.08 * sin(a + 0.4), -0.10 * sin(a))
			weh = 0.5
		"werfen":
			# Bilder 0-6 ausholen (Ball über dem Kopf), 7-9 werfen
			var i := roundi(k * 9.0)
			var t: float = [0.15, 0.45, 0.75, 0.95, 1.0, 1.05, 0.65, 0.0, -0.10, 0.0][i]
			var schwung := (0.22 * (1.0 - (i - 7) * 0.25)) if i >= 7 else 0.0
			rd = Vector3(-0.16 * t + schwung, -0.30 * t, 0.0)
			kd = Vector3(-0.10 * t + 0.4 * schwung, 0.10 * t, 0.0)
			hr = [Vector3(-0.80, 0.15, 0.30), Vector3(-0.85, 0.45, 0.10), Vector3(-0.80, 0.78, -0.12), Vector3(-0.74, 0.92, -0.20),
				Vector3(-0.72, 0.94, -0.24), Vector3(-0.72, 0.96, -0.27), Vector3(-0.68, 0.98, 0.20), Vector3(-0.50, 0.42, 0.74),
				Vector3(-0.44, 0.16, 0.78), Vector3(-0.60, 0.10, 0.55)][i]
			hl = Vector3(0.78, 0.16 + 0.24 * t, 0.36 + 0.10 * t)
			j[2] = Vector4(0, 0.75 if i >= 6 else 0.0, 0.12, 0.06)
			j[3].x = 0.85
			j[10].w = 0.0 if i >= 7 else 0.17
			weh = 0.3 + (0.5 if i >= 7 else 0.0)
		"gefangen":
			rd = Vector3(0, 0.12 * sin(a), 0.08 * cos(a))
			kd = Vector3(0, 0.20 * sin(a), -0.10 * cos(a))
			hl = Vector3(0.82, 0.40 + 0.10 * sin(2.0 * a), 0.16)
			hr = Vector3(-0.82, 0.40 - 0.10 * sin(2.0 * a), 0.16)
			j[2].y = 0.8
		"besiegt":
			kopf = Vector3(0, 0.68, 0.05)
			hl = Vector3(0.70, 0.02, 0.24)
			hr = Vector3(-0.70, 0.02, 0.24)
			j[2].y = 0.8
	_rumpf(j, rumpf, streck, rd, hl, hr)
	var kr := Basis.from_euler(rd, EULER_ORDER_YXZ)
	j[4] = _v(rumpf + kr * Vector3(kopf.x, kopf.y * streck, kopf.z))
	j[5] = _v(rd * 0.6 + kd)
	if anim == "werfen":
		var h := Vector3(j[9].x, j[9].y, j[9].z)
		j[10] = _v(h + Vector3(0.02, 0.17, 0.08), j[10].w)
	var hals := rumpf + kr * Vector3(-0.17, 0.42 * streck, 0.34)
	j[11] = _v(hals + kr * Vector3(-0.13 - 0.22 * weh, -0.36 + 0.12 * weh + 0.03 * sin(a), 0.10 + 0.05 * sin(a - 0.8)))


static func _pinguin(j: PackedVector4Array, anim: String, a: float) -> void:
	var rumpf := Vector3(0, 0.665, 0)
	var streck := 1.0
	var rd := Vector3.ZERO
	j[6] = Vector4(0.20, 0.060, 0.06, 0)
	j[7] = Vector4(-0.20, 0.060, 0.06, 0)
	match anim:
		"lauf":
			# watscheln: Gewicht aufs Standbein, das andere Bein schwingt nach vorn
			for s in 2:
				var b := a + PI * s
				j[6 + s] = Vector4(0.20 * (1 - 2 * s), 0.060 + 0.11 * maxf(0.0, -sin(b)), 0.05 + 0.18 * cos(b), -0.35 * maxf(0.0, -sin(b)))
			rd = Vector3(0.04, 0.16 * cos(a), 0.15 * sin(a))
			rumpf += Vector3(-0.05 * sin(a), 0.030 * absf(sin(a)), 0)
			j[10] = Vector4(0.50 + 0.18 * sin(a), 0.50 - 0.18 * sin(a), 0.6 * sin(a - 0.8), 0)
			j[2] = Vector4(0, 0.10, 0.10, 0.0)
			j[3].x = 0.40
		"sprung":
			streck = 1.07
			rumpf.y += 0.06
			rd = Vector3(-0.10, 0, 0.04 * sin(a))
			j[6] = Vector4(0.20, 0.090 + 0.03 * sin(a), 0.02, 0.45 + 0.25 * sin(a))
			j[7] = Vector4(-0.20, 0.090 - 0.03 * sin(a), 0.02, 0.45 - 0.25 * sin(a))
			var f := 1.55 + 0.75 * sin(a)
			j[10] = Vector4(f, f, -0.4, 0)
			j[2] = Vector4(0, 1.0, 0.08, 0.14)
			j[3].x = -0.5
		"gefangen":
			rumpf.y += 0.08
			rd = Vector3(-0.05, 0.12 * sin(a), 0.10 * cos(a))
			j[6] = Vector4(0.20, 0.11 + 0.04 * sin(a), 0.12, -0.4)
			j[7] = Vector4(-0.20, 0.11 - 0.04 * sin(a), 0.12, -0.4)
			j[10] = Vector4(1.0 + 0.4 * sin(2.0 * a), 1.0 + 0.4 * sin(2.0 * a), 0, 0)
			j[2].y = 0.8
		"besiegt":
			j[10] = Vector4(1.2, 1.2, 0, 0)
			j[6].x = 0.28
			j[7].x = -0.28
	_rumpf(j, rumpf, streck, rd)


# ---------------------------------------------------------------- Kanonen

static func _kanone(j: PackedVector4Array, anim: String, a: float, k: float, stein: bool) -> void:
	var rumpf := Vector3(0, 0.74 if stein else 0.70, 0.02)
	var streck := 1.0
	var rd := Vector3(0.0 if stein else -0.10, 0, 0)
	if anim in ["lauf", "laden", "schuss"]:
		j[2] = Vector4(0.12, 0.20, 0.08, 0.0)
		j[3].x = 0.60
	j[3].z = 0.35 + 0.15 * sin(a)
	match anim:
		"lauf":
			rd.x += 0.025 * sin(a)
			if stein:
				j[2].y = 0.25 + 0.06 * sin(a)
			else:
				streck = 1.0 + 0.018 * sin(a)
		"laden":
			var i := roundi(k * 7.0)
			j[10] = Vector4(0, k, 0.0 if stein else 0.4 + 0.6 * k, 0)
			j[3] = Vector4(0.6 + 0.35 * k, 0, 0.4 + 0.6 * k, i * 1.9)
			j[2] = Vector4(0.10, 0.2 + 0.35 * k * float(stein), 0.06, 0.0)
			# zittert vor Anspannung
			rumpf.x = 0.012 * (1 if i % 2 == 0 else -1) * k
			rumpf.z -= 0.07 * k
			rd.x -= 0.05 * k
		"schuss":
			var i := roundi(k * 7.0)
			var stoss: float = [1.0, 0.9, 0.65, 0.4, 0.2, 0.05, -0.04, 0.0][i]
			rumpf.z -= 0.22 * stoss
			rd.x -= 0.16 * stoss
			streck = 1.0 + 0.10 * stoss
			j[10].w = [1.0, 0.85, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0][i]
			j[3].w = i * 1.3
			j[3].z = maxf(0.35, stoss)
			j[2] = Vector4(0.45 * maxf(stoss, 0.0), 0.25 + 0.75 * maxf(stoss, 0.0) * float(stein), 0.06, 0)
		"gefangen":
			rd += Vector3(-0.05, 0.10 * sin(a), 0.06 * cos(a))
	_rumpf(j, rumpf, streck, rd)


static func _kugel(j: PackedVector4Array, anim: String, a: float) -> void:
	var rd := Vector3(0.05 * sin(a), 0.05 * cos(a), 0.10 * sin(a))
	if anim == "lauf":
		j[2] = Vector4(0, 0.45, 0.10, 0.0)
		j[3].x = 0.85
	elif anim == "gefangen":
		rd = Vector3(0, 0.15 * sin(a), 0.15 * cos(a))
	elif anim == "besiegt":
		rd = Vector3.ZERO
	_rumpf(j, Vector3.ZERO, 1.0, rd)


# ---------------------------------------------------------------- Helfer

## Rumpf setzen, Hände sind relativ zum Rumpf angegeben
static func _rumpf(j: PackedVector4Array, rumpf: Vector3, streck: float, rd: Vector3, hl := Vector3.ZERO, hr := Vector3.ZERO) -> void:
	var kr := Basis.from_euler(rd, EULER_ORDER_YXZ)
	j[0] = _v(rumpf, streck)
	j[1] = _v(rd)
	j[8] = _v(rumpf + kr * hl)
	j[9] = _v(rumpf + kr * hr)


static func _v(p: Vector3, w: float = 0.0) -> Vector4:
	return Vector4(p.x, p.y, p.z, w)
