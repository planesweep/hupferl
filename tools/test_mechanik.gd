extends SceneTree
## Prüft die Level-Bausteine: Taktsteine, Aufwind, Hängezapfen, Riesenkugel, Sternmünzen, Scheinwand, Eis und Dunkelheit,
## an Land und unter Wasser, allein, zu dritt und im Kleinkind-Modus. Dazu das Speichern der Sternmünzen und alte Spielstände.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken), mit --nur=kugel,takt laufen nur diese Teile:
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_mechanik.gd [-- --nur=takt,wind,zapfen,kugel,stern,wand,dunkel,eis,boss,schnee,spielstand]

const T := 48.0
const BODEN := 15 * T        # Oberkante der ersten Bodenreihe
const PFAD := "user://mechanik.txt"

var _fehler := 0
var _nur: PackedStringArray = []
var _g: Node
var _m: Node
var _p: Node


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


func _warte(sekunden: float) -> void:
	for i in roundi(sekunden * 60.0):
		await physics_frame


## Wartet, bis die Bedingung stimmt. false = Zeit vorbei
func _bis(bedingung: Callable, hoechstens: float) -> bool:
	for i in roundi(hoechstens * 60.0):
		if bedingung.call():
			return true
		await physics_frame
	return bedingung.call()


## Baut ein kleines Level aus den untersten Zeilen (oben kommt Luft dazu) und startet es
func _lade(kopf: String, unten: Array, spieler: int = 1, kinder: Array = [], stufe: int = 1) -> void:
	for k in [KEY_RIGHT, KEY_LEFT, KEY_SPACE, KEY_SHIFT, KEY_D, KEY_W]:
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
		_g.joined[i].kid = i in kinder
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
	return _m.world.get_children().filter(func(n: Node) -> bool: return n.get_script() and n.get_script().resource_path.ends_with(skript + ".gd"))


## Wartet, bis dieses Brett gerade eben aufgetaucht ist
func _frisch(stein: Node) -> void:
	await _bis(func() -> bool: return stein._cs.disabled, 8.0)
	await _bis(func() -> bool: return not stein._cs.disabled, 8.0)


func _dran(teil: String) -> bool:
	return _nur.is_empty() or teil in _nur


## Blasenstab: in der Schneewelt Schneebälle, der Gegner kullert davon und haut den nächsten um; sonst Seifenblasen
func _schneeball() -> void:
	for welt in ["schnee", "wiese"]:
		await _lade("; thema=" + welt, [
			"................................................#",
			"..S.........E.......E........................Z..#",
			"#################################################", "#################################################", "#################################################"])
		_p = _m.players[0]
		_p.set_form("blase", false)
		var alle: Array = get_nodes_in_group("enemies")
		alle.sort_custom(func(a: Node, b: Node) -> bool: return a.global_position.x < b.global_position.x)
		var a: Node = alle[0]
		var b: Node = alle[1]
		_hin(_p, a.global_position.x / T - 5.0)
		_p.facing = 1
		await _warte(0.2)
		var muenzen: int = _g.coins
		_taste(KEY_SHIFT, true)
		await _warte(0.1)
		_taste(KEY_SHIFT, false)
		var schuss: Array = get_nodes_in_group("shots_%d" % _p.slot)
		_pruefe(schuss.size() == 1 and schuss[0].schnee == (welt == "schnee"), welt + ": richtiges Geschoss")
		_pruefe(await _bis(func() -> bool: return is_instance_valid(a) and a._trapped, 1.5), welt + ": Gegner getroffen")
		if not is_instance_valid(a):
			continue
		var von: Vector2 = a.global_position
		await _warte(0.8)
		if welt == "schnee":
			_pruefe(is_instance_valid(a) and a.global_position.x > von.x + 2 * T and absf(a.global_position.y - BODEN) < 6.0, "schnee: Kugel kullert am Boden davon")
			_pruefe(await _bis(func() -> bool: return not is_instance_valid(b) or b.is_defeated(), 2.5), "schnee: und haut den nächsten um")
			_pruefe(await _bis(func() -> bool: return not is_instance_valid(a), 4.0) and _g.coins >= muenzen + 3, "schnee: zerplatzt, Münzen gibt es auch")
		else:
			_pruefe(is_instance_valid(a) and a.global_position.y < von.y - 20.0, "wiese: Blase schwebt nach oben")


