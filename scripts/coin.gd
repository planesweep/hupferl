extends Area2D
## Münze. Bei "falling = true" schwebt sie langsam vom Himmel (Wunder-Zeit).

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Bilder := preload("res://shaders/welt/bilder.gd")
const MUENZE := preload("res://shaders/welt/muenze.gdshader")

const TONLEITER := [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]

# Alle Münzen teilen ein Material: Drehen, Schweben und Funkeln laufen im Schattierer.
static var _material: ShaderMaterial

var falling := false
var collected := false
var _t := 0.0
static var _serie := 0          # schnell hintereinander gesammelt klingt wie eine Tonleiter
static var _zuletzt := 0
var _fall_speed := 0.0
var _sway := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 18.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 2
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = MUENZE
	material = _material
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if falling:
		_fall_speed = randf_range(90.0, 150.0)
		_sway = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	if falling and not collected:
		position.y += _fall_speed * delta
		position.x += sin(_t * 2.0 + _sway) * 40.0 * delta
		if position.y > Game.main.level_size.y + 50.0:
			queue_free()


func _on_body_entered(body: Node) -> void:
	if collected:
		return
	if body.has_method("is_alive") and body.is_alive():
		collect()


func collect(rise: float = 40.0, time: float = 0.25) -> void:
	collected = true
	queue_redraw()   # schwebt nicht mehr
	set_deferred("monitoring", false)
	Game.add_coins(1)
	var jetzt := Time.get_ticks_msec()
	_serie = mini(_serie + 1, TONLEITER.size() - 1) if jetzt - _zuletzt < 750 else 0
	_zuletzt = jetzt
	Sfx.play("coin", TONLEITER[_serie], -4.0)
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y - rise, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(self, "modulate:a", 0.0, time).set_delay(time * 0.4)
	tw.tween_callback(queue_free)
	Effekte.ring(get_parent(), global_position, Color(1.0, 0.78, 0.15, 0.95), 42.0, 0.3)
	Effekte.funkeln(get_parent(), global_position, Color(1.5, 1.2, 0.35), 5 + mini(_serie, 5), 150.0, 24.0, 0.5)


## Aus einem ?-Block herausgehüpft
func pop_up() -> void:
	collect(80.0, 0.45)


func _draw() -> void:
	# Blau der Zeichenfarbe sagt dem Schattierer, ob die Münze schwebt
	var schweben := 0.0 if (falling or collected) else 1.0
	draw_texture_rect(Bilder.tex("muenze"), Bilder.rechteck("muenze", Vector2.ZERO), false, Color(1, 1, schweben, 1))
