extends Area2D
## Fahne. goal = false: Checkpoint (hier geht es nach einer Blase weiter).
## goal = true: Zielfahne – wer sie berührt, schafft das Level für alle!

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Bilder := preload("res://shaders/welt/bilder.gd")
const TUCH := preload("res://shaders/welt/fahne.gdshader")
const GRAU := Color("a0a4b8")
const GRUEN := Color("4dd96b")

var goal := false
var active := false
var _tuch: Node2D


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	# Unsichtbar sehr hoch, damit man nicht drüberspringen kann
	r.size = Vector2(44, 2000)
	cs.shape = r
	cs.position = Vector2(0, -1000)
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Das Tuch ist ein eigenes Kind mit Schattierer: es weht ohne neues Zeichnen
	var h := _hoehe()
	var groesse := Vector2(70, 46) if goal else Vector2(48, 32)
	_tuch = Tuch.new()
	_tuch.groesse = groesse
	_tuch.position = Vector2(0, -h + 6.0)
	var mat := ShaderMaterial.new()
	mat.shader = TUCH
	mat.set_shader_parameter("groesse", groesse)
	mat.set_shader_parameter("bunt", 1.0 if goal else 0.0)
	mat.set_shader_parameter("farbe", GRAU)
	_tuch.material = mat
	add_child(_tuch)


func _on_body_entered(body: Node) -> void:
	if not (body.has_method("is_alive") and body.is_alive()):
		return
	if goal:
		active = true
		Game.main.level_complete()
	elif not active:
		active = true
		_tuch.material.set_shader_parameter("farbe", GRUEN)
		Game.main.set_checkpoint(global_position)
		Sfx.play("checkpoint")
		Effekte.ring(get_parent(), global_position + Vector2(20, -90), Color(0.5, 1.0, 0.6, 0.8), 90.0, 0.45)
		Effekte.funkeln(get_parent(), global_position + Vector2(20, -90), Color(0.7, 1.5, 0.8), 12, 240.0, 30.0, 0.8)
		Effekte.teilchen(get_parent(), global_position + Vector2(20, -90), Color.WHITE, {"bild": "blatt", "n": 18, "tempo": 380.0, "groesse": 14.0, "zeit": 1.1, "schwere": 520.0, "dreh": 420.0, "bremse": 140.0, "farben": Effekte.STREUSEL})


func _hoehe() -> float:
	return 240.0 if goal else 110.0


func _draw() -> void:
	# Mast aus Bildern vom Erzeuger: Fuß, gestreckte Stange, goldene Kugel
	var h := _hoehe()
	draw_texture_rect(Bilder.tex("mast_stange"), Rect2(-4, -h, 8, h - 8.0), false)
	Bilder.zeichne(self, "mast_fuss", Vector2(0, 0))
	Bilder.zeichne(self, "mast_kugel", Vector2(0, -h - 4.0))


class Tuch extends Node2D:
	var groesse := Vector2(48, 32)

	func _draw() -> void:
		draw_rect(Rect2(-2, -10, groesse.x + 10, groesse.y + 20), Color.WHITE)
