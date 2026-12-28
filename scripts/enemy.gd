extends CharacterBody2D
## Gegner:
##   "walker" = Grumpel (läuft hin und her, fällt nie von Kanten)
##   "flyer"  = Flatterling (fliegt in Wellen hin und her)
##   "spiky"  = Stachel-Grumpel (NICHT draufspringen! Nur mit Seifenblasen zu besiegen)
##   "hopper" = Hopsi (hüpft auf die Spieler zu)
##   "fish"   = Blubbi (schwimmt hin und her, unter Wasser)
##   "jelly"  = Qualle (schwebt auf und ab, NICHT draufspringen – brennt! Nur mit Seifenblasen)
##   "urchin" = Seeigel (bewegt sich nicht, stachelig; nur Feuer oder Glitzermuschel helfen)
##   "dragonling" = Drachling (fliegt und spuckt kleine Feuerbälle)
##   "salamander" = Feuermolch (läuft, bleibt stehen und spuckt einen Feuerball)
##   "snowman"    = Schneemann Flocki (schlurft hin und her, wirft Schneebälle im Bogen)
##   "penguin"    = Echo-Pinguin (watschelt; wenn ihr springt, springt er auch!)
##   "cannon"     = Kanone (schießt Kanonenkugeln; in der Drachenwelt ein Feuerspeier aus Stein)
##   "cannonball" = Kanonenkugel (fliegt geradeaus; man kann draufhüpfen)
##   "cloud"      = Grummelwolke (schwebt über euch und lässt es regnen)
##   "bee"        = Summsi die Biene (fliegt in Wellen hin und her)
## Draufspringen besiegt sie (außer Stachel-Grumpel). Seifenblasen fangen alle ein.
## riese = true ("j" im Level): fast doppelt so groß, hält drei Sprünge aus, pupst bei jedem Treffer und zerfällt in zwei kleine.

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const ProjectileScript := preload("res://scripts/boss_projectile.gd")
const Bogen := preload("res://art/gegner/bogen.gd")
const Effekt := preload("res://art/gegner/effekt.gd")
const Drehung := preload("res://scripts/drehung.gd")
const Pups := preload("res://scripts/pups.gd")

## Halbe Schattenbreite je Art in Spielpixeln (wer fehlt, wirft keinen)
const SCHATTEN := {"walker": 23.0, "spiky": 24.0, "flyer": 20.0, "hopper": 24.0, "dragonling": 20.0, "salamander": 30.0,
		"snowman": 24.0, "penguin": 20.0, "cannon": 28.0, "cannonball": 14.0, "cloud": 30.0, "bee": 17.0}
## So klein wird die Figur in der Seifenblase
const IN_BLASE := {"walker": 0.86, "spiky": 0.76, "flyer": 0.82, "hopper": 0.82, "dragonling": 0.80, "salamander": 0.66,
		"snowman": 0.62, "penguin": 0.78, "cannon": 0.68, "cloud": 0.72, "jelly": 0.74}


var kind := "walker"
var dir := -1.0
var speed := 70.0
var home := Vector2.ZERO
var active := false
var riese := false

var _hp := 1
var _gross := 1.0        # Größe im Vergleich zu normal
var _schreck := 0.0      # Riese gerade getroffen: kurz unverwundbar
var harmlos := 0.0       # gerade erst aufgetaucht (Helfer eines Endgegners): halb durchsichtig und tut noch nicht weh
var _flucht := 0.0       # rennt vor einer Stinkwolke davon
var _t := 0.0
var _defeated := false
var _defeat_t := 0.0
var _trapped := false
var _trap_t := 0.0
var _kugel := false      # Schneewelt: steckt in einer Schneekugel statt in einer Seifenblase
var _kugel_dir := 1.0
var _kugel_v := 0.0      # Fallgeschwindigkeit
var _roll := 0.0
const KUGEL_R := 29.0
var _hop_timer := 1.0
var _spit_timer := 2.0
var _act := 0.0          # Angriff läuft gerade (Spucken, Werfen, Schießen, Aufladen)
var _fired := false
var _seen_jumps := 0     # Echo-Pinguin: wie viele Sprünge er schon gesehen hat
var _travel := 0.0       # Kanonenkugel: bisherige Flugstrecke

# Aussehen
var _art := ""           # Name des Bilderbogens
var _bild: Sprite2D
var _schatten: Sprite2D
var _extra: Sprite2D     # Schein der Qualle, Rauchfahne der Kugel, Niesel der Wolke
var _blase: Sprite2D
var _anim := "lauf"
var _anim_t := 0.0       # läuft in Bildern
var _blick := 1.0        # Umdrehen: 1 = rechts, -1 = links, dazwischen laufen die Drehbilder (scripts/drehung.gd)
var _blinzeln := 2.0
var _pust := 0.0         # Drachling hat gerade gespuckt
var _landung := 0.0
var _war_luft := false
var _alt_y := 0.0
var _steig := 0.0        # geglättetes Auf und Ab (Flieger neigen sich)

