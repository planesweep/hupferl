extends SceneTree
## Misst, wie schwer die Endgegner für Menschen sind. Test-Spieler drücken echte Tasten. Sie sehen alles verspätet, zielen ungenau,
## übersehen manches, und was sie noch nicht kennen, erwischt sie öfter. Sie wissen nichts, was man nicht auch auf dem Bildschirm sieht,
## und lernen über mehrere Versuche dazu (wie lange er schwindelig ist, dass Draufspringen sonst nichts bringt).
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_schwierigkeit.gd -- --level=4 --stufe=1 --koennen=eltern
##     --koennen=eltern,kind   wer spielt mit (1 oder 2): kind, eltern, profi oder klein (= Kleinkind-Modus)
##     --spieler=2             zwei gleich gute
##     --runden=10             so viele verschiedene Familien; jede versucht es, bis sie gewinnt (höchstens --versuche=6 mal)
##     --form=blase            fängt mit Blasenstab an (oder gross, feuer, feder)
##     --leben=5               statt der Start-Leben der Schwierigkeit
##     --zug=rolle --phase=2   nur dieser Angriff, ab dieser Phase (zum Anschauen und Abstimmen)
##     --bilder=3,3.5,4 --aus=C:/bild.png --sp=3   Filmstreifen (dann ohne --headless), Zeit ab Kampfbeginn, --um=700x500 schneidet aus
##     --treffer=4 --aus=C:/bild.png   Zeitlupe vor jedem der ersten 4 Treffer, eine Zeile je Treffer: war das fair? (ohne --headless)
##     --laut                  erzählt jeden Treffer
## Ein Versuch = alle Start-Leben. Gewertet: Sieg beim ersten Versuch, Versuche bis zum Sieg, Dauer des gewonnenen Kampfes, Treffer.

const TASTEN := [
	{"l": KEY_LEFT, "r": KEY_RIGHT, "s": KEY_SPACE, "x": KEY_SHIFT, "p": KEY_DOWN},
	{"l": KEY_A, "r": KEY_D, "s": KEY_W, "x": KEY_Q, "p": KEY_S},
]
const GRENZE := 300.0      # länger dauert kein Kampf

## reaktion: so alt ist das Bild, nach dem entschieden wird. takt: so oft überlegt er neu. streu: Zielfehler in Pixeln.
## blind: Anteil der Gefahren, die er erst im letzten Moment bemerkt. neu: so viel mehr, solange er einen Angriff noch nicht kennt.
## sieht: so viele Dinge auf einmal. weit: so weit denkt er voraus (s). unfug: drückt einfach irgendwas. zappel: Tasten kommen verspätet.
const MODELLE := {
	"kind": {"reaktion": 0.45, "takt": 0.30, "streu": 42.0, "blind": 0.34, "neu": 0.30, "sieht": 2, "rennt": false, "weit": 0.60, "unfug": 0.12, "zappel": 0.16, "lernt": 0.4},
	"eltern": {"reaktion": 0.25, "takt": 0.12, "streu": 17.0, "blind": 0.10, "neu": 0.40, "sieht": 4, "rennt": true, "weit": 0.95, "unfug": 0.01, "zappel": 0.05, "lernt": 1.0},
	"profi": {"reaktion": 0.17, "takt": 0.07, "streu": 7.0, "blind": 0.03, "neu": 0.25, "sieht": 7, "rennt": true, "weit": 1.10, "unfug": 0.0, "zappel": 0.02, "lernt": 1.0},
}
const DT := 0.05

