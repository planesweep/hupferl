extends SceneTree
## Ein Test-Spieler läuft ein Level nach Plan durch (Tastendrücke wie ein Mensch), der Plan kommt von tools/wege_plan.py:
##   python tools/wege_plan.py levels/level_03.txt plan.json
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_wege.gd -- --level=3 --plan=plan.json [--stufe=1] [--gegner=1] [--grenze=400]
## Damit ist bewiesen, dass man durchkommt: Taktsteine, Geysire, Kissen, fahrende Bretter. Ohne --gegner=1 tun Gegner nicht weh.
## Zeigt Sekunden, Abstürze (Spalten) und wo er lange festhing. Nur mit leerem Spielstand-Ordner (APPDATA umlenken).

const T := 48.0
const TASTEN := {"l": KEY_LEFT, "r": KEY_RIGHT, "s": KEY_SPACE, "x": KEY_SHIFT}

var _args := {}
var _unten := {}
var _plan: Dictionary
var _weg: Dictionary
var _m: Node
var _p: Node2D
var _zug: Array = []
var _zeit := 0.0
var _luft := false
var _stoss := 0.0
var _takt := 0.0
var _anlauf := ""
var _anlauf_t := 0.0
var _ziel := Vector2i.ZERO


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		_args[t[0]] = t[1] if t.size() > 1 else "1"
	_los.call_deferred()


func _taste(k: String, an: bool) -> void:
	if _unten.get(k, false) == an:
		return
	_unten[k] = an
	var e := InputEventKey.new()
	e.keycode = TASTEN[k]
	e.physical_keycode = TASTEN[k]
	e.pressed = an
	Input.parse_input_event(e)


func _druecke(x: float, springen: bool, rennen: bool = false) -> void:
	_taste("l", x < 0.0)
	_taste("r", x > 0.0)
	_taste("s", springen)
	_taste("x", rennen)


func _los() -> void:
	var game: Node = root.get_node("Game")
	if FileAccess.file_exists(game.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_args.plan))
	_plan = plan.get("plan", {})
	_weg = plan.weg
	game.schwierigkeit = int(_args.get("stufe", "1"))
	game.lives = 99
	game.add_player("kb1", 0)
	seed(7)
	var n := int(_args.get("level", "1")) - 1
	game.start_level(n)
	while game.main == null or game.main.players.is_empty():
		await physics_frame
	_m = game.main
	_p = _m.players[0]
	var grenze := float(_args.get("grenze", "400"))
	var t := 0.0
	var weit := 0.0
	var alt := true
	var wo := {}
	var bestes := INF
	var seit := 0.0
	var haengt := {}
	var fertig := false
	while t < grenze:
		await physics_frame
		t += 1.0 / 60.0
		game.lives = 99
		if not is_instance_valid(_p) or _m.completing or _m.boss_active:
			fertig = true
			break
		if not _args.has("gegner"):
			_p.invuln = 5.0
		if not _p.is_normal():
			if alt:
				var s := int(_p.global_position.x / T)
				wo[s] = wo.get(s, 0) + 1
			alt = false
			_zug = []
			_druecke(0, false)
			continue
		alt = true
		weit = maxf(weit, _p.global_position.x)
		var d := _frei() if plan.frei else _laufe()
		if _args.has("laut") and int(t * 60.0) % int(_args.laut) == 0:
			print("[spur] %.2f x %.1f y %.1f v %s boden %s zug %s t %.2f ziel %s d %s" % [t, _p.global_position.x / T, _p.global_position.y / T, _p.velocity.round(), _p.is_on_floor(), _zug, _zeit, _ziel, d])
		if d < bestes - 0.5:
			bestes = d
			seit = t
		elif t - seit > 12.0:
			var s := int(_p.global_position.x / T)
			haengt[s] = haengt.get(s, 0) + 1
			seit = t
			_stoss = 0.7
	_druecke(0, false)
	var sp := func(w: Dictionary) -> String:
		var k := w.keys()
		k.sort()
		return ", ".join(k.map(func(a: int) -> String: return "%d%s" % [a, ":%dx" % w[a] if w[a] > 1 else ""]))
	print("[wege] %-5s %-20s %s %5.1f s, weit bis %d von %d, Abstürze %d (%s) hing bei (%s)" % [game.levels[n].label, game.levels[n].name, "ok    " if fertig else "FEHLER", t, int(weit / T), _m.cols,
			wo.values().reduce(func(a: int, b: int) -> int: return a + b, 0), sp.call(wo), sp.call(haengt)])
	quit(0 if fertig else 1)


