extends Control
## "Was ist was?": eine Seite mit sechs Kärtchen, die erklärt, wofür die Sachen gut sind und wie man hoch hinauskommt.
## Steht im Menü der Weltkarte und im Pausenmenü. Jede Taste schließt sie wieder.

signal zu

const Fx := preload("res://scripts/fx.gd")
const Bilder := preload("res://shaders/welt/bilder.gd")
const Klangspiel := preload("res://scripts/klangspiel.gd")
const Kiste := preload("res://scripts/kiste.gd")
const Tragekissen := preload("res://scripts/tragekissen.gd")
const WonderStar := preload("res://scripts/wonder_star.gd")
const MUENZE := preload("res://art/figuren/zubehoer_muenze.png")
const STERN := preload("res://art/figuren/zubehoer_stern.png")
const BOHNE := preload("res://art/figuren/zubehoer_bohne.png")

const KARTE := Vector2(396, 262)
const SCHRIFT := 20
## Titel und höchstens drei Zeilen (tools/test_klang.gd misst nach, ob sie auf die Karte passen)
const KARTEN := [
	["Sternmünzen", ["Drei sind in jedem Level versteckt.", "Alle drei zusammen = 1 Leben!", "Die Weltkarte zeigt, welche fehlen."]],
	["Zauberstern", ["12 Sekunden lang springt ihr", "doppelt so hoch. Damit kommt ihr", "an die Münzen ganz oben."]],
	["Feder und Pupsbohne", ["Damit könnt ihr in der Luft", "bis zu dreimal nochmal springen.", "Die Mini-Beere springt auch höher."]],
	["Tragekissen", ["Y: aufheben und wieder hinlegen", "(Tastatur: – oder E).", "Draufspringen, und hui!"]],
	["Schiebekiste", ["Einfach dagegenlaufen.", "Draufsteigen, dann hochspringen.", "Weg ist sie? Kurz weitergehen!"]],
	["Klangsteine", ["Drauftreten macht Musik.", "Zuhören und das Lied nachspielen!", "Drei Lieder öffnen eine geheime Welt."]],
]

var _t := 0.0
var _haelt := false
var _stern: Node2D         # der Zauberstern leuchtet mit seinem eigenen Schattierer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	_stern = Node2D.new()
	var mat := ShaderMaterial.new()
	mat.shader = WonderStar.STERN
	mat.set_shader_parameter("daten", load("res://art/welt/zauberstern.png"))
	_stern.material = mat
	_stern.draw.connect(func() -> void: _stern.draw_rect(Rect2(-52, -52, 104, 104), Color.WHITE))
	add_child(_stern)


## anhalten = mitten im Level: Das Spiel steht so lange still
func zeige(anhalten: bool = true) -> void:
	_t = 0.0
	_haelt = anhalten
	visible = true
	if anhalten:
		get_tree().paused = true
	Sfx.play("item", 0.8)


func schliesse() -> void:
	if not visible:
		return
	visible = false
	if _haelt:
		get_tree().paused = false
	Sfx.play("bump", 1.4, -6.0)
	zu.emit()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.is_echo() and _t > 0.3:
		schliesse()


func _draw() -> void:
	var font: Font = Game.font
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.10, 0.07, 0.24, 0.94))
	Fx.text(self, font, Vector2(0, 78), "Was ist was?", 54, Color("ffd23b"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 10)
	for i in KARTEN.size():
		var ecke := Vector2(vp.x * 0.5 + (i % 3 - 1.5) * (KARTE.x + 16.0) + 8.0, 108.0 + (i / 3) * (KARTE.y + 16.0))
		_karte(font, i, ecke)
	Fx.text(self, font, Vector2(0, vp.y - 26), "Weiter mit A", 22, Color(1, 1, 1, 0.7 + 0.3 * sin(_t * 4.0)), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 6)


func _karte(font: Font, i: int, ecke: Vector2) -> void:
	var auf := clampf(_t * 6.0 - i * 0.3, 0.0, 1.0)
	draw_set_transform(ecke + KARTE * 0.5, (1.0 - auf) * 0.2, Vector2(auf, auf))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a2d7c")
	sb.border_color = Klangspiel.FARBEN[[2, 6, 3, 5, 1, 4][i]]
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(24)
	sb.corner_detail = 12
	draw_style_box(sb, Rect2(-KARTE * 0.5, KARTE))
	draw_texture_rect(Fx.weich(), Rect2(-120, -122, 240, 112), false, Color(1, 1, 1, 0.16))
	var wippt := sin(_t * 2.4 + i) * 3.0
	match i:
		0:
			for k in 3:
				var p := Vector2((k - 1) * 66.0, -66.0 + sin(_t * 2.4 + k) * 4.0)
				draw_texture_rect(MUENZE, Rect2(p - Vector2(32, 32), Vector2(64, 64)), false)
				draw_texture_rect(STERN, Rect2(p - Vector2(18, 18), Vector2(36, 36)), false)
		1:
			_stern.position = ecke + KARTE * 0.5 + Vector2(0, -66)
			_stern.scale = Vector2(auf, auf) * 1.1
		2:
			_bild(Bilder.tex("feder"), Vector2(-56, -66 + wippt), 84.0)
			_bild(BOHNE, Vector2(56, -66 - wippt), 78.0)
		3:
			var g := Vector2(84.0 * Tragekissen.BILD.get_width() / Tragekissen.BILD.get_height(), 84.0)
			draw_texture_rect(Tragekissen.BILD, Rect2(Vector2(-g.x * 0.5, -104 + wippt), g), false, Tragekissen.BLAU)
		4:
			Kiste.male(self, Vector2(0, -36), 1.5)
		5:
			for k in 5:
				var p := Vector2((k - 2) * 52.0, -44.0)
				var an := maxf(0.0, sin(_t * 3.0 - k * 0.7))
				draw_texture_rect(Klangspiel.STEIN, Rect2(p - Vector2(25, 25 - 3.0 * an), Vector2(50, 50)), false, Klangspiel.FARBEN[k].lerp(Color(1.5, 1.5, 1.5), 0.35 * an))
				if an > 0.3:
					Klangspiel.note(self, p + Vector2(-4, -38.0 - 12.0 * an), 7.0, Color(Klangspiel.FARBEN[k], an))
	Fx.text(self, font, Vector2(-KARTE.x * 0.5, 18), KARTEN[i][0], 29, Color("ffd23b"), HORIZONTAL_ALIGNMENT_CENTER, KARTE.x, 6)
	for z in KARTEN[i][1].size():
		Fx.text(self, font, Vector2(-KARTE.x * 0.5, 52 + z * 28), KARTEN[i][1][z], SCHRIFT, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, KARTE.x, 4)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _bild(tex: Texture2D, p: Vector2, groesse: float) -> void:
	draw_texture_rect(tex, Rect2(p - Vector2(groesse, groesse) * 0.5, Vector2(groesse, groesse)), false)