var _args := {}
var _game: Node
var _wer: Array[String] = []
var _hirn: Array = []
var _gedaechtnis: Array = []       # was es auf dem Bildschirm zu sehen gab, das neueste zuletzt
var _bretter: Array = []           # Plattformen der Arena: [links, rechts, oben]
var _druck := {}
var _woran := {}                   # was wie oft getroffen hat
var _sterne := {}                  # davon: während über dem Endgegner noch Sterne kreisten
var _t := 0.0
var _bilder: Array = []
var _bogen: Image
var _rolle: Array = []             # die letzten Bilder, für --treffer
var _zeilen: Array = []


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
	for w in str(_args.get("koennen", "eltern")).split(","):
		_wer.append(w)
	if int(_args.get("spieler", 1)) == 2 and _wer.size() == 1:
		_wer.append(_wer[0])
	_game.schwierigkeit = int(_args.get("stufe", 1))
	for i in _wer.size():
		var e: Dictionary = _game.add_player(["kb1", "kb2"][i], 0)
		e.kid = _wer[i] == "klein"
	if _args.has("treffer"):
		runden = 1
	if _args.has("bilder"):
		_bilder = Array(_args.bilder.split(",")).map(func(s: String) -> float: return float(s))
		runden = 1
	var erster := 0
	var geschafft := 0
	var versuche := 0
	var zeiten: Array[float] = []      # gewonnene Kämpfe
	var kampfzeit := 0.0
	var treffer := 0
	var name_ := ""
	var hp := 0
	var dong := 0
	var kaempfe := 0
	for r in runden:
		seed(int(_args.get("seed", 1000)) + r)
		_neue_familie()
		var n := 0
		while n < int(_args.get("versuche", 6)):
			n += 1
			kaempfe += 1
			var e: Dictionary = await _kampf(level)
			name_ = e.name
			hp = maxi(hp, e.hp)
			treffer += e.treffer
			kampfzeit += e.zeit
			dong += e.dong
			if e.sieg:
				zeiten.append(e.zeit)
				geschafft += 1
				erster += int(n == 1)
				break
			if not _bilder.is_empty() or _bogen:
				break
			if _args.has("treffer") and _zeilen.size() >= int(_args.treffer):
				break
		versuche += n
	zeiten.sort()
	var liste: Array = _woran.keys()
	liste.sort_custom(func(a: String, b: String) -> bool: return _woran[a] > _woran[b])
	print("[schwer] %-14s %-7s %-13s Leben %2d | 1. Versuch %3d %% | Versuche %.1f%s | Sieg nach %5.1f s (%.0f bis %.0f) | Treffer je Versuch %.1f | umsonst %.1f | %s" % [name_,
			_game.STUFEN[_game.schwierigkeit], "+".join(_wer) + ("" if not _args.has("form") else " " + _args.form), hp, roundi(100.0 * erster / runden), versuche / float(runden), "" if geschafft == runden else " (%d nie)" % (runden - geschafft),
			zeiten[zeiten.size() / 2] if not zeiten.is_empty() else 0.0, zeiten[0] if not zeiten.is_empty() else 0.0, zeiten[-1] if not zeiten.is_empty() else 0.0,
			treffer / float(kaempfe), dong / float(kaempfe), ", ".join(liste.slice(0, 7).map(func(k: String) -> String: return "%s %d" % [k, _woran[k]]))])
	print("[schwer] %-14s Treffer bei Sternen: %s" % [name_, _sterne if not _sterne.is_empty() else "keine"])
	if not _zeilen.is_empty():
		var b0: Image = _zeilen[0][0]
		_bogen = Image.create_empty(b0.get_width() * 6, b0.get_height() * _zeilen.size(), false, Image.FORMAT_RGBA8)
		for y in _zeilen.size():
			for x in _zeilen[y].size():
				_bogen.blit_rect(_zeilen[y][x], Rect2i(Vector2i.ZERO, b0.get_size()), Vector2i(x * b0.get_width(), y * b0.get_height()))
	if _bogen:
		_bogen.save_png(_args.aus)
		print("[schwer] Bild ", _args.aus, " ", _bogen.get_size())
	quit()


func _neue_familie() -> void:
	_hirn = []
	for w in _wer:
		var m: Dictionary = MODELLE["kind" if w == "klein" else w]
		_hirn.append({"m": m, "plan": {"x": 0.0, "lauf": false, "s": 9.0, "halt": 0.0}, "plan_t": 0.0, "seit": 0.0, "fehler": 0.0, "fehler_t": 0.0,
				"bemerkt": {}, "kennt": {}, "regel": false, "umsonst": 0, "fenster": 1.7, "offen_seit": 0.0, "schuss": 0.0, "nah": "", "abstand": 215.0})


