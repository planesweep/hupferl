extends "res://scripts/bewohner.gd"
## Ritter Igel (Drachenwelt): behauptet, vor nichts Angst zu haben, und klappt den Helm zu, sobald ein Gegner oder ein Pups
## kommt. Wer in seiner Nähe einen Gegner besiegt, hat ihn gerettet und bekommt etwas dafür (einmal je Level).

const EnemyScript := preload("res://scripts/enemy.gd")
const ANGST := 200.0        # so nah darf ein Gegner kommen
const WACHE := 330.0        # wer hier besiegt wird, zählt als Rettung

var _feinde := {}
var _schau_t := 0.0
var _angst := 0.0
var _angst_nr := 0
var _gerettet := false
var _gerufen := false
var _allein := 0.0


func _einrichten() -> void:
	groesse = 0.80
	blase_y = -74.0


func _hat_zeit() -> bool:
	return _ruhe == "stehen"


func _eigenes(delta: float, _p: Node2D) -> void:
	_schau_t -= delta
	if _schau_t <= 0.0:
		_schau_t = 0.1
		_haelt_wache()
	var vorher := _angst
	_angst = maxf(0.0, _angst - delta)
	if _angst > 0.0 and _ruhe == "stehen" and _spass in ["", "winken"]:
		_spass = ""
		_ruhe = "verstecken"
		_klang("helm", 1.0, -4.0)
	elif _angst <= 0.0 and vorher > 0.0:
		_ruhe = "stehen"
		_klang("helm", 1.3, -9.0)
	if _gerettet or _gerufen or not _beschenkt or Game.main.boss_active or Game.main.completing:
		return
	# keiner da, vor dem man ihn retten könnte? Dann kommt eben einer
	_allein = _allein + delta if _feinde.is_empty() and _spieler_nah(NAH) else 0.0
	if _allein > 2.5:
		_ruft_gegner()


func _haelt_wache() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_defeated() or e.kind == "cannonball":
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d < WACHE:
			_feinde[e] = true
		if d < ANGST:
			if _angst <= 0.0 and _spieler_nah(NAH + 100.0) and not _redet_jemand():
				_ruft(_einer("angst", _angst_nr), 2.4)
				_angst_nr += 1
			_angst = maxf(_angst, 0.7)
	for e in _feinde.keys():
		if not is_instance_valid(e):
			_feinde.erase(e)
		elif e.is_defeated():
			_feinde.erase(e)
			if _spieler_nah(WACHE + 120.0):
				_dankt()
		elif e.global_position.distance_to(global_position) > WACHE + 60.0:
			_feinde.erase(e)


func _dankt() -> void:
	_angst = 0.0
	_ruhe = "stehen"
	_reihe.clear()
	_starte("tanzen")
	if _gerettet:
		_sagt(_einer("danach", 0))
		return
	_gerettet = true
	var alle: Array = Game.main.alive_players()
	_sagt(_einer("dank", 0 if alle.size() < 2 else 1), 3.0)
	# einen Blasenstab, wenn noch niemand etwas Besonderes hat, sonst eine Glitzermuschel
	var hat_was: bool = Game.main.fliegen or alle.any(func(p: Node) -> bool: return p.form in ["blase", "feder", "feuer"])
	_gib_allen("muschel" if hat_was else "blase")


## Ein einzelner, langsamer Gegner kommt angelaufen, mit gutem Abstand zu allen
func _ruft_gegner() -> void:
	_allein = 0.0
	var luft: bool = Game.main.fliegen or Game.main.underwater
	for weite: int in [7, 8, 6, -7, -8, -6, 5, -5]:
		var x := (floorf(global_position.x / T) + weite + 0.5) * T
		var gut := luft or _fester_boden(x)
		for i in range(0, weite, signi(weite)):
			# dazwischen darf etwas stehen (Kissen, Fahne), nur keine Grube und keine Wand
			var tx := floori(global_position.x / T) + i
			var ty := floori((global_position.y + 4.0) / T)
			gut = gut and (luft or (Game.main.is_solid(tx, ty) and not Game.main.is_solid(tx, ty - 1)))
		for p in Game.main.players:
			gut = gut and absf(p.global_position.x - x) > 200.0
		if x < T or x > Game.main.level_size.x - T or not gut:
			continue
		_gerufen = true
		var e := EnemyScript.new()
		e.kind = ("fish" if Game.main.underwater else "flyer") if luft else "walker"
		e.dir = -signf(weite)
		e.speed = 45.0
		get_parent().add_child(e)
		e.global_position = Vector2(x, global_position.y - (90.0 if luft else 0.0))
		_ruft(_einer("ruf", 0), 2.8)
		return
	_gerufen = true    # kein Platz: dann bleibt es beim Angeben


func _eigener_pups() -> bool:
	# erst Helm zu, dann merkt er, was es war
	_angst = 1.3
	_ruft(_einer("pups", _angst_nr), 2.8)
	_angst_nr += 1
	_pups_in = 2.4
	return true


func _starte(was: String) -> void:
	if was == "pups":
		_angst = 0.0
		_ruhe = "stehen"
	super(was)
