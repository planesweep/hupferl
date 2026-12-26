extends Area2D
## Geburtstagskerze ("|" im Level, Finale): Wer daneben pupst, pustet sie aus. Dafür gibt es eine Münze.
## Sind alle Kerzen im Level aus, gibt es ein Ständchen und ein Extraleben.

const Effekte := preload("res://scripts/effekte.gd")
const Fx := preload("res://scripts/fx.gd")
const BILD := preload("res://art/figuren/zubehoer_kerze.png")
const FARBEN := [Color(1.0, 0.45, 0.66), Color(0.40, 0.75, 1.0), Color(1.0, 0.80, 0.30), Color(0.55, 0.88, 0.45)]
const HOCH := 104.0

var aus := false
var _t := randf() * 5.0
var _farbe := Color.WHITE


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	add_to_group("kerzen")
	add_to_group("licht")
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_farbe = FARBEN[int(global_position.x / 48.0) % FARBEN.size()]


func licht_radius() -> float:
	return 0.0 if aus else 90.0


func _process(delta: float) -> void:
	_t += delta
	if Game.main.is_near_view(global_position, 80.0):
		queue_redraw()


## Ein Pups ganz in der Nähe (scripts/pups.gd)
func riecht() -> void:
	if aus:
		return
	aus = true
	queue_redraw()
	Sfx.play("coin", 0.8)
	Game.add_coin()
	var docht := global_position + Vector2(0, -HOCH * 0.78)
	Effekte.funkeln(get_parent(), docht, Color(1.6, 1.3, 0.5), 8, 130.0, 24.0, 0.5)
	Effekte.teilchen(get_parent(), docht, Color(0.9, 0.9, 0.95, 0.7), {"n": 9, "tempo": 60.0, "groesse": 20.0, "zeit": 1.1, "schwere": -90.0, "richtung": Vector2.UP, "faecher": 30.0, "ende": 1.6})
	var offen := get_tree().get_nodes_in_group("kerzen").filter(func(k: Node) -> bool: return not k.aus).size()
	if offen == 0:
		Game.lives += 1
		Sfx.play("life")
		Game.main.hud.toast("Alle Kerzen ausgepupst! Du darfst dir was wünschen!", Color("ffd23b"))
		_staendchen()
	elif offen <= 3:
		Fx.zahl(get_parent(), docht + Vector2(0, -30), "noch %d" % offen, Color("ffffff"), 26)


## Zum Geburtstag viel Glück, auf Pupsisch
func _staendchen() -> void:
	var zeit := 0.4
	for n in [[0, 0.3], [0, 0.2], [2, 0.5], [0, 0.5], [5, 0.5], [4, 0.9]]:
		get_tree().create_timer(zeit).timeout.connect(func() -> void: Sfx.play("pups2", 1.1 * pow(2.0, n[0] / 12.0), -3.0))
		zeit += n[1]


func _draw() -> void:
	var zelle := Vector2(BILD.get_size().x / 5.0, BILD.get_size().y)
	var bild := 4 if aus else int(_t * 9.0) % 4
	var b := HOCH * zelle.x / zelle.y * 1.15
	if not aus:
		var puls := 0.9 + 0.1 * sin(_t * 11.0)
		draw_circle(Vector2(0, -HOCH * 0.86), 30.0 * puls, Color(1.0, 0.75, 0.3, 0.13), true, -1.0, true)
		draw_circle(Vector2(0, -HOCH * 0.86), 17.0 * puls, Color(1.0, 0.85, 0.45, 0.20), true, -1.0, true)
	draw_texture_rect_region(BILD, Rect2(-b * 0.5, -HOCH * 1.10, b, HOCH * 1.15), Rect2(Vector2(bild * zelle.x, 0), zelle), _farbe.lerp(Color.WHITE, 0.35))
