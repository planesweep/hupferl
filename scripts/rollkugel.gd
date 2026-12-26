extends CharacterBody2D
## Riesenkugel ("@" im Level): Sind die Spieler ein Stück daran vorbei, plumpst sie dort vom Himmel und rollt hinterher. Lauft!
## Sie hüpft über einzelne Stufen, überrollt Gegner und zerplatzt an einer Wand ab zwei Kacheln oder fällt in die nächste Grube.
## Je Welt anders: Heuballen, Schneeball, Riesenperle, Gewitterkugel, Lavabrocken, Kristallkugel, Donut-Kugel.
## Bei Normal ist sie etwas langsamer als eine gehende Figur: Wer nicht trödelt, entkommt. Kleinkinder rollt sie nur platt.
## Sind alle in Blasen, verschwindet sie und wartet wieder an ihrem Platz.

const Effekte := preload("res://scripts/effekte.gd")
const PlayerVisual := preload("res://scripts/player_visual.gd")
const KUGEL := preload("res://shaders/welt/rollkugel.gdshader")
const T := 48.0
const R := 66.0
const WELTEN := ["wiese", "schnee", "wasser", "wolken", "vulkan", "drache", "finale"]
const SPLITTER := [Color("e8c25a"), Color("ffffff"), Color("ffe4f0"), Color("9a94d8"), Color("ff8a3c"), Color("d08aff"), Color("ff8ac0")]
const WEITE := 70.0         # so viele Kacheln rollt sie höchstens

var _state := "wartet"      # wartet, faellt, rollt, weg
var _heim := Vector2.ZERO
var _welt := 0
var _dreh := 0.0
var _leer_t := 0.0          # so lange ist schon niemand mehr rechts von ihr
var _staub_t := 0.0
var _grollen_t := 0.0
var _steckt := 0.0
var _decke := -INF          # Unterkante der Decke über ihrem Platz (Höhle), -INF = freier Himmel
var _platt := {}            # Kleinkinder, die sie in diesem Durchgang schon überrollt hat
var _bild: ColorRect


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	z_index = 4
	_welt = maxi(0, WELTEN.find(Game.main.theme_name))
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = R - 6.0
	cs.shape = c
	add_child(cs)
	_bild = ColorRect.new()
	_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bild.size = Vector2(R, R) * 2.2
	_bild.position = -_bild.size * 0.5
	var mat := ShaderMaterial.new()
	mat.shader = KUGEL
	mat.set_shader_parameter("welt", _welt)
	mat.set_shader_parameter("bild_groesse", _bild.size)
	_bild.material = mat
	add_child(_bild)
	visible = false
	add_to_group("licht")
	(func() -> void:
		_heim = global_position
		for y in range(floori(_heim.y / T) - 2, -1, -1):
			if Game.main.is_solid(floori(_heim.x / T), y):
				_decke = (y + 1) * T
				break).call_deferred()


func _tempo() -> float:
	return [205.0, 250.0, 295.0][Game.schwierigkeit] * (0.8 if Game.main.underwater else 1.0)   # so viel langsamer schwimmt man auch


## In dunklen Höhlen (scripts/dunkelheit.gd) sieht man sie kommen
func licht_radius() -> float:
	return R * 2.2 if visible else 0.0


func _physics_process(delta: float) -> void:
	match _state:
		"wartet":
			for p in Game.main.players:
				var d: float = p.global_position.x - _heim.x
				if p.is_normal() and d > 4.5 * T and d < 14.0 * T:
					_los()
					return
		"faellt", "rollt":
			_rolle(delta)
		"weg":
			# erst wieder scharf, wenn alle zurück am Checkpoint davor sind
			var rechts := false
			for p in Game.main.alive_players():
				rechts = rechts or p.global_position.x > _heim.x + 2.0 * T
			_leer_t = 0.0 if rechts or Game.main.alive_players().is_empty() else _leer_t + delta
			if _leer_t > 0.5:
				_state = "wartet"


func _los() -> void:
	_state = "faellt"
	_leer_t = 0.0
	_steckt = 0.0
	_platt.clear()
	visible = true
	var r: Rect2 = Game.main.camera.view_rect()
	global_position = Vector2(_heim.x, maxf(minf(_heim.y - 5.0 * T, r.position.y - R), _decke + R - 4.0))
	velocity = Vector2(0, 300)
	Sfx.play("boss_hit", 0.5, -3.0)
	Game.main.hud.toast("Lauft!", Color("ffd23b"))


