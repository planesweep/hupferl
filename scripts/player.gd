extends CharacterBody2D
## Eine Spielfigur. Wird von einem Controller, der Tastatur oder (im Demo-Modus) vom Computer gesteuert.
##
## Steuerung Controller: Stick/Steuerkreuz = laufen, A = springen, X oder B = rennen / Seifenblasen,
##                       Y = winken und abklatschen, Tragekissen aufheben und hinlegen, nach unten = PUPSEN, Select/View = Kleinkind-Modus an/aus, Start = Pause
## Tastatur Spieler 1:   Pfeiltasten, Leertaste/Pfeil hoch = springen, Shift = rennen/Blasen, - (Minus) = winken, Pfeil runter = pupsen, Rücktaste = Kleinkind-Modus
## Tastatur Spieler 2:   A/D, W = springen, Q = rennen/Blasen, E = winken, S = pupsen, Tab = Kleinkind-Modus
##
## Formen: "normal", "gross" (Riesenbeere), "mini" (Mini-Beere), "blase" (Blasenstab),
##         "feder" (Flug-Feder: in der Luft nochmal springen + gleiten), "feuer" (Feuer-Chili: Feuerbälle)
## Glitzermuschel: 10 Sekunden unverwundbar (star_time)
## Pupsbohne: 15 Sekunden Raketen-Pupse in der Luft (pups_zeit)

enum State { NORMAL, BUBBLE, CELEBRATE }

const VisualScript := preload("res://scripts/player_visual.gd")
const ShotScript := preload("res://scripts/shot.gd")
const FireballScript := preload("res://scripts/fireball.gd")
const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Pups := preload("res://scripts/pups.gd")

# --- Fahrgefühl (hier kann man herumprobieren!) ---
const WALK := 270.0          # Gehgeschwindigkeit
const RUN := 390.0           # Renngeschwindigkeit
const KID_WALK := 230.0      # Kleinkind-Modus: etwas langsamer
const ACCEL := 2000.0
const AIR_ACCEL := 1400.0
const FRICTION := 2400.0
const GRAVITY := 2300.0
const MAX_FALL := 1000.0
const JUMP := 880.0          # ca. 3,5 Blöcke hoch
const RUN_JUMP := 950.0      # beim Rennen etwas höher
const KID_JUMP := 990.0      # Kleinkind-Modus: höher
const SPRING_JUMP := 1450.0
const STOMP_BOUNCE := 560.0
const MINI_GRAVITY := 0.68   # Mini-Form schwebt
const MINI_JUMP := 1.05
const MAX_SHOTS := 2
const SWIM_GRAVITY := 700.0  # unter Wasser
const SWIM_MAX_FALL := 170.0
const SWIM_STROKE := 300.0
const FLAP_JUMP := 640.0     # Flug-Feder: Flügelschlag in der Luft
const MAX_FLAPS := 3
const GLIDE_FALL := 110.0    # Flug-Feder: so langsam fällt man beim Gleiten (Springen halten)
const FLUG_STEIGEN := 280.0  # Flug-Level: so schnell geht es hoch (Springen halten) ...
const FLUG_SINKEN := 190.0   # ... und so gemütlich wieder runter
const FLUG_AUFTRIEB := 1500.0
const FLUG_GEWICHT := 620.0
const STAR_TIME := 10.0      # Glitzermuschel: so lange unverwundbar
const CURRENT_SPEED := 150.0 # Wasserströmung
const KISSEN_JUMP := 1190.0  # Pupskissen
const PUPS_ZEIT := 15.0      # Pupsbohne: so lange wirkt sie
const PUPS_JUMP := 700.0     # Raketen-Pups in der Luft
const MAX_PUPSE := 3

const SIZES := {"normal": Vector2(28, 44), "gross": Vector2(36, 60), "blase": Vector2(36, 60), "mini": Vector2(16, 24),
		"feder": Vector2(36, 60), "feuer": Vector2(36, 60)}

var entry: Dictionary = {}
var slot := 0
var color := Color.WHITE
var kind := "kb1"
var device := 0
var kid := false
var form := "normal"

var state := State.NORMAL
var facing := 1
var coyote := 0.0
var jump_buffer := 0.0
var invuln := 0.0
var offscreen_time := 0.0
var bubble_time := 0.0
var jump_held := false
var lauf_x := 0.0          # dorthin drückt der Stick gerade (Kisten schieben)
var traegt: Node2D = null  # Tragekissen über dem Kopf
var star_time := 0.0
var pups_zeit := 0.0       # Pupsbohne wirkt noch so lange
var kette := 0             # so viele Gegner hintereinander, ohne den Boden zu berühren
var _luft_pupse := 0
var _pups_pause := 0.0
var _pups_spur := 0.0
var _prev_pups := false
var _air_flaps := 0
var _star_fx := 0.0
var _flug_ton := 0.0

