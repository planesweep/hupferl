extends "res://scripts/geheim/raum.gd"
## Vulkanwelt: Die Maus trauert um ihren Schatz, den goldenen Ring auf dem Podest. Wer ihn nimmt, weckt die große Kugel:
## Rennt zurück! Hinter euch kracht das Steintor zu, der Hut rutscht im letzten Moment durch (und passt!).
## Der Ring ist übrigens ein Zwiebelring. Die Kugel macht nur platt, sie kostet nie ein Leben.
##   1 = Maus   2 = Podest mit Ring   3 = Tor   4 = hier fällt die Kugel herunter   5 = Lichter   6 = Schild

const RADIUS := 66.0
const TEMPO := 262.0
const TEMPO_KLEIN := 200.0       # wenn jemand im Kleinkind-Modus mitspielt

enum Lage { RUHE, WACKELN, ROLLT, ZU, ESSEN }

var _maus: Figur
var _ring: Sprite2D
var _kugel: Sprite2D
var _tor: Sprite2D
var _riegel: StaticBody2D
var _hut: Sprite2D
var _lage := Lage.RUHE
var _zeit := 0.0
var _dieb: Node2D
var _platt := {}                 # wer -> so lange noch platt
var _rolle := 0.0
var _fall := 0.0
var _rede := 2.0
var _satz := 0


func baue() -> void:
	var lichter: Array[Vector4] = []
	for f in g.marken["5"]:
		lichter.append(Vector4(f.x, f.y - 60.0, 260.0, 0.95))
		requisite("fackel", f, 54.0, 0)
		var s := Sprite2D.new()
		s.texture = Effekte.bild("schein")
		s.material = Effekte.plus()
		s.modulate = Color(1.9, 0.65, 0.15, 0.95)
		s.position = f + Vector2(0, -46)
		add_child(s)
	lichter.append(Vector4(ort("2").x, ort("2").y - 110.0, 170.0, 0.8))
	lichter.resize(6)
	hintergrund("res://shaders/geheim/hoehle.gdshader", {"lichter": lichter, "farbe": Vector3(0.50, 0.37, 0.42), "schatten": Vector3(0.18, 0.09, 0.20),
			"licht_farbe": Vector3(1.0, 0.66, 0.36)})
	_maus = bewohner("maus", ort("1"), 0.95, Color("7a5a48"))
	requisite("sockel", ort("2"), 48.0)
	_ring = requisite("ring", ort("2") + Vector2(0, -92), 32.0, 3)
	_tor = requisite("tor", ort("3"), 60.0, 3)
	_kugel = requisite("kugel", Vector2.ZERO, RADIUS, 4)
	_kugel.visible = false
	_hut = requisite("hut", Vector2.ZERO, 34.0, 4)
	_hut.visible = false
	schild(ort("6"), "Nicht rennen!\nNichts anfassen!\nGez. die Archäologen")
	_neu()


func betreten() -> void:
	_rede = 1.0
	_satz = 0


func verlassen() -> void:
	_neu()


func _neu() -> void:
	_lage = Lage.RUHE
	_kugel.visible = false
	_ring.visible = true
	_ring.frame = 0
	_ring.position = ort("2") + Vector2(0, -92)
	_ring.rotation = 0.0
	_hebe_tor(1.0)
	_riegeln(false)
	_platt.clear()


## 1 = Tor steckt oben in der Decke, 0 = zu
func _hebe_tor(offen: float) -> void:
	_tor.position = ort("3") + Vector2(0, -270.0 * offen)


func _riegeln(zu: bool) -> void:
	if zu and _riegel == null:
		_riegel = fest(Rect2(ort("3") + Vector2(-26, -400), Vector2(52, 400)))
	elif not zu and _riegel:
		_riegel.queue_free()
		_riegel = null


func tick(delta: float) -> void:
	_zeit += delta
	bewege(_maus, delta)
	for p in _platt.keys():
		_platt[p] -= delta
		if is_instance_valid(p) and _platt[p] > 0.0:
			p.velocity.x = 0.0
		else:
			_platt.erase(p)
	match _lage:
		Lage.RUHE: _ruhe(delta)
		Lage.WACKELN: _wackeln()
		Lage.ROLLT: _rollt(delta)
		Lage.ZU: _zu()
		Lage.ESSEN: _essen()


func _ruhe(delta: float) -> void:
	_ring.position.y = ort("2").y - 92.0 + sin(t * 2.2) * 3.0
	_ring.rotation = sin(t * 1.1) * 0.15
	_rede -= delta
	if _rede <= 0.0:
		_rede = 6.5
		_satz += 1
		sagt(_maus, ["Mein Schaaaatz!\nDa hinten liegt er!", "Holt ihr mir meinen Schatz?\nIch trau mich nicht.", "Mein SCHATZ!"][(_satz - 1) % 3], 4.0, 106.0)
		_maus.spiele("winken")
		Sfx.play("kid", 1.7, -7.0)
	_dieb = bei(ort("2"), 76.0, 150.0)
	if _dieb:
		_lage = Lage.WACKELN
		_zeit = 0.0
		Sfx.play("item")
		Effekte.funkeln(self, _ring.position, Color(1.7, 1.2, 0.3), 14, 240.0, 28.0, 0.8)
		m.hud.toast("Oh, oh ...", Color("ffd23b"))


## Es grollt, die Kugel fällt aus der Decke
func _wackeln() -> void:
	_trage_ring()
	if fmod(_zeit, 0.3) < 0.02:
		m.camera.shake(3.0 + _zeit * 4.0, 0.3)
		Sfx.play("shake", 0.6, -4.0)
	if _zeit < 1.0:
		return
	_lage = Lage.ROLLT
	_zeit = 0.0
	_fall = 0.0
	_rolle = 0.0
	_kugel.visible = true
	_kugel.position = ort("4") + Vector2(0, -430)
	m.hud.show_banner("LAUFT!", 1.4, 0.27)


