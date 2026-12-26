extends "res://scripts/boss_hirn.gd"
## Sturmvogel und Schattendrache: fliegen oben, kündigen jeden Sturz mit einem roten Kreis an und ruhen danach am Boden.
##   Vogel:  Sturz, Federn; ab Phase 2 zwei Stürze hintereinander und Tiefflug quer durch die Arena, ab Phase 3 Sturmböe
##   Drache: Feueratem (zielt voraus), Sturz; ab Phase 2 Feuerteppich und zwei Stürze, ab Phase 3 Feuersturm, dazu Drachlinge

var _ziel := Vector2.ZERO
var _hoch := 0.0            # Flughöhe (y)
var _feder_t := 1.0
var _pause := 2.0
var _seite := 1.0
var _x_alt := 0.0


func starte() -> void:
	_hoch = b._floor_y - (330.0 if b.variant == 3 else 255.0)
	wechsel("steigt")


func _drache() -> bool:
	return b.variant == 6


func tick(delta: float) -> void:
	t += delta
	match zug:
		"steigt":
			b.global_position.y = maxf(_hoch, b.global_position.y - 280.0 * delta)
			if b.global_position.y <= _hoch + 1.0:
				wechsel("fliegt")
				_pause = [2.3, 1.7, 1.2][phase() - 1] / b._tempo
		"fliegt", "pause": _fliegt(delta)
		"sturz", "doppelsturz": _stuerzt(delta)
		"tiefflug": _tief(delta)
		"boe": _boe(delta)
		"feuer": _speit(delta)
		"teppich": _teppich(delta)
		"ruht":
			if t > _pause:
				wechsel("steigt")


func _fliegt(delta: float) -> void:
	var g := grenzen()
	var rand := 60.0 if _drache() else 0.0
	b.global_position.x += b.dir * [165.0, 200.0, 235.0][phase() - 1] * delta * b._tempo
	b.global_position.y = lerpf(b.global_position.y, _hoch + sin(b._t * 2.0) * 30.0, 1.0 - exp(-4.0 * delta))
	if (b.global_position.x < g.x + rand and b.dir < 0.0) or (b.global_position.x > g.y - rand and b.dir > 0.0):
		b.dir = -b.dir
	if not _drache() and (phase() > 1 or schwer() > 0):
		_feder_t -= delta * b._tempo
		if _feder_t <= 0.0:
			_feder_t = [1.7, 1.2, 0.9][phase() - 1] * [1.6, 0.95, 0.68][schwer()]
			schuss("feather", b.global_position + Vector2(0, 10), Vector2.ZERO, 0.0)
	if t >= _pause:
		b.angriffe += 1
		var p := phase()
		if _drache():
			var leicht := [["feuer", "sturz"], ["sturz", "feuer", "teppich"], ["doppelsturz", "feuer", "teppich"]]
			var normal := [["feuer", "sturz"], ["feuer", "doppelsturz", "teppich"], ["feuer", "doppelsturz", "teppich", "boe"]]
			wechsel(waehle((leicht if schwer() == 0 else normal)[p - 1], ["sturz", "doppelsturz", "boe"]))
		else:
			wechsel(waehle([["sturz", "sturz"], ["doppelsturz", "tiefflug", "sturz"], ["doppelsturz", "tiefflug", "boe"]][p - 1], ["sturz", "doppelsturz", "boe"]))


# ---------------------------------------------------------------- Sturz

