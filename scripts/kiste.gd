extends CharacterBody2D
## Schiebekiste ("s" im Level): Wer dagegenläuft, schiebt sie, zu zweit geht es schneller. Draufklettern bringt einen Block mehr Höhe,
## man kann sie stapeln, in Löcher schubsen und auf Klangsteine schieben. Fällt sie jemandem Bösen auf den Kopf, ist der besiegt.
## Steckt sie irgendwo fest: einfach weitergehen. Ist sie eine Weile aus dem Bild, steht sie wieder an ihrem Platz.

const Effekte := preload("res://scripts/effekte.gd")
const Bilder := preload("res://shaders/welt/bilder.gd")
const GROSS := 46.0
const TEMPO := 125.0
const HEIM_NACH := 2.5       # Sekunden außer Sicht

var _heim := Vector2.ZERO
var _weg_t := 0.0
var _knarz := 0.0
var _platt := 0.0
var _war_luft := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 4.0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(GROSS, GROSS)
	cs.shape = r
	cs.position = Vector2(0, -GROSS * 0.5)
	add_child(cs)
	add_to_group("kisten")
	add_to_group("wechselhaft")      # hierhin setzt player.gd kein Kleinkind zurück
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	(func() -> void: _heim = global_position).call_deferred()


func _physics_process(delta: float) -> void:
	var m: Node = Game.main
	if global_position.y > m.level_size.y + 150.0 or m.is_lava_at(global_position + Vector2(0, -10)):
		_nach_hause(true)
		return
	if not m.is_near_view(global_position, 60.0):
		_weg_t += delta
		if _weg_t > HEIM_NACH and global_position.distance_to(_heim) > 4.0 and not m.is_near_view(_heim, 60.0):
			_nach_hause(false)
		return
	_weg_t = 0.0
	var schub := 0.0
	var schieber: Array = m.players.filter(func(p: Node2D) -> bool: return _schiebt(p) != 0.0)
	for p in schieber:
		schub += _schiebt(p)
	velocity.x = move_toward(velocity.x, clampf(schub, -1.6, 1.6) * TEMPO, 900.0 * delta)
	velocity.y = minf(velocity.y + 2000.0 * delta, 900.0)
	var fall := velocity.y
	move_and_slide()
	for p in schieber:
		# wer schiebt, bleibt dran (sonst bremst ihn die Kiste in jedem Bild auf null)
		if signf(velocity.x) == signf(p.lauf_x):
			p.velocity.x = velocity.x
	if is_on_floor():
		if _war_luft and fall > 260.0:
			_platt = 1.0
			Sfx.play("bump", 0.7, -3.0)
			Effekte.staub(get_parent(), global_position, 0.8)
		if absf(velocity.x) > 40.0:
			_knarz -= delta
			if _knarz <= 0.0:
				_knarz = 0.26
				Sfx.play("bump", randf_range(0.42, 0.5), -15.0)
				Effekte.staub(get_parent(), global_position + Vector2(-signf(velocity.x) * 20.0, 0), 0.25, -signf(velocity.x))
	elif fall > 200.0:
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.is_defeated() and Rect2(global_position + Vector2(-30, -10), Vector2(60, 34)).intersects(e._hit_rect()):
				e.defeat()
	_war_luft = not is_on_floor()
	_platt = move_toward(_platt, 0.0, delta * 5.0)
	queue_redraw()


## Drückt diese Figur gegen die Kiste? 1 = nach rechts, -1 = nach links
func _schiebt(p: Node2D) -> float:
	if not p.is_normal() or not p.is_on_floor() or p.lauf_x == 0.0:
		return 0.0
	var d := global_position - p.global_position
	if absf(d.y) > 14.0 or signf(d.x) != signf(p.lauf_x):
		return 0.0
	return signf(p.lauf_x) if absf(d.x) < GROSS * 0.5 + p.body_size().x * 0.5 + 5.0 else 0.0


func _nach_hause(puff: bool) -> void:
	if puff:
		Sfx.play("pop", 0.7, -6.0)
	velocity = Vector2.ZERO
	global_position = _heim
	_weg_t = 0.0
	_war_luft = false
	Effekte.staub(get_parent(), _heim, 1.0)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0 + 0.10 * _platt, 1.0 - 0.14 * _platt))
	male(self, Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Bild der Kiste, fuss = Mitte der Unterkante (auch für "Was ist was?")
static func male(ci: CanvasItem, fuss: Vector2, gross: float = 1.0) -> void:
	var mitte := fuss + Vector2(0, -GROSS * 0.5 - 0.5) * gross
	ci.draw_texture_rect(Bilder.tex("block_leer"), Rect2(mitte - Vector2(25, 25) * gross, Vector2(50, 50) * gross), false, Color(1.0, 0.86, 0.68))
	# Streben: dunkler Rand, helles Holz
	var h := 17.0 * gross
	for s in [-1.0, 1.0]:
		ci.draw_line(mitte + Vector2(-h * s, -h), mitte + Vector2(h * s, h), Color("6b4019"), 10.0 * gross, true)
		ci.draw_line(mitte + Vector2(-h * s, -h), mitte + Vector2(h * s, h), Color("d9a05c"), 6.5 * gross, true)
	var rahmen := Rect2(mitte - Vector2(20, 20) * gross, Vector2(40, 40) * gross)
	ci.draw_rect(rahmen, Color("6b4019"), false, 5.0 * gross, true)
	ci.draw_rect(rahmen, Color("e0ac68"), false, 2.5 * gross, true)
