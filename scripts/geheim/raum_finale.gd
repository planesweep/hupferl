extends "res://scripts/geheim/raum.gd"
## Finale: Papas Werkstatt, in der dieses Spiel gebaut wird. Auf dem Bildschirm läuft das Spiel selbst, an der Wand kleben
## Zettel mit Fehlermeldungen, der Kuchen ist KEINE Lüge (Stück für Stück essen!), der Lichtschalter kann mehr als an und aus,
## und den roten Knopf soll man NICHT drücken.
##   1 = Schreibtisch   2 = Kuchen   3 = Kuchenschild   4 = Lichtschalter   5 = roter Knopf   6 = Zettel   7 = Fenster   8 = Tasse   9 = Knopf-Schild

const SCHIRM := preload("res://shaders/geheim/bildschirm.gdshader")
const TISCH := 76.0
const ZETTEL := [
	["BUG: Papa pupst zu laut.\nSTATUS: gewollt.", Color("ffe66b")],
	["BUG: Kinder wollen\nnicht ins Bett.\nURSACHE: dieses Spiel.", Color("ff9ecb")],
	["TODO:\n- mehr Pupse\n- noch mehr Pupse\n- Steuererklärung", Color("a8e67a")],
	["BUG: Mama gewinnt immer.\nSTATUS: kein Bug.", Color("8fd3ff")],
	["Passwort bitte\nNICHT hier hinkleben!", Color("ffb870")],
]
const KNOPF_SAGT := ["He! Da steht NICHT drücken!", "Lass das. Wirklich.", "Letzte Warnung ...", "PUPS-ALARM!", "Zufrieden? Jetzt stinkt die ganze Werkstatt."]

var _wand: ShaderMaterial
var _schirm: ColorRect
var _kuchen: Sprite2D
var _kuchen_schild: Label
var _schalter: Sprite2D
var _knopf: Sprite2D
var _bissen := 0
var _biss_t := 0.0
var _licht := 0                  # 0 = an, 1 = aus (Augen im Dunkeln), 2 = von innen
var _dunkel := 0.0
var _am_schalter := false
var _am_knopf := false
var _gedrueckt := 0
var _knopf_t := 0.0
var _pups_t := 0.0
var _nacht: ColorRect
var _augen: Node2D
var _innen: Node2D
var _tasse: Sprite2D
var _tasse_v := 0.0


func baue() -> void:
	_wand = hintergrund("res://shaders/geheim/werkstatt.gdshader", {"fenster": Vector4(ort("7").x, ort("7").y, 96.0, 78.0), "lampe": ort("1") + Vector2(70, -210)})
	for i in g.marken["6"].size():
		_klebe(ort("6", i) + Vector2(0, -24), ZETTEL[i % ZETTEL.size()][0], ZETTEL[i % ZETTEL.size()][1], (i % 3 - 1) * 0.06 + 0.02)
	requisite("tisch", ort("1"), TISCH, 0)
	_schirm = ColorRect.new()
	_schirm.size = Vector2(1.22, 0.80) * TISCH
	_schirm.position = ort("1") + Vector2(-0.35, -1.79) * TISCH - _schirm.size * 0.5
	_schirm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schirm.material = ShaderMaterial.new()
	_schirm.material.shader = SCHIRM
	add_child(_schirm)
	requisite("tasse", ort("1") + Vector2(0.78, -1.29) * TISCH, 24.0, 0)
	_tasse = requisite("tasse", ort("8"), 32.0, 2)
	_kuchen = requisite("kuchen", ort("2"), 62.0, 1)
	_kuchen_schild = schild(ort("3"), "Der Kuchen ist\nKEINE Lüge.")
	_schalter = requisite("schalter", ort("4") + Vector2(0, -24), 40.0, 1)
	_schalter.frame = 0
	_knopf = requisite("knopfrot", ort("5"), 60.0, 2)
	schild(ort("9"), "Roter Knopf\nNICHT drücken!")
	# Licht aus: alles liegt im Dunkeln, nur Augen und der Bildschirm leuchten
	_nacht = ColorRect.new()
	_nacht.position = Vector2(g.links - 10 * T, -10 * T)
	_nacht.size = Vector2(g.rechts - g.links + 20 * T, m.level_size.y + 20 * T)
	_nacht.color = Color(0.03, 0.02, 0.10, 0.0)
	_nacht.z_index = 40
	_nacht.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nacht)
	_augen = Node2D.new()
	_augen.z_index = 41
	_augen.draw.connect(_male_augen)
	add_child(_augen)
	_innen = Node2D.new()
	_innen.z_index = 4
	_innen.visible = false
	_innen.draw.connect(_male_innen)
	add_child(_innen)


func betreten() -> void:
	m.hud.toast("Papas Werkstatt. Bitte nichts anfassen!", Color("ffd23b"))