var visual: Node2D
var _shape: RectangleShape2D
var _cs: CollisionShape2D
var _prev_jump := false
var _prev_shoot := false
var _prev_wink := false
var _shoot_cd := 0.0
var _was_on_floor := false
var _safe_pos := Vector2.ZERO
var _safe_timer := 0.0
var _celebrate_timer := 0.0
var _bot_timer := 0.0
var _bot_hold := 0.0
var _bot_shoot := 0.0


func setup(e: Dictionary) -> void:
	entry = e
	slot = e.slot
	kind = e.kind
	device = e.device
	kid = e.kid
	form = e.get("form", "normal")
	color = Game.PLAYER_COLORS[slot]


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 6.0
	_cs = CollisionShape2D.new()
	_shape = RectangleShape2D.new()
	_cs.shape = _shape
	add_child(_cs)
	_apply_shape()
	visual = VisualScript.new()
	visual.player = self
	add_child(visual)
	z_index = 5
	add_to_group("players")


func _apply_shape() -> void:
	var s: Vector2 = SIZES[form]
	_shape.size = s
	_cs.position = Vector2(0, -s.y * 0.5)


func body_size() -> Vector2:
	return SIZES[form]


func is_alive() -> bool:
	return state != State.BUBBLE


func is_normal() -> bool:
	return state == State.NORMAL


func is_big() -> bool:
	return form == "gross" or form == "blase" or form == "feder" or form == "feuer"


func is_invincible() -> bool:
	return star_time > 0.0


func reset_safe_position() -> void:
	_safe_pos = global_position


func _physics_process(delta: float) -> void:
	invuln = maxf(0.0, invuln - delta)
	_shoot_cd = maxf(0.0, _shoot_cd - delta)
	_pups_pause = maxf(0.0, _pups_pause - delta)
	if pups_zeit > 0.0:
		pups_zeit -= delta
		_pups_spur -= delta
		if _pups_spur <= 0.0 and state == State.NORMAL:
			# kleine Wölkchen zeigen, dass die Bohne noch wirkt; am Ende werden sie seltener
			_pups_spur = 0.28 if pups_zeit > 4.0 else 0.65
			Pups.wolke(get_parent(), global_position + Vector2(-facing * 14.0, -14), Vector2(-facing, 0.1), 0.0)
		if pups_zeit <= 0.0:
			Sfx.pups("kurz", 1.7, -10.0)
	if star_time > 0.0:
		star_time -= delta
		_star_fx -= delta
		if _star_fx <= 0.0 and state == State.NORMAL:
			_star_fx = 0.07
			var bunt := Color.from_hsv(fmod(star_time * 0.9, 1.0), 0.75, 1.0)
			Effekte.nachbild(get_parent(), visual._figur.bild, Color(bunt, 0.55))
			if randf() < 0.5:
				Effekte.funkeln(get_parent(), global_position + Vector2(randf_range(-16, 16), -randf_range(10, 54)), bunt, 2, 60.0, 24.0)
	match state:
		State.NORMAL:
			_process_normal(delta)
		State.BUBBLE:
			_process_bubble(delta)
		State.CELEBRATE:
			_process_celebrate(delta)


# ---------------------------------------------------------------- Eingabe

func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k) or Input.is_key_pressed(k)