static var _schatten_tex: GradientTexture2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	if riese:
		_gross = 1.85
		_hp = 2 if Game.schwierigkeit == 0 else 3
	r.size = Vector2(34, 30) * _gross
	cs.shape = r
	cs.position = Vector2.ZERO if _centered() else Vector2(0, -15) * _gross
	add_child(cs)
	add_to_group("enemies")
	z_index = 3
	_t = randf() * 10.0
	if kind == "spiky":
		speed = 60.0
	elif kind == "salamander":
		speed = 55.0
	elif kind == "penguin":
		speed = 65.0
	elif kind == "cannonball":
		collision_mask = 0
		active = true
		home = global_position
	_hop_timer = randf_range(0.6, 1.6)
	_spit_timer = randf_range(1.2, 2.6)
	if Game.main:
		_seen_jumps = Game.main.jump_count
	_baue_bild()


func _centered() -> bool:
	return kind in ["flyer", "fish", "jelly", "urchin", "dragonling", "cannonball", "cloud", "bee"]


func _stingy() -> bool:
	return kind == "spiky" or kind == "jelly" or kind == "urchin"


func is_defeated() -> bool:
	return _defeated or _trapped


func _physics_process(delta: float) -> void:
	_t += delta
	if _defeated:
		_defeat_t += delta
		if _defeat_t > 0.5:
			queue_free()
		return
	if _trapped:
		_process_trapped(delta)
		return
	# Erst loslaufen, wenn die Spieler in der Nähe sind
	if not active:
		if Game.main.is_near_view(global_position, 150.0):
			active = true
			home = global_position
		else:
			return
	if Game.main.completing:
		return
	_schreck = maxf(0.0, _schreck - delta)
	_flucht = maxf(0.0, _flucht - delta)
	if harmlos > 0.0:
		harmlos = maxf(0.0, harmlos - delta)
		modulate.a = 1.0 if harmlos <= 0.0 else 0.55 + 0.2 * sin(harmlos * 30.0)

	match kind:
		"flyer":
			global_position.x += dir * 90.0 * delta * Game.gegner_tempo()
			global_position.y = home.y + sin(_t * 2.4) * 36.0
			if absf(global_position.x - home.x) > 4 * 48:
				dir = signf(home.x - global_position.x)
		"fish":
			global_position.x += dir * 75.0 * delta * Game.gegner_tempo()
			global_position.y = home.y + sin(_t * 1.6) * 10.0
			if absf(global_position.x - home.x) > 5 * 48:
				dir = signf(home.x - global_position.x)
		"jelly":
			global_position.y = home.y + sin(_t * 1.4) * 70.0
			global_position.x = home.x + sin(_t * 0.7) * 20.0
		"urchin":
			pass
		"dragonling":
			global_position.x += dir * 80.0 * delta * Game.gegner_tempo()
			global_position.y = home.y + sin(_t * 2.0) * 30.0
			if absf(global_position.x - home.x) > 4 * 48:
				dir = signf(home.x - global_position.x)
			_spit_timer -= delta * Game.gegner_tempo()
			if _spit_timer <= 0.0:
				_spit_timer = randf_range(2.4, 3.6)
				var target: Node2D = Game.main.nearest_alive_player(global_position)
				if target and global_position.distance_to(target.global_position) < 520.0:
					dir = signf(target.global_position.x - global_position.x)
					var p := ProjectileScript.new()
					p.kind = "fire"
					p.small = true
					p.velocity = Vector2(dir * 230.0, -160.0)
					get_parent().add_child(p)
					p.global_position = global_position + Vector2(dir * 18.0, 2)
					Sfx.play("fire", 1.3, -8.0)
					_pust = 0.30
		"hopper":
			_process_hopper(delta)
		"salamander":
			_process_salamander(delta)
		"snowman":
			_process_snowman(delta)
		"penguin":
			# springt mit, sobald irgendein Spieler springt
			if Game.main.jump_count != _seen_jumps:
				_seen_jumps = Game.main.jump_count
				if is_on_floor() and absf(Game.main.last_jump_pos.x - global_position.x) < 700.0:
					velocity.y = -780.0
			_walk(delta)
		"cannon":
			_process_cannon(delta)
		"cannonball":
			var step := 250.0 * delta * Game.gegner_tempo()
			global_position.x += dir * step
			_travel += step
			if _travel > 1150.0 or (_travel > 30.0 and Game.main.is_solid_at(global_position + Vector2(dir * 12.0, 0))):
				Fx.burst(get_parent(), global_position, Color(0.4, 0.4, 0.45), 10, 180.0, 6.0, 200.0, 0.4)
				queue_free()
				return
		"cloud":
			_process_cloud(delta)
		"bee":
			global_position.x += dir * 95.0 * delta * Game.gegner_tempo()
			global_position.y = home.y + sin(_t * 3.2) * 26.0
			if absf(global_position.x - home.x) > 4 * 48:
				dir = signf(home.x - global_position.x)
		_:
			velocity.x = dir * speed * (2.2 if _flucht > 0.0 else 1.0)
			velocity.y = minf(velocity.y + 2300.0 * delta, 1000.0)
			move_and_slide()
			if is_on_wall():
				dir = -dir
			elif is_on_floor() and _flucht <= 0.0 and not _floor_ahead(22.0 * _gross):   # wer vor dem Pups flieht, achtet nicht auf die Kante
				dir = -dir

	if global_position.y > Game.main.level_size.y + 200.0 or Game.main.is_lava_at(global_position + Vector2(0, -6)):
		Fx.burst(get_parent(), global_position + Vector2(0, -10), Color(1, 0.6, 0.2), 10, 200.0, 6.0, -200.0, 0.5)
		queue_free()
		return
	_check_players()


