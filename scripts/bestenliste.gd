extends Control
## Bestenliste je Welt: ansehen (Weltkarte) und Namen eintragen (nach dem Endgegner).
## Alles geht mit jedem Controller, der Fernbedienung oder der Tastatur (einfach lostippen).

signal fertig

const Fx := preload("res://scripts/fx.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const STERN := preload("res://art/figuren/zubehoer_stern.png")
const PORTRAITS := preload("res://art/figuren/portraits.png")
const REIHEN := ["ABCDEFGHIJ", "KLMNOPQRST", "UVWXYZÄÖÜ-"]
const MAX_LAENGE := 12
const FELD := Vector2(64, 50)
const LUFT := 7.0
const PLATZ_FARBEN := [Color("ffc42e"), Color("c9d3e6"), Color("e09a5a"), Color("8f86c8"), Color("8f86c8")]

var welt := 0
var _eingabe := false
var _name := ""
var _punkte := 0
var _neu := -1             # frisch eingetragener Platz leuchtet
var _tasten: Array = []    # Reihen mit {"t": Text, "art": ..., "r": Rect2}
var _z := 0
var _s := 0
var _stick_x := true
var _stick_y := true
var _t := 0.0
var _koepfe: Array[Texture2D] = []   # festhalten, sonst sind sie beim Zeichnen schon wieder weg


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	for n in FigurAnim.HELD_NAMEN:
		_koepfe.append(FigurAnim.bogen(n))


func zeige(w: int, neu: int = -1) -> void:
	welt = w
	_neu = neu
	_eingabe = false
	_t = 0.0
	visible = true


## Namen eingeben lassen. Danach erscheint die Liste, beim Schließen kommt "fertig".
func frage_namen(w: int, punkte: int) -> void:
	welt = w
	_punkte = punkte
	_name = ""
	_eingabe = true
	_t = 0.0
	_baue_tasten()
	visible = true
	Sfx.play("powerup", 1.2)


func _baue_tasten() -> void:
	_tasten = []
	var namen: Array = Game.bekannte_namen()
	if not namen.is_empty():
		_tasten.append(namen.map(func(n: String) -> Dictionary: return {"t": n, "art": "name", "b": 34.0 + _breite(n, 26)}))
	for r in REIHEN:
		var reihe: Array = []
		for c in r:
			reihe.append({"t": c, "art": "zeichen", "b": FELD.x})
		_tasten.append(reihe)
	_tasten.append([{"t": "Leerzeichen", "art": "leer", "b": 210.0}, {"t": "Löschen", "art": "weg", "b": 170.0}, {"t": "Fertig!", "art": "fertig", "b": 210.0}])
	_z = 0
	_s = 0


func _breite(text: String, gr: int) -> float:
	return Game.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


# ---------------------------------------------------------------- Eingabe

func _input(event: InputEvent) -> void:
	if not visible:
		return
	# kurze Sperre, damit wildes A-Drücken im Ziel keinen Namen auswählt
	if _t < (1.4 if _eingabe else 0.25):
		if event is InputEventJoypadButton or event is InputEventKey:
			get_viewport().set_input_as_handled()
		return
	var dx := 0
	var dy := 0
	var ok := false
	var weg := false
	var ende := false
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT: dx = -1
			JOY_BUTTON_DPAD_RIGHT: dx = 1
			JOY_BUTTON_DPAD_UP: dy = -1
			JOY_BUTTON_DPAD_DOWN: dy = 1
			JOY_BUTTON_A: ok = true
			JOY_BUTTON_B, JOY_BUTTON_X: weg = true
			JOY_BUTTON_START, JOY_BUTTON_Y: ende = true
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		if absf(event.axis_value) < 0.35:
			_stick_x = true
		elif _stick_x and absf(event.axis_value) > 0.55:
			_stick_x = false
			dx = 1 if event.axis_value > 0.0 else -1
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		if absf(event.axis_value) < 0.35:
			_stick_y = true
		elif _stick_y and absf(event.axis_value) > 0.55:
			_stick_y = false
			dy = 1 if event.axis_value > 0.0 else -1
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: dx = -1
			KEY_RIGHT: dx = 1
			KEY_UP: dy = -1
			KEY_DOWN: dy = 1
			KEY_ESCAPE, KEY_BACK: weg = not _eingabe
			KEY_BACKSPACE, KEY_DELETE: weg = true
			KEY_ENTER, KEY_KP_ENTER:
				ok = true
				# Wer getippt hat, ist mit Enter fertig
				if _eingabe and _name != "" and _getippt:
					ok = false
					ende = true
			KEY_SPACE:
				if _eingabe:
					_tippe(" ")
				else:
					ok = true
			_:
				var c := char(event.unicode).to_upper() if event.unicode > 32 else ""
				if _eingabe and c != "" and (REIHEN[0] + REIHEN[1] + REIHEN[2]).contains(c):
					_tippe(c)
					_getippt = true
	else:
		return
	get_viewport().set_input_as_handled()
	if _eingabe:
		_eingabe_schritt(dx, dy, ok, weg, ende)
	elif dx != 0:
		welt = posmod(welt + dx, Game.WORLDS.size())
		_neu = -1
		Sfx.play("bump", 1.6, -8.0)
	elif ok or weg or ende:
		visible = false
		Sfx.play("bump", 1.2, -6.0)
		fertig.emit()


var _getippt := false


func _eingabe_schritt(dx: int, dy: int, ok: bool, weg: bool, ende: bool) -> void:
	if dx != 0:
		_s = posmod(_s + dx, _tasten[_z].size())
		_getippt = false
		Sfx.play("bump", 1.8, -12.0)
	elif dy != 0:
		# zur Taste springen, die in der neuen Reihe am nächsten liegt
		var x: float = _tasten[_z][_s].r.get_center().x if _tasten[_z][_s].has("r") else 0.0
		_z = posmod(_z + dy, _tasten.size())
		var best := 0
		for i in _tasten[_z].size():
			if _tasten[_z][i].has("r") and absf(_tasten[_z][i].r.get_center().x - x) < absf(_tasten[_z][best].r.get_center().x - x):
				best = i
		_s = best
		_getippt = false
		Sfx.play("bump", 1.8, -12.0)
	elif weg:
		_loesche()
	elif ende:
		_abschliessen()
	elif ok:
		var k: Dictionary = _tasten[_z][_s]
		match k.art:
			"zeichen": _tippe(k.t)
			"leer": _tippe(" ")
			"weg": _loesche()
			"fertig": _abschliessen()
			"name":
				_name = k.t
				_abschliessen()


func _tippe(c: String) -> void:
	if _name.length() >= MAX_LAENGE or (c in [" ", "-"] and (_name == "" or _name.ends_with(" ") or _name.ends_with("-"))):
		Sfx.play("bump", 0.8, -8.0)
		return
	# vorn groß, sonst klein
	var gross := _name == "" or _name.ends_with(" ") or _name.ends_with("-")
	_name += c if gross else c.to_lower()
	Sfx.play("coin", 1.0 + _name.length() * 0.04, -10.0)


func _loesche() -> void:
	if _name != "":
		_name = _name.left(-1)
		Sfx.play("pop", 1.2, -8.0)


func _abschliessen() -> void:
	var n := _name.strip_edges().trim_suffix("-")
	if n == "":
		Sfx.play("bump", 0.8, -6.0)
		return
	var platz: int = Game.eintragen(welt, n, _punkte)
	Sfx.play("goal", 1.2, -4.0)
	zeige(welt, platz)


# ---------------------------------------------------------------- Zeichnen

func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.08, 0.05, 0.2, 0.62))
	var g := Vector2(860, 610 if _eingabe else 590)
	var r := Rect2((vp - g) * 0.5, g)
	draw_style_box(_kasten(Color("2b2160"), 28, Color("ffd23b"), 5), r)
	if _eingabe:
		_male_eingabe(r)
	else:
		_male_liste(r)


