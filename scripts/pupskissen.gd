extends Area2D
## Pupskissen ("p" im Level): draufhüpfen, PFFFT, und es geht im hohen Bogen weiter. Nicht ganz so hoch wie die Sprungfeder.

const Pups := preload("res://scripts/pups.gd")
const BILD := preload("res://art/figuren/zubehoer_pupskissen.png")
const HOCH := 64.0         # Bildhöhe im Spiel
const FUSS := 0.82         # hier im Bild steht das Kissen auf dem Boden

var _platt := 0.0          # 1 = ganz zusammengedrückt
var _wackel := 0.0
var _t := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(62, 24)
	cs.shape = r
	cs.position = Vector2(0, -12)
	add_child(cs)
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _physics_process(delta: float) -> void:
	_t += delta
	for b in get_overlapping_bodies():
		if b.has_method("kissen_bounce") and b.is_normal() and b.velocity.y >= 0.0:
			b.kissen_bounce()
			if _platt < 0.6:
				Sfx.pups("", randf_range(0.85, 1.2), -1.0)
				Pups.wolke(get_parent(), global_position + Vector2(42, -20), Vector2(1, -0.35), 0.8)
			_platt = 1.0
			_wackel = 1.0
	_platt = move_toward(_platt, 0.0, delta * 3.2)
	_wackel = move_toward(_wackel, 0.0, delta * 1.3)
	if Game.main.is_near_view(global_position, 80.0):
		queue_redraw()


func _draw() -> void:
	# atmet leise, wird platt und plustert sich zitternd wieder auf
	var auf := 1.0 + 0.03 * sin(_t * 2.6) - 0.62 * _platt * _platt + 0.10 * sin(_t * 34.0) * _wackel
	var breit := 1.0 + 0.28 * _platt - 0.04 * sin(_t * 34.0) * _wackel
	var g := Vector2(HOCH * BILD.get_width() / BILD.get_height() * breit, HOCH * auf)
	draw_texture_rect(BILD, Rect2(-g.x * 0.5, -g.y * FUSS, g.x, g.y), false)
