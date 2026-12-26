extends Area2D
## Wurfgeschoss eines Endgegners: Schneeball, Feuerball oder Feder.

const Fx := preload("res://scripts/fx.gd")
const Effekt := preload("res://art/gegner/effekt.gd")

var kind := "snow"   # snow, fire, feather, ink, drop (Regentropfen), comet (Feuersturm)
var small := false
var gerade := false     # Feder fliegt waagrecht statt zu schaukeln (Sturmböe)
var velocity := Vector2.ZERO
var gravity_strength := 900.0
var _t := 0.0
var _bild: Node2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0 if kind != "feather" else 10.0
	if kind == "comet":
		c.radius = 15.0
	if small:
		c.radius = 8.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 6
	if kind == "feather" or kind == "ink":
		gravity_strength = 0.0
	_bild = _baue_bild()
	add_child(_bild)
	_bewege_bild()


func _physics_process(delta: float) -> void:
	_t += delta
	if kind == "feather" and not gerade:
		velocity.y = 150.0
		velocity.x = sin(_t * 3.0) * 120.0
	else:
		velocity.y += gravity_strength * delta
	global_position += velocity * delta
	if _t > 6.0 or (_t > 0.15 and Game.main.is_solid_at(global_position + Vector2(0, 8))):
		_burst()
		queue_free()
	_bewege_bild()


func _on_body_entered(body: Node) -> void:
	if body.has_method("hurt") and body.is_normal():
		body.hurt()
		_burst()
		queue_free()


func _burst() -> void:
	var col := Color.WHITE if kind == "snow" else (Color(1, 0.6, 0.2) if kind in ["fire", "comet"] else Color("ffd08a"))
	if kind == "drop":
		col = Color("7ac0ff")
	if kind == "ink":
		col = Color(0.25, 0.1, 0.3)
	Fx.burst(get_parent(), global_position, col, 8, 160.0, 5.0, 300.0, 0.35)


# ---------------------------------------------------------------- Aussehen

func _baue_bild() -> Node2D:
	match kind:
		"fire":
			return Effekt.feuer(9.0 if small else 13.0, 2.7)
		"comet":
			return Effekt.feuer(19.0, 3.9, 1.1)
		"drop":
			return Effekt.feld("tropfen", Vector2(15, 20))
		"ink":
			return Effekt.feld("tropfen", Vector2(31, 31), Vector2.ZERO,
					{"art": 1, "tief": Color("1c0a38"), "hell": Color("7a3ac8"), "kante": Color("b48aff")})
		"feather":
			return Effekt.feld("feder", Vector2(25, 36))
	return Effekt.feld("schneeball", Vector2.ONE * (20.0 if small else 27.0))


## Flammen zeigen in Flugrichtung, Federn schaukeln, Tropfen fallen mit der Spitze nach hinten
func _bewege_bild() -> void:
	match kind:
		"fire", "comet":
			_bild.rotation = velocity.angle()
			# langsam am höchsten Punkt: der Schweif wird kurz
			_bild.scale.x = clampf(velocity.length() / 260.0, 0.45, 1.0)
		"drop":
			_bild.rotation = velocity.angle() - PI * 0.5
		"feather":
			_bild.rotation = velocity.angle() - PI * 0.5 if gerade else sin(_t * 3.0) * 0.6
