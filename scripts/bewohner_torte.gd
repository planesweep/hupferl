extends Node2D
## Eine Torte, die Schweini in die Luft wirft. Fangen bringt eine Münze, am Boden macht sie Platsch.

signal fertig(gefangen: bool)

const Bewohner := preload("res://scripts/bewohner.gd")
const Effekte := preload("res://scripts/effekte.gd")
const SCHWER := 760.0

var sorte := 0

var _v := Vector2.ZERO
var _boden := 0.0
var _t := 0.0
var _vorbei := false
var _bild: Sprite2D

static var _serie := 0       # hintereinander gefangen: der Ton steigt


func _ready() -> void:
	z_index = 6
	_bild = Bewohner.ding("torte", sorte, 0.62)
	_bild.position = Vector2(0, 18)
	add_child(_bild)


## In "zeit" Sekunden im Bogen von da nach dort
func fliege(von: Vector2, nach: Vector2, zeit: float) -> void:
	global_position = von
	_boden = nach.y
	_v = Vector2((nach.x - von.x) / zeit, (nach.y - 14.0 - von.y) / zeit - 0.5 * SCHWER * zeit)


func _physics_process(delta: float) -> void:
	if _vorbei:
		return
	_t += delta
	_v.y += SCHWER * delta
	global_position += _v * delta
	rotation = sin(_t * 5.0) * 0.22
	if _v.y > -60.0:      # erst wenn sie herunterkommt
		for p in Game.main.players:
			if not p.is_normal():
				continue
			var s: Vector2 = p.body_size()
			var mitte: Vector2 = p.global_position + Vector2(0, -s.y * 0.5)
			if absf(mitte.x - global_position.x) < s.x * 0.5 + 24.0 and absf(mitte.y - global_position.y) < s.y * 0.5 + 24.0:
				_gefangen()
				return
	if global_position.y >= _boden - 14.0:
		_platsch()


func _gefangen() -> void:
	_vorbei = true
	Game.add_coins(1)
	_serie = mini(_serie + 1, 7)
	Sfx.play("coin", 0.9 + 0.12 * _serie, -4.0)
	Sfx.play("pop", 1.3, -8.0)
	Effekte.ring(get_parent(), global_position, Color(1.0, 0.75, 0.88, 0.9), 46.0, 0.3)
	Effekte.teilchen(get_parent(), global_position, Color.WHITE, {"bild": "blatt", "n": 8, "tempo": 210.0, "groesse": 12.0, "zeit": 0.6, "schwere": 500.0,
			"dreh": 400.0, "farben": Effekte.STREUSEL})
	fertig.emit(true)
	queue_free()


func _platsch() -> void:
	_vorbei = true
	_serie = 0
	global_position.y = _boden
	rotation = 0.0
	z_index = 1
	_bild.queue_free()
	_bild = Bewohner.ding("klecks", 0, 0.62)
	add_child(_bild)
	Sfx.play("bump", 1.5, -9.0)
	Effekte.teilchen(get_parent(), global_position + Vector2(0, -6), Color(1.0, 0.86, 0.94, 0.95), {"n": 7, "tempo": 190.0, "groesse": 15.0, "zeit": 0.5,
			"schwere": 700.0, "faecher": 70.0, "ende": 0.7})
	fertig.emit(false)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)
