extends RefCounted
## Bewegungen der Bewohner mit eigenem Körper: Schildi (Schildkröte), Wolle (Wolkenschaf), dazu die Sachen der Bewohner.
## pose() liefert die Werte "j" für bewohner_*.gdshaderinc, Aufteilung wie bei den Gegnern (gegner_basis.gdshaderinc).

const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")
const WINKEL := {"winken": 0.62, "tanzen": 0.75, "pups": 1.10}


static func winkel(name: String, anim: String, i: int) -> float:
	if name == "bewohner_dinge":
		return 0.0
	var y: float = FigurAnim.BEWOHNER_FORM[name].yaw
	if anim == "drehen":
		return y * Drehung.ANTEIL[i]
	return minf(y, WINKEL.get(anim, 9.0)) if anim != "pups" else 1.10


static func pose(name: String, anim: String, i: int) -> PackedVector4Array:
	var j := PackedVector4Array()
	j.resize(32)
	if name == "bewohner_dinge":
		j[0].x = FigurAnim.DINGE.anim[anim].start + i
		return j
	var n: int = FigurAnim.bewohner_plan(name)[anim].n
	var a := TAU * i / float(n)
	var b := 0.0             # Umdrehen: 0 ... 1 ... 0, der Kopf schaut voraus
	if anim == "drehen":
		b = sin(PI * Drehung.mitte(i))
		a = TAU * i / 12.0
	return _schildi(j, anim, i, a, b) if name == "bewohner_schildi" else _wolle(j, anim, i, a, b)


## Lider beim Blinzeln (12 Bilder), sonst offen
static func _lid(anim: String, i: int, b: float) -> float:
	if anim == "blinzeln":
		return [0.0, 0.0, 0.0, 0.55, 1.0, 1.0, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0][i]
	return 1.0 if anim == "drehen" and i == 2 else 0.4 * b


static func _schildi(j: PackedVector4Array, anim: String, i: int, a: float, b: float) -> PackedVector4Array:
	var rumpf := Vector3(0, 0.03 * sin(a), 0)
	var rd := Vector3(0.03 * sin(a - 0.6), 0, 0.02 * cos(a))
	var kopf := Vector3(0, 0.30, 0.98)
	var kd := Vector3(0.03 * sin(a - 1.0), -0.16, 0.03 * sin(a))
	var fl := Vector4(0.30 * sin(a), 0.30 * sin(a), 0.22 * cos(a), 0.22 * cos(a + PI))
	var lid := _lid(anim, i, b)
	var mund := 0.35
	var blick := Vector2(-0.05, 0.02)
	var braue := 0.0
	var streck := 1.0
	match anim:
		"schwimmen":
			# kräftige Züge, der Körper wippt mit
			rumpf.y = 0.05 * sin(a + 0.5)
			rd.x = 0.08 * sin(a)
			fl = Vector4(0.75 * sin(a), 0.75 * sin(a), 0.45 * cos(a), -0.45 * cos(a))
			kopf.z = 1.02 + 0.03 * cos(a)
			mund = 0.55
		"winken":
			var w := sin(a * 2.0)
			fl.x = 1.05 + 0.40 * w
			rd.z = 0.10
			kd = Vector3(-0.05, -0.10, -0.12 + 0.05 * w)
			mund = 0.95
			braue = -0.5
		"tanzen":
			# lacht sich kaputt und schaukelt
			var s := sin(a * 2.0)
			rumpf.y = 0.07 * absf(s)
			rd = Vector3(0.05 * cos(a * 2.0), 0.14 * s, 0.16 * s)
			fl = Vector4(0.6 * s, -0.6 * s, 0.4 * s, -0.4 * s)
			kd = Vector3(-0.16, 0, -0.18 * s)
			mund = 1.0
			lid = 1.0 if i % 8 > 2 else 0.0
			braue = -0.8
		"pups":
			var druck: float = [0.45, 0.85, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][i]
			var los: float = [0.0, 0.0, 0.0, 0.0, 1.0, 0.8, 1.0, 0.3, 0.0, 0.0][i]
			rumpf.z = -0.06 * druck + 0.10 * los
			rumpf.y = 0.02 * (1.0 if i % 2 == 0 else -1.0) * druck
			rd.x = 0.22 * druck + 0.10 * los
			streck = 1.0 - 0.06 * druck
			kopf.z = 0.98 - 0.16 * druck + 0.08 * los
			lid = maxf(0.0, druck * 1.1 - 0.1) if i < 4 else (1.0 if i > 6 else 0.0)
			mund = 0.0 if i < 4 else 1.0
			braue = 0.9 * druck - 0.9 * los
			fl = Vector4(-0.3 * druck + 0.5 * los, -0.3 * druck + 0.5 * los, 0.3, 0.3)
		"drehen":
			kd.y -= 0.45 * b
			rd.z += 0.10 * b
			fl.x += 0.35 * b
	j[0] = _v(rumpf, streck)
	j[1] = _v(rd)
	j[2] = Vector4(lid, mund, blick.x, blick.y)
	j[3] = Vector4(braue, 0, 0, a)
	var r := Basis.from_euler(rd, EULER_ORDER_YXZ)
	j[4] = _v(rumpf + r * kopf)
	j[5] = _v(kd + rd * 0.5)
	j[6] = fl
	return j


