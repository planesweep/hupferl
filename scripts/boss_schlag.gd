extends Node2D
## Angekündigter Einschlag eines Endgegners: Am Boden blinkt ein Ring, dann passiert es genau dort.
##   art = "eis"    ein Eiszapfen saust herunter (Frost-Grumpel)
##   art = "feuer"  eine Feuersäule schießt hoch (Vulkan-König, Schattendrache, Papa)

const Effekte := preload("res://scripts/effekte.gd")
const ZAPFEN := preload("res://art/figuren/zubehoer_zapfen.png")
const STROM := preload("res://shaders/welt/aufwind.gdshader")
const BREIT := 46.0
const HOCH := 250.0         # Feuersäule
const FALL := 460.0         # so hoch oben startet der Eiszapfen

var art := "feuer"
var warnen := 0.8
var halten := 0.5

var _t := 0.0
var _los := false
var _saeule: ColorRect


func _ready() -> void:
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Für die Test-Spieler: Wo wird es wann gefährlich?
func gefahr() -> Array:
	var bis := warnen + (halten if art == "feuer" else 0.28) - _t
	if bis <= 0.0:
		return []
	var hoch := HOCH if art == "feuer" else 90.0
	return [{"id": get_instance_id(), "art": "Schlag " + art, "r": Rect2(global_position + Vector2(-BREIT * 0.5, -hoch), Vector2(BREIT, hoch)), "v": Vector2.ZERO, "g": 0.0,
			"in": maxf(0.0, warnen - _t), "bis": bis}]


func _physics_process(delta: float) -> void:
	_t += delta
	if Game.main.boss_done:
		queue_free()
		return
	if not _los and _t >= warnen:
		_los = true
		if art == "feuer":
			_feuer_an()
	if art == "eis" and _t >= warnen + 0.05:
		_trifft(Rect2(global_position + Vector2(-17, -64), Vector2(34, 64)))
		if _t >= warnen + 0.12:
			Sfx.play("break", 1.4, -7.0)
			Effekte.teilchen(get_parent(), global_position + Vector2(0, -8), Color("c8f0ff"), {"bild": "blatt", "n": 10, "tempo": 280.0, "groesse": 16.0, "zeit": 0.6, "schwere": 900.0, "dreh": 500.0, "ende": 0.5})
			queue_free()
			return
	elif art == "feuer" and _los:
		var rest := warnen + halten - _t
		_saeule.material.set_shader_parameter("kraft", clampf(minf((_t - warnen) * 9.0, rest * 5.0), 0.0, 1.0))
		if rest > 0.08:
			_trifft(Rect2(global_position + Vector2(-BREIT * 0.5 + 6.0, -HOCH + 26.0), Vector2(BREIT - 12.0, HOCH - 26.0)))
		if rest <= 0.0:
			queue_free()
			return
	queue_redraw()


func _trifft(r: Rect2) -> void:
	for p in Game.main.players:
		var s: Vector2 = p.body_size()
		if p.is_normal() and r.intersects(Rect2(p.global_position + Vector2(-s.x * 0.5, -s.y), s)):
			p.hurt()


func _feuer_an() -> void:
	Sfx.play("fire", 0.8, -5.0)
	_saeule = ColorRect.new()
	_saeule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_saeule.size = Vector2(BREIT + 26.0, HOCH)
	_saeule.position = Vector2(-_saeule.size.x * 0.5, -HOCH)
	var mat := ShaderMaterial.new()
	mat.shader = STROM
	mat.set_shader_parameter("groesse", _saeule.size)
	mat.set_shader_parameter("farbe", Color(1.0, 0.42, 0.08))
	mat.set_shader_parameter("glut", 1.0)
	_saeule.material = mat
	add_child(_saeule)
	Effekte.teilchen(get_parent(), global_position + Vector2(0, -10), Color(2.0, 0.9, 0.25), {"bild": "schein", "n": 14, "tempo": 420.0, "groesse": 24.0, "zeit": 0.6, "schwere": 200.0,
			"richtung": Vector2.UP, "faecher": 16.0, "hell": true, "flaeche": 14.0})


func _draw() -> void:
	if art == "eis" and _t > warnen - 0.24:
		# saust von oben ins Bild
		var k := clampf((_t - warnen + 0.24) / 0.30, 0.0, 1.0)
		var y := -FALL * (1.0 - k * k) - 62.0
		draw_texture_rect_region(ZAPFEN, Rect2(-28, y - 8.0, 56, 75), Rect2(192, 0, 192, 256))
	if _los and art == "feuer":
		return
	var nah := clampf(_t / warnen, 0.0, 1.0)
	var puls := 0.5 + 0.5 * sin(_t * (14.0 + 16.0 * nah))
	var farbe := Color(1.0, 0.36, 0.10) if art == "feuer" else Color(0.35, 0.75, 1.0)
	draw_set_transform(Vector2(0, -3), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, 34.0, Color(farbe, 0.20 + 0.25 * puls * nah), true, -1.0, true)
	draw_arc(Vector2.ZERO, 34.0 + 5.0 * puls, 0.0, TAU, 28, Color(farbe * 1.5, 0.9), 6.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)
