extends "res://scripts/bewohner.gd"
## Maulwurf Buddel (Wiese): verschwindet im Erdhügel, taucht ein paar Blöcke weiter wieder auf und wirft einen Fund heraus:
## Socke, Badeente, Schatzkiste. Wer in den Hügel pupst, bekommt ihn hustend heraus, samt Pupsbohne. Nach drei Funden ist Schluss.

enum Wo { OBEN, REIN, UNTERWEGS, IM_LOCH, RAUS }

const FUNDE := ["socke", "ente", "truhe"]
const TIEF := 76.0          # so weit rutscht er in den Boden
const TEMPO := 210.0        # Pixel je Sekunde unter der Erde

var _wo := Wo.OBEN
var _tief := 0.0            # 0 = steht oben, 1 = ganz weg
var _pause := 2.2           # Verschnaufen, bevor er wieder gräbt
var _runde := 0
var _ziel := 0.0
var _warten := 0.0
var _erde := 0.0
var _gehustet := false
var _huegel_gross := 0.0
var _loch: Control          # schneidet ihn am Boden ab
var _huegel: Sprite2D


func _einrichten() -> void:
	blase_y = -78.0
	_loch = Control.new()
	_loch.size = Vector2(150, 150)
	_loch.position = Vector2(-75, -149)
	_loch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_loch)
	move_child(_loch, 0)
	_figur.reparent(_loch, false)
	_fuss = Vector2(75, 149)
	_huegel = ding("huegel", 0, 1.25)
	_huegel.z_index = 1
	_huegel.visible = false
	add_child(_huegel)


func _schaut_hin() -> bool:
	return _wo == Wo.OBEN or _wo == Wo.RAUS


func _hat_zeit() -> bool:
	return _wo == Wo.OBEN


func _eigenes(delta: float, _p: Node2D) -> void:
	match _wo:
		Wo.OBEN:
			if _beschenkt and _runde < FUNDE.size() and _spass == "" and _pups_in <= 0.0 and _spieler_nah(NAH) and not Game.main.completing:
				_pause -= delta
				if _pause <= 0.0 and _such_platz():
					_wo = Wo.REIN
					_reihe.clear()
					if not _redet_jemand():
						_sagt(_einer("graben", _runde))
					_ruhe = "graben"
			_huegel_gross = move_toward(_huegel_gross, 0.0, delta * 1.5)
		Wo.REIN:
			_huegel_gross = move_toward(_huegel_gross, 1.0, delta * 2.5)
			_tief = move_toward(_tief, 1.0, delta * 1.1)
			_erde_fliegt(delta, 0.07)
			if _tief >= 1.0:
				_wo = Wo.UNTERWEGS
				_text_t = 0.0
				_vorne.queue_redraw()
				_huegel.visible = false
		Wo.UNTERWEGS:
			# eine Spur aus Erde zeigt, wohin er gräbt
			global_position.x = move_toward(global_position.x, _ziel, TEMPO * delta)
			_erde_fliegt(delta, 0.05)
			if is_equal_approx(global_position.x, _ziel):
				_wo = Wo.IM_LOCH
				_warten = 0.0
				_huegel_gross = 0.2
				Sfx.play("pop", 0.7, -6.0)
		Wo.IM_LOCH:
			_huegel_gross = move_toward(_huegel_gross, 1.0, delta * 3.0)
			if _spieler_nah(NAH):
				_warten += delta
				if _warten > 0.7 and _still > 3.5 and not _redet_jemand():
					_sagt(_einer("loch", _runde if _gehustet else 1), 2.4)
			if _huegel_beruehrt() and _warten > 0.5 or _warten > 9.0:
				_taucht_auf(false)
		Wo.RAUS:
			_tief = move_toward(_tief, 0.0, delta * 4.5)
			if _tief <= 0.0 and _spass == "":
				_wo = Wo.OBEN
				_pause = 3.0
				if _runde >= FUNDE.size():
					_reihe.append_array(_texte("fertig"))
	_loch.clip_contents = _tief > 0.0
	_fuss.y = 149.0 + _tief * TIEF
	_huegel.visible = _huegel_gross > 0.02 and _wo != Wo.UNTERWEGS
	var wackel := 1.0 + (0.07 * sin(_t * 13.0) if _wo == Wo.IM_LOCH else 0.0)
	_huegel.scale = Vector2(2.0 - wackel, wackel) * _huegel_gross * 0.38125