func _rollt(delta: float) -> void:
	_trage_ring()
	var unten := ort("4").y - RADIUS
	if _kugel.position.y < unten:
		_fall += 1700.0 * delta
		_kugel.position.y = minf(unten, _kugel.position.y + _fall * delta)
		if _kugel.position.y >= unten:
			m.camera.shake(9.0, 0.4)
			Sfx.play("stomp", 0.5, 2.0)
			Effekte.staub(self, _kugel.position + Vector2(0, RADIUS), 1.6)
		return
	var klein: bool = m.players.any(func(p: Node) -> bool: return p.kid)
	# bleibt dem Letzten dicht auf den Fersen, ohne einen Läufer je einzuholen
	var abstand := 600.0
	for p in m.players:
		if p.is_normal() and p.global_position.x < _kugel.position.x:
			abstand = minf(abstand, _kugel.position.x - p.global_position.x)
	var weg := (TEMPO_KLEIN if klein else TEMPO) * clampf(abstand / 250.0, 0.8, 1.9) * delta
	_kugel.position.x -= weg
	_rolle += weg / RADIUS
	_kugel.frame = int(fposmod(_rolle / TAU, 1.0) * 8.0) % 8
	_kugel.position.y = unten - absf(sin(_rolle * 2.5)) * 3.0
	if fmod(_zeit, 0.35) < 0.02:
		Sfx.play("shake", 0.8, -9.0)
		Effekte.staub(self, _kugel.position + Vector2(20, RADIUS), 0.7, 1.0)
	for p in m.players:
		if p.is_normal() and not _platt.has(p) and p.global_position.distance_to(_kugel.position + Vector2(-10, RADIUS * 0.6)) < RADIUS + 8.0:
			# überrollt: platt wie ein Pfannkuchen, mehr nicht
			_platt[p] = 1.3
			p.visual.platt()
			Sfx.play("boing", 0.7)
			Fx.zahl(self, p.global_position + Vector2(0, -70), "Platsch!", Color("ffd23b"), 26)
	var rest := _kugel.position.x - ort("3").x
	_hebe_tor(clampf((rest - RADIUS - 40.0) / 420.0, 0.0, 1.0))
	if rest < RADIUS + 34.0:
		_krach()


func _krach() -> void:
	_lage = Lage.ZU
	_zeit = 0.0
	_hebe_tor(0.0)
	_riegeln(true)
	m.camera.shake(12.0, 0.5)
	Sfx.play("break", 0.7)
	Sfx.play("stomp", 0.6)
	_kugel.visible = false
	Fx.burst(self, _kugel.position, Color("8a6a5a"), 26, 420.0, 12.0, 800.0, 0.9)
	Effekte.staub(self, _kugel.position + Vector2(0, RADIUS), 1.8)
	# der Hut rutscht im letzten Moment unter dem Tor durch
	_hut.visible = true
	_hut.position = ort("3") + Vector2(10, 2)
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_hut, "position", ort("3") + Vector2(-120, 2), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_hut, "rotation", -TAU, 0.55)
	tw.tween_callback(func() -> void: _hut.rotation = 0.0)


func _zu() -> void:
	_trage_ring()
	_hut_nehmen()
	if _zeit < 1.5:
		return
	_lage = Lage.ESSEN
	_zeit = 0.0
	_satz = 0
	sagt(_maus, "Mein SCHATZ!", 1.6, 106.0)
	_maus.spiele("tanzen")
	Sfx.play("kid", 1.7)


func _essen() -> void:
	var maul := ort("1") + Vector2(30, -34)
	_ring.position = _ring.position.lerp(maul, 0.08)
	_ring.rotation = 0.0
	_hut_nehmen()
	if _zeit > 1.6 and _satz == 0:
		_satz = 1
		_ring.frame = 1
		Effekte.verwandlung(self, _ring.position + Vector2(0, 30), Color(1.6, 1.1, 0.4))
		sagt(_maus, "Moment mal ... das ist ja\nein ZWIEBELRING!", 3.0, 106.0)
		jubel(ort("1") + Vector2(0, -80), "ZWIEBELRING!")
	elif _zeit > 4.6 and _satz == 1:
		_satz = 2
		_ring.visible = false
		Sfx.play("bump", 2.0)
		Fx.burst(self, maul, Color("e8b24a"), 10, 140.0, 5.0, 500.0, 0.5)
		sagt(_maus, "Mampf. Ich bin der Herr\nder Zwiebelringe!", 4.0, 106.0)
		_maus.spiele("tanzen")
	elif _zeit > 6.0 and _riegel:
		_riegeln(false)
		create_tween().tween_method(_hebe_tor, 0.0, 1.0, 1.0)
	elif _zeit > 12.0:
		_neu()
		_rede = 0.5


func _hut_nehmen() -> void:
	if not _hut.visible or _zeit < 0.9 and _lage == Lage.ZU:
		return
	var p := bei(_hut.position, 60.0, 70.0)
	if p:
		_hut.visible = false
		p.visual.hut = "hut"
		Sfx.play("powerup", 1.3)
		sagt(p, "Der Hut! Puh!", 2.0, 92.0)
		Effekte.funkeln(self, p.global_position + Vector2(0, -60), Color(1.6, 1.2, 0.5), 10)


## Der Ring schwebt über dem, der ihn genommen hat
func _trage_ring() -> void:
	if is_instance_valid(_dieb):
		_ring.position = _ring.position.lerp(_dieb.global_position + Vector2(0, -92), 0.25)
		_ring.rotation = sin(t * 7.0) * 0.2
