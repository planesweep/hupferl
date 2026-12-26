extends SceneTree
## Prüft alle sieben Geheimräume (mit 1 und mit 4 Mitspielern), die Schummelcodes, die versteckten Witze und den Spielstand.
## Der Eingang "d" kommt in eine Kopie des Levels im Spielstand-Ordner, die echten Dateien bleiben, wie sie sind.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_geheim.gd [-- --nur=wasser]

const ORTE := {"wiese": "level_02", "schnee": "level_06", "wasser": "level_17", "wolken": "level_10", "vulkan": "level_14", "drache": "level_22", "finale": "level_24"}

var _fehler := 0
var _g: Node
var _m: Node
var _nur := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nur="):
			_nur = a.substr(6)
	_los.call_deferred()


func _pruefe(gut: bool, text: String) -> void:
	print("ok   " if gut else "FEHLER  ", text)
	if not gut:
		_fehler += 1


func _taste(k: int, an: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.unicode = k if k < 128 else 0
	e.pressed = an
	Input.parse_input_event(e)


func _tippe(k: int, sekunden: float = 0.1) -> void:
	_taste(k, true)
	await _warte(sekunden)
	_taste(k, false)
	await _warte(0.05)


func _warte(sekunden: float) -> void:
	for i in int(sekunden * 60.0):
		await physics_frame


func _bis(bedingung: Callable, hoechstens: float) -> bool:
	for i in int(hoechstens * 60.0):
		if bedingung.call():
			return true
		await physics_frame
	return bedingung.call()


## Kopie des Levels mit "d" auf einem freien Stück Boden; gibt die Spalte zurück
func _kopie(id: String) -> Vector2i:
	var zeilen := FileAccess.get_file_as_string("res://levels/%s.txt" % id).replace("\r", "").split("\n")
	var erste := 0
	while zeilen[erste].begins_with(";"):
		erste += 1
	var wo := Vector2i(-1, -1)
	for y in range(erste, zeilen.size()):
		var x := zeilen[y].find("d")
		if x >= 0:
			wo = Vector2i(x, y - erste)
	if wo.x < 0:
		var r := erste + 14
		for x in range(zeilen[r].find("S") + 4, zeilen[r].length() - 2):
			if zeilen[r].substr(x - 1, 3) == "..." and zeilen[r + 1].substr(x - 1, 3) == "###" and zeilen[r - 1].substr(x - 1, 3) == "...":
				wo = Vector2i(x, 14)
				break
		zeilen[r][wo.x] = "d"
	var f := FileAccess.open("user://%s.txt" % id, FileAccess.WRITE)
	f.store_string("\n".join(zeilen))
	f.close()
	return wo


func _starte(i: int, spieler: int) -> void:
	_g.joined.clear()
	for k in spieler:
		_g.add_player(["kb1", "kb2", "joy", "joy"][k], 90 + k if k > 1 else 0)
	_g.lives = 9
	_g.start_level(i)
	await process_frame
	while _g.main == null or _g.main.players.is_empty():
		await process_frame
	_m = _g.main
	await _warte(0.2)


func _stelle(p: Node, pos: Vector2) -> void:
	p.global_position = pos + Vector2(0, -2)
	p.velocity = Vector2.ZERO


func _alle_nach(pos: Vector2) -> void:
	for i in _m.players.size():
		_stelle(_m.players[i], pos + Vector2(i * 14.0, 0))


func _los() -> void:
	_g = root.get_node("Game")
	for theme in ORTE:
		if _nur == "" or _nur == theme:
			await _pruefe_raum(theme)
	if _nur == "" or _nur == "rest":
		for name_ in ["_pruefe_schummeln", "_pruefe_witze", "_pruefe_spielstand"]:
			if has_method(name_):
				await call(name_)
	print("ERGEBNIS: ", "alles gut" if _fehler == 0 else "%d Fehler" % _fehler)
	quit(1 if _fehler > 0 else 0)


# ---------------------------------------------------------------- Räume

func _pruefe_raum(theme: String) -> void:
	var id: String = ORTE[theme]
	var i: int = _g.level_nummer(id)
	var echt: String = _g.levels[i].file
	var d := _kopie(id)
	_g.levels[i].file = "user://%s.txt" % id
	for spieler in [1, 4]:
		_g.geheimnisse.clear()
		await _starte(i, spieler)
		var wer := "%s, %d Mitspieler: " % [theme, spieler]
		var g: Node2D = _m.geheim
		_pruefe(g != null and _m.cols > int(_m.level_size.x / 48.0), wer + "Raum hängt am Level, das Level selbst ist gleich breit")
		_m.boss_done = _m.boss != null      # der Endgegner soll hier nicht dazwischenfunken
		var tuer: Vector2 = g._eingang
		_pruefe(absf(tuer.x - (d.x + 0.5) * 48.0) < 1.0, wer + "Eingang steht beim d")
		# alle in die Nähe, sonst sitzen die Zurückgebliebenen in Blasen
		for k in range(1, _m.players.size()):
			_stelle(_m.players[k], tuer + Vector2(-112.0 + k * 6.0, 0))
		# im Vorbeispringen passiert nichts
		_stelle(_m.players[0], tuer + Vector2(-60, -70))
		_m.players[0].velocity = Vector2(260, -300)
		_taste(KEY_SPACE, true)
		await _warte(0.5)
		_taste(KEY_SPACE, false)
		await _warte(0.6)
		_pruefe(not g.drin and not g._reist, wer + "Vorbeispringen löst nichts aus")
		if spieler == 4:
			_m.players[3].enter_bubble(true)
		for p in _m.players:
			p.invuln = 99.0
		_stelle(_m.players[0], tuer + Vector2(6, 0))
		await _warte(1.2)
		_pruefe(g._tuer._offen >= 1.0, wer + "Tür geht auf, wenn man davor steht")
		_stelle(_m.players[0], tuer + Vector2(6, 0))
		_m.players[0].invuln = 99.0
		await _warte(0.6)
		await _tippe(KEY_SPACE)
		_pruefe(await _bis(func() -> bool: return g.drin and not g._reist, 2.0), wer + "drin")
		_pruefe(_g.geheimnisse.has(theme), wer + "gefunden und gemerkt")
		var alle_da := true
		for p in _m.players:
			alle_da = alle_da and p.global_position.x > g.links and p.global_position.x < g.rechts
		_pruefe(alle_da, wer + "alle sind im Raum")
		var uhr: float = _m._zeit
		var leben: int = _g.lives
		await _warte(1.0)
		_pruefe(_m._zeit == uhr, wer + "die Uhr steht")
		_pruefe(_m.camera.global_position.x > g.links and _m.camera.global_position.x < g.rechts, wer + "Kamera schaut in den Raum")
		await call("_witz_" + theme, g.raum)
		_pruefe(g.raum.geschafft, wer + "Einfall des Raums hat geklappt")
		_pruefe(_g.lives >= leben, wer + "kein Leben verloren")
		# zurück: wie ein ganz Kleiner gegen die Wand laufen, oder vor der Tür springen
		await _bis(func() -> bool: return _m.players[0].is_normal(), 3.0)
		if spieler == 1:
			_stelle(_m.players[0], g.ausgang + Vector2(-20, 0))
			_taste(KEY_LEFT, true)
			await _bis(func() -> bool: return not g.drin, 3.0)
			_taste(KEY_LEFT, false)
		else:
			_stelle(_m.players[0], g.ausgang + Vector2(4, 0))
			await _warte(0.7)
			await _tippe(KEY_UP)
		_pruefe(await _bis(func() -> bool: return not g.drin and not g._reist, 2.0), wer + "wieder draußen")
		_pruefe(_m.players[0].global_position.distance_to(tuer) < 140.0, wer + "zurück am Eingang")
		uhr = _m._zeit
		await _warte(0.5)
		_pruefe(_m._zeit > uhr, wer + "die Uhr läuft wieder")
		_pruefe(_m.respawn_point.x < _m.level_size.x and is_equal_approx(_m.camera._max_zoom, 1.1), wer + "Kamera und Rücksetzpunkt wie vorher")
		# und das Ziel geht noch
		if theme == "finale":
			_m.boss_done = false
			for p in _m.players:
				_stelle(p, Vector2(_m.arena_left + 200.0, 15 * 48.0))
			await _warte(0.6)
			_pruefe(_m.boss_active and _m.camera._lock_max == _m.level_size.x, wer + "Arena des Endgegners wie immer")
			g.betreten()
			await _warte(0.7)
			_pruefe(not g.drin, wer + "im Kampf bleibt die Tür zu")
		_m.level_complete()
		_pruefe(_m.completing, wer + "Level geschafft")
		await _warte(0.3)
	_g.levels[i].file = echt


func _pupsen_alle() -> void:
	for p in _m.players:
		if p.is_normal():
			p.pups_los()


func _witz_wiese(r: Node) -> void:
	await _bis(func() -> bool: return _m.alive_players().size() == _m.players.size(), 6.0)
	_alle_nach(r.ort("3"))
	await _warte(0.5)
	_pruefe(_m.players.all(func(p: Node) -> bool: return p.pups_zeit > 0.0), "  Bohne für alle")
	if _m.players.size() > 1:
		_m.players[0].pups_los()
		await _warte(0.3)
		_pruefe(not r.geschafft, "  einer allein reicht nicht")
	_pupsen_alle()
	await _warte(0.5)


func _witz_schnee(r: Node) -> void:
	_stelle(_m.players[0], r.ort("4"))
	await _warte(0.5)
	_pruefe(not r.geschafft, "  ohne Creme kein Sommer")
	_stelle(_m.players[0], r.ort("2") + Vector2(0, -260))
	await _bis(func() -> bool: return r._tupfer >= 3, 8.0)
	_pruefe(r._tupfer >= 3, "  eingecremt")
	_stelle(_m.players[0], r.ort("5"))
	await _warte(1.2)
	_stelle(_m.players[0], r.ort("4"))
	await _warte(0.5)


func _witz_wasser(r: Node) -> void:
	_stelle(_m.players[0], r.ort("1") + Vector2(20, 0))
	await _warte(0.8)
	await _tippe(KEY_SPACE)
	_pruefe(r._geklingelt > 0, "  es klingelt")
	_stelle(_m.players[0], r._boot.position + Vector2(-140, -60))
	await _bis(func() -> bool: return r.geschafft, 4.0)


func _witz_wolken(r: Node) -> void:
	var p: Node = _m.players[0]
	for i in 40:
		if r._ballons.size() <= 3:
			break
		_stelle(p, r._ballons[0].bild.global_position + Vector2(0, 30))
		await _warte(0.1)
	_stelle(p, r.ort("1") + Vector2(-200, 0))
	_pruefe(await _bis(func() -> bool: return r._gelandet, 6.0), "  Haus ist gelandet")
	for i in 5:
		p.pups_los()
		await _warte(0.2)


func _witz_vulkan(r: Node) -> void:
	_alle_nach(r.ort("2"))
	await _warte(0.3)
	if _m.players.size() == 1:
		_stelle(_m.players[0], r.ort("2") + Vector2(-300, 0))
	else:
		_alle_nach(r.ort("1"))
	await _bis(func() -> bool: return r.geschafft, 16.0)
	_pruefe(_m.players.size() > 1 or r._kugel.position.x < r.ort("3").x + 160.0, "  Kugel ist bis zum Tor gerollt")
	_stelle(_m.players[0], r._hut.position)
	await _warte(0.5)
	_pruefe(_m.players[0].visual.hut == "hut", "  Hut gerettet")
	await _bis(func() -> bool: return r._riegel == null, 8.0)


func _witz_drache(r: Node) -> void:
	var jump: AudioStream = root.get_node("Sfx")._streams.jump
	_stelle(_m.players[0], r.ort("1"))
	await _warte(0.7)
	await _tippe(KEY_SPACE)
	_pruefe(r.retro and root.get_node("Sfx")._streams.jump != jump, "  Klötzchen und Piepser an")
	_stelle(_m.players[0], r.ort("3") + Vector2(-60, 0))
	await _warte(0.6)
	r.schalte(false)
	_pruefe(root.get_node("Sfx")._streams.jump == jump, "  Töne wieder wie vorher")


func _witz_finale(r: Node) -> void:
	_stelle(_m.players[0], r.ort("4") + Vector2(0, 10))
	await _warte(0.2)
	_pruefe(r._licht == 1, "  Licht geht aus")
	_stelle(_m.players[0], r.ort("5"))
	await _warte(0.6)
	_pruefe(r._gedrueckt == 1, "  roter Knopf")
	_stelle(_m.players[0], r.ort("2"))
	await _bis(func() -> bool: return r.geschafft, 8.0)


# ---------------------------------------------------------------- Schummelcodes

func _knopf(k: int) -> void:
	for an in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = k
		e.pressed = an
		Input.parse_input_event(e)
		await process_frame


func _wort(w: String) -> void:
	for c in w:
		_taste(c.unicode_at(0), true)
		await process_frame
		_taste(c.unicode_at(0), false)
		await process_frame


func _zur_karte() -> Node:
	_g.goto_map()
	await _warte(0.3)
	return current_scene


func _pruefe_schummeln() -> void:
	var s: GDScript = load("res://scripts/schummeln.gd")
	_g.unlocked = 10
	_g.joined.clear()
	var karte := await _zur_karte()
	for w in s.TABELLE:
		await _wort(s.TABELLE[w].wort)
		_pruefe(s.ist(w) or w == "leben", "getippt: " + s.TABELLE[w].wort)
		_pruefe(not karte.menu.visible and not karte.liste.visible, "  dabei geht kein Menü auf")
	_pruefe(_g.lives >= 30, "30 Leben")
	for w in s.TABELLE:
		if w != "leben":
			await _wort(s.TABELLE[w].wort)
	_pruefe(s.an.is_empty(), "nochmal tippen schaltet alles wieder aus")
	# der Klassiker mit Tastatur, Controller und Fernbedienung
	s.bekannt = false
	var pfeile := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT]
	var kreuz := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
	for ende in [[KEY_B, KEY_A], [KEY_ENTER, KEY_ENTER]]:
		for k in pfeile + ende:
			_taste(k, true)
			await process_frame
			_taste(k, false)
			await process_frame
		_pruefe(karte.menu.visible and karte.menu._title.contains("Schummel") and current_scene == karte, "Code mit Tasten %s" % [ende])
		karte.menu.cancel()
	for ende in [[JOY_BUTTON_B, JOY_BUTTON_A], [JOY_BUTTON_A, JOY_BUTTON_A]]:
		for k in kreuz + ende:
			await _knopf(k)
		_pruefe(karte.menu.visible and karte.menu._title.contains("Schummel") and current_scene == karte, "Code mit Controller %s" % [ende])
		karte.menu.sel = 1
		await _knopf(JOY_BUTTON_A)
		_pruefe(karte.menu.visible, "  Zettel bleibt nach der Wahl offen")
		karte.menu.cancel()
	_pruefe(not s.ist("disco"), "Disco an und wieder aus")
	# zu langsam oder verspielt zählt nicht
	for k in kreuz.slice(0, 7) + [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_B]:
		await _knopf(k)
	_pruefe(karte.menu.visible and karte.menu._title == "Menü", "falsche Folge: B öffnet wie immer das Menü")
	_pruefe(karte.menu._items.any(func(t: String) -> bool: return t.begins_with("Geheimbuch")), "Geheimbuch steht im Menü")
	karte.menu.close()
	karte.buch.zeige()
	await _warte(0.6)
	await _tippe(KEY_SPACE)
	_pruefe(not karte.buch.visible and current_scene == karte, "jede Taste schließt das Geheimbuch, ohne ein Level zu starten")

	# Wirkung im Level
	s._bis_schluss = false
	_g.lauf.clear()
	_g.schwierigkeit = 0
	for w in ["kopf", "disco", "pups", "bunt"]:
		s.schalte(w)
	await _starte(0, 2)
	var p: Node = _m.players[0]
	_pruefe(p.visual._figur.mat.shader.resource_path.contains("dickkopf"), "Dickkopf an der Figur")
	_pruefe(_m.schummel._disco != null, "Discolicht an")
	var laut: String = root.get_node("Sfx")._letzter_pups
	_taste(KEY_RIGHT, true)
	await _warte(0.4)
	await _tippe(KEY_SPACE, 0.2)
	_taste(KEY_RIGHT, false)
	_pruefe(root.get_node("Sfx")._letzter_pups != laut, "Hüpfer pupst")
	_pruefe(_m.schummel._schweif[p].get_point_count() > 10, "Regenbogen hinter der Figur")
	_pruefe(not _m.schummel.geschummelt, "Spaß-Codes zählen trotzdem für die Bestenliste")
	for w in ["kopf", "disco", "pups", "bunt"]:
		s.schalte(w)
	await _warte(1.5)
	_pruefe(p.visual._figur.mat.shader.resource_path.contains("figur.gdshader") and _m.schummel._disco == null and _m.schummel._schweif[p].get_point_count() == 0, "alles wieder aus")
	s.schalte("mond")
	s.schalte("zwerg")
	await _warte(0.2)
	_pruefe(_m.gravity_scale < 0.5 and p.form == "mini", "Mond und Zwerge")
	s.schalte("mond")
	s.schalte("zwerg")
	await _warte(0.2)
	_pruefe(_m.gravity_scale == 1.0 and p.form == "normal", "wieder auf der Erde und groß")
	_m.punkte = 500
	_m.level_complete()
	_pruefe(_g.lauf.is_empty() and str(_m.hud._abr.unten).begins_with("Geschummelt"), "nach Mond oder Zwerg kein Eintrag für die Bestenliste")
	await _starte(3, 1)
	s.schalte("mond")
	await _warte(0.1)
	_m.level_complete()
	_pruefe(_m._rekord == 0, "auch nicht nach dem Endgegner")
	s.schalte("mond")
	await _starte(0, 1)
	_m.level_complete()
	_pruefe(not _g.lauf.is_empty(), "ohne Schummeln zählt es wieder")
	var datei := FileAccess.get_file_as_string("user://spielstand.cfg")
	_pruefe(not datei.contains("schummel") and not datei.contains("mond"), "Schummeln steht nicht im Spielstand")


