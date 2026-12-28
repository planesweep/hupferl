extends Node2D
## Die Spielzeit für heute ist um: Alle vier schlafen auf ihrem Hügel, und morgen geht es weiter (siehe spielzeit.gd).

const Fx := preload("res://scripts/fx.gd")
const Figur := preload("res://scripts/figur.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")

const WARTE := 2.0          # erst danach zählen Tasten: Vielleicht springt gerade noch jemand

var _t := 0.0
var _helden: Array[Node2D] = []
var _sterne: Array = []


func _ready() -> void:
	Sfx.stop_music()
	Sfx.play("life", 0.6, -6.0)
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 25
	for i in 90:
		_sterne.append([Vector2(zufall.randf(), zufall.randf() * 0.72), zufall.randf_range(0.8, 2.4), zufall.randf() * TAU])
	for i in 4:
		var f := Figur.new(i)
		f.tuchfarbe(Game.PLAYER_COLORS[i])
		f.anim = "blinzeln"
		f.zeige(4)          # Augen zu
		add_child(f)
		_helden.append(f)


func _process(delta: float) -> void:
	_t += delta
	var vp := get_viewport_rect().size
	for i in _helden.size():
		var x := (i - 1.5) * 150.0
		var atem := sin(_t * 1.5 + i * 0.9)
		_helden[i].position = Vector2(vp.x * 0.5 + x, _huegel(x, vp) + 5.0)
		_helden[i].scale = Vector2(1.80 - 0.018 * atem, 1.80 + 0.030 * atem)
		_helden[i].rotation = [0.10, -0.09, 0.09, -0.10][i] + 0.012 * atem
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _t < WARTE:
		return
	var weg: bool = event is InputEventJoypadButton and event.pressed
	if event is InputEventKey and event.pressed and not event.echo and event.keycode != KEY_F11:
		weg = event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_BACKSPACE, KEY_MENU]
	if weg:
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _t > WARTE:
		get_tree().quit()


func _huegel(x: float, vp: Vector2) -> float:
	return vp.y - 128.0 + x * x * 0.00034


func _draw() -> void:
	var font: Font = Game.font
	var vp := get_viewport_rect().size
	var oben := Color("171247")
	var unten := Color("6a4a9c")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(vp.x, 0), vp, Vector2(0, vp.y)]), PackedColorArray([oben, oben, unten, unten]))
	for s in _sterne:
		draw_circle(s[0] * vp, s[1], Color(1, 0.97, 0.82, 0.45 + 0.45 * sin(_t * 1.3 + s[2])), true, -1.0, true)
	# Mond
	var mond := Vector2(vp.x - 190.0, 150.0)
	for k in 5:
		draw_circle(mond, 76.0 + k * 20.0, Color(1, 0.95, 0.7, 0.05), true, -1.0, true)
	draw_circle(mond, 68.0, Color("ffeeb0"), true, -1.0, true)
	for f in [[Vector2(-22, -18), 13.0], [Vector2(20, 14), 17.0], [Vector2(-12, 28), 8.0], [Vector2(26, -26), 7.0]]:
		draw_circle(mond + f[0], f[1], Color("f3d98a"), true, -1.0, true)
	# Hügel
	var rand := PackedVector2Array()
	for i in 65:
		var x := vp.x * (i / 64.0 - 0.5)
		rand.append(Vector2(vp.x * 0.5 + x, _huegel(x, vp)))
	var flaeche := rand.duplicate()
	flaeche.append(Vector2(vp.x, vp.y + 900.0))      # weit unter dem Rand: Auf breiten Bildern fällt der Hügel tief ab
	flaeche.append(Vector2(0, vp.y + 900.0))
	draw_colored_polygon(flaeche, Color("2c5a4e"))
	draw_polyline(rand, Color("4b8a68"), 7.0, true)
	# Zzz
	for i in _helden.size():
		for k in 3:
			var weg := fposmod(_t * 0.28 + k / 3.0 + i * 0.21, 1.0)
			var p := _helden[i].position + Vector2(34.0 + 28.0 * weg + 6.0 * sin(weg * 9.0 + i), -136.0 - 84.0 * weg)
			Fx.text(self, font, p, "z" if k else "Z", int(18.0 + 16.0 * weg), Color(1, 1, 1, sin(weg * PI) * 0.9), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	Fx.text(self, font, Vector2(0, 150), "Schluss für heute!", 78, Color("ffd23b"), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 14)
	var minuten := roundi(Game.spielzeit.grenze / 60.0)
	Fx.text(self, font, Vector2(0, 214), "Ihr habt heute %d Minuten gespielt. Jetzt sind alle müde." % minuten, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	var i: int = Game.spielzeit.offenes_level()
	Fx.text(self, font, Vector2(0, 258), "Morgen geht es weiter!" if i < 0 else "Morgen geht es %s an der letzten Fahne weiter!" % ("im Klangland" if Game.levels[i].geheim else "in Level " + Game.levels[i].label),
			30, Color("fff2b0"), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	if _t > WARTE:
		Fx.text(self, font, Vector2(0, vp.y - 34), "A = Spiel beenden", 26, Color(1, 1, 1, 0.7 + 0.3 * sin(_t * 3.0)), HORIZONTAL_ALIGNMENT_CENTER, vp.x)
