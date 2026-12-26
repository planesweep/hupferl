extends "res://scripts/boss_hirn.gd"
## Papa-Kopf, der letzte Endgegner: schwebt, spuckt Feuer, schießt aus den Augen und plumpst in den Boden. Dort steckt er dann fest.
## Ab Phase 2 plumpst er zweimal (der erste ist manchmal nur angetäuscht) und dreht sich mit einem Feuerkringel.
## Ab Phase 3 spielt er Kuckuck: Er verschwindet im Boden, der rote Kreis verfolgt euch, und dann kommt er von unten.

var _ziel := Vector2.ZERO
var _hoch := 0.0
var _pause := 2.2
var _sinkt := 0.0
var _finte := false
var _winkel := 0.0


func starte() -> void:
	_hoch = b._floor_y - 188.0
	wechsel("taucht_auf")
	Sfx.papa("start", "kuckuck", 1.0, 0.0, true)


func tick(delta: float) -> void:
	t += delta
	if not zug in ["mund", "ruht", "ring"]:
		b._jaw = move_toward(b._jaw, 0.0, 3.0 * delta)
	if zug != "augen":
		b._glow = move_toward(b._glow, 0.0, 2.5 * delta)
	match zug:
		"taucht_auf":
			b._sink = move_toward(b._sink, 0.0, 420.0 * delta)
			if b._sink <= 0.0:
				wechsel("steigt")
		"steigt":
			b.global_position.y = move_toward(b.global_position.y, _hoch, 330.0 * delta)
			if b.global_position.y <= _hoch + 1.0:
				wechsel("schwebt")
				_pause = [1.9, 1.35, 0.95][phase() - 1] / b._tempo
		"schwebt", "pause": _schwebt(delta)
		"mund": _mund(delta)
		"augen": _augen(delta)
		"ring": _ring(delta)
		"plumps", "doppelplumps": _plumps(delta)
		"kuckuck": _kuckuck(delta)
		"ruht":
			if t > _pause:
				wechsel("taucht_auf")
				Sfx.papa("kuckuck", "kuckuck", 1.0, -4.0)


## Er zielt ein Stück voraus, wenn jemand rennt (nicht bei Leicht)
func _lauf() -> float:
	var z := ziel()
	return z.velocity.x * 0.35 if z and schwer() > 0 else 0.0


func _halb() -> float:
	return b.PAPA_W * 0.5 + 20.0


func _schwebt(delta: float) -> void:
	var g := grenzen()
	b.global_position.x += b.dir * [125.0, 165.0, 200.0][phase() - 1] * b._tempo * delta
	_oben(delta, sin(b._t * 1.6) * 16.0)
	if (b.global_position.x < g.x + _halb() and b.dir < 0.0) or (b.global_position.x > g.y - _halb() and b.dir > 0.0):
		b.dir = -b.dir
	if t > _pause:
		b.angriffe += 1
		wechsel(waehle([["mund", "augen", "plumps"], ["mund", "augen", "doppelplumps", "ring"], ["augen", "doppelplumps", "ring", "kuckuck"]][phase() - 1],
				["plumps", "doppelplumps", "kuckuck"]))


func _oben(delta: float, wippen: float = 0.0) -> void:
	b.global_position.y = lerpf(b.global_position.y, _hoch + wippen, 1.0 - exp(-3.0 * delta))


func _fertig() -> void:
	wechsel("schwebt")
	_pause = [1.6, 1.0, 0.7][phase() - 1] / b._tempo


func _mund(delta: float) -> void:
	_oben(delta)
	if teil == 0:
		teil = 1
		Sfx.play("boss_hit", 0.45, -6.0)
		Sfx.papa("feuer")
	b._jaw = move_toward(b._jaw, 1.0, delta / 0.45)
	if zahl < phase() and t > warnzeit(0.6) + zahl * 0.55:
		zahl += 1
		b._papa_spit()
	elif zahl >= phase() and t > warnzeit(0.6) + zahl * 0.55:
		_fertig()


func _augen(delta: float) -> void:
	_oben(delta)
	if teil == 0:
		teil = 1
		Sfx.papa("augen")
	b._glow = move_toward(b._glow, 1.0, delta / 0.6)
	if t > warnzeit(0.85) + zahl * 0.42:
		if zahl >= [0, 2, 2][schwer()] + phase():
			_fertig()
			return
		zahl += 1
		b._papa_eye_shot()


## Feuerkringel: Kügelchen fliegen reihum in alle Richtungen, die Lücke wandert mit
func _ring(delta: float) -> void:
	var g := grenzen()
	if teil == 0:
		b.global_position = b.global_position.move_toward(Vector2((g.x + g.y) * 0.5, _hoch - 20.0), 420.0 * delta)
		b._jaw = move_toward(b._jaw, 0.6, delta * 2.0)
		if t > warnzeit(0.9) and absf(b.global_position.x - (g.x + g.y) * 0.5) < 6.0:
			teil = 1
			t = 0.0
			_winkel = randf() * TAU
			_sinkt = 0.0
			Sfx.papa("lachen")
	else:
		_sinkt -= delta
		if _sinkt <= 0.0:
			_sinkt = 0.17 if schwer() > 0 else 0.30
			zahl += 1
			_winkel += 0.46
			var mitte: Vector2 = b.global_position + Vector2(0, -b._size.y * 0.42)
			for k in 2:
				schuss("fire", mitte + Vector2.from_angle(_winkel + PI * k) * 60.0, Vector2.from_angle(_winkel + PI * k) * 235.0 * b._tempo, 0.0, true)
			Sfx.play("fire", 1.2 + 0.02 * zahl, -11.0)
		if zahl >= [12, 14, 18][phase() - 1]:
			_fertig()