## Laufen wie ein Grumpel (dreht an Wänden und Kanten um)
func _walk(delta: float, spd: float = -1.0) -> void:
	velocity.x = dir * (speed if spd < 0.0 else spd) * Game.gegner_tempo() * (2.0 if _flucht > 0.0 else 1.0)
	velocity.y = minf(velocity.y + 2300.0 * delta, 1000.0)
	move_and_slide()
	if is_on_wall():
		dir = -dir
	elif is_on_floor() and _flucht <= 0.0 and not _floor_ahead(22.0 * _gross):
		dir = -dir


func _shot(kind_: String, vel: Vector2, pos: Vector2, grav: float, small_: bool = true) -> void:
	var p := ProjectileScript.new()
	p.kind = kind_
	p.small = small_
	p.velocity = vel
	p.gravity_strength = grav
	get_parent().add_child(p)
	p.global_position = pos


func _process_salamander(delta: float) -> void:
	if _act > 0.0:
		# richtet sich auf, Maul auf - und pfff!
		_act -= delta
		velocity.x = 0.0
		velocity.y = minf(velocity.y + 2300.0 * delta, 1000.0)
		move_and_slide()
		if _act <= 0.25 and not _fired:
			_fired = true
			_shot("fire", Vector2(dir * 270.0, -230.0), global_position + Vector2(dir * 30.0, -24), 760.0)
			Sfx.play("fire", 1.2, -6.0)
		return
	_walk(delta)
	_spit_timer -= delta * Game.gegner_tempo()
	if _spit_timer <= 0.0:
		_spit_timer = randf_range(2.6, 3.6)
		var target: Node2D = Game.main.nearest_alive_player(global_position)
		if target and is_on_floor():
			var dv := target.global_position - global_position
			if absf(dv.x) < 480.0 and absf(dv.y) < 150.0:
				dir = signf(dv.x) if dv.x != 0.0 else dir
				_act = 0.75
				_fired = false


func _process_snowman(delta: float) -> void:
	velocity.y = minf(velocity.y + 2300.0 * delta, 1000.0)
	if _act > 0.0:
		_act -= delta
		velocity.x = 0.0
		if _act <= 0.18 and not _fired:
			_fired = true
			var target: Node2D = Game.main.nearest_alive_player(global_position)
			var dx := (target.global_position.x - global_position.x) if target else dir * 200.0
			_shot("snow", Vector2(clampf(dx / 0.95, -330.0, 330.0), -470.0), global_position + Vector2(dir * 16.0, -46), 1000.0, false)
			Sfx.play("throw", 1.2, -6.0)
	else:
		# schlurft langsam um seinen Platz herum
		velocity.x = dir * 26.0
		if absf(global_position.x - home.x) > 60.0 and signf(global_position.x - home.x) == dir:
			dir = -dir
		_spit_timer -= delta * Game.gegner_tempo()
		if _spit_timer <= 0.0:
			_spit_timer = randf_range(2.2, 3.0)
			var target: Node2D = Game.main.nearest_alive_player(global_position)
			if target and global_position.distance_to(target.global_position) < 470.0:
				dir = signf(target.global_position.x - global_position.x)
				if dir == 0.0:
					dir = 1.0
				_act = 0.6
				_fired = false
	move_and_slide()
	if is_on_wall() or (is_on_floor() and not _floor_ahead(20.0)):
		dir = -dir


func _process_cannon(delta: float) -> void:
	velocity = Vector2(0, minf(velocity.y + 2300.0 * delta, 1000.0))
	move_and_slide()
	_act = maxf(0.0, _act - delta)
	_spit_timer -= delta * Game.gegner_tempo()
	if _spit_timer > 0.0:
		return
	_spit_timer = randf_range(2.6, 3.4)
	var target: Node2D = Game.main.nearest_alive_player(global_position)
	if target == null:
		return
	var dv := target.global_position - global_position
	if absf(dv.x) > 760.0 or absf(dv.y) > 220.0 or absf(dv.x) < 40.0:
		return
	dir = signf(dv.x)
	_act = 0.5
	var muzzle := global_position + Vector2(dir * 28.0, -22)
	if _fire_statue():
		_shot("fire", Vector2(dir * 300.0, 0), muzzle, 0.0, false)
		Sfx.play("fire", 0.8, -4.0)
	else:
		var ball: Node2D = get_script().new()
		ball.kind = "cannonball"
		ball.dir = dir
		get_parent().add_child(ball)
		ball.global_position = muzzle
		Sfx.play("shake", 1.6, -6.0)
	Fx.burst(get_parent(), muzzle, Color(1, 1, 1, 0.8), 6, 120.0, 6.0, -100.0, 0.3)