# ---------------------------------------------------------------- Versteckte Witze

func _witze() -> Node:
	for k in _m.world.get_children():
		if k.get_script() and k.get_script().resource_path.ends_with("witze.gd"):
			return k
	return null


func _pruefe_witze() -> void:
	var w: GDScript = load("res://scripts/witze.gd")
	w._gesagt.clear()
	w.heute = {"month": 12, "day": 31, "hour": 23}
	await _starte(0, 3)
	_pruefe(_m.hud._toast.contains("Nur noch EIN Level"), "spät abends")
	_pruefe(_m.players[0].visual.hut == "partyhut", "Silvester mit Partyhut")
	w.heute = {"month": 5, "day": 3, "hour": 12}
	await _starte(0, 3)
	_pruefe(_m.players[0].visual.hut == "", "an normalen Tagen ohne Hut")
	var j := _witze()
	for p in _m.players:
		p.invuln = 999.0
	_g.coins = 41
	_g.add_coins(1)
	await _warte(0.1)
	_pruefe(_m.hud._toast.begins_with("42"), "42")
	_g.add_coins(57)
	await _warte(0.1)
	_pruefe(_m.hud._toast.contains("Luftballons"), "99 Luftballons")
	for p in _m.players:
		p.pups_los()
	await _warte(1.1)
	_pruefe(_m.hud._banner == "Pups-Trio!", "Pups-Trio")
	for k in 12:
		j.gepupst(_m.players[0])
	_pruefe(_m.hud._toast.contains("Fenster auf"), "Fenster auf")
	for k in 4:
		for p in _m.players:
			p.velocity.y = -800.0
		await _warte(0.9)
	_pruefe(_m.hud._toast.begins_with("Synchron"), "Synchronspringen")
	_taste(KEY_LEFT, true)
	_stelle(_m.players[0], Vector2(40, 15 * 48.0))
	await _warte(2.2)
	_pruefe(_m.hud._toast.begins_with("Falsche Richtung"), "falsche Richtung")
	var vorher: int = _g.coins
	await _warte(7.5)
	_taste(KEY_LEFT, false)
	_pruefe(j._links_stufe == 3, "Münzregen für Sturköpfe")
	await _warte(23.0)
	_pruefe(j._ruhe[_m.players[1]] > w.EINSCHLAFEN and _m.players[1].visual._figur.anim == "blinzeln", "eingeschlafen")
	_pruefe(_g.coins != vorher, "  Münzen sind angekommen")
	await _tippe(KEY_W)
	_pruefe(_m.hud._toast == "Guten Morgen, Panti!", "aufgewacht")
	for k in 3:
		var p: Node = _m.players[0]
		p.respawn(Vector2(900, _m.level_size.y + 130.0))
		await _warte(0.1)
		p.respawn(Vector2(200, 15 * 48.0 - 2.0))
		await _warte(0.1)
	_pruefe(_m.hud._toast.begins_with("Das Loch"), "dreimal ins selbe Loch")
	var namen: Array = []
	for k in 10:
		_m.open_pause()
		namen.append(_m.menu._title)
		_m.menu.close()
	_pruefe(namen.has("Schon wieder Pause?") and namen.has("Pipi-Pause?") and namen.count("Pause") == 8, "Pausentitel")
	# ganz oben an die Zielfahne
	for f in _m.world.get_children():
		if f.get("goal") == true:
			_m.players[0].respawn(f.global_position + Vector2(-10, -4.2 * 48.0))
	await _warte(0.3)
	_pruefe(_m.completing and _m.hud._toast.begins_with("Von ganz oben"), "Fahnenspitze")
	_m.hud._abr.gesamt = 9500
	await _warte(3.4)
	_pruefe(_m.hud._toast.contains("NEUNTAUSEND"), "über neuntausend")
	w.heute = {"month": 4, "day": 1, "hour": 12}
	_pruefe(w.titel() == "Sternenpupser", "1. April")
	w.heute = {"month": 4, "day": 2, "hour": 12}
	var karte := await _zur_karte()
	_pruefe(w.titel() == "Sternenhüpfer", "2. April")
	await _warte(16.5)
	_pruefe(karte._helden[0].anim == "tanzen", "auf der Karte wird getanzt, wenn niemand drückt")