func _read_input(delta: float) -> Dictionary:
	var x := 0.0
	var jump := false
	var run := false
	var wink := false
	var pups := false
	match kind:
		"joy":
			var ax := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
			if absf(ax) > 0.35:
				x = signf(ax)
			if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT):
				x = -1.0
			if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT):
				x = 1.0
			jump = Input.is_joy_button_pressed(device, JOY_BUTTON_A)
			pups = Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN) or Input.get_joy_axis(device, JOY_AXIS_LEFT_Y) > 0.75
			var x_btn := Input.is_joy_button_pressed(device, JOY_BUTTON_X)
			var b_btn := Input.is_joy_button_pressed(device, JOY_BUTTON_B)
			var y_btn := Input.is_joy_button_pressed(device, JOY_BUTTON_Y)
			run = x_btn or b_btn or Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.5
			if kid:
				# Kleinkind-Modus: jede Taste springt (und macht Blasen)
				jump = jump or x_btn or b_btn or y_btn
				run = jump
			else:
				wink = y_btn
		"kb1":
			x = float(_key(KEY_RIGHT)) - float(_key(KEY_LEFT))
			jump = _key(KEY_SPACE) or _key(KEY_UP) or _key(KEY_ENTER) or _key(KEY_KP_ENTER)
			run = _key(KEY_SHIFT) or _key(KEY_CTRL)
			wink = Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT)
			pups = _key(KEY_DOWN)
		"kb2":
			x = float(_key(KEY_D)) - float(_key(KEY_A))
			jump = _key(KEY_W)
			run = _key(KEY_Q)
			wink = _key(KEY_E)
			pups = _key(KEY_S)
		"bot":
			# Einfacher Computer-Spieler für den Demo-Modus
			x = 1.0
			_bot_timer -= delta
			_bot_hold -= delta
			_bot_shoot -= delta
			if is_on_floor():
				var gap_ahead := not test_move(global_transform.translated(Vector2(36, 0)), Vector2(0, 60))
				if is_on_wall() or gap_ahead or _bot_timer <= 0.0:
					_bot_hold = 0.35
					_bot_timer = randf_range(0.8, 2.5)
			jump = _bot_steigt() if Game.main.fliegen else _bot_hold > 0.0
			if Game.main.underwater:
				# Schwimmzüge, solange die nächste Lücke höher liegt
				jump = _bot_steigt() and fposmod(_bot_timer, 0.36) < 0.18
			run = slot == 0
			if _bot_shoot <= 0.0:
				_bot_shoot = randf_range(0.4, 1.2)
				run = not run
	return {"x": x, "jump": jump, "run": run, "wink": wink, "pups": pups}


# ---------------------------------------------------------------- Normal laufen & springen

func _process_normal(delta: float) -> void:
	var inp := _read_input(delta)
	var on_floor := is_on_floor()
	jump_held = inp.jump
	lauf_x = inp.x

	if inp.jump and not _prev_jump:
		jump_buffer = 0.2 if kid else 0.13
	else:
		jump_buffer -= delta
	if on_floor:
		coyote = 0.18 if kid else 0.1
	else:
		coyote -= delta

	# Seifenblasen / Feuerbälle (Lauf-Taste drücken)
	if inp.run and not _prev_shoot:
		if form == "blase":
			_shoot()
		elif form == "feuer":
			_shoot_fire()
	_prev_shoot = inp.run
	if inp.wink and not _prev_wink and not _trage() and on_floor:
		_winken()
	_prev_wink = inp.wink
	if inp.pups and not _prev_pups and _pups_pause <= 0.0:
		_pupsen()
	_prev_pups = inp.pups

	var swimming: bool = Game.main.underwater
	var speed := KID_WALK if kid else (RUN if inp.run else WALK)
	if swimming:
		speed *= 0.8
	var target: float = inp.x * speed
	var accel: float
	if inp.x != 0.0:
		accel = ACCEL if on_floor else AIR_ACCEL
		facing = int(signf(inp.x))
	else:
		accel = FRICTION if on_floor else AIR_ACCEL * 0.5
	if Game.main.glatt and on_floor and not swimming and not _auf_brett():
		accel *= 0.42 if inp.x != 0.0 else 0.16   # Eis: anfahren dauert, bremsen erst recht
	velocity.x = move_toward(velocity.x, target, accel * delta)

	if swimming:
		_swim(delta, inp)
	elif Game.main.fliegen:
		_fliege(delta, inp)
	else:
		var g: float = GRAVITY * Game.main.gravity_scale
		if form == "mini":
			g *= MINI_GRAVITY
		if velocity.y > 0.0:
			g *= 1.15
		var max_fall := MAX_FALL * (0.55 if (Game.main.gravity_scale < 1.0 or form == "mini") else 1.0)
		velocity.y = minf(velocity.y + g * delta, max_fall)

		if on_floor:
			_air_flaps = 0
			_luft_pupse = 0
		if jump_buffer > 0.0 and coyote > 0.0:
			_do_jump()
		elif pups_zeit > 0.0 and inp.jump and not _prev_jump and not on_floor and _luft_pupse < MAX_PUPSE:
			_raketen_pups()
		elif form == "feder" and inp.jump and not _prev_jump and not on_floor and _air_flaps < MAX_FLAPS:
			_flap()
		# Flug-Feder: Springen halten = gleiten
		if form == "feder" and inp.jump and velocity.y > GLIDE_FALL:
			velocity.y = GLIDE_FALL
		# Kurz drücken = kleiner Sprung, lang drücken = großer Sprung
		if not inp.jump and _prev_jump and velocity.y < -200.0 and not kid:
			velocity.y *= 0.5
	_prev_jump = inp.jump

	var auf: float = Game.main.aufwind_at(global_position + Vector2(0, -8.0))
	if auf > 0.0 and velocity.y > -430.0 * auf:
		# Aufwind: trägt hoch, ganz oben schwebt man
		velocity.y = move_toward(velocity.y, -430.0 * auf, 6400.0 * delta)
		_air_flaps = 0
		_luft_pupse = 0
		coyote = 0.1          # aus dem Wind heraus darf man abspringen
	var fall_speed := velocity.y
	var push: float = Game.main.current_at(global_position + Vector2(0, -body_size().y * 0.5)) * CURRENT_SPEED
	velocity.x += push
	move_and_slide()
	velocity.x -= push
	if is_on_wall():
		velocity.x = 0.0
	_check_bumps()

	var now_floor := is_on_floor()
	if now_floor and not _was_on_floor and fall_speed > 300.0:
		visual.squash(1.25, 0.78)
		if fall_speed > 940.0:
			visual.platt()
			Sfx.play("boing", 0.9, -9.0)
		Effekte.landung(get_parent(), global_position, fall_speed)
	_was_on_floor = now_floor
	_spur(delta, now_floor, inp)

	if now_floor:
		kette = 0
		_safe_timer += delta
		if _safe_timer > 0.3 and _fester_boden():
			_safe_pos = global_position
	else:
		_safe_timer = 0.0

	if Game.main.fliegen and Game.main.is_lava_at(global_position + Vector2(0, -8)):
		# Flug-Level: Lava ist nur heiß am Po, es geht mit Schwung wieder hoch
		velocity.y = -620.0
		visual.aua()
		Sfx.play("boing", 1.3)
		Sfx.play("fire", 1.4, -8.0)
		Fx.burst(get_parent(), global_position, Color(2.0, 0.8, 0.2), 14, 260.0, 7.0, 500.0, 0.6)
	elif global_position.y > Game.main.level_size.y + 120.0 or Game.main.is_lava_at(global_position + Vector2(0, -8)):
		_fell_down()