func _kampf(level: int) -> Dictionary:
	_game.lives = int(_args.get("leben", _game.start_leben()))
	for e in _game.joined:
		e.form = _args.get("form", "normal")
	_game.main = null
	_game.start_level(level - 1)
	await _warte(4)
	while _game.main == null or _game.main.boss == null:
		await physics_frame
	var m: Node = _game.main
	for i in m.players.size():
		var p: Node = m.players[i]
		var x: float = m.arena_left + (2.6 + 0.8 * i) * m.T
		p.global_position = Vector2(x, m.ground_y_below(x, 0) - 2.0)
		p.velocity = Vector2.ZERO
	_bretter = []
	for y in m.rows:
		var x := 0
		while x < m.cols:
			var x0 := x
			while m.cell(x, y) == "=":
				x += 1
			if x > x0:
				_bretter.append([x0 * m.T, x * m.T, y * m.T])
			x += 1
	for h in _hirn:
		h.plan = {"x": 0.0, "lauf": false, "s": 9.0, "halt": 0.0}
		h.plan_t = 0.0
		h.bemerkt = {}
	_gedaechtnis = []
	var treffer := 0
	var dong := 0
	var alt := {}
	var hp := 0
	var name_: String = m.boss.display_name
	_t = 0.0
	while _t < GRENZE and not m.boss_done and not m.game_over:
		await physics_frame
		if _game.main != m:
			break
		if not m.boss_active or not is_instance_valid(m.boss):
			continue
		if _t == 0.0 and "_hirn" in m.boss:
			if _args.has("phase"):
				m.boss.starte_phase(int(_args.phase))
			if _args.has("zug"):
				m.boss._hirn.nur = Array(_args.zug.split("+"))
		_t += 1.0 / 60.0
		if _args.has("treffer") and int(_t * 60.0) % 8 == 0 and _zeilen.size() < int(_args.treffer):
			_rolle.append(await _foto(m))
			if _rolle.size() > 6:
				_rolle.pop_front()
		hp = maxi(hp, m.boss.max_hp)
		var sterne: bool = not _gedaechtnis.is_empty() and _gedaechtnis[-1].get("sterne", false)      # so sah es im Bild davor aus
		_merke(m)
		for i in m.players.size():
			var p: Node = m.players[i]
			var jetzt := [p.form, p.is_normal()]
			if alt.has(i) and (alt[i][0] != "normal" and p.form == "normal" and p.is_normal() or alt[i][1] and not p.is_normal()):
				treffer += 1
				if _args.has("treffer") and _zeilen.size() < int(_args.treffer) and _rolle.size() == 6:
					_rolle.pop_front()
					_rolle.append(await _foto(m))
					_zeilen.append(_rolle.duplicate())
					_rolle.clear()
				_woran[_hirn[i].nah] = _woran.get(_hirn[i].nah, 0) + 1
				if sterne:
					_sterne[_hirn[i].nah] = _sterne.get(_hirn[i].nah, 0) + 1
				# gebranntes Kind: beim nächsten Mal weiter weg bleiben
				if absf(m.boss.global_position.x - p.global_position.x) < _hirn[i].abstand:
					_hirn[i].abstand = minf(390.0, _hirn[i].abstand + 45.0 * _hirn[i].m.lernt)
				if _args.has("laut"):
					print("%6.1f s  %s getroffen: %s%s   Leben %d  Boss %d/%d" % [_t, _wer[i], _hirn[i].nah, " BEI STERNEN" if sterne else "", _game.lives, m.boss.hp, m.boss.max_hp])
			alt[i] = jetzt
			if "umsonst_n" in p.get_meta_list():
				dong += p.get_meta("umsonst_n")
				p.remove_meta("umsonst_n")
				_hirn[i].umsonst += 1
				if _hirn[i].umsonst >= 2 and randf() < _hirn[i].m.lernt:
					_hirn[i].regel = true
			_hirn[i].nah = _naechste_gefahr(m, p)
			_spiele(m, p, i, 1.0 / 60.0)
		if not _bilder.is_empty() and _t >= _bilder[0]:
			await _knipse(m)
			if _bilder.is_empty():
				break
	var sieg: bool = m.boss_done
	if not sieg and not m.game_over and _bogen == null and is_instance_valid(m.boss):
		print("[schwer] FEHLER Zeit vorbei: ", m.boss.display_name, " hp ", m.boss.hp, "/", m.boss.max_hp, " Zustand ", m.boss.zustand(), " bei ", m.boss.global_position, " Spieler ",
				m.players.map(func(p: Node) -> String: return "%s %s" % [p.global_position, p.state]))
	for i in m.players.size():
		for k in TASTEN[i].values():
			_taste(k, false)
	if _args.has("laut"):
		print("%6.1f s  %s" % [_t, "SIEG" if sieg else "verloren"])
	return {"zeit": _t, "sieg": sieg, "treffer": treffer, "name": name_, "hp": hp, "dong": dong}


