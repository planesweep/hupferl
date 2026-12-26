extends "res://scripts/geheim/raum.gd"
## Wolkenwelt: Opa Grumpel wohnt in einem Haus, das an Luftballons hängt. Ballons platzen lassen bringt Münzen,
## aber zu viele, und das Haus sinkt. Dann hilft nur noch: unter dem Haus pupsen, bis genug Pupsballons dran sind.
##   1 = Haus   2 = Schild

const EINHEIT := 84.0
const BALLONS := 14
const LANDET := 4                 # mit so wenigen Ballons steht das Haus auf dem Boden
const HOCH := 175.0               # so hoch schwebt es mit allen Ballons
const FARBEN := [Color("ff5a6e"), Color("ffc83a"), Color("4fc3f7"), Color("ff8ad0"), Color("ff9a3c"), Color("9d7bf0")]
const PUPSGRUEN := Color("b7dc3a")
const PORTRAIT := preload("res://art/figuren/portraits.png")
const BRILLE := preload("res://art/figuren/zubehoer_opabrille.png")

var _haus: Node2D
var _brett: AnimatableBody2D
var _fenster: Node2D
var _schnur: Node2D
var _ballons: Array[Dictionary] = []     # {bild, platz, alter}
var _hoehe := HOCH
var _geplatzt := 0
var _gelandet := false
var _gesagt := 0.0
var _hinweis := 0.0


func baue() -> void:
	_haus = Node2D.new()
	_haus.position = ort("1") + Vector2(0, -HOCH)
	add_child(_haus)
	_schnur = Node2D.new()
	_schnur.draw.connect(_male_schnur)
	_haus.add_child(_schnur)
	requisite("haus", Vector2.ZERO, EINHEIT, 1, _haus)
	_fenster = Node2D.new()
	_fenster.z_index = 1
	_fenster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_fenster.draw.connect(_male_opa)
	_haus.add_child(_fenster)
	# auf der Veranda kann man mitfahren
	_brett = AnimatableBody2D.new()
	_brett.collision_layer = 1
	_brett.collision_mask = 0
	_brett.sync_to_physics = false
	_brett.add_to_group("oneway")
	add_child(_brett)
	m._add_rect(_brett, Rect2(-1.22 * EINHEIT, 0, 2.44 * EINHEIT, 14), true)
	schild(ort("2"), "Luftschloss Grumpel\nBitte KEINE Ballons\nplatzen lassen!")
	for i in BALLONS:
		_blase_auf(FARBEN[i % FARBEN.size()], false)


func betreten() -> void:
	_gesagt = 1.0
	_hinweis = 0.0


func tick(delta: float) -> void:
	_gesagt = maxf(0.0, _gesagt - delta)
	if _gesagt <= 0.0 and _hinweis <= 0.0 and _geplatzt == 0 and not geschafft:
		_hinweis = 12.0
		_sagt("Habt ihr geklingelt?\nSeid ihr Pfadfinder?", 4.0)
	_hinweis = maxf(0.0, _hinweis - delta)
	# Höhe folgt den Ballons
	var n := _ballons.size()
	var ziel := HOCH * clampf((n - LANDET) / float(BALLONS - LANDET), 0.0, 1.08)
	_hoehe = move_toward(_hoehe, ziel, delta * (70.0 if ziel < _hoehe else 95.0))
	var wippen := sin(t * 1.4) * 5.0 * clampf(_hoehe / 40.0, 0.0, 1.0)
	_haus.position = ort("1") + Vector2(sin(t * 0.7) * 6.0 * clampf(_hoehe / 40.0, 0.0, 1.0), -_hoehe + wippen - 2.0)
	_haus.rotation = sin(t * 0.9) * 0.018
	_brett.position = _haus.position + Vector2(0, -0.10 * EINHEIT)
	if _hoehe <= 0.5 and not _gelandet:
		_gelandet = true
		Sfx.play("shake", 0.8, -4.0)
		Effekte.staub(self, ort("1"), 1.4)
		m.camera.shake(5.0, 0.3)
		_sagt("Na toll. Und wer pustet\ndie jetzt wieder auf?", 3.6)
		_hinweis = 4.0
	elif _gelandet and _hinweis <= 0.0 and n <= LANDET:
		_hinweis = 6.0
		_sagt("Grrr ... dann PUPST eben\nneben meinem Haus!", 4.0)
	_schwebe(delta)
	_schnur.queue_redraw()
	_fenster.queue_redraw()


func _schwebe(delta: float) -> void:
	for b in _ballons.duplicate():
		b.alter += delta
		var s: Sprite2D = b.bild
		var auf := minf(1.0, b.alter * 1.6)
		s.position = Vector2(0, -2.6 * EINHEIT).lerp(b.platz + Vector2(sin(t * 1.7 + b.platz.x) * 5.0, sin(t * 2.1 + b.platz.y) * 4.0), auf)
		s.rotation = b.platz.x * 0.0022 + sin(t * 1.3 + b.platz.y) * 0.05
		s.scale = Vector2.ONE * float(b.gross) * auf
		if b.alter < 1.0:
			continue
		for p in m.players:
			if p.is_normal() and (p.global_position + Vector2(0, -30)).distance_to(s.global_position + Vector2(0, -4)) < 46.0:
				_platze(b, p)
				break


