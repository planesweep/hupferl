extends SceneTree
## Misst, wie schwer die Endgegner sind. Ein Test-Spieler mit menschlicher Reaktionszeit und Ungenauigkeit drückt echte Tasten:
## Er weicht Geschossen aus, wartet auf die Chance und springt drauf. Ergebnis je Endgegner: Sekunden bis zum Sieg, Treffer, verlorene Leben.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_schwierigkeit.gd -- --level=4 --stufe=1 --runden=5
##     --spieler=2      zu zweit
##     --form=blase     mit Blasenstab (oder gross, feuer)
##     --wild          springt auf alles, was sich bewegt, statt auf die Chance zu warten
##     --traege=0.35    Reaktionszeit in Sekunden (0.22 = geübt, 0.4 = Kind)

const TASTEN := [
	{"l": KEY_LEFT, "r": KEY_RIGHT, "s": KEY_SPACE, "x": KEY_SHIFT},
	{"l": KEY_A, "r": KEY_D, "s": KEY_W, "x": KEY_Q},
]
const GRENZE := 240.0      # länger dauert kein Kampf

var _args := {}
var _game: Node
var _gedaechtnis: Array = []       # was der Spieler vor kurzem gesehen hat
var _hirn: Array = []
var _druck := {}
var _woran := {}                   # was wie oft getroffen hat


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		_args[t[0]] = t[1] if t.size() > 1 else "1"
	_los.call_deferred()


