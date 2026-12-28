extends Node2D
## Titelbild und Weltkarte: Level auswählen, Fortschritt sehen.
## Das Land ist ein fertig gerechnetes Bild (tools/studio/karte.gd), der Weg darauf steht in karte_weg.gd.
## Eltern-Trick: F9 (oder LB + RB + Select gleichzeitig) schaltet alle Levels frei.

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Weg := preload("res://scripts/karte_weg.gd")
const MenuScript := preload("res://scripts/menu.gd")
const ListeScript := preload("res://scripts/bestenliste.gd")
const Geheimbuch := preload("res://scripts/geheimbuch.gd")
const WasScript := preload("res://scripts/was_ist_was.gd")
const Klangspiel := preload("res://scripts/klangspiel.gd")
const Schummeln := preload("res://scripts/schummeln.gd")
const SchummelEffekte := preload("res://scripts/schummel_effekte.gd")
const Witze := preload("res://scripts/witze.gd")

const FigurAnim := preload("res://scripts/figur_anim.gd")
const Figur := preload("res://scripts/figur.gd")

const KARTE := preload("res://art/karte/karte.png")
const DATEN := preload("res://art/karte/karte_daten.png")
const GROESSE := Vector2(1280, 720)       # so groß ist die Karte im Spiel
const KRATER: Array[Vector2] = [Vector2(166, 95), Vector2(409, 99)]

const KNOPF := preload("res://art/figuren/zubehoer_knopf.png")
const RAND := preload("res://art/figuren/zubehoer_knopfrand.png")
const STERN := preload("res://art/figuren/zubehoer_stern.png")
const HERZ := preload("res://art/figuren/zubehoer_herz.png")
const MUENZE := preload("res://art/figuren/zubehoer_muenze.png")
const PORTRAITS := preload("res://art/figuren/portraits.png")

## Porträt des Endgegners je Welt (Spalte in portraits.png)
const BOSS_SPALTE := {"wiese": 0, "schnee": 1, "wolken": 2, "vulkan": 3, "wasser": 4, "drache": 5, "finale": 6}

var _helden: Array[Node2D] = []
var _drueben: Array[float] = []           # 0 = auf dem Weg, 1 = auf der Klangland-Insel
var _insel := 0.0                         # so weit ist die Insel schon aufgetaucht
var _orte: Array[float] = []              # wo jede Figur gerade auf dem Weg steht (Levelnummer mit Komma)
var _versatz := Vector2.ZERO              # Karte sitzt in der Mitte, falls das Fenster breiter oder höher ist
var _meer: ColorRect
var _land: Sprite2D
var _frei := -1.0                         # bis hierhin ist der Nebel schon verschwunden

var sel := 0
var menu: Control
var liste: Control
var buch: Control
var was: Control
var _ruhe := 0.0                          # so lange hat niemand etwas gedrückt
var _t := 0.0
var _stick_ready := true
var _toast := ""
var _toast_t := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Game.direct_start:
		Game.direct_start = false
		Game.start_level.call_deferred(Game.level_index)
		return
	var bg := CanvasLayer.new()
	bg.layer = -10
	add_child(bg)
	_meer = ColorRect.new()
	_meer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meer.material = ShaderMaterial.new()
	_meer.material.shader = preload("res://shaders/karte/meer.gdshader")
	_meer.material.set_shader_parameter("daten", DATEN)
	var linear := get_viewport().use_hdr_2d and RenderingServer.get_rendering_device() != null
	_meer.material.set_shader_parameter("linear_raum", linear)
	Game.hintergrund_in(bg, [_meer])
	_land = Sprite2D.new()
	_land.texture = KARTE
	_land.centered = false
	_land.scale = GROESSE / KARTE.get_size()
	_land.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_land.material = ShaderMaterial.new()
	_land.material.shader = preload("res://shaders/karte/land.gdshader")
	_land.material.set_shader_parameter("daten", DATEN)
	_land.material.set_shader_parameter("linear_raum", linear)
	_land.z_index = -2
	add_child(_land)
	for k in KRATER:
		_rauch(k)
	_lege_karte()
	get_viewport().size_changed.connect(_lege_karte)
	var ml := CanvasLayer.new()
	ml.layer = 20
	add_child(ml)
	menu = MenuScript.new()
	ml.add_child(menu)
	liste = ListeScript.new()
	ml.add_child(liste)
	buch = Geheimbuch.new()
	ml.add_child(buch)
	was = WasScript.new()
	ml.add_child(was)
	sel = Game.map_cursor if Game.map_cursor >= 0 else Game.unlocked - 1
	if sel != Game.klangland() or not Game.klangland_offen():
		sel = clampi(sel, 0, Game.unlocked - 1)
	if Game.klangland_offen() and (Game.completed.has(Game.klangland()) or sel == Game.klangland()):
		_insel = 1.0                  # sonst taucht sie erst auf, wenn man hinschaut
	Sfx.play_music("music_map")
	if Game.spielzeit.offenes_level() == sel:
		_show_toast("Hier habt ihr aufgehört: Es geht an der letzten Fahne weiter!")
		_toast_t = 5.0