func _stuerzt(delta: float) -> void:
	var g := grenzen()
	var rand := 60.0 if _drache() else 0.0
	match teil:
		0:
			_ziel = Vector2(clampf(ziel_x(), g.x + rand, g.y - rand), b._floor_y)
			teil = 1
			t = 0.0
			Sfx.play("boss_hit", 1.1 if _drache() else 1.6, -7.0)
		1:
			# in der Luft stehen bleiben, der Landeplatz blinkt
			b.global_position.y = lerpf(b.global_position.y, _hoch - 26.0, 1.0 - exp(-6.0 * delta))
			if absf(_ziel.x - b.global_position.x) > 8.0:
				b.dir = signf(_ziel.x - b.global_position.x)
			if t > warnzeit((0.62 if zahl == 0 else 0.45) - (0.08 if _drache() and schwer() > 0 else -0.12 if schwer() == 0 else 0.0)):
				teil = 2
				Sfx.play("throw", 0.5 if _drache() else 0.7)
		2:
			var weg := _ziel - b.global_position
			if absf(weg.x) > 4.0:
				b.dir = signf(weg.x)
			b.global_position += weg.normalized() * minf((600.0 + 60.0 * (phase() - 1) + (110.0 if _drache() else 0.0)) * [0.85, 1.0, 1.1][schwer()] * delta, weg.length())
			if weg.length() < 6.0:
				b.erschuettert()
				zahl += 1
				if _drache() and phase() >= 2 and schwer() > 0:
					# der Aufprall schickt Feuerwellen los: erst drüberspringen, dann drauf!
					for s in [-1.0, 1.0]:
						welle(s, 225.0, 320.0, true)
				if zug == "doppelsturz" and zahl < 2:
					teil = 3
					t = 0.0
				else:
					if _drache() and phase() >= 3 and b.get_tree().get_nodes_in_group("enemies").is_empty():
						helfer("dragonling", 160.0)
					_ruhe([2.9, 2.6, 2.4][phase() - 1] if _drache() else 2.1)
		3:
			# gleich wieder hoch, der nächste Sturz kommt sofort
			b.global_position.y -= 430.0 * delta
			if b.global_position.y < _hoch + 40.0:
				teil = 0


func _ruhe(dauer: float) -> void:
	wechsel("ruht")
	_pause = Game.boss_pause(dauer)
	b._pupst()


# ---------------------------------------------------------------- Vogel: Tiefflug und Böe

## Fliegt an den Rand, taucht ab und saust knapp über dem Boden auf die andere Seite: drüberspringen oder aufs Brett
func _tief(delta: float) -> void:
	var g := grenzen()
	match teil:
		0:
			_seite = -signf(ziel_x() - (g.x + g.y) * 0.5)      # er kommt von dort, wo niemand ist
			if _seite == 0.0:
				_seite = 1.0
			teil = 1
		1:
			var ecke := Vector2(g.y if _seite > 0.0 else g.x, b._floor_y - 46.0)
			b.dir = -_seite
			b.global_position = b.global_position.move_toward(ecke, 520.0 * delta)
			if b.global_position.distance_to(ecke) < 6.0:
				teil = 2
				t = 0.0
				Sfx.play("boss_hit", 1.3, -5.0)
		2:
			# Anlauf: bläst Staub auf
			if int(t * 14.0) != int((t - delta) * 14.0):
				Effekte.staub(b.get_parent(), Vector2(b.global_position.x, b._floor_y), 0.6, _seite)
			if t > warnzeit(0.60):
				teil = 3
				Sfx.play("throw", 0.6)
		3:
			b.global_position.x -= _seite * [0.0, 520.0, 600.0][phase() - 1] * b._tempo * delta
			b.global_position.y = lerpf(b.global_position.y, b._floor_y - 6.0, 1.0 - exp(-8.0 * delta))
			if (_seite > 0.0 and b.global_position.x <= g.x) or (_seite < 0.0 and b.global_position.x >= g.y):
				wechsel("steigt")


## Schwebt in der Mitte und schlägt mit den Flügeln: der Wind schiebt alle weg, Federn fliegen waagrecht. Danach ist er erschöpft.
func _boe(delta: float) -> void:
	var g := grenzen()
	var mitte := Vector2((g.x + g.y) * 0.5, b._floor_y - 170.0)
	match teil:
		0:
			b.global_position = b.global_position.move_toward(mitte, 460.0 * delta)
			if b.global_position.distance_to(mitte) < 8.0:
				teil = 1
				t = 0.0
				_feder_t = warnzeit(0.6)
				Sfx.play("wonder", 0.5, -6.0)
				b.sage_einmal("boe", "Festhalten!")
		1:
			b.dir = 1.0 if ziel_x() > b.global_position.x else -1.0
			for p in Game.main.players:
				if p.is_normal():
					var weg := signf(p.global_position.x - b.global_position.x)
					p.velocity.x += weg * (760.0 if p.is_on_floor() else 420.0) * delta
			if int(t * 9.0) != int((t - delta) * 9.0):
				for s in [-1.0, 1.0]:
					Effekte.staub(b.get_parent(), Vector2(b.global_position.x + s * randf_range(40.0, 300.0), b._floor_y), 0.7, s)
			_feder_t -= delta
			if _feder_t <= 0.0:
				_feder_t = 0.62 / b._tempo
				zahl += 1
				# abwechselnd am Boden und in Kopfhöhe
				for s in [-1.0, 1.0]:
					var f := schuss("fire" if _drache() else "feather", Vector2(b.global_position.x + s * 70.0, b._floor_y - (20.0 if zahl % 2 == 0 else 96.0)), Vector2(s * 330.0, 0), 0.0)
					f.gerade = true
			if t > 3.1:
				teil = 2
		2:
			b.global_position.y = move_toward(b.global_position.y, b._floor_y, 420.0 * delta)
			if b.global_position.y >= b._floor_y - 1.0:
				b.erschuettert()
				_ruhe(2.5 if _drache() else 2.2)