## Was hat ihn gerade erwischt? (nur für die Auswertung)
func _naechste_gefahr(m: Node, p: Node) -> String:
	var s: Vector2 = p.body_size()
	var r := Rect2(p.global_position + Vector2(-s.x * 0.5, -s.y), s).grow(14.0)
	for g in _gedaechtnis[-1].g_liste:
		if g.r.intersects(r) and g.get("in", 0.0) <= 0.05:
			return g.art
	if is_instance_valid(m.boss) and m.boss._hit_rect().grow(24.0).intersects(r):
		var z: String = m.boss.zustand() if m.boss.has_method("zustand") else m.boss.zustand()
		return "Körper " + z
	return "?"


func _warte(n: int) -> void:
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


# ---------------------------------------------------------------- Sehen

## Alles Gefährliche auf dem Bildschirm: Kasten, Tempo, Schwerkraft. "in" = Warnzeichen, in so vielen Sekunden schlägt es dort ein.
func _gefahren(m: Node) -> Array:
	var aus: Array = []
	# alles, was im Kampf dazukommt, hängt hinter den Spielern im Baum
	for i in range(m.world.get_child_count() - 1, -1, -1):
		var k: Node = m.world.get_child(i)
		if k in m.players:
			break
		if k is CharacterBody2D or not k is Node2D or k.get_script() == null:
			continue
		if k.has_method("gefahr"):
			aus.append_array(k.gefahr())
			continue
		var pfad: String = k.get_script().resource_path
		if pfad.ends_with("boss_projectile.gd"):
			var r := 8.0 if k.small else 12.0
			aus.append({"id": k.get_instance_id(), "art": "Geschoss " + k.kind, "r": Rect2(k.global_position - Vector2(r, r), Vector2(r, r) * 2.0), "v": k.velocity, "g": k.gravity_strength})
		elif pfad.ends_with("boss_welle.gd"):
			aus.append({"id": k.get_instance_id(), "art": "Welle", "r": Rect2(k.global_position + Vector2(-13, -24), Vector2(26, 24)), "v": k.velocity, "g": 0.0})
	for e in get_nodes_in_group("enemies"):
		if not e.is_defeated():
			aus.append({"id": e.get_instance_id(), "art": "Helfer", "r": e._hit_rect(), "v": Vector2(e.velocity.x if not e._centered() else e.dir * 60.0, 0), "g": 0.0, "kopf": not e._stingy()})
	return aus


## Ein Blick auf den Bildschirm
func _merke(m: Node) -> void:
	var b: Node = m.boss
	var neu: bool = b.has_method("offen")
	var bild := {"t": _t, "r": b._hit_rect(), "v": b.velocity, "zu": b._invuln > 0.0, "boden": true, "g": 0.0, "kreis": null, "g_liste": _gefahren(m)}
	if neu:
		bild.v = b.tempo_sichtbar()
		bild.offen = b.offen()
		bild.sterne = bild.offen and b._hirn.sterne()
		bild.harmlos = bild.offen
		bild.boden = b.am_boden()
		bild.g = 0.0 if bild.boden or b.schwebt() else 2300.0
		bild.kreis = b.landeplatz()
	else:
		var fliegt: bool = b.variant in [3, 5, 6, 7]
		bild.offen = b._dizzy > 0.0 or b._state == "rest"
		bild.harmlos = bild.offen
		bild.boden = b.is_on_floor() or fliegt
		bild.g = 0.0 if bild.boden else 2300.0
		if b._state in ["ziel", "dive"] and b.variant in [3, 6]:
			bild.kreis = b._dive_target
		elif b._state in ["aim", "drop"]:
			bild.kreis = Vector2(b.global_position.x if b._state == "drop" else b._dive_target.x, b._floor_y)
		if fliegt and not _gedaechtnis.is_empty():
			bild.v = (bild.r.position - _gedaechtnis[-1].r.position) * 60.0
	_gedaechtnis.append(bild)
	while _gedaechtnis.size() > 40:
		_gedaechtnis.pop_front()