func _process(delta: float) -> void:
	_t += delta
	_ruhe += delta
	_toast_t = maxf(0.0, _toast_t - delta)
	if _land:
		# neu freigeschaltet: der Nebel zieht langsam weiter
		_frei = float(Game.unlocked) if _frei < 0.0 else move_toward(_frei, float(Game.unlocked), delta * maxf(1.2, absf(Game.unlocked - _frei) * 1.5))
		_land.material.set_shader_parameter("frei", _frei)
	_insel = move_toward(_insel, float(Game.klangland_offen()), delta * 0.8)
	if menu:
		_stelle_helden(delta)
	queue_redraw()


# ---------------------------------------------------------------- Eingabe

func _input(event: InputEvent) -> void:
	if menu == null or menu.visible or liste.visible or buch.visible or was.visible:
		return
	if not event is InputEventJoypadMotion or absf(event.axis_value) > 0.35:
		_ruhe = 0.0
	var code := Schummeln.eingabe(event, true)
	if code == "zettel":
		Schummeln.zettel(menu)
	elif Schummeln.TABELLE.has(code):
		_show_toast(Schummeln.schalte(code))
	if code != "":
		return
	var dx := 0
	var dy := 0
	var ok := false
	var back := false
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT: dx = -1
			JOY_BUTTON_DPAD_RIGHT: dx = 1
			JOY_BUTTON_DPAD_UP: dy = -1
			JOY_BUTTON_DPAD_DOWN: dy = 1
			JOY_BUTTON_A, JOY_BUTTON_START: ok = true
			JOY_BUTTON_B: back = true
			JOY_BUTTON_X: Game.naechste_stufe()
			JOY_BUTTON_Y: liste.zeige(Game.levels[sel].world)
		var d: int = event.device
		if Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER) and Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER) \
				and Input.is_joy_button_pressed(d, JOY_BUTTON_BACK):
			_unlock_all()
	elif event is InputEventJoypadMotion and (event.axis == JOY_AXIS_LEFT_X or event.axis == JOY_AXIS_LEFT_Y):
		if absf(event.axis_value) < 0.35:
			_stick_ready = true
		elif _stick_ready:
			_stick_ready = false
			if event.axis == JOY_AXIS_LEFT_X:
				dx = 1 if event.axis_value > 0.0 else -1
			else:
				dy = 1 if event.axis_value > 0.0 else -1
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A: dx = -1
			KEY_RIGHT, KEY_D: dx = 1
			KEY_UP, KEY_W: dy = -1
			KEY_DOWN, KEY_S: dy = 1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: ok = true
			KEY_ESCAPE, KEY_BACKSPACE: back = true
			KEY_F9: _unlock_all()
			KEY_X: Game.naechste_stufe()
			KEY_Y, KEY_H: liste.zeige(Game.levels[sel].world)
	else:
		return

	if dx != 0 or dy != 0:
		_gehe(Vector2(dx, dy))
	elif ok:
		Sfx.play("join")
		Game.map_cursor = sel
		Game.start_level(sel, Game.spielzeit.fortsetzung(sel))
	elif back:
		_ask_quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and menu:
		if liste.visible:
			liste.visible = false
		elif buch.visible:
			buch.visible = false
		elif was.visible:
			was.schliesse()
		elif menu.visible:
			menu.cancel()
		else:
			_ask_quit()


