extends CharacterBody2D
## Endgegner. Im Level "K", die Art steht im Level-Kopf (; boss=1 bis 4).
##   1 = König Grumpel   (läuft, springt, Bodenwellen rollen los; danach kurz schwindelig = Chance!)
##   2 = Frost-Grumpel   (wirft Schneebälle, rutscht durch die Arena und knallt an die Wand = Chance!)
##   3 = Sturmvogel      (fliegt oben, stürzt herab und ruht kurz am Boden)
##   4 = Vulkan-König    (springt UND wirft Feuerbälle, ruft Helfer)
##   5 = Krake Krakus    (unter Wasser: schwimmt, spritzt Tinte, sinkt zum Ausruhen auf den Boden)
##   6 = Schattendrache  (fliegt, speit Feuer, stürzt herab und ruht kurz)
##   7 = Papa-Kopf       (als Knetfigur: schwebt, spuckt Feuer aus dem Mund, schießt aus
##                        den Augen, plumpst in den Boden. Wer draufhüpft, bei dem kneift er die Augen zu.)
## Die Bilder rechnet das Studio (tools/studio/boss_studio.gd) nach art/figuren/boss_*.png.
## Draufspringen = 2 Schaden, Seifenblase = 1 Schaden.
## Wie schwer sie wirklich sind, misst tools/test_schwierigkeit.gd. Nach einem Treffer bringen sich die Grumpels mit einem Satz
## in Sicherheit, damit man nicht auf ihnen herumhüpfen kann, bis sie umfallen.

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const ProjectileScript := preload("res://scripts/boss_projectile.gd")
const WelleScript := preload("res://scripts/boss_welle.gd")
const Pups := preload("res://scripts/pups.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const PlayerVisual := preload("res://scripts/player_visual.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")
const BossShader := preload("res://shaders/figuren/boss.gdshader")
const BILDER := {1: "grumpel", 2: "frost", 3: "vogel", 4: "vulkan", 5: "krake", 6: "drache", 7: "papa"}

const CONFIG := {
	1: {"name": "König Grumpel", "hp": 8, "size": Vector2(100, 86), "scale": 2.7},
	2: {"name": "Frost-Grumpel", "hp": 8, "size": Vector2(100, 86), "scale": 2.7},
	3: {"name": "Sturmvogel", "hp": 10, "size": Vector2(110, 80), "scale": 3.2},
	4: {"name": "Vulkan-König", "hp": 12, "size": Vector2(116, 100), "scale": 3.1},
	5: {"name": "Krake Krakus", "hp": 8, "size": Vector2(110, 96), "scale": 3.0},
	6: {"name": "Schattendrache", "hp": 8, "size": Vector2(150, 200), "scale": 0.72},
	7: {"name": "Papa-Kopf", "hp": 12, "size": Vector2(170, 265), "scale": 0.43},
}

## Papa-Kopf: Maße in Spielpixeln, Augen und Mund in Studio-Einheiten (x nach rechts, y nach oben, Kinn = 0)
const PAPA_H := 265.0
const PAPA_W := 190.0
const PAPA_EYES := [Vector2(-0.20, 1.19), Vector2(0.34, 1.19)]
const PAPA_MOUTH := Vector2(0.07, 0.50)

## Drachenmaul in Studio-Einheiten (Blick nach rechts, Füße = 0)
const DRAGON_MOUTH := Vector2(0.72, 1.73)
const DRACHE_RUHT := 145.0   # so hoch ist er, wenn er ausruht (ein normaler Sprung schafft 168)

var variant := 1
var display_name := ""
var max_hp := 6
var hp := 6
var active := false
var dir := -1.0

var _size := Vector2(100, 86)
var _scale := 2.7
var _t := 0.0
var _action_t := 2.0
var _invuln := 0.0
var _blitz := 0.0         # heller Schein nach einem Treffer, klingt weich ab
var _dizzy := 0.0
var _windup := 0.0
var _dead := false
var _dead_t := 0.0
var _was_air := false
var _floor_y := 0.0
var _state := "fly"
var _dive_target := Vector2.ZERO
var _rest_t := 0.0
var _feather_t := 1.0
var _next_action := "jump"
var _swim_t := 0.0
var _count := 0
var _breath_n := 0
var _breath_t := 0.0
var _bild: Sprite2D
var _mat: ShaderMaterial
var _hinten: Node2D       # Schatten und Schein hinter der Figur
var _vorne: Node2D        # Glut, Sternchen
var _daten: Dictionary = {}
var _anim := ""
var _anim_t := 0.0        # läuft in Bildern
var _blick := -1.0        # Umdrehen, siehe scripts/drehung.gd
var _nachwurf := 0.0      # Arm schwingt nach dem Werfen durch
var _spritz := 0.0        # Krake spritzt gerade
var _aufprall := 0.0
var _jaw := 0.0         # 0 = Mund zu, 1 = ganz offen
var _eyes_shut := 0.0   # Sekunden, die die Augen noch zugekniffen sind
var _glow := 0.0        # Augen glühen (0..1)
var _sink := 0.0        # so tief steckt der Kopf im Boden (Pixel)
var _squash := 0.0      # Plattdrück-Wackeln nach einem Treffer
var _volley := 0
var _spruenge := 0      # so viele Sprünge kommen gleich noch hinterher
var _satz := false      # nach einem Treffer: mit einem Satz in Sicherheit
var _ansturm := 0.0     # Frost-Grumpel rutscht gerade
var _kette_lief := false
var _tempo := 1.0


func _ready() -> void:
	var cfg: Dictionary = CONFIG.get(variant, CONFIG[1])
	display_name = cfg.name
	max_hp = Game.boss_leben(cfg.hp)
	hp = max_hp
	_size = cfg.size
	_scale = cfg.scale
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = _size
	cs.shape = r
	cs.position = Vector2(0, -_size.y * 0.5)
	add_child(cs)
	add_to_group("boss")
	z_index = 4
	_daten = FigurAnim.BOSS[BILDER.get(variant, "grumpel")]
	_hinten = Node2D.new()
	_hinten.draw.connect(_male_hinten)
	add_child(_hinten)
	_bild = Sprite2D.new()
	_bild.texture = FigurAnim.bogen("boss_" + BILDER.get(variant, "grumpel"))
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bild.hframes = _daten.spalten
	_bild.vframes = ceili(_daten.bilder / float(_daten.spalten))
	_mat = ShaderMaterial.new()
	_mat.shader = BossShader
	_bild.material = _mat
	add_child(_bild)
	_vorne = Node2D.new()
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	_floor_y = global_position.y
	_spiele("schweben" if variant == 7 else ("schwimmen" if variant == 5 else ("fliegen" if variant in [3, 6] else "stehen")))
	if variant == 7:
		# vor dem Kampf guckt er nur halb aus dem Boden
		_sink = PAPA_H * 0.5


func activate() -> void:
	active = true
	# jetzt erst steht fest, wie viele mitspielen
	max_hp = Game.boss_leben(CONFIG[variant].hp)
	hp = max_hp
	_tempo = Game.boss_tempo()
	_floor_y = global_position.y
	_action_t = 1.8
	if variant == 3 or variant == 6:
		_state = "rise"
	elif variant == 5:
		_state = "swim"
	elif variant == 7:
		_state = "emerge"
		Sfx.papa("start", "kuckuck", 1.0, 0.0, true)


func _phase2() -> bool:
	return hp <= max_hp / 2


func _target() -> Node2D:
	return Game.main.nearest_alive_player(global_position)


func _bounds() -> Vector2:
	return Vector2(Game.main.arena_left + 70.0, Game.main.level_size.x - 70.0)


# ---------------------------------------------------------------- Ablauf

func _physics_process(delta: float) -> void:
	_t += delta
	_invuln = maxf(0.0, _invuln - delta)
	_eyes_shut = maxf(0.0, _eyes_shut - delta)
	_squash = maxf(0.0, _squash - delta)
	_zeige(delta)
	if _dead:
		_dead_t += delta
		velocity.y += 1800.0 * delta
		global_position += velocity * delta
		rotation += delta * 6.0
		if _dead_t > 2.0:
			queue_free()
		return
	if not active or Game.main.completing:
		return
	match variant:
		1: _ai_jumper(delta)
		2: _ai_thrower(delta)
		3: _ai_flyer(delta)
		5: _ai_kraken(delta)
		6: _ai_dragon(delta)
		7: _ai_papa(delta)
		_: _ai_final(delta)
	_check_players()


func _gravity_move(delta: float) -> void:
	velocity.y = minf(velocity.y + 2300.0 * delta, 1200.0)
	move_and_slide()
	if is_on_wall():
		dir = -dir


func _land_check() -> bool:
	var landed := is_on_floor() and _was_air
	_was_air = not is_on_floor()
	return landed


func _ai_jumper(delta: float, allow_throw: bool = false) -> void:
	var target := _target()
	if _land_check():
		_on_land()
	if is_on_floor():
		if _dizzy > 0.0:
			_dizzy -= delta
			velocity.x = 0.0
		else:
			if target:
				dir = signf(target.global_position.x - global_position.x)
				if dir == 0.0:
					dir = 1.0
			velocity.x = dir * ((85.0 if variant == 1 else 105.0) if _phase2() else 65.0) * _tempo
			_action_t -= delta * _tempo
			if _action_t <= 0.0:
				if _satz:
					# getroffen: weg hier, auf die andere Seite der Arena
					_satz = false
					var b := _bounds()
					dir = 1.0 if global_position.x < (b.x + b.y) * 0.5 else -1.0
					velocity = Vector2(dir * 380.0, -1000.0)
					_action_t = 0.9
					Sfx.play("jump", 0.5)
				elif allow_throw and _next_action == "throw":
					_next_action = "jump"
					_windup = 0.6
					_action_t = 1.6
				else:
					_next_action = "throw"
					velocity.y = -1000.0
					# zielt auf den Spieler
					var weg := target.global_position.x - global_position.x if target else dir * 200.0
					velocity.x = clampf(weg / 0.87, -260.0, 260.0) * _tempo * (0.8 if variant == 1 else 1.0)
					_action_t = 1.2 if _phase2() else 1.7
					if _spruenge == 0 and _phase2() and not _kette_lief:
						_spruenge = 1
						_kette_lief = true
					else:
						_kette_lief = false
					Sfx.play("jump", 0.5)
	if _windup > 0.0:
		velocity.x = 0.0
		_windup -= delta
		if _windup <= 0.0:
			_nachwurf = 0.25
			_throw("fire", 4)
	_gravity_move(delta)


func _on_land() -> void:
	Game.main.camera.shake(8.0, 0.35)
	Sfx.play("shake")
	Fx.dust(get_parent(), global_position + Vector2(-40, 0))
	Fx.dust(get_parent(), global_position + Vector2(40, 0))
	_aufprall = 0.16
	# König Grumpel ist der erste Endgegner: seine Wellen kommen erst in der zweiten Hälfte (bei Schwer von Anfang an)
	# und der Vulkan-König fängt nur bei Leicht so sanft an
	var mit_welle: bool = _phase2() or Game.schwierigkeit == 2 or (variant == 4 and Game.schwierigkeit == 1)
	for seite in ([-1.0, 1.0] if mit_welle else []):
		var w := WelleScript.new()
		w.velocity = Vector2(seite * 220.0 * _tempo, 0)
		w.weite = [220.0, 310.0, 520.0 if variant == 1 else 400.0][Game.schwierigkeit] * (0.8 if variant == 1 else 1.0)
		w.feuer = variant == 4
		get_parent().add_child(w)
		w.global_position = global_position + Vector2(seite * 62.0, 0)
	if variant == 4 and _phase2() and _spruenge == 0:
		_fontaene()
	if _spruenge > 0:
		# gleich noch einmal!
		_spruenge -= 1
		_action_t = 0.3
		_next_action = "jump"
		return
	_dizzy = Game.boss_pause(1.4)
	_pupst()
	if _phase2() and get_tree().get_nodes_in_group("enemies").size() < 2:
		var k := "hopper" if variant == 4 else "walker"
		for side in [-1.0, 1.0]:
			var e := EnemyScript.new()
			e.kind = k
			e.dir = side
			get_parent().add_child(e)
			e.global_position = global_position + Vector2(side * 90.0, -10)


func _ai_thrower(delta: float) -> void:
	_land_check()
	var b := _bounds()
	if _dizzy > 0.0:
		_dizzy -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	elif _ansturm > 0.0:
		_rutsche(delta, b)
	elif _windup > 0.0:
		velocity.x = 0.0
		_windup -= delta
		if _windup <= 0.0:
			if _next_action == "rutschen":
				_ansturm = 1.0
				Sfx.play("swim", 0.6)
			else:
				_nachwurf = 0.25
				_throw("snow", 5 if _phase2() else 3)
				_action_t = 1.5 if _phase2() else 2.1
	else:
		velocity.x = dir * (90.0 if _phase2() else 60.0) * _tempo
		if (global_position.x < b.x and dir < 0.0) or (global_position.x > b.y and dir > 0.0):
			dir = -dir
		_action_t -= delta * _tempo
		if _action_t <= 0.0 and is_on_floor():
			_count += 1
			# jeder dritte Angriff ist die Rutschpartie, nach einem Treffer kommt sie sofort
			_next_action = "rutschen" if _satz or _count % 3 == 0 else "throw"
			_windup = 0.8 / _tempo if _next_action == "rutschen" else 0.6
			var target := _target()
			if target:
				dir = signf(target.global_position.x - global_position.x)
			if _satz:
				dir = 1.0 if global_position.x < (b.x + b.y) * 0.5 else -1.0
				_satz = false
	_gravity_move(delta)


## Bauchlandung auf dem Eis: rutscht bis zur Wand, knallt dagegen und ist schwindelig
func _rutsche(delta: float, b: Vector2) -> void:
	velocity.x = dir * (430.0 if _phase2() else 370.0) * _tempo
	_feather_t -= delta
	if _feather_t <= 0.0:
		_feather_t = 0.05
		Effekte.staub(get_parent(), global_position + Vector2(-dir * 40.0, 0), 0.6, -dir)
	if (global_position.x < b.x and dir < 0.0) or (global_position.x > b.y and dir > 0.0):
		_ansturm = 0.0
		_dizzy = Game.boss_pause(1.6)
		velocity.x = -dir * 170.0
		velocity.y = -260.0
		_action_t = 1.0
		_aufprall = 0.2
		Game.main.camera.shake(9.0, 0.4)
		Sfx.play("shake")
		Effekte.staub(get_parent(), global_position + Vector2(dir * 40.0, -20), 1.3)
		_pupst()
		if _phase2():
			# von oben rieselt Schnee
			var target := _target()
			for i in 4:
				var p := ProjectileScript.new()
				p.kind = "snow"
				p.gravity_strength = 420.0
				p.velocity = Vector2(0, 20.0 + 40.0 * i)
				get_parent().add_child(p)
				var x: float = (target.global_position.x if target else global_position.x) + (i - 1.5) * 110.0
				p.global_position = Vector2(clampf(x, b.x - 40.0, b.y + 40.0), _floor_y - 430.0)


## Schwindelig und dann das: PFFFT!
func _pupst() -> void:
	Sfx.pups("lang", 0.62 if variant != 7 else 0.55, 0.0)
	var hinten := global_position + Vector2(-dir * _size.x * 0.5, -_size.y * 0.25)
	if variant == 7:
		for s in [-1.0, 1.0]:
			Pups.wolke(get_parent(), global_position + Vector2(s * 80.0, -10), Vector2(s, -0.4), 1.6)
	else:
		Pups.wolke(get_parent(), hinten, Vector2(-dir, -0.25), 1.3)


func _throw(kind: String, count: int) -> void:
	var target := _target()
	var tx := target.global_position.x if target else global_position.x + dir * 300.0
	Sfx.play("throw")
	for i in count:
		var p := ProjectileScript.new()
		p.kind = kind
		var spread := 0.55 + 0.9 * (float(i) / maxf(1.0, count - 1.0))
		var dx := (tx - global_position.x) * spread
		p.velocity = Vector2(clampf(dx / 1.35, -520.0, 520.0), -600.0 - i * 25.0)
		p.velocity.x *= [0.9, 1.0, 1.0][Game.schwierigkeit]
		get_parent().add_child(p)
		p.global_position = global_position + Vector2(dir * 30.0, -_size.y - 10.0)


func _ai_flyer(delta: float) -> void:
	var b := _bounds()
	var high_y := _floor_y - 330.0
	match _state:
		"fly":
			global_position.x += dir * (210.0 if _phase2() else 160.0) * delta * _tempo
			global_position.y = lerpf(global_position.y, high_y + sin(_t * 2.0) * 30.0, 1.0 - exp(-4.0 * delta))
			if (global_position.x < b.x and dir < 0.0) or (global_position.x > b.y and dir > 0.0):
				dir = -dir
			if _phase2() or Game.schwierigkeit > 0:
				_feather_t -= delta * _tempo
				if _feather_t <= 0.0:
					_feather_t = 0.9 if _phase2() else 1.7
					var f := ProjectileScript.new()
					f.kind = "feather"
					get_parent().add_child(f)
					f.global_position = global_position + Vector2(0, 10)
			_action_t -= delta
			if _action_t <= 0.0:
				var target := _target()
				var tx := target.global_position.x if target else global_position.x
				_dive_target = Vector2(clampf(tx, b.x, b.y), _floor_y)
				_state = "ziel"
				_rest_t = _warnzeit()
				Sfx.play("boss_hit", 1.6, -8.0)
		"ziel":
			_ziele(delta, high_y, 0.7)
		"dive":
			var to := _dive_target - global_position
			dir = signf(to.x) if absf(to.x) > 4.0 else dir
			global_position += to.normalized() * minf(560.0 * delta, to.length())
			if to.length() < 6.0:
				Game.main.camera.shake(6.0, 0.3)
				Sfx.play("shake")
				Fx.dust(get_parent(), global_position)
				if _phase2() and not _kette_lief:
					# zweite Hälfte: gleich noch ein Sturz hinterher, erst dann muss er verschnaufen
					_kette_lief = true
					_state = "rise"
				else:
					_kette_lief = false
					_state = "rest"
					_rest_t = Game.boss_pause(1.6)
					_pupst()
		"rest":
			_rest_t -= delta
			if _rest_t <= 0.0:
				_state = "rise"
		"rise":
			global_position.y -= 260.0 * delta
			if global_position.y <= high_y:
				_state = "fly"
				_action_t = 0.4 if _kette_lief else (2.0 if _phase2() else 2.8)


## So lange blinkt der Landeplatz, bevor es losgeht
func _warnzeit() -> float:
	return [0.85, 0.60, 0.40][Game.schwierigkeit]


## Vor dem Sturz kurz in der Luft stehen bleiben. Der Landeplatz blinkt am Boden (siehe _male_hinten): weg da!
func _ziele(delta: float, hoch: float, ton: float) -> void:
	global_position.y = lerpf(global_position.y, hoch - 26.0, 1.0 - exp(-6.0 * delta))
	if absf(_dive_target.x - global_position.x) > 8.0:
		dir = signf(_dive_target.x - global_position.x)
	_rest_t -= delta
	if _rest_t <= 0.0:
		_state = "dive"
		Sfx.play("throw", ton)


func _ai_kraken(delta: float) -> void:
	var b := _bounds()
	var center_x := (b.x + b.y) * 0.5
	var mid_y := _floor_y - 200.0
	match _state:
		"swim":
			_swim_t += delta
			var tp := Vector2(center_x + sin(_swim_t * 0.55) * (b.y - b.x) * 0.36, mid_y + sin(_swim_t * 1.1) * 100.0)
			var old_x := global_position.x
			global_position = global_position.lerp(tp, 1.0 - exp(-1.6 * delta))
			if absf(global_position.x - old_x) > 0.2:
				dir = signf(global_position.x - old_x)
			_action_t -= delta
			if _action_t <= 0.0:
				_count += 1
				if _count % 3 == 0:
					_state = "sink"
				else:
					_spritz = 0.5
					_ink(5 if _phase2() else 3)
					_action_t = 1.5 if _phase2() else 2.2
		"sink":
			global_position.y = move_toward(global_position.y, _floor_y, 240.0 * delta)
			if absf(global_position.y - _floor_y) < 1.0:
				_state = "rest"
				_rest_t = Game.boss_pause(1.8)
				_pupst()
				Game.main.camera.shake(5.0, 0.3)
				Sfx.play("shake")
		"rest":
			_rest_t -= delta
			if _rest_t <= 0.0:
				_state = "swim"
				_action_t = 1.6


func _ai_dragon(delta: float) -> void:
	var b := _bounds()
	var high_y := _floor_y - 255.0   # so passen auch die Hörner ins Bild
	var target := _target()
	match _state:
		"fly":
			global_position.x += dir * (210.0 if _phase2() else 150.0) * delta
			global_position.y = lerpf(global_position.y, high_y + sin(_t * 1.8) * 35.0, 1.0 - exp(-3.0 * delta))
			if (global_position.x < b.x + 60.0 and dir < 0.0) or (global_position.x > b.y - 60.0 and dir > 0.0):
				dir = -dir
			_action_t -= delta
			if _action_t <= 0.0:
				_count += 1
				if _count % 2 == 1:
					_state = "breath"
					_breath_n = 0
					_breath_t = 0.5
					Sfx.play("boss_hit", 0.6, -6.0)
				else:
					var tx := target.global_position.x if target else global_position.x
					_dive_target = Vector2(clampf(tx, b.x + 60.0, b.y - 60.0), _floor_y)
					_state = "ziel"
					_rest_t = _warnzeit()
					Sfx.play("boss_hit", 1.1, -6.0)
		"ziel":
			_ziele(delta, high_y, 0.5)
		"breath":
			global_position.y = lerpf(global_position.y, high_y + sin(_t * 3.0) * 10.0, 1.0 - exp(-3.0 * delta))
			if target:
				dir = signf(target.global_position.x - global_position.x)
				if dir == 0.0:
					dir = 1.0
			_breath_t -= delta
			if _breath_t <= 0.0:
				_breath_t = 0.13
				_breath_n += 1
				var mouth := _dragon_point(DRAGON_MOUTH)
				var aim := (target.global_position + Vector2(0, -20) - mouth).normalized() if target else Vector2(dir, 0.5).normalized()
				var p := ProjectileScript.new()
				p.kind = "fire"
				p.gravity_strength = 260.0
				p.velocity = aim.rotated(randf_range(-0.12, 0.12)) * 340.0 * _tempo
				get_parent().add_child(p)
				p.global_position = mouth
				Sfx.play("fire", randf_range(0.7, 0.9), -6.0)
				if _breath_n >= (9 if _phase2() else 6):
					_state = "fly"
					_action_t = 1.8 if _phase2() else 2.6
		"dive":
			var to := _dive_target - global_position
			if absf(to.x) > 4.0:
				dir = signf(to.x)
			global_position += to.normalized() * minf(600.0 * delta, to.length())
			if to.length() < 6.0:
				_state = "rest"
				_rest_t = Game.boss_pause(2.6)
				_pupst()
				Game.main.camera.shake(9.0, 0.4)
				Sfx.play("shake")
				Fx.dust(get_parent(), global_position + Vector2(-50, 0))
				Fx.dust(get_parent(), global_position + Vector2(50, 0))
				if _phase2() and get_tree().get_nodes_in_group("enemies").size() < 4:
					for side in [-1.0, 1.0]:
						var e := EnemyScript.new()
						e.kind = "dragonling"
						e.dir = side
						get_parent().add_child(e)
						e.global_position = global_position + Vector2(side * 120.0, -160.0)
		"rest":
			_rest_t -= delta
			if _rest_t <= 0.0:
				_state = "rise"
		"rise":
			global_position.y -= 280.0 * delta
			if global_position.y <= high_y:
				_state = "fly"
				_action_t = 2.0 if _phase2() else 2.8


## Punkt am Drachen (Studio-Einheiten) -> Position in der Welt
func _dragon_point(p: Vector2) -> Vector2:
	return global_position + Vector2(p.x * dir, -p.y) * float(_daten.einheit)


func _ink(count: int) -> void:
	var target := _target()
	var origin := global_position + Vector2(0, -_size.y * 0.45)
	var aim := (target.global_position + Vector2(0, -20) - origin).normalized() if target else Vector2(dir, 0)
	Sfx.play("throw", 0.6)
	for i in count:
		var p := ProjectileScript.new()
		p.kind = "ink"
		var spread := (i - (count - 1) * 0.5) * 0.28
		p.velocity = aim.rotated(spread) * 170.0 * _tempo
		get_parent().add_child(p)
		p.global_position = origin


# ---------------------------------------------------------------- Papa-Kopf

func _ai_papa(delta: float) -> void:
	var b := _bounds()
	var high_y := _floor_y - 180.0
	var target := _target()
	var half_w := PAPA_W * 0.5 + 20.0
	var p2 := _phase2()
	if _state != "mouth" and _state != "rest":
		_jaw = move_toward(_jaw, 0.0, 3.0 * delta)
	if _state != "eyes":
		_glow = move_toward(_glow, 0.0, 2.5 * delta)
	match _state:
		"emerge":
			# aus dem Boden herausploppen
			_sink = move_toward(_sink, 0.0, 420.0 * delta)
			if _sink <= 0.0:
				_state = "rise"
		"rise":
			global_position.y = move_toward(global_position.y, high_y, 320.0 * delta)
			if global_position.y <= high_y + 1.0:
				_state = "float"
				_action_t = 1.4 if p2 else 2.2
		"float":
			global_position.x += dir * (175.0 if p2 else 120.0) * delta
			global_position.y = lerpf(global_position.y, high_y + sin(_t * 1.6) * 28.0, 1.0 - exp(-3.0 * delta))
			if (global_position.x < b.x + half_w and dir < 0.0) or (global_position.x > b.y - half_w and dir > 0.0):
				dir = -dir
			_action_t -= delta
			if _action_t <= 0.0:
				_count += 1
				match _count % 3:
					1:
						_state = "mouth"
						_windup = 0.55
						_volley = 0
						Sfx.play("boss_hit", 0.45, -6.0)
						Sfx.papa("feuer")
					2:
						_state = "eyes"
						Sfx.papa("augen")
						_windup = 0.85
						_volley = 0
					_:
						var tx := target.global_position.x if target else global_position.x
						_dive_target = Vector2(_papa_slam_x(clampf(tx, b.x + half_w, b.y - half_w)), high_y - 40.0)
						_state = "aim"
						_rest_t = 0.9
		"mouth":
			global_position.y = lerpf(global_position.y, high_y, 1.0 - exp(-3.0 * delta))
			if _windup > 0.0:
				_windup -= delta
				_jaw = move_toward(_jaw, 1.0, delta / 0.45)
				if _windup <= 0.0:
					_volley += 1
					_papa_spit()
					if _volley < (2 if p2 else 1):
						_windup = 0.45
					else:
						_rest_t = 0.5
			else:
				_rest_t -= delta
				if _rest_t <= 0.0:
					_state = "float"
					_action_t = 1.5 if p2 else 2.2
		"eyes":
			global_position.y = lerpf(global_position.y, high_y, 1.0 - exp(-3.0 * delta))
			_glow = move_toward(_glow, 1.0, delta / 0.6)
			_windup -= delta
			if _windup <= 0.0:
				_volley += 1
				_papa_eye_shot()
				if _volley < (3 if p2 else 2):
					_windup = 0.45
				else:
					_state = "float"
					_action_t = 1.5 if p2 else 2.2
		"aim":
			# über einen Spieler schweben, dann runterplumpsen
			global_position = global_position.move_toward(_dive_target, 520.0 * delta)
			_rest_t -= delta
			if _rest_t <= 0.0:
				_state = "drop"
				_jaw = 0.6
				Sfx.play("throw", 0.5)
				Sfx.papa("plumps")
		"drop":
			if global_position.y < _floor_y:
				global_position.y = minf(_floor_y, global_position.y + 760.0 * delta)
				if global_position.y >= _floor_y:
					Game.main.camera.shake(9.0, 0.4)
					Sfx.play("shake")
					Fx.dust(get_parent(), global_position + Vector2(-70, 0))
					Fx.dust(get_parent(), global_position + Vector2(70, 0))
					_pupst()   # zu viele Bohnen!
					if p2:
						_fontaene()
			else:
				# bis zur Nase in den Boden: jetzt kann man draufhüpfen!
				_sink = minf(PAPA_H * 0.52, _sink + 760.0 * delta)
				if _sink >= PAPA_H * 0.52:
					_state = "rest"
					_rest_t = Game.boss_pause(2.4 if p2 else 2.9)
					Sfx.papa("schwindel")
		"rest":
			_rest_t -= delta
			if _rest_t <= 0.0:
				_state = "emerge"
				Sfx.papa("kuckuck", "kuckuck", 1.0, -4.0)


## Landeplatz ohne Bretter darüber suchen (sonst kann man nicht draufhüpfen)
func _papa_slam_x(x: float) -> float:
	var m: Node = Game.main
	var b := _bounds()
	var center := (b.x + b.y) * 0.5
	var fr := floori(_floor_y / m.T)
	var step := 24.0 * signf(center - x)
	for k in 40:
		var cx := x + step * k
		var free := true
		for tx in range(floori((cx - 80.0) / m.T), floori((cx + 80.0) / m.T) + 1):
			for ty in range(fr - 4, fr):
				if m.cell(tx, ty) == "=":
					free = false
		if free:
			return cx
	return center


## Verformung des Papa-Kopfs: Kinn unten in der Mitte ist der Fußpunkt
func _papa_xf() -> Transform2D:
	var sq := 0.0
	if _squash > 0.0:
		sq = sin((1.0 - _squash / 0.4) * PI) * 0.16
	var rot := sin(_t * 5.0) * 0.07 if _state == "rest" else 0.0
	var bob := sin(_t * 2.4) * 3.0 if _state in ["float", "mouth", "eyes", "aim"] else 0.0
	return Transform2D(rot, Vector2(1.0 + sq, 1.0 - sq), 0.0, Vector2(0, _sink + bob))


## Punkt am Papa-Kopf (Studio-Einheiten) -> lokale Position
func _papa_punkt(v: Vector2) -> Vector2:
	return _papa_xf() * (Vector2(v.x, -v.y) * float(_daten.einheit))


func _papa_spit() -> void:
	var target := _target()
	var mouth := global_position + _papa_punkt(PAPA_MOUTH)
	var aim := (target.global_position + Vector2(0, -20) - mouth).normalized() if target else Vector2(0, 1)
	var n := 6 if _phase2() else 5
	Sfx.play("fire", 0.6)
	for i in n:
		var p := ProjectileScript.new()
		p.kind = "fire"
		p.gravity_strength = 420.0
		p.velocity = aim.rotated((i - (n - 1) * 0.5) * 0.24) * 300.0 * _tempo
		get_parent().add_child(p)
		p.global_position = mouth


func _papa_eye_shot() -> void:
	var target := _target()
	Sfx.play("fire", 1.3, -4.0)
	for e in PAPA_EYES:
		var from: Vector2 = global_position + _papa_punkt(e)
		var aim := (target.global_position + Vector2(0, -22) - from).normalized() if target else Vector2(0, 1)
		var p := ProjectileScript.new()
		p.kind = "fire"
		p.small = true
		p.gravity_strength = 0.0
		p.velocity = aim * 310.0 * _tempo
		get_parent().add_child(p)
		p.global_position = from


## Zweite Hälfte bei Papa und Vulkan-König: beim Aufprall spritzen kleine Feuerbälle hoch
func _fontaene() -> void:
	for i in 4:
		var p := ProjectileScript.new()
		p.kind = "fire"
		p.small = true
		p.gravity_strength = 900.0
		var side := -1.0 if i < 2 else 1.0
		p.velocity = Vector2(side * (130.0 + (i % 2) * 120.0), -520.0)
		get_parent().add_child(p)
		p.global_position = global_position + Vector2(side * 60.0, -20.0)


## Augen zukneifen und plattgedrückt wackeln
func _ouch() -> void:
	if _eyes_shut < 0.5:
		Sfx.play("boing", randf_range(0.9, 1.15))
	_eyes_shut = 0.9
	_squash = 0.4


func _ai_final(delta: float) -> void:
	_ai_jumper(delta, true)


# ---------------------------------------------------------------- Treffer

func _hit_rect() -> Rect2:
	if variant == 7:
		var h := maxf(10.0, _size.y - _sink)
		return Rect2(global_position + Vector2(-_size.x * 0.5, -h), Vector2(_size.x, h))
	if variant == 6 and _state == "rest":
		# lässt den Kopf hängen: so kommt man auch ohne Rennen und ohne Brett hinauf
		return Rect2(global_position + Vector2(-_size.x * 0.5, -DRACHE_RUHT), Vector2(_size.x, DRACHE_RUHT))
	return Rect2(global_position + Vector2(-_size.x * 0.5, -_size.y), _size)


func _check_players() -> void:
	var me := _hit_rect()
	for p in Game.main.players:
		if not p.is_normal():
			continue
		var pp: Vector2 = p.global_position
		var s: Vector2 = p.body_size()
		var pr := Rect2(pp + Vector2(-s.x * 0.5, -s.y), s)
		if not me.intersects(pr):
			continue
		var away := signf(pp.x - global_position.x)
		if away == 0.0:
			away = 1.0
		if p.velocity.y > 0.0 and pp.y < me.position.y + 30.0:
			p.stomp_bounce()
			p.velocity.y = -760.0
			p.velocity.x = away * 320.0
			if variant == 7:
				_ouch()
			damage(2)
			continue
		var harmless := _dizzy > 0.0 or ((variant == 3 or variant == 5 or variant == 6) and _state == "rest")
		if _invuln > 0.35:
			harmless = true   # gerade getroffen: er ist mit sich selbst beschäftigt
		if variant in [3, 6] and _state == "rise" and _floor_y - global_position.y < 130.0:
			harmless = true   # beim Abheben wird man nur weggepustet
		if variant == 7 and _state in ["rest", "emerge", "drop"] and _sink > 0.0:
			harmless = true
		if p.kid or harmless:
			# Schwindelig/ruhend: schubst nur weg
			p.velocity = Vector2(away * 450.0, -380.0)
		else:
			p.hurt()
			if variant == 7:
				Sfx.papa("lachen")


func hit_by_bubble() -> void:
	damage(1)


func damage(n: int) -> void:
	if _dead or _invuln > 0.0:
		return
	hp -= n
	_invuln = 1.6 if variant in [1, 2, 4] else 1.2
	_blitz = 1.0
	Game.punkte_dazu(150 * n)
	Fx.zahl(get_parent(), global_position + Vector2(0, -_size.y - 20.0), "+%d" % (150 * n), Color("ffd23b"), 32)
	_dizzy = 0.0
	if variant in [1, 2, 4]:
		_satz = true
		_spruenge = 0
		_ansturm = 0.0
		_windup = 0.0
		_action_t = 0.25
	Sfx.play("boss_hit")
	Game.main.camera.shake(5.0, 0.2)
	Game.main.hit_stop(0.07)
	Effekte.volltreffer(get_parent(), global_position + Vector2(0, -_size.y * 0.7))
	if hp <= 0:
		_die()
	elif variant == 3 and _state == "rest":
		_state = "rise"
	elif variant == 6 and _state == "rest":
		_state = "rise"
	elif variant == 5 and _state == "rest":
		_state = "swim"
		_action_t = 1.2
	if variant == 7:
		if hp > 0:
			var gerade_sauer := _phase2() and hp + n > max_hp / 2
			Sfx.papa("sauer" if gerade_sauer else "autsch", "", 1.0, 0.0, true)
		_ouch()
		if _state == "rest":
			_state = "emerge"


func _die() -> void:
	_dead = true
	if variant == 7:
		_eyes_shut = 99.0
		_jaw = 1.0
		_sink = 0.0
	collision_layer = 0
	set_deferred("collision_mask", 0)
	velocity = Vector2(dir * -120.0, -700.0)
	Sfx.play("boss_down")
	if variant == 7:
		Sfx.papa("verloren", "", 1.0, 0.0, true)
	Game.add_coins(10)
	var mitte := global_position + Vector2(0, -_size.y * 0.5)
	Effekte.volltreffer(get_parent(), mitte)
	for k in 3:
		Effekte.ring(get_parent(), mitte, Color(1.0, 0.85, 0.45, 0.7), 200.0 + k * 90.0, 0.55 + k * 0.18)
	Effekte.funkeln(get_parent(), mitte, Color(1.6, 1.25, 0.5), 30, 520.0, 38.0, 1.2)
	Game.main.boss_defeated(global_position)


# ---------------------------------------------------------------- Bilder

func _spiele(name_: String) -> void:
	if _anim != name_:
		_anim = name_
		_anim_t = 0.0


func _bildnr(i: int) -> void:
	var d: Dictionary = _daten.anim[_anim]
	_bild.frame = d.start + clampi(i, 0, d.n - 1)


func _lauf(delta: float, tempo: float = 1.0) -> void:
	var d: Dictionary = _daten.anim[_anim]
	_anim_t = fposmod(_anim_t + delta * d.fps * tempo, float(d.n))
	_bildnr(int(_anim_t))


## Passende Bewegung wählen und die Figur hinstellen
func _zeige(delta: float) -> void:
	_nachwurf = maxf(0.0, _nachwurf - delta)
	_spritz = maxf(0.0, _spritz - delta)
	_aufprall = maxf(0.0, _aufprall - delta)
	_blick = move_toward(_blick, 1.0 if dir >= 0.0 else -1.0, delta * 7.0)
	match variant:
		3:
			_spiele("schwindel" if _state == "rest" or _dead else ("sturz" if _state == "dive" else "fliegen"))
			_lauf(delta)
		5:
			if _state == "rest" or _dead:
				_spiele("schwindel")
				_lauf(delta)
			elif _spritz > 0.0:
				_spiele("spritzen")
				_bildnr(int((1.0 - _spritz / 0.5) * 6.0))
			else:
				_spiele("schwimmen")
				_lauf(delta)
		6:
			_spiele("schwindel" if _state == "rest" or _dead else {"breath": "feuer", "dive": "sturz"}.get(_state, "fliegen"))
			_lauf(delta)
		7:
			_zeige_papa(delta)
		_:
			_zeige_grumpel(delta)
	_blitz = maxf(0.0, _blitz - delta * 4.5)
	# ein einzelner Schein, danach nur noch sanftes Pulsieren (kein Flackern)
	_mat.set_shader_parameter("blitz", maxf(0.42 * _blitz, 0.14 * (0.5 + 0.5 * sin(_t * 14.0)) if _invuln > 0.0 else 0.0))
	var e: float = _daten.einheit
	_bild.scale = Vector2.ONE * float(_daten.hoehe) * e / FigurAnim.bildhoehe(_bild.texture, _daten.spalten, _daten.bilder)
	_bild.position = Vector2(0, -float(_daten.mitte) * e + 1.0)
	if variant == 7:
		var xf := _papa_xf()
		_bild.transform = xf * Transform2D(0.0, _bild.scale, 0.0, _bild.position)
		_mat.set_shader_parameter("boden_y", _floor_y if _sink > 0.0 and not _dead else 1000000.0)
	else:
		var seite := 1.0 if dir >= 0.0 else -1.0
		if _dead or _anim in ["schwindel", "sprung", "sturz"]:
			_blick = seite
		elif Drehung.bild(_blick, seite) >= 0:
			# um die eigene Achse drehen
			_bild.frame = _daten.anim["drehen"].start + Drehung.bild(_blick, seite)
			seite = Drehung.seite(_blick, seite)
		_bild.scale.x *= seite
		if variant == 2 and _next_action == "rutschen" and _windup > 0.0:
			_bild.position.x = sin(_t * 60.0) * 3.0
	_hinten.queue_redraw()
	_vorne.queue_redraw()


func _zeige_grumpel(delta: float) -> void:
	if _dead or (_dizzy > 0.0 and _aufprall <= 0.0):
		_spiele("schwindel")
		_lauf(delta)
	elif _aufprall > 0.0:
		_spiele("sprung")
		_bildnr(3)
	elif _ansturm > 0.0 or (_windup > 0.0 and variant == 2 and _next_action == "rutschen"):
		# geduckt: erst zittern, dann rutschen
		_spiele("sprung")
		_bildnr(0)
	elif _nachwurf > 0.0:
		_spiele("wurf")
		_bildnr(4 if _nachwurf > 0.17 else 5)
	elif _windup > 0.0:
		_spiele("wurf")
		_bildnr(int((1.0 - _windup / 0.6) * 4.0))
	elif active and not is_on_floor():
		_spiele("sprung")
		_bildnr(1 if velocity.y < 0.0 else 2)
	elif active and variant != 2 and _action_t < 0.16:
		_spiele("sprung")
		_bildnr(0)
	elif active and absf(velocity.x) > 5.0:
		_spiele("gehen")
		_lauf(delta, absf(velocity.x) / 65.0)
	else:
		_spiele("stehen")
		_lauf(delta)


func _zeige_papa(delta: float) -> void:
	if _eyes_shut > 0.0:
		_spiele("aua")
		_lauf(delta)
	elif _state == "rest":
		_spiele("schwindel")
		_lauf(delta)
	elif maxf(_jaw, Sfx.papa_mund()) > 0.08:
		# beim Reden folgt der Mund der Lautstärke
		_spiele("mund")
		_bildnr(roundi(maxf(_jaw, Sfx.papa_mund()) * 5.0))
	elif _glow > 0.02:
		_spiele("augen")
		_bildnr(roundi(_glow * 3.0))
	else:
		_spiele("schweben")
		_lauf(delta)


static var _schein_tex: GradientTexture2D


## Weicher Lichtschein (Werte über 1 glühen)
func _schein(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	if _schein_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.42))
		_schein_tex = GradientTexture2D.new()
		_schein_tex.gradient = g
		_schein_tex.fill = GradientTexture2D.FILL_RADIAL
		_schein_tex.fill_from = Vector2(0.5, 0.5)
		_schein_tex.fill_to = Vector2(1.0, 0.5)
		_schein_tex.width = 128
		_schein_tex.height = 128
	ci.draw_texture_rect(_schein_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


func _male_hinten() -> void:
	if _dead:
		return
	# Schatten am Boden, je höher der Gegner, desto kleiner
	var h := maxf(0.0, _floor_y - global_position.y) if active else 0.0
	if _sink <= 0.0 and h < 420.0:
		var nah := 1.0 - h / 420.0
		PlayerVisual.schatten(_hinten, Vector2(0, h + 1.0), _size.x * (0.45 + 0.35 * nah), 0.65 * nah)
	if variant in [3, 6] and _state in ["ziel", "dive"]:
		# hier landet er gleich
		var z := _dive_target - global_position
		var puls := 0.5 + 0.5 * sin(_t * 22.0)
		_hinten.draw_set_transform(z + Vector2(0, -3), 0.0, Vector2(1.0, 0.24))
		_hinten.draw_circle(Vector2.ZERO, _size.x * 0.62, Color(1.0, 0.25, 0.15, 0.20 + 0.20 * puls), true, -1.0, true)
		_hinten.draw_arc(Vector2.ZERO, _size.x * (0.62 + 0.10 * puls), 0.0, TAU, 40, Color(1.6, 0.45, 0.2, 0.9), 7.0, true)
		_hinten.draw_set_transform_matrix(Transform2D.IDENTITY)
	var mitte := Vector2(0, -_size.y * 0.5)
	match variant:
		4: _schein(_hinten, mitte, 130.0, Color(1.3, 0.45, 0.1, 0.30 + 0.08 * sin(_t * 4.0)))
		6: _schein(_hinten, mitte, 210.0, Color(1.2, 0.35, 0.2, 0.26 + 0.05 * sin(_t * 3.0)))
		7:
			if _sink <= 0.0:
				_schein(_hinten, mitte, 230.0, Color(1.1, 0.4, 0.55, 0.22 + 0.05 * sin(_t * 3.0)))


func _male_vorne() -> void:
	if _dead:
		return
	if variant == 4:
		# Glut steigt aus der Krone
		for i in 7:
			var k := fmod(_t * 0.7 + i * 0.143, 1.0)
			var x := sin(i * 2.4 + _t * 1.5) * (10.0 + 22.0 * k)
			_schein(_vorne, Vector2(x, -_size.y - 14.0 - k * 60.0), 6.0 * (1.0 - k) + 2.0, Color(2.4, 1.0 - 0.5 * k, 0.2, 0.9 * (1.0 - k)))
	if variant == 6 and _state == "breath":
		var m := _dragon_point(DRAGON_MOUTH) - global_position
		_schein(_vorne, m, 44.0 + 8.0 * sin(_t * 30.0), Color(2.2, 0.8, 0.15, 0.7))
	if variant == 7:
		if _state == "mouth" and _windup > 0.0:
			_schein(_vorne, _papa_punkt(PAPA_MOUTH - Vector2(0, 0.12)), 46.0 + 8.0 * sin(_t * 30.0), Color(2.4, 0.9, 0.2, 0.9 * _jaw))
		if _glow > 0.02 and _eyes_shut <= 0.0:
			for e in PAPA_EYES:
				_schein(_vorne, _papa_punkt(e), 60.0 * _glow, Color(2.6, 0.7, 0.15, 0.85 * _glow))
	var schwindlig := _dizzy > 0.0 or (_state == "rest" and variant in [3, 5, 6, 7])
	if schwindlig:
		var oben := -(_size.y - _sink) - 16.0
		for i in 4:
			var a := _t * 5.0 + TAU * i / 4.0
			var gr := 0.75 + 0.25 * sin(a)
			Fx.star(_vorne, Vector2(cos(a) * _size.x * 0.42, oben + sin(a) * 10.0), 11.0 * gr, 5.0 * gr, Color(1.5, 1.2, 0.3), _t * 4.0, Color.WHITE, 1.5)
