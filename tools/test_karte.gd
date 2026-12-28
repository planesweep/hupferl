extends SceneTree
## Prüft die Weltkarte: Mit Steuerkreuz oder Stick muss jedes Level vom vorigen und vom nächsten aus erreichbar sein, mit und ohne Klangland.
##   godot --headless --path . --script res://tools/test_karte.gd

const Weg := preload("res://scripts/karte_weg.gd")
const RICHTUNGEN := {"links": JOY_BUTTON_DPAD_LEFT, "rechts": JOY_BUTTON_DPAD_RIGHT, "hoch": JOY_BUTTON_DPAD_UP, "runter": JOY_BUTTON_DPAD_DOWN}

var _fehler := 0


func _initialize() -> void:
	_los.call_deferred()


func _pruefe(gut: bool, text: String) -> void:
	if not gut:
		_fehler += 1
		print("FEHLER: ", text)


func _los() -> void:
	var game: Node = root.get_node("Game")
	var n: int = game.normale
	var insel: int = game.klangland()
	_pruefe(Weg.PUNKTE.size() == n, "%d Punkte auf der Karte, aber %d Levels" % [Weg.PUNKTE.size(), n])
	_pruefe(Weg.SCHILDER.size() == game.WORLDS.size(), "nicht jede Welt hat ein Schild")
	game.unlocked = n
	game.goto_map()
	for i in 10:
		await process_frame
	var karte: Node = current_scene
	karte.menu.visible = false
	for lauf in 2 * n:
		var i := lauf % n
		game.klangland_frei = lauf >= n
		var ziele := []
		for name_ in RICHTUNGEN:
			karte.sel = i
			var e := InputEventJoypadButton.new()
			e.button_index = RICHTUNGEN[name_]
			e.pressed = true
			karte._input(e)
			ziele.append(karte.sel)
		_pruefe(game.klangland_frei or not insel in ziele, "von %d kommt man ins Klangland, obwohl es noch zu ist" % i)
		if i > 0:
			_pruefe(i - 1 in ziele, "von %d kommt man nicht zurück nach %d (erreichbar: %s)" % [i, i - 1, ziele])
		if i < n - 1:
			_pruefe(i + 1 in ziele, "von %d kommt man nicht weiter nach %d (erreichbar: %s)" % [i, i + 1, ziele])
	for name_ in RICHTUNGEN:
		karte.sel = insel
		var e := InputEventJoypadButton.new()
		e.button_index = RICHTUNGEN[name_]
		e.pressed = true
		karte._input(e)
		_pruefe(karte.sel < n, "vom Klangland aus geht es mit \"%s\" nicht zurück" % name_)
	game.klangland_frei = false
	# Gesperrte Levels bleiben gesperrt
	game.unlocked = 5
	for i in 5:
		for name_ in RICHTUNGEN:
			karte.sel = i
			var e := InputEventJoypadButton.new()
			e.button_index = RICHTUNGEN[name_]
			e.pressed = true
			karte._input(e)
			_pruefe(karte.sel < 5, "gesperrtes Level %d erreicht" % karte.sel)
	print("ok: Weltkarte mit %d Levels" % n if _fehler == 0 else "%d Fehler" % _fehler)
	quit(1 if _fehler else 0)
