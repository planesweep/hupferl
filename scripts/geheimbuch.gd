extends Control
## Das Geheimbuch auf der Weltkarte: sieben Fundstücke, eins je Geheimraum. Was noch fehlt, ist nur ein Schatten mit einem Tipp.

const Fx := preload("res://scripts/fx.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")

## Fundstück je Welt: Bild aus FigurAnim.ZUBEHOER, Name des Raums, Tipp in zwei Zeilen
const RAEUME := {
	"wiese": {"bild": "excalibuerste", "titel": "Die Höhle des alten Hasen", "tipp": ["Ein alter Hase wartet", "auf wirklich gute Pupser."]},
	"schnee": {"bild": "eis", "titel": "Freibad Nordpol", "tipp": ["Im tiefsten Schnee riecht", "es nach Sonnencreme."]},
	"wasser": {"bild": "ananas", "titel": "Die falsche Ananas", "tipp": ["Diese Ananas hat", "eine Klingel."]},
	"wolken": {"bild": "haus", "titel": "Luftschloss Grumpel", "tipp": ["Ein Opa hat viel zu", "viele Luftballons."]},
	"vulkan": {"bild": "hut", "titel": "Der Tempel vom Schatz", "tipp": ["Nimm den Ring.", "Und dann: LAUF!"]},
	"drache": {"bild": "automat", "titel": "Der Drachen-Automat", "tipp": ["Eine Münze einwerfen,", "und alles wird eckig."]},
	"finale": {"bild": "kuchen", "titel": "Papas Werkstatt", "tipp": ["Ist der Kuchen", "wirklich eine Lüge?"]},
}
const KARTE := Vector2(278, 232)

static var _bilder := {}     # festhalten, sonst sind sie beim Zeichnen schon wieder weg

var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


func zeige() -> void:
	_t = 0.0
	visible = true
	Sfx.play("item", 0.8)


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


## Jede Taste schlägt das Buch wieder zu
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.is_echo() and _t > 0.3:
		visible = false
		Sfx.play("bump", 1.4, -6.0)


## Fundstück passend in ein Quadrat gezeichnet (auch für die Schilder auf der Karte)
static func fundstueck(ci: CanvasItem, theme: String, r: Rect2, farbe: Color = Color.WHITE) -> void:
	var d: Dictionary = FigurAnim.ZUBEHOER[RAEUME[theme].bild]
	if not _bilder.has(theme):
		_bilder[theme] = FigurAnim.bogen("zubehoer_" + RAEUME[theme].bild)
	var tex: Texture2D = _bilder[theme]
	var z := Vector2(tex.get_width() / float(d.spalten), tex.get_height() / float(ceili(d.bilder / float(d.spalten))))
	var g := z * minf(r.size.x / z.x, r.size.y / z.y)
	ci.draw_texture_rect_region(tex, Rect2(r.get_center() - g * 0.5, g), Rect2(Vector2.ZERO, z), farbe)


func _draw() -> void:
	var font: Font = Game.font
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.10, 0.07, 0.24, 0.94))
	var alle: bool = Game.alle_geheimnisse()
	Fx.text(self, font, Vector2(0, 74), "Geheimbuch", 54, Color("ffd23b"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 10)
	Fx.text(self, font, Vector2(0, 112), "%d von %d gefunden" % [Game.geheimnisse.size(), Game.WORLDS.size()] if not alle else "Alle gefunden! Dafür gibt es goldene Kronen.",
			24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 6)
	for w in Game.WORLDS.size():
		var oben := w < 4
		var in_reihe := 4 if oben else 3
		var spalte := w if oben else w - 4
		var x := vp.x * 0.5 + (spalte - in_reihe * 0.5) * (KARTE.x + 18.0) + 9.0
		_karte(font, w, Vector2(x, 134.0 if oben else 134.0 + KARTE.y + 18.0))
	Fx.text(self, font, Vector2(0, 656), "In jeder Welt steht etwas im Weg herum, das ein bisschen zu groß ist und blinzelt.", 24, Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER, vp.x, 6)
	Fx.text(self, font, Vector2(0, 690), "Davor stehen bleiben, warten, hüpfen!", 24, Color("ffd23b"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 6)


func _karte(font: Font, w: int, ecke: Vector2) -> void:
	var theme: String = Game.WORLDS[w].theme
	var da: bool = Game.geheimnisse.has(theme)
	var auf := clampf(_t * 6.0 - w * 0.35, 0.0, 1.0)
	var r := Rect2(-KARTE * 0.5, KARTE)
	draw_set_transform(ecke + KARTE * 0.5, (1.0 - auf) * 0.25, Vector2(auf, auf))
	var farbe: Color = Game.WORLDS[w].color
	var sb := StyleBoxFlat.new()
	sb.bg_color = farbe.lerp(Color("2b2160"), 0.35) if da else Color("2b2160")
	sb.border_color = Color("ffd23b") if da else farbe.lerp(Color("2b2160"), 0.35)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(24)
	sb.corner_detail = 12
	draw_style_box(sb, r)
	# heller Fleck dahinter, damit man auch den Schatten erkennt
	draw_texture_rect(Fx.weich(), Rect2(-105, -112, 210, 160), false, Color(farbe.lerp(Color.WHITE, 0.45), 0.85 if da else 0.45))
	var wippt := sin(_t * 2.2 + w) * 3.0 if da else 0.0
	fundstueck(self, theme, Rect2(-66, -104 + wippt, 132, 132), Color.WHITE if da else Color(0.09, 0.06, 0.20))
	if da:
		Fx.text(self, font, Vector2(r.position.x, 62), RAEUME[theme].titel, 19, Color("fff2b0"), HORIZONTAL_ALIGNMENT_CENTER, KARTE.x, 5)
		Fx.text(self, font, Vector2(r.position.x, 90), Game.WORLDS[w].name, 18, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, KARTE.x, 4)
	else:
		Fx.text(self, font, Vector2(-30, -14), "?", 58, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60, 10)
		Fx.text(self, font, Vector2(r.position.x, 48), Game.WORLDS[w].name, 18, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER, KARTE.x, 4)
		for i in 2:
			Fx.text(self, font, Vector2(r.position.x, 74 + i * 24), RAEUME[theme].tipp[i], 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, KARTE.x, 4)
	draw_set_transform_matrix(Transform2D.IDENTITY)