func _los() -> void:
	_game = root.get_node("Game")
	if FileAccess.file_exists(_game.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	var level := int(_args.get("level", 4))
	var runden := int(_args.get("runden", 5))
	var n := clampi(int(_args.get("spieler", 1)), 1, 2)
	_game.schwierigkeit = int(_args.get("stufe", 1))
	for i in n:
		_game.add_player(["kb1", "kb2"][i], 0)
	var zeiten: Array[float] = []
	var verluste := 0
	var treffer := 0
	var gewonnen := 0
	var name_ := ""
	var hp := 0
	for r in runden:
		seed(1000 + r)
		var e: Dictionary = await _kampf(level)
		name_ = e.name
		hp = e.hp
		zeiten.append(e.zeit)
		verluste += e.verluste
		treffer += e.treffer
		gewonnen += int(e.sieg)
	zeiten.sort()
	print("[schwer] %-14s %-7s Leben %2d  Sieg %d/%d  Zeit %5.1f s (%.0f bis %.0f)  Treffer kassiert %.1f  Leben verloren %.1f" % [name_,
			_game.STUFEN[_game.schwierigkeit], hp, gewonnen, runden, zeiten[zeiten.size() / 2], zeiten[0], zeiten[-1],
			treffer / float(runden), verluste / float(runden)], "  ", _woran)
	quit()


func _kampf(level: int) -> Dictionary:
	_game.lives = 90
	for e in _game.joined:
		e.form = _args.get("form", "normal")
	_game.start_level(level - 1)
	await _bilder(4)
	while _game.main == null or _game.main.boss == null:
		await physics_frame
	var m: Node = _game.main
	for p in m.players:
		p.global_position = Vector2(m.arena_left + 2.6 * m.T, m.ground_y_below(m.arena_left + 2.6 * m.T, 0) - 2.0)
		p.velocity = Vector2.ZERO
	_hirn = []
	for p in m.players:
		_hirn.append({"fehler": 0.0, "zug": 0.0, "hoch": 0.0, "flucht": 0.0, "flucht_x": 0.0, "schuss": 0.0, "uebersehen": {}, "nah": ""})
	_gedaechtnis = []
	var treffer := 0
	var leben: int = _game.lives
	var alt := {}
	var t := 0.0
	var tot := 0
	var hp := 0
	while t < GRENZE and not m.boss_done:
		await physics_frame
		t += 1.0 / 60.0
		if _game.main != m:
			break
		if m.boss_active and is_instance_valid(m.boss):
			hp = maxi(hp, m.boss.max_hp)
			_merke(m)
		for i in m.players.size():
			var p: Node = m.players[i]
			var jetzt := [p.form, p.is_normal()]
			if alt.has(i) and (alt[i][0] != "normal" and p.form == "normal" or alt[i][1] and not p.is_normal()):
				treffer += 1
				_woran[_hirn[i].nah] = _woran.get(_hirn[i].nah, 0) + 1
			alt[i] = jetzt
			_hirn[i].nah = _naechste_gefahr(m, p)
			_denke(m, p, i, 1.0 / 60.0)
	if not m.boss_done and is_instance_valid(m.boss):
		print("[schwer] nicht geschafft: ", m.boss.display_name, " hp ", m.boss.hp, " Zustand ", m.boss._state, " Zeitlupe ", Engine.time_scale, " bei ", m.boss.global_position, " Spieler ",
				m.players.map(func(p: Node) -> String: return "%s %s %s" % [p.global_position, p.velocity, p.state]))
	tot = leben - _game.lives
	var name_: String = m.boss.display_name if is_instance_valid(m.boss) else "?"
	for i in m.players.size():
		for k in TASTEN[i].values():
			_taste(k, false)
	return {"zeit": t, "sieg": m.boss_done, "verluste": tot, "treffer": treffer, "name": name_, "hp": hp}


## Was ist gerade am nächsten dran? (nur für die Auswertung)
func _naechste_gefahr(m: Node, p: Node) -> String:
	var mitte: Vector2 = p.global_position - Vector2(0, p.body_size().y * 0.5)
	if is_instance_valid(m.boss) and not m.boss_done and m.boss._hit_rect().grow(56.0).has_point(mitte):
		return "Körper " + m.boss._state if m.boss.variant in [3, 5, 6, 7] else "Körper"
	for e in get_nodes_in_group("enemies"):
		if not e.is_defeated() and e.global_position.distance_to(mitte) < 60.0:
			return "Helfer"
	for k in m.world.get_children():
		if k.get_script() != null and k.global_position.distance_to(mitte) < 70.0:
			var pfad: String = k.get_script().resource_path
			if pfad.ends_with("boss_welle.gd"):
				return "Welle"
			if pfad.ends_with("boss_projectile.gd"):
				return "Geschoss"
	return "?"


func _bilder(n: int) -> void:
	for i in n:
		await physics_frame


func _taste(k: int, an: bool) -> void:
	if _druck.get(k, false) == an:
		return
	_druck[k] = an
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = an
	Input.parse_input_event(e)


## Menschen sehen alles ein wenig verspätet
func _merke(m: Node) -> void:
	var b: Node = m.boss
	var bild := {"r": b._hit_rect(), "s": b._state, "v": b.velocity, "wirr": b._dizzy > 0.0, "zu": b._invuln > 0.0, "boden": b.is_on_floor(), "x": b.global_position.x,
			"stoss": b.get("_ansturm") != null and b._ansturm > 0.0}
	_gedaechtnis.append(bild)
	var n := int(float(_args.get("traege", 0.25)) * 60.0)
	while _gedaechtnis.size() > n + 1:
		_gedaechtnis.pop_front()


func _denke(m: Node, p: Node, i: int, d: float) -> void:
	var h: Dictionary = _hirn[i]
	var t: Dictionary = TASTEN[i]
	if _gedaechtnis.is_empty() or not p.is_normal():
		for k in t.values():
			_taste(k, false)
		return
	var b: Dictionary = _gedaechtnis[0]
	var r: Rect2 = b.r
	var pos: Vector2 = p.global_position
	var dx: float = r.get_center().x - pos.x
	var art: int = m.boss.variant
	var ruht: bool = b.s == "rest"
	var fliegt: bool = art in [3, 6, 7]
	var chance: bool = not b.zu and (ruht or (not fliegt and b.boden and (b.wirr or _args.has("wild") or m.underwater)))
	var x := 0.0
	var springen := false
	h.zug = maxf(0.0, h.zug - d)
	h.hoch = maxf(0.0, h.hoch - d)
	h.flucht = maxf(0.0, h.flucht - d)
	h.schuss = maxf(0.0, h.schuss - d)

	# 1. Gefahr?
	var g := _gefahr(m, p, h)
	if m.underwater:
		# schwimmen: über den Kraken, dann drauf sinken
		var ueber: bool = pos.y < r.position.y - 26.0
		if b.zu:
			x = -signf(dx) if absf(dx) < 260.0 else 0.0
			springen = pos.y > r.position.y - 90.0
		elif ueber:
			x = signf(dx) if absf(dx) > 14.0 else 0.0
			springen = absf(dx) > 90.0 and pos.y > r.position.y - 110.0
		else:
			x = -signf(dx) if absf(dx) < 130.0 else (signf(dx) if absf(dx) > 190.0 else 0.0)
			springen = true
		if g != Vector2.ZERO:
			x = -signf(g.x)
		if springen and h.zug <= 0.0:
			h.zug = 0.30
			h.hoch = 0.12
		springen = h.hoch > 0.0
	elif not p.is_on_floor():
		# in der Luft: zum Kopf steuern oder ausweichen
		if chance and pos.y < r.position.y + 40.0:
			x = signf(dx) if absf(dx) > 12.0 else 0.0
		elif g != Vector2.ZERO:
			x = -signf(g.x)
		else:
			x = signf(p.velocity.x) if absf(p.velocity.x) > 40.0 else 0.0
		springen = p.velocity.y < 0.0
	else:
		h.fehler = h.fehler if h.fehler != 0.0 else clampf(randfn(0.0, 32.0), -45.0, 60.0)
		if g != Vector2.ZERO:
			if g.y > 0.0:
				springen = true
				x = signf(p.velocity.x)
			else:
				h.flucht = 0.25
				h.flucht_x = -signf(g.x) if g.x != 0.0 else 1.0
		if h.flucht > 0.0:
			x = h.flucht_x
		elif not springen:
			if chance:
				var weit: float = 172.0 + h.fehler + clampf(b.v.x * -signf(dx) * 0.5, -40.0, 90.0)
				if absf(dx) < 105.0:
					# zu nah: erst Anlauf nehmen
					x = -signf(dx)
					if _am_rand(m, pos.x, x):
						springen = true
						x = signf(dx)
				elif absf(dx) <= weit:
					x = signf(dx)
					springen = true
					h.fehler = 0.0
				else:
					x = signf(dx)
			else:
				# Abstand halten
				var ab := 240.0 if not fliegt else 170.0
				if b.stoss or (not fliegt and not b.boden):
					ab = 300.0
				if b.s in ["ziel", "dive", "aim", "drop"]:
					# Landeplatz ist zu sehen: weg von dort
					ab = 230.0
					dx = m.boss._dive_target.x - pos.x
				if absf(dx) < ab:
					x = -signf(dx) if dx != 0.0 else 1.0
					if _am_rand(m, pos.x, x):
						# in der Ecke: unter dem Gegner durch oder drüber
						x = -x
						springen = not fliegt and absf(dx) < 190.0
				elif absf(dx) > ab + 160.0:
					x = signf(dx)
	if p.form in ["blase", "feuer"] and h.schuss <= 0.0 and absf(dx) < 420.0 and signf(dx) == float(p.facing):
		h.schuss = randf_range(0.35, 0.7)
	_taste(t.x, h.schuss > 0.25)
	_taste(t.l, x < 0.0)
	_taste(t.r, x > 0.0)
	# Taste loslassen, damit der nächste Sprung zählt
	_taste(t.s, springen and not (p.is_on_floor() and p._prev_jump))


func _am_rand(m: Node, x: float, zu: float) -> bool:
	return (zu < 0.0 and x < m.arena_left + 50.0) or (zu > 0.0 and x > m.level_size.x - 50.0)


## Kommt etwas geflogen? Gibt den Ort des Einschlags relativ zum Spieler zurück; y > 0 heißt drüberspringen. Manches wird übersehen.
func _gefahr(m: Node, p: Node, h: Dictionary) -> Vector2:
	var mitte: Vector2 = p.global_position - Vector2(0, p.body_size().y * 0.5)
	var naechste := Vector2.ZERO
	var wann := 9.0
	for k in m.world.get_children():
		if k is CharacterBody2D or not k is Node2D or k.get_script() == null:
			continue
		var pfad: String = k.get_script().resource_path
		if not (pfad.ends_with("boss_projectile.gd") or pfad.ends_with("boss_welle.gd")):
			continue
		var id: int = k.get_instance_id()
		if not h.uebersehen.has(id):
			h.uebersehen[id] = randf() < 0.18
		if h.uebersehen[id]:
			continue
		var v: Vector2 = k.velocity
		var g: float = k.gravity_strength if "gravity_strength" in k else 0.0
		for s in range(1, 9):
			var t := s * 0.07
			var o: Vector2 = k.global_position + v * t + Vector2(0, 0.5 * g * t * t)
			var w: Vector2 = o - mitte - p.velocity * Vector2(t, 0)
			if absf(w.x) < 34.0 and absf(w.y) < p.body_size().y * 0.5 + 16.0 and t < wann:
				wann = t
				var flach: bool = absf(v.x) > absf(v.y + g * t) * 1.3 and o.y > p.global_position.y - 40.0
				naechste = Vector2(w.x if absf(w.x) > 2.0 else signf(v.x), 1.0 if flach else -1.0)
				if flach and t > 0.30:
					naechste = Vector2.ZERO    # noch Zeit
					wann = 9.0
				break
	# kleine Gegner: drüberspringen
	for e in get_nodes_in_group("enemies"):
		if e.is_defeated():
			continue
		var w: Vector2 = e.global_position - p.global_position
		if absf(w.x) < 80.0 and w.y > -60.0 and w.y < 30.0 and wann > 0.3:
			naechste = Vector2(w.x, 1.0)
	return naechste