func _move_to(i: int) -> void:
	var n := i if i == Game.klangland() else clampi(i, 0, Game.unlocked - 1)
	if n != sel:
		sel = n
		Sfx.play("jump", 1.3, -10.0)
	elif i >= Game.unlocked and i != Game.klangland():
		_show_toast("Erst das vorige Level schaffen!")
		Sfx.play("bump", 1.0, -6.0)


## Der Stick zeigt in die Richtung, in die der Weg führt. Führt dort keiner hin, geht es zum nächsten Level darüber oder darunter.
func _gehe(richtung: Vector2) -> void:
	if sel == Game.klangland():
		# von der Insel zurück: runter zur Wiese, sonst zur Wolkenwelt
		_move_to(0 if richtung.y > 0.0 else mini(Weg.INSEL_VON, Game.unlocked - 1))
		return
	var hier := Weg.PUNKTE[sel]
	var ziel := -1
	var gut := 0.40
	for n in [sel - 1, sel + 1]:
		if n < 0 or n >= Game.normale:
			continue
		var passt := richtung.dot((Weg.PUNKTE[n] - hier).normalized())
		if passt > gut:
			gut = passt
			ziel = n
	if ziel < 0 and richtung.y != 0.0 and Game.klangland_offen() and hier.distance_to(Weg.INSEL) < 180.0 and richtung.dot((Weg.INSEL - hier).normalized()) > 0.4:
		_move_to(Game.klangland())
		return
	if ziel < 0 and richtung.y != 0.0:
		var nah := 260.0
		for n in Game.unlocked:
			var weg := Weg.PUNKTE[n] - hier
			if richtung.dot(weg) > 70.0 and weg.length() < nah:
				nah = weg.length()
				ziel = n
	if ziel >= 0:
		_move_to(ziel)


func _ask_quit(auswahl: int = 0) -> void:
	menu.open_menu("Menü", ["Weiter spielen", "Schwierigkeit: " + Game.STUFEN[Game.schwierigkeit],
			"Geheimbuch: %d von %d" % [Game.geheimnisse.size(), Game.WORLDS.size()], "Was ist was?", "Spiel beenden"] + (["Schummelzettel"] if Schummeln.bekannt else []), _on_quit_choice, true,
			[Game.STUFEN_TEXT[Game.schwierigkeit]])
	menu.sel = auswahl


func _on_quit_choice(i: int) -> void:
	match i:
		1:
			Game.naechste_stufe()
			_ask_quit(1)
		2: buch.zeige()
		3: was.zeige(false)
		4: get_tree().quit()
		5: Schummeln.zettel(menu)


func _unlock_all() -> void:
	Game.unlock_all()
	Sfx.play("life")
	_show_toast("Alle Levels freigeschaltet!")


func _show_toast(text: String) -> void:
	_toast = text
	_toast_t = 2.0


# ---------------------------------------------------------------- Zeichnen

func _node_pos(i: int) -> Vector2:
	return (Weg.INSEL if i == Game.klangland() else Weg.PUNKTE[i]) + _versatz


func _lege_karte() -> void:
	var vp := get_viewport_rect().size
	_versatz = ((vp - GROESSE) * 0.5).round()
	_land.position = _versatz
	_meer.size = vp
	_meer.material.set_shader_parameter("fenster", vp)
	_meer.material.set_shader_parameter("versatz", _versatz)


