extends "res://scripts/bewohner.gd"
## Oma Yeti (Schnee): strickt an einem Schal, der immer länger wird. Wer einen Moment bei ihr stehen bleibt, wird gewärmt und
## ist danach groß (jeder einmal). Über Pupse lacht sie so, dass der Schnee von ihr herunterfällt.

const WARM_NACH := 1.2      # so lange muss man stehen bleiben
const SCHAL_ANFANG := 40.0
const SCHAL_LANG := 460.0

var _waerme := {}           # Platz des Spielers -> Sekunden bei ihr
var _gewaermt := {}         # wer schon dran war
var _schal := 0.0
var _gezeichnet := 0.0
var _platz := 0.0           # so weit reicht der ebene Boden für den Schal
var _nach := -1.0           # auf diese Seite liegt er
var _dazu := 0.0
var _staunt := false
var _tex: Texture2D


func _einrichten() -> void:
	groesse = 1.25
	blase_y = -104.0
	_tex = FigurAnim.bogen("bewohner_dinge")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _eigenes(delta: float, _p: Node2D) -> void:
	if _platz == 0.0:
		_miss_platz()
	# der Schal wächst mit der Zeit im Level, auch wenn niemand zuschaut
	_dazu += delta * (9.0 if _ruhe == "stehen" else 0.0)
	_schal = minf(_platz, SCHAL_ANFANG + Game.main._zeit * 3.0 + _dazu)
	if absf(_schal - _gezeichnet) > 3.0:
		_gezeichnet = _schal
		queue_redraw()
	if not _staunt and _schal >= SCHAL_LANG - 1.0 and _gegruesst:
		_staunt = true
		_reihe.append_array(_texte("lang"))
	for p in Game.main.players:
		if not p.is_normal():
			continue
		var d: Vector2 = p.global_position - global_position
		if absf(d.x) > 72.0 or absf(d.y) > (200.0 if Game.main.fliegen else 70.0) or _gewaermt.has(p.slot) or p.form != "normal":
			_waerme[p.slot] = 0.0
			continue
		_waerme[p.slot] = _waerme.get(p.slot, 0.0) + delta
		if _waerme[p.slot] > 0.45 and _spass in ["", "winken"]:
			_starte("kuscheln")
			if _text_t <= 0.0:
				_sagt(_einer("warm", 0), 1.6)
		if _waerme[p.slot] >= WARM_NACH and _waerme[p.slot] - delta < WARM_NACH:
			_gewaermt[p.slot] = true
			_waermt(p)


func _waermt(p: Node2D) -> void:
	p.collect_item("gross")
	_ruft(_einer("gewaermt", 0), 2.4)
	Effekte.teilchen(get_parent(), p.global_position + Vector2(0, -40), Color(1.0, 0.62, 0.45, 0.8), {"bild": "schein", "n": 10, "tempo": 80.0, "groesse": 34.0,
			"zeit": 0.9, "schwere": -120.0, "flaeche": 26.0, "hell": true, "ende": 1.0})


## Hohoho! Der ganze Schnee rutscht herunter
func _eigener_pups() -> bool:
	for i in 3:
		Effekte.teilchen(get_parent(), global_position + Vector2(-26.0 + 26.0 * i, -78.0 + 14.0 * absf(i - 1.0)), Color(1, 1, 1, 0.95),
				{"n": 9, "tempo": 130.0, "groesse": 24.0, "zeit": 0.9, "schwere": 620.0, "flaeche": 16.0, "faecher": 80.0, "ende": 0.8})
	Effekte.funkeln(get_parent(), global_position + Vector2(0, -60), Color(0.8, 0.95, 1.0), 8, 190.0, 20.0)
	Game.main.camera.shake(4.0, 0.3)
	Sfx.play("kid", 0.5, -5.0)
	Sfx.play("kid", 0.56, -7.0)
	return false


## Auf welcher Seite ist mehr ebener Boden?
func _miss_platz() -> void:
	var weit := {}
	for seite: float in [-1.0, 1.0]:
		var n := 0
		while n < 10 and _fester_boden(global_position.x + seite * T * (n + 1)):
			n += 1
		weit[seite] = clampf(n * T + 16.0, 24.0, SCHAL_LANG)
	_nach = -1.0 if weit[-1.0] >= minf(weit[1.0], SCHAL_LANG * 0.6) else 1.0
	_platz = weit[_nach]


func _draw() -> void:
	super()
	if _tex == null or _gezeichnet <= 0.0:
		return
	# Kachel (Bild 9) wiederholt sich nahtlos, am Ende kommt das Stück mit den Fransen (Bild 10)
	var zelle := _tex.get_height() / 3.0
	var breit := 62.0
	var hoch := breit * 0.2
	var quelle_y := zelle * 2.0 + zelle * 0.695
	var quelle_h := zelle * 0.2
	draw_set_transform(Vector2(0, -hoch + 1.0), 0.0, Vector2(_nach, 1.0))
	var x := -8.0
	var ende := _gezeichnet - breit * 0.9
	while x < ende:
		var w := minf(breit, ende - x)
		draw_texture_rect_region(_tex, Rect2(x, 0, w, hoch), Rect2(zelle, quelle_y, zelle * w / breit, quelle_h))
		x += w
	draw_texture_rect_region(_tex, Rect2(maxf(x, -8.0), 0, breit * 0.94, hoch), Rect2(zelle * 2.0, quelle_y, zelle * 0.94, quelle_h))
	draw_set_transform_matrix(Transform2D.IDENTITY)