# ---------------------------------------------------------------- Überlegen

func _spiele(m: Node, p: Node, i: int, d: float) -> void:
	var h: Dictionary = _hirn[i]
	var k: Dictionary = h.m
	var t: Dictionary = TASTEN[i]
	h.schuss = maxf(0.0, h.schuss - d)
	if not p.is_normal():
		for taste in t.values():
			_taste(taste, false)
		h.plan_t = 0.0
		return
	var n: int = _gedaechtnis.size() - 1 - int(k.reaktion * 60.0)
	if n < 0:
		return
	var bild: Dictionary = _gedaechtnis[n]
	if bild.offen:
		h.offen_seit += d
	elif h.offen_seit > 0.0:
		if h.offen_seit > 0.6:
			# merkt sich ungefähr, wie lange die Chance dauert
			h.fenster = lerpf(h.fenster, h.offen_seit, 0.4 * k.lernt)
		h.offen_seit = 0.0
	h.fehler_t -= d
	if h.fehler_t <= 0.0:
		h.fehler_t = randf_range(0.5, 1.1)
		h.fehler = clampf(randfn(0.0, k.streu), -2.5 * k.streu, 2.5 * k.streu)
	h.plan_t -= d
	h.seit += d
	if h.plan_t <= 0.0:
		h.plan_t = k.takt * randf_range(0.8, 1.3)
		_ueberlege(m, p, h, bild)
	# ausführen
	var plan: Dictionary = h.plan
	var springt: bool = h.seit >= plan.s and h.seit < plan.s + plan.halt
	if m.underwater:
		springt = plan.s < 5.0 and fposmod(h.seit - plan.s, 0.34) < 0.14 and h.seit >= plan.s
	elif not p.is_on_floor():
		# gehalten wird, bis der Bogen oben ist
		springt = springt or (p.velocity.y < 0.0 and plan.halt > 0.3 and p._prev_jump)
	_taste(t.s, springt)
	_taste(t.l, plan.x < 0.0)
	_taste(t.r, plan.x > 0.0)
	var schuss := false
	if p.form in ["blase", "feuer"]:
		var dx: float = bild.r.get_center().x - p.global_position.x
		if h.schuss <= 0.0 and signf(dx) == float(p.facing) and absf(dx) < 430.0 and absf(bild.r.end.y - p.global_position.y) < 90.0:
			h.schuss = randf_range(0.30, 0.55) + k.takt
		schuss = h.schuss > 0.22
		_taste(t.x, schuss)
	else:
		_taste(t.x, plan.lauf)