func _los() -> void:
	_g = root.get_node("Game")
	if FileAccess.file_exists(_g.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	for teil: Array in [["takt", _takt], ["wind", _wind], ["zapfen", _zapfen], ["kugel", _kugel], ["stern", _stern], ["wand", _wand],
			["dunkel", _dunkel], ["eis", _eis], ["boss", _boss], ["schnee", _schneeball], ["spielstand", _spielstand]]:
		if _dran(teil[0]):
			print("--- ", teil[0])
			await teil[1].call()
	DirAccess.remove_absolute(PFAD)
	print("fertig, Fehler: ", _fehler)
	quit(1 if _fehler > 0 else 0)


# ---------------------------------------------------------------- Taktsteine

const TAKT := [
	"..................................",
	"..S.......111222....E.............",
	"########..........##111###########",
	"########..........##...###########",
	"########..........################"]


func _takt() -> void:
	await _lade("; thema=wiese", TAKT)
	var steine := _alle("taktstein")
	_pruefe(steine.size() == 3 and steine[0].breite == 3, "drei Bretter, je drei Kacheln breit")
	# Immer genau eine Farbe, regelmäßiger Wechsel
	var wechsel := []
	var beide := 0
	var alt: bool = steine[0]._cs.disabled
	for i in 60 * 11:
		await physics_frame
		if steine[0]._cs.disabled == steine[1]._cs.disabled:
			beide += 1
		if steine[0]._cs.disabled != alt:
			alt = steine[0]._cs.disabled
			wechsel.append(i)
	_pruefe(beide <= 8, "nie sind beide Farben da oder beide weg (%d Bilder)" % beide)
	_pruefe(wechsel.size() >= 3 and absf((wechsel[2] - wechsel[1]) / 60.0 - 2.6) < 0.05, "Wechsel alle %.2f s bei Normal" % ((wechsel[2] - wechsel[1]) / 60.0))
	# Draufstehen: trägt, dann fällt man
	await _frisch(steine[0])
	_hin(_p, 11.5, 1.2)
	await _warte(0.5)
	_pruefe(_p.is_on_floor() and _p.global_position.y < 14 * T + 4.0, "rosa Brett trägt")
	await _warte(2.4)
	_pruefe(not _p.is_on_floor() or _p.global_position.y > 14 * T + 20.0 or not _p.is_normal(), "nach dem Wechsel fällt man durch")
	# Pause: die Uhr steht
	_hin(_p, 3.0)
	var uhr: float = _m.takt
	paused = true
	await _warte(0.5)
	paused = false
	_pruefe(absf(_m.takt - uhr) < 0.05, "in der Pause steht die Uhr")
	# Schwierigkeit in der Pause umgestellt: kein Brett springt sofort um
	await _bis(func() -> bool: return not steine[0]._cs.disabled and steine[0]._auf > 0.99, 6.0)
	await _warte(0.4)
	for i in 3:
		var da: bool = steine[0]._cs.disabled
		_g.schwierigkeit = i
		await _warte(0.05)
		_pruefe(steine[0]._cs.disabled == da, "umstellen auf %s: Brett bleibt, wie es ist" % _g.STUFEN[i])
	_g.schwierigkeit = 1
	# Gegner auf einem Taktstein: fällt mit herunter und bleibt heil
	var e: Node = get_nodes_in_group("enemies")[0]
	_hin(_p, 16.0, 6.0)
	_p.state = 1
	await _warte(6.0)
	_pruefe(not is_instance_valid(e) or not e.active or e.global_position.y < 17 * T, "Gegner auf dem Taktstein landet auf festem Boden (Zeile %.1f)" % ((e.global_position.y / T) if is_instance_valid(e) else -1.0))
	# Kleinkind: landet nach dem Sturz auf festem Boden, nicht auf dem verschwundenen Brett
	await _lade("; thema=wiese", TAKT, 1, [0])
	steine = _alle("taktstein")
	_hin(_p, 6.0)
	await _warte(0.6)
	await _frisch(steine[0])
	_hin(_p, 11.5, 1.1)
	await _warte(1.0)
	_pruefe(_p.is_on_floor(), "Kleinkind steht auf dem Brett")
	var stuerze := 0
	var y_alt: float = _p.global_position.y
	for i in 60 * 4:
		await physics_frame
		if _p.global_position.y < y_alt - 60.0:
			stuerze += 1
		y_alt = _p.global_position.y
	_pruefe(stuerze == 1 and _p.is_on_floor() and _p.global_position.x < 8 * T, "Kleinkind fällt nur %dx und steht dann auf festem Boden (Spalte %.1f)" % [stuerze, _p.global_position.x / T])
	# Unter Wasser
	await _lade("; thema=wasser", TAKT)
	steine = _alle("taktstein")
	await _frisch(steine[0])
	_hin(_p, 11.5, 1.4)
	await _warte(1.2)
	_pruefe(_p.is_on_floor(), "Taktstein trägt auch unter Wasser")


# ---------------------------------------------------------------- Aufwind

const WIND := [
	"......................................",
	"......................................",
	"......................................",
	"......................................",
	"......................................",
	"......................................",
	"......................................",
	"......................................",
	"...................####...............",
	"......................................",
	"......................................",
	"......................................",
	"......................................",
	"......................................",
	"..S......!!.........!.......!.........",
	"############################.#########",
	"############################.#########",
	"############################.#########"]


func _wind() -> void:
	for welt in ["wiese", "wasser"]:
		await _lade("; thema=%s" % welt, WIND)
		_hin(_p, 10.0)
		await _warte(3.0)
		var hoch: float = (BODEN - _p.global_position.y) / T
		var tief := hoch
		var oben := hoch
		for i in 60:
			await physics_frame
			var h: float = (BODEN - _p.global_position.y) / T
			tief = minf(tief, h)
			oben = maxf(oben, h)
		_pruefe(tief > 6.5 and oben < 8.6 and oben - tief < 0.5, "%s: Aufwind trägt hoch und hält (%.1f bis %.1f Kacheln)" % [welt, tief, oben])
		if welt == "wiese":
			_taste(KEY_SPACE, true)
			await _warte(0.3)
			_taste(KEY_SPACE, false)
			_pruefe((BODEN - _p.global_position.y) / T > oben + 2.0, "abspringen geht noch höher (%.1f)" % ((BODEN - _p.global_position.y) / T))
	await _lade("; thema=wiese", WIND)
	var saeulen := _alle("aufwind")
	_pruefe(saeulen.size() == 3 and saeulen[0].breite == 2 and saeulen[1].hoehe == 6, "Säulen: zwei breit, unter der Decke nur %d hoch" % saeulen[1].hoehe)
	# Brause im Finale macht Pausen
	await _lade("; thema=finale", WIND, 3)
	var brause := _alle("aufwind")
	_pruefe(brause[0].stoss, "Finale: Brause mit Pausen")
	await _bis(func() -> bool: return brause[0].zyklus() < 0.1, 7.0)
	for i in 3:
		_hin(_m.players[i], 9.5 + i * 0.5)
	await _warte(2.4)
	_pruefe(_m.players.all(func(p: Node) -> bool: return p.global_position.y < BODEN - 5 * T), "alle drei fliegen zusammen hoch")
	await _bis(func() -> bool: return brause[0].noch() < 0.0, 7.0)
	await _warte(1.2)
	_pruefe(_m.players.all(func(p: Node) -> bool: return p.global_position.y > BODEN - 3 * T), "in der Pause sinken alle")


# ---------------------------------------------------------------- Hängezapfen

const ZAPFEN := [
	"........................................",
	"..........###########.....###...........",
	"............v...v..........v............",
	"........................................",
	"........................................",
	"..S.............E.......................",
	"############################..##########",
	"############################..##########",
	"############################..##########"]


func _zapfen() -> void:
	for welt in ["wiese", "wasser"]:
		await _lade("; thema=%s" % welt, ZAPFEN)
		var z: Array = _alle("zapfen")
		_pruefe(z.size() == 3 and z.all(func(n: Node) -> bool: return n._state == "haengt"), "%s: Zapfen hängen" % welt)
		_hin(_p, 12.5)
		_p.set_form("gross", false)
		await _warte(0.15)
		_pruefe(z[0]._state == "zittert" and z[2]._state == "haengt", "%s: der über der Figur zittert, der andere nicht" % welt)
		_pruefe(await _bis(func() -> bool: return _p.form == "normal", 3.0), "%s: wer stehen bleibt, wird getroffen" % welt)
		_hin(_p, 5.0)
		_pruefe(await _bis(func() -> bool: return z[0]._state == "haengt" and absf(z[0].global_position.y - 11 * T) < 2.0, 6.0), "%s: er wächst nach" % welt)
	# Vorbeirennen und vorbeigehen
	await _lade("; thema=wiese", ZAPFEN)
	var zz := _alle("zapfen")
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	_hin(_p, 8.0)
	_taste(KEY_RIGHT, true)
	await _warte(1.8)
	_taste(KEY_RIGHT, false)
	_pruefe(_p.is_normal() and _g.lives == 50 and _p.global_position.x > 16 * T, "wer weitergeht, wird nicht getroffen (Spalte %.1f)" % (_p.global_position.x / T))
	# Trifft Gegner
	await _lade("; thema=wiese", ZAPFEN)
	zz = _alle("zapfen")
	var e: Node = get_nodes_in_group("enemies")[0]
	e.speed = 0.0
	_hin(_p, 17.4)
	_p.set_kid(true)
	_pruefe(await _bis(func() -> bool: return not is_instance_valid(e) or e.is_defeated(), 2.5), "Zapfen besiegt den Gegner darunter")
	# Kleinkind: kein Schaden, der Zapfen zerspringt trotzdem
	await _lade("; thema=wiese", ZAPFEN, 1, [0])
	zz = _alle("zapfen")
	_hin(_p, 12.5)
	_pruefe(await _bis(func() -> bool: return zz[0]._state == "weg", 2.5) and _p.is_normal() and _g.lives == 50, "Kleinkind: nichts passiert, der Zapfen zerspringt")
	# Wer in der Blase vorbeischwebt, löst ihn nicht aus
	_hin(_p, 5.0)
	await _bis(func() -> bool: return zz[0]._state == "haengt", 6.0)
	_p.global_position = Vector2(12.5 * T, BODEN - 40.0)
	_p.state = 1
	await physics_frame
	await physics_frame
	_pruefe(zz[0]._state == "haengt", "Figur in der Blase löst ihn nicht aus")


# ---------------------------------------------------------------- Riesenkugel

func _bahn(laenge: int, extra: Dictionary = {}) -> Array:
	var zeilen := []
	for y in 7:
		var z := ("#" if y >= 4 else ".").repeat(laenge)
		for x: int in extra:
			for k in str(extra[x][0]).length():
				if y == extra[x][1] - k:
					z[x] = str(extra[x][0])[k]
		zeilen.append(z)
	zeilen[3][2] = "S"
	return zeilen


func _kugel() -> void:
	# Weglaufen: gehen reicht bei Leicht und Normal, bei Schwer muss man rennen
	for stufe in 3:
		await _lade("; thema=finale", _bahn(90, {8: ["@", 3]}), 1, [], stufe)
		var k: Node = _alle("rollkugel")[0]
		_hin(_p, 9.0)
		_taste(KEY_RIGHT, true)
		_taste(KEY_SHIFT, stufe == 2)
		_pruefe(await _bis(func() -> bool: return k._state == "faellt", 2.0), "%s: Kugel kommt, sobald man vorbei ist (%.1f Kacheln)" % [_g.STUFEN[stufe], (_p.global_position.x - k._heim.x) / T])
		var nah := INF
		for i in 60 * 7:
			await physics_frame
			if k._state == "rollt":
				nah = minf(nah, _p.global_position.x - k.global_position.x)
		_pruefe(_p.is_normal() and _g.lives == 50, "%s: wer %s, entkommt (kleinster Abstand %.1f Kacheln)" % [_g.STUFEN[stufe], "rennt" if stufe == 2 else "geht", nah / T])
	# Stehen bleiben: getroffen. Danach alle in der Blase: Kugel weg, am Checkpoint wieder scharf
	await _lade("; thema=finale", _bahn(90, {8: ["@", 3], 60: ["###", 3]}))
	var k: Node = _alle("rollkugel")[0]
	_hin(_p, 13.2)
	_pruefe(await _bis(func() -> bool: return not _p.is_normal(), 6.0), "wer stehen bleibt, wird überrollt")
	_pruefe(await _bis(func() -> bool: return _p.is_normal() and _p.global_position.x < 5 * T, 4.0), "zurück am Start")
	await _warte(0.7)
	_pruefe(k._state == "wartet", "Kugel ist nach dem Neuanfang wieder bereit (%s)" % k._state)
	_hin(_p, 13.3)
	await _warte(0.1)
	_pruefe(k._state == "faellt", "und kommt noch einmal")
	# Stufe hinauf, an der hohen Wand ist Schluss
	await _lade("; thema=finale", _bahn(90, {8: ["@", 3], 24: ["#", 3], 25: ["##", 3], 26: ["###", 3], 27: ["##", 3], 28: ["#", 3], 40: ["#", 3], 41: ["#", 3], 42: ["#", 3], 55: ["##", 3]}))
	k = _alle("rollkugel")[0]
	_hin(_p, 13.3)
	await _warte(0.2)
	_hin(_p, 70.0)
	var hoch := 0.0
	for i in 60 * 14:
		await physics_frame
		if k._state == "weg":
			break
		if k.global_position.x > 24 * T and k.global_position.x < 28 * T:
			hoch = maxf(hoch, (BODEN - k.global_position.y) / T)
	_pruefe(hoch > 3.5, "Kugel hüpft die Treppe hinauf (%.1f)" % hoch)
	_pruefe(k._state == "weg" and absf(k.global_position.x / T - 53.6) < 1.5, "an der zwei hohen Wand zerplatzt sie (Spalte %.1f)" % (k.global_position.x / T))
	# Grube
	await _lade("; thema=finale", _bahn(60, {8: ["@", 3]}).map(func(z: String) -> String: return z.left(30) + z.substr(30, 4).replace("#", ".") + z.substr(34)))
	k = _alle("rollkugel")[0]
	_hin(_p, 13.3)
	await _warte(0.2)
	_hin(_p, 50.0)
	_pruefe(await _bis(func() -> bool: return k._state == "weg", 12.0) and k.global_position.y > BODEN, "in der Grube verschwindet sie")
	# Kleinkind wird nicht verletzt, Glitzermuschel sprengt sie
	await _lade("; thema=finale", _bahn(90, {8: ["@", 3]}), 1, [0])
	k = _alle("rollkugel")[0]
	_hin(_p, 13.3)
	await _bis(func() -> bool: return k._state == "rollt" and k.global_position.x > _p.global_position.x + 3 * T, 8.0)
	_pruefe(_p.is_normal() and _g.lives == 50 and k._state == "rollt", "Kleinkind: die Kugel rollt drüber, nichts passiert")
	await _lade("; thema=finale", _bahn(90, {8: ["@", 3]}))
	k = _alle("rollkugel")[0]
	_hin(_p, 13.3)
	_p.star_time = 9.0
	_pruefe(await _bis(func() -> bool: return k._state == "weg", 8.0) and _p.is_normal(), "mit Glitzermuschel zerplatzt sie")
	# Zwei Kugeln, drei Figuren; einer bleibt weit hinten und wird nicht erschlagen
	await _lade("; thema=finale", _bahn(120, {8: ["@", 3], 16: ["@", 3], 100: ["###", 3]}), 3)
	var kugeln := _alle("rollkugel")
	for i in 3:
		_hin(_m.players[i], 21.0 + i * 0.6)
	await _warte(0.2)
	_pruefe(kugeln.all(func(n: Node) -> bool: return n._state == "faellt"), "zwei Kugeln kommen beide")
	for i in 3:
		_hin(_m.players[i], 96.0 + i * 0.6)
	await _bis(func() -> bool: return kugeln.all(func(n: Node) -> bool: return n._state == "weg"), 16.0)
	_pruefe(kugeln.all(func(n: Node) -> bool: return n._state == "weg"), "beide sind am Ende weg")
	# In der Höhle: fällt von der Decke statt aufs Dach
	await _lade("; thema=drache", ["#".repeat(80), "#".repeat(80), "#".repeat(80), ".".repeat(80)] + _bahn(80, {8: ["@", 3]}))
	k = _alle("rollkugel")[0]
	_hin(_p, 13.3)
	await _warte(0.9)
	_pruefe(k._state in ["faellt", "rollt"] and k.global_position.y > BODEN - 4.0 * T, "in der Höhle kommt sie unter der Decke heraus (Höhe %.1f)" % ((BODEN - k.global_position.y) / T))
	# Unter Wasser: langsamer als ein Schwimmer
	await _lade("; thema=wasser", _bahn(90, {8: ["@", 3]}))
	k = _alle("rollkugel")[0]
	_hin(_p, 9.0)
	_taste(KEY_RIGHT, true)
	await _warte(9.0)
	_taste(KEY_RIGHT, false)
	_pruefe(k._state != "wartet" and _p.is_normal() and _g.lives == 50, "unter Wasser entkommt ihr auch, wer nur schwimmt")


# ---------------------------------------------------------------- Sternmünzen

const STERN := [
	"..............................",
	"..............................",
	"..S....+......+......+........",
	"##############################",
	"##############################",
	"##############################"]


func _stern() -> void:
	for welt in ["wiese", "wasser"]:
		_g.sternmuenzen = {}
		await _lade("; thema=%s" % welt, STERN, 3)
		_pruefe(_m.sternmuenzen == 3, "%s: drei Sternmünzen im Level" % welt)
		var leben: int = _g.lives
		_hin(_p, 7.5)
		await _warte(0.2)
		_pruefe(_g.hat_sternmuenze(0, 0) and not _g.hat_sternmuenze(0, 1) and _g.zahl_sternmuenzen(0) == 1, "%s: die erste ist gefunden" % welt)
		# in der Blase zählt es nicht, beim Platzen an derselben Stelle aber schon
		_hin(_p, 14.5)
		_p.state = 1
		await physics_frame
		_p.state = 1
		_p.global_position = Vector2(14.5 * T, BODEN - 20.0)
		await _warte(0.1)
		var vorher: bool = _g.hat_sternmuenze(0, 1)
		_p.state = 0
		_p.global_position = Vector2(14.5 * T, BODEN - 1.0)
		await _warte(0.2)
		_pruefe(not vorher and _g.hat_sternmuenze(0, 1), "%s: in der Blase nicht, nach dem Platzen schon" % welt)
		_hin(_p, 21.5)
		await _warte(0.2)
		_pruefe(_g.zahl_sternmuenzen(0) == 3 and _g.lives == leben + 1, "%s: alle drei geben ein Leben" % welt)
		# Speichern, vergessen, laden
		_g.sternmuenzen = {}
		_g.load_progress()
		_pruefe(_g.zahl_sternmuenzen(0) == 3, "%s: nach dem Laden sind sie noch da" % welt)
		# Noch einmal: nur ein paar Münzen
		await _lade("; thema=%s" % welt, STERN)
		leben = _g.lives
		var muenzen: int = _g.coins
		var punkte: int = _m.punkte
		_hin(_p, 7.5)
		await _warte(0.2)
		_pruefe(_g.lives == leben and _g.coins == muenzen + 3 and _m.punkte < punkte + 500, "%s: schon gefundene geben nur 3 Münzen" % welt)
		DirAccess.remove_absolute(_g.SAVE_PATH)


# ---------------------------------------------------------------- Scheinwand

const WAND := [
	"..............................",
	"..............................",
	"..........####................",
	"..........####................",
	"..S.......%o+%................",
	"##############################",
	"##############################",
	"##############################"]


func _wand() -> void:
	for welt in ["wiese", "wasser"]:
		_g.sternmuenzen = {}
		await _lade("; thema=%s" % welt, WAND)
		var w: Node = _alle("scheinwand")[0]
		_pruefe(w.zellen.size() == 4, "%s: Wand verdeckt %d Kacheln samt Münzen" % [welt, w.zellen.size()])
		_hin(_p, 7.0)
		_taste(KEY_RIGHT, true)
		await _bis(func() -> bool: return _p.global_position.x > 12.0 * T, 3.0)
		_taste(KEY_RIGHT, false)
		await _warte(0.25)
		_pruefe(_p.global_position.x > 11.5 * T and w.self_modulate.a < 0.3, "%s: man läuft hinein, sie wird durchsichtig (%.2f)" % [welt, w.self_modulate.a])
		_pruefe(_g.hat_sternmuenze(0, 0), "%s: die Sternmünze dahinter ist gefunden" % welt)
		_hin(_p, 5.0)
		await _warte(0.5)
		_pruefe(w.self_modulate.a > 0.95, "%s: danach ist sie wieder dicht" % welt)
	DirAccess.remove_absolute(_g.SAVE_PATH)


# ---------------------------------------------------------------- Dunkelheit

const DUNKEL := [
	"........................................",
	"..............####......................",
	"...............v........................",
	"........................................",
	"........................................",
	"..S.....C...+....+....+...k..........Z..",
	"########################################",
	"########################################",
	"########################################"]


func _dunkel() -> void:
	for spieler in [1, 3]:
		_g.sternmuenzen = {}
		await _lade("; thema=drache\n; dunkel=0.97", DUNKEL, spieler, [2])
		var d: Node = null
		for l in _m.get_children():
			for n in l.get_children():
				if n.get_script() and n.get_script().resource_path.ends_with("dunkelheit.gd"):
					d = n
		_pruefe(d != null and is_equal_approx(_m.dunkel, 0.97), "%d Figuren: es ist dunkel" % spieler)
		_hin(_p, 12.0)
		await _warte(0.3)
		var stellen := []
		var xf: Transform2D = root.get_viewport().get_canvas_transform()
		var li: PackedVector3Array = d.material.get_shader_parameter("lichter")
		for i in int(d.material.get_shader_parameter("anzahl")):
			stellen.append((xf.affine_inverse() * Vector2(li[i].x, li[i].y)).x / T)
		var hell := func(spalte: float) -> bool: return stellen.any(func(x: float) -> bool: return absf(x - spalte - 0.5) < 0.6)
		_pruefe(hell.call(8) and hell.call(17), "Fahne und Sternmünzen leuchten")
		_pruefe(hell.call(15), "Zapfen leuchten schwach, damit man sie kommen sieht")
		_pruefe(int(d.material.get_shader_parameter("anzahl")) <= d.LICHTER, "höchstens %d Lichter" % d.LICHTER)
		_hin(_p, 37.4)
		_pruefe(await _bis(func() -> bool: return _m.completing, 2.0), "Ziel erreicht")
		await _warte(1.4)
		_pruefe(d.material.get_shader_parameter("staerke") < 0.05, "nach dem Ziel geht das Licht an")


# ---------------------------------------------------------------- Eis

func _eis() -> void:
	var weit := []
	for kopf in ["; thema=schnee", "; thema=schnee\n; glatt=1"]:
		await _lade(kopf, _bahn(60))
		_hin(_p, 5.0)
		_taste(KEY_RIGHT, true)
		await _warte(1.2)
		_taste(KEY_RIGHT, false)
		var x: float = _p.global_position.x
		await _warte(1.5)
		weit.append((_p.global_position.x - x) / T)
	_pruefe(weit[0] < 0.6 and weit[1] > 1.2 and weit[1] < 3.0, "Bremsweg %.1f Kacheln, auf Eis %.1f" % weit)


# ---------------------------------------------------------------- Vor dem Endgegner

func _boss() -> void:
	# Die Kugel rollt noch, wenn der Kampf beginnt
	await _lade("; thema=finale\n; boss=1", _bahn(80, {8: ["@", 3], 60: ["K", 3], 30: ["1111", 3]}), 3)
	var k: Node = _alle("rollkugel")[0]
	_hin(_p, 13.3)
	await _warte(0.3)
	_pruefe(k._state == "faellt" and not _m.boss_active, "Kugel kommt vor der Arena")
	for i in 3:
		_hin(_m.players[i], 52.0 + i)
	await _warte(0.3)
	_pruefe(_m.boss_active, "Kampf beginnt")
	await _bis(func() -> bool: return k._state == "weg", 14.0)
	_pruefe(k._state == "weg" and k.global_position.x < _m.arena_left + 2 * T, "Kugel kommt nicht in die Arena (Spalte %.1f)" % (k.global_position.x / T))


# ---------------------------------------------------------------- Alte Spielstände

func _schreibe(bis: String, geschafft: Array, mehr: Dictionary = {}) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("fortschritt", "bis_level", bis)
	cfg.set_value("fortschritt", "geschaffte_level", geschafft)
	cfg.set_value("fortschritt", "ostereier", ["wiese"])
	for k in mehr:
		cfg.set_value("fortschritt", k, mehr[k])
	cfg.set_value("einstellung", "schwierigkeit", 1)
	cfg.save(_g.SAVE_PATH)
	_g.unlocked = 1
	_g.completed = {}
	_g.sternmuenzen = {"level_01": 7}
	_g.load_progress()


func _spielstand() -> void:
	var papa: int = _g.level_nummer("level_24")
	var neu: int = _g.level_nummer("level_27")
	_pruefe(papa == _g.levels.size() - 1 and _g.levels[papa].boss, "Papa ist das allerletzte Level")
	_pruefe(neu == papa - 1 and _g.levels[neu].world == _g.levels[papa].world and not _g.levels[neu].boss, "das neue Level steht direkt davor in derselben Welt")
	var alle := []
	for i in 26:
		alle.append("level_%02d" % (i + 1))
	_schreibe("level_24", alle)
	_pruefe(_g.unlocked == _g.levels.size() and _g.completed.has(papa) and not _g.completed.has(neu), "alles geschafft (alter Stand): Papa bleibt offen, das neue Level ist offen, aber noch nicht geschafft")
	_pruefe(_g.sternmuenzen.is_empty(), "alter Stand ohne Sternmünzen lädt leer")
	_schreibe("level_24", alle.filter(func(n: String) -> bool: return n != "level_24"))
	_pruefe(_g.unlocked == _g.levels.size() and not _g.completed.has(papa), "Papa freigeschaltet, aber nicht besiegt: bleibt offen")
	_schreibe("level_23", [])
	_pruefe(_g.unlocked == _g.level_nummer("level_23") + 1, "beim Schattendrachen: Finale noch zu")
	_g.level_index = _g.level_nummer("level_23")
	_g.level_won()
	_pruefe(_g.unlocked == neu + 1, "nach dem Schattendrachen ist das neue Level offen")
	_g.level_index = neu
	_g.level_won()
	_pruefe(_g.unlocked == papa + 1 and _g.map_cursor == papa, "danach Papa")
	# Hin und zurück mit Sternmünzen; ein Level, das es nicht mehr gibt, stört nicht
	_schreibe("level_09", ["level_01", "gibt_es_nicht"], {"sternmuenzen": {"level_27": 5, "gibt_es_nicht": 7}})
	_pruefe(_g.hat_sternmuenze(neu, 0) and not _g.hat_sternmuenze(neu, 1) and _g.hat_sternmuenze(neu, 2), "Sternmünzen hängen am Dateinamen")
	_g.save_progress()
	_g.sternmuenzen = {}
	_g.load_progress()
	_pruefe(_g.zahl_sternmuenzen(neu) == 2 and _g.unlocked == _g.level_nummer("level_09") + 1, "speichern und laden")
	_schreibe("gibt_es_nicht", ["level_01", "level_02"])
	_pruefe(_g.unlocked >= 3, "unbekanntes Level im Spielstand: geschaffte Level bleiben offen (%d)" % _g.unlocked)
	DirAccess.remove_absolute(_g.SAVE_PATH)
