extends "res://scripts/geheim/raum.gd"
## Wiesenwelt: die Höhle des alten Hasen. "Es ist gefährlich, allein zu gehen!" Er schenkt allen eine Pupsbohne.
## Im Stein steckt ein Schwert, das nur herauskommt, wenn ALLE fast gleichzeitig pupsen. Es ist die EXCALIBÜRSTE.
##   1 = Hase   2 = Stein   3 = Podest mit Bohne   4 = Schild   5 = Fackeln

const GEMEINSAM := 2.2       # so viele Sekunden haben alle Zeit zum Mitpupsen
const BOHNE_NEU := 9.0

var _hase: Figur
var _stein: Sprite2D
var _schwert: Sprite2D
var _bohne: Sprite2D
var _feuer: Array[Sprite2D] = []
var _bohne_weg := 0.0
var _pups := {}              # wer -> wann zuletzt
var _wackel := 0.0
var _gezogen := 0.0          # 0 = steckt, 1 = heraus
var _held: Node2D
var _held_t := 0.0
var _gezogen_hinweis := 0.0
var _rede := 0


func baue() -> void:
	var lichter: Array[Vector4] = []
	for f in g.marken["5"]:
		requisite("fackel", f, 54.0, 0)
		_feuer.append(_flamme(f + Vector2(0, -44)))
		lichter.append(Vector4(f.x, f.y - 50.0, 250.0, 1.0))
	lichter.append(Vector4(ort("2").x, ort("2").y - 130.0, 190.0, 0.5))
	lichter.resize(6)
	hintergrund("res://shaders/geheim/hoehle.gdshader", {"lichter": lichter})
	_hase = bewohner("hase", ort("1"), 1.0, Color("8a63c8"))
	# der Bart liegt auf dem Bild wie im Studio
	var bart := requisite("bart", Vector2(0, 1), Figur.EINHEIT, 0, _hase)
	bart.position = Vector2(0, 1)
	requisite("sockel", ort("3"), 46.0)
	_bohne = requisite("bohne", ort("3") + Vector2(0, -82), 22.0, 2)
	_schwert = requisite("excalibuerste", ort("2") + Vector2(4, -34), 50.0, 1)
	_stein = requisite("stein", ort("2"), 74.0, 2)
	fest(Rect2(ort("2") + Vector2(-58, -58), Vector2(116, 58)))
	schild(ort("4"), "Zieh mich heraus!\nAber nur gemeinsam\nund mit Schmackes.")


func betreten() -> void:
	_hase.spiele("winken")
	_rede = 0


func tick(delta: float) -> void:
	bewege(_hase, delta)
	for i in _feuer.size():
		_feuer[i].scale = Vector2(0.95 + 0.08 * sin(t * 9.0 + i), 1.0 + 0.14 * sin(t * 7.0 + i * 2.0))
	_ansprache()
	_podest(delta)
	_steintick(delta)


func _ansprache() -> void:
	if _rede == 0 and t > 0.9:
		_rede = 1
		sagt(_hase, "Es ist gefährlich,\nallein zu gehen!", 3.0, 104.0)
		Sfx.play("kid", 0.6, -4.0)
	elif _rede == 1 and t > 4.0:
		_rede = 2
		sagt(_hase, "Nimm die hier!", 4.0, 104.0)
		_hase.spiele("winken")
		Sfx.play("kid", 0.65, -4.0)


func _podest(delta: float) -> void:
	_bohne_weg = maxf(0.0, _bohne_weg - delta)
	_bohne.visible = _bohne_weg <= 0.0
	_bohne.position.y = ort("3").y - 86.0 + sin(t * 2.4) * 4.0
	if _bohne.visible and bei(ort("3"), 74.0, 150.0):
		_bohne_weg = BOHNE_NEU
		for p in m.players:
			if p.is_normal():
				p.collect_item("bohne")
		sagt(_hase, "Und jetzt alle zusammen ...\nihr wisst schon.", 4.5, 104.0)
		_hase.spiele("tanzen")


func _steintick(delta: float) -> void:
	_wackel = maxf(0.0, _wackel - delta)
	_gezogen_hinweis = maxf(0.0, _gezogen_hinweis - delta)
	var grund := ort("2") + Vector2(4, -34)
	if _held_t > 0.0:
		# der Held trägt sie stolz über dem Kopf
		_held_t -= delta
		_gezogen = minf(1.0, _gezogen + delta * 2.0)
		if is_instance_valid(_held) and _held_t > 0.6:
			var ziel: Vector2 = _held.global_position + Vector2(0, -66.0 + sin(t * 6.0) * 3.0)
			_schwert.global_position = grund.lerp(ziel, smoothstep(0.35, 1.0, _gezogen)) + Vector2(0, -90.0 * sin(_gezogen * PI))
			_schwert.rotation = sin(t * 5.0) * 0.12 * _gezogen
			_schwert.z_index = 9
		else:
			_schwert.global_position = _schwert.global_position.lerp(grund, 1.0 - exp(-9.0 * delta))
			_schwert.rotation = lerpf(_schwert.rotation, 0.0, 0.2)
		if _held_t <= 0.0:
			_schwert.z_index = 1
			_gezogen = 0.0
			_schwert.position = grund
			_schwert.rotation = 0.0
			sagt(_stein, "Schwupp. Wieder drin.", 2.4, 128.0)
			Sfx.play("pop", 0.8)
		return
	_schwert.position = grund + Vector2(sin(t * 46.0) * 2.4, -6.0 * _wackel) * minf(1.0, _wackel * 3.0)
	_schwert.rotation = sin(t * 38.0) * 0.05 * minf(1.0, _wackel * 3.0)
	if _gezogen_hinweis <= 0.0 and bei(ort("2"), 170.0, 130.0):
		_gezogen_hinweis = 9.0
		sagt(_stein, "Hihi! Ziehen hilft nicht.\nPupst mich frei!", 3.5, 170.0)
		_wackel = 0.4
		Sfx.play("shake", 1.3, -8.0)


func gepupst(wer: Node) -> void:
	_pups[wer] = t
	if _held_t > 0.0:
		return
	var alle: Array = lebende()
	var fehlen := alle.filter(func(p: Node) -> bool: return t - float(_pups.get(p, -99.0)) > GEMEINSAM).size()
	_wackel = 1.0
	Sfx.play("shake", 1.0, -6.0)
	Effekte.staub(self, ort("2"), 0.7)
	if fehlen > 0:
		sagt(_stein, "Uiii, das kitzelt!\n%s" % ("Einer fehlt noch!" if fehlen == 1 else "Noch %d müssen mitpupsen!" % fehlen), 2.6, 170.0)
		return
	_held = wer as Node2D
	_held_t = 7.0
	_gezogen = 0.0
	m.camera.shake(7.0, 0.4)
	jubel(ort("2") + Vector2(0, -90), "EXCALIBÜRSTE!")
	sagt(_hase, "Oh. Eine Klobürste.\nDas erklärt den Geruch.", 5.0, 104.0)
	sagt(_stein, "Du bist nun König vom Klo!", 4.0, 128.0)
	_hase.spiele("tanzen")


func _flamme(pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Effekte.bild("schein")
	s.material = Effekte.plus()
	s.modulate = Color(1.7, 0.75, 0.18, 0.95)
	s.position = pos
	s.z_index = 1
	add_child(s)
	var kern := Sprite2D.new()
	kern.texture = Effekte.bild("bausch")
	kern.modulate = Color(2.2, 1.6, 0.7, 0.95)
	kern.scale = Vector2(0.34, 0.52)
	s.add_child(kern)
	return s