## In Drachen- und Vulkanwelt ist die Kanone ein Feuerspeier aus Stein
func _fire_statue() -> bool:
	return Game.main.theme_name in ["drache", "vulkan"]


func _process_cloud(delta: float) -> void:
	var target: Node2D = Game.main.nearest_alive_player(global_position)
	if _act <= 0.0 and target:
		var tx := clampf(target.global_position.x, home.x - 6 * 48, home.x + 6 * 48)
		global_position.x = move_toward(global_position.x, tx, 60.0 * delta)
		dir = signf(target.global_position.x - global_position.x) if absf(target.global_position.x - global_position.x) > 4.0 else dir
	global_position.y = home.y + sin(_t * 1.3) * 6.0
	if _act > 0.0:
		_act -= delta
		if _act <= 0.0:
			for i in 3:
				_shot("drop", Vector2(randf_range(-40.0, 40.0), 80.0), global_position + Vector2(-14 + i * 14, 16), 900.0)
			Sfx.play("swim", 0.7, -6.0)
		return
	_spit_timer -= delta * Game.gegner_tempo()
	if _spit_timer <= 0.0 and target:
		var dv := target.global_position - global_position
		if absf(dv.x) < 80.0 and dv.y > 0.0 and dv.y < 420.0:
			_act = 0.8
			_spit_timer = randf_range(2.4, 3.2)
		else:
			_spit_timer = 0.3


func _floor_ahead(dist: float) -> bool:
	return test_move(global_transform.translated(Vector2(dir * dist, 0)), Vector2(0, 14))


func _process_hopper(delta: float) -> void:
	velocity.y = minf(velocity.y + 2300.0 * delta, 1000.0)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		_hop_timer -= delta * Game.gegner_tempo()
		if _hop_timer < 0.3 and _hop_timer > 0.0:
			# schon beim Ausholen in die Sprungrichtung drehen
			var ziel: Node2D = Game.main.nearest_alive_player(global_position)
			if ziel and absf(ziel.global_position.x - global_position.x) > 8.0:
				dir = signf(ziel.global_position.x - global_position.x)
		if _hop_timer <= 0.0:
			var target: Node2D = Game.main.nearest_alive_player(global_position)
			if target:
				dir = signf(target.global_position.x - global_position.x)
				if dir == 0.0:
					dir = 1.0
			if not _floor_ahead(70.0):
				dir = -dir
			velocity.y = -720.0
			velocity.x = dir * 120.0
			_hop_timer = randf_range(1.1, 1.8)
	move_and_slide()
	if is_on_wall():
		dir = -dir
		velocity.x = dir * 120.0


func _hit_rect() -> Rect2:
	var r := _kasten()
	return Rect2(global_position + (r.position - global_position) * _gross, r.size * _gross)


func _kasten() -> Rect2:
	match kind:
		"snowman":
			return Rect2(global_position + Vector2(-16, -50), Vector2(32, 50))
		"penguin":
			return Rect2(global_position + Vector2(-15, -42), Vector2(30, 42))
		"salamander":
			return Rect2(global_position + Vector2(-22, -28), Vector2(44, 28))
		"cannon":
			return Rect2(global_position + Vector2(-20, -36), Vector2(40, 36))
		"cloud":
			return Rect2(global_position + Vector2(-26, -16), Vector2(52, 30))
		"cannonball":
			return Rect2(global_position + Vector2(-13, -13), Vector2(26, 26))
	if _centered():
		return Rect2(global_position + Vector2(-18, -16), Vector2(36, 32))
	return Rect2(global_position + Vector2(-18, -32), Vector2(36, 32))


func _player_rect(p: Node) -> Rect2:
	var pp: Vector2 = p.global_position
	var s: Vector2 = p.body_size()
	return Rect2(pp + Vector2(-s.x * 0.5, -s.y), s)


func _check_players() -> void:
	var me := _hit_rect()
	for p in Game.main.players:
		if not p.is_normal():
			continue
		var pr := _player_rect(p)
		if not me.intersects(pr) or _schreck > 0.0:
			continue
		if p.is_invincible():
			# Glitzermuschel: Berühren besiegt jeden Gegner
			defeat()
			return
		var feet := pr.end.y
		var from_above: bool = p.velocity.y > 0.0 and feet < me.position.y + 22.0 * _gross
		if from_above and not _stingy():
			p.stomp_bounce()
			_kette(p)
			defeat()
			return
		if from_above and p.kid:
			# Kleinkind-Modus: prallt harmlos vom Stachel ab
			p.stomp_bounce()
			return
		if kind == "cannon" or harmlos > 0.0:
			continue
		p.hurt()


