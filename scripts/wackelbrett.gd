extends AnimatableBody2D
## Wackelbrett ("x" im Level, zwei oder drei nebeneinander ergeben ein Brett): Wer draufsteht, hat kurz Zeit.
## Es zittert, fällt hinunter und ist nach ein paar Sekunden wieder da. Bei Leicht hält es länger.

const Bilder := preload("res://shaders/welt/bilder.gd")
const Effekte := preload("res://scripts/effekte.gd")
const WEG := 2.2           # so lange bleibt es verschwunden

var breite := 144.0
var start := Vector2.ZERO  # Mitte der Oberkante

var _state := "ruht"       # ruht, zittert, faellt, kommt
var _t := 0.0
var _zeit := 0.0
var _v := 0.0
var _cs: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	_cs = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(breite, 16)
	_cs.shape = r
	_cs.position = Vector2(0, 8)
	_cs.one_way_collision = true
	_cs.one_way_collision_margin = 12.0
	add_child(_cs)
	add_to_group("oneway")
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _haelt() -> float:
	return [1.15, 0.80, 0.60][Game.schwierigkeit]


func _physics_process(delta: float) -> void:
	_t += delta
	_zeit += delta
	match _state:
		"ruht":
			for p in Game.main.players:
				if p.is_normal() and p.is_on_floor() and absf(p.global_position.x - start.x) < breite * 0.5 + 12.0 and absf(p.global_position.y - start.y) < 8.0:
					_wechsel("zittert")
					Sfx.play("bump", 0.7, -8.0)
					break
			return
		"zittert":
			if _zeit > _haelt():
				_wechsel("faellt")
				_v = 40.0
				_cs.set_deferred("disabled", true)
				Sfx.play("break", 1.3, -8.0)
				Effekte.staub(get_parent(), start + Vector2(0, 14), 0.8)
		"faellt":
			_v = minf(_v + 1500.0 * delta, 900.0)
			position.y += _v * delta
			rotation += delta * 0.6
			modulate.a = 1.0 - smoothstep(0.25, 0.7, _zeit)
			if _zeit > WEG:
				_wechsel("kommt")
				position = start
				rotation = 0.0
		"kommt":
			modulate.a = minf(1.0, _zeit * 4.0)
			if _zeit > 0.25 and not _besetzt():
				_wechsel("ruht")
				_cs.set_deferred("disabled", false)
				Sfx.play("pop", 0.8, -14.0)
	queue_redraw()


## Niemanden einklemmen, der gerade hindurchspringt
func _besetzt() -> bool:
	for p in Game.main.players:
		if Rect2(start + Vector2(-breite * 0.5 - 20.0, -4.0), Vector2(breite + 40.0, 80.0)).has_point(p.global_position):
			return true
	return false


func _wechsel(s: String) -> void:
	_state = s
	_zeit = 0.0
	queue_redraw()


func _draw() -> void:
	var name := "lift_%s" % Game.main.theme_name
	if not Bilder.Stuecke.BEREICH.has(name):
		name = "lift_wiese"
	var z := sin(_t * 55.0) * 2.2 if _state == "zittert" else 0.0
	draw_set_transform(Vector2(z, absf(z) * 0.5), z * 0.008, Vector2(breite / 144.0, 1.0))
	# rötlicher als die festen Bretter und mit Rissen, damit man sie erkennt
	Bilder.zeichne(self, name, Vector2.ZERO, false, Color(1.0, 0.76, 0.66))
	draw_set_transform(Vector2(z, 0))
	for i in 3:
		var x := breite * (-0.30 + 0.30 * i)
		draw_polyline(PackedVector2Array([Vector2(x, 2), Vector2(x + 4, 6), Vector2(x - 1, 10), Vector2(x + 3, 15)]), Color(0.18, 0.08, 0.10, 0.75), 2.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