func _kasten(farbe: Color, ecke: int, rand: Color = Color.TRANSPARENT, breite: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.set_corner_radius_all(ecke)
	sb.corner_detail = 12
	if breite > 0:
		sb.border_color = rand
		sb.set_border_width_all(breite)
		sb.shadow_color = Color(0.05, 0.02, 0.15, 0.5)
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(0, 6)
	return sb


func _mitte(r: Rect2, y: float, text: String, gr: int, farbe: Color, rand: int = 0) -> void:
	Fx.text(self, Game.font, Vector2(r.position.x, r.position.y + y), text, gr, farbe, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, rand)


func _stern(p: Vector2, gr: float, w: float) -> void:
	draw_set_transform(p, w, Vector2.ONE)
	draw_texture_rect(STERN, Rect2(-gr * 0.5, -gr * 0.5, gr, gr), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _male_eingabe(r: Rect2) -> void:
	_mitte(r, 66, "Neuer Rekord!", 50, Color("ffd23b"), 10)
	for k in 2:
		_stern(r.position + Vector2(200 if k == 0 else r.size.x - 200, 50), 54.0, sin(_t * 3.0 + k) * 0.25)
	_mitte(r, 104, "%s:  %s Punkte" % [Game.WORLDS[welt].name, Game.zahl(_punkte)], 28, Color.WHITE)
	# Namensfeld
	var f := Rect2(r.position.x + 210, r.position.y + 122, r.size.x - 420, 62)
	draw_style_box(_kasten(Color("fff8e6"), 20), f)
	var strich := "|" if fmod(_t, 1.0) < 0.55 else " "
	if _name == "":
		Fx.text(self, Game.font, Vector2(f.position.x, f.position.y + 43), "Wie heißt du?", 32, Color(0.17, 0.13, 0.38, 0.35), HORIZONTAL_ALIGNMENT_CENTER, f.size.x, 0)
	else:
		var b := _breite(_name, 40)
		var x := f.get_center().x - b * 0.5
		Fx.text(self, Game.font, Vector2(x, f.position.y + 46), _name, 40, Color("2b2160"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		Fx.text(self, Game.font, Vector2(x + b + 2, f.position.y + 44), strich, 36, Color("e8413c"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
	# Tasten
	var y := r.position.y + (204.0 if _tasten.size() > 4 else 230.0)
	for zi in _tasten.size():
		var reihe: Array = _tasten[zi]
		var ges := -LUFT
		for k in reihe:
			ges += k.b + LUFT
		var x := r.get_center().x - ges * 0.5
		for si in reihe.size():
			var k: Dictionary = reihe[si]
			var kr := Rect2(x, y, k.b, FELD.y)
			k.r = kr
			var an := zi == _z and si == _s
			var farbe := Color("4a3c94")
			match k.art:
				"name": farbe = Color("2f8f6a")
				"weg": farbe = Color("9a3f5c")
				"fertig": farbe = Color("3f9a4a")
			if an:
				kr = kr.grow(4.0 + sin(_t * 8.0) * 1.2)
				farbe = Color("ffd23b")
			draw_style_box(_kasten(farbe, 14), kr)
			Fx.text(self, Game.font, Vector2(kr.position.x, kr.get_center().y + 11), k.t, 30 if k.art == "zeichen" else 26, Color("2b2160") if an else Color.WHITE,
					HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, 0)
			x += k.b + LUFT
		y += FELD.y + LUFT + (8.0 if reihe[0].art == "name" or zi == _tasten.size() - 2 else 0.0)
	_mitte(r, r.size.y - 26, "A = wählen     B = löschen     Start = fertig     (Tastatur: einfach tippen)", 21, Color(1, 1, 1, 0.8))


func _male_liste(r: Rect2) -> void:
	var w: Dictionary = Game.WORLDS[welt]
	_mitte(r, 64, "Bestenliste", 48, Color("ffd23b"), 10)
	# Weltname mit Pfeilen und Porträt des Endgegners
	var s := Rect2(r.position.x + 210, r.position.y + 86, r.size.x - 420, 50)
	draw_style_box(_kasten(w.color, 25), s)
	Fx.text(self, Game.font, Vector2(s.position.x, s.position.y + 36), w.name, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.size.x, 7)
	for k in 2:
		var x := s.position.x - 34.0 - sin(_t * 5.0) * 4.0 if k == 0 else s.end.x + 34.0 + sin(_t * 5.0) * 4.0
		var d := -1.0 if k == 0 else 1.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 13 * d, s.get_center().y), Vector2(x - 9 * d, s.get_center().y - 15), Vector2(x - 9 * d, s.get_center().y + 15)]), Color("ffd23b"))
	var liste: Array = Game.bestenliste.get(w.theme, [])
	for i in 5:
		var z := Rect2(r.position.x + 50, r.position.y + 156 + i * 72, r.size.x - 100, 62)
		var da := i < liste.size()
		var farbe := Color(1, 1, 1, 0.13 if da else 0.05)
		if i == _neu:
			farbe = Color(1.0, 0.82, 0.23, 0.38 + 0.14 * sin(_t * 5.0))
		draw_style_box(_kasten(farbe, 18), z)
		var c := Vector2(z.position.x + 38, z.get_center().y)
		draw_circle(c, 23.0, PLATZ_FARBEN[i] if da else Color(1, 1, 1, 0.12), true, -1.0, true)
		Fx.text(self, Game.font, c + Vector2(-23, 11), str(i + 1), 30, Color("2b2160") if da else Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 46, 0)
		if not da:
			Fx.text(self, Game.font, Vector2(z.position.x + 80, z.get_center().y + 10), "noch frei", 26, Color(1, 1, 1, 0.3), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
			continue
		var e: Dictionary = liste[i]
		Fx.text(self, Game.font, Vector2(z.position.x + 80, z.get_center().y + 12), e.name, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		# wer mitgespielt hat
		var fx := z.position.x + 420.0
		for f in e.get("figuren", []):
			_kopf(int(f), Vector2(fx, z.get_center().y))
			fx += 42.0
		Fx.text(self, Game.font, Vector2(z.end.x - 230, z.get_center().y + 12), Game.zahl(e.punkte), 34, Color("ffd23b"), HORIZONTAL_ALIGNMENT_RIGHT, 210, 0)
	_mitte(r, r.size.y - 28, "◀ ▶ = andere Welt     A = zurück", 22, Color(1, 1, 1, 0.8))


func _kopf(slot: int, c: Vector2) -> void:
	var tex := _koepfe[clampi(slot, 0, 3)]
	var z := FigurAnim.bildhoehe(tex, FigurAnim.HELD_SPALTEN, FigurAnim.HELD_BILDER)
	draw_texture_rect_region(tex, Rect2(c - Vector2(25, 24), Vector2(50, 46)), Rect2(Vector2(z * 0.18, z * 0.08), Vector2(z * 0.60, z * 0.55)))