## Mehrere Gegner hintereinander, ohne den Boden zu berühren: der Ton steigt, es gibt Extra-Münzen, ab fünf ein Leben
func _kette(p: Node) -> void:
	p.kette += 1
	if p.kette < 2 or Game.main.completing:
		return
	Sfx.play("coin", 0.9 + p.kette * 0.14, -2.0)
	Game.add_coins(p.kette - 1)
	Fx.zahl(get_parent(), global_position + Vector2(0, -62), "%d hintereinander!" % p.kette, Color("8ff0ff"), 26)
	if p.kette == 5:
		Game.add_life()


## Stinkwolke in der Nase: nichts wie weg
func igitt(von: Vector2) -> void:
	if kind in ["urchin", "jelly", "cannon", "cannonball"]:
		return
	dir = 1.0 if global_position.x >= von.x else -1.0
	_flucht = 1.4
	if not _centered() and is_on_floor():
		velocity.y = -240.0
	Fx.zahl(get_parent(), global_position + Vector2(0, -44.0 * _gross), "Igitt!", Color("c8ec78"), 22)


## Riese getroffen: PFFFT! Er wird schneller und hüpft vor Wut
func _riese_getroffen() -> void:
	_hp -= 1
	_schreck = 0.7
	speed *= 1.35
	if not _centered():
		velocity.y = -420.0
	Game.punkte_dazu(50)
	Game.main.camera.shake(5.0, 0.2)
	Sfx.pups("lang", 0.75)
	Sfx.play("boing", 0.7, -5.0)
	Pups.wolke(get_parent(), global_position + Vector2(-dir * 34.0, -20.0), Vector2(-dir, -0.2), 1.3)
	Effekte.sterne(get_parent(), global_position + Vector2(0, -50), 6, 380.0)


## Ein besiegter Riese zerfällt in zwei kleine und lässt Münzen da
func _riese_platzt() -> void:
	Sfx.pups("lang", 0.6)
	Pups.wolke(get_parent(), global_position + Vector2(0, -30), Vector2(0, -1), 1.6)
	Effekte.volltreffer(get_parent(), global_position + Vector2(0, -34))
	Game.add_coins(9)
	Game.punkte_dazu(200)
	Fx.zahl(get_parent(), global_position + Vector2(0, -80), "+10 Münzen", Color("ffd23b"), 30)
	for s in [-1.0, 1.0]:
		var e: Node2D = get_script().new()
		e.kind = kind
		e.dir = s
		e.position = position + Vector2(s * 34.0, -12.0)
		e.velocity = Vector2(s * 90.0, -420.0)
		e._schreck = 0.6
		get_parent().add_child.call_deferred(e)


func defeat() -> void:
	if _defeated or _schreck > 0.0:
		return
	if riese and not Game.main.completing and not Game.main.boss_done:
		if _hp > 1:
			_riese_getroffen()
			return
		_riese_platzt()
	_defeated = true
	_trapped = false
	collision_layer = 0
	set_deferred("collision_mask", 0)
	Sfx.play("stomp")
	Game.add_coins(1)
	Game.punkte_dazu(50)
	if not Game.main.completing:
		Fx.zahl(get_parent(), global_position + Vector2(0, -34), "+60", Color("fff2b0"))
	Effekte.sterne(get_parent(), global_position + Vector2(0, -18), 5)
	Effekte.ring(get_parent(), global_position + Vector2(0, -14), Color(1.0, 0.92, 0.55, 0.9), 62.0, 0.3)
	Effekte.staub(get_parent(), global_position, 0.9)


## Von einer Seifenblase eingefangen (oder in der Schneewelt von einem Schneeball eingepackt)
func trap(kugel: bool = false, richtung: float = 1.0) -> bool:
	if _defeated or _trapped or kind == "urchin":
		return false
	if riese:
		# passt in keine Seifenblase, ärgert ihn aber
		defeat()
		return true
	_trapped = true
	_kugel = kugel
	_kugel_dir = richtung
	_kugel_v = -180.0
	_trap_t = 0.0
	collision_layer = 0
	set_deferred("collision_mask", 0)
	Sfx.play("trap")
	return true


func _process_trapped(delta: float) -> void:
	_trap_t += delta
	if _kugel:
		_kullert(delta)
		return
	global_position.y -= 45.0 * delta
	global_position.x += sin(_trap_t * 4.0) * 25.0 * delta
	# Spieler berührt die Blase -> Plopp, Münze!
	var me := Rect2(global_position + Vector2(-26, -42), Vector2(52, 52))
	var popped := _trap_t > 3.0
	for p in Game.main.players:
		if p.is_normal() and me.intersects(_player_rect(p)):
			popped = true
	if popped:
		Sfx.play("pop")
		Game.add_coins(2)
		Fx.burst(get_parent(), global_position + Vector2(0, -16), Color(1, 0.9, 0.4), 14, 240.0, 6.0, 300.0, 0.5)
		queue_free()


