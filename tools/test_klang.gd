extends SceneTree
## Prüft Klangsteine, Schiebekisten, Tragekissen, die geheime Welt (Klangland), "Was ist was?" und die Sterne-Regel bei König Grumpel.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken), mit --nur=kiste,kissen laufen nur diese Teile:
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_klang.gd [-- --nur=stein,kiste,kissen,land,texte,grumpel,spielen]

const T := 48.0
const BODEN := 15 * T        # Oberkante der ersten Bodenreihe
const PFAD := "user://klang.txt"

var _fehler := 0
var _nur: PackedStringArray = []
var _g: Node
var _m: Node
var _p: Node
var _durch := false          # der letzte Teil ist nicht unterwegs abgebrochen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nur="):
			_nur = a.substr(6).split(",")
	_los.call_deferred()


func _pruefe(gut: bool, text: String) -> void:
	print("ok   " if gut else "FEHLER  ", text)
	if not gut:
		_fehler += 1


func _taste(k: int, an: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = an
	Input.parse_input_event(e)


func _tipp(k: int) -> void:
	_taste(k, true)
	await _warte(0.08)
	_taste(k, false)
	await _warte(0.08)


func _warte(sekunden: float) -> void:
	for i in roundi(sekunden * 60.0):
		await physics_frame


func _bis(bedingung: Callable, hoechstens: float) -> bool:
	for i in roundi(hoechstens * 60.0):
		if bedingung.call():
			return true
		await physics_frame
	return bedingung.call()


## Baut ein kleines Level aus den untersten Zeilen (oben kommt Luft dazu) und startet es
func _lade(kopf: String, unten: Array, spieler: int = 1, stufe: int = 1) -> void:
	for k in [KEY_RIGHT, KEY_LEFT, KEY_SPACE, KEY_SHIFT, KEY_D, KEY_A, KEY_W, KEY_MINUS, KEY_E]:
		_taste(k, false)
	var text := "; name=Testplatz\n" + kopf + "\n"
	for i in 18 - unten.size():
		text += ".".repeat(unten[0].length()) + "\n"
	text += "\n".join(unten) + "\n"
	var f := FileAccess.open(PFAD, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	_g.levels[0].file = PFAD
	_g.schwierigkeit = stufe
	_g.lives = 50
	_g.joined.clear()
	for i in spieler:
		_g.add_player(["kb1", "kb2", "joy", "joy"][i], 90 + i if i > 1 else 0)
	var alt: Node = _g.main
	_g.start_level(0)
	while _g.main == null or _g.main == alt or _g.main.players.is_empty():
		await physics_frame
	_m = _g.main
	_p = _m.players[0]
	await _warte(0.2)


func _hin(p: Node, spalte: float, hoehe: float = 0.0) -> void:
	p.state = 0
	p.global_position = Vector2(spalte * T, BODEN - 1.0 - hoehe * T)
	p.velocity = Vector2.ZERO
	p.invuln = 0.0
	_m.camera.snap_to(p.global_position)


func _alle(skript: String) -> Array:
	return _m.world.get_children().filter(func(n: Node) -> bool: return n.get_script() and n.get_script().resource_path.ends_with("/" + skript + ".gd"))


func _dran(teil: String) -> bool:
	return _nur.is_empty() or teil in _nur


func _los() -> void:
	_g = root.get_node("Game")
	if FileAccess.file_exists(_g.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	var echt: String = _g.levels[0].file
	for teil in ["stein", "kiste", "kissen", "grumpel", "texte", "land", "spielen"]:
		if _dran(teil):
			_g.levels[0].file = echt
			_durch = false
			await call("_" + teil)
			_pruefe(_durch, "Teil \"%s\" ist bis zum Ende gelaufen" % teil)
	DirAccess.remove_absolute(_g.SAVE_PATH)
	print("alles ok" if _fehler == 0 else "%d Fehler" % _fehler)
	quit(1 if _fehler else 0)


# ---------------------------------------------------------------- Klangsteine

const KLAVIER := [
	"..S................................Z.",
	"##########34567890###################", "#####################################", "#####################################"]


func _spiele(k: Node, stufe: int) -> void:
	_p.global_position = Vector2(k.global_position.x + (k.toene.find(stufe) + 0.5) * T, BODEN - 14.0)
	_p.velocity = Vector2(0, 50)
	await _warte(0.15)


func _stein() -> void:
	_g.klaenge = {}
	await _lade("; thema=wolken\n; melodien=entchen", KLAVIER)
	var k: Node = _alle("klangspiel")[0]
	_pruefe(k.toene == ([0, 1, 2, 3, 4, 5, 6, 7] as Array[int]) and k.lied == "entchen", "acht Töne, C bis C")
	_pruefe(_m.is_solid(12, 15) and _m.cell(12, 15) == "#", "Klangsteine sind fester Boden")
	# Darüberlaufen spielt jeden Ton genau einmal
	var gehoert := []
	var zaehl := func() -> void:
		var i: int = k._stand.get(_p, -1)
		if i >= 0 and (gehoert.is_empty() or gehoert[-1] != i):
			gehoert.append(i)
	k._ruhe = -99.0
	k._hier = true
	k.weiter = 0
	_hin(_p, 9.0)
	_taste(KEY_RIGHT, true)
	for i in 130:
		await physics_frame
		zaehl.call()
	_taste(KEY_RIGHT, false)
	_pruefe(gehoert == [0, 1, 2, 3, 4, 5, 6, 7], "darüberlaufen spielt die Tonleiter: %s" % [gehoert])
	_pruefe(k.weiter == 5, "die ersten fünf Töne des Liedes stimmen schon (%d)" % k.weiter)
	# falscher Ton schadet bei Normal nicht
	await _spiele(k, 7)
	_pruefe(k.weiter == 5, "falscher Ton: bei Normal bleibt alles, wie es ist")
	var muenzen: int = _g.coins + _g.lives * 100
	await _spiele(k, 4)
	_pruefe(k.fertig, "Lied fertig gespielt")
	_pruefe(await _bis(func() -> bool: return _g.klaenge.has(_g.level_id(0)), 6.0), "es spielt zu Ende, dann ist das Lied gefunden")
	_pruefe(_g.coins + _g.lives * 100 == muenzen + 20, "20 Münzen")
	_g.klaenge = {}
	_g.levels[0].lied = true
	_g.klaenge["klang"] = true
	_g.save_progress()
	_g.klaenge = {}
	_g.load_progress()
	_pruefe(_g.klaenge.has("klang"), "steht im Spielstand")
	_g.levels[0].lied = false
	_g.klaenge = {}
	# Auf Schwer geht es von vorn los, auf Leicht zeigt der Pfeil den nächsten Stein
	await _lade("; thema=wolken\n; melodien=haenschen", KLAVIER, 1, 2)
	k = _alle("klangspiel")[0]
	await _spiele(k, 4)
	await _spiele(k, 2)
	var vorher: int = k.weiter
	await _spiele(k, 7)
	_pruefe(vorher == 2 and k.weiter == 0, "bei Schwer: falscher Ton, von vorn")
	# Zweimal derselbe Ton: noch einmal hüpfen
	await _spiele(k, 4)
	await _spiele(k, 2)
	await _warte(0.2)
	_pruefe(k.weiter == 2, "stehen bleiben spielt den Ton nur einmal")
	await _tipp(KEY_SPACE)
	await _warte(0.9)
	_pruefe(k.weiter == 3, "noch einmal hüpfen spielt ihn noch einmal")
	# Vorspielen, wenn jemand kommt und nichts tut
	await _lade("; thema=wolken\n; melodien=kuckuck", KLAVIER)
	k = _alle("klangspiel")[0]
	_hin(_p, 7.0)
	_pruefe(await _bis(func() -> bool: return not k._spielt.is_empty(), 3.0), "spielt das Lied vor")
	_pruefe(await _bis(func() -> bool: return k._spielt.is_empty(), 6.0) and k.weiter == 0, "Vorspielen zählt nicht als gespielt")
	# Jedes Lied lässt sich auf seinem Klavier spielen und die Längen passen
	for n in k.LIEDER:
		var l: Dictionary = k.LIEDER[n]
		_pruefe(l.suche.size() == l.lang.size() and l.danach.size() == l.danach_lang.size(), "Lied %s: Töne und Längen passen zusammen" % n)
	for i in _g.levels.size():
		if i == 0:
			continue
		var kopf: Dictionary = _g._read_header(_g.levels[i].file)
		if not kopf.has("melodien"):
			continue
		_g.start_level(i)
		var alt: int = _m.get_instance_id()
		await _bis(func() -> bool: return _g.main != null and _g.main.get_instance_id() != alt, 5.0)
		_m = _g.main
		var gut := true
		var lieder := 0
		for q in _m.klaviere:
			if q.lied != "":
				lieder += 1
				for w in ["suche", "danach"]:
					gut = gut and q.LIEDER[q.lied][w].all(func(ton: int) -> bool: return ton in q.toene)
				# das Notenblatt hat Platz
				var x0 := int(q.global_position.x / T)
				var y0 := int(q.global_position.y / T)
				for y in range(y0 - 6, y0):
					for x in range(x0, x0 + q.toene.size()):
						gut = gut and _m.cell(x, y) in [".", "f", "b", "o", "S"]
		_pruefe(gut and lieder >= 1 and (lieder == 1 or _g.levels[i].geheim), "%s: %d Lied(er), alle Töne da, Notenblatt hat Platz" % [_g.levels[i].name, lieder])
	_durch = true


# ---------------------------------------------------------------- Kiste

func _kiste() -> void:
	await _lade("; thema=wiese", [
		"..S...s......................#.......Z.",
		"###############################34567###", "#######################################", "#######################################"])
	var k: Node = _alle("kiste")[0]
	var von: float = k.global_position.x
	_pruefe(absf(k.global_position.y - BODEN) < 3.0, "Kiste steht am Boden")
	_hin(_p, 5.0)
	_taste(KEY_RIGHT, true)
	await _warte(2.0)
	_taste(KEY_RIGHT, false)
	var weg: float = k.global_position.x - von
	_pruefe(weg > 2.5 * T and weg < 6.5 * T, "dagegenlaufen schiebt sie (%.1f Blöcke in 2 s)" % (weg / T))
	await _warte(0.5)
	var steht: float = k.global_position.x
	await _warte(0.5)
	_pruefe(absf(k.global_position.x - steht) < 1.0, "losgelassen bleibt sie stehen")
	# draufspringen und oben stehen
	_hin(_p, k.global_position.x / T, 2.0)
	await _warte(0.6)
	_pruefe(_p.is_on_floor() and absf(_p.global_position.y - (BODEN - 46.0)) < 4.0, "man kann draufstehen")
	_pruefe(_p._safe_pos.distance_to(_p.global_position) > 20.0, "Kleinkinder werden nicht auf der Kiste abgesetzt")
	# an der Wand ist Schluss, weit weg kommt sie zurück
	_hin(_p, 5.0)
	k.global_position.x = 27.0 * T
	_hin(_p, 26.0)
	_taste(KEY_RIGHT, true)
	await _warte(2.0)
	_taste(KEY_RIGHT, false)
	_pruefe(k.global_position.x < 29.0 * T and k.global_position.x > 28.0 * T, "die Wand hält sie auf (%.1f)" % (k.global_position.x / T))
	# zu zweit geht es schneller, gegeneinander gar nicht
	await _lade("; thema=wiese", ["..S...s................................................Z.", "#########################################################", "#########################################################", "#########################################################"], 2)
	k = _alle("kiste")[0]
	von = k.global_position.x
	_hin(_m.players[0], 5.2)
	_hin(_m.players[1], 5.0)
	_taste(KEY_RIGHT, true)
	_taste(KEY_D, true)
	await _warte(2.0)
	_taste(KEY_RIGHT, false)
	_taste(KEY_D, false)
	_pruefe(k.global_position.x - von > weg * 1.2, "zu zweit geht es schneller (%.1f Blöcke)" % ((k.global_position.x - von) / T))
	# ganz weit weggehen: sie steht wieder am Platz
	for p in _m.players:
		_hin(p, 45.0)
	_pruefe(await _bis(func() -> bool: return absf(k.global_position.x - von) < 2.0, 6.0), "außer Sicht kommt sie an ihren Platz zurück")
	# hinunterschubsen: Gegner drunter ist besiegt, auch der stachelige. In der Grube kommt sie wieder
	await _lade("; thema=wiese", [
		"..S....s..................................Z.", "##########..................................", "##########..................................", "##########..................................",
		"##########.X#############################...", "############################################", "############################################"])
	k = _alle("kiste")[0]
	var x: Node = get_nodes_in_group("enemies")[0]
	x.speed = 0.0
	_hin(_p, 6.0, 4.0)
	_taste(KEY_RIGHT, true)
	var platt: bool = await _bis(func() -> bool: return not is_instance_valid(x) or x.is_defeated(), 5.0)
	_taste(KEY_RIGHT, false)
	_pruefe(platt, "fällt sie auf einen Stachel-Grumpel, ist er besiegt")
	k.global_position = Vector2(_p.global_position.x + 60.0, _m.level_size.y + 200.0)
	await _warte(0.2)
	_pruefe(absf(k.global_position.x - 7.5 * T) < 3.0, "aus der Grube kommt sie zurück")
	_durch = true


# ---------------------------------------------------------------- Tragekissen

func _kissen() -> void:
	await _lade("; thema=wiese", ["..S...t..........................##..Z.", "################..#####################", "################..#####################", "################..#####################"], 2)
	var k: Node = _alle("tragekissen")[0]
	var heim: Vector2 = k.global_position
	# vorbeilaufen: nichts passiert
	_hin(_p, 5.0)
	_taste(KEY_RIGHT, true)
	var hoch := 0.0
	for i in 60:
		await physics_frame
		hoch = minf(hoch, _p.velocity.y)
	_taste(KEY_RIGHT, false)
	_pruefe(hoch > -50.0, "vorbeilaufen: man wird nicht geworfen")
	# draufspringen
	_hin(_p, k.global_position.x / T, 1.5)
	var oben := BODEN
	for i in 100:
		await physics_frame
		oben = minf(oben, _p.global_position.y)
	_pruefe(BODEN - oben > 9.0 * T, "draufspringen wirft %.1f Blöcke hoch" % ((BODEN - oben) / T))
	# aufheben, tragen, hinlegen
	_hin(_p, 5.6)
	await _warte(0.3)
	await _tipp(KEY_MINUS)
	_pruefe(_p.traegt == k and k.traeger == _p, "Minus hebt es auf")
	_taste(KEY_RIGHT, true)
	await _warte(1.0)
	_taste(KEY_RIGHT, false)
	_pruefe(k.global_position.distance_to(_p.global_position) < 70.0 and _p.global_position.x > 8.0 * T, "es kommt mit")
	await _warte(0.3)
	await _tipp(KEY_MINUS)
	await _warte(0.4)
	_pruefe(_p.traegt == null and k.is_on_floor() and k.global_position.x > _p.global_position.x + 20.0, "noch einmal Minus legt es vor die Füße")
	# der Zweite nimmt es mit E, wird getroffen: es fällt hin
	var q: Node = _m.players[1]
	_hin(q, k.global_position.x / T - 0.6)
	_hin(_p, 3.0)
	await _warte(0.3)
	await _tipp(KEY_E)
	_pruefe(q.traegt == k, "E hebt es beim Zweiten auf")
	q.invuln = 0.0
	q.hurt()
	await _warte(0.5)
	_pruefe(q.traegt == null and k.traeger == null, "nach einem Treffer liegt es wieder da")
	# in die Grube
	k.global_position = Vector2(17.0 * T, BODEN - 10.0)
	_hin(_p, 12.0)
	_pruefe(await _bis(func() -> bool: return k.global_position.distance_to(heim) < 6.0, 4.0), "aus der Grube kommt es an seinen Platz zurück")
	# an der Wand landet es nicht in der Wand
	_hin(_p, 31.4)
	k.global_position = Vector2(31.0 * T, BODEN - 2.0)
	await _warte(0.3)
	await _tipp(KEY_MINUS)
	_taste(KEY_RIGHT, true)
	await _warte(0.6)
	_taste(KEY_RIGHT, false)
	await _tipp(KEY_MINUS)
	await _warte(0.5)
	_pruefe(k.global_position.x < 33.0 * T and k.is_on_floor(), "an der Wand bleibt es davor liegen (%.1f)" % (k.global_position.x / T))
	_durch = true


# ---------------------------------------------------------------- König Grumpel: Sterne heißt sicher

func _grumpel() -> void:
	for stufe in [0, 1, 2]:
		_g.schwierigkeit = stufe
		_g.joined.clear()
		_g.add_player("kb1", 0)
		_g.lives = 90
		var alt: int = _g.main.get_instance_id() if _g.main else 0
		_g.start_level(_g.level_nummer("level_04"))
		await _bis(func() -> bool: return _g.main != null and _g.main.get_instance_id() != alt and _g.main.boss != null, 5.0)
		_m = _g.main
		_p = _m.players[0]
		var b: Node = _m.boss
		_p.global_position = Vector2(_m.arena_left + 3.0 * T, b.global_position.y - 2.0)
		await _bis(func() -> bool: return _m.boss_active, 3.0)
		var mit_welle := 0
		var sterne := 0
		var gewartet := 0
		var getroffen := 0
		for ph in [1, 2, 3]:
			b.hp = b.max_hp
			b.starte_phase(ph)
			b.phase = ph
			for i in 60 * 14:
				await physics_frame
				b.hp = b.max_hp        # er soll hier nicht verlieren
				# läuft ihm immer hinterher und steht mittendrin
				var zeigt: bool = b.offen() and b._hirn.sterne()
				if zeigt:
					sterne += 1
					mit_welle += int(b._wellen_rollen())
				gewartet += int(b._benommen > 0.0)
				if not _p.is_normal():
					_p.respawn(Vector2(_m.arena_left + 3.0 * T, b._floor_y - 2.0))
				_p.global_position.x = clampf(b.global_position.x + (110.0 if i % 240 < 120 else -110.0), _m.arena_left + 40.0, _m.level_size.x - 40.0)
				_p.invuln = 0.0
				_m.kampf_herzen = 3
				_m.game_over = false
				await physics_frame
				if zeigt and not _p.is_normal() and b._dizzy > 0.0:
					getroffen += 1 if get_nodes_in_group("enemies").all(func(e: Node) -> bool: return e.is_defeated() or e.global_position.distance_to(_p.global_position) > 90.0) else 0
		_pruefe(sterne > 30 and mit_welle == 0, "%s: %d Bilder mit Sternen, nie rollt dabei noch eine Welle" % [_g.STUFEN[stufe], sterne])
		_pruefe(getroffen == 0, "%s: solange Sterne kreisen, trifft einen nichts von ihm" % _g.STUFEN[stufe])
		_pruefe(gewartet > 0, "%s: er rappelt sich, bis die Wellen weg sind" % _g.STUFEN[stufe])
	_durch = true


# ---------------------------------------------------------------- Texte passen auf den Schirm

func _texte() -> void:
	var font: Font = _g.font
	var was: GDScript = load("res://scripts/was_ist_was.gd")
	for k in was.KARTEN:
		for z in k[1]:
			var b := font.get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, was.SCHRIFT).x
			_pruefe(b < was.KARTE.x - 24.0, "%s: \"%s\" passt (%d)" % [k[0], z, b])
	for z in ["Klangsteine! Hört zu und spielt das Lied nach.", "Auf der Weltkarte ist eine Insel aufgetaucht: das Klangland!", "„Kuckuck, ruft's aus dem Wald“  ·  Lied 3 von 3",
			"Ihr springt doppelt so hoch: Holt die Münzen ganz oben!", "Sternmünze 1 von 3  ·  noch 2 = 1 Leben"]:
		_pruefe(font.get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x < 1180.0, "Hinweis passt: " + z)
	_pruefe(font.get_string_size("Geheime Welt gefunden!", HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x < 1240.0, "Banner passt")
	for z in "„“–·♪":
		if not font.has_char(z.unicode_at(0)):
			print("     Hinweis: Schrift kennt ", z, " nicht")
	# Pausenmenü -> Was ist was? -> zurück
	await _lade("; thema=wiese", KLAVIER)
	_m.open_pause()
	_m._on_pause_choice(4)
	_m.menu.close()
	_m._was.zeige()
	_pruefe(_m._was.visible and paused, "\"Was ist was?\" hält das Spiel an")
	await process_frame
	_m._was._t = 1.0
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	_m._was._input(e)
	_pruefe(not _m._was.visible and _m.menu.visible, "jede Taste schließt es, danach ist wieder Pause")
	_m.menu.close()
	_durch = true


# ---------------------------------------------------------------- Klangland

func _land() -> void:
	_g.klaenge = {}
	_g.klangland_frei = false
	_g.completed = {}
	_g.unlocked = 20
	var land: int = _g.klangland()
	_pruefe(_g.normale == 27 and _g.levels.size() == 28 and _g.levels[land].geheim and _g.level_id(land) == "klangland", "27 normale Level und dahinter das Klangland")
	_pruefe(_g.klang_zahl() == 3, "drei Lieder zu finden (%d)" % _g.klang_zahl())
	_pruefe(not _g.klangland_offen(), "am Anfang ist es zu")
	_g.goto_map()
	await _warte(0.4)
	var karte: Node = current_scene
	var druck := func(b: int) -> void:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = true
		karte._input(e)
	karte.sel = 15
	druck.call(JOY_BUTTON_DPAD_DOWN)
	_pruefe(karte.sel != land, "ohne Lieder kommt man nicht hin")
	for i in land:
		if _g.levels[i].lied:
			_g.finde_klang(i)
	_pruefe(_g.klangland_offen(), "nach drei Liedern ist es offen")
	for von in [[15, JOY_BUTTON_DPAD_DOWN], [0, JOY_BUTTON_DPAD_UP]]:
		karte.sel = von[0]
		druck.call(von[1])
		_pruefe(karte.sel == land, "von Punkt %d aus erreichbar" % von[0])
		await _warte(1.5)
		druck.call([JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN][[15, 0].find(von[0])])
		_pruefe(karte.sel == von[0], "und wieder zurück")
		await _warte(1.5)
	# schaffen schaltet nichts anderes frei, die Bestenliste bleibt, wie sie ist
	_g.joined.clear()
	_g.add_player("kb1", 0)
	_g.lauf = {}
	_g.start_level(land)
	await _bis(func() -> bool: return _g.main != null and not _g.main.players.is_empty(), 5.0)
	_m = _g.main
	_pruefe(_m.klangwelt and _g.main.hud._title.begins_with("Geheime Welt"), "Regenbogenhimmel und Titel")
	_m.level_complete()
	await _warte(0.3)
	_pruefe(_g.completed.has(land) and _g.unlocked == 20 and _g.lauf.is_empty() and _g.map_cursor == land, "geschafft: gemerkt, sonst ändert sich nichts")
	_g.completed = {}
	_g.klaenge = {}
	_g.unlocked = 1
	_g.load_progress()
	_pruefe(_g.completed.has(land) and _g.unlocked == 20 and _g.klangland_offen(), "nach dem Laden noch da, und keine anderen Level sind aufgegangen (%d)" % _g.unlocked)
	_g.completed = {}
	_g.klaenge = {}
	_g.klangland_frei = false
	_g.unlock_all()
	_pruefe(_g.unlocked == 27 and _g.klangland_offen(), "Eltern-Trick sperrt auch das Klangland auf")
	_durch = true


# ---------------------------------------------------------------- Die echten Lieder in den echten Levels, nur mit Tasten

func _halte(links: bool, rechts: bool, sprung: bool) -> void:
	_taste(KEY_LEFT, links)
	_taste(KEY_RIGHT, rechts)
	_taste(KEY_SPACE, sprung)


## Spielt das Lied dieses Klaviers wie ein Mensch: laufen, hüpfen, in der Luft lenken. Gibt die Sekunden zurück, -1 = nicht geschafft
func _nachspielen(k: Node) -> float:
	var ruhe := 0
	for i in 60 * 60:
		await physics_frame
		if k.fertig:
			_halte(false, false, false)
			return i / 60.0
		if not _p.is_normal():
			return -1.0
		var suche: Array = k.LIEDER[k.lied].suche
		var ziel: float = k.global_position.x + (k.toene.find(suche[k.weiter]) + 0.5) * T
		var dx: float = ziel - _p.global_position.x
		var bremsweg: float = _p.velocity.x * 0.12
		var links := dx - bremsweg < -5.0
		var rechts := dx - bremsweg > 5.0
		if not _p.is_on_floor():
			ruhe = 0
			_halte(links, rechts, _p.velocity.y < -500.0)
			continue
		ruhe += 1
		# erst stehen, dann abspringen: über falsche Tasten hinweg oder auf der Stelle
		if ruhe < 14:
			_halte(false, false, false)
		else:
			_halte(links, rechts, true)
	_halte(false, false, false)
	return -1.0


func _spielen() -> void:
	for stufe in 3:
		_g.klaenge = {}
		_g.klangland_frei = false
		var nr := 0
		for i in _g.normale:
			if not _g.levels[i].lied:
				continue
			_g.schwierigkeit = stufe
			_g.lives = 50
			_g.joined.clear()
			_g.add_player("kb1", 0)
			_halte(false, false, false)
			var alt: int = _g.main.get_instance_id() if is_instance_valid(_g.main) else 0
			_g.start_level(i)
			await _bis(func() -> bool: return is_instance_valid(_g.main) and _g.main.get_instance_id() != alt and not _g.main.players.is_empty(), 5.0)
			_m = _g.main
			_p = _m.players[0]
			await _warte(0.3)
			var k: Node = _m.klaviere.filter(func(q: Node) -> bool: return q.lied != "")[0]
			# links neben das Klavier stellen, von da an nur noch Tasten
			_p.global_position = k.global_position + Vector2(-20.0, -2.0)
			_p.velocity = Vector2.ZERO
			_m.camera.snap_to(_p.global_position)
			_pruefe(not _g.klangland_offen(), "%s, %s: davor ist die geheime Welt noch zu" % [_g.STUFEN[stufe], _g.levels[i].name])
			var dauer := await _nachspielen(k)
			_pruefe(dauer > 0.0, "%s, %s: \"%s\" mit Tasten nachgespielt (%.1f s)" % [_g.STUFEN[stufe], _g.levels[i].name, k.LIEDER[k.lied].name, dauer])
			nr += 1
			_pruefe(await _bis(func() -> bool: return _g.klaenge.size() == nr, 8.0), "Lied %d von 3 gemerkt" % nr)
		_pruefe(_g.klangland_offen(), "%s: nach dem dritten Lied ist die geheime Welt offen" % _g.STUFEN[stufe])
	_g.goto_map()
	await _warte(2.0)
	_pruefe(current_scene._insel >= 1.0, "auf der Weltkarte ist die Insel aufgetaucht")
	_durch = true