func _rauch(krater: Vector2) -> void:
	var glut := Sprite2D.new()
	glut.texture = Effekte.bild("schein")
	glut.material = Effekte.plus()
	glut.modulate = Color(1.0, 0.45, 0.10, 0.75)
	glut.scale = Vector2(1.9, 1.1)
	glut.position = krater + Vector2(0, 2)
	_an_karte(glut)
	var tw := glut.create_tween().set_loops()
	tw.tween_property(glut, "modulate:a", 0.40, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(glut, "modulate:a", 0.75, 1.3).set_trans(Tween.TRANS_SINE)
	var p := CPUParticles2D.new()
	p.texture = Effekte.bild("bausch")
	p.amount = 7 if Game.leicht else 14
	p.lifetime = 4.6
	p.preprocess = 5.0
	p.direction = Vector2(0.35, -1.0)
	p.spread = 9.0
	p.gravity = Vector2(3, 0)
	p.initial_velocity_min = 11.0
	p.initial_velocity_max = 17.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	p.scale_amount_min = 0.38
	p.scale_amount_max = 0.62
	var k := Curve.new()
	k.add_point(Vector2(0.0, 0.35))
	k.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = k
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 0.62, 0.45, 0.0))
	g.set_color(1, Color(0.80, 0.77, 0.86, 0.0))
	g.add_point(0.12, Color(0.80, 0.62, 0.62, 0.75))
	g.add_point(0.55, Color(0.76, 0.72, 0.82, 0.55))
	p.color_ramp = g
	p.position = krater
	_an_karte(p)


## Kinder des Landes liegen in Kartenpunkten, nicht in Bildpunkten der Textur
func _an_karte(n: Node2D) -> void:
	var halter := Node2D.new()
	halter.scale = Vector2.ONE / _land.scale
	_land.add_child(halter)
	halter.add_child(n)


func _draw() -> void:
	var font: Font = Game.font
	var vp := get_viewport_rect().size
	_titel(font, vp)

	# Leben und Münzen
	_bild(HERZ, Vector2(44, 41), 58.0 * (1.0 + 0.05 * sin(_t * 4.0)))
	Fx.text(self, font, Vector2(68, 52), "× %d" % Game.lives, 30, Color.WHITE)
	_bild(MUENZE, Vector2(158, 41), 50.0)
	Fx.text(self, font, Vector2(182, 52), "× %d" % Game.coins, 30, Color.WHITE)

	if Schummeln.macht_leichter() or not Schummeln.an.is_empty():
		Fx.text(self, font, Vector2(24, 92), "Geschummelt: " + Schummeln.aktive_namen(), 19, Color("ffb3dc"), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)

	# Trittsteine auf dem Weg
	for i in Game.normale - 1:
		_weg(i, i + 1 < Game.unlocked)
	_male_insel(font)

	# Schwierigkeit oben rechts, X schaltet um
	var stufe := StyleBoxFlat.new()
	stufe.bg_color = [Color("3faf5a"), Color("3a78d8"), Color("d8433a")][Game.schwierigkeit]
	stufe.set_corner_radius_all(20)
	stufe.corner_detail = 10
	stufe.shadow_color = Color(0.10, 0.05, 0.25, 0.35)
	stufe.shadow_size = 4
	stufe.shadow_offset = Vector2(0, 3)
	draw_style_box(stufe, Rect2(vp.x - 232, 22, 196, 40))
	Game.spielzeit.male(self, Vector2(vp.x - 180, 88))
	Fx.text(self, font, Vector2(vp.x - 232, 50), "X  " + Game.STUFEN[Game.schwierigkeit], 25, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 196, 6)

	# Level-Punkte
	for i in Game.normale:
		_draw_node(font, i, _node_pos(i))

	for w in Game.WORLDS.size():
		_schild(font, w)

	# Figur über dem gewählten Level (eigene Knoten, siehe _stelle_helden)
	# Info unten
	var info: Dictionary = Game.levels[sel]
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("2b2160")
	panel.border_color = Color("ffd23b")
	panel.set_border_width_all(4)
	panel.set_corner_radius_all(26)
	panel.corner_detail = 12
	panel.shadow_color = Color(0.10, 0.05, 0.25, 0.4)
	panel.shadow_size = 8
	panel.shadow_offset = Vector2(0, 4)
	var pr := Rect2(vp.x * 0.5 - 380, vp.y - 98, 760, 88)
	draw_style_box(panel, pr)
	var title: String = "%s   %s" % [info.label, info.name]
	if info.boss:
		title += "  –  Endgegner!"
	elif info.geheim:
		title = "Geheime Welt:  " + info.name
	Fx.text(self, font, Vector2(pr.position.x, pr.position.y + 44), title, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 0)
	# die drei Sternmünzen dieses Levels: Schildchen auf dem oberen Rand, damit lange Namen Platz haben
	var fach := StyleBoxFlat.new()
	fach.bg_color = Color("2b2160")
	fach.border_color = Color("ffd23b")
	fach.set_border_width_all(3)
	fach.set_corner_radius_all(19)
	fach.corner_detail = 12
	draw_style_box(fach, Rect2(pr.end.x - 148.0, pr.position.y - 26.0, 118.0, 38.0))
	if info.lied:
		# hier gibt es ein Klangstein-Lied: Note golden, sobald es gefunden ist
		var hat: bool = Game.klaenge.has(Game.level_id(sel))
		draw_style_box(fach, Rect2(pr.end.x - 202.0, pr.position.y - 26.0, 48.0, 38.0))
		Klangspiel.note(self, Vector2(pr.end.x - 181.0, pr.position.y + 0.0), 7.0, Color("ffd23b") if hat else Color(0.55, 0.50, 0.78), true, true)
	for k in 3:
		_sternmuenze(Vector2(pr.end.x - 122.0 + k * 33.0, pr.position.y - 7.0), 29.0, Game.hat_sternmuenze(sel, k))
	var blink := 0.82 + 0.18 * sin(_t * 4.0)
	Fx.text(self, font, Vector2(pr.position.x, pr.position.y + 78), "A = Los geht's!     Y = Bestenliste     X = Schwierigkeit     B = Menü", 22,
			Color(1, 0.85, 0.3, blink), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 0)

	if _toast_t > 0.0:
		var sicht := minf(1.0, _toast_t * 2.0)
		var breit := font.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 56.0
		var zettel := StyleBoxFlat.new()
		zettel.bg_color = Color(0.93, 0.32, 0.42, sicht)
		zettel.set_corner_radius_all(22)
		zettel.corner_detail = 12
		zettel.shadow_color = Color(0.10, 0.05, 0.25, 0.4 * sicht)
		zettel.shadow_size = 6
		draw_style_box(zettel, Rect2((vp.x - breit) * 0.5, vp.y - 150, breit, 44))
		Fx.text(self, font, Vector2(0, vp.y - 119), _toast, 26, Color(1, 1, 1, sicht), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 0)