## Steht die Figur auf etwas, das gleich auch noch da ist? (nicht auf Taktstein, Wackelbrett oder fahrendem Brett)
func _fester_boden() -> bool:
	var fest := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.7:
			if c.get_collider() is AnimatableBody2D or c.get_collider().is_in_group("wechselhaft"):
				return false
			fest = true
	return fest


## Leuchtfarbe je Gegenstand
const ITEM_LICHT := {"beere": Color(1.6, 0.6, 0.7), "mini": Color(0.6, 0.8, 1.7), "blase": Color(0.6, 1.4, 1.6), "herz": Color(1.7, 0.6, 0.9),
		"feder": Color(1.2, 1.3, 1.6), "feuer": Color(1.8, 0.8, 0.3), "muschel": Color(1.3, 0.9, 1.7), "bohne": Color(0.9, 1.5, 0.4)}
var _spur_t := 0.0


## Was die Figur hinter sich lässt: Staub beim Rennen und Bremsen, im Flug-Level jeder seine eigene Spur
func _spur(delta: float, boden: bool, inp: Dictionary) -> void:
	_spur_t -= delta
	if _spur_t > 0.0:
		return
	var v := absf(velocity.x)
	if Game.main.fliegen:
		if boden or v < 30.0:
			return
		_spur_t = 0.11
		var hinten := global_position + Vector2(-facing * 26.0, -6.0)
		match slot:
			0: Effekte.teilchen(get_parent(), hinten, Color(1, 1, 1, 0.7), {"n": 2, "tempo": 40.0, "groesse": 20.0, "zeit": 0.7, "hinten": true, "ende": 1.0})
			1: Effekte.funkeln(get_parent(), hinten, Color(1.5, 1.2, 0.5), 2, 50.0, 22.0)
			2: Effekte.teilchen(get_parent(), hinten, Color(1.7, 0.75, 0.25), {"bild": "schein", "n": 3, "tempo": 60.0, "groesse": 20.0, "zeit": 0.45, "schwere": -80.0, "hell": true, "hinten": true})
			3: Effekte.funkeln(get_parent(), hinten, Color(0.6, 1.0, 1.7), 2, 50.0, 22.0)
	elif Game.main.underwater:
		if v > 60.0:
			_spur_t = 0.22
			Effekte.teilchen(get_parent(), global_position + Vector2(-facing * 20.0, -26), Color(0.9, 1.0, 1.0, 0.8), {"bild": "blase", "n": 2, "tempo": 30.0, "groesse": 10.0, "zeit": 0.9, "schwere": -150.0, "ende": 1.0})
	elif boden and inp.x != 0.0 and signf(velocity.x) != signf(inp.x) and v > 90.0:
		# Vollbremsung
		_spur_t = 0.06
		Effekte.staub(get_parent(), global_position + Vector2(-inp.x * 12.0, 0), 0.4, -inp.x)
	elif boden and v > WALK + 50.0:
		_spur_t = 0.12
		Effekte.staub(get_parent(), global_position + Vector2(-facing * 14.0, 0), 0.3, -facing)