func _rolle(delta: float) -> void:
	# niemand mehr da: kurz bevor es am Checkpoint weitergeht (main.gd: 1,6 s), ist sie weg
	_leer_t = _leer_t + delta if Game.main.alive_players().is_empty() else 0.0
	if _leer_t > 1.4:
		_ende(false)
		return
	velocity.y = minf(velocity.y + 2000.0 * delta, 1000.0)
	if _state == "rollt":
		var ziel := _tempo()
		var vorn := INF
		for p in Game.main.players:
			if p.is_normal() and p.global_position.x > global_position.x - R:
				vorn = minf(vorn, p.global_position.x - global_position.x)
		if vorn < INF:
			# bleibt dran, aber gibt denen, die stolpern, eine Chance
			ziel *= 1.22 if vorn > [9.0, 7.5, 6.0][Game.schwierigkeit] * T else (0.86 if vorn < 3.2 * T else 1.0)
		# auf der Rutsche (Zuckerguss, Strömung) kommt auch sie in Fahrt
		ziel += Game.main.current_at(global_position + Vector2(0, R - 14.0)) * 110.0
		velocity.x = move_toward(velocity.x, ziel, 420.0 * delta)
	var fall := velocity.y
	move_and_slide()
	if _state == "faellt" and is_on_floor():
		_state = "rollt"
		_krach(12.0, 0.4)
	elif is_on_floor() and fall > 420.0:
		velocity.y = -fall * 0.28
		_krach(5.0, 0.2)
	if _state == "rollt" and is_on_wall():
		_an_der_wand(delta)
	else:
		_steckt = 0.0
	_dreh += velocity.x * delta / R
	_bild.material.set_shader_parameter("dreh", _dreh)
	_grollen_t -= delta
	if _grollen_t <= 0.0 and is_on_floor():
		_grollen_t = 0.34
		if Game.main.is_near_view(global_position, 200.0):
			Sfx.play("shake", 1.5, -15.0)
			Game.main.camera.shake(2.0, 0.2)
	_staub_t -= delta
	if _staub_t <= 0.0 and is_on_floor():
		_staub_t = 0.11
		Effekte.staub(get_parent(), global_position + Vector2(-R * 0.6, R - 6.0), 0.5, -1.0)
	_trifft()
	if Game.main.is_lava_at(global_position):
		Effekte.funkeln(get_parent(), global_position, Color(1.8, 0.8, 0.25), 18, 420.0, 34.0, 0.8)
		Sfx.play("fire", 0.7, -4.0)
		_ende(false)
	elif global_position.y > Game.main.level_size.y + 160.0 or global_position.x > _heim.x + WEITE * T:
		_ende(false)
	queue_redraw()


## Eine Stufe hüpft sie hinauf, an einer hohen Wand zerplatzt sie
func _an_der_wand(delta: float) -> void:
	_steckt += delta
	var x := global_position.x + R + 8.0
	var unten := global_position.y + R - 10.0
	if not Game.main.is_solid_at(Vector2(x, unten - T)) and is_on_floor() and _steckt < 0.5:
		velocity = Vector2(_tempo(), -720.0)
	elif _steckt > 0.12:
		_ende(true)


func _trifft() -> void:
	for p in Game.main.players:
		if not p.is_normal():
			continue
		var s: Vector2 = p.body_size()
		var mitte: Vector2 = p.global_position + Vector2(0, -s.y * 0.5)
		if mitte.distance_to(global_position) < R + s.x * 0.32:
			if p.star_time > 0.0:
				_ende(true)
				return
			if p.kid and not _platt.has(p):
				_platt[p] = true
				p.visual.platt()
				Sfx.play("boing", 0.8, -4.0)
			p.hurt()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_defeated() and e.global_position.distance_to(global_position) < R + 20.0:
			e.defeat()


func _krach(staerke: float, dauer: float) -> void:
	if Game.main.is_near_view(global_position, 120.0):
		Game.main.camera.shake(staerke, dauer)
		Sfx.play("shake", 0.9, -4.0)
	Effekte.staub(get_parent(), global_position + Vector2(0, R), 1.4)


func _ende(platzt: bool) -> void:
	if platzt:
		Sfx.play("break", 0.6)
		Game.main.camera.shake(8.0, 0.35)
		Effekte.teilchen(get_parent(), global_position, SPLITTER[_welt], {"bild": "bausch", "n": 26, "tempo": 460.0, "groesse": 34.0, "zeit": 1.0, "schwere": 900.0, "dreh": 300.0, "ende": 0.6, "flaeche": 40.0})
		Effekte.sterne(get_parent(), global_position, 8, 420.0)
		# Belohnung für alle, die schnell genug waren
		Game.add_coins(5)
	_state = "weg"
	_leer_t = 0.0
	visible = false
	velocity = Vector2.ZERO


func _draw() -> void:
	if _state in ["faellt", "rollt"]:
		var y: float = Game.main.ground_y_below(global_position.x, global_position.y) - global_position.y
		# beim Fallen von weit oben zeigt der Schatten, wo sie landet
		if y < 1500.0:
			PlayerVisual.schatten(self, Vector2(0, y + 1.0), 60.0, 0.6 if y < 500.0 else 0.4)
