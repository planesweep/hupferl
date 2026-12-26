extends "res://scripts/bewohner.gd"
## Konditorin Schweini (Finale): wirft bis zu drei Bleche mit je sechs Torten in die Luft. Jede gefangene bringt eine Münze,
## wer ein ganzes Blech fängt, bekommt ein Herz (einmal je Level). Die Torten fallen nur auf festen Boden gleich neben ihr.

const TorteScript := preload("res://scripts/bewohner_torte.gd")
const TORTEN := 6
const BLECHE := 3

var _blech := 0
var _noch := 0              # so viele wirft sie noch
var _offen := 0             # so viele sind noch in der Luft
var _gefangen := 0
var _pause := 1.6
var _platz: Array[float] = []
var _letzter := 0.0
var _herz_weg := false
var _kuchen: Sprite2D


func _einrichten() -> void:
	blase_y = -86.0


func _hat_zeit() -> bool:
	return _noch == 0 and _offen == 0


func _spielt() -> bool:
	return _noch > 0 or _offen > 0


func _eigenes(delta: float, p: Node2D) -> void:
	if _spass != "" or _pups_in > 0.0 or p == null or Game.main.boss_active or Game.main.completing:
		return
	if _spielt():
		_pause -= delta
		if _noch > 0 and _pause <= 0.0:
			_starte("werfen")
		return
	if _blech >= BLECHE or not _beschenkt or not _spieler_nah(NAH):
		return
	_pause -= delta
	if _pause > 0.0 or _text_t > 0.0 or _redet_jemand():
		return
	_such_platz()
	_letzter = clampf(p.global_position.x, global_position.x - 150.0, global_position.x + 150.0)
	_noch = TORTEN
	_gefangen = 0
	_pause = 1.3
	_ruft(_einer("fang", _blech), 2.2)
	_blech += 1


func _such_platz() -> void:
	_platz.clear()
	for i in range(-3, 4):
		var x := global_position.x + i * T
		# von ihr bis dorthin muss alles fester Boden sein
		var gut := true
		for k in range(0, absi(i) + 1):
			gut = gut and _fester_boden(global_position.x + signi(i) * k * T)
		if gut:
			_platz.append(x)
	if _platz.is_empty():
		_platz.append(global_position.x)


func _bewegung(delta: float) -> void:
	var vorher := int(_figur.zeit) if _spass == "werfen" else 99
	super(delta)
	if vorher < 3 and _spass == "werfen" and int(_figur.zeit) >= 3:
		_wirft()


func _wirft() -> void:
	var gemuetlich := Game.schwierigkeit == 0
	for p in Game.main.players:
		gemuetlich = gemuetlich or p.kid
	# die nächste fällt nie weit weg von der letzten: so schafft es auch einer allein
	var weit := 105.0 if gemuetlich else 170.0
	var nah := _platz.filter(func(x: float) -> bool: return absf(x - _letzter) <= weit)
	var ziel: float = (nah if not nah.is_empty() else _platz).pick_random()
	_letzter = ziel
	_noch -= 1
	_offen += 1
	_pause = 1.05 if gemuetlich else 0.65
	var t := TorteScript.new()
	t.sorte = _noch % 3
	t.fertig.connect(_torte_fertig)
	get_parent().add_child(t)
	t.fliege(global_position + Vector2(_seite * 8.0, -66.0), Vector2(ziel, global_position.y), 1.75 if gemuetlich else 1.45)
	Sfx.play("throw", randf_range(1.1, 1.35), -7.0)


func _torte_fertig(gefangen: bool) -> void:
	_offen -= 1
	if gefangen:
		_gefangen += 1
	if _noch > 0 or _offen > 0:
		return
	_pause = 3.5
	_reihe.clear()
	if _gefangen == TORTEN:
		_starte("tanzen")
		if _herz_weg:
			_sagt(_einer("wieder_alle", 0))
		else:
			_herz_weg = true
			_sagt(_einer("alle", 0), 3.0)
			_gib("herz", global_position + Vector2(_seite * 44.0 if _fester_boden(global_position.x + _seite * 44.0) else 0.0, -24.0))
	else:
		_sagt(_einer("keine", 0) if _gefangen == 0 else _einer("fast", 0) % [_gefangen, TORTEN], 2.6)
	if _blech >= BLECHE:
		_reihe.append_array(_texte("leer"))


## Der Kuchen neben ihr fällt vor Schreck zusammen
func _eigener_pups() -> bool:
	if is_instance_valid(_kuchen):
		return false
	_kuchen = ding("torte", 0, 0.8)
	_kuchen.z_index = 1
	add_child(_kuchen)
	_kuchen.position = Vector2(-_seite * 40.0 if _fester_boden(global_position.x - _seite * 40.0) else 0.0, 0.0)
	var gr := _kuchen.scale
	var ku := _kuchen
	_kuchen.scale = Vector2.ZERO
	var tw := _kuchen.create_tween()
	tw.tween_property(_kuchen, "scale", gr, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(_kuchen, "scale", gr * Vector2(1.5, 0.12), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		ku.frame = FigurAnim.DINGE.anim.klecks.start
		ku.scale = gr)
	tw.tween_interval(3.0)
	tw.tween_property(_kuchen, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_kuchen.queue_free)
	return false
