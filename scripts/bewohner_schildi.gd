extends "res://scripts/bewohner.gd"
## Schildi (Wasser), das Schildkröten-Taxi: wer auf ihrem Panzer steht, wird ein Stück nach rechts gefahren und wieder zurück.
## Sie summt dabei. Ein Pups ist der Turbo. Bei der ersten Fahrt schweben Münzen am Weg.

const HOCH := 77.0          # so weit schwebt sie über dem Boden
const PANZER := 23.0        # Oberkante des Panzers über ihrer Mitte
const BREIT := 104.0
const WEIT := 8             # höchstens so viele Blöcke
const TEMPO := 125.0
const MELODIE := [0, 4, 7, 4, 5, 9, 7, -99, 2, 5, 9, 5, 4, 7, 0, -99]   # Halbtöne, -99 = Pause

enum Fahrt { WARTET, HIN, ENDE, ZURUECK }

var _fahrt := Fahrt.WARTET
var _panzer: AnimatableBody2D
var _start := Vector2.ZERO
var _bereit := false
var _weg := 0.0             # so weit kann sie fahren (Pixel, negativ = nach links)
var _ort := 0.0
var _steht := 0.0           # so lange steht schon jemand oben
var _leer := 0.0
var _turbo := 0.0
var _tempo := 0.0
var _muenzen_da := false
var _ton_t := 0.0
var _ton_nr := 0
var _tauch := 0.0           # gibt beim Aufsteigen etwas nach


func _einrichten() -> void:
	groesse = 1.7
	_fuss = Vector2.ZERO
	blase_y = -66.0
	_panzer = AnimatableBody2D.new()
	_panzer.top_level = true
	_panzer.collision_layer = 1
	_panzer.collision_mask = 0
	_panzer.sync_to_physics = true
	_panzer.add_to_group("oneway")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(BREIT, 14)
	cs.shape = r
	cs.position = Vector2(0, 7)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 12.0
	_panzer.add_child(cs)
	add_child(_panzer)


## Erst wenn sie im Level steht, weiß sie, wo sie ist
func _losgelegt() -> void:
	_bereit = true
	_start = global_position + Vector2(0, -HOCH)
	_weg = _miss_weg(1.0)
	if absf(_weg) < 2.0 * T:
		_weg = _miss_weg(-1.0)
	if absf(_weg) < 2.0 * T:
		_weg = 0.0
	global_position = _start
	_panzer.position = _start + Vector2(0, -PANZER)
	_panzer.reset_physics_interpolation()


## Freie Strecke: kein Block, kein Seeigel und keine Qualle im Weg, auch nicht für die Köpfe der Mitfahrer
func _miss_weg(seite: float) -> float:
	var m: Node = Game.main
	var tx := floori(_start.x / T)
	var fuss := floori((_start.y + HOCH + 4.0) / T)     # Reihe des Bodens
	var n := 0
	for i in range(1, WEIT + 3):
		var x := tx + int(seite) * i
		if x < 1 or x > m.cols - 2:
			break
		var frei := true
		for y in range(fuss - 4, fuss - 1):
			frei = frei and m.cell(x, y) in [".", "o", "b", "f", "F", ">", "<"]
		if not frei or m.boss != null and x * T > m.arena_left - T:
			break
		n = i
	n = mini(n - 2, WEIT)      # vorne schaut noch der Kopf heraus
	# aussteigen kann man nur, wo unten Boden ist
	while n > 0 and not m.is_solid(tx + int(seite) * n, fuss):
		n -= 1
	return seite * maxi(0, n) * T


func _physics_process(delta: float) -> void:
	if not _bereit:
		_losgelegt()
		return
	if not Game.main.is_near_view(global_position, 260.0):
		return
	var gaeste := _gaeste()
	_steht = _steht + delta if gaeste > 0 else 0.0
	_leer = 0.0 if gaeste > 0 else _leer + delta
	if gaeste > 0:
		_turbo = maxf(0.0, _turbo - delta)
	var ziel := 0.0
	match _fahrt:
		Fahrt.WARTET:
			if _steht > 0.7 and _weg != 0.0 and not Game.main.completing:
				_fahrt = Fahrt.HIN
				_melde("los")
				_streue_muenzen()
			elif _steht > 0.7 and _weg == 0.0 and _steht - delta <= 0.7:
				_melde("stau")
		Fahrt.HIN:
			ziel = _weg
			if _leer > 3.5:
				_fahrt = Fahrt.ZURUECK
			elif absf(_ort - _weg) < 1.0:
				_fahrt = Fahrt.ENDE
				_steht = 0.0
				_leer = 0.0
				_melde("ende")
		Fahrt.ENDE:
			ziel = _weg
			if _steht > 2.6 or _leer > 1.8:
				_fahrt = Fahrt.ZURUECK
				_melde("zurueck")
		Fahrt.ZURUECK:
			if absf(_ort) < 1.0:
				_fahrt = Fahrt.WARTET
				_steht = -1.2      # wer sitzen bleibt, fährt nach einer Pause noch einmal
	# sanft anfahren und bremsen
	var rest := ziel - _ort
	var soll := signf(rest) * minf(TEMPO * (2.3 if _turbo > 0.0 else 1.0), absf(rest) * 2.4 + 12.0) if absf(rest) > 0.5 else 0.0
	if _fahrt == Fahrt.HIN and _leer > 0.0:
		soll = 0.0              # jemand ist heruntergefallen (oder hochgepupst): sie wartet
	_tempo = move_toward(_tempo, soll, (900.0 if soll == 0.0 else 420.0) * delta)
	if absf(rest) <= absf(_tempo * delta):
		_ort = ziel
		_tempo = 0.0
	else:
		_ort += _tempo * delta
	_tauch = move_toward(_tauch, minf(6.0, gaeste * 3.0), delta * 16.0)
	var hier := _start + Vector2(_ort, sin(_t * 1.7) * 4.0 + _tauch)
	_panzer.position = hier + Vector2(0, -PANZER)
	global_position = hier
	queue_redraw()


