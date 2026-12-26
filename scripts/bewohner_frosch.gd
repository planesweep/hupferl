extends "res://scripts/bewohner.gd"
## Feuerwehrfrosch Löschi (Vulkan): ist gegen Rauch allergisch und niest sein eigenes Lagerfeuer immer wieder an.
## Wer es auspupst, bekommt ein Feuer-Chili (jeder eins, einmal je Level). Das Feuer tut niemandem weh.

const Flamme := preload("res://shaders/figuren/flamme.gdshader")
const FLAMME := Vector2(74, 96)

var _holz: Sprite2D
var _feuer: ColorRect
var _brennt := true
var _staerke := 1.0
var _auflodern := 0.0
var _niesen_t := 3.2
var _nies_nr := 0
var _belohnt := false
var _aus_t := 0.0
var _neben := 0.0


func _einrichten() -> void:
	blase_y = -82.0
	_holz = ding("holz", 0, 1.0)
	add_child(_holz)
	_feuer = ColorRect.new()
	_feuer.size = FLAMME
	_feuer.pivot_offset = Vector2(FLAMME.x * 0.5, FLAMME.y * 0.86)
	_feuer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Flamme
	_feuer.material = m
	add_child(_feuer)
	move_child(_holz, 0)


## Das Feuer steht neben ihm, da wo Boden ist
func _stell_feuer_hin() -> void:
	_neben = 58.0 if _fester_boden(global_position.x + 58.0) else -58.0
	_holz.position = Vector2(_neben, 1.0)
	_feuer.position = Vector2(_neben, -8.0) - _feuer.pivot_offset


func _eigenes(delta: float, _p: Node2D) -> void:
	if _neben == 0.0:
		_stell_feuer_hin()
	_auflodern = move_toward(_auflodern, 0.0, delta * 1.6)
	_staerke = move_toward(_staerke, 1.0 if _brennt or _auflodern > 0.25 else 0.0, delta * 3.0)
	_feuer.visible = _staerke > 0.02
	_feuer.scale = Vector2(0.75 + 0.45 * _auflodern, 0.75 + 0.75 * _auflodern) * _staerke
	if not _brennt:
		_aus_t += delta
	if _spass != "" or _pups_in > 0.0 or not _spieler_nah(NAH + 40.0) or Game.main.completing:
		return
	_niesen_t -= delta
	if _niesen_t <= 0.0 and (_brennt or _aus_t > 9.0) and not _redet_jemand():
		_niesen_t = randf_range(7.0, 10.0)
		_seite = signf(_neben)
		_ruft(_einer("niesen", _nies_nr), 1.7)
		_nies_nr += 1
		_starte("niesen")


func _schaut_hin() -> bool:
	return _spass != "niesen"


func _bewegung(delta: float) -> void:
	var vorher := int(_figur.zeit) if _spass == "niesen" else 99
	super(delta)
	if vorher < 8 and _spass == "niesen" and int(_figur.zeit) >= 8:
		_hatschi()


func _hatschi() -> void:
	_klang("hatschi", 1.0, 0.0)
	Sfx.play("fire", 1.2, -9.0)
	Effekte.teilchen(get_parent(), global_position + Vector2(_seite * 26.0, -30.0), Color(1.9, 0.85, 0.25), {"bild": "schein", "n": 16, "tempo": 260.0,
			"groesse": 26.0, "zeit": 0.55, "schwere": -40.0, "richtung": Vector2(_seite, 0.35), "faecher": 20.0, "hell": true, "bremse": 240.0})
	_auflodern = 0.8
	if not _brennt:
		_brennt = true
		_reihe.append_array(_texte("an"))


## Pffft, aus!
func _eigener_pups() -> bool:
	if not _brennt:
		return false
	_brennt = false
	_aus_t = 0.0
	_auflodern = 1.0
	Sfx.play("fire", 0.7, -5.0)
	Effekte.teilchen(get_parent(), global_position + Vector2(_neben, -26.0), Color(0.75, 0.72, 0.8, 0.8), {"n": 14, "tempo": 90.0, "groesse": 30.0, "zeit": 1.5,
			"schwere": -130.0, "schlag": 0.4, "flaeche": 12.0, "faecher": 30.0, "ende": 1.2})
	_reihe.clear()
	_starte("tanzen")
	_pups_in = 1.3
	if _belohnt:
		_sagt(_einer("nochmal", 0), 3.0)
		return true
	_belohnt = true
	_sagt(_einer("aus", 0 if Game.main.alive_players().size() < 2 else 1), 3.0)
	_gib_allen("feuer")
	return true
