extends SceneTree
## Aufruf mit leerem Spielstand-Ordner (vorher APPDATA umlenken). Gibt es schon einen Spielstand, bricht der Test ab.
##   godot --headless --path . --script res://tools/test_bestenliste.gd
# Bestenliste: Reihenfolge, höchstens fünf, speichern und laden, Eingabe mit simulierten Tasten
var ok := true
func p(b: bool, t: String) -> void:
	print("ok   " if b else "FEHLER ", t); ok = ok and b
func _initialize() -> void:
	_los.call_deferred()
func _taste(l: Control, code: int, zeichen: String = "") -> void:
	var e := InputEventKey.new(); e.keycode = code; e.pressed = true; e.unicode = zeichen.unicode_at(0) if zeichen != "" else 0
	l._input(e)
func _knopf(l: Control, b: int) -> void:
	var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = true
	l._input(e)
func _los() -> void:
	var G: Node = root.get_node("Game")
	if FileAccess.file_exists(G.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen."); quit(1); return
	G.bestenliste = {}; G.lauf = {}
	for x in [300, 100, 500, 200, 400, 50, 600]: G.eintragen(0, "N%d" % x, x)
	p(G.bestenliste.wiese.map(func(e): return e.punkte) == [600, 500, 400, 300, 200], "beste fünf in richtiger Reihenfolge")
	p(G.platz_fuer(0, 150) == -1 and G.platz_fuer(0, 450) == 2 and G.platz_fuer(1, 1) == 0, "Platz stimmt")
	G.lauf_melden(0, 700); G.lauf_melden(1, 300); G.lauf_melden(0, 650)
	p(G.lauf_summe(0) == 1000, "bestes Ergebnis je Level zählt")
	G.save_progress(); G.bestenliste = {}; G.lauf = {}; G.load_progress()
	p(G.bestenliste.wiese.size() == 5 and G.lauf_summe(0) == 1000, "gespeichert und geladen")
	p(G.zahl(1234567) == "1.234.567" and G.zahl(999) == "999", "Zahlen mit Punkten")
	var l: Control = load("res://scripts/bestenliste.gd").new(); root.add_child(l); await process_frame
	l.frage_namen(2, 777); _knopf(l, JOY_BUTTON_A); p(l._eingabe and l._name == "", "Sperre gegen wildes Drücken")
	l._t = 5.0
	for c in "lena": _taste(l, c.to_upper().unicode_at(0), c)
	p(l._name == "Lena", "Tippen mit der Tastatur: " + l._name)
	_knopf(l, JOY_BUTTON_B); p(l._name == "Len", "B löscht")
	await process_frame; await process_frame
	_knopf(l, JOY_BUTTON_DPAD_DOWN); _knopf(l, JOY_BUTTON_A); p(l._name.length() == 4, "Buchstabe mit Controller: " + l._name)
	_knopf(l, JOY_BUTTON_START); p(not l._eingabe and G.bestenliste.wasser[0].punkte == 777, "Start trägt ein: " + G.bestenliste.wasser[0].name)
	var f := [false]; l.fertig.connect(func(): f[0] = true); l._t = 5.0; _knopf(l, JOY_BUTTON_A); p(f[0] and not l.visible, "A schließt die Liste")
	print("ERGEBNIS: ", "alles in Ordnung" if ok else "FEHLER"); quit(0 if ok else 1)