## Wie viele stehen gerade auf dem Panzer?
func _gaeste() -> int:
	var n := 0
	for p in Game.main.players:
		var d: Vector2 = p.global_position - (global_position + Vector2(0, -PANZER))
		if p.is_normal() and p.is_on_floor() and absf(d.x) < BREIT * 0.5 + 14.0 and absf(d.y) < 14.0:
			n += 1
	return n


func _melde(was: String) -> void:
	_ruft(_einer(was, 0), 2.2)
	if was == "los":
		Sfx.play("kid", STIMMEN[wer] * 1.2, -8.0)


func _streue_muenzen() -> void:
	if _muenzen_da:
		return
	_muenzen_da = true
	for i in range(2, int(absf(_weg) / T) + 1):
		var c := CoinScript.new()
		get_parent().add_child(c)
		c.global_position = _start + Vector2(signf(_weg) * i * T, -PANZER - 30.0)


func _faehrt() -> bool:
	return _fahrt == Fahrt.HIN or _fahrt == Fahrt.ZURUECK


func _schaut_hin() -> bool:
	return not _faehrt() and _steht <= 0.0


func _hat_zeit() -> bool:
	return not _faehrt()


func _beruehrt(d: Vector2) -> bool:
	return _bereit and absf(d.x) < 70.0 and absf(d.y) < 90.0


func _eigenes(delta: float, _p: Node2D) -> void:
	_ruhe = "schwimmen" if _faehrt() else "stehen"
	if _faehrt():
		_seite = signf(_weg) if _fahrt == Fahrt.HIN else -signf(_weg)
		_summt(delta)
	# der Panzer bleibt über ihrer Mitte, der Kopf schaut vorne heraus (beim Umdrehen gleitet er hinüber)
	_fuss.x = 20.0 * smoothstep(-1.0, 1.0, _blick) * 2.0 - 20.0
	blase_y = move_toward(blase_y, -132.0 if _steht > 0.0 else -66.0, delta * 260.0)   # über den Köpfen der Mitfahrer
	if _turbo > 0.0:
		_blasen_t -= delta * 14.0


func _summt(delta: float) -> void:
	_ton_t -= delta * (1.9 if _turbo > 0.0 else 1.0)
	if _ton_t > 0.0:
		return
	_ton_t = 0.27
	var n: int = MELODIE[_ton_nr % MELODIE.size()]
	_ton_nr += 1
	if n == -99:
		return
	_klang("summen", pow(2.0, n / 12.0), -9.0)
	if _ton_nr % 2 == 0:
		_note(Vector2(_seite * 58.0, -44.0))


## Kleine Note steigt auf
func _note(wo: Vector2) -> void:
	var n := Node2D.new()
	var farbe: Color = TUECHER[_ton_nr % TUECHER.size()]
	n.draw.connect(func() -> void:
		for k in 2:
			var c := Color("2b2160") if k == 0 else farbe
			var dick := 3.0 if k == 0 else 0.0
			Fx.ellipse(n, Vector2(-4, 6), 6.0 + dick * 0.6, 4.6 + dick * 0.6, c)
			n.draw_line(Vector2(1, 6), Vector2(1, -12), c, 2.6 + dick)
			n.draw_line(Vector2(1, -12), Vector2(9, -7), c, 3.2 + dick))
	n.z_index = 7
	get_parent().add_child(n)
	n.global_position = global_position + wo
	var tw := n.create_tween()
	tw.tween_property(n, "position", n.position + Vector2(randf_range(-20, 20), -64), 1.1)
	tw.parallel().tween_property(n, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw.tween_callback(n.queue_free)


func _eigener_pups() -> bool:
	if not _faehrt():
		return false
	_turbo = 1.6
	_sagt(_einer("turbo", 0), 1.6)
	return true


func _draw() -> void:
	PlayerVisual.schatten(self, Vector2(0, _start.y + HOCH - global_position.y + 1.0 if _bereit else 0.0), 44.0, 0.40)