## Tragekissen hinlegen oder aufheben. false = hier liegt keins, dann wird gewunken
func _trage() -> bool:
	if traegt:
		traegt.ablegen()
		return true
	for k in get_tree().get_nodes_in_group("tragekissen"):
		if k.nah_genug(self):
			k.aufheben(self)
			visual.squash(1.12, 0.9)
			return true
	return false


## So heißt die Wink-Taste bei dieser Figur (steht auf dem Knopf über dem Tragekissen)
func wink_taste() -> String:
	return {"kb1": "–", "kb2": "E"}.get(kind, "Y")


## Winken. Steht ein Mitspieler direkt daneben, klatschen sich beide ab.
func _winken() -> void:
	for p in Game.main.players:
		if p == self or not p.is_normal() or not p.is_on_floor():
			continue
		var d: Vector2 = p.global_position - global_position
		if absf(d.x) < 84.0 and absf(d.y) < 30.0:
			facing = 1 if d.x >= 0.0 else -1
			p.facing = -facing
			visual.klatschen()
			p.visual.klatschen()
			Sfx.play("pop", 1.2)
			var mitte: Vector2 = (global_position + p.global_position) * 0.5 + Vector2(0, -46)
			Effekte.sterne(get_parent(), mitte, 6, 300.0)
			Effekte.ring(get_parent(), mitte, Color(1.0, 0.9, 0.5, 0.8), 60.0)
			Effekte.funkeln(get_parent(), mitte, Color(1.4, 1.2, 0.6), 8)
			return
	visual.winken()
	Sfx.play("kid", 1.25 + slot * 0.08, -10.0)


## Pupsen (nach unten drücken). Im Stehen mit Anlauf und viel Theater, im Laufen und unter Wasser sofort.
func _pupsen() -> void:
	_pups_pause = 0.95
	if is_on_floor() and absf(velocity.x) < 40.0:
		visual.pupsen()
	else:
		pups_los()


## Jetzt kommt er raus
func pups_los() -> void:
	Sfx.pups("", 1.0 + slot * 0.07 + (0.5 if form == "mini" else 0.0) - (0.15 if is_big() else 0.0), -1.0)
	var hinten := global_position + Vector2(-facing * 20.0, -body_size().y * 0.35)
	Pups.wolke(get_parent(), hinten, Vector2(-facing, -0.15), 0.9 if is_big() else 0.6)
	Pups.riechen(hinten, self)
	if Game.main.underwater:
		velocity.y = minf(velocity.y, -230.0)   # Bläschen-Antrieb
	visual.squash(0.90, 1.12)


## Pupsbohne: Raketen-Pups in der Luft, unter der Wolke wird jeder Gegner umgeweht
func _raketen_pups() -> void:
	_luft_pupse += 1
	jump_buffer = 0.0
	velocity.y = -PUPS_JUMP
	Sfx.pups("kurz", 0.9 + _luft_pupse * 0.18, 0.0)
	visual.squash(0.78, 1.28)
	Pups.wolke(get_parent(), global_position + Vector2(0, -8), Vector2(0, 1), 0.9)
	Effekte.ring(get_parent(), global_position, Color(0.75, 0.95, 0.4, 0.6), 60.0, 0.3, 0.4)
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: Vector2 = e.global_position - global_position
		if not e.is_defeated() and absf(d.x) < 80.0 and d.y > -10.0 and d.y < 130.0:
			e.defeat()


