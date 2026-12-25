extends RefCounted
## Bilderbögen der Gegner: Größe, Bewegungen und Tempo. Wird vom Studio (tools/studio/gegner_studio.gd)
## beim Rechnen und von scripts/enemy.gd beim Abspielen benutzt.
##   "zelle"  Bildgröße in Pixeln (4 Pixel je Spielpixel)
##   "mitte"  Bildmitte über dem Ursprung in Studio-Einheiten (Füße bzw. Mittelpunkt bei Fliegern)
##   "sp"     Spalten auf dem Bogen
##   "anim"   Name -> [Anzahl, Bilder je Sekunde], in dieser Reihenfolge auf dem Bogen
##            "blinzeln" ersetzt ab und zu die ersten Bilder von "lauf"
##            "drehen" sind die Ansichten beim Umdrehen von rechts nach links (scripts/drehung.gd)
##   "glut"   es gibt einen zweiten Bogen <art>_glut.png: diese Stellen leuchten (HDR)
##   "durch"  so durchsichtig sind Glas und Flügel (steckt schon in der Deckkraft des Bogens)

const PIXEL := 4.0        # Bildpixel je Spielpixel
const EINHEIT := 30.0     # Spielpixel je Studio-Einheit

const ARTEN := {
	"walker": {"zelle": Vector2i(256, 224), "mitte": 0.72, "sp": 6,
		"anim": {"lauf": [12, 26.0], "blinzeln": [3, 26.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"spiky": {"zelle": Vector2i(256, 224), "mitte": 0.72, "sp": 6, "glut": true,
		"anim": {"lauf": [12, 24.0], "blinzeln": [3, 24.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"flyer": {"zelle": Vector2i(288, 240), "mitte": 0.04, "sp": 6,
		"anim": {"lauf": [12, 28.0], "blinzeln": [3, 28.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"bee": {"zelle": Vector2i(224, 208), "mitte": 0.12, "sp": 6, "durch": 0.38,
		"anim": {"lauf": [12, 30.0], "blinzeln": [3, 30.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"dragonling": {"zelle": Vector2i(320, 272), "mitte": 0.06, "sp": 6, "glut": true,
		"anim": {"lauf": [12, 26.0], "blinzeln": [3, 26.0], "spucken": [8, 12.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"cloud": {"zelle": Vector2i(272, 272), "mitte": -0.22, "sp": 6, "glut": true,
		"anim": {"lauf": [12, 8.0], "blinzeln": [1, 8.0], "laden": [8, 12.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"fish": {"zelle": Vector2i(272, 224), "mitte": 0.04, "sp": 6,
		"anim": {"lauf": [12, 18.0], "blinzeln": [3, 18.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"jelly": {"zelle": Vector2i(224, 256), "mitte": -0.22, "sp": 6, "durch": 0.22,
		"anim": {"lauf": [14, 11.0], "blinzeln": [1, 11.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0]}},
	"urchin": {"zelle": Vector2i(240, 240), "mitte": 0.0, "sp": 6, "glut": true,
		"anim": {"lauf": [12, 8.0], "blinzeln": [1, 8.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0]}},
	"hopper": {"zelle": Vector2i(272, 240), "mitte": 0.72, "sp": 6,
		"anim": {"lauf": [12, 10.0], "blinzeln": [1, 10.0], "ausholen": [4, 16.0], "sprung": [4, 8.0], "landen": [2, 14.0],
			"gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"salamander": {"zelle": Vector2i(352, 256), "mitte": 0.78, "sp": 6, "glut": true,
		"anim": {"lauf": [12, 22.0], "blinzeln": [3, 22.0], "spucken": [10, 13.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"snowman": {"zelle": Vector2i(288, 272), "mitte": 0.98, "sp": 6,
		"anim": {"lauf": [12, 14.0], "blinzeln": [3, 14.0], "werfen": [10, 16.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"penguin": {"zelle": Vector2i(224, 224), "mitte": 0.78, "sp": 6,
		"anim": {"lauf": [12, 22.0], "blinzeln": [3, 22.0], "sprung": [6, 18.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"cannon": {"zelle": Vector2i(320, 256), "mitte": 0.82, "sp": 6, "glut": true,
		"anim": {"lauf": [10, 7.0], "blinzeln": [1, 7.0], "laden": [8, 14.0], "schuss": [8, 16.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"feuerspeier": {"zelle": Vector2i(320, 256), "mitte": 0.82, "sp": 6, "glut": true,
		"anim": {"lauf": [10, 7.0], "blinzeln": [1, 7.0], "laden": [8, 14.0], "schuss": [8, 16.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
	"cannonball": {"zelle": Vector2i(176, 160), "mitte": 0.06, "sp": 6, "glut": true,
		"anim": {"lauf": [12, 20.0], "blinzeln": [3, 20.0], "gefangen": [8, 9.0], "besiegt": [1, 1.0], "drehen": [6, 1.0]}},
}


static func bilder(art: String) -> int:
	var n := 0
	for a in ARTEN[art].anim.values():
		n += a[0]
	return n


static func start(art: String, anim: String) -> int:
	var n := 0
	for a in ARTEN[art].anim:
		if a == anim:
			return n
		n += ARTEN[art].anim[a][0]
	return 0
