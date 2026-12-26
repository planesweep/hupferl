extends SceneTree
## Prüft mit echten Tastendrücken das Spielchen jedes Bewohners, dass keiner endlos Belohnungen verteilt, und die Länge der Sprüche.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_bewohner.gd        # -- --nur=wolle

const T := 48.0
const BODEN := 15 * 48.0
const PFAD := "user://testbewohner.txt"
const MUSTER := "..S........................................................Z"

var _fehler := 0
var _g: Node
var _m: Node
var _p: Node
var _b: Node


func _initialize() -> void:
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


func _warte(sekunden: float) -> void:
	for i in int(sekunden * 60.0):
		await physics_frame


func _bis(was: Callable, hoechstens: float) -> bool:
	for i in int(hoechstens * 60.0):
		if was.call():
			return true
		await physics_frame
	return was.call()


func _tippe(k: int, sekunden: float = 0.1) -> void:
	_taste(k, true)
	await _warte(sekunden)
	_taste(k, false)


## Mit den Pfeiltasten zu einer Stelle laufen
func _lauf(x: float, hoechstens: float = 8.0) -> void:
	for i in int(hoechstens * 60.0):
		var d: float = x - _p.global_position.x
		_taste(KEY_RIGHT, d > 8.0)
		_taste(KEY_LEFT, d < -8.0)
		if absf(d) <= 8.0 and absf(_p.velocity.x) < 60.0:
			break
		await physics_frame
	_taste(KEY_RIGHT, false)
	_taste(KEY_LEFT, false)
	await _warte(0.1)


func _hin(x: float, y: float = BODEN - 1.0) -> void:
	_p.global_position = Vector2(x, y)
	_p.velocity = Vector2.ZERO
	_m.camera.snap_to(_p.global_position)
	await _warte(0.1)


## Kleines Level: "unten" ist die Reihe auf dem Boden, "boden" der Boden darunter
func _level(thema: String, unten: String, boden: String = "", kopf: String = "", mitspieler: int = 1) -> void:
	var t := "; name=Test\n; thema=%s\n%s" % [thema, kopf]
	for i in 14:
		t += ".".repeat(60) + "\n"
	t += unten.rpad(60, ".") + "\n"
	for i in 3:
		t += (boden if boden != "" else "#".repeat(60)) + "\n"
	var f := FileAccess.open(PFAD, FileAccess.WRITE)
	f.store_string(t)
	f.close()
	_g.levels[0].file = PFAD
	_g.levels[0].boss = "boss" in kopf
	_g.schwierigkeit = 1
	_g.lives = 50
	_g.coins = 0         # bei 100 würde ein Leben daraus
	_g.joined.clear()
	_g.add_player("kb1", 0)
	for i in mitspieler - 1:
		_g.add_player("joy", 20 + i)      # stehen nur da
	var alt: Node = _g.main
	_g.start_level(0)
	while _g.main == null or _g.main == alt or _g.main.players.is_empty():
		await physics_frame
	_m = _g.main
	_p = _m.players[0]
	_b = get_nodes_in_group("bewohner")[0]
	await _warte(0.4)


func _dinge(kind: String) -> int:
	var n := 0
	for k in _m.world.get_children():
		if k.get("kind") == kind and k.has_method("rise_from") and not k.is_queued_for_deletion():
			n += 1
	return n


func _muenzen() -> int:
	return _m.world.get_children().filter(func(k: Node) -> bool: return k.has_method("pop_up") and not k.collected).size()