## Aus dem (alten) Bild den besten nächsten Handgriff suchen: jeden kurz in Gedanken durchspielen
func _ueberlege(m: Node, p: Node, h: Dictionary, bild: Dictionary) -> void:
	var k: Dictionary = h.m
	var alt: float = _t - bild.t        # so alt ist das Bild
	if randf() < k.unfug:
		h.seit = 0.0
		h.plan = {"x": [-1.0, 0.0, 1.0].pick_random(), "lauf": false, "s": 0.0 if randf() < 0.5 else 9.0, "halt": randf_range(0.08, 0.35)}
		h.plan_t = randf_range(0.2, 0.5)
		return
	# Was davon nimmt er wahr? Das Nächste zuerst, Neues wird öfter übersehen
	var ich: Vector2 = p.global_position
	var gross: Vector2 = p.body_size()
	var mitte := ich - Vector2(0, gross.y * 0.5)
	var sicht: Array = []
	for g in bild.g_liste:
		if not h.bemerkt.has(g.id):
			var kennt: float = h.kennt.get(g.art, 0.0)
			h.kennt[g.art] = kennt + 1.0
			h.bemerkt[g.id] = randf() >= k.blind + k.neu * exp(-kennt * k.lernt / 2.5)
		var weit: float = g.r.get_center().distance_to(mitte)
		if h.bemerkt[g.id] or weit < 95.0:
			sicht.append([weit - 200.0 * float(g.get("in", 1.0) <= 0.0), g])
	sicht.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var schritte := int(k.weit / DT)
	# Vorhersage aller Kästen, Zeile = Zeitpunkt
	var kaesten: Array = []
	for s in sicht.slice(0, k.sieht):
		var g: Dictionary = s[1]
		var reihe: Array = []
		var ab: float = g.get("in", 0.0) - alt
		var bis: float = g.get("bis", 99.0) - alt
		for j in range(1, schritte + 1):
			var t := j * DT
			if t < ab - 0.10 or t > bis + 0.05:
				reihe.append(null)
				continue
			var tt := t + alt
			var r: Rect2 = g.r
			if not g.has("in"):
				r.position += g.v * tt + Vector2(0, 0.5 * g.g * tt * tt)
			reihe.append(r)
		kaesten.append([reihe, g.get("kopf", false)])
	# der Endgegner selbst
	var b: Rect2 = bild.r
	var boden: float = m.boss._floor_y
	var fehler: float = h.fehler
	var boss: Array = []
	var kreis: Array = []
	for j in range(1, schritte + 1):
		var tt := j * DT + alt
		var r := b
		r.position += bild.v * tt + Vector2(0, 0.5 * bild.g * tt * tt)
		if r.end.y > boden and bild.g > 0.0:
			r.position.y = boden - r.size.y
		boss.append(r)
		if bild.kreis != null and tt > 0.25:
			kreis.append(Rect2(bild.kreis.x - b.size.x * 0.5, boden - 500.0, b.size.x, 500.0))
		else:
			kreis.append(null)
	var kennt_regel: bool = h.regel
	# außer Reichweite? Das sieht jeder
	var angriff: bool = not bild.zu and (bild.offen or not kennt_regel) and (m.underwater or b.position.y > boden - 320.0)
	if bild.offen and h.offen_seit + 0.30 > h.fenster * 1.15 and k.lernt >= 1.0:
		angriff = false    # zu spät, gleich ist er wieder wach
	var lage := {"ich": ich, "v": p.velocity, "boden": p.is_on_floor(), "gross": gross, "kaesten": kaesten, "boss": boss, "kreis": kreis, "angriff": angriff,
			"offen": bild.harmlos or bild.zu, "fehler": fehler, "wasser": m.underwater, "links": m.arena_left + 24.0, "rechts": m.level_size.x - 24.0, "ground": boden,
			"abstand": h.abstand, "kid": p.kid, "schritte": schritte, "rest": h.fenster - h.offen_seit + 0.15}
	var beste := {}
	var bester := INF
	for plan in _plaene(k, lage, p):
		var c := _probe(plan, lage) + randf() * 0.6
		if plan.x == h.plan.x:
			c -= 1.2     # nicht dauernd umentscheiden
		if c < bester:
			bester = c
			beste = plan
	var weiter: bool = not p.is_on_floor() and h.plan.halt > 0.3
	h.plan = beste
	h.seit = 0.0
	if beste.s < 5.0:
		h.plan.s += randf() * k.zappel
		h.plan_t = maxf(h.plan_t, beste.s + 0.10)
	elif weiter:
		h.plan.halt = 0.35


