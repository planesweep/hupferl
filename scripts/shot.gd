extends Area2D
## Seifenblase aus dem Blasenstab: fängt Gegner ein, macht dem Endgegner Schaden.
## In der Schneewelt ist es ein Schneeball: Er fliegt im Bogen und packt Gegner in eine Schneekugel, die davonkullert.

const Fx := preload("res://scripts/fx.gd")
const Effekt := preload("res://art/gegner/effekt.gd")
const SPEED := 470.0
const LIFETIME := 1.0

var dir := 1.0
var schnee := false
var _t := 0.0
var _done := false
var _bild: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4   # Boden und Gegner
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 13.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 6
	schnee = Game.main.theme_name == "schnee"
	_bild = Effekt.feld("schneeball", Vector2.ONE * 26.0) if schnee else Effekt.feld("seifenblase", Vector2.ONE * 12.0)
	add_child(_bild)


func _physics_process(delta: float) -> void:
	_t += delta
	if schnee:
		position += Vector2(dir * 600.0, -60.0 + 420.0 * _t) * delta
		_bild.rotation += dir * 14.0 * delta
		if _t > LIFETIME * 1.6:
			_pop()
		return
	position.x += dir * SPEED * delta * (1.0 - _t * 0.35)
	position.y += (-35.0 + sin(_t * 12.0) * 70.0) * delta
	if _t > LIFETIME:
		_pop()
	# ploppt auf und wabbelt im Flug
	var r := (13.0 + sin(_t * 10.0) * 1.5) * minf(1.0, 0.4 + _t * 8.0)
	var w := 0.10 * sin(_t * 14.0)
	_bild.scale = Vector2(1.0 + w, 1.0 - w) * r * 2.24 / 4.0


func _on_body_entered(body: Node) -> void:
	if _done or body.is_in_group("oneway"):
		return
	if body.has_method("trap"):
		body.trap(schnee, dir)
	elif body.has_method("hit_by_bubble"):
		body.hit_by_bubble()
	_pop()


func _pop() -> void:
	if _done:
		return
	_done = true
	Fx.burst(get_parent(), global_position, Color.WHITE if schnee else Color(0.75, 0.95, 1.0), 8, 160.0, 5.0, 500.0 if schnee else 0.0, 0.3)
	if schnee:
		Sfx.play("pop", 0.55, -10.0)
	queue_free()
