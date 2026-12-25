extends Area2D
## Feuerball aus dem Feuer-Chili: hüpft über den Boden und besiegt jeden Gegner (auch Stachel-Grumpel und Quallen).
## Dem Endgegner macht er 1 Schaden.

const Fx := preload("res://scripts/fx.gd")
const Effekt := preload("res://art/gegner/effekt.gd")
const SPEED := 430.0
const BOUNCE := 260.0
const GRAVITY := 1500.0
const LIFETIME := 2.2

var dir := 1.0
var _vy := 80.0
var _t := 0.0
var _done := false
var _bild: Node2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4   # Gegner
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 11.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 6
	_bild = Effekt.feuer(11.0, 3.0)
	_bild.rotation = Vector2(dir * SPEED, _vy).angle()
	add_child(_bild)


func _physics_process(delta: float) -> void:
	_t += delta
	var m: Node = Game.main
	var water: bool = m.underwater
	_vy = minf(_vy + GRAVITY * (0.35 if water else 1.0) * delta, 700.0)
	var next := global_position + Vector2(dir * SPEED * delta, _vy * delta)
	if m.is_solid_at(next + Vector2(dir * 10.0, 0)):
		_pop()
		return
	if _vy > 0.0 and (m.is_solid_at(next + Vector2(0, 11)) or m.is_floor_at(next + Vector2(0, 11))):
		next.y = floorf((next.y + 11.0) / 48.0) * 48.0 - 11.0
		_vy = -BOUNCE * (0.6 if water else 1.0)
	global_position = next
	if _t > LIFETIME or global_position.y > m.level_size.y + 50.0:
		_pop()
		return
	if m.is_lava_at(global_position):
		_pop()
		return
	_bild.rotation = lerp_angle(_bild.rotation, Vector2(dir * SPEED, _vy).angle(), minf(1.0, delta * 18.0))


func _on_body_entered(body: Node) -> void:
	if _done:
		return
	if body.has_method("defeat") and body.has_method("is_defeated"):
		if not body.is_defeated():
			body.defeat()
	elif body.has_method("hit_by_bubble"):
		body.hit_by_bubble()
	_pop()


func _pop() -> void:
	if _done:
		return
	_done = true
	Fx.burst(get_parent(), global_position, Color(1, 0.6, 0.15), 10, 180.0, 6.0, 0.0, 0.35)
	queue_free()
