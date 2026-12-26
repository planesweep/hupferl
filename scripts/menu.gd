extends Control
## Einfaches Menü (Pause, Game Over, Beenden?). Steuerbar mit jedem Controller, Tastatur und Fire-TV-Fernbedienung.

const Fx := preload("res://scripts/fx.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const STERN := preload("res://art/figuren/zubehoer_stern.png")
const Schummeln := preload("res://scripts/schummeln.gd")

var sel := 0
var _title := ""
var _items: Array = []
var _hints: Array = []
var _callback: Callable
var _cancelable := true
var _stick_ready := true
var _t := 0.0
var _koepfe: Array[Texture2D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for n in FigurAnim.HELD_NAMEN:
		_koepfe.append(FigurAnim.bogen(n))


## Öffnet das Menü. callback bekommt den Index der Auswahl (bei Abbrechen: -1).
func open_menu(title: String, items: Array, callback: Callable, cancelable: bool = true, hints: Array = []) -> void:
	_title = title
	_items = items
	_hints = hints
	_callback = callback
	_cancelable = cancelable
	sel = 0
	visible = true
	get_tree().paused = true
	Sfx.play("bump", 1.4, -6.0)


func close() -> void:
	visible = false
	get_tree().paused = false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var code := Schummeln.eingabe(event, false) if _cancelable else ""
	if code != "":
		get_viewport().set_input_as_handled()
		if code == "zettel":
			Schummeln.zettel(self)
		return
	var up := false
	var down := false
	var ok := false
	var back := false
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: up = true
			JOY_BUTTON_DPAD_DOWN: down = true
			JOY_BUTTON_A: ok = true
			JOY_BUTTON_B, JOY_BUTTON_START: back = true
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_Y:
		if absf(event.axis_value) < 0.3:
			_stick_ready = true
		elif _stick_ready:
			_stick_ready = false
			up = event.axis_value < 0.0
			down = event.axis_value > 0.0
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W: up = true
			KEY_DOWN, KEY_S: down = true
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: ok = true
			KEY_ESCAPE, KEY_P, KEY_MENU, KEY_BACKSPACE: back = true
	else:
		return
	if up or down or ok or back:
		get_viewport().set_input_as_handled()
	if up:
		sel = (sel - 1 + _items.size()) % _items.size()
		Sfx.play("bump", 1.6, -8.0)
	elif down:
		sel = (sel + 1) % _items.size()
		Sfx.play("bump", 1.6, -8.0)
	elif back and _cancelable:
		close()
		if _callback.is_valid():
			_callback.call(-1)
	elif ok:
		var cb := _callback
		var i := sel
		close()
		if cb.is_valid():
			cb.call(i)


## Für die Fire-TV-Zurück-Taste
func cancel() -> void:
	if visible and _cancelable:
		close()
		if _callback.is_valid():
			_callback.call(-1)


func _draw() -> void:
	var font: Font = Game.font
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.08, 0.05, 0.2, 0.6))
	var w := 600.0
	var zeile := minf(70.0, 400.0 / _items.size())      # viele Einträge rücken zusammen
	var h := 150.0 + _items.size() * zeile + _hints.size() * 32.0 + 30.0
	# etwas tiefer als die Mitte, damit die Köpfe über dem Rand Platz haben
	var r := Rect2(vp.x * 0.5 - w * 0.5, minf(vp.y * 0.5 - h * 0.5 + 42.0, vp.y - h - 10.0), w, h)
	_gucker(r)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2b2160")
	sb.corner_detail = 14
	sb.shadow_color = Color(0.05, 0.02, 0.15, 0.5)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 6)
	sb.border_color = Color("ffd23b")
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(28)
	draw_style_box(sb, r)
	Fx.text(self, font, Vector2(r.position.x, r.position.y + 78), _title, mini(54, int(54.0 * (w - 60.0) / font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x)), Color("ffd23b"), HORIZONTAL_ALIGNMENT_CENTER, w, 10)
	for i in _items.size():
		var y := r.position.y + 150.0 + i * zeile
		var selected := i == sel
		if selected:
			var hl := StyleBoxFlat.new()
			hl.bg_color = Color("ffd23b")
			hl.set_corner_radius_all(22)
			draw_style_box(hl, Rect2(r.position.x + 40, y - 11 - minf(27.0, zeile * 0.48), w - 80, minf(54.0, zeile * 0.96)))
			draw_set_transform(Vector2(r.position.x + 74, y - 11), sin(_t * 3.0) * 0.3, Vector2.ONE)
			draw_texture_rect(STERN, Rect2(-27, -27, 54, 54), false)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		Fx.text(self, font, Vector2(r.position.x, y), _items[i], 34 if zeile > 60.0 else 29,
				Color("2b2160") if selected else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, w, 0 if selected else 6)
	var hy := r.position.y + 150.0 + _items.size() * zeile + 6.0
	for line in _hints:
		Fx.text(self, font, Vector2(r.position.x, hy), line, 22, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, w, 0)
		hy += 32.0


## Die Mitspieler schauen neugierig über den Rand des Menüs
func _gucker(r: Rect2) -> void:
	for k in 4:
		var hoch := 98.0 + 9.0 * sin(_t * 2.0 + k * 1.7)
		var bild: int = FigurAnim.HELD["stehen"].start
		if fmod(_t + k * 0.8, 3.1) < 0.15:
			bild = FigurAnim.HELD["blinzeln"].start + 4
		elif int(_t * 0.4) % 4 == k:
			bild = FigurAnim.HELD["winken"].start + int(_t * 12.0) % 12
		var tex := _koepfe[k]
		var z := FigurAnim.bildhoehe(tex, FigurAnim.HELD_SPALTEN, FigurAnim.HELD_BILDER)
		var ecke := Vector2((bild % FigurAnim.HELD_SPALTEN) * z, (bild / FigurAnim.HELD_SPALTEN) * z)
		var x := r.position.x + r.size.x * (0.17 + 0.22 * k)
		draw_texture_rect_region(tex, Rect2(x - 80.0, r.position.y - hoch, 160, 160), Rect2(ecke, Vector2(z, z)))
