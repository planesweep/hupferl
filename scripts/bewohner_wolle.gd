extends "res://scripts/bewohner.gd"
## Wolle das Wolkenschaf (Wolken): man kann auf ihr hüpfen, sie zählt mit. Fünfmal, ohne den Boden zu berühren, gibt ein Leben
## (einmal je Level). Danach schläft sie ein und zählt im Traum Spieler statt Schafe. Ein Pups weckt sie.

const HOCH := 96.0          # Mitte über dem Boden: darunter kann jeder durchlaufen
const RUECKEN := 34.0       # so weit liegt der Rücken über der Mitte
const BREIT := 54.0
const ZIEL := 5

var _zahl := {}             # Platz des Spielers -> Hüpfer hintereinander
var _pause := {}            # Platz -> Sekunden seit dem letzten Hüpfer
var _leben_weg := false
var _platt := 0.0
var _muede := 0.0
var _traum := 0


func _einrichten() -> void:
	groesse = 1.5
	_fuss = Vector2(0, -HOCH)
	blase_y = -HOCH - 28.0
	blase_x = 104.0             # oben wird gehüpft


func _schaut_hin() -> bool:
	return _ruhe == "stehen"


func _hat_zeit() -> bool:
	return _ruhe == "stehen"


func _physics_process(delta: float) -> void:
	if not Game.main.is_near_view(global_position, 60.0):
		return
	for p in Game.main.players:
		if not p.is_normal():
			_zahl[p.slot] = 0
			continue
		_pause[p.slot] = _pause.get(p.slot, 9.0) + delta
		# wer den Boden berührt, fängt von vorn an; im Kleinkind-Modus erst nach ein paar Sekunden
		if p.is_on_floor() and (not p.kid or _pause[p.slot] > 5.0):
			_zahl[p.slot] = 0
		var d: Vector2 = p.global_position - (global_position + _fuss + Vector2(0, -RUECKEN))
		if p.velocity.y > 0.0 and absf(d.x) < BREIT and d.y > -6.0 and d.y < maxf(22.0, p.velocity.y * delta + 8.0):
			_gehuepft(p)


func _gehuepft(p: Node2D) -> void:
	p.velocity.y = -(860.0 if p.jump_held else 700.0) * (0.45 if Game.main.underwater or Game.main.fliegen else 1.0)
	p.coyote = 0.0
	p.jump_buffer = 0.0
	p.visual.squash(0.78, 1.25)
	p.global_position.y = global_position.y + _fuss.y - RUECKEN - 2.0
	_platt = 1.0
	_pause[p.slot] = 0.0
	Effekte.teilchen(get_parent(), p.global_position, Color(1, 1, 1, 0.95), {"n": 8, "tempo": 170.0, "groesse": 22.0, "zeit": 0.6, "schwere": -30.0,
			"bremse": 190.0, "flaeche": 20.0, "ende": 0.8})
	if _ruhe == "schlafen":
		_klang("schnarchen", 1.2, -6.0)
		Sfx.play("spring", 0.75, -12.0)
		return
	var n: int = mini(_zahl.get(p.slot, 0) + 1, ZIEL)
	_zahl[p.slot] = n
	_klang("maeh", 0.95 + 0.08 * n, -3.0)
	Sfx.play("spring", 0.9 + 0.1 * n, -10.0)
	_ruft(_einer("zahlen", n - 1), 1.1 if n < ZIEL else 2.0)
	Fx.zahl(get_parent(), p.global_position + Vector2(0, -62), str(n), Color("ffd23b"), 34)
	if n < ZIEL:
		return
	_zahl[p.slot] = 0
	_starte("tanzen")
	if _leben_weg:
		_sagt(_einer("meister", 0), 2.4)
		return
	_leben_weg = true
	Game.add_life()
	Fx.zahl(get_parent(), global_position + Vector2(0, -HOCH - 70.0), "+1 Leben", Color("ff7a9a"), 32)
	_reihe.append_array(_texte("muede"))
	_muede = 4.0


func _eigenes(delta: float, _p: Node2D) -> void:
	_platt = move_toward(_platt, 0.0, delta * 3.6)
	var schwebt := sin(_t * 1.6) * 3.5 + (6.0 if _ruhe == "schlafen" else 0.0)
	_fuss = Vector2(0, -HOCH + schwebt + 13.0 * _platt)
	if _muede > 0.0:
		_muede -= delta
		if _muede <= 0.0:
			_ruhe = "schlafen"
			_traum = 0
			_reihe.clear()
	if _ruhe == "schlafen" and _spieler_nah(NAH + 60.0) and _still > 1.4 and not _redet_jemand():
		_traeumt()


## Ein Löwe ... zwei Panther ... chrrr
func _traeumt() -> void:
	const TIERE := ["Löwe", "Panther", "Panda", "Hündchen"]
	const MEHRERE := ["Löwen", "Panther", "Pandas", "Hündchen"]
	var da: Array = Game.main.players.map(func(p: Node) -> int: return p.slot)
	var satz := _einer("traum", _traum)
	if "%s" in satz:
		satz = satz % (TIERE if _traum % 3 == 0 else MEHRERE)[da[_traum % da.size()]]
	_sagt(satz, 2.4)
	if _traum % 3 == 2:
		_klang("schnarchen", 1.0, -8.0)
	_traum += 1


func _bewegung(delta: float) -> void:
	super(delta)
	# weich wie ein Kissen
	_figur.scale *= Vector2(1.0 + 0.14 * _platt, 1.0 - 0.26 * _platt)


func _eigener_pups() -> bool:
	_muede = 0.0
	if _ruhe != "schlafen":
		return false
	_ruhe = "stehen"
	_ruft(_einer("geweckt", 0), 2.8)
	_klang("maeh", 1.35, 0.0)
	_starte("tanzen")
	_pups_in = 1.3
	return true


func _draw() -> void:
	PlayerVisual.schatten(self, Vector2(0, 1), 38.0, 0.34)
