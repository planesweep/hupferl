extends "res://scripts/geheim/raum.gd"
## Wasserwelt: Jemand wohnt in einer Ananas und will seine Ruhe (klingeln!). Papa Clownfisch sucht seinen Sohn.
## Der hat sich hinter dem gelben U-Boot versteckt: wer dessen Popo berührt, hört einen Pups und findet ihn.
##   1 = Ananas   2 = Papa Clownfisch   3 = U-Boot   4 = Schild

const EINHEIT := 78.0
const BOOT := 88.0
const KLINGEL := Vector2(0.62, -0.60) * EINHEIT
const KLINGEL_SAGT := ["Wir kaufen nichts!", "Falsche Ananas! Der Schwamm\nwohnt nebenan.", "Nein, hier gibt es auch\nkeine Krabbenbrötchen!", "Ich bin auf dem Klo!",
		"Na gut! Hier habt ihr was.\nUnd jetzt ist RUHE!"]
const SUCHE := ["Habt ihr meinen Sohn gesehen?", "Er ist sooo klein!\nUnd so weit weg!", "Bestimmt spielt er wieder\nbeim gelben U-Boot ..."]

var _ananas: Sprite2D
var _fisch: Sprite2D
var _sohn: Sprite2D
var _boot: Sprite2D
var _taster := Taster.new()
var _geklingelt := 0
var _klingel_pause := 0.0
var _dran := false
var _wackel := 0.0
var _such_t := 1.0
var _such_nr := 0
var _gefunden := 0.0
var _boot_schub := 0.0
var _boot_pause := 0.0
var _boot_lied := false
var _fisch_blick := 1.0


func baue() -> void:
	_ananas = requisite("ananas", ort("1") + Vector2(0, 2), EINHEIT, 1)
	_taster.ort = ort("1") + Vector2(20, 0)
	_taster.weit = 74.0
	_fisch = requisite("clownfisch", ort("2"), 62.0, 3)
	_sohn = requisite("clownfisch", ort("3") + Vector2(-60, -90), 34.0, 2)
	_sohn.visible = false
	_boot = requisite("uboot", ort("3") + Vector2(0, -30), BOOT, 2)
	schild(ort("4"), "Bitte NICHT klingeln!\nUnd NICHT den Popo\nvom U-Boot berühren.")


func betreten() -> void:
	_such_t = 1.0
	_boot_lied = false


func tick(delta: float) -> void:
	_tick_klingel(delta)
	_tick_boot(delta)
	_tick_fische(delta)


func _tick_klingel(delta: float) -> void:
	_klingel_pause = maxf(0.0, _klingel_pause - delta)
	_wackel = maxf(0.0, _wackel - delta * 1.6)
	_ananas.rotation = sin(t * 34.0) * 0.022 * _wackel
	_ananas.scale.y = _ananas.scale.x * (1.0 + 0.012 * sin(t * 2.0) + 0.05 * sin(t * 26.0) * _wackel)
	var wer: Node = _taster.tick(delta, m)
	var knopf: Vector2 = ort("1") + KLINGEL
	var nah := false
	for p in m.players:
		if p.is_normal() and (p.global_position + Vector2(0, -26)).distance_to(knopf) < 34.0:
			nah = true
	if (wer or (nah and not _dran)) and _klingel_pause <= 0.0:
		_klingel_pause = 1.7
		_klingeln()
	_dran = nah


func _klingeln() -> void:
	_wackel = 1.0
	Sfx.play("coin", 1.05, -2.0)
	Effekte.ring(self, ort("1") + KLINGEL, Color(1.0, 0.85, 0.3, 0.9), 46.0)
	var satz: String = KLINGEL_SAGT[mini(_geklingelt, KLINGEL_SAGT.size() - 1)] if _geklingelt < KLINGEL_SAGT.size() else ["RUHE!", "Grmpf!", "Ich ziehe um!"][_geklingelt % 3]
	_geklingelt += 1
	var tw := create_tween()
	tw.tween_callback(Sfx.play.bind("coin", 0.8, -2.0)).set_delay(0.28)
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void:
		sagt(_ananas, satz, 3.0, EINHEIT * 3.3)
		Sfx.play("kid", 0.7, -5.0)
		if _geklingelt == 4:
			Sfx.pups("lang", 0.8, -2.0)
			Effekte.teilchen(self, ort("1") + Vector2(-60, -190), Color(0.85, 1.0, 0.7, 0.95), {"bild": "blase", "n": 14, "tempo": 130.0, "groesse": 18.0, "zeit": 1.4,
					"schwere": -200.0, "faecher": 40.0, "richtung": Vector2(-0.3, -1), "ende": 1.0})
		elif _geklingelt == KLINGEL_SAGT.size():
			Game.add_coins(10)
			Fx.zahl(self, ort("1") + Vector2(0, -150), "+10 Münzen", Color("ffd23b"), 26)
			muenzregen(ort("1"), 8, 260.0))


