extends Node2D
## Ersatzkrone des Königs: fliegt wie ein Bumerang quer durch die Arena und kommt zurück. Unten herum: drüberspringen. Oben herum: unten bleiben.

const Effekte := preload("res://scripts/effekte.gd")
const KRONE := preload("res://art/figuren/zubehoer_krone.png")

var werfer: Node2D
var seite := 1.0
var weite := 620.0
var dauer := 2.3            # hin und zurück
var hoch := 26.0            # über dem Boden (Mitte der Krone)

var _t := 0.0
var _start := Vector2.ZERO
var _v := Vector2.ZERO


func _ready() -> void:
	z_index = 6
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func los(von: Vector2) -> void:
	_start = von
	global_position = von


func gefahr() -> Array:
	return [{"id": get_instance_id(), "art": "Krone", "r": Rect2(global_position + Vector2(-20, -13), Vector2(40, 26)), "v": _v, "g": 0.0}]


func fertig() -> bool:
	return _t >= dauer


func _physics_process(delta: float) -> void:
	_t += delta
	var k := _t / dauer
	if k >= 1.0 or Game.main.boss_done:
		queue_free()
		return
	var alt := global_position
	var hin := sin(PI * k)      # 0 -> 1 -> 0
	global_position = Vector2(_start.x + seite * weite * hin, lerpf(_start.y, werfer._floor_y - hoch if is_instance_valid(werfer) else _start.y, smoothstep(0.0, 0.16, minf(k, 1.0 - k))))
	_v = (global_position - alt) / maxf(delta, 0.001)
	for p in Game.main.players:
		var s: Vector2 = p.body_size()
		if p.is_normal() and Rect2(global_position + Vector2(-20, -13), Vector2(40, 26)).intersects(Rect2(p.global_position + Vector2(-s.x * 0.5, -s.y), s)):
			p.hurt()
	if int(_t * 12.0) != int((_t - delta) * 12.0):
		Effekte.funkeln(get_parent(), global_position, Color(1.5, 1.2, 0.4), 2, 60.0, 22.0, 0.4)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _t * 15.0 * seite, Vector2.ONE)
	draw_texture_rect(KRONE, Rect2(-36, -27, 72, 54), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
