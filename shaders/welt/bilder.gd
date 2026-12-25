extends RefCounted
## Bilder der Spielwelt aus art/welt/ (vom Erzeuger in shaders/welt/werkzeug/ gerechnet).
## Lädt sie bei Bedarf einmal und zeichnet sie passend zu Fuß- oder Mittelpunkt. Bereich welt.

const Stuecke := preload("res://art/welt/stuecke.gd")

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load("res://art/welt/%s.png" % name)
	return _cache[name]


## Rechteck in Spielkoordinaten (y nach unten), wenn der Ursprung des Bildes bei pos liegt
static func rechteck(name: String, pos: Vector2) -> Rect2:
	var b: Rect2 = Stuecke.BEREICH[name]
	return Rect2(pos.x + b.position.x, pos.y - b.position.y - b.size.y, b.size.x, b.size.y)


## Zeichnet das Bild so, dass sein Ursprung (Fuß bei Pflanzen, Mitte bei Gegenständen) bei pos liegt
static func zeichne(ci: CanvasItem, name: String, pos: Vector2, spiegeln: bool = false, farbe: Color = Color.WHITE) -> void:
	var r := rechteck(name, pos)
	if spiegeln:
		# negative Breite spiegelt das Bild an pos.x
		r = Rect2(2.0 * pos.x - r.position.x, r.position.y, -r.size.x, r.size.y)
	ci.draw_texture_rect(tex(name), r, false, farbe)
