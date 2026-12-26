extends "res://scripts/boss_hirn.gd"
## Krake Krakus (unter Wasser): schwimmt, spritzt Tinte und sinkt zum Ausruhen auf den Grund.
## Ab Phase 2 Strudel: zieht alle an und platzt dann in einem Tintenring mit Lücken. Dazu rammt er quer durchs Becken (bei Leicht erst ab Phase 3).

var _schwimm_t := 0.0
var _seite := 1.0
var _hoehe := 0.0
var _pause := 1.6


func starte() -> void:
	wechsel("schwimmt")


func tick(delta: float) -> void:
	t += delta
	match zug:
		"schwimmt", "pause": _schwimmt(delta)
		"tinte":
			b._spritz = maxf(b._spritz, 0.5) if teil == 0 else b._spritz
			if teil == 0:
				teil = 1
				b._ink([1, 4, 5][schwer()] + phase())
			elif t > 0.5:
				_weiter()
		"sinkt":
			b.global_position.y = move_toward(b.global_position.y, b._floor_y, 250.0 * delta)
			if absf(b.global_position.y - b._floor_y) < 1.0:
				b.erschuettert()
				wechsel("ruht")
				_pause = Game.boss_pause(4.8)
				b._pupst()
		"ruht":
			if t > _pause:
				_weiter()
		"strudel": _strudel(delta)
		"ramme": _rammt(delta)


func _weiter() -> void:
	wechsel("schwimmt")
	_pause = [1.6, 1.25, 0.95][phase() - 1] / b._tempo


func _schwimmt(delta: float) -> void:
	_schwimm_t += delta * (1.0 + 0.18 * (phase() - 1))
	var g := grenzen()
	var hin := Vector2((g.x + g.y) * 0.5 + sin(_schwimm_t * 0.55) * (g.y - g.x) * 0.36, b._floor_y - 200.0 + sin(_schwimm_t * 1.1) * 100.0)
	var alt: float = b.global_position.x
	b.global_position = b.global_position.lerp(hin, 1.0 - exp(-1.6 * delta))
	if absf(b.global_position.x - alt) > 0.2:
		b.dir = signf(b.global_position.x - alt)
	if t > _pause:
		b.angriffe += 1
		wechsel(waehle([["tinte", "sinkt"], ["tinte", "sinkt", "strudel"] if schwer() == 0 else ["tinte", "ramme", "strudel"], ["tinte", "strudel", "ramme"]][phase() - 1], ["sinkt", "strudel", "ramme"]))


## Dreht sich, zieht alle sanft heran, dann platzt der Tintenring. In den Lücken kommt man durch. Danach ist ihm schwindelig.
func _strudel(delta: float) -> void:
	if teil == 0:
		b.drehung = sin(t * 26.0) * 0.16
		if int(t * 10.0) != int((t - delta) * 10.0):
			Effekte.teilchen(b.get_parent(), b.global_position + Vector2(0, -50), Color(0.8, 0.95, 1.0, 0.8), {"bild": "blase", "n": 4, "tempo": 160.0, "groesse": 14.0, "zeit": 0.8, "flaeche": 90.0, "ende": 0.4})
		for p in Game.main.players:
			if p.is_normal():
				var weg: Vector2 = b.global_position + Vector2(0, -50) - p.global_position
				if weg.length() < 420.0:
					p.velocity += weg.normalized() * 230.0 * delta
		if t > warnzeit(1.15):
			teil = 1
			t = 0.0
			b.drehung = 0.0
			b._spritz = 0.5
			Sfx.play("throw", 0.5)
			_ring()
	elif phase() >= 3 and schwer() > 0 and teil == 1 and t > 0.45:
		# in Phase 3 kommt gleich ein zweiter Ring hinterher
		teil = 2
		t = 0.0
		b._spritz = 0.5
		Sfx.play("throw", 0.65)
		_ring()
	elif t > 0.5:
		wechsel("sinkt")


## Tintenring mit Lücken
func _ring() -> void:
	var n := 9 if schwer() < 2 else 11
	var ab := randf() * TAU
	for i in n:
		schuss("ink", b.global_position + Vector2(0, -b._size.y * 0.45), Vector2.from_angle(ab + TAU * i / n) * 195.0 * b._tempo, 0.0)


## Zielt in eurer Höhe, holt Schwung und saust quer hinüber
func _rammt(delta: float) -> void:
	var g := grenzen()
	if teil == 0:
		var z := ziel()
		if t < warnzeit(0.55) and z:
			_hoehe = clampf(z.global_position.y + 20.0, b._floor_y - (330.0 if schwer() == 0 else 610.0), b._floor_y)      # oben verstecken hilft nicht
			_seite = signf(z.global_position.x - b.global_position.x) if absf(z.global_position.x - b.global_position.x) > 20.0 else b.dir
		b.dir = _seite
		b.global_position.y = lerpf(b.global_position.y, _hoehe, 1.0 - exp(-5.0 * delta))
		b.global_position.x = clampf(b.global_position.x - _seite * 60.0 * delta, g.x, g.y)
		b.drehung = sin(t * 34.0) * 0.07
		if t > warnzeit(0.95):
			teil = 1
			b.drehung = 0.0
			Sfx.play("swim", 0.5)
	else:
		b.global_position.x += _seite * 470.0 * b._tempo * delta
		if int(t * 20.0) != int((t - delta) * 20.0):
			Effekte.teilchen(b.get_parent(), b.global_position + Vector2(-_seite * 50.0, -50), Color(1, 1, 1, 0.8), {"bild": "blase", "n": 3, "tempo": 60.0, "groesse": 14.0, "zeit": 0.8, "schwere": -160.0, "flaeche": 30.0, "ende": 0.8})
		if (_seite > 0.0 and b.global_position.x >= g.y) or (_seite < 0.0 and b.global_position.x <= g.x):
			b.erschuettert()
			wechsel("sinkt")


func offen() -> bool:
	return zug == "ruht"


func harmlos() -> bool:
	return zug == "sinkt"


func getroffen() -> void:
	b.drehung = 0.0
	if zug == "ruht":
		_weiter()


func atempause() -> void:
	b.drehung = 0.0
	if zug != "ruht":
		_weiter()


func pose() -> Array:
	if zug == "ruht":
		return ["schwindel", -1, 1.0]
	if b._spritz > 0.0:
		return ["spritzen", int((1.0 - b._spritz / 0.5) * 6.0), 1.0]
	return ["schwimmen", -1, 2.2 if zug in ["strudel", "ramme"] else 1.0]