func verlassen() -> void:
	_licht = 0
	_stelle_licht()


func tick(delta: float) -> void:
	_kuchen_essen(delta)
	_schalten()
	_roter_knopf(delta)
	_dunkel = move_toward(_dunkel, 1.0 if _licht == 1 else 0.0, delta * 5.0)
	_nacht.color.a = 0.86 * _dunkel
	_wand.set_shader_parameter("dunkel", _dunkel)
	_schirm.z_index = 41 if _dunkel > 0.3 else 0
	if _dunkel > 0.0:
		_augen.queue_redraw()
	_augen.visible = _dunkel > 0.0
	# die Tasse am Boden hüpft weg, wenn man dagegen läuft
	var p := bei(_tasse.position, 44.0, 40.0)
	if p and absf(_tasse_v) < 40.0:
		_tasse_v = 260.0 * (1.0 if p.global_position.x < _tasse.position.x else -1.0)
		Sfx.play("bump", 1.9, -6.0)
	_tasse_v = move_toward(_tasse_v, 0.0, delta * 320.0)
	_tasse.position.x = clampf(_tasse.position.x + _tasse_v * delta, g.links + 160.0, g.rechts - 80.0)
	_tasse.rotation += _tasse_v * delta * 0.012
	if absf(_tasse_v) < 1.0:
		_tasse.rotation = lerp_angle(_tasse.rotation, 0.0, 0.15)


func _kuchen_essen(delta: float) -> void:
	_biss_t = maxf(0.0, _biss_t - delta)
	if _biss_t > 0.0 or _bissen >= 6 or not bei(ort("2"), 120.0, 130.0):
		return
	_biss_t = 0.75
	_bissen += 1
	_kuchen.frame = _bissen
	Game.add_coins(1)
	Sfx.play("bump", 1.8 - _bissen * 0.1, -2.0)
	Fx.zahl(self, ort("2") + Vector2(randf_range(-40, 40), -120), ["Mampf!", "Schmatz!", "Mjam!", "Knusper!", "Mmmh!", "Rülps!"][_bissen - 1], Color("ff9ecb"), 26)
	Fx.burst(self, ort("2") + Vector2(0, -60), Color("e8c48a"), 8, 180.0, 6.0, 600.0, 0.5)
	if _bissen == 6:
		_kuchen_schild.text = "Der Kuchen WAR\nkeine Lüge."
		jubel(ort("2") + Vector2(0, -80), "LECKER!")


## Jede Berührung schaltet weiter: an, aus, von innen
func _schalten() -> void:
	var da := false
	for p in m.players:
		if p.is_normal() and (p.global_position + Vector2(0, -34)).distance_to(ort("4") + Vector2(0, -24)) < 58.0:
			da = true
	if da and not _am_schalter:
		_licht = (_licht + 1) % 3
		Sfx.play("coin", 0.5, -2.0)
		_stelle_licht()
		m.hud.toast(["Licht an!", "Licht aus! Wer schaut denn da?", "Huch, das Spiel von innen!"][_licht], Color("ffd23b"))
	_am_schalter = da


func _stelle_licht() -> void:
	_schalter.frame = 0 if _licht != 1 else 1
	_innen.visible = _licht == 2
	_innen.queue_redraw()
	if _licht == 0:
		_dunkel = 0.0
		_nacht.color.a = 0.0
		_wand.set_shader_parameter("dunkel", 0.0)


func _roter_knopf(delta: float) -> void:
	_knopf_t = maxf(0.0, _knopf_t - delta)
	var drauf := bei(ort("5"), 76.0, 56.0) != null
	_knopf.frame = 1 if drauf else 0
	if drauf and not _am_knopf and _knopf_t <= 0.0:
		_knopf_t = 0.5
		var satz: String = KNOPF_SAGT[mini(_gedrueckt, KNOPF_SAGT.size() - 1)]
		_gedrueckt += 1
		m.hud.toast(satz, Color("ff6a6a"))
		Sfx.papa("sauer" if _gedrueckt < 4 else "lachen", "bump", 0.8, 0.0, true)
		if _gedrueckt == 4:
			_pups_t = 4.0
			m.camera.shake(8.0, 1.0)
	_am_knopf = drauf
	# Pups-Alarm: ein Konzert aus allen Ecken
	if _pups_t > 0.0:
		var vorher := int(_pups_t * 7.0)
		_pups_t -= delta
		if int(_pups_t * 7.0) != vorher:
			Sfx.pups("", randf_range(0.6, 1.7), -3.0)
			var r: Rect2 = m.camera.view_rect()
			Pups.wolke(self, Vector2(randf_range(r.position.x + 60, r.end.x - 60), randf_range(r.position.y + 160, ort("5").y - 20)), Vector2(randf_range(-1, 1), -0.3), 1.0)


