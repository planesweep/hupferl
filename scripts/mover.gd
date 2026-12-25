extends AnimatableBody2D
## Bewegliche Plattform (3 Blöcke breit, von unten durchspringbar).
## "~" im Level: fährt von ihrer Startstelle 4 Blöcke nach rechts und zurück.
## "I" im Level: fährt von ihrer Startstelle 4 Blöcke nach oben und zurück (Aufzug).
## "q" im Level: Mitte eines Karussells, drei schmalere Bretter fahren im Kreis herum.

const Bilder := preload("res://shaders/welt/bilder.gd")
const W := 144.0
const RANGE := 4 * 48.0
const DWELL := 1.0   # so lange wartet die Plattform an jedem Ende
const MOVE := 2.0    # so lange dauert eine Fahrt

const RADIUS := 126.0   # Karussell
const KREIS_ZEIT := 9.0 # Sekunden für eine Runde

var vertical := false
var kreis := -1.0       # Karussell: Platz auf dem Kreis (0 ... 1), -1 = normales Brett
var breite := W
var start := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	if kreis >= 0.0:
		breite = 108.0
	r.size = Vector2(breite, 16)
	cs.shape = r
	cs.position = Vector2(0, 8)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 12.0
	add_child(cs)
	add_to_group("oneway")
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _physics_process(delta: float) -> void:
	_t += delta
	if kreis >= 0.0:
		position = start + Vector2.from_angle((kreis + _t / KREIS_ZEIT) * TAU) * RADIUS
		queue_redraw()
		return
	var ph := fmod(_t, 2.0 * (DWELL + MOVE))
	var k := 0.0
	if ph < DWELL:
		k = 0.0
	elif ph < DWELL + MOVE:
		k = smoothstep(0.0, 1.0, (ph - DWELL) / MOVE)
	elif ph < 2.0 * DWELL + MOVE:
		k = 1.0
	else:
		k = 1.0 - smoothstep(0.0, 1.0, (ph - 2.0 * DWELL - MOVE) / MOVE)
	# Etwas höher als der Boden, damit man ohne Hängenbleiben auf Wand/Boden laufen kann
	var lift := Vector2(0, -8.0 if vertical else -2.0)
	position = start + lift + (Vector2(0, -RANGE * k) if vertical else Vector2(RANGE * k, 0))


func _draw() -> void:
	# Liftbrett der Welt vom Erzeuger (art/welt/lift_<thema>.png), Oberkante bei y = 0
	var name := "lift_%s" % Game.main.theme_name
	if not Bilder.Stuecke.BEREICH.has(name):
		name = "lift_wiese"
	if kreis >= 0.0:
		# Seil zur Nabe, darüber das Brett
		var nabe := start - position
		draw_line(Vector2(0, 8), nabe, Color(0.30, 0.20, 0.34, 0.9), 7.0, true)
		draw_line(Vector2(-1, 7), nabe + Vector2(-1, -1), Color(0.98, 0.80, 0.42), 3.0, true)
		draw_circle(nabe, 15.0, Color(0.30, 0.20, 0.34), true, -1.0, true)
		draw_circle(nabe + Vector2(-1, -1), 11.5, Color("ffc83a"), true, -1.0, true)
		draw_circle(nabe + Vector2(-4, -4), 4.0, Color("fff0b0"), true, -1.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(breite / W, 1.0))
		Bilder.zeichne(self, name, Vector2.ZERO)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	Bilder.zeichne(self, name, Vector2.ZERO)
	# weiche Filzpfeile zeigen die Fahrtrichtung
	var pfeil := Color(1, 1, 1, 0.85)
	if vertical:
		draw_set_transform(Vector2(0, 31), PI * 0.5)
		Bilder.zeichne(self, "pfeil", Vector2.ZERO, false, pfeil)
	else:
		draw_set_transform(Vector2(W * 0.5 + 10, 8), 0.0)
		Bilder.zeichne(self, "pfeil", Vector2.ZERO, false, pfeil)
		draw_set_transform(Vector2(-W * 0.5 - 10, 8), 0.0)
		Bilder.zeichne(self, "pfeil", Vector2.ZERO, true, pfeil)
	draw_set_transform_matrix(Transform2D.IDENTITY)
