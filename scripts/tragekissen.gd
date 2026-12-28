extends CharacterBody2D
## Tragekissen ("t" im Level): Mit der Wink-Taste (Y, Tastatur - oder E) hebt man es auf und legt es woanders wieder hin.
## Wer draufspringt, fliegt so hoch wie von der Sprungfeder. So kommt man an Münzen, die sonst zu hoch hängen: Kissen darunter legen.
## Fällt es in ein Loch oder bleibt es lange hinter euch liegen, ist es wieder an seinem Platz.

const Effekte := preload("res://scripts/effekte.gd")
const Fx := preload("res://scripts/fx.gd")
const Pups := preload("res://scripts/pups.gd")
const BILD := preload("res://art/figuren/zubehoer_pupskissen.png")
const HOCH := 60.0
const FUSS := 0.82
const REICHT := 58.0         # so nah muss man zum Aufheben sein
const HEIM_NACH := 3.0
const BLAU := Color(0.42, 1.05, 1.35)      # aus dem rosa Kissen wird ein blaues

var traeger: Node2D = null
var _heim := Vector2.ZERO
var _t := 0.0
var _weg_t := 0.0
var _platt := 0.0
var _wackel := 0.0
var _hinweis := 0.0
var _wer: Node2D = null      # für wen der Knopf gezeigt wird


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 4.0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(46, 20)
	cs.shape = r
	cs.position = Vector2(0, -10)
	add_child(cs)
	add_to_group("tragekissen")
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	(func() -> void: _heim = global_position).call_deferred()


func _physics_process(delta: float) -> void:
	var m: Node = Game.main
	_t += delta
	_platt = move_toward(_platt, 0.0, delta * 3.2)
	_wackel = move_toward(_wackel, 0.0, delta * 1.3)
	if traeger:
		if not is_instance_valid(traeger) or not traeger.is_normal():
			_los()
		else:
			velocity = Vector2.ZERO
			global_position = traeger.global_position + Vector2(0, -traeger.body_size().y - 4.0 - absf(sin(_t * 9.0)) * minf(4.0, absf(traeger.velocity.x) * 0.015))
		_zeige(delta)
		return
	if not m.is_near_view(global_position, 80.0):
		_weg_t += delta
		if _weg_t > HEIM_NACH and global_position.distance_to(_heim) > 4.0:
			_nach_hause()
		return
	_weg_t = 0.0
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
	velocity.y = minf(velocity.y + 1800.0 * delta, 800.0)
	move_and_slide()
	for p in m.players:
		_huepft(p)
	if global_position.y > m.level_size.y + 120.0 or m.is_lava_at(global_position + Vector2(0, -6)):
		_nach_hause()
	_zeige(delta)


## Nur wer von oben kommt, wird geworfen. Vorbeigehen und danebenstehen geht ganz normal
func _huepft(p: Node2D) -> void:
	if not p.is_normal() or p.is_on_floor() or p.velocity.y < 60.0 or not is_on_floor():
		return
	var d := p.global_position - global_position
	if absf(d.x) > 27.0 + p.body_size().x * 0.5 or d.y < -30.0 or d.y > 4.0:
		return
	p.kissen_bounce(p.SPRING_JUMP)
	_platt = 1.0
	_wackel = 1.0
	Sfx.pups("", randf_range(0.95, 1.3), -1.0)
	Pups.wolke(get_parent(), global_position + Vector2(40, -20), Vector2(1, -0.35), 0.7)


func nah_genug(p: Node2D) -> bool:
	var d := p.global_position - global_position
	return traeger == null and is_on_floor() and absf(d.x) < REICHT and absf(d.y) < 40.0


func aufheben(p: Node2D) -> void:
	traeger = p
	p.traegt = self
	Sfx.play("item", 1.3, -5.0)
	Effekte.funkeln(get_parent(), global_position + Vector2(0, -20), Color(0.7, 1.3, 1.6), 6, 120.0, 22.0)


## Vor die Füße legen; steht dort eine Wand, dann unter sich
func ablegen() -> void:
	var p := traeger
	_los()
	if p == null:
		return
	var vor := p.global_position + Vector2(p.facing * 44.0, -6.0)
	var frei: bool = not Game.main.is_solid_at(vor + Vector2(p.facing * 20.0, -12.0)) and not Game.main.is_solid_at(vor + Vector2(0, -12.0))
	global_position = vor if frei else p.global_position + Vector2(0, -2.0)
	velocity = Vector2(p.velocity.x * 0.25, 0)
	Sfx.play("bump", 1.3, -8.0)
	_wackel = 0.6


func _los() -> void:
	if is_instance_valid(traeger):
		traeger.traegt = null
	traeger = null


func _nach_hause() -> void:
	Effekte.staub(get_parent(), global_position, 0.6)
	velocity = Vector2.ZERO
	global_position = _heim
	_weg_t = 0.0
	Effekte.funkeln(get_parent(), _heim + Vector2(0, -20), Color(0.7, 1.3, 1.6), 8)


func _zeige(delta: float) -> void:
	var wer: Node2D = null
	for p in Game.main.players:
		if p.is_normal() and not p.kid and p.traegt == null and nah_genug(p):
			wer = p
	if wer:
		_wer = wer
	_hinweis = move_toward(_hinweis, float(wer != null), delta * 6.0)
	queue_redraw()


func _draw() -> void:
	var auf := 1.0 + 0.03 * sin(_t * 2.6) - 0.62 * _platt * _platt + 0.10 * sin(_t * 34.0) * _wackel
	var breit := 1.0 + 0.28 * _platt - 0.04 * sin(_t * 34.0) * _wackel
	var g := Vector2(HOCH * BILD.get_width() / BILD.get_height() * breit, HOCH * auf)
	draw_texture_rect(BILD, Rect2(-g.x * 0.5, -g.y * FUSS, g.x, g.y), false, BLAU)
	if _hinweis > 0.01 and is_instance_valid(_wer):
		# der Knopf zum Aufheben
		var c := Vector2(0, -78.0 + sin(_t * 4.0) * 4.0)
		draw_set_transform(c, 0.0, Vector2(_hinweis, _hinweis))
		draw_circle(Vector2.ZERO, 20.0, Color(0.17, 0.10, 0.32), true, -1.0, true)
		draw_circle(Vector2.ZERO, 16.5, Color("ffd23b"), true, -1.0, true)
		Fx.text(self, Game.font, Vector2(-20, 9), _wer.wink_taste(), 25, Color(0.17, 0.10, 0.32), HORIZONTAL_ALIGNMENT_CENTER, 40, 0)
		draw_set_transform_matrix(Transform2D.IDENTITY)