func _plaene(k: Dictionary, lage: Dictionary, p: Node) -> Array:
	var aus: Array = []
	var tempi: Array = [false, true] if k.rennt and not p.form in ["blase", "feuer"] else [false]
	if lage.wasser:
		for x in [-1.0, 0.0, 1.0]:
			aus.append({"x": x, "lauf": k.rennt, "s": 9.0, "halt": 0.0})
			aus.append({"x": x, "lauf": k.rennt, "s": 0.0, "halt": 0.14})
		return aus
	for lauf in tempi:
		for x in ([-1.0, 1.0] if lauf else [-1.0, 0.0, 1.0]):
			aus.append({"x": x, "lauf": lauf, "s": 9.0, "halt": 0.0})
			if lage.boden:
				aus.append({"x": x, "lauf": lauf, "s": 0.0, "halt": 0.40})
				aus.append({"x": x, "lauf": lauf, "s": 0.0, "halt": 0.10})
				if k.lernt >= 1.0:
					aus.append({"x": x, "lauf": lauf, "s": 0.15, "halt": 0.40})
					aus.append({"x": x, "lauf": lauf, "s": 0.32, "halt": 0.40})
	return aus


## Kosten eines Plans: Treffer sind teuer, eine Landung auf dem Kopf ist Gold wert, sonst sicheren Abstand halten
func _probe(plan: Dictionary, lage: Dictionary) -> float:
	var pos: Vector2 = lage.ich
	var v: Vector2 = lage.v
	var gross: Vector2 = lage.gross
	var boden: bool = lage.boden
	var tempo := 390.0 if plan.lauf else 270.0
	var kosten := 0.0
	var gesprungen := false
	if lage.wasser:
		tempo *= 0.8
	var halb := gross.x * 0.5
	var vorher := pos.y
	var gelandet := false
	for j in lage.schritte:
		var t: float = (j + 1) * DT
		v.x = move_toward(v.x, plan.x * tempo, (2000.0 if boden else 1400.0) * DT * (1.0 if plan.x != 0.0 else 0.7))
		if lage.wasser:
			v.y = minf(v.y + 560.0 * DT, 170.0)
			if plan.s < 5.0 and fposmod(t - plan.s, 0.34) < DT:
				v.y = maxf(minf(v.y, 0.0) - 300.0, -360.0)
		else:
			if boden and not gesprungen and t > plan.s:
				v.y = -950.0 if absf(v.x) > 310.0 else (-990.0 if lage.kid else -880.0)
				boden = false
				gesprungen = true
			if not boden:
				if v.y < -200.0 and gesprungen and plan.halt < 0.2 and t > plan.s + plan.halt:
					v.y *= 0.5
				v.y = minf(v.y + (2300.0 if v.y < 0.0 else 2640.0) * DT, 1000.0)
		vorher = pos.y
		pos += v * DT
		pos.x = clampf(pos.x, lage.links, lage.rechts)
		if not boden or lage.wasser:
			if pos.y >= lage.ground:
				pos.y = lage.ground
				boden = true
				v.y = 0.0
			elif v.y > 0.0 and not lage.wasser:
				for br in _bretter:
					if vorher <= br[2] + 1.0 and pos.y >= br[2] and pos.x > br[0] - 10.0 and pos.x < br[1] + 10.0:
						pos.y = br[2]
						boden = true
						v.y = 0.0
		elif pos.y < lage.ground - 4.0:
			var traegt := false
			for br in _bretter:
				if absf(pos.y - br[2]) < 4.0 and pos.x > br[0] - 10.0 and pos.x < br[1] + 10.0:
					traegt = true
			boden = traegt
		var ich := Rect2(pos.x - halb, pos.y - gross.y, gross.x, gross.y)
		# auf den Kopf?
		var b: Rect2 = lage.boss[j]
		b.position.x += lage.fehler
		if ich.intersects(b) and not gelandet:
			if v.y > 0.0 and pos.y < b.position.y + 30.0 + v.y * DT * 0.5:
				gelandet = true
				if lage.angriff and (not lage.offen or t < lage.rest):
					return kosten - 90.0 + 25.0 * t
				kosten += 4.0
			elif lage.offen:
				kosten += 7.0
				gelandet = true
			else:
				return kosten + 100.0 - 35.0 * t
		elif not lage.offen and b.grow(16.0).intersects(ich):
			kosten += 3.0
		if lage.kreis[j] != null and lage.kreis[j].intersects(ich):
			kosten += 9.0 - 4.0 * t
		for g in lage.kaesten:
			var r = g[0][j]
			if r == null:
				continue
			if r.intersects(ich):
				if g[1] and v.y > 0.0 and pos.y < r.position.y + 22.0:
					kosten -= 12.0     # auf einen Helfer hüpfen
					continue
				return kosten + 100.0 - 35.0 * t
			elif r.grow(14.0).intersects(ich):
				kosten += 2.5
	# am Ende: wo stehe ich?
	var bm: Rect2 = lage.boss[-1]
	var dx := absf(bm.get_center().x + lage.fehler - pos.x)
	if lage.angriff:
		if lage.wasser:
			kosten += absf(pos.y - (bm.position.y - 50.0)) * 0.06 + maxf(0.0, dx - 30.0) * 0.05
		else:
			kosten += absf(dx - (bm.size.x * 0.5 + 95.0)) * 0.06
	else:
		if lage.wasser:
			kosten += maxf(0.0, 210.0 - Vector2(dx, pos.y - bm.get_center().y).length()) * 0.08 + maxf(0.0, dx - 330.0) * 0.03
			kosten += maxf(0.0, pos.y - (lage.ground - 90.0)) * 0.02
		else:
			kosten += maxf(0.0, lage.abstand - dx) * 0.07 + maxf(0.0, dx - lage.abstand - 145.0) * 0.02
		if lage.kreis[-1] != null:
			kosten += maxf(0.0, 190.0 - absf(lage.kreis[-1].get_center().x - pos.x)) * 0.10
	kosten += maxf(0.0, 90.0 - (pos.x - lage.links)) * 0.06 + maxf(0.0, 90.0 - (lage.rechts - pos.x)) * 0.06
	if gesprungen:
		kosten += 1.8
	if plan.x != 0.0:
		kosten += 0.4
	return kosten