# ---------------------------------------------------------------- Spielstand

func _pruefe_spielstand() -> void:
	_g.geheimnisse = {"wiese": true, "drache": true}
	_g.unlocked = 7
	_g.save_progress()
	_g.geheimnisse = {}
	_g.load_progress()
	_pruefe(_g.geheimnisse.size() == 2 and _g.geheimnisse.has("wiese") and _g.geheimnisse.has("drache"), "gespeichert und wieder geladen")
	# Spielstand von früher: Ostereier, keine Geheimnisse
	var alt := ConfigFile.new()
	alt.set_value("fortschritt", "bis_level", "level_06")
	alt.set_value("fortschritt", "geschaffte_level", ["level_01", "level_02"])
	alt.set_value("fortschritt", "ostereier", ["wiese", "schnee", "wasser", "wolken", "vulkan", "drache", "finale"])
	alt.save("user://spielstand.cfg")
	_g.geheimnisse = {}
	_g.completed = {}
	_g.load_progress()
	_pruefe(_g.geheimnisse.is_empty() and not _g.alle_geheimnisse(), "alte Ostereier zählen nicht mehr")
	_pruefe(_g.unlocked == 6 and _g.completed.size() == 2, "Fortschritt aus dem alten Spielstand bleibt")
	# Unsinn in der Datei
	alt.set_value("fortschritt", "geheimnisse", ["wiese", "quatsch"])
	alt.save("user://spielstand.cfg")
	_g.load_progress()
	_pruefe(_g.geheimnisse.keys() == ["wiese"], "unbekannte Einträge werden übergangen")
	for w in _g.WORLDS:
		_g.finde_geheimnis(w.theme)
	_pruefe(_g.alle_geheimnisse(), "alle sieben: Kronen")
	var karte := await _zur_karte()
	karte.buch.zeige()
	await _warte(0.8)
	_pruefe(karte.buch.visible, "Karte und Geheimbuch zeigen alle sieben")