## Die Schneekugel kullert davon und haut andere Gegner um. An der Wand, an einem Riesen oder an einem Mitspieler zerplatzt sie.
func _kullert(delta: float) -> void:
	var m: Node = Game.main
	var tief := KUGEL_R if _centered() else 0.0         # so weit liegt der Boden der Kugel unter dem Mittelpunkt des Gegners
	var boden: float = m.ground_y_below(global_position.x, global_position.y + tief - 24.0)
	_kugel_v += 1700.0 * delta
	global_position.y += _kugel_v * delta
	if global_position.y + tief >= boden and boden < m.level_size.y:
		global_position.y = boden - tief
		_kugel_v = -_kugel_v * 0.28 if _kugel_v > 260.0 else 0.0
	if global_position.y > m.level_size.y + 80.0:
		queue_free()
		return
	global_position.x += _kugel_dir * 285.0 * delta
	_roll += _kugel_dir * 285.0 * delta / KUGEL_R
	var mitte := global_position + _blasenmitte()
	var geplatzt: bool = _trap_t > 3.2 or m.is_solid_at(mitte + Vector2(_kugel_dir * (KUGEL_R + 3.0), -4.0))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or e.is_defeated() or e.global_position.distance_to(mitte) > KUGEL_R + 26.0 * e._gross:
			continue
		if e.kind != "urchin":
			e.defeat()
		if e.riese or e.kind == "urchin":
			geplatzt = true
	if _trap_t > 0.3:
		for p in m.players:
			if p.is_normal() and Rect2(mitte - Vector2.ONE * KUGEL_R, Vector2.ONE * KUGEL_R * 2.0).intersects(_player_rect(p)):
				geplatzt = true
	if geplatzt:
		Sfx.play("pop", 0.7)
		Game.add_coins(2)
		Fx.burst(get_parent(), mitte, Color.WHITE, 20, 260.0, 7.0, 520.0, 0.55)
		Effekte.sterne(get_parent(), mitte, 4)
		queue_free()


# ---------------------------------------------------------------- Aussehen
# Die Bilder kommen aus dem Gegner-Studio (tools/studio/gegner_studio.gd), Aufteilung in art/gegner/bogen.gd.

func _baue_bild() -> void:
	_art = "feuerspeier" if kind == "cannon" and Game.main and _fire_statue() else kind
	var d: Dictionary = Bogen.ARTEN[_art]
	if SCHATTEN.has(kind):
		_schatten = Sprite2D.new()
		_schatten.texture = _schatten_textur()
		_schatten.visible = false
		add_child(_schatten)
	match kind:
		"jelly":
			_extra = Effekt.feld("schein", Vector2(92, 92))
		"cannonball":
			_extra = Effekt.feld("rauch", Vector2(64, 28))
		"cloud":
			_extra = Effekt.feld("regen", Vector2(46, 46), Vector2(0, 34))
	if _extra:
		add_child(_extra)
	_bild = Sprite2D.new()
	_bild.texture = load("res://art/gegner/%s.png" % _art)
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bild.hframes = d.sp
	_bild.vframes = ceili(Bogen.bilder(_art) / float(d.sp))
	if d.get("glut", false):
		var werte := {"glut": load("res://art/gegner/%s_glut.png" % _art)}
		if kind == "spiky" or kind == "urchin":
			werte.merge({"nur_rosa": 1.0, "staerke": 1.5, "tempo": 4.0})
		_bild.material = Effekt.material("gegner", werte)
	elif kind == "jelly":
		_bild.material = Effekt.material("gegner", {"grund": 0.75, "tempo": 3.0})
	add_child(_bild)
	_blick = _seite()
	_anim_t = fposmod(_t * 7.0, float(d.anim["lauf"][0]))
	_blinzeln = randf_range(0.5, 3.5)
	_zeige(0.0)


## Weicher Schatten, eine gemeinsame Textur für alle
static func _schatten_textur() -> GradientTexture2D:
	if _schatten_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.10, 0.05, 0.22, 1.0))
		g.set_color(1, Color(0.10, 0.05, 0.22, 0.0))
		g.add_point(0.45, Color(0.10, 0.05, 0.22, 0.62))
		_schatten_tex = GradientTexture2D.new()
		_schatten_tex.gradient = g
		_schatten_tex.fill = GradientTexture2D.FILL_RADIAL
		_schatten_tex.fill_from = Vector2(0.5, 0.5)
		_schatten_tex.fill_to = Vector2(1.0, 0.5)
		_schatten_tex.width = 128
		_schatten_tex.height = 128
	return _schatten_tex


