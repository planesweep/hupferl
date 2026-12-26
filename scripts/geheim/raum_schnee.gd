extends "res://scripts/geheim/raum.gd"
## Schneewelt: Ein Schneemann liegt im Liegestuhl und wartet auf den Sommer. Erst eincremen (3-mal auf die Tube hüpfen), dann den
## Sommer-Knopf drücken: Die Sonne geht auf und es gibt Eis für alle. Hinten ist blankes Eis zum Rutschen ("Ich lass jetzt los!").
##   1 = Liegestuhl   2 = Sonnencreme   3 = Badeschild   4 = Sommer-Knopf   5 = Knopf-Schild   6 = Eisbahn von / bis

const Bogen := preload("res://art/gegner/bogen.gd")
const GegnerBild := preload("res://art/gegner/snowman.png")
const EIS := preload("res://shaders/geheim/eis.gdshader")
const SOMMER_ZEIT := 16.0
const CREME_SAGT := ["Uh! Ist das kalt!\nHerrlich!", "Den Rücken bitte auch!", "Lichtschutzfaktor 500!\nJetzt macht den Sommer an!"]

var _mann: Sprite2D
var _brille: Sprite2D
var _creme: Sprite2D
var _knopf: Sprite2D
var _sonne: Sprite2D
var _schein: Sprite2D
var _tupfer := 0
var _druck := 0.0            # Tube wird gequetscht
var _knopf_t := 0.0
var _drauf := false         # steht noch auf dem Knopf
var _sommer := 0.0
var _eis: Array[Sprite2D] = []
var _tempo := {}             # Spieler -> Tempo im letzten Bild (Rutschen)
var _rutsch_text := 0.0
var _gegruesst := false


func baue() -> void:
	var hier := ort("1")
	requisite("schirm", hier + Vector2(-62, 0), 78.0, 0)
	requisite("liege", hier, 74.0, 1)
	var d: Dictionary = Bogen.ARTEN.snowman
	_mann = Sprite2D.new()
	_mann.texture = GegnerBild
	_mann.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mann.hframes = d.sp
	_mann.vframes = ceili(Bogen.bilder("snowman") / float(d.sp))
	_mann.scale = Vector2.ONE * 0.36
	_mann.position = hier + Vector2(-4, -78)
	_mann.rotation = -0.34
	_mann.z_index = 2
	add_child(_mann)
	_brille = requisite("sonnenbrille", Vector2(22, -36), 88.0, 0, _mann)
	_brille.visible = false
	_creme = requisite("creme", ort("2"), 60.0, 2)
	schild(ort("3"), "Freibad Nordpol\nWasser: gefroren\nLaune: super")
	_knopf = requisite("knopfrot", ort("4"), 62.0, 2)
	schild(ort("5"), "SOMMER\nan / aus")
	var von := ort("6", 0).x - 24.0
	var bis := ort("6", 1).x + 24.0
	var eis := ColorRect.new()
	eis.position = Vector2(von, ort("6").y - 3.0)
	eis.size = Vector2(bis - von, 20.0)
	eis.z_index = 1
	eis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eis.material = ShaderMaterial.new()
	eis.material.shader = EIS
	eis.material.set_shader_parameter("groesse", eis.size)
	eis.material.set_shader_parameter("linear_raum", get_viewport().use_hdr_2d and RenderingServer.get_rendering_device() != null)
	add_child(eis)
	_schein = Sprite2D.new()
	_schein.texture = Effekte.bild("schein")
	_schein.material = Effekte.plus()
	_schein.scale = Vector2(20, 20)
	_schein.modulate = Color(1.0, 0.72, 0.25, 0.0)
	_schein.z_index = -3
	add_child(_schein)
	_sonne = requisite("sonne", Vector2.ZERO, 82.0, -2)
	_sonne.visible = false


func betreten() -> void:
	_gegruesst = false
	_tempo.clear()


func verlassen() -> void:
	_sommer = 0.0
	_zeige_sommer(0.0)
	_raeume_eis()


func tick(delta: float) -> void:
	if not _gegruesst and t > 0.8:
		_gegruesst = true
		sagt(_mann, "Ich LIEBE den Sommer!\nCremt ihr mich ein?", 5.0, 74.0)
	_mann.frame = Bogen.start("snowman", "lauf") + int(t * (12.0 if _sommer > 0.0 else 5.0)) % 12
	_mann.rotation = -0.34 + sin(t * (7.0 if _sommer > 0.0 else 1.6)) * (0.10 if _sommer > 0.0 else 0.03)
	_tube(delta)
	_schalter(delta)
	_rutschen(delta)
	if _sommer > 0.0:
		_sommer -= delta
		_zeige_sommer(minf(1.0, minf((SOMMER_ZEIT - _sommer) * 0.8, _sommer * 0.8)))
		_schlecke()
		if _sommer <= 0.0:
			_raeume_eis()
			sagt(_mann, "Und nächstes Jahr wieder!", 3.0, 74.0)