## Gefunden: goldene Münze mit Stern. Noch nicht: nur ein Umriss
func _sternmuenze(p: Vector2, groesse: float, da: bool) -> void:
	if da:
		_bild(MUENZE, p, groesse * 1.12)
		_bild(STERN, p, groesse * 0.62)
	else:
		draw_circle(p, groesse * 0.42, Color(0.10, 0.06, 0.26, 0.55), true, -1.0, true)
		draw_arc(p, groesse * 0.42, 0.0, TAU, 24, Color(1.0, 0.85, 0.45, 0.45), 2.0, true)


## Jeder Buchstabe des Titels wippt für sich
func _titel(font: Font, vp: Vector2) -> void:
	var wort := Witze.titel()
	var gr := 68
	var x := (vp.x - font.get_string_size(wort, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x) * 0.5
	var links := x
	var oben: Array = []
	for i in wort.length():
		var b := font.get_string_size(wort[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
		# alle paar Sekunden läuft eine Welle durch das Wort
		var welle := maxf(0.0, sin(_t * 3.2 - i * 0.42)) * 7.0
		oben.append([wort[i], Vector2(x + b * 0.5, 76.0 - welle), sin(_t * 1.8 + i) * 0.035, b])
		x += b
	for durchgang in 2:
		for e in oben:
			draw_set_transform(e[1] + (Vector2(0, 6) if durchgang == 0 else Vector2.ZERO), e[2], Vector2.ONE)
			Fx.text(self, font, Vector2(-e[3] * 0.5, 0), e[0], gr, Color("4a2a8a") if durchgang == 0 else Color("ffd23b"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	for k in 2:
		draw_set_transform(Vector2(links - 46.0 if k == 0 else x + 46.0, 52.0 + sin(_t * 2.4 + k) * 4.0), sin(_t * 1.6 + k * 2.0) * 0.25, Vector2.ONE)
		draw_texture_rect(STERN, Rect2(-36, -36, 72, 72), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Trittsteine von Level zu Level, sie liegen auf dem gemalten Weg
func _weg(i: int, offen: bool) -> void:
	for k in range(1, 5):
		var s := i + 0.22 + 0.56 * (k - 1) / 3.0
		var p := Weg.punkt(s) + _versatz
		draw_circle(p + Vector2(0, 1.8), 5.0, Color(0.30, 0.16, 0.10, 0.40), true, -1.0, true)
		draw_circle(p, 4.6, Color(1.0, 0.72, 0.16) if offen else Color(0.70, 0.67, 0.80), true, -1.0, true)
		if offen:
			draw_circle(p + Vector2(-1.2, -1.3), 1.7, Color(1.0, 0.95, 0.70), true, -1.0, true)


## Die geheime Wolkeninsel mit dem Regenbogen. Solange noch Lieder fehlen, ist dort nur ein Wölkchen mit einer Zahl
func _male_insel(font: Font) -> void:
	var c := Weg.INSEL + _versatz + Vector2(0, sin(_t * 1.3) * 3.0)
	var bausch := Effekte.bild("bausch")
	if _insel < 1.0 and not Game.klaenge.is_empty():
		var a := 0.75 * (1.0 - _insel)
		for k in 3:
			var g := 46.0 - 8.0 * absf(k - 1)
			draw_texture_rect(bausch, Rect2(c + Vector2((k - 1) * 20.0 - g * 0.5, -g * 0.5), Vector2(g, g)), false, Color(0.92, 0.88, 1.0, a))
		Klangspiel.note(self, c + Vector2(-15, 6), 5.5, Color(Color("9a6bff"), a))
		Fx.text(self, font, c + Vector2(-3, 8), "%d/%d" % [Game.klaenge.size(), Game.klang_zahl()], 18, Color(0.24, 0.16, 0.48, a), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
	if _insel <= 0.0:
		return
	var auf := _insel * _insel * (3.0 - 2.0 * _insel)
	# Schatten auf dem Meer, Regenbogen, Wolken
	draw_set_transform(c + Vector2(0, 46), 0.0, Vector2(1.0, 0.28) * auf)
	draw_circle(Vector2.ZERO, 46.0, Color(0.05, 0.08, 0.30, 0.25), true, -1.0, true)
	draw_set_transform(c, 0.0, Vector2(auf, auf))
	for k in 6:
		draw_arc(Vector2(0, 6), 58.0 - k * 5.0, PI, TAU, 36, Klangspiel.FARBEN[[0, 1, 2, 3, 5, 6][k]], 5.6, true)
	for w in [[-44, 14, 40], [44, 14, 40], [-22, 22, 46], [24, 22, 46], [0, 16, 54]]:
		draw_texture_rect(bausch, Rect2(w[0] - w[2] * 0.5, w[1] - w[2] * 0.5, w[2], w[2]), false, Color(1.0, 0.97, 1.0))
	for k in 5:
		# Noten steigen auf
		var h := fmod(_t * 0.32 + k * 0.2, 1.0)
		Klangspiel.note(self, Vector2(sin(k * 2.4 + _t) * 26.0, -18.0 - 58.0 * h), 4.6, Color(Klangspiel.FARBEN[k + 1], sin(h * PI)))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _insel < 1.0:
		return
	var gewaehlt := sel == Game.klangland()
	var r := 22.0 * (1.10 + 0.04 * sin(_t * 6.0) if gewaehlt else 1.0)
	if gewaehlt:
		draw_circle(c, r + 9.0, Color(1.0, 0.92, 0.45, 0.55), true, -1.0, true)
	_bild(KNOPF, c, r * 1.9 / 0.86, Color.from_hsv(fmod(_t * 0.06, 1.0), 0.45, 1.0))
	_bild(RAND, c, r * 1.9 / 0.86, Color(1.0, 0.86, 0.35))
	Klangspiel.note(self, c + Vector2(-4, 9), 7.5, Color.WHITE)
	if Game.completed.has(Game.klangland()):
		_bild(STERN, c + Vector2(r * 0.80, -r * 0.72), 28.0)


## Schild mit dem Namen der Welt, daneben ein Fragezeichen oder das Fundstück aus dem Geheimraum
func _schild(font: Font, w: int) -> void:
	var erstes := 0
	for k in w:
		erstes += Game.WORLDS[k].levels.size()
	var offen := erstes < Game.unlocked
	var farbe: Color = Game.WORLDS[w].color
	farbe = farbe.lerp(Color("2b2160"), 0.12) if offen else farbe.lerp(Color(0.50, 0.47, 0.62), 0.75)
	var text := "%d  %s" % [w + 1, Game.WORLDS[w].name]
	var b := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 62.0
	var mitte: Vector2 = Weg.SCHILDER[w] + _versatz
	var feld := Rect2(mitte - Vector2(b * 0.5, 16), Vector2(b, 32))
	var schild := StyleBoxFlat.new()
	schild.bg_color = farbe
	schild.border_color = farbe.lerp(Color.WHITE, 0.55)
	schild.set_border_width_all(2)
	schild.set_corner_radius_all(16)
	schild.corner_detail = 12
	schild.shadow_color = Color(0.10, 0.05, 0.25, 0.35)
	schild.shadow_size = 4
	schild.shadow_offset = Vector2(0, 3)
	draw_style_box(schild, feld)
	Fx.text(self, font, feld.position + Vector2(16, 23), text, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	var da: bool = Game.geheimnisse.has(Game.WORLDS[w].theme)
	draw_set_transform(feld.position + Vector2(b - 21, 14), sin(_t * 3.0 + w) * 0.12 if da else 0.0, Vector2.ONE)
	if da:
		Geheimbuch.fundstueck(self, Game.WORLDS[w].theme, Rect2(-21, -23, 42, 42))
	else:
		draw_circle(Vector2(0, 2), 11.0, Color(0.16, 0.12, 0.28, 0.42), true, -1.0, true)
		Fx.text(self, font, Vector2(-15, 9), "?", 19, Color(1, 1, 1, 0.9 if offen else 0.55), HORIZONTAL_ALIGNMENT_CENTER, 30, 0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _bild(tex: Texture2D, p: Vector2, groesse: float, farbe: Color = Color.WHITE) -> void:
	draw_texture_rect(tex, Rect2(p - Vector2(groesse, groesse) * 0.5, Vector2(groesse, groesse)), false, farbe)


func _draw_node(font: Font, i: int, pos: Vector2) -> void:
	var info: Dictionary = Game.levels[i]
	var locked := i >= Game.unlocked
	var done: bool = Game.completed.has(i)
	var col: Color = Game.WORLDS[info.world].color
	var r := 30.0 if info.boss else 22.0
	if i == sel:
		r *= 1.10 + 0.04 * sin(_t * 6.0)
		draw_circle(pos, r + 9.0, Color(1.0, 0.92, 0.45, 0.55), true, -1.0, true)
	draw_circle(pos + Vector2(0, 4), r * 1.08, Color(0.10, 0.05, 0.25, 0.30), true, -1.0, true)
	# 1.9 Studio-Einheiten je Bild, der Rand liegt bei 0.8
	var g := r * 1.9 / 0.86
	_bild(KNOPF, pos, g, Color(0.60, 0.57, 0.70) if locked else col.lerp(Color.WHITE, 0.12))
	if info.boss:
		var spalte: int = BOSS_SPALTE.get(Game.WORLDS[info.world].theme, 0)
		draw_texture_rect_region(PORTRAITS, Rect2(pos - Vector2(r, r) * 0.95, Vector2(r, r) * 1.9), Rect2(spalte * 256, 0, 256, 256),
				Color(0.22, 0.18, 0.36, 0.60) if locked else Color.WHITE)
	_bild(RAND, pos, g, Color(0.80, 0.78, 0.88) if locked else (Color(1.0, 0.86, 0.35) if info.boss or i == sel else Color.WHITE))
	if locked and not info.boss:
		# kleines Schloss
		draw_arc(pos + Vector2(0, -4), 7.0, PI, TAU, 16, Color(0.25, 0.22, 0.36), 3.5, true)
		var kasten := StyleBoxFlat.new()
		kasten.bg_color = Color(0.25, 0.22, 0.36)
		kasten.set_corner_radius_all(4)
		draw_style_box(kasten, Rect2(pos + Vector2(-10, -4), Vector2(20, 15)))
	elif locked:
		Fx.text(self, font, pos + Vector2(-30, 13), "?", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60, 7)
	elif not info.boss:
		Fx.text(self, font, pos + Vector2(-30, 10), str(info.num), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 60, 7)
	if done:
		_bild(STERN, pos + Vector2(r * 0.80, -r * 0.72), 28.0)


## Die Mitspieler laufen den Weg entlang zum gewählten Level und winken dort
func _stelle_helden(delta: float) -> void:
	var slots: Array = [0] if Game.joined.is_empty() else Game.joined.map(func(e: Dictionary) -> int: return e.slot)
	while _helden.size() < slots.size():
		var f := Figur.new(slots[_helden.size()])
		f.tuchfarbe(Game.PLAYER_COLORS[f.slot])
		f.scale = Vector2(0.66, 0.66)
		f.spiele("winken")
		f.zeit = randf() * 12.0
		add_child(f)
		_helden.append(f)
		_orte.append(float(mini(sel, Weg.INSEL_VON) if sel == Game.klangland() else sel))
		_drueben.append(float(sel == Game.klangland()))
	for k in _helden.size():
		var f := _helden[k]
		# einer nach dem anderen; bei weiten Wegen rennen sie schneller
		var insel := sel == Game.klangland()
		var ab := float(Weg.INSEL_VON if insel else sel)
		if not insel and _drueben[k] > 0.0:
			# erst von der Insel herunter, dann weiter auf dem Weg
			if _drueben[k] >= 1.0 and sel < 4:
				_orte[k] = float(sel)
			ab = _orte[k]
		var rest := ab - _orte[k]
		var tempo := (3.4 + absf(rest) * 3.2) * (1.0 - 0.10 * k)
		_orte[k] = move_toward(_orte[k], ab, tempo * delta)
		_drueben[k] = move_toward(_drueben[k], float(insel and absf(rest) < 0.02), delta * 1.8 * (1.0 - 0.10 * k))
		var laeuft := absf(rest) > 0.02
		var ort := Weg.punkt(_orte[k]) + _versatz
		var platz := Vector2((k - (_helden.size() - 1) * 0.5) * 32.0, -21.0)
		if laeuft:
			platz = Vector2(0, -2.0 - 19.0 * maxf(0.0, 1.0 - absf(rest) * 3.0))
			var nach := Weg.punkt(_orte[k] + signf(rest) * 0.1) + _versatz
			if absf(nach.x - ort.x) > 0.5:
				f.scale.x = 0.66 * signf(nach.x - ort.x)
		else:
			f.scale.x = 0.66
		if _drueben[k] > 0.0:
			# in einem hohen Bogen hinüber auf die Insel
			var s := smoothstep(0.0, 1.0, _drueben[k])
			ort = ort.lerp(_node_pos(Game.klangland()), s) + Vector2(0, -90.0 * sin(s * PI))
			laeuft = laeuft or (_drueben[k] < 1.0)
			if _drueben[k] < 1.0:
				f.scale.x = -0.66 if insel else 0.66
		f.spiele("rennen" if laeuft else ("tanzen" if _ruhe > 15.0 else "winken"))
		SchummelEffekte.dickkopf(f)
		f.position = f.position.lerp(ort + platz, 1.0 - exp(-22.0 * delta)) if f.position != Vector2.ZERO else ort + platz
		f.weiter(delta * (22.0 if laeuft else 15.0))
