extends Node2D
## Vordergrund: unscharfe Pflanzen und Dinge ganz unten VOR dem Spielfeld, wie ganz nah an der Kamera.
## Sie ziehen schneller vorbei als die Welt, das gibt Tiefe. Liest Game.bg_theme, bg_view, bg_mood.
## Sie ragen nur über die Erde am unteren Rand und weichen zurück, wenn dort jemand läuft.
## Bilder: tools/studio/vordergrund.gd

const Themes := preload("res://scripts/themes.gd")
const BOGEN := preload("res://art/vordergrund.png")

const SPEED := 1.35      # schneller als die Kamera = näher dran
const ABSTAND := 330.0
const GROESSE := 170.0   # Kantenlänge eines Bildes in Spielpixeln
const HOCH := 74.0       # so weit ragen die Dinge höchstens ins Bild
const SPALTEN := 6
const BILDER := ["gras", "busch_wiese_rot", "busch_wiese_gelb", "blume_rosa", "blume_gelb", "blume_weiss",
	"schnee", "busch_schnee", "koralle_rosa", "koralle_orange", "seetang", "muschel",
	"busch_wolken", "stein", "kristalle_tuerkis", "kristalle_pink", "leuchtpilz_tuerkis", "leuchtpilz_rosa",
	"lolli_rosa", "lolli_tuerkis", "lolli_gelb", "bonbon_rosa", "bonbon_gruen", "licht"]

## Was in welcher Welt wächst: immer zwei Dinge, das zweite steht etwas versetzt davor
const WELTEN := {
	"wiese": [["gras", "gras"], ["busch_wiese_rot", "gras"], ["gras", "blume_rosa"], ["busch_wiese_gelb", "gras"], ["blume_gelb", "gras"], ["gras", "blume_weiss"]],
	"schnee": [["schnee", "schnee"], ["busch_schnee", "schnee"], ["schnee", "schnee"]],
	"wasser": [["seetang", "koralle_rosa"], ["koralle_orange", "seetang"], ["seetang", "seetang"], ["seetang", "muschel"]],
	"wolken": [["busch_wolken", "busch_wolken"], ["busch_wolken", "schnee"]],
	"vulkan": [["stein", "stein"], ["stein", "stein"]],
	"drache": [["stein", "kristalle_tuerkis"], ["leuchtpilz_rosa", "stein"], ["kristalle_pink", "stein"], ["stein", "leuchtpilz_tuerkis"]],
	"finale": [["busch_wolken", "lolli_rosa"], ["lolli_tuerkis", "bonbon_gruen"], ["busch_wolken", "bonbon_rosa"], ["lolli_gelb", "busch_wolken"]],
}
const WIEGT := ["gras", "blume", "seetang", "koralle", "lolli"]   # bewegt sich im Wind
const LEUCHTET := ["kristalle", "leuchtpilz"]                     # bleibt auch im Dunkeln hell

var _t := 0.0
var _platz := {}          # Nummer des Dings -> 0 ... 1, wie weit es zurückweicht
var _licht: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_licht = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_licht.material = m
	_licht.draw.connect(_male_licht)
	add_child(_licht)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	_licht.queue_redraw()


## So viel höher als am tiefsten Punkt steht die Kamera (dann sinkt der Vordergrund aus dem Bild)
func _tiefe(vp: Vector2) -> float:
	if Game.main == null:
		return 0.0
	return maxf(0.0, Game.main.rows * 48.0 - (Game.bg_view.y + vp.y * 0.5)) * SPEED