func _tick_boot(delta: float) -> void:
	_boot_pause = maxf(0.0, _boot_pause - delta)
	_boot_schub = move_toward(_boot_schub, 0.0, delta * 0.8)
	var schub := sin(_boot_schub * PI) * 90.0
	_boot.position = ort("3") + Vector2(schub, -30.0 + sin(t * 1.3) * 8.0)
	_boot.rotation = sin(t * 1.1) * 0.02 - 0.10 * sin(_boot_schub * PI)
	_boot.frame = int(t * (22.0 if _boot_schub > 0.0 else 7.0)) % 4
	if not _boot_lied and bei(ort("3"), 640.0, 600.0):
		_boot_lied = true
		sagt(_boot, "Wir wohnen aaaalle in einem\ngelben U-Boot! La la laaa!", 4.0, BOOT * 2.75)
	if _boot_pause > 0.0:
		return
	var popo := _boot.position + Vector2(-1.62, -1.0) * BOOT
	for p in m.players:
		var d: Vector2 = p.global_position + Vector2(0, -26) - popo
		if p.is_normal() and absf(d.x) < 52.0 and d.y > -80.0 and d.y < 120.0:
			_popo(popo, p)
			return


func _popo(wo: Vector2, p: Node2D) -> void:
	_boot_pause = 2.2
	_boot_schub = 1.0
	Sfx.pups("lang", 0.7, 0.0)
	Pups.wolke(self, wo, Vector2(-1, -0.1), 1.0)
	p.velocity.x = -260.0
	p.visual.aua()
	sagt(_boot, ["HUCH! Das war\nmein Popo!", "Hihihi! Das kitzelt!", "Nochmal!"].pick_random() if geschafft else "HUCH! Das war\nmein Popo!", 2.6, BOOT * 2.75)
	if _gefunden > 0.0:
		return
	_gefunden = 0.01
	_sohn.visible = true
	_sohn.position = wo
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_callback(func() -> void:
		sagt(_sohn, "Papa, Papa! Ich hab den\nPopo berührt!", 3.4, 40.0)
		jubel(_sohn.position, "GEFUNDEN!"))
	tw.tween_interval(3.0)
	tw.tween_callback(func() -> void: sagt(_fisch, "Du hast den WAS berührt?!", 3.6, 54.0))


func _tick_fische(delta: float) -> void:
	var ziel := ort("2") + Vector2(sin(t * 1.15) * 170.0, sin(t * 2.7) * 16.0)
	if _gefunden > 0.0:
		_gefunden += delta
		# Vater und Sohn schwimmen zusammen im Kreis
		var mitte: Vector2 = (ort("2") + ort("3")) * 0.5 + Vector2(0, -150)
		if _gefunden > 1.4:
			ziel = mitte + Vector2(cos(t * 1.3) * 150.0, sin(t * 2.6) * 46.0)
		var s := mitte + Vector2(cos(t * 1.3 - 0.7) * 150.0, sin(t * 2.6 - 1.4) * 46.0) if _gefunden > 2.2 else _sohn.position + Vector2(-40.0 * delta, -60.0 * delta)
		_schwimme(_sohn, s, delta, 34.0, 15.0)
	_schwimme(_fisch, ziel, delta, 62.0, 13.0)
	_such_t -= delta
	if _gefunden == 0.0 and _such_t <= 0.0 and bei(_fisch.position + Vector2(0, 260), 620.0, 700.0):
		_such_t = 5.5
		sagt(_fisch, SUCHE[_such_nr % SUCHE.size()], 3.6, 54.0)
		_such_nr += 1


func _schwimme(f: Sprite2D, ziel: Vector2, delta: float, einheit: float, fps: float) -> void:
	var weg := ziel - f.position
	f.position += weg * (1.0 - exp(-3.2 * delta))
	if absf(weg.x) > 3.0:
		f.set_meta("blick", move_toward(f.get_meta("blick", 1.0), signf(weg.x), delta * 6.0))
	var b: float = f.get_meta("blick", 1.0)
	var s: float = FigurAnim.ZUBEHOER.clownfisch.hoehe * einheit / (f.texture.get_height() / float(f.vframes))
	f.scale = Vector2(s * (signf(b + 0.001) * maxf(0.25, absf(b))), s)
	f.rotation = clampf(weg.y * 0.004, -0.3, 0.3) * signf(b + 0.001)
	f.frame = int(t * fps) % 8
