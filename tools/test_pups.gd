extends SceneTree
## Prüft mit echten Tastendrücken: Umdrehen, Pupsen, Pupskissen, Pupsbohne, Wackelbrett, Karussell, Bewohner, Riese und Hüpf-Kette.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_pups.gd

const LEVEL := """; name=Testplatz
; thema=wiese
....................................................................................................
....................................................................................................
....................................................................................................
....................................................................................................
....................................................................................................
....................................................................................................
....................................................................................................
....................................................................................................
...........................................................q........................................
....................................................................................................
....................................................................................................
....................................................................................................
....................................................................................................
....................................................................................................
..S.......k.........p...........................................................j..................Z
##############################..xxx..#######################################################.######
##############################.......#######################################################.######
##############################.......#######################################################.######
"""

var _fehler := 0
var _g: Node
var _m: Node
var _p: Node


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


func _tippe(k: int, sekunden: float = 0.1) -> void:
	_taste(k, true)
	await _warte(sekunden)
	_taste(k, false)


func _hin(spalte: float, hoch: float = 0.0) -> void:
	_p.global_position = Vector2(spalte * 48.0, 15 * 48.0 - 1.0 - hoch)
	_p.velocity = Vector2.ZERO
	_p.invuln = 0.0
	_m.camera.snap_to(_p.global_position)
	await _warte(0.1)


func _los() -> void:
	_g = root.get_node("Game")
	if FileAccess.file_exists(_g.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	var pfad := "user://testplatz.txt"
	var f := FileAccess.open(pfad, FileAccess.WRITE)
	f.store_string(LEVEL)
	f.close()
	_g.levels[0].file = pfad
	_g.schwierigkeit = 1
	_g.lives = 50
	_g.add_player("kb1", 0)
	_g.start_level(0)
	while _g.main == null or _g.main.players.is_empty():
		await physics_frame
	_m = _g.main
	_p = _m.players[0]
	await _warte(0.5)

	# Umdrehen: es müssen Drehbilder laufen und die Figur darf nie gestaucht werden
	var schmal := 9.0
	var bilder := {}
	_taste(KEY_RIGHT, true)
	await _warte(0.4)
	_taste(KEY_RIGHT, false)
	_taste(KEY_LEFT, true)
	for i in 24:
		await process_frame
		if _p.visual._figur.anim.begins_with("drehen"):
			bilder[_p.visual._figur.bild.frame] = true
			schmal = minf(schmal, absf(_p.visual._drehpunkt.scale.x))
	_taste(KEY_LEFT, false)
	_pruefe(bilder.size() == 6, "Umdrehen zeigt %d von 6 Drehbildern" % bilder.size())
	_pruefe(schmal > 0.7, "beim Umdrehen wird nichts zur Scheibe (schmalste Breite %.2f)" % schmal)

	# Bewohner beschenkt genau einmal, Pups bringt noch einmal etwas
	var b: Node = get_nodes_in_group("bewohner")[0]
	await _hin(12.0)
	var muenzen: int = _g.coins
	await _hin(10.6)
	await _warte(0.5)
	_pruefe(_g.coins == muenzen + 5, "Bewohner schenkt 5 Münzen (%d)" % (_g.coins - muenzen))
	await _hin(12.0)
	await _tippe(KEY_DOWN)
	await _warte(0.25)
	_pruefe(_p.visual._spass == "pups", "nach unten drücken: Figur bückt sich zum Pupsen")
	await _warte(0.6)
	_pruefe(_g.coins == muenzen + 8, "Bewohner freut sich über den Pups (+%d)" % (_g.coins - muenzen - 5))
	await _warte(1.3)
	_pruefe(b._spass == "pups", "Bewohner pupst zurück")

	# Pupskissen
	await _hin(20.5, 60.0)
	var oben: float = _p.global_position.y
	for i in 70:
		await physics_frame
		oben = minf(oben, _p.global_position.y)
	_pruefe(15 * 48.0 - oben > 270.0 and 15 * 48.0 - oben < 340.0, "Pupskissen schleudert %.1f Blöcke hoch" % ((15 * 48.0 - oben) / 48.0))

	# Bohne: drei Raketen-Pupse, der vierte geht nicht
	await _hin(40.0)
	_p.collect_item("bohne")
	await _tippe(KEY_SPACE, 0.12)
	var schuebe := 0
	for i in 4:
		await _warte(0.25)
		_taste(KEY_SPACE, true)
		await _warte(0.07)
		if _p.velocity.y < -480.0:
			schuebe += 1
		_taste(KEY_SPACE, false)
	_pruefe(schuebe == 3, "Pupsbohne: %d Raketen-Pupse in der Luft" % schuebe)
	_p.pups_zeit = 0.0
	await _warte(1.5)

	# Wackelbrett fällt und kommt wieder
	await _hin(33.5)
	await _warte(0.4)
	_pruefe(_p.is_on_floor(), "Wackelbrett trägt zuerst")
	var verloren: int = _g.lives
	await _warte(1.0)
	_pruefe(not _p.is_on_floor() or not _p.is_normal(), "Wackelbrett fällt")
	await _hin(28.0)
	_p.state = 0
	await _warte(3.0)
	await _hin(33.5)
	await _warte(0.3)
	_pruefe(_p.is_on_floor() and _p.global_position.y < 15 * 48.0 + 4.0, "Wackelbrett ist wieder da (Leben vorher %d, jetzt %d)" % [verloren, _g.lives])

	# Karussell nimmt die Figur mit
	await _hin(50.0)
	var brett: Node = null
	for k in _m.world.get_children():
		if k.get("kreis") != null and k.kreis >= 0.0 and (brett == null or k.global_position.y > brett.global_position.y):
			brett = k
	_p.global_position = brett.global_position + Vector2(0, -3)
	_p.velocity = Vector2.ZERO
	await _warte(0.2)
	var vorher: Vector2 = _p.global_position
	await _warte(1.2)
	_pruefe(_p.is_on_floor() and _p.global_position.distance_to(vorher) > 60.0 and absf(_p.global_position.x - brett.global_position.x) < 60.0, "Karussell nimmt die Figur mit")

	# Riese: drei Treffer, dann zwei kleine
	await _hin(76.0)
	var riese: Node = get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.riese)[0]
	var treffer := 0
	for versuch in 6:
		if not is_instance_valid(riese) or riese._defeated:
			break
		_p.state = 0
		_p.global_position = riese.global_position + Vector2(0, -130)
		_p.velocity = Vector2(0, 100)
		await _warte(0.35)
		if not is_instance_valid(riese) or riese._schreck > 0.0 or riese._defeated:
			treffer += 1
		await _warte(0.7)
	await _warte(0.3)
	var kleine := get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return not e.riese and not e.is_defeated())
	_pruefe(treffer == 3, "Riese hält %d Sprünge aus" % treffer)
	_pruefe(kleine.size() == 2, "Riese zerfällt in %d kleine Gegner" % kleine.size())

	# Hüpf-Kette
	if kleine.size() == 2:
		_p.state = 0
		muenzen = _g.coins
		for e in kleine:
			e._schreck = 0.0
			_p.global_position = e.global_position + Vector2(0, -62)
			_p.velocity = Vector2(0, 200)
			await _warte(0.18)
		_pruefe(_p.kette == 2 and _g.coins - muenzen == 3, "Hüpf-Kette: %d hintereinander, %d Münzen" % [_p.kette, _g.coins - muenzen])

	DirAccess.remove_absolute(pfad)
	print("fertig, Fehler: ", _fehler)
	quit(1 if _fehler > 0 else 0)