static func _wolle(j: PackedVector4Array, anim: String, i: int, a: float, b: float) -> PackedVector4Array:
	var rumpf := Vector3(0, 0.03 * sin(a), 0)
	var rd := Vector3(0.02 * cos(a), 0, 0.02 * sin(a))
	var kopf := Vector3(0, 0.30, 0.66)
	var kd := Vector3(0.03 * sin(a - 0.8), -0.12, 0.04 * sin(a))
	var bein := Vector4(0.22 * sin(a), 0.22 * sin(a + 1.6), 0.22 * sin(a + 0.8), 0.22 * sin(a + 2.4))
	var lid := _lid(anim, i, b)
	var mund := 0.35
	var blick := Vector2(-0.05, 0.0)
	var braue := 0.0
	var ohr := 0.12 * sin(a - 0.5)
	var streck := 1.0 + 0.02 * sin(a)
	match anim:
		"winken":
			var w := sin(a * 2.0)
			bein.x = 1.55 + 0.38 * w
			rd.z = 0.08
			kd = Vector3(-0.08, -0.10, -0.14 + 0.05 * w)
			mund = 0.95
			ohr = 0.5 + 0.3 * w
			braue = -0.6
		"tanzen":
			var s := sin(a * 2.0)
			rumpf.y = 0.09 * absf(s)
			rd = Vector3(0, 0.20 * s, 0.17 * s)
			kd = Vector3(-0.14, 0, -0.22 * s)
			bein = Vector4(0.7 * s, -0.7 * s, -0.7 * s, 0.7 * s)
			mund = 1.0
			lid = 1.0 if i % 8 > 2 else 0.0
			ohr = 0.9 * absf(s)
			braue = -0.8
		"pups":
			var druck: float = [0.45, 0.85, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][i]
			var los: float = [0.0, 0.0, 0.0, 0.0, 1.0, 0.8, 1.0, 0.3, 0.0, 0.0][i]
			rumpf = Vector3(0, 0.02 * (1.0 if i % 2 == 0 else -1.0) * druck + 0.06 * los, -0.05 * druck + 0.09 * los)
			rd.x = 0.30 * druck
			streck = 1.0 - 0.10 * druck + 0.08 * los
			lid = 1.0 if i in [2, 3, 7, 8, 9] else 0.0
			mund = 0.0 if i < 4 else 1.0
			braue = 0.9 * druck - 0.9 * los
			ohr = 0.9 * los - 0.3 * druck
			bein = Vector4(-0.5, -0.4, -0.5, -0.4) * druck + Vector4(0.6, 0.5, -0.6, -0.5) * los
		"schlafen":
			var atem := sin(a)
			streck = 1.0 + 0.045 * atem
			rumpf.y = 0.02 * atem
			kopf = Vector3(0, 0.12 + 0.02 * atem, 0.66)
			kd = Vector3(0.26, -0.10, 0.16)
			lid = 1.0
			mund = 0.20 + 0.18 * maxf(0.0, atem)
			ohr = -0.35
			bein = Vector4(1.42, 1.50, -1.45, -1.38)     # alle viere von sich gestreckt
		"drehen":
			kd.y -= 0.45 * b
			rd.z += 0.08 * b
			ohr += 0.5 * b
	j[0] = _v(rumpf, streck)
	j[1] = _v(rd)
	j[2] = Vector4(lid, mund, blick.x, blick.y)
	j[3] = Vector4(braue, 0, 0, a)
	var r := Basis.from_euler(rd, EULER_ORDER_YXZ)
	j[4] = _v(rumpf + r * kopf)
	j[5] = _v(kd + rd * 0.5)
	j[6] = bein
	j[7] = Vector4(ohr, 0, 0, 0)
	return j


static func _v(p: Vector3, w: float = 0.0) -> Vector4:
	return Vector4(p.x, p.y, p.z, w)