func _los() -> void:
	_g = root.get_node("Game")
	if FileAccess.file_exists(_g.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	var nur := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nur="):
			nur = a.get_slice("=", 1)
	for was: String in ["sprueche", "grundlagen", "buddel", "yeti", "schildi", "wolle", "frosch", "igel", "schweini", "sonderfaelle"]:
		if nur == "" or nur == was:
			await call("_" + was)
	DirAccess.remove_absolute(PFAD)
	print("fertig, Fehler: ", _fehler)
	quit(1 if _fehler > 0 else 0)


func _sprueche() -> void:
	var texte: Script = load("res://scripts/bewohner_texte.gd")
	var alle: Array[String] = []
	for w: String in texte.WER:
		for was: String in ["hallo", "wieder", "tipps", "pups", "winken", "mini", "gross", "muschel", "trost"]:
			_pruefe(texte.WER[w].has(was), "%s: %s fehlt" % [w, was]) if not texte.WER[w].has(was) else null
		for liste in texte.WER[w].values():
			if liste is Array:
				alle.append_array(liste)
	for d: Dictionary in [texte.WELT, texte.BOSS]:
		for liste: Array in d.values():
			alle.append_array(liste)
	alle.append_array(texte.NACHBAR_PUPS + texte.BOSS_GESCHAFFT + texte.FLIEGEN)
	for g: Array in texte.GESPRAECH:
		alle.append_array(g)
	var zu_lang := alle.filter(func(s: String) -> bool: return s.replace("%s", "Hündchen").length() > 62)
	_pruefe(zu_lang.is_empty(), "%d Sprüche, keiner länger als zwei Zeilen %s" % [alle.size(), zu_lang])
	var fremd := {}
	for s in alle:
		for i in s.length():
			if not _g.font.has_char(s.unicode_at(i)):
				fremd[s[i]] = true
	_pruefe(fremd.is_empty(), "die Schrift kennt alle Zeichen %s" % [fremd.keys()])


## Reihenfolge, Zurückwinken, Trösten, Schlafen außerhalb des Bildes
func _grundlagen() -> void:
	await _level("wiese", "..S.....k....k....k....k..................................Z")
	var wer: Array = get_nodes_in_group("bewohner").map(func(b: Node) -> String: return b.wer)
	_pruefe(wer == ["buddel", "hoppel", "mimi", "buddel"], "Reihenfolge im Level: %s" % [wer])
	var h: Node = get_nodes_in_group("bewohner")[1]
	await _lauf(h.global_position.x - 100.0)
	await _bis(func() -> bool: return h._spass == "", 3.0)
	await _tippe(KEY_MINUS)
	_pruefe(await _bis(func() -> bool: return h._spass in ["winken", "tanzen"], 0.5), "wer winkt, dem wird zurückgewunken")
	_m._verluste += 1
	_pruefe(await _bis(func() -> bool: return " ".join(h._zeilen) in load("res://scripts/bewohner_texte.gd").WER.hoppel.trost.map(func(s: String) -> String: return s.replace("%s", "Leo")), 8.0), "verlorenes Leben: Hoppel tröstet (%s)" % " ".join(h._zeilen))
	await _hin(56.0 * T)
	await _warte(0.5)
	var t: float = h._t
	await _warte(0.5)
	_pruefe(h._t == t, "außerhalb des Bildes schlafen sie")


func _buddel() -> void:
	await _level("wiese", "..S.......k...............................................Z", "################..##########################################")
	var muenzen: int = _g.coins
	await _lauf(_b.global_position.x - 20.0)
	await _warte(0.3)
	_pruefe(_g.coins == muenzen + 5, "Buddel schenkt 5 Münzen")
	var gut := true
	for runde in 3:
		var vorher: float = _b.global_position.x
		if not await _bis(func() -> bool: return _b._wo == _b.Wo.IM_LOCH, 12.0):
			_pruefe(false, "Buddel gräbt nicht (Runde %d)" % runde)
			return
		gut = gut and _m.is_solid(floori(_b.global_position.x / T), 15) and absf(_b.global_position.x - vorher) >= 3 * T - 1.0
		await _lauf(_b.global_position.x - 10.0)
		gut = gut and await _bis(func() -> bool: return _b._wo in [_b.Wo.RAUS, _b.Wo.OBEN] and _b._runde == runde + 1, 3.0)
	_pruefe(gut, "Buddel taucht dreimal woanders auf und nie über der Grube")
	_pruefe(_dinge("gross") + int(_p.form == "gross") == 1, "in der Schatzkiste ist eine Riesenbeere")
	muenzen = _g.coins
	await _warte(9.0)
	_pruefe(_b._wo == _b.Wo.OBEN and _b._runde == 3 and _g.coins == muenzen, "nach drei Funden ist Schluss")

	await _level("wiese", "..S.......k...............................................Z")
	await _lauf(_b.global_position.x)
	await _bis(func() -> bool: return _b._wo == _b.Wo.IM_LOCH, 12.0)
	await _lauf(_b.global_position.x - 110.0)
	await _tippe(KEY_DOWN)
	_pruefe(await _bis(func() -> bool: return _b._spass == "husten", 1.5), "Pups in den Hügel: er kommt hustend heraus")
	await _warte(0.2)
	_pruefe(_dinge("bohne") == 1, "und gibt eine Pupsbohne ab")


func _yeti() -> void:
	await _level("schnee", "..S.......k...............................................Z", "", "", 3)
	await _lauf(_b.global_position.x - 30.0)
	_pruefe(_p.form == "normal", "Oma Yeti wärmt nicht im Vorbeilaufen")
	_pruefe(await _bis(func() -> bool: return _p.form == "gross", 2.5), "Oma Yeti: kurz stehen bleiben macht groß")
	_p.set_form("normal")
	await _warte(2.5)
	_pruefe(_p.form == "normal", "aber nur einmal")
	for q in _m.players.slice(1):
		q.global_position = _b.global_position + Vector2(30, -2)
	await _warte(1.8)
	_pruefe(_m.players.all(func(q: Node) -> bool: return q == _p or q.form == "gross"), "jeder Mitspieler kommt dran")
	_pruefe(_b._schal > 45.0, "der Schal wächst (%d Pixel)" % _b._schal)
	await _tippe(KEY_DOWN)
	_pruefe(await _bis(func() -> bool: return _b._pups_in > 0.0, 1.5), "Pups: Hohoho!")


func _schildi() -> void:
	await _level("wasser", "..S.......k.....................A.........................Z")
	await _hin(_b.global_position.x, _b.global_position.y - 60.0)
	_pruefe(await _bis(func() -> bool: return _p.is_on_floor() and _b._gaeste() == 1, 2.0), "auf Schildis Panzer kann man stehen")
	var start: float = _b.global_position.x
	var muenzen: int = _g.coins
	_pruefe(await _bis(func() -> bool: return _b._faehrt(), 3.0), "das Taxi fährt los")
	await _warte(0.8)
	await _tippe(KEY_DOWN)
	_pruefe(await _bis(func() -> bool: return _b._turbo > 0.0, 1.0), "Pups-Turbo")
	await _bis(func() -> bool: return _b._fahrt == _b.Fahrt.ENDE, 14.0)
	var weit: float = (_b.global_position.x - start) / T
	_pruefe(weit > 5.0 and absf(_p.global_position.x - _b.global_position.x) < 60.0, "sie nimmt die Figur %.1f Blöcke mit" % weit)
	_pruefe(_g.coins - muenzen >= 4, "unterwegs gibt es Münzen (%d)" % (_g.coins - muenzen))
	_pruefe(await _bis(func() -> bool: return _b._fahrt == _b.Fahrt.WARTET, 16.0) and absf(_b.global_position.x - start) < 2.0, "und wieder zurück")
	await _bis(func() -> bool: return _b._fahrt == _b.Fahrt.HIN, 6.0)
	await _warte(0.3)
	_pruefe(_b._fahrt == _b.Fahrt.HIN and _muenzen() <= 1, "zweite Fahrt ohne neue Münzen (%d übrig)" % _muenzen())
	await _level("wasser", "..S.......k...A...........................................Z", "", "")
	await _hin(_b.global_position.x, _b.global_position.y - 60.0)
	await _bis(func() -> bool: return _b._faehrt(), 3.0)
	_pruefe(_b._weg != 0.0, "ein Seeigel am Boden stört nicht (%d Blöcke Weg)" % roundi(_b._weg / T))


func _wolle() -> void:
	await _level("wolken", "..S.......k...............................................Z")
	await _lauf(_b.global_position.x)
	await _bis(func() -> bool: return _p.is_on_floor(), 1.0)
	_pruefe(_p.is_on_floor(), "unter Wolle kann man durchlaufen")
	var leben: int = _g.lives
	_taste(KEY_SPACE, true)
	_pruefe(await _bis(func() -> bool: return _b._zahl.get(0, 0) == 3, 5.0), "Wolle zählt mit: drei")
	_pruefe(await _bis(func() -> bool: return _b._leben_weg, 5.0) and _g.lives == leben + 1, "fünf Hüpfer: ein Leben")
	_taste(KEY_SPACE, false)
	_pruefe(await _bis(func() -> bool: return _b._ruhe == "schlafen", 6.0), "dann schläft sie ein")
	await _bis(func() -> bool: return _p.is_on_floor(), 6.0)
	_taste(KEY_RIGHT, true)
	await _warte(0.3)
	_taste(KEY_RIGHT, false)
	await _warte(1.0)
	await _bis(func() -> bool: return _p.is_on_floor(), 3.0)
	await _tippe(KEY_DOWN)
	_pruefe(await _bis(func() -> bool: return _b._ruhe == "stehen", 1.5), "ein Pups weckt sie")
	await _lauf(_b.global_position.x)
	_taste(KEY_SPACE, true)
	await _warte(6.0)
	_taste(KEY_SPACE, false)
	_pruefe(_g.lives == leben + 1, "es gibt kein zweites Leben")


func _frosch() -> void:
	await _level("vulkan", "..S.......k...............................................Z", "", "", 2)
	await _lauf(_b.global_position.x - 100.0)
	_pruefe(_b._brennt and _p.form == "normal", "Löschis Feuer brennt und tut nicht weh")
	_pruefe(await _bis(func() -> bool: return _b._spass == "niesen", 14.0), "Löschi niest")
	await _bis(func() -> bool: return _b._spass == "", 3.0)
	await _tippe(KEY_DOWN)
	_pruefe(await _bis(func() -> bool: return not _b._brennt, 1.5), "ein Pups löscht das Feuer")
	await _warte(0.3)
	var chilis := _dinge("feuer")
	_pruefe(chilis == 2, "für jeden Mitspieler ein Chili (%d)" % chilis)
	_pruefe(await _bis(func() -> bool: return _b._brennt, 25.0), "er niest es wieder an")
	await _bis(func() -> bool: return _b._spass == "" and _b._pups_in <= 0.0, 5.0)
	await _tippe(KEY_DOWN)
	await _bis(func() -> bool: return not _b._brennt, 1.5)
	await _warte(0.3)
	_pruefe(not _b._brennt and _dinge("feuer") <= chilis, "beim zweiten Mal gibt es kein Chili mehr")


func _igel() -> void:
	await _level("drache", "..S.......k...............................................Z")
	await _lauf(_b.global_position.x - 20.0)
	await _tippe(KEY_DOWN)
	_pruefe(await _bis(func() -> bool: return _b._ruhe == "verstecken", 1.5), "Ritter Igel versteckt sich vor einem Pups")
	_pruefe(await _bis(func() -> bool: return _b._ruhe == "stehen", 4.0), "und kommt wieder heraus")
	_pruefe(await _bis(func() -> bool: return get_nodes_in_group("enemies").size() == 1, 14.0), "ist niemand da, kommt ein einzelner Gegner")
	var e: Node = get_nodes_in_group("enemies")[0]
	_pruefe(absf(e.global_position.x - _p.global_position.x) > 180.0, "mit Abstand (%d Pixel)" % absf(e.global_position.x - _p.global_position.x))
	_p.invuln = 99.0
	_pruefe(await _bis(func() -> bool: return is_instance_valid(e) and _b._ruhe == "verstecken", 12.0), "vor dem Gegner geht der Helm zu")
	for i in 5:
		if not is_instance_valid(e) or e.is_defeated():
			break
		await _hin(e.global_position.x, e.global_position.y - 90.0)
		await _bis(func() -> bool: return _p.is_on_floor() or not is_instance_valid(e) or e.is_defeated(), 1.0)
	_pruefe(await _bis(func() -> bool: return _dinge("blase") + int(_p.form == "blase") == 1, 1.5), "wer den Gegner besiegt, bekommt den Blasenstab")
	await _warte(12.0)
	_pruefe(get_nodes_in_group("enemies").is_empty(), "danach kommt kein Gegner mehr")


func _schweini() -> void:
	await _level("finale", "..S.......k...............................................Z")
	var muenzen: int = _g.coins
	await _lauf(_b.global_position.x - 20.0)
	await _bis(func() -> bool: return _g.coins == muenzen + 5, 1.0)
	muenzen = _g.coins
	# mit den Pfeiltasten unter die Torten laufen
	for i in 60 * 24:
		var torten: Array = _m.world.get_children().filter(func(k: Node) -> bool: return k.has_method("fliege") and not k._vorbei)
		if _b._blech == 1 and _b._noch == 0 and _b._offen == 0:
			break
		if not torten.is_empty():
			var t: Node = torten[0]
			var rest: float = maxf(0.0, (-t._v.y + sqrt(maxf(0.0, t._v.y * t._v.y + 2.0 * t.SCHWER * (BODEN - 40.0 - t.global_position.y)))) / t.SCHWER)
			var d: float = t.global_position.x + t._v.x * rest - _p.global_position.x
			_taste(KEY_RIGHT, d > 12.0)
			_taste(KEY_LEFT, d < -12.0)
		else:
			_taste(KEY_RIGHT, false)
			_taste(KEY_LEFT, false)
		await physics_frame
	_taste(KEY_RIGHT, false)
	_taste(KEY_LEFT, false)
	var pups := 3 if _b._pups_geschenk else 0      # Leo kann es beim Warten manchmal nicht halten
	_pruefe(_b._gefangen == 6 and _g.coins == muenzen + 6 + pups, "Schweini: %d von 6 Torten gefangen, %d Münzen" % [_b._gefangen, _g.coins - muenzen - pups])
	await _warte(0.2)
	_pruefe(_b._herz_weg, "ein ganzes Blech gibt ein Herz")
	await _bis(func() -> bool: return _b._blech == 3 and _b._noch == 0 and _b._offen == 0, 60.0)
	await _warte(6.0)
	_pruefe(_b._blech == 3 and _b._noch == 0 and _b._offen == 0, "nach drei Blechen ist der Ofen leer")


func _sonderfaelle() -> void:
	var texte: Script = load("res://scripts/bewohner_texte.gd")
	await _level("drache", "..S.......k...............................................Z", "", "; fliegen=1\n")
	var muenzen: int = _g.coins
	_taste(KEY_SPACE, true)
	_taste(KEY_RIGHT, true)
	await _warte(0.5)
	_taste(KEY_SPACE, false)
	await _bis(func() -> bool: return _g.coins >= muenzen + 5 or _p.global_position.x > _b.global_position.x + 200.0, 5.0)
	_taste(KEY_RIGHT, false)
	_pruefe(_g.coins >= muenzen + 5, "Flug-Level: Geschenk im Vorbeifliegen")

	await _level("schnee", "..S.......k.....................................K.........", "", "; boss=2\n")
	await _lauf(_b.global_position.x - 60.0)
	_pruefe(await _bis(func() -> bool: return " ".join(_b._zeilen) in texte.BOSS[2].slice(1), 12.0), "Endgegner-Level: Tipp zum Frost-Grumpel (%s)" % " ".join(_b._zeilen))
	_b._starte("")
	_pruefe(await _bis(func() -> bool: return _b._zittert(), 4.0), "und alle zittern")

	# Schweini neben einer Grube: keine Torte darf hineinlocken
	await _level("finale", "..S.......k...............................................Z", "############...#############################################")
	_b._such_platz()
	_pruefe(_b._platz.max() < 12 * T, "neben einer Grube fallen die Torten nur auf festen Boden")

	# Kleinkind-Modus: Wolle ist nachsichtig
	await _level("wolken", "..S.......k...............................................Z")
	_p.set_kid(true)
	await _lauf(_b.global_position.x)
	var leben: int = _g.lives
	for i in 8:
		await _tippe(KEY_SPACE, 0.3)
		await _bis(func() -> bool: return _p.is_on_floor(), 4.0)
	_pruefe(_g.lives == leben + 1, "Kleinkind-Modus: auch mit Bodenberührung schafft man die fünf")
