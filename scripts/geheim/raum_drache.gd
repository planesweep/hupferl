extends "res://scripts/geheim/raum.gd"
## Drachenwelt: Im Drachenhort steht ein alter Spielautomat. Münze hinein, und plötzlich ist alles aus dicken Klötzchen
## in 16 Farben und piepst. Am Ende des kleinen Retro-Levels wartet die Prinzessin ... mit schlechten Nachrichten zur Pizza.
##   1 = Automat   2 = Schild   3 = Prinzessin   4 = Goldhaufen   5 = Lichter

const PIXEL := preload("res://shaders/geheim/pixel.gdshader")
const KRONE := preload("res://art/figuren/zubehoer_krone.png")
## Welche Töne der Automat austauscht (sounds/geheim/chip_<...>.wav, gerechnet von tools/chip_toene.py)
const PIEPSER := {"jump": "jump", "coin": "coin", "bump": "bump", "stomp": "stomp", "break": "break", "spring": "spring", "powerup": "star", "star": "star",
		"boing": "bump", "pop": "coin", "flap": "jump", "pups1": "pups", "pups2": "pups", "pups3": "pups", "pups4": "pups", "pups5": "pups", "pups6": "pups"}

var retro := false
var _an := 0.0
var _brille: ColorRect
var _taster := Taster.new()
var _pfeil: Node2D
var _prinzessin: Figur
var _toene := {}
var _angesprochen := 0.0
var _dank := 0.0


func baue() -> void:
	var lichter: Array[Vector4] = []
	for f in g.marken["5"]:
		lichter.append(Vector4(f.x, f.y - 60.0, 260.0, 0.85))
	lichter.resize(6)
	hintergrund("res://shaders/geheim/hoehle.gdshader", {"lichter": lichter, "farbe": Vector3(0.38, 0.36, 0.60), "schatten": Vector3(0.13, 0.09, 0.28),
			"licht_farbe": Vector3(1.0, 0.80, 0.42), "glitzern": 1.0})
	for i in g.marken["4"].size():
		requisite("gold", ort("4", i) + Vector2(0, 10), 88.0 if i % 2 == 0 else 62.0, 0)
	requisite("automat", ort("1"), 66.0, 1)
	schild(ort("2"), "1 Spiel = 1 Münze\nPixel gehen aufs Haus.")
	_taster.ort = ort("1")
	_taster.weit = 62.0
	_pfeil = Node2D.new()
	_pfeil.position = ort("1") + Vector2(0, -236)
	_pfeil.z_index = 6
	_pfeil.draw.connect(func() -> void: Tuer.pfeil(_pfeil, Vector2(0, sin(t * 4.0) * 4.0), 1.0, "Münze einwerfen"))
	add_child(_pfeil)
	_prinzessin = bewohner("maus", ort("3"), 1.0, Color("ff6fb5"))
	_prinzessin.scale.x = -1.0
	var krone := Sprite2D.new()
	krone.texture = KRONE
	krone.scale = Vector2.ONE * 34.0 / KRONE.get_width()
	krone.position = Vector2(4, -74)
	_prinzessin.add_child(krone)
	var ebene := CanvasLayer.new()
	ebene.layer = 6
	add_child(ebene)
	_brille = ColorRect.new()
	_brille.set_anchors_preset(Control.PRESET_FULL_RECT)
	_brille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brille.material = ShaderMaterial.new()
	_brille.material.shader = PIXEL
	_brille.material.set_shader_parameter("linear_raum", get_viewport().use_hdr_2d and RenderingServer.get_rendering_device() != null)
	_brille.visible = false
	ebene.add_child(_brille)


func betreten() -> void:
	_angesprochen = 0.0
	_dank = 0.0


func verlassen() -> void:
	schalte(false)


func _exit_tree() -> void:
	_piepsen(false)


func tick(delta: float) -> void:
	bewege(_prinzessin, delta)
	_pfeil.visible = _taster.bereit()
	_pfeil.queue_redraw()
	if _taster.tick(delta, m):
		if not retro and Game.coins > 0:
			Game.coins -= 1
			m.hud.toast("Bitte Brille putzen ... ach nein, das gehört so.", Color("ffd23b"))
		elif not retro:
			m.hud.toast("Keine Münze? Dann eben ein Freispiel!", Color("ffd23b"))
		schalte(not retro)
	if retro:
		_an = minf(1.0, _an + delta * 1.4)
		_brille.material.set_shader_parameter("an", _an)
	_angesprochen = maxf(0.0, _angesprochen - delta)
	_dank = maxf(0.0, _dank - delta)
	if _dank > 0.0 and _dank < 3.4 and not _prinzessin.has_meta("pizza"):
		_prinzessin.set_meta("pizza", true)
		sagt(_prinzessin, "Aber die Pizza ist in\neinem anderen Schloss!", 5.0, 116.0)
		Sfx.play("bump", 0.8)
	if _angesprochen <= 0.0 and bei(ort("3"), 190.0, 200.0):
		_angesprochen = 9.0
		_prinzessin.spiele("winken")
		if retro:
			_dank = 6.0
			_prinzessin.remove_meta("pizza")
			sagt(_prinzessin, "Danke, ihr Helden!", 2.4, 116.0)
			jubel(ort("3") + Vector2(0, -90), "GEWONNEN!")
		else:
			sagt(_prinzessin, "Ohne Klötzchen bin ich nur\neine Maus. Wirf eine Münze ein!", 4.5, 116.0)


## Klötzchen und Piepser an oder aus
func schalte(an: bool) -> void:
	if retro == an:
		return
	retro = an
	_an = 0.0
	_brille.visible = an
	_brille.material.set_shader_parameter("fenster", get_viewport_rect().size)
	_brille.material.set_shader_parameter("an", 0.0)
	_piepsen(an)
	Sfx.play("coin", 0.8)
	Sfx.play_music("geheim/chip" if an else m.music_track)


## Tauscht die Töne aus und merkt sich die alten
func _piepsen(an: bool) -> void:
	if an and _toene.is_empty():
		for n in PIEPSER:
			if Sfx._streams.has(n):
				_toene[n] = Sfx._streams[n]
				Sfx._streams[n] = load("res://sounds/geheim/chip_%s.wav" % PIEPSER[n])
	elif not an:
		for n in _toene:
			Sfx._streams[n] = _toene[n]
		_toene.clear()