func _do_jump() -> void:
	jump_buffer = 0.0
	coyote = 0.0
	var v := KID_JUMP if kid else (RUN_JUMP if absf(velocity.x) > WALK + 40.0 else JUMP)
	if form == "mini":
		v *= MINI_JUMP
	velocity.y = -v
	var pitch := 1.0 + slot * 0.06 + randf_range(-0.03, 0.03)
	if form == "mini":
		pitch += 0.4
	elif is_big():
		pitch -= 0.12
	Sfx.play("jump", pitch, -5.0)
	visual.squash(0.75, 1.3)
	Effekte.staub(get_parent(), global_position, 0.5)
	# Echo-Pinguine springen mit
	Game.main.jump_count += 1
	Game.main.last_jump_pos = global_position


## Flug-Feder: Flügelschlag in der Luft
func _flap() -> void:
	_air_flaps += 1
	jump_buffer = 0.0
	velocity.y = -FLAP_JUMP
	Sfx.play("flap", 1.0 + _air_flaps * 0.12, -4.0)
	visual.squash(0.85, 1.2)
	Effekte.ring(get_parent(), global_position + Vector2(0, -6), Color(0.85, 0.95, 1.0, 0.5), 48.0, 0.3, 0.4)
	Effekte.teilchen(get_parent(), global_position + Vector2(0, -14), Color(1, 1, 1, 0.95), {"bild": "blatt", "n": 6, "tempo": 150.0, "groesse": 20.0, "zeit": 0.9, "schwere": 120.0, "bremse": 160.0, "dreh": 160.0, "ende": 0.8})


## Flug-Level: Springen halten = steigen, loslassen = langsam sinken
func _fliege(delta: float, inp: Dictionary) -> void:
	jump_buffer = 0.0
	_flug_ton -= delta
	if inp.jump:
		velocity.y = move_toward(velocity.y, -FLUG_STEIGEN, FLUG_AUFTRIEB * delta)
		if _flug_ton <= 0.0:
			_flug_ton = 0.34
			Sfx.play("flap", 1.0 + slot * 0.12 + randf_range(-0.05, 0.05), -11.0)
	else:
		velocity.y = move_toward(velocity.y, FLUG_SINKEN, FLUG_GEWICHT * delta)


## Computer-Spieler beim Fliegen: sucht ein paar Blöcke voraus die nächste Lücke und hält deren Mitte
func _bot_steigt() -> bool:
	var m: Node = Game.main
	var tx := floori(global_position.x / m.T)
	var hier := floori((global_position.y - 24.0) / m.T)
	var oben := 0
	var unten: int = m.rows - 1
	for x in range(tx, tx + 4):
		var bester := Vector2i(-1, -1)
		var weg := 999
		var y := 0
		while y < m.rows:
			if m.cell(x, y) in ["#", "L", "=", "B", "?", "W", "H", "R", "a"]:
				y += 1
				continue
			var a := y
			while y < m.rows and not m.cell(x, y) in ["#", "L", "=", "B", "?", "W", "H", "R", "a"]:
				y += 1
			var d := 0 if hier >= a and hier < y else mini(absi(hier - a), absi(hier - y + 1))
			if y - a >= 3 and d < weg:
				weg = d
				bester = Vector2i(a, y - 1)
		if bester.x >= 0 and maxi(oben, bester.x) + 2 <= mini(unten, bester.y):
			oben = maxi(oben, bester.x)
			unten = mini(unten, bester.y)
	return global_position.y - 24.0 > (oben + unten + 1) * 0.5 * m.T + slot * 14.0


## Unter Wasser: langsam sinken, jeder Druck auf Springen ist ein Schwimmzug nach oben
func _swim(delta: float, inp: Dictionary) -> void:
	var g: float = SWIM_GRAVITY * Game.main.gravity_scale
	if inp.jump:
		g *= 0.5   # Taste halten = langsamer sinken
	velocity.y = minf(velocity.y + g * delta, SWIM_MAX_FALL)
	if inp.jump and not _prev_jump:
		velocity.y = maxf(minf(velocity.y, 0.0) - SWIM_STROKE * (0.9 if form == "mini" else 1.0), -SWIM_STROKE * 1.2)
		if pups_zeit > 0.0:
			velocity.y *= 1.45
			Sfx.pups("kurz", 1.2, -4.0)
			Pups.wolke(get_parent(), global_position, Vector2(0, 1), 0.5)
		jump_buffer = 0.0
		Sfx.play("swim", 1.0 + slot * 0.05 + randf_range(-0.05, 0.05), -4.0)
		visual.squash(0.85, 1.15)
		if randf() < 0.7:
			Fx.burst(get_parent(), global_position + Vector2(0, -body_size().y), Color(1, 1, 1, 0.7), 3, 60.0, 4.0, -150.0, 0.6)