## Blickrichtung: Qualle und Seeigel haben keine
func _seite() -> float:
	return 1.0 if kind == "jelly" or kind == "urchin" or dir >= 0.0 else -1.0


func _process(delta: float) -> void:
	# weit weg: nichts zu tun
	if _defeated or _trapped or Game.main.is_near_view(global_position, 150.0):
		_zeige(delta)


func _zeige(delta: float) -> void:
	_bewegung(delta)
	var d: Dictionary = Bogen.ARTEN[_art]
	_bild.frame = Bogen.start(_art, _anim) + clampi(int(_anim_t), 0, d.anim[_anim][0] - 1)
	_blick = move_toward(_blick, _seite(), delta * 9.0)
	var b := _seite()
	if _defeated or _trapped or _anim == "sprung" or not d.anim.has("drehen"):
		_blick = b
	elif Drehung.bild(_blick, b) >= 0:
		_bild.frame = Bogen.start(_art, "drehen") + Drehung.bild(_blick, b)
		b = Drehung.seite(_blick, b)
	var neigung := 0.0
	if kind in ["flyer", "bee", "dragonling", "fish"] and not _trapped and not _defeated:
		if delta > 0.0:
			_steig = lerpf(_steig, clampf((global_position.y - _alt_y) / delta, -120.0, 120.0), minf(1.0, delta * 8.0))
		_alt_y = global_position.y
		neigung = clampf(_steig * 0.0022, -0.22, 0.22) * _blick
	var gr := _gross / Bogen.PIXEL
	var mitte := Vector2(0, -d.mitte * Bogen.EINHEIT * _gross + (0.0 if _centered() else 1.0))
	if _trapped:
		var klein := lerpf(1.0, IN_BLASE.get(kind, 0.9), minf(1.0, _trap_t * 7.0))
		_bild.transform = Transform2D(_roll if _kugel else sin(_trap_t * 2.2) * 0.16, Vector2(b, 1.0) * gr * klein * (0.8 if _kugel else 1.0), 0.0, _blasenmitte())
	elif _defeated:
		# plattgedrückt, federt kurz nach und verblasst dann
		var f := exp(-_defeat_t * 9.0) * cos(_defeat_t * 34.0) * 0.28
		var s := Vector2(1.0 + f, 1.0 - f)
		_bild.transform = Transform2D(0.0, Vector2(signf(b) * s.x, s.y) * gr, 0.0, mitte * s)
		modulate.a = 1.0 - smoothstep(0.30, 0.50, _defeat_t)
	else:
		var s := Vector2.ONE
		if riese and _schreck > 0.0:
			# wabbelt nach dem Treffer wie Pudding
			var f := sin(_schreck * 34.0) * _schreck * 0.36
			s = Vector2(1.0 + f, 1.0 - f)
		_bild.transform = Transform2D(neigung, Vector2(b, 1.0) * gr * s, 0.0, (mitte * s).rotated(neigung))
	_zeige_schatten()
	_zeige_extra(b)
	if _trapped:
		_zeige_blase()


## Welche Bewegung passt gerade? Setzt _anim und _anim_t.
func _bewegung(delta: float) -> void:
	_pust = maxf(0.0, _pust - delta)
	_landung = maxf(0.0, _landung - delta)
	if _defeated:
		_setze("besiegt", 0.0)
		return
	if _trapped:
		_schleife("gefangen", delta)
		return
	match kind:
		"dragonling":
			if _pust > 0.0:
				_setze("spucken", 5.0 + (1.0 - _pust / 0.30) * 3.0)
				return
			if active and _spit_timer < 0.4:
				_setze("spucken", clampf((0.4 - _spit_timer) / 0.4, 0.0, 0.99) * 5.0)
				return
		"salamander":
			if _act > 0.0:
				_setze("spucken", minf((0.75 - _act) / 0.50 * 6.0, 5.9) if _act > 0.25 else 6.0 + (0.25 - _act) / 0.25 * 4.0)
				return
		"snowman":
			if _act > 0.0:
				_setze("werfen", minf((0.6 - _act) / 0.42 * 7.0, 6.9) if _act > 0.18 else 7.0 + (0.18 - _act) / 0.18 * 3.0)
				return
		"cannon":
			if _act > 0.0:
				_setze("schuss", (0.5 - _act) / 0.5 * 8.0)
				return
			if active and _spit_timer < 0.6:
				_setze("laden", clampf((0.6 - _spit_timer) / 0.6, 0.0, 0.99) * 8.0)
				return
		"cloud":
			if _act > 0.0:
				# erst anschwellen, dann blitzen
				var t := 0.8 - _act
				_setze("laden", t / 0.3 * 4.0 if t < 0.3 else 4.0 + fmod((t - 0.3) * 12.0, 4.0))
				return
		"penguin":
			if active and not is_on_floor():
				_schleife("sprung", delta)
				return
		"hopper":
			if active and not is_on_floor():
				_war_luft = true
				var v := velocity.y
				_setze("sprung", 0.0 if v < -560.0 else (1.0 if v < -160.0 else (2.0 if v < 220.0 else 3.0)))
				return
			if _war_luft:
				_war_luft = false
				_landung = 0.14
			if _landung > 0.0:
				_setze("landen", 0.0 if _landung > 0.07 else 1.0)
				return
			if active and _hop_timer < 0.25:
				_setze("ausholen", clampf((0.25 - _hop_timer) / 0.25, 0.0, 0.99) * 4.0)
				return
	_laufen(delta)


