extends Node2D
## Feuersturm (Level mit "; feuersturm=1"):
##   setup(y)          Warnung am rechten Bildrand, dann fliegt ein großer Feuerball quer durchs Bild
##   setup_lava(pos)   Lava blubbert kurz, dann springt ein Feuerball hoch

const Fx := preload("res://scripts/fx.gd")
const Effekt := preload("res://art/gegner/effekt.gd")
const ProjectileScript := preload("res://scripts/boss_projectile.gd")

const WARN_TIME := 1.0
const COMET_SPEED := 400.0

var _mode := ""
var _t := 0.0
var _y := 0.0
var _bild: Sprite2D


func setup(y: float) -> void:
	_mode = "warn"
	_y = y
	z_index = 7
	# Schild (Radius 24) mit Pfeilen links davon
	_bild = Effekt.feld("warnung", Vector2(5.5, 3.2) * 24.0, Vector2(-1.15 * 24.0, 0))
	_bild.modulate.a = 0.0
	add_child(_bild)
	_follow()
	Sfx.play("fire", 0.55, -8.0)


func setup_lava(pos: Vector2) -> void:
	_mode = "lava"
	global_position = pos
	z_index = 5
	_bild = Effekt.feld("lavablubb", Vector2(80, 48), Vector2(0, -14), {}, true)
	add_child(_bild)


func _follow() -> void:
	var r: Rect2 = Game.main.camera.view_rect()
	global_position = Vector2(r.end.x - 46.0, _y)


func _physics_process(delta: float) -> void:
	_t += delta
	if _mode == "warn":
		_follow()
		if _t >= WARN_TIME:
			var p := ProjectileScript.new()
			p.kind = "comet"
			p.gravity_strength = 0.0
			p.velocity = Vector2(-COMET_SPEED, 0)
			get_parent().add_child(p)
			p.global_position = global_position + Vector2(90, 0)
			Sfx.play("fire", 0.7, -2.0)
			queue_free()
	elif _mode == "lava":
		if _t >= 0.6:
			var p := ProjectileScript.new()
			p.kind = "fire"
			p.gravity_strength = 1300.0
			p.velocity = Vector2(0, -780.0)
			get_parent().add_child(p)
			p.global_position = global_position + Vector2(0, -4)
			Fx.burst(get_parent(), global_position, Color(1, 0.6, 0.2), 8, 160.0, 5.0, 300.0, 0.4)
			queue_free()
	if _mode == "warn":
		_bild.modulate.a = minf(1.0, _t * 8.0)
	elif _mode == "lava":
		_bild.material.set_shader_parameter("fort", minf(1.0, _t / 0.6))