## Jemand steht am Hügel (oder drauf)
func _huegel_beruehrt() -> bool:
	for p in Game.main.players:
		var d: Vector2 = p.global_position - global_position
		if p.is_normal() and absf(d.x) < 64.0 and absf(d.y) < (200.0 if Game.main.fliegen else 60.0):
			return true
	return false


func _taucht_auf(hustend: bool) -> void:
	_wo = Wo.RAUS
	_ruhe = "stehen"
	_tief = 0.75
	_starte("husten" if hustend else "tanzen")
	Sfx.play("boing", 1.15, -5.0)
	Effekte.staub(get_parent(), global_position, 1.2)
	Effekte.teilchen(get_parent(), global_position + Vector2(0, -16), Color("8a5a32"), {"n": 14, "tempo": 330.0, "groesse": 15.0, "zeit": 0.7,
			"schwere": 900.0, "faecher": 50.0, "ende": 0.8})
	var fund: String = FUNDE[_runde]
	_reihe.clear()
	_runde += 1
	if hustend:
		_sagt(_einer("husten", 0), 2.2)
		_reihe.append_array(_texte("ausgepupst"))
	else:
		_sagt(_einer("fund", _runde - 1), 3.0)
	_wirf(fund)
	if fund == "truhe":
		_gib("gross", global_position + Vector2(-_seite * 40.0, -20.0))
		_schenke(5)
	else:
		_schenke(2)
	if hustend and not _gehustet:
		_gehustet = true
		_gib("bohne", global_position + Vector2(_seite * 44.0, -20.0))


## Der Fund fliegt im Bogen heraus, bleibt kurz liegen und verschwindet
func _wirf(was: String) -> void:
	var s := ding(was, 0, 0.95 if was == "truhe" else 0.72)
	s.z_index = 3
	get_parent().add_child(s)
	var von := global_position + Vector2(0, -30)
	var nach := global_position + Vector2(-_seite * 62.0, 0)
	if not _fester_boden(nach.x):
		nach.x = global_position.x
	s.global_position = von
	var tw := s.create_tween()
	tw.tween_method(func(k: float) -> void:
		s.global_position = von.lerp(nach, k) + Vector2(0, -330.0 * k * (1.0 - k))
		s.rotation = -_seite * TAU * k if was != "truhe" else 0.0, 0.0, 1.0, 0.75)
	tw.tween_callback(func() -> void:
		s.rotation = 0.0
		Sfx.play("boing" if was == "ente" else "bump", 1.7 if was == "ente" else 1.2, -8.0))
	tw.tween_interval(6.0)
	tw.tween_property(s, "modulate:a", 0.0, 0.6)
	tw.tween_callback(s.queue_free)


func _erde_fliegt(delta: float, alle: float) -> void:
	_erde -= delta
	if _erde > 0.0:
		return
	_erde = alle * (2.0 if Game.leicht else 1.0)
	Effekte.teilchen(get_parent(), global_position + Vector2(randf_range(-12, 12), -4), Color("9a6a3e"), {"n": 3, "tempo": 170.0, "groesse": 14.0,
			"zeit": 0.45, "schwere": 620.0, "faecher": 45.0, "ende": 0.7})
	if randf() < 0.3:
		Sfx.play("bump", randf_range(1.5, 1.9), -20.0)


## Wohin gräbt er? Nur unter festem Boden auf gleicher Höhe, also nie unter eine Grube oder in die Arena
func _such_platz() -> bool:
	var hier := floori(global_position.x / T)
	for weite: int in ([4, 3, -4, 5, -3] if _runde % 2 == 0 else [3, 5, 4, -3, -4]):
		var gut := true
		var x := hier
		while x != hier + weite and gut:
			x += signi(weite)
			var tx := (x + 0.5) * T
			var ty := floori((global_position.y + 4.0) / T)
			gut = tx > T and x < Game.main.cols - 1 and Game.main.is_solid(x, ty) and not Game.main.is_solid(x, ty - 1)
			if Game.main.boss != null and tx > Game.main.arena_left - T:
				gut = false
		if gut and _fester_boden((hier + weite + 0.5) * T) and _nachbarn(1e5).all(func(b: Node2D) -> bool: return absf(b.global_position.x - (hier + weite + 0.5) * T) > T):
			_ziel = (hier + weite + 0.5) * T
			return true
	_runde = FUNDE.size()   # kein Platz zum Graben: dann eben nicht
	return false


func _eigener_pups() -> bool:
	match _wo:
		Wo.IM_LOCH:
			_taucht_auf(true)
			return true
		Wo.REIN, Wo.UNTERWEGS, Wo.RAUS:
			return true
	return false
