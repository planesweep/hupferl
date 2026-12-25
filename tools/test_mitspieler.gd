extends SceneTree
## Prüft mit künstlichen Eingaben: zwei Controller und zwei Leute an der Tastatur steigen ein, und jeder steuert nur seine Figur.
## Zeigt außerdem, welche Controller angesteckt sind.
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_mitspieler.gd

var _fehler := 0
var _game: Node


func _initialize() -> void:
	_los.call_deferred()


func _pruefe(gut: bool, text: String) -> void:
	print("ok   " if gut else "FEHLER  ", text)
	if not gut:
		_fehler += 1


func _joy(geraet: int, knopf: int, an: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = geraet
	e.button_index = knopf
	e.pressed = an
	e.pressure = 1.0 if an else 0.0
	Input.parse_input_event(e)


func _taste(k: int, an: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = an
	Input.parse_input_event(e)


func _warte(bilder: int) -> void:
	for i in bilder:
		await physics_frame


func _los() -> void:
	for j in Input.get_connected_joypads():
		print("angesteckt: ", Input.get_joy_name(j), " (Belegung bekannt: ", Input.is_joy_known(j), ")")
	_game = root.get_node("Game")
	_game.start_level(0)
	await _warte(30)
	# Einsteigen, einer nach dem anderen
	var namen := ["Controller 1 (A)", "Controller 2 (A)", "Tastatur (Leertaste)", "Tastatur (W)"]
	for i in 4:
		_druecke(i, true)
		await _warte(6)
		_druecke(i, false)
		await _warte(30)
		_pruefe(_game.main.players.size() == i + 1, "%s steigt ein, jetzt %d Figuren" % [namen[i], _game.main.players.size()])
	if _game.main.players.size() < 4:
		quit(1)
		return
	await _warte(90)
	# Laufen: immer nur einer
	for i in 4:
		var vorher: Array = _game.main.players.map(func(p: Node2D) -> float: return p.global_position.x)
		_laufe(i, true)
		await _warte(24)
		_laufe(i, false)
		await _warte(20)
		var weg := []
		for k in 4:
			weg.append(_game.main.players[k].global_position.x - vorher[k])
		var andere: Array = range(4).filter(func(k: int) -> bool: return k != i and absf(weg[k]) > 25.0)
		_pruefe(weg[i] > 40.0 and andere.is_empty(), "%s bewegt nur seine Figur (%d Punkte nach rechts)" % [namen[i], weg[i]])
	# Springen
	for i in 4:
		var p: Node2D = _game.main.players[i]
		var y := p.global_position.y
		_druecke(i, true)
		await _warte(12)
		_pruefe(p.global_position.y < y - 30.0, "%s springt" % namen[i])
		_druecke(i, false)
		await _warte(60)
	print("Mitspieler-Test: ", "alles ok" if _fehler == 0 else "%d Fehler" % _fehler)
	quit(1 if _fehler else 0)


func _druecke(i: int, an: bool) -> void:
	match i:
		0, 1: _joy(i, JOY_BUTTON_A, an)
		2: _taste(KEY_SPACE, an)
		3: _taste(KEY_W, an)


func _laufe(i: int, an: bool) -> void:
	match i:
		0, 1: _joy(i, JOY_BUTTON_DPAD_RIGHT, an)
		2: _taste(KEY_RIGHT, an)
		3: _taste(KEY_D, an)
