extends SceneTree
## Prüft Bilderbögen und Einteilung: godot --headless --path . --script res://tools/studio/gegner_test.gd
## Endet mit Fehlercode 1, wenn etwas nicht zusammenpasst.

const Bogen := preload("res://art/gegner/bogen.gd")
const PFLICHT := ["lauf", "blinzeln", "gefangen", "besiegt"]
const AKTIONEN := {"dragonling": ["spucken"], "cloud": ["laden"], "hopper": ["ausholen", "sprung", "landen"], "salamander": ["spucken"],
		"snowman": ["werfen"], "penguin": ["sprung"], "cannon": ["laden", "schuss"], "feuerspeier": ["laden", "schuss"]}
const ARTEN := ["walker", "spiky", "flyer", "hopper", "fish", "jelly", "urchin", "dragonling", "salamander", "snowman", "penguin",
		"cannon", "feuerspeier", "cannonball", "cloud", "bee"]

var _fehler := 0


func _init() -> void:
	for art in ARTEN:
		_pruefe(Bogen.ARTEN.has(art), art + ": fehlt in bogen.gd")
		var d: Dictionary = Bogen.ARTEN[art]
		for a in PFLICHT + AKTIONEN.get(art, []):
			_pruefe(d.anim.has(a), "%s: Bewegung %s fehlt" % [art, a])
		var t: Texture2D = load("res://art/gegner/%s.png" % art)
		_pruefe(t != null, art + ": Bild fehlt")
		if t:
			var zeilen := ceili(Bogen.bilder(art) / float(d.sp))
			var soll := Vector2i(int(d.zelle[0]) * int(d.sp), int(d.zelle[1]) * zeilen) if d.zelle is Array else Vector2i(d.zelle) * Vector2i(d.sp, zeilen)
			_pruefe(Vector2i(t.get_size()) == soll, "%s: Bild %s statt %s" % [art, t.get_size(), soll])
			_pruefe(t.get_image().has_mipmaps(), art + ": keine Mipmaps")
		if d.get("glut", false):
			_pruefe(ResourceLoader.exists("res://art/gegner/%s_glut.png" % art), art + ": Glut-Bogen fehlt")
	print("[gegner-test] ", "alles in Ordnung" if _fehler == 0 else "%d Fehler" % _fehler)
	quit(1 if _fehler else 0)


func _pruefe(ok: bool, text: String) -> void:
	if not ok:
		_fehler += 1
		printerr("[gegner-test] ", text)