## Auf die Tube hüpfen: Creme spritzt im Bogen zum Schneemann, die Tube wirft einen wieder hoch
func _tube(delta: float) -> void:
	_druck = move_toward(_druck, 0.0, delta * 3.0)
	_creme.scale = Vector2(1.0 + 0.30 * _druck, 1.0 - 0.45 * _druck) * _grund(_creme, "creme", 60.0)
	var p: Node2D = landet_auf(ort("2") + Vector2(0, -92), 70.0)
	if p == null or _druck > 0.5:
		return
	_druck = 1.0
	p.velocity.y = -760.0
	p.visual.squash(0.75, 1.3)
	Sfx.pups("kurz", 1.5, -3.0)
	var weg := ort("1") - ort("2")
	Effekte.teilchen(self, ort("2") + Vector2(-10, -16), Color(1, 1, 0.97, 1), {"n": 12, "tempo": 430.0, "groesse": 24.0, "zeit": 0.75, "schwere": 900.0,
			"richtung": Vector2(signf(weg.x), -1.1).normalized(), "faecher": 14.0, "ende": 0.8})
	_tupfer += 1
	if _tupfer <= CREME_SAGT.size():
		sagt(_mann, CREME_SAGT[_tupfer - 1], 3.4, 74.0)
		Effekte.funkeln(self, _mann.global_position, Color(1.4, 1.4, 1.5), 8)
	elif _tupfer % 4 == 0:
		sagt(_mann, "Noch weißer als weiß\ngeht nicht!", 2.6, 74.0)
	if _tupfer == 3:
		_brille.visible = true
		var ziel := _brille.position
		_brille.position = ziel + Vector2(0, -420)
		create_tween().tween_property(_brille, "position", ziel, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _schalter(delta: float) -> void:
	_knopf_t = maxf(0.0, _knopf_t - delta)
	var vorher := _drauf
	_drauf = bei(ort("4"), 76.0, 56.0) != null
	_knopf.frame = 1 if _drauf or _knopf_t > 0.0 else 0
	if _knopf_t > 0.0 or not _drauf or vorher:
		return
	_knopf_t = 1.0
	Sfx.play("bump", 0.8)
	if _tupfer < 3:
		sagt(_mann, "HALT! Erst eincremen!\nSonst werde ich eine Pfütze!", 3.6, 74.0)
		Sfx.play("powerdown", 1.3, -8.0)
	elif _sommer <= 0.0:
		_sommer = SOMMER_ZEIT
		_sonne.visible = true
		sagt(_mann, "SOOOMMER!\nEndlich Sommer!", 5.0, 74.0)
		m.hud.flash()
		_stelle_eis()
		jubel(ort("4") + Vector2(0, -80), "SOMMER!")


func _zeige_sommer(da: float) -> void:
	var r: Rect2 = m.camera.view_rect()
	var auf := Vector2(r.position.x + r.size.x * 0.70, r.position.y + r.size.y * lerpf(1.05, 0.30, smoothstep(0.0, 1.0, da)))
	_sonne.global_position = auf
	_sonne.rotation = sin(t * 0.8) * 0.12
	_sonne.visible = da > 0.0
	_schein.global_position = auf
	_schein.modulate.a = 0.55 * da


## Eistüten wachsen aus dem Schnee
func _stelle_eis() -> void:
	_raeume_eis()
	for i in 7:
		var x: float = lerpf(ort("1").x + 40.0, ort("5").x + 190.0, i / 6.0)
		var s := requisite("eis", Vector2(x, ort("4").y + 4.0), 28.0, 3)
		var g0 := s.scale
		s.scale = Vector2.ZERO
		create_tween().tween_property(s, "scale", g0, 0.5).set_delay(0.3 + i * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_eis.append(s)


func _schlecke() -> void:
	for s in _eis.duplicate():
		if s.scale.x > 0.02 and bei(s.position, 44.0, 70.0):
			_eis.erase(s)
			s.queue_free()
			Game.add_coins(2)
			Sfx.play("coin", 1.3)
			Fx.zahl(self, s.position + Vector2(0, -70), "Schleck!", Color("ff9ecb"), 24)
			Effekte.funkeln(self, s.position + Vector2(0, -40), Color(1.6, 1.0, 1.3), 8)


func _raeume_eis() -> void:
	for s in _eis:
		s.queue_free()
	_eis.clear()


## Blankes Eis: Bremsen und Anfahren dauern ewig
func _rutschen(delta: float) -> void:
	_rutsch_text = maxf(0.0, _rutsch_text - delta)
	for p in m.players:
		var v: float = p.velocity.x
		var drauf: bool = p.is_normal() and p.is_on_floor() and p.global_position.x > ort("6", 0).x - 20.0 and p.global_position.x < ort("6", 1).x + 20.0 \
				and p.global_position.y > ort("6").y - 12.0
		if drauf and not p.is_on_wall():
			var alt: float = _tempo.get(p, v)
			v = clampf(alt + (v - alt) * 0.10 + signf(alt) * 40.0 * delta, -470.0, 470.0)
			p.velocity.x = v
			if absf(v) > 190.0 and _rutsch_text <= 0.0:
				_rutsch_text = 9.0
				sagt(p, "Ich lass jetzt loooos!", 2.4, 84.0)
				Sfx.play("wonder", 1.5, -10.0)
			if absf(v) > 120.0 and randf() < 0.25:
				Effekte.funkeln(self, p.global_position, Color(0.9, 1.3, 1.6), 1, 60.0, 18.0)
		_tempo[p] = v


func _grund(s: Sprite2D, name_: String, einheit: float) -> float:
	return FigurAnim.ZUBEHOER[name_].hoehe * einheit / (s.texture.get_height() / float(s.vframes))
