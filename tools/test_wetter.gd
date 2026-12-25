extends SceneTree
## Prüft scripts/wetter.gd: jede Welt hat Wetter, wenige Zeichenaufrufe, Umlauf ohne Sprung, Stimmung und Wunder-Zeit.
##   godot --headless --path . --script res://tools/test_wetter.gd
var ok := true


func p(b: bool, t: String) -> void:
	print("ok   " if b else "FEHLER ", t)
	ok = ok and b


func _initialize() -> void:
	_los.call_deferred()


func _los() -> void:
	var g: Node = root.get_node("Game")
	var wetter_skript: GDScript = load("res://scripts/wetter.gd")
	g.bg_mood = 0.0
	g.bg_wonder = false
	var w: Node2D = wetter_skript.new()
	root.add_child(w)
	await process_frame
	for welt in g.WORLDS:
		g.bg_theme = welt.theme
		for i in 200:
			w._process(0.05)
		var teile := 0
		for s in w._schichten:
			teile += s.mm.instance_count
		p(w._thema == welt.theme and w._blende > 0.99, "%s: gewechselt und eingeblendet" % welt.theme)
		p(w._schichten.size() >= 2 and w._schichten.size() <= 5, "%s: %d Zeichenaufrufe" % [welt.theme, w._schichten.size()])
		p(teile > 20 and teile <= 260, "%s: %d Teilchen" % [welt.theme, teile])
	# Umlauf: Phasen bleiben in 0..1, und kurz vor und nach dem Umbruch steht jedes Teilchen an derselben Stelle
	var gut := true
	for i in 4000:
		w._process(0.5)
		for s in w._schichten:
			gut = gut and s.phase.x >= 0.0 and s.phase.x < 1.0 and s.phase.y >= 0.0 and s.phase.y < 1.0
	p(gut, "Phasen bleiben über lange Zeit zwischen 0 und 1")
	var weit := 0.0
	for k in [2.0, 3.0, 4.0]:
		for i in 50:
			var a: float = wetter_skript.umlauf(i / 50.0, k, 0.999999, 0.0, 1400.0)
			var b: float = wetter_skript.umlauf(i / 50.0, k, 0.0, 0.0, 1400.0)
			var d := absf(a - b)
			weit = maxf(weit, minf(d, 1400.0 - d))
	p(weit < 0.1, "kein Sprung, wenn die Phase umläuft (%.4f Pixel)" % weit)
	# Kamera: 100 Pixel Fahrt verschieben die Schicht um 100 * faktor, auch weit im Level
	var s0: Dictionary = w._schichten[0]
	g.bg_view = Vector2(9000, 300)
	w._process(0.0)
	var vorher: Vector2 = s0.versatz
	g.bg_view = Vector2(9100, 300)
	w._process(0.0)
	var weg := fposmod(vorher.x - s0.versatz.x, s0.feld.x)
	p(absf(weg - 100.0 * s0.faktor) < 0.01, "Parallaxe stimmt (%.2f)" % weg)
	# Stimmung: mehr Teilchen, aber nicht auf einen Schlag
	g.bg_theme = "schnee"
	for i in 100:
		w._process(0.05)
	var hell: float = w._menge
	g.bg_mood = 1.0
	w._process(0.016)
	p(w._menge - hell < 0.05, "Menge springt nicht")
	for i in 200:
		w._process(0.05)
	p(w._menge > hell + 0.3 and w._menge <= 1.0, "düster: mehr Teilchen (%.2f -> %.2f)" % [hell, w._menge])
	g.bg_wonder = true
	w._process(0.016)
	p(w._bunt > 0.0 and w._bunt < 0.2, "Wunder-Zeit blendet weich ein")
	for i in 100:
		w._process(0.05)
	p(w._bunt == 1.0, "Wunder-Zeit ganz bunt")
	print("alles in Ordnung" if ok else "FEHLER gefunden")
	quit(0 if ok else 1)