func _platze(b: Dictionary, p: Node2D) -> void:
	var wo: Vector2 = b.bild.global_position
	_ballons.erase(b)
	b.bild.queue_free()
	_geplatzt += 1
	Sfx.play("pop", randf_range(1.0, 1.4))
	Fx.burst(self, wo, b.farbe, 12, 260.0, 7.0, 500.0, 0.5)
	Effekte.ring(self, wo, Color(1, 1, 1, 0.8), 60.0)
	if b.pups:
		# in Pupsballons ist, was drin ist
		Sfx.pups("lang", 1.0, -2.0)
		Pups.wolke(self, wo, Vector2(0, 1), 0.9)
	else:
		Game.add_coins(2)
		Fx.zahl(self, wo + Vector2(0, -20), "+2", Color("ffd23b"), 24)
	p.velocity.y = minf(p.velocity.y, -420.0)
	match _ballons.size():
		11: _sagt("He! MEINE Ballons!", 2.4)
		8: _sagt("Finger weg! Ich will doch\nzum Wasserfall!", 3.0)
		6: _sagt("Hilfe! Wir siiiinken!", 2.6)


func gepupst(wer: Node) -> void:
	var weg: Vector2 = wer.global_position - ort("1")
	if absf(weg.x) > 330.0 or _ballons.size() >= BALLONS:
		return
	for i in 3:
		if _ballons.size() < BALLONS:
			_blase_auf(PUPSGRUEN, true)
	Sfx.play("spring", 1.5, -8.0)
	if _gelandet and _ballons.size() >= BALLONS - 2:
		_gelandet = false
		jubel(_haus.position + Vector2(0, -260), "ABFLUG!")
		_sagt("Juhuuu! Das Abenteuer\nwartet! Puh, stinkt das.", 4.5)
	elif not spricht(_haus):
		_sagt("Igitt! ... Aber es hilft!\nWeiter so!", 2.6)


func _blase_auf(farbe: Color, pups: bool) -> void:
	# freien Platz in der Traube suchen
	var platz := Vector2.ZERO
	for i in BALLONS:
		var reihe := 0 if i < 4 else (1 if i < 9 else 2)
		var k: int = [i, i - 4, i - 9][reihe]
		var breit: int = [4, 5, 5][reihe]
		platz = Vector2((k - (breit - 1) * 0.5) * 52.0, -4.05 * EINHEIT - reihe * 50.0 + absf(k - (breit - 1) * 0.5) * 12.0)
		if not _ballons.any(func(b: Dictionary) -> bool: return b.platz == platz):
			break
	var s := requisite("ballon", Vector2.ZERO, 46.0, 0, _haus)
	s.self_modulate = farbe
	_ballons.append({"bild": s, "platz": platz, "alter": 0.0 if pups else 9.0, "gross": s.scale.x, "farbe": farbe, "pups": pups})


func _sagt(text: String, dauer: float) -> void:
	sagt(_haus, text, dauer, EINHEIT * 2.45)
	Sfx.papa("sauer", "kid", 0.6, -6.0)


func _male_schnur() -> void:
	var kamin := Vector2(0.62, -2.35) * EINHEIT
	for b in _ballons:
		_schnur.draw_line(kamin, b.bild.position + Vector2(0, 24), Color(1, 1, 1, 0.75), 1.6, true)


## Opa schaut aus dem Fenster: Ausschnitt aus dem Porträt, Brille und Schnauzer davor
func _male_opa() -> void:
	var feld := Rect2(Vector2(-0.79, -1.10) * EINHEIT, Vector2(0.82, 0.64) * EINHEIT)
	var kopf := Rect2(feld.get_center() + Vector2(-0.52, -0.47 + 0.02 * sin(t * 2.0)) * EINHEIT, Vector2(1.04, 1.04) * EINHEIT)
	_male_teil(PORTRAIT, Rect2(0, 0, 256, 256), kopf, feld)
	var g := Vector2(320, 256) / 256.0 * 0.60 * EINHEIT
	_male_teil(BRILLE, Rect2(Vector2.ZERO, BRILLE.get_size()), Rect2(kopf.position + Vector2(0.50, 0.52) * kopf.size - g * 0.5, g), feld)


func _male_teil(bild: Texture2D, von: Rect2, ziel: Rect2, feld: Rect2) -> void:
	var r := ziel.intersection(feld)
	if r.has_area():
		_fenster.draw_texture_rect_region(bild, r, Rect2(von.position + (r.position - ziel.position) / ziel.size * von.size, r.size / ziel.size * von.size))
