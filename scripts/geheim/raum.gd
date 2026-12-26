extends Node2D
## Grundlage der sieben Geheimräume (raum_<thema>.gd): Plätze aus der Raumdatei, Requisiten, Sprechblasen, Münzregen.

const FigurAnim := preload("res://scripts/figur_anim.gd")
const Figur := preload("res://scripts/figur.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Pups := preload("res://scripts/pups.gd")
const Fx := preload("res://scripts/fx.gd")
const CoinScript := preload("res://scripts/coin.gd")
const Taster := preload("res://scripts/geheim/taster.gd")
const Tuer := preload("res://scripts/geheim/tuer.gd")
const PlayerVisual := preload("res://scripts/player_visual.gd")
const T := 48.0
const LOHN := 20              # Münzen, wenn der Witz des Raums einmal gelungen ist

var m: Node                   # main.gd
var g: Node2D                 # geheimraum.gd
var t := 0.0                  # Sekunden, seit alle da sind
var geschafft := false        # der Einfall des Raums ist in diesem Level schon gelungen
var eigener_hintergrund := false

var _blasen := {}             # wer -> Sprechblase
var _sprech: CanvasLayer      # eigene Ebene, damit man die Blasen auch hinter der Retro-Brille lesen kann


# ---------------------------------------------------------------- Das füllt jeder Raum selbst

func baue() -> void:
	pass


func betreten() -> void:
	pass


func verlassen() -> void:
	pass


## Läuft nur, solange jemand im Raum ist
func tick(_delta: float) -> void:
	pass


func gepupst(_wer: Node) -> void:
	pass


# ---------------------------------------------------------------- Werkzeug

## Fußpunkt eines Zeichens "1" ... "9" aus der Raumdatei
func ort(zeichen: String, i: int = 0) -> Vector2:
	return g.marken[zeichen][i]


## Bild aus dem Studio (FigurAnim.ZUBEHOER). Ursprung = Ursprung im Studio, einheit = Spielpixel je Studio-Einheit
func requisite(name_: String, pos: Vector2, einheit: float, ebene: int = 1, eltern: Node = null) -> Sprite2D:
	var d: Dictionary = FigurAnim.ZUBEHOER[name_]
	var s := Sprite2D.new()
	s.texture = FigurAnim.bogen("zubehoer_" + name_)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.hframes = d.spalten
	s.vframes = ceili(d.bilder / float(d.spalten))
	var h := s.texture.get_height() / float(s.vframes)
	s.scale = Vector2.ONE * d.hoehe * einheit / h
	s.offset.y = -d.mitte / d.hoehe * h
	s.position = pos
	s.z_index = ebene
	(eltern if eltern else self).add_child(s)
	return s


## Hase oder Maus. Blickt nach rechts, gedreht wird mit scale.x
func bewohner(name_: String, pos: Vector2, gross: float, tuch: Color) -> Figur:
	var f := Figur.new(4 + maxi(0, FigurAnim.BEWOHNER_NAMEN.find("bewohner_" + name_)))
	f.position = pos
	f.scale = Vector2(gross, gross)
	f.z_index = 2
	f.tuchfarbe(tuch)
	add_child(f)
	return f


## Figur eine Bewegung weiterspielen; einmalige (tanzen, winken, pups) gehen danach in "stehen" über
func bewege(f: Figur, delta: float) -> void:
	if f.weiter(delta * float(f.plan[f.anim].fps)) and f.anim != "stehen":
		f.spiele("stehen")


func sagt(wer: Node2D, text: String, dauer: float = 3.2, hoch: float = 112.0) -> void:
	if not _blasen.has(wer):
		var b := Sprechblase.new()
		b.wer = wer
		_blasen[wer] = b
		if _sprech == null:
			_sprech = CanvasLayer.new()
			_sprech.layer = 7
			_sprech.follow_viewport_enabled = true
			add_child(_sprech)
		_sprech.add_child(b)
	_blasen[wer].zeige(text, dauer, hoch)


func spricht(wer: Node2D) -> bool:
	return _blasen.has(wer) and _blasen[wer].rest > 0.0


## Wer steht hier? Kasten um einen Punkt (Mitte unten)
func bei(pos: Vector2, breit: float, hoch: float) -> Node2D:
	for p in m.players:
		if p.is_normal():
			var d: Vector2 = p.global_position - pos
			if absf(d.x) < breit * 0.5 and d.y > -hoch and d.y < 12.0:
				return p
	return null


## Landet gerade jemand von oben auf diesem Kasten? (Mitte der Oberkante)
func landet_auf(oben: Vector2, breit: float) -> Node2D:
	for p in m.players:
		if p.is_normal() and p.velocity.y >= 0.0:
			var d: Vector2 = p.global_position - oben
			if absf(d.x) < breit * 0.5 + 10.0 and d.y > -10.0 and d.y < 26.0:
				return p
	return null


func fest(r: Rect2, einseitig: bool = false) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	if einseitig:
		b.add_to_group("oneway")
	add_child(b)
	m._add_rect(b, r, einseitig)
	return b


## Der Witz hat geklappt: einmal je Level gibt es Münzen, danach nur noch Konfetti
func jubel(pos: Vector2, banner: String = "") -> void:
	if banner != "":
		m.hud.show_banner(banner, 2.2, 0.24)
	Effekte.sterne(self, pos, 9, 380.0)
	Effekte.funkeln(self, pos, Color(1.6, 1.3, 0.5), 18, 300.0, 30.0, 0.9)
	Sfx.play("star")
	var r: Rect2 = m.camera.view_rect()
	Fx.confetti(self, Vector2(r.get_center().x, r.position.y - 10.0), r.size.x * 0.8)
	if geschafft:
		return
	geschafft = true
	Game.add_coins(LOHN)
	Fx.zahl(self, pos + Vector2(0, -40), "+%d Münzen" % LOHN, Color("ffd23b"), 30)
	muenzregen(pos, 10)


func muenzregen(pos: Vector2, n: int, breit: float = 420.0) -> void:
	var oben := maxf(m.camera.view_rect().position.y - 20.0, float(g.kopf.get("decke", "0")) * T + 20.0)
	for i in n:
		var c := CoinScript.new()
		c.falling = true
		add_child(c)
		c.global_position = Vector2(clampf(pos.x + randf_range(-0.5, 0.5) * breit, g.links + 70.0, g.rechts - 70.0), oben - randf() * 40.0)


## Große Fläche hinter allem, mit eigenem Schattierer. Im Schattierer ist "ort" der Weltpunkt in Pixeln ab der linken oberen Raumecke.
func hintergrund(pfad: String, werte: Dictionary) -> ShaderMaterial:
	eigener_hintergrund = true
	var f := ColorRect.new()
	f.position = Vector2(g.links - 16 * T, -14 * T)
	f.size = Vector2(g.rechts - g.links + 28 * T, m.level_size.y + 28 * T)
	f.z_index = -60
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load(pfad)
	mat.set_shader_parameter("ecke", Vector2(g.links, 0))
	mat.set_shader_parameter("ursprung", f.position)
	mat.set_shader_parameter("groesse", f.size)
	mat.set_shader_parameter("raum", Vector2(g.rechts - g.links, 15 * T))
	mat.set_shader_parameter("linear_raum", get_viewport().use_hdr_2d and RenderingServer.get_rendering_device() != null)
	for k in werte:
		mat.set_shader_parameter(k, werte[k])
	f.material = mat
	add_child(f)
	return mat


## Alle, die mitspielen und gerade in keiner Blase stecken (der Computer-Spieler zählt nicht)
func lebende() -> Array:
	return m.alive_players().filter(func(p: Node) -> bool: return p.kind != "bot")


## Holzschild mit Text (Zeilen mit \n)
func schild(pos: Vector2, text: String, einheit: float = 92.0, gr: int = 15) -> Label:
	var s := requisite("schild", pos, einheit)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Game.font)
	l.add_theme_font_size_override("font_size", gr * 2)
	l.add_theme_color_override("font_color", Color("4a2a14"))
	l.add_theme_constant_override("line_spacing", -10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.scale = Vector2(0.5, 0.5)       # doppelt so fein gezeichnet
	l.size = Vector2(2.3, 0.94) * einheit * 2.0
	l.position = pos + Vector2(-1.15, -1.56) * einheit
	l.z_index = s.z_index
	add_child(l)
	return l


## Sprechblase wie bei den Bewohnern, auch mehrzeilig, bleibt immer im Bild
class Sprechblase extends Node2D:
	var wer: Node2D
	var text := ""
	var rest := 0.0
	var hoch := 112.0
	var _alter := 0.0

	func zeige(was: String, dauer: float, h: float) -> void:
		text = was
		rest = dauer
		hoch = h
		_alter = 0.0

	func _process(delta: float) -> void:
		if rest <= 0.0:
			return
		rest -= delta
		_alter += delta
		if is_instance_valid(wer):
			global_position = wer.global_position
		queue_redraw()

	func _draw() -> void:
		if rest <= 0.0:
			return
		var font: Font = Game.font
		var zeilen := text.split("\n")
		var w := 0.0
		for z in zeilen:
			w = maxf(w, font.get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0)
		var h := 16.0 + 27.0 * zeilen.size()
		var box := StyleBoxFlat.new()
		box.bg_color = Color.WHITE
		box.border_color = Color("2b2160")
		box.set_border_width_all(3)
		box.set_corner_radius_all(18)
		box.corner_detail = 10
		var r: Rect2 = Game.main.camera.view_rect()
		var x := clampf(global_position.x, r.position.x + w * 0.5 + 12.0, r.end.x - w * 0.5 - 12.0) - global_position.x
		var y := maxf(-hoch, r.position.y + h + 14.0 - global_position.y)
		var gr := minf(1.0, _alter * 7.0) * minf(1.0, rest * 7.0)
		draw_set_transform(Vector2(x, y), sin(_alter * 4.0) * 0.015, Vector2(gr, gr))
		var spitze := PackedVector2Array([Vector2(-x * 0.6 - 9, -3), Vector2(-x * 0.6 + 9, -3), Vector2(-x * 0.8, 13)])
		draw_colored_polygon(spitze, Color("2b2160"))
		draw_style_box(box, Rect2(-w * 0.5, -h, w, h))
		for i in zeilen.size():
			Fx.text(self, font, Vector2(-w * 0.5, -h + 31.0 + i * 27.0), zeilen[i], 22, Color("2b2160"), HORIZONTAL_ALIGNMENT_CENTER, w, 0)
		draw_set_transform_matrix(Transform2D.IDENTITY)
