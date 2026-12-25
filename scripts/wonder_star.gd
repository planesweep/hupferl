extends Area2D
## Zauberstern: Wer ihn berührt, startet die Wunder-Zeit für alle
## (leichtere Schwerkraft, bunter Himmel, Münzregen).

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const STERN := preload("res://shaders/welt/zauberstern.gdshader")

var _taken := false


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 28.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 4
	# Regenbogen, Pochen, Lichthof und Funkeln laufen im Schattierer; gezeichnet wird nur einmal
	var mat := ShaderMaterial.new()
	mat.shader = STERN
	mat.set_shader_parameter("daten", load("res://art/welt/zauberstern.png"))
	material = mat


func _on_body_entered(body: Node) -> void:
	if _taken or not (body.has_method("is_alive") and body.is_alive()):
		return
	_taken = true
	Game.main.start_wonder()
	Effekte.schein(get_parent(), global_position, Color(1.0, 0.85, 0.5, 0.6), 240.0, 0.5)
	for k in 3:
		Effekte.ring(get_parent(), global_position, Color(Color.from_hsv(k * 0.3, 0.5, 1.0), 0.8), 130.0 + k * 90.0, 0.5 + k * 0.15)
	Effekte.funkeln(get_parent(), global_position, Color(1.5, 1.3, 0.7), 26, 420.0, 36.0, 1.0)
	Effekte.sterne(get_parent(), global_position, 10, 460.0, 30.0)
	queue_free()


func _draw() -> void:
	draw_rect(Rect2(-52, -52, 104, 104), Color.WHITE)
