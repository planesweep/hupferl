extends Area2D
## Bodenwelle: rollt nach der Landung eines schweren Endgegners am Boden entlang. Drüberspringen!
## farbe: Staub (König Grumpel) oder Feuer (Vulkan-König)

const Effekte := preload("res://scripts/effekte.gd")

const HOCH := 30.0

var velocity := Vector2(250, 0)
var gravity_strength := 0.0
var weite := 520.0         # so weit rollt sie
var feuer := false

var _t := 0.0
var _weg := 0.0
var _staub_t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, HOCH - 8.0)
	cs.shape = r
	cs.position = Vector2(0, -HOCH * 0.5 + 2.0)
	add_child(cs)
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _physics_process(delta: float) -> void:
	_t += delta
	global_position += velocity * delta
	_weg += absf(velocity.x) * delta
	var rand: Vector2 = global_position + Vector2(signf(velocity.x) * 14.0, -10.0)
	if _weg > weite or Game.main.is_solid_at(rand) or Game.main.boss_done:
		Effekte.staub(get_parent(), global_position, 0.7)
		queue_free()
		return
	for b in get_overlapping_bodies():
		# direkt neben dem Endgegner ist sie noch zu klein, um weh zu tun
		if b.has_method("hurt") and b.is_normal() and _t > 0.24 and _weg < weite - 24.0:
			b.hurt()
	_staub_t -= delta
	if _staub_t <= 0.0:
		_staub_t = 0.07
		if feuer:
			Effekte.teilchen(get_parent(), global_position + Vector2(0, -8), Color(2.0, 0.8, 0.2), {"bild": "schein", "n": 3, "tempo": 120.0, "groesse": 15.0, "zeit": 0.4, "schwere": -160.0, "hell": true, "faecher": 50.0})
		else:
			Effekte.staub(get_parent(), global_position, 0.25)
	queue_redraw()


func _draw() -> void:
	# drei rollende Bäusche, vorne der höchste
	var auf := minf(1.0, _t * 6.0) * clampf((weite - _weg) / 60.0, 0.0, 1.0)
	var vorn := signf(velocity.x)
	var hell := Color(2.2, 1.1, 0.25) if feuer else Color(1.0, 0.96, 0.84)
	var dunkel := Color(1.7, 0.45, 0.1) if feuer else Color(0.80, 0.70, 0.54)
	var bild := Effekte.bild("bausch")
	for i in 4:
		var g := (HOCH * 1.75 - i * 7.0) * auf * (1.0 + 0.10 * sin(_t * 22.0 + i * 2.0))
		var p := Vector2(-vorn * i * 16.0, -g * 0.42)
		draw_set_transform(p, _t * vorn * 9.0 + i, Vector2.ONE)
		draw_texture_rect(bild, Rect2(-g * 0.5, -g * 0.5, g, g), false, hell.lerp(dunkel, i / 3.0))
	draw_set_transform_matrix(Transform2D.IDENTITY)