## Holz und Taktsteine sind nicht glatt
func _auf_brett() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.7 and c.get_collider() is Node and c.get_collider().is_in_group("oneway"):
			return true
	return false


func _check_bumps() -> void:
	# Mit dem Kopf gegen einen Block gestoßen?
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7:
			var col := c.get_collider()
			if col and col.has_method("bump"):
				col.bump(self)
				return


func _shoot() -> void:
	if _shoot_cd > 0.0 or get_tree().get_nodes_in_group("shots_%d" % slot).size() >= MAX_SHOTS:
		return
	_shoot_cd = 0.25
	var s := ShotScript.new()
	s.dir = float(facing)
	s.add_to_group("shots_%d" % slot)
	get_parent().add_child(s)
	s.global_position = global_position + Vector2(facing * 26.0, -body_size().y * 0.55)
	if s.schnee:
		Sfx.play("throw", randf_range(1.2, 1.4), -4.0)
	else:
		Sfx.play("shoot", randf_range(0.95, 1.1), -3.0)
	visual.squash(1.12, 0.9)
	visual.werfen()


func _shoot_fire() -> void:
	if _shoot_cd > 0.0 or get_tree().get_nodes_in_group("fire_%d" % slot).size() >= MAX_SHOTS:
		return
	_shoot_cd = 0.22
	var f := FireballScript.new()
	f.dir = float(facing)
	f.add_to_group("fire_%d" % slot)
	get_parent().add_child(f)
	f.global_position = global_position + Vector2(facing * 24.0, -body_size().y * 0.55)
	Sfx.play("fire", randf_range(0.95, 1.1), -4.0)
	visual.squash(1.12, 0.9)
	visual.werfen()


func _fell_down() -> void:
	if kid:
		# Kleinkind-Modus: einfach zurück auf den letzten sicheren Boden
		global_position = _safe_pos if _safe_pos != Vector2.ZERO else Game.main.respawn_point
		velocity = Vector2.ZERO
		invuln = 1.2
		Sfx.play("pop")
		Fx.burst(get_parent(), global_position + Vector2(0, -24), Color(1, 0.9, 0.4), 14, 220.0, 7.0, 200.0)
	else:
		die()


# ---------------------------------------------------------------- Items, Treffer, Blase

func collect_item(item_kind: String) -> void:
	match item_kind:
		"gross":
			if form == "normal" or form == "mini":
				set_form("gross")
				Sfx.play("powerup")
			else:
				Game.add_coins(5)
				Sfx.play("coin")
		"mini":
			set_form("mini")
			Sfx.play("powerup", 1.6)
		"blase":
			set_form("blase")
			Sfx.play("powerup", 1.2)
		"herz":
			Game.add_life()
		"feder":
			set_form("feder")
			Sfx.play("powerup", 1.35)
		"feuer":
			set_form("feuer")
			Sfx.play("powerup", 0.9)
		"muschel":
			star_time = STAR_TIME
			Sfx.play("star")
			Game.main.hud.toast("Unverwundbar!", Color.from_hsv(randf(), 0.6, 1.0))
		"bohne":
			pups_zeit = PUPS_ZEIT
			Sfx.pups("lang")
			Pups.wolke(get_parent(), global_position + Vector2(-facing * 16.0, -18), Vector2(-facing, -0.2), 1.0)
			Game.main.hud.toast("Raketen-Pups! In der Luft nochmal springen!", Color("c8ec78"))
	Effekte.verwandlung(get_parent(), global_position, ITEM_LICHT.get(item_kind, Color(1.5, 1.3, 0.6)))


func set_form(f: String, animate: bool = true) -> void:
	if f == form:
		return
	var was := form
	form = f
	entry.form = f
	_apply_shape()
	visual.form_changed(was, animate)


func hurt() -> void:
	if state != State.NORMAL or invuln > 0.0 or kid or star_time > 0.0:
		return
	if is_big():
		set_form("normal")
		invuln = Game.schutzzeit()
		visual.aua()
		Game.main.hit_stop(0.05)
		Sfx.play("powerdown")
		return
	die()


func die() -> void:
	if state != State.NORMAL:
		return
	star_time = 0.0
	pups_zeit = 0.0
	set_form("normal", false)
	Game.main.player_died(self)