# ---------------------------------------------------------------- Drache: Feuer

func _speit(delta: float) -> void:
	b.global_position.y = lerpf(b.global_position.y, _hoch + sin(b._t * 3.0) * 10.0, 1.0 - exp(-3.0 * delta))
	var z := ziel()
	if z and absf(z.global_position.x - b.global_position.x) > 8.0:
		b.dir = signf(z.global_position.x - b.global_position.x)
	if teil == 0:
		teil = 1
		_feder_t = warnzeit(0.55)
		Sfx.play("boss_hit", 0.6, -6.0)
	_feder_t -= delta
	if _feder_t > 0.0:
		return
	_feder_t = 0.14
	zahl += 1
	var maul: Vector2 = b._dragon_point(b.DRAGON_MOUTH)
	# er zielt dahin, wo jemand hinrennt (nicht bei Leicht)
	var voraus := Vector2(z.velocity.x * 0.42, 0) if z and schwer() > 0 and zahl % 2 == 0 else Vector2.ZERO
	var richtung := (z.global_position + voraus + Vector2(0, -20) - maul).normalized() if z else Vector2(b.dir, 0.5).normalized()
	schuss("fire", maul, richtung.rotated(randf_range(-0.12, 0.12)) * 370.0 * b._tempo, 230.0)
	Sfx.play("fire", randf_range(0.7, 0.9), -6.0)
	if zahl >= [7, 10, 12][phase() - 1] * (0.6 if schwer() == 0 else 1.0):
		wechsel("fliegt")
		_pause = [2.2, 1.5, 1.0][phase() - 1] / b._tempo * (0.6 if schwer() == 0 else 1.0)


## Fliegt von einer Seite zur anderen und lässt unter sich Feuersäulen aufgehen, immer mit Lücken zum Danebenstehen
func _teppich(delta: float) -> void:
	var g := grenzen()
	match teil:
		0:
			_seite = 1.0 if b.global_position.x < (g.x + g.y) * 0.5 else -1.0
			teil = 1
		1:
			var ecke := Vector2(g.x + 40.0 if _seite > 0.0 else g.y - 40.0, _hoch - 10.0)
			b.global_position = b.global_position.move_toward(ecke, 480.0 * delta)
			b.dir = _seite
			if b.global_position.distance_to(ecke) < 8.0:
				teil = 2
				t = 0.0
				_x_alt = b.global_position.x - _seite * 200.0
				Sfx.play("boss_hit", 0.6, -5.0)
		2:
			if t < 0.4:
				return
			b.global_position.x += _seite * 330.0 * b._tempo * delta
			b.global_position.y = lerpf(b.global_position.y, _hoch + sin(b._t * 5.0) * 12.0, 1.0 - exp(-3.0 * delta))
			if absf(b.global_position.x - _x_alt) > [200.0, 118.0, 112.0][schwer()]:
				_x_alt = b.global_position.x
				schlag("feuer", b.global_position.x, warnzeit(0.62), 0.6)
			if (_seite > 0.0 and b.global_position.x >= g.y - 40.0) or (_seite < 0.0 and b.global_position.x <= g.x + 40.0):
				wechsel("fliegt")
				_pause = 0.9


# ---------------------------------------------------------------- Treffer und Aussehen

func offen() -> bool:
	return zug == "ruht"


func harmlos() -> bool:
	return zug == "steigt"


func getroffen() -> void:
	if zug == "ruht":
		wechsel("steigt")


func atempause() -> void:
	if zug != "ruht":
		wechsel("steigt")


func landeplatz() -> Variant:
	return _ziel if zug in ["sturz", "doppelsturz"] and teil in [1, 2] else null


func pose() -> Array:
	if zug == "ruht":
		return ["schwindel", -1, 1.0]
	if zug == "feuer":
		return ["feuer", -1, 1.0]
	if (zug in ["sturz", "doppelsturz"] and teil == 2) or (zug == "tiefflug" and teil == 3 and not _drache()):
		return ["sturz", -1, 1.0]
	return ["fliegen", -1, 1.8 if zug == "boe" else 1.0]
