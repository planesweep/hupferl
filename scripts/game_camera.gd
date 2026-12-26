extends Camera2D
## Gemeinsame Kamera: folgt allen Spielern und zoomt heraus, damit alle ins Bild passen.

const MIN_ZOOM := 0.6     # weiter herauszoomen geht nicht (sonst wird alles zu klein)
const MAX_ZOOM := 1.1
const SKY_ABOVE := 600.0  # so weit darf die Kamera über das Level hinaus in den Himmel

var _target := Vector2.ZERO
var _zoom := 1.0
var _lock_min := -INF
var _lock_max := INF
var _max_zoom := MAX_ZOOM
var _shake_time := 0.0
var _shake_amount := 0.0


func _ready() -> void:
	enabled = true
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()


func snap_to(pos: Vector2) -> void:
	_target = pos
	global_position = _clamp_center(pos, _zoom)


## Kamera bleibt zwischen min_x und max_x (Endgegner-Arena, Geheimraum)
func lock_x(min_x: float, max_x: float, max_zoom: float = MAX_ZOOM) -> void:
	_lock_min = min_x
	_lock_max = max_x
	_max_zoom = max_zoom
	_zoom = minf(_zoom, max_zoom)


func shake(amount: float, time: float) -> void:
	_shake_amount = amount
	_shake_time = time


func view_half() -> Vector2:
	return get_viewport_rect().size / zoom / 2.0


func view_rect() -> Rect2:
	var half := view_half()
	return Rect2(global_position - half, half * 2.0)


func _physics_process(delta: float) -> void:
	var m: Node = Game.main
	var alive: Array = m.alive_players()
	if not alive.is_empty():
		var first: Vector2 = alive[0].global_position
		var bb := Rect2(first, Vector2.ZERO)
		var leader: Node2D = alive[0]
		for p in alive:
			bb = bb.expand(p.global_position)
			if p.global_position.x > leader.global_position.x:
				leader = p
		var vp := get_viewport_rect().size
		var need := minf(vp.x / (bb.size.x + 420.0), vp.y / (bb.size.y + 360.0))
		_zoom = lerpf(_zoom, clampf(need, MIN_ZOOM, _max_zoom), 1.0 - exp(-3.0 * delta))
		var center := bb.get_center() + Vector2(0, -60)
		# Wenn nicht alle ins Bild passen, bleibt der Vorderste im Bild.
		var max_half := vp / MIN_ZOOM / 2.0
		center.x = maxf(center.x, leader.global_position.x - (max_half.x - 160.0))
		center.y = clampf(center.y, leader.global_position.y - (max_half.y - 120.0), leader.global_position.y + (max_half.y - 160.0))
		_target = center
	zoom = Vector2(_zoom, _zoom)
	var goal := _clamp_center(_target, _zoom)
	global_position = global_position.lerp(goal, 1.0 - exp(-6.0 * delta))
	global_position = _clamp_center(global_position, _zoom)
	if _shake_time > 0.0:
		_shake_time -= delta
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amount
	else:
		offset = Vector2.ZERO


func _clamp_center(c: Vector2, z: float) -> Vector2:
	var m: Node = Game.main
	var size: Vector2 = m.level_size
	var half := get_viewport_rect().size / z / 2.0
	var left := maxf(0.0, _lock_min)
	# der Geheimraum liegt rechts neben dem Level
	var right := _lock_max if _lock_min >= size.x else minf(size.x, _lock_max)
	var out := c
	if right - left <= half.x * 2.0:
		out.x = (left + right) * 0.5
	else:
		out.x = clampf(c.x, left + half.x, right - half.x)
	var top := (0.0 if m.underwater else -SKY_ABOVE) + half.y
	var bottom := size.y - half.y
	out.y = bottom if top > bottom else clampf(c.y, top, bottom)
	return out