# ---------------------------------------------------------------- Zuschauen

func _knipse(m: Node) -> void:
	_bilder.pop_front()
	var roh := await _foto(m)
	var sp := int(_args.get("sp", 3))
	var alle: int = str(_args.bilder).split(",").size()
	if _bogen == null:
		_bogen = Image.create_empty(roh.get_width() * mini(sp, alle), roh.get_height() * ceili(alle / float(sp)), false, Image.FORMAT_RGBA8)
	var nr: int = alle - _bilder.size() - 1
	_bogen.blit_rect(roh, Rect2i(Vector2i.ZERO, roh.get_size()), Vector2i((nr % sp) * roh.get_width(), (nr / sp) * roh.get_height()))


func _foto(m: Node) -> Image:
	await RenderingServer.frame_post_draw
	var roh := root.get_texture().get_image()
	if _args.has("um"):
		var um: PackedStringArray = str(_args.um).split("x")
		var kasten := Vector2i(int(um[0]), int(um[1]))
		var pos: Vector2 = root.get_canvas_transform() * (m.boss.global_position + Vector2(0, -90)) * Vector2(roh.get_size()) / root.get_visible_rect().size
		var r := Rect2i(Vector2i(pos) - kasten / 2, kasten)
		r.position = r.position.clamp(Vector2i.ZERO, roh.get_size() - kasten)
		roh = roh.get_region(r)
	var b := int(_args.get("breite", 800))
	if roh.get_width() > b:
		if roh.get_format() != Image.FORMAT_RGBA8:
			roh.convert(Image.FORMAT_RGBAF)
		roh.resize(b, roh.get_height() * b / roh.get_width(), Image.INTERPOLATE_BILINEAR)
	if roh.get_format() != Image.FORMAT_RGBA8:
		# Das Spiel rechnet linear, das Bild soll so aussehen wie auf dem Schirm
		roh.convert(Image.FORMAT_RGBAF)
		var dat := roh.get_data().to_float32_array()
		for i in dat.size():
			var c := clampf(dat[i], 0.0, 1.0)
			dat[i] = 1.0 if i % 4 == 3 else (c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055)
		roh = Image.create_from_data(roh.get_width(), roh.get_height(), false, Image.FORMAT_RGBAF, dat.to_byte_array())
		roh.convert(Image.FORMAT_RGBA8)
	return roh