## Grundbewegung mit Blinzeln. Läufer bewegen die Beine im Takt ihrer Geschwindigkeit.
func _laufen(delta: float) -> void:
	var n: Dictionary = Bogen.ARTEN[_art].anim
	var takt := 1.0
	if kind in ["walker", "spiky", "salamander", "penguin"]:
		takt = absf(velocity.x) / speed
	elif kind == "snowman":
		takt = absf(velocity.x) / 26.0
	if _anim != "lauf" and _anim != "blinzeln":
		_setze("lauf", 0.0)
	_blinzeln -= delta
	var vorher := _anim_t
	_anim_t = fposmod(_anim_t + delta * n["lauf"][1] * takt, float(n["lauf"][0]))
	if _anim_t < vorher and _blinzeln <= 0.0:
		# die ersten Bilder der Schleife gibt es auch mit geschlossenen Augen
		_anim = "blinzeln"
		_blinzeln = randf_range(1.6, 4.2)
	elif _anim == "blinzeln" and int(_anim_t) >= n["blinzeln"][0]:
		_anim = "lauf"


func _setze(name_: String, i: float) -> void:
	_anim = name_
	_anim_t = i


func _schleife(name_: String, delta: float) -> void:
	if _anim != name_:
		_setze(name_, 0.0)
	var a: Array = Bogen.ARTEN[_art].anim[name_]
	_anim_t = fposmod(_anim_t + delta * a[1], float(a[0]))


func _zeige_schatten() -> void:
	if _schatten == null:
		return
	_schatten.visible = false
	if _trapped or Game.main == null:
		return
	var h := 0.0
	var staerke := 0.58
	if _centered() or (active and not is_on_floor()):
		if Game.main.underwater:
			return
		var weit := 420.0 if _centered() else 320.0
		var gy: float = Game.main.ground_y_below(global_position.x, global_position.y - 4.0)
		h = gy - global_position.y
		if gy >= Game.main.level_size.y or h > weit:
			return
		staerke = 0.50 * (1.0 - h / weit)
	var br: float = SCHATTEN[kind] * _gross * (0.55 + 0.45 * staerke / 0.58)
	_schatten.visible = true
	_schatten.position = Vector2(0, h + 1.0)
	_schatten.scale = Vector2(br * 2.0, br * 0.40) / 128.0
	_schatten.modulate.a = staerke


func _zeige_extra(b: float) -> void:
	if _extra == null:
		return
	match kind:
		"jelly":
			_extra.visible = not _defeated
			_extra.scale = Vector2.ONE * (92.0 + 6.0 * sin(_t * 3.0)) / 4.0 * (0.75 if _trapped else 1.0)
		"cannonball":
			_extra.visible = not _defeated and not _trapped and _travel > 12.0
			_extra.position = Vector2(-signf(b) * 36.0, 0)
			_extra.scale = Vector2(64.0 * signf(b), 28.0) / 4.0
		"cloud":
			# nach dem Guss tröpfelt es noch ein wenig
			_extra.visible = active and not _defeated and not _trapped and _act <= 0.0 and _spit_timer > 2.0


func _blasenmitte() -> Vector2:
	return Vector2.ZERO if _centered() else Vector2(0, -KUGEL_R + 2.0 if _kugel else -16.0)


## Schillernde Seifenblase um gefangene Gegner. Eine Schneekugel liegt dahinter, der Gegner guckt vorne heraus
func _zeige_blase() -> void:
	if _kugel:
		if _blase == null:
			_blase = Effekt.feld("schneeball", Vector2.ONE * 4.0, _blasenmitte())
			add_child(_blase)
			move_child(_blase, _bild.get_index())
		_blase.scale = Vector2.ONE * KUGEL_R * 2.6 * (0.4 + 0.6 * minf(1.0, _trap_t * 6.0)) / 4.0
		_blase.rotation = _roll
		return
	if _blase == null:
		_blase = Effekt.feld("seifenblase", Vector2.ONE * 67.0, _blasenmitte())
		add_child(_blase)
	var auf := 0.5 + 0.5 * minf(1.0, _trap_t * 7.0)
	var w := sin(_trap_t * 6.0) * 0.035 + exp(-_trap_t * 6.0) * sin(_trap_t * 30.0) * 0.15
	_blase.scale = Vector2(1.0 + w, 1.0 - w) * auf * 67.0 / 4.0