## Klebezettel mit Schatten und umgeknickter Ecke
func _klebe(pos: Vector2, text: String, farbe: Color, dreh: float) -> void:
	var z := Node2D.new()
	z.position = pos
	z.rotation = dreh
	add_child(z)
	var gr := Vector2(178, 122)
	var schatten := Sprite2D.new()
	schatten.texture = Effekte.bild("schein")
	schatten.modulate = Color(0.12, 0.04, 0.10, 0.5)
	schatten.scale = gr / 64.0 * 1.35
	schatten.position = Vector2(5, 12)
	z.add_child(schatten)
	var blatt := TextureRect.new()
	var verlauf := GradientTexture2D.new()
	verlauf.gradient = Gradient.new()
	verlauf.gradient.set_color(0, farbe.lerp(Color.WHITE, 0.25))
	verlauf.gradient.set_color(1, farbe.darkened(0.10))
	verlauf.fill_from = Vector2(0.2, 0.0)
	verlauf.fill_to = Vector2(0.5, 1.0)
	blatt.texture = verlauf
	blatt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blatt.size = gr
	blatt.position = -gr * 0.5
	blatt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	z.add_child(blatt)
	var ecke := Polygon2D.new()
	ecke.polygon = PackedVector2Array([gr * 0.5 + Vector2(-24, 0), gr * 0.5 + Vector2(0, -24), gr * 0.5 + Vector2(-20, -20)])
	ecke.color = farbe.darkened(0.28)
	z.add_child(ecke)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Game.font)
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color("3a2a5a"))
	l.add_theme_constant_override("line_spacing", -8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.scale = Vector2(0.5, 0.5)
	l.size = gr * 2.0
	l.position = -gr * 0.5
	z.add_child(l)


## Im Dunkeln: jeder Mitspieler ist nur noch ein Augenpaar. Und da sind noch mehr ...
func _male_augen() -> void:
	for p in m.players:
		_auge(p.global_position + Vector2(p.facing * 5.0, -44.0 if p.form == "normal" else -58.0), 6.5, p.color, 0.0)
	for i in 7:
		var o := Vector2(g.links + 150.0 + fmod(i * 317.0, g.rechts - g.links - 300.0), 180.0 + fmod(i * 131.0, 330.0))
		if fmod(t + i * 1.3, 5.0) > 0.7:
			_auge(o, 9.0 + (i % 3) * 3.0, Color("ffd23b"), i * 1.7)


func _auge(o: Vector2, gr: float, farbe: Color, versatz: float) -> void:
	var zu := 0.15 if fmod(t + versatz, 3.1) < 0.13 else 1.0
	var p: Node2D = m.nearest_alive_player(o)
	var blick := (p.global_position - o).normalized() * gr * 0.3 if p and versatz > 0.0 else Vector2(gr * 0.2, 0)
	for s in [-1.0, 1.0]:
		_augen.draw_set_transform(o + Vector2(s * gr * 1.15, 0), 0.0, Vector2(1.0, 1.2 * zu))
		_augen.draw_circle(Vector2.ZERO, gr, Color(farbe.lerp(Color.WHITE, 0.7), _dunkel), true, -1.0, true)
		_augen.draw_circle(blick, gr * 0.5, Color(0.08, 0.04, 0.2, _dunkel), true, -1.0, true)
	_augen.draw_set_transform_matrix(Transform2D.IDENTITY)


## Von innen: So sieht der Raum für den Computer aus, lauter Buchstaben aus levels/geheim_finale.txt
func _male_innen() -> void:
	var font: Font = Game.font
	var von := int(g.links / T)
	_innen.draw_rect(Rect2(g.links - 10 * T, -10 * T, g.rechts - g.links + 20 * T, m.level_size.y + 20 * T), Color(0.03, 0.06, 0.16, 0.90))
	var plan := FileAccess.get_file_as_string("res://levels/geheim_finale.txt").replace("\r", "").split("\n", false)
	var y := 0
	for zeile in plan:
		if zeile.begins_with(";"):
			continue
		for x in zeile.length():
			var c := zeile[x]
			var farbe := Color(0.25, 0.42, 0.62) if c == "." else (Color(0.35, 0.85, 0.50) if c in "#=" else (Color(1.0, 0.84, 0.30) if c == "o" else Color(1.0, 0.45, 0.65)))
			_innen.draw_string(font, Vector2((von + x) * T, y * T + 35.0), c, HORIZONTAL_ALIGNMENT_CENTER, T, 30, farbe)
		y += 1
	_innen.draw_string(font, Vector2(g.links + 9 * T, 5.4 * T), "# = Boden    o = Münze    d = Tür    . = nix    Papa = tippt noch", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.7, 1.0, 0.8))
