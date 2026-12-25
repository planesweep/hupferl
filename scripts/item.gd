extends Area2D
## Gegenstände:
##   "gross" = Riesenbeere (Figur wird groß, hält einen Treffer aus, zerschlägt Ziegel)
##   "mini"  = Mini-Beere (Figur wird winzig und springt superhoch)
##   "blase" = Blasenstab (groß + Seifenblasen mit der Lauf-Taste: fangen Gegner ein)
##   "herz"  = Extraleben
##   "feder" = Flug-Feder (in der Luft bis zu 3x nochmal springen, Springen halten = gleiten)
##   "feuer" = Feuer-Chili (Feuerbälle spucken mit der Lauf-Taste)
##   "muschel" = Glitzermuschel (10 Sekunden unverwundbar)
##   "bohne" = Pupsbohne (15 Sekunden Raketen-Pupse: in der Luft bis zu 3x nochmal springen)

const Bilder := preload("res://shaders/welt/bilder.gd")
const GEGENSTAND := preload("res://shaders/welt/gegenstand.gdshader")
## Bild und Art der Bewegung im Schattierer je Gegenstand
const AUSSEHEN := {
	"gross": ["beere_gross", 0], "mini": ["beeren_mini", 0], "blase": ["blasenstab", 3],
	"herz": ["herz", 1], "feder": ["feder", 2], "feuer": ["chili", 4], "muschel": ["muschel", 5], "bohne": ["", 1],
}
const BOHNE := preload("res://art/figuren/zubehoer_bohne.png")   # kommt aus dem Figuren-Studio

var kind := "gross"
var _t := 0.0
var _taken := false
var _rising := 0.0   # > 0: steigt gerade aus einem Block
var _moving := false
var _vel := Vector2.ZERO


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 20.0
	cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 2
	_t = randf() * 3.0
	var mat := ShaderMaterial.new()
	mat.shader = GEGENSTAND
	mat.set_shader_parameter("art", AUSSEHEN.get(kind, AUSSEHEN.gross)[1])
	mat.set_shader_parameter("phase", _t)
	material = mat
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Aus einem ?-Block herauskommen, dann in Blickrichtung des Spielers herunterhüpfen
func rise_from(block_center: Vector2, hop_dir: float = 1.0) -> void:
	_vel = Vector2(hop_dir * 150.0, -380.0)
	global_position = block_center
	_rising = 0.5
	material.set_shader_parameter("steigt", 1.0)
	set_deferred("monitoring", false)
	z_index = 0
	var tw := create_tween()
	tw.tween_property(self, "global_position:y", block_center.y - 48.0, 0.5)
	tw.tween_callback(_risen)
	Sfx.play("item")


func _risen() -> void:
	_rising = 0.0
	material.set_shader_parameter("steigt", 0.0)
	z_index = 2
	_moving = true
	set_deferred("monitoring", true)


func _physics_process(delta: float) -> void:
	if not _moving:
		return
	var m: Node = Game.main
	_vel.y = minf(_vel.y + 1400.0 * delta, 700.0)
	var next := global_position + _vel * delta
	if m.is_floor_at(next + Vector2(signf(_vel.x) * 20.0, 0)):
		_vel.x = -_vel.x * 0.5
		next.x = global_position.x
	if _vel.y > 0.0 and m.is_floor_at(next + Vector2(0, 21)):
		var ty := floorf((next.y + 21.0) / 48.0) * 48.0
		next.y = ty - 22.0
		_moving = false
	global_position = next
	if global_position.y > m.level_size.y + 60.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _taken or _rising > 0.0:
		return
	if body.has_method("collect_item") and body.is_alive():
		_taken = true
		body.collect_item(kind)
		queue_free()


func _draw() -> void:
	# Bilder vom Erzeuger (art/welt/); Schweben, Lichthof und Funkeln macht gegenstand.gdshader
	if kind == "bohne":
		draw_texture_rect(BOHNE, Rect2(-29, -29, 58, 58), false)
		return
	Bilder.zeichne(self, AUSSEHEN.get(kind, AUSSEHEN.gross)[0], Vector2.ZERO)