func enter_bubble(silent: bool = false) -> void:
	state = State.BUBBLE
	lauf_x = 0.0
	bubble_time = 0.0
	offscreen_time = 0.0
	velocity = Vector2(0, -150)
	if not silent:
		visual.aua()
		Sfx.play("bubble")


func _process_bubble(delta: float) -> void:
	bubble_time += delta
	var target: Node2D = Game.main.nearest_alive_player(global_position, self)
	var dest: Vector2 = target.global_position + Vector2(0, -40) if target else Game.main.camera.global_position
	var to := dest - global_position
	var dist := to.length()
	var speed := 240.0 + maxf(0.0, dist - 300.0) * 1.5
	var desired := to.normalized() * minf(speed, dist * 4.0) if dist > 1.0 else Vector2.ZERO
	var inp := _read_input(delta)
	desired.x += inp.x * 120.0
	desired.y += sin(bubble_time * 3.0) * 30.0
	velocity = velocity.lerp(desired, clampf(3.0 * delta, 0.0, 1.0))
	global_position += velocity * delta
	if target and bubble_time > 0.8 and not Game.main.game_over \
			and global_position.distance_to(target.global_position + Vector2(0, -24)) < 48.0:
		_pop(target)


func _pop(target: Node2D) -> void:
	state = State.NORMAL
	global_position = target.global_position + Vector2(0, -2)
	velocity = Vector2(0, -450)
	invuln = 1.5
	_prev_jump = true
	jump_buffer = 0.0
	coyote = 0.0
	# lieber dorthin, wo der andere zuletzt fest stand: gerade springt er vielleicht über eine Grube
	_safe_pos = target._safe_pos if target._safe_pos.distance_to(target.global_position) < 500.0 else target.global_position
	Sfx.play("pop")
	Effekte.ring(get_parent(), global_position + Vector2(0, -28), Color(0.7, 0.95, 1.0, 0.8), 84.0)
	Effekte.teilchen(get_parent(), global_position + Vector2(0, -28), Color(0.85, 1.0, 1.0, 0.95), {"bild": "blase", "n": 14, "tempo": 260.0, "groesse": 13.0, "zeit": 0.6, "schwere": 420.0, "flaeche": 26.0})


func respawn(pos: Vector2) -> void:
	state = State.NORMAL
	global_position = pos
	velocity = Vector2.ZERO
	invuln = 2.0
	offscreen_time = 0.0
	_safe_pos = pos


func spring_bounce() -> void:
	velocity.y = -SPRING_JUMP
	coyote = 0.0
	jump_buffer = 0.0
	Sfx.play("spring")
	visual.squash(0.7, 1.35)
	Effekte.ring(get_parent(), global_position, Color(1.0, 0.95, 0.7, 0.7), 80.0, 0.35, 0.3)
	Effekte.teilchen(get_parent(), global_position, Color(1.4, 1.2, 0.6), {"bild": "funken", "n": 10, "tempo": 420.0, "groesse": 24.0, "zeit": 0.6, "faecher": 16.0, "hell": true, "bremse": 300.0, "flaeche": 14.0, "ende": 0.0})


func kissen_bounce(kraft: float = KISSEN_JUMP) -> void:
	velocity.y = -kraft
	coyote = 0.0
	jump_buffer = 0.0
	_luft_pupse = 0
	visual.squash(0.72, 1.32)


func stomp_bounce() -> void:
	velocity.y = -(STOMP_BOUNCE * 1.4 if jump_held else STOMP_BOUNCE)
	coyote = 0.0
	visual.squash(0.8, 1.2)


func set_kid(v: bool) -> void:
	kid = v
	entry.kid = v
	Fx.burst(get_parent(), global_position + Vector2(0, -30), Color(1, 0.85, 0.3), 16, 200.0, 6.0, 0.0, 0.5)


# ---------------------------------------------------------------- Jubeln im Ziel

func celebrate() -> void:
	if state == State.BUBBLE:
		var t: Node2D = Game.main.nearest_alive_player(global_position, self)
		if t:
			global_position = t.global_position
		velocity = Vector2.ZERO
	state = State.CELEBRATE
	_celebrate_timer = randf() * 0.4


func _process_celebrate(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	move_and_slide()
	if is_on_floor():
		# ein Freudensprung, dann tanzt jede Figur ihren eigenen Tanz
		_celebrate_timer -= delta
		if _celebrate_timer <= 0.0:
			velocity.y = -620.0
			_celebrate_timer = 99.0
			visual.squash(0.8, 1.25)