# ---------------------------------------------------------------- Laufen und Springen

func _laufe() -> float:
	var pos := _p.global_position
	var v: Vector2 = _p.velocity
	_zeit += 1.0 / 60.0
	if _stoss > 0.0:
		# festgefahren: irgendwas tun
		_stoss -= 1.0 / 60.0
		_zug = []
		_druecke(1.0 if fmod(_stoss, 0.5) > 0.25 else -1.0, _stoss > 0.35)
		return INF
	var tx := floori(pos.x / T)
	var ty := floori((pos.y - 3.0) / T)
	var wind: bool = _m.aufwind_at(pos + Vector2(0, -8)) > 0.0 and not _p.is_on_floor()
	if _luft:
		_anlauf = ""
		if _p.is_on_floor() and _zeit > 0.08 or (_zeit > 0.25 and wind and not _zug.is_empty() and _zug[7] == "w" and absf(tx - float(_zug[5])) < 1.5) or _zeit > 3.4:
			_luft = false
			_zug = []
		else:
			_fliege_zug()
			return INF
	if not _p.is_on_floor() and not wind:
		# fällt gerade (weggestoßen, Brett weg): Richtung nächster bekannter Stand
		if v.y < -700.0:
			# ein Kissen oder eine Feder hat ihn geworfen: deren Zug nehmen
			for dy in 4:
				for dx in [0, 1, -1]:
					if _m.cell(tx + dx, ty + dy) in ["p", "^"] and _plan.has("s,%d,%d" % [tx + dx, ty + dy]):
						_zug = _plan["s,%d,%d" % [tx + dx, ty + dy]]
						_luft = true
						_zeit = 0.0
						_fliege_zug()
						return INF
		if _zeit > 0.25:
			_druecke(0.0, false)
		return INF
	var s := ""
	if wind and v.y > -60.0:
		for dy in [0, 1, -1]:
			for dx in [0, -1, 1]:
				if s == "" and _plan.has("w,%d,%d" % [tx + dx, ty + dy]):
					s = "w,%d,%d" % [tx + dx, ty + dy]
		if s == "" or v.y < -140.0 or absf(v.x) > 70.0:
			_mittig(pos, v)
			return INF
	elif wind:
		_mittig(pos, v)
		return INF
	else:
		for k in [Vector2i(0, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(-2, 0)]:
			if _weg.has("s,%d,%d" % [tx + k.x, ty + k.y]):
				s = "s,%d,%d" % [tx + k.x, ty + k.y]
				break
	if s == "" or not _plan.has(s):
		_druecke(1.0 if s != "" and _weg[s] < 0.1 else 0.0, false)      # steht schon neben dem Ziel
		return INF
	# einen Anlauf zu Ende bringen, auch wenn er dabei über andere Kacheln kommt
	if _anlauf != "" and _anlauf_t < 3.0 and absf((int(_anlauf.split(",")[1]) + 0.5) * T - pos.x) < 150.0:
		s = _anlauf
		_anlauf_t += 1.0 / 60.0
	else:
		_anlauf = s if _plan[s][0] == "lauf" else ""
		_anlauf_t = 0.0
	var z: Array = _plan[s]
	var teile := s.split(",")
	var mitte := (int(teile[1]) + 0.5) * T
	if _zug != z:
		_zug = z
		_zeit = 0.0
	var rest: float = _weg[s]
	if s[0] == "w":
		mitte = _windmitte(pos)
	var ab := mitte - pos.x
	var brett := _faehrt()
	match z[0]:
		"gehe":
			# auf ein fahrendes Brett erst, wenn es da ist; auf dem Brett stehen bleiben, bis fester Boden kommt
			var fest: bool = _steht_fest(int(z[5]), int(z[6]) + 1)
			var weiter: Array = _plan.get("s,%d,%d" % [int(z[5]), int(z[6])], [])
			var vorsicht: bool = not weiter.is_empty() and weiter[0] == "gehe" and not _steht_fest(int(weiter[5]), int(weiter[6]) + 1) and absf(v.x) > 80.0
			_druecke(z[1] if (fest or _bereit(z)) and not vorsicht else 0.0, false)
		"warte":
			_druecke(signf(ab) if absf(ab) > 6.0 else 0.0, false)
		"falle":
			_druecke(z[1] if float(z[2]) > 100.0 or absf(v.x) < float(z[2]) else 0.0, false)
			if absf(ab) > 14.0 and signf(ab) != signf(z[1]):
				_luft = true
				_zeit = 0.0
		"feder":
			# das Kissen wirft von selbst; nur in die Mitte stellen
			_druecke(signf(ab) if absf(ab) > 5.0 else 0.0, false)
			if v.y < -500.0:
				_luft = true
				_zeit = 0.0
		"sprung":
			if brett and absf(ab) < 26.0:
				if _bereit(z):
					_luft = true
					_zeit = 0.0
					_fliege_zug()
				else:
					_druecke(0.0, false)
			elif _m.cell(int(teile[1]), int(teile[2]) + 1) == "x" and absf(ab) < 24.0:
				# Wackelbrett: gleich weiter, bevor es fällt
				_luft = true
				_zeit = 0.0
				_fliege_zug()
			elif absf(ab) > (22.0 if _m.glatt else 7.0):
				_druecke(signf(ab) if absf(ab) > 20.0 or absf(v.x) < 60.0 else 0.0, false)
			elif absf(v.x) > (130.0 if _m.glatt else 40.0):
				_druecke(0.0, false)
			elif _bereit(z):
				_luft = true
				_zeit = 0.0
				_fliege_zug()
			else:
				_druecke(0.0, false)
		"lauf":
			# zwei Kacheln Anlauf, dann rennen und in der Mitte abspringen
			var r := float(z[1])
			if absf(v.x) > 340.0 and signf(v.x) == r and ab * r < 14.0:
				_luft = true
				_zeit = 0.0
				_fliege_zug()
			elif v.x * r > 60.0 and ab * r > -4.0:
				_druecke(r, false, true)
			elif ab * r < 88.0:
				_druecke(-r, false)
				_takt = 0.0
			elif _bereit(z, 0.75 if _m.glatt else 0.42):
				_druecke(r, false, true)
			else:
				_druecke(0.0, false)
	return rest


func _fliege_zug() -> void:
	if _zug.is_empty():
		return
	var r := float(_zug[1])
	var v := float(_zug[2])
	var halten := float(_zug[3])
	var wende := float(_zug[4])
	var vx: float = _p.velocity.x
	if _zeit > wende:
		if wende < 0.9:
			r = -r
		else:
			_druecke(0.0, false)
			return
	var x := r
	if v < 200.0 and vx * r > v:
		x = 0.0
	if _zug[7] == "w" and wende > 5.0:
		# rechtzeitig bremsen, damit er im Wind bleibt
		var weg := (float(_zug[5]) + 0.5) * T - _p.global_position.x
		if weg * r < vx * vx / 2400.0 + 6.0 and vx * r > 60.0:
			x = -r
	_druecke(x, _zug[0] in ["sprung", "lauf"] and _zeit < minf(halten, 0.6), v > 300.0)


## Im Aufwind: gegenlenken und über der Mitte des Windes bleiben
func _mittig(pos: Vector2, v: Vector2) -> void:
	var ab := _windmitte(pos) - pos.x - v.x * 0.18
	_druecke(signf(ab) if absf(ab) > 9.0 else 0.0, false)


func _windmitte(pos: Vector2) -> float:
	var x := floori(pos.x / T)
	var a := x
	var b := x
	while a > x - 5 and _m.aufwind_at(Vector2((a - 0.5) * T, pos.y - 8.0)) > 0.0:
		a -= 1
	while b < x + 5 and _m.aufwind_at(Vector2((b + 1.5) * T, pos.y - 8.0)) > 0.0:
		b += 1
	return (a + b + 1) * 0.5 * T


func _steht_fest(x: int, y: int) -> bool:
	var c: String = _m.cell(x, y)
	return c in ["#", "=", "x", "B", "s"] or _m.BLOCK_ITEMS.has(c)


## Steht er gerade auf einem fahrenden Brett?
func _faehrt() -> bool:
	for i in _p.get_slide_collision_count():
		var k: Object = _p.get_slide_collision(i).get_collider()
		if k is AnimatableBody2D and k.get_script() != null and k.get_script().resource_path.ends_with("mover.gd"):
			return true
	return false


## Ist das Ziel des Sprungs gerade da? Taktsteine müssen lange genug an sein, fahrende Bretter in der Nähe
func _bereit(z: Array, spaeter: float = 0.0) -> bool:
	var tx := int(z[5])
	var ty := int(z[6]) + 1
	var c: String = _m.cell(tx, ty)
	if z[7] == "w":
		# Geysir muss blasen
		for a in _m._aufwinde:
			if absf(a.global_position.x - (tx + 0.5) * T) <= (a.breite * 0.5 + 0.6) * T:
				var noch: float = a.noch()
				return noch > 1.5 + spaeter or (noch < 0.0 and noch > -0.45 - spaeter)
		return true
	if c in ["1", "2"]:
		for k in get_nodes_in_group("wechselhaft"):
			if k.get_script() != null and k.get_script().resource_path.ends_with("taktstein.gd") and absf(k.global_position.y - ty * T) < 4.0 and absf(k.global_position.x - (tx + 0.5) * T) <= k.breite * T * 0.5:
				# landet er, wenn das Brett da ist und noch kurz bleibt? Der Flug dauert je nach Höhe um die 0,7 s
				var hoch: float = (196.0 if z[0] == "lauf" else 168.0) + ty * T - _p.global_position.y
				var flug := spaeter + (0.413 if z[0] == "lauf" else 0.383) + sqrt(maxf(0.0, 2.0 * hoch / 2645.0)) if z[0] != "gehe" else 0.2
				var rest: float = k._rest()
				var bleibt := minf(1.1, k.dauer() - 1.1)
				return rest > flug + bleibt if k._dran() else (rest < flug - 0.06 and k.dauer() + rest > flug + bleibt)
	if c in ["#", "=", "x"] or _m.BLOCK_ITEMS.has(c) or c == "B":
		return true
	# fahrendes Brett
	for k in get_nodes_in_group("oneway"):
		if k is AnimatableBody2D and k.get_script() != null and k.get_script().resource_path.ends_with("mover.gd") and absf(k.global_position.y - (ty + 0.2) * T) < 40.0 and absf(k.global_position.x - (tx + 0.5) * T) < 60.0:
			return true
	return c == "." and false


# ---------------------------------------------------------------- Schwimmen und Fliegen

func _frei() -> float:
	var pos := _p.global_position + Vector2(0, -22)
	var hier := Vector2i(floori(pos.x / T), floori(pos.y / T))
	_zeit += 1.0 / 60.0
	_takt -= 1.0 / 60.0
	if _stoss > 0.0:
		_stoss -= 1.0 / 60.0
		_druecke(-1.0, fmod(_stoss, 0.3) > 0.15)
		return INF
	var k := hier
	if not _weg.has("%d,%d" % [k.x, k.y]):
		for n in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if _weg.has("%d,%d" % [k.x + n.x, k.y + n.y]):
				k += n
				break
	var d: float = _weg.get("%d,%d" % [k.x, k.y], INF)
	var rest := d
	for i in 2:
		for n in [Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT]:
			var e: float = _weg.get("%d,%d" % [k.x + n.x, k.y + n.y], INF)
			if e < d:
				d = e
				k += n
				break
	_ziel = k
	var ziel := (Vector2(k) + Vector2(0.5, 0.5)) * T
	# unter einer Decke tief genug bleiben, sonst stößt der Kopf an der Kante an
	if not _m.fliegen and not _weg.has("%d,%d" % [k.x, k.y - 1]) and _weg.has("%d,%d" % [k.x, k.y + 1]):
		ziel.y += 26.0
	var weg := ziel - pos
	var x := signf(weg.x) if absf(weg.x) > 9.0 else 0.0
	if _m.fliegen:
		_druecke(x, pos.y + _p.velocity.y * 0.22 > ziel.y)
	else:
		# Schwimmzug: kurz drücken, wieder loslassen
		if _takt <= 0.0 and pos.y + _p.velocity.y * 0.12 > ziel.y + 4.0:
			_takt = 0.26
		_druecke(x, _takt > 0.13)
	return rest