func _plumps(delta: float) -> void:
	var g := grenzen()
	match teil:
		0:
			_ziel = Vector2(b._papa_slam_x(clampf(ziel_x() + clampf(_lauf(), -90.0, 90.0), g.x + _halb(), g.y - _halb())), _hoch - 40.0)
			_finte = zug == "doppelplumps" and zahl == 0 and randf() < 0.4
			teil = 1
			t = 0.0
		1:
			# über einen Spieler schweben, dann runterplumpsen
			b.global_position = b.global_position.move_toward(_ziel, 560.0 * delta)
			if t > warnzeit(0.85 if zahl == 0 else 0.62):
				if _finte:
					# ätsch! Nur gezuckt
					_finte = false
					Sfx.papa("hihi", "boing", 1.2, -4.0)
					b._squash = 0.4
					teil = 0
					return
				teil = 2
				b._jaw = 0.6
				Sfx.play("throw", 0.5)
				Sfx.papa("plumps")
		2:
			b.global_position.y = minf(b._floor_y, b.global_position.y + 800.0 * delta)
			if b.global_position.y >= b._floor_y:
				zahl += 1
				b.erschuettert()
				b._pupst()   # zu viele Bohnen!
				if phase() >= 2:
					b._fontaene()
				if zug == "doppelplumps" and zahl < 2:
					teil = 4
					t = 0.0
				else:
					teil = 3
		3: _stecken(delta)
		4:
			# prallt ab und will gleich noch einmal
			b.global_position.y = move_toward(b.global_position.y, _hoch - 40.0, 620.0 * delta)
			if b.global_position.y <= _hoch - 38.0:
				teil = 0


## Bis zur Nase in den Boden: jetzt kann man draufhüpfen!
func _stecken(delta: float) -> void:
	b._sink = minf(b.PAPA_H * 0.52, b._sink + 760.0 * delta)
	if b._sink >= b.PAPA_H * 0.52:
		wechsel("ruht")
		_pause = Game.boss_pause([2.6, 2.1, 1.75][phase() - 1])
		Sfx.papa("schwindel")


func _kuckuck(delta: float) -> void:
	var g := grenzen()
	match teil:
		0:
			# hinunter und ganz verschwinden
			b.global_position.y = move_toward(b.global_position.y, b._floor_y, 700.0 * delta)
			if b.global_position.y >= b._floor_y:
				b._sink = minf(b.PAPA_H + 30.0, b._sink + 620.0 * delta)
				if b._sink >= b.PAPA_H + 30.0:
					teil = 1
					t = 0.0
					Sfx.papa("huhu", "kuckuck", 0.8, -3.0)
		1:
			# unter der Erde: der Kreis läuft hinterher und bleibt kurz vorher stehen
			if t < 1.5:
				_ziel = Vector2(b._papa_slam_x(clampf(ziel_x(), g.x + _halb(), g.y - _halb())), b._floor_y)
				b.global_position.x = move_toward(b.global_position.x, _ziel.x, 330.0 * b._tempo * delta)
			if int(t * 8.0) != int((t - delta) * 8.0):
				Effekte.staub(b.get_parent(), Vector2(b.global_position.x + randf_range(-50, 50), b._floor_y), 0.8)
				Game.main.camera.shake(2.5, 0.12)
			if t > 1.5 + warnzeit(0.55):
				teil = 2
				b.erschuettert()
				Sfx.play("spring", 0.6)
				Sfx.papa("kuckuck", "kuckuck", 1.0, 0.0, true)
		2:
			b._sink = maxf(0.0, b._sink - 1500.0 * delta)
			b._jaw = 1.0
			if b._sink <= 0.0:
				teil = 3
				t = 0.0
		3:
			if t > 0.35:
				_stecken(delta)


# ---------------------------------------------------------------- Treffer und Aussehen

func offen() -> bool:
	return zug == "ruht"


## Unter der Erde kann er niemandem etwas tun, und beim Einsinken schubst er nur
func harmlos() -> bool:
	return zug in ["ruht", "taucht_auf", "steigt"] or (zug in ["plumps", "doppelplumps"] and teil == 3) or (zug == "kuckuck" and (teil in [1, 3] or b._sink > b.PAPA_H * 0.5 and teil == 0))


func getroffen() -> void:
	if zug == "ruht":
		wechsel("taucht_auf")


func atempause() -> void:
	if not zug in ["ruht", "taucht_auf"]:
		wechsel("taucht_auf")


func landeplatz() -> Variant:
	if zug in ["plumps", "doppelplumps"] and teil in [1, 2]:
		return Vector2(_ziel.x, b._floor_y)
	if zug == "kuckuck" and teil == 1:
		return Vector2(b.global_position.x, b._floor_y)
	return null