func _draw() -> void:
	var vp := get_viewport_rect().size
	var tief := _tiefe(vp)
	if tief > HOCH + 20.0:
		return
	var theme: String = Game.bg_theme
	var pal: Dictionary = Themes.get_palette(theme)
	var mood: float = Game.bg_mood
	var arten: Array = WELTEN.get(theme, WELTEN.wiese)
	# nah an der Kamera = im Schatten: Farbe der nahen Hügel, je düsterer desto dunkler
	var schatten: Color = (pal.hill_near as Color).lerp(Color(0.12, 0.07, 0.24), 0.35 + mood * 0.3)
	var ton := Color(0.86, 0.88, 0.94).lerp(schatten, 0.30 + mood * 0.30)
	var off := Game.bg_view.x * SPEED
	var x := -fposmod(off, ABSTAND) - ABSTAND
	var i := floori((off + x) / ABSTAND + 0.5)
	while x < vp.x + ABSTAND:
		var h := absi(i * 2654435 + 977) % 997
		var px := x + 60.0 + float(h % 170)
		var paar: Array = arten[h % arten.size()]
		var weg := _ausweichen(i, px + 30.0, vp)
		var y := vp.y + tief + weg * 26.0
		var a := 0.94 - 0.55 * weg
		_ding(paar[0], Vector2(px, y), 0.95 + (h % 23) * 0.012, h % 2 == 0, ton, a, i)
		_ding(paar[1], Vector2(px + 74.0 + h % 31, y + 14.0), 0.80 + (h % 17) * 0.012, h % 3 == 0, ton, a, i + 40)
		x += ABSTAND
		i += 1


## Läuft jemand hinter einem Ding vorbei, duckt es sich und wird durchsichtig
func _ausweichen(i: int, px: float, vp: Vector2) -> float:
	var ziel := 0.0
	if Game.main:
		var ecke: Vector2 = Game.main.camera.get_screen_center_position() - vp * 0.5
		for p in Game.main.players:
			var s: Vector2 = p.global_position - ecke
			if s.y > vp.y - HOCH - 40.0 and absf(s.x - px) < 150.0:
				ziel = 1.0
	var w: float = lerpf(_platz.get(i, 0.0), ziel, 0.12)
	_platz[i] = w
	return w


func _ding(name_: String, p: Vector2, gr: float, gespiegelt: bool, ton: Color, a: float, i: int) -> void:
	var n := BILDER.find(name_)
	var art := name_.get_slice("_", 0)
	var farbe := ton
	if art in LEUCHTET:
		farbe = ton.lerp(Color(1.15, 1.15, 1.15), 0.6 + 0.15 * sin(_t * 1.6 + i))
	var wind := (sin(_t * 1.3 + i * 1.7) * 0.07 + sin(_t * 2.1 + i) * 0.025) if art in WIEGT else 0.0
	var k := GROESSE * gr
	# Ursprung unten in der Mitte, oben schwankt es mit
	draw_set_transform_matrix(Transform2D(Vector2(-1.0 if gespiegelt else 1.0, 0.0), Vector2(-wind, 1.0), p))
	draw_texture_rect_region(BOGEN, Rect2(-k * 0.5, -HOCH * gr, k, k), Rect2(Vector2(n % SPALTEN, n / SPALTEN) * 192.0, Vector2(192, 192)), Color(farbe, a))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Ein paar große, weiche Lichtpunkte ganz vorne
func _male_licht() -> void:
	var vp := get_viewport_rect().size
	var tief := _tiefe(vp)
	var off := Game.bg_view.x * SPEED
	var wasser: bool = Themes.get_palette(Game.bg_theme).get("underwater", false)
	var farbe := Color(1.0, 0.86, 0.55)
	match Game.bg_theme:
		"wasser": farbe = Color(0.55, 0.95, 1.0)
		"schnee", "wolken": farbe = Color(0.85, 0.9, 1.0)
		"vulkan": farbe = Color(1.0, 0.5, 0.2)
		"drache": farbe = Color(0.8, 0.5, 1.0)
		"finale": farbe = Color(1.0, 0.6, 0.85)
	var n := BILDER.find("licht")
	for k in 5:
		var x := fposmod(k * 337.0 - off * 1.1 + sin(_t * 0.5 + k) * 20.0, vp.x + 120.0) - 60.0
		var y := vp.y + tief - 22.0 - float((k * 37) % 60) + sin(_t * 0.8 + k * 1.3) * 8.0
		if wasser:
			y = vp.y + 40.0 - fposmod(_t * (14.0 + k * 3.0) + k * 71.0, 260.0)
		var gr := 60.0 + (k * 23) % 50
		var a := 0.20 + 0.10 * sin(_t * 0.9 + k * 2.1)
		_licht.draw_texture_rect_region(BOGEN, Rect2(x - gr * 0.5, y - gr * 0.5, gr, gr), Rect2(Vector2(n % SPALTEN, n / SPALTEN) * 192.0, Vector2(192, 192)), Color(farbe, a))
