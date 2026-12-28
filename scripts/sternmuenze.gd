extends Area2D
## Sternmünze ("+" im Level): drei in jedem Level, gut versteckt oder schwer zu holen. Wird gespeichert, auch wenn man danach verliert.
## Alle drei eines Levels: ein Extraleben. Schon gefundene sind durchsichtig und geben nur noch ein paar Münzen.

const Effekte := preload("res://scripts/effekte.gd")
const Fx := preload("res://scripts/fx.gd")
const MUENZE := preload("res://art/figuren/zubehoer_muenze.png")
const STERN := preload("res://art/figuren/zubehoer_stern.png")
const TOENE := [1.0, 1.26, 1.5]

var nummer := 0             # 0 bis 2, von links nach rechts
var _hatte := false
var _weg := false
var _t := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 34.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_genommen)
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hatte = Game.hat_sternmuenze(Game.level_index, nummer)
	add_to_group("licht")


func licht_radius() -> float:
	return 95.0


func _process(delta: float) -> void:
	_t += delta
	if Game.main.is_near_view(global_position, 60.0):
		queue_redraw()


func _physics_process(_delta: float) -> void:
	# wer als Blase hereinschwebt und hier platzt, bekommt sie auch (body_entered kam dann schon zu früh)
	if not _weg and has_overlapping_bodies():
		for b in get_overlapping_bodies():
			_genommen(b)


func _genommen(body: Node) -> void:
	if _weg or not (body.has_method("is_alive") and body.is_alive()):
		return
	_weg = true
	var neu: bool = Game.finde_sternmuenze(Game.level_index, nummer)
	Effekte.ring(get_parent(), global_position, Color(1.0, 0.85, 0.3, 0.9), 110.0, 0.45)
	Effekte.sterne(get_parent(), global_position, 9, 420.0)
	Effekte.funkeln(get_parent(), global_position, Color(1.6, 1.3, 0.5), 22, 300.0, 32.0, 0.9)
	Sfx.play("star", 1.0 + 0.12 * nummer, -2.0)
	for i in 3:
		Sfx.play("coin", TOENE[i] * (1.0 + 0.12 * nummer), -6.0)
	if neu:
		Game.punkte_dazu(500)
		Fx.zahl(get_parent(), global_position + Vector2(0, -40), "+500", Color("ffd23b"), 34)
		var n: int = Game.zahl_sternmuenzen(Game.level_index)
		if n >= 3:
			Game.add_life()
			Game.main.hud.toast("Alle drei Sternmünzen: +1 Leben!", Color("ffd23b"), 3.5)
		else:
			# sagt jedes Mal dazu, wofür sie gut ist
			Game.main.hud.toast("Sternmünze %d von 3  ·  %s = 1 Leben" % [n, "noch 2" if n == 1 else "noch eine"], Color("ffd23b"), 3.5)
	else:
		Game.add_coins(3)
	queue_free()


func _draw() -> void:
	var auf := absf(cos(_t * 1.7))
	var a := 0.42 if _hatte else 1.0
	var y := sin(_t * 2.2) * 5.0
	if not _hatte:
		draw_texture_rect(Effekte.bild("schein"), Rect2(-78, -78 + y, 156, 156), false, Color(1.0, 0.85, 0.35, 0.28 + 0.08 * sin(_t * 3.0)))
	draw_set_transform(Vector2(0, y), 0.0, Vector2(maxf(0.16, auf), 1.0))
	draw_texture_rect(MUENZE, Rect2(-46, -46, 92, 92), false, Color(1, 1, 1, a))
	draw_texture_rect(STERN, Rect2(-25, -25, 50, 50), false, Color(1.0, 1.0, 1.0, a))
	draw_set_transform_matrix(Transform2D.IDENTITY)
