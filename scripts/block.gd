extends StaticBody2D
## Block. "question" = ?-Block (enthält eine Münze oder einen Gegenstand),
## "brick" = Ziegel (zerbricht, wenn eine GROSSE Figur von unten dagegenspringt).

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const CoinScript := preload("res://scripts/coin.gd")
const ItemScript := preload("res://scripts/item.gd")
const Bilder := preload("res://shaders/welt/bilder.gd")
const GLANZ := preload("res://shaders/welt/block.gdshader")

var kind := "question"
var content := "coin"   # coin, gross, mini, blase, herz
var used := false
var bump_offset := 0.0:
	set(v):
		bump_offset = v
		queue_redraw()

var _cooldown := 0.0

static var _glanz_material: ShaderMaterial


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(48, 48)
	cs.shape = r
	add_child(cs)
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if kind == "question":
		# ein gemeinsames Material für alle ?-Blöcke, damit Godot sie zusammen zeichnen kann
		if _glanz_material == null:
			_glanz_material = ShaderMaterial.new()
			_glanz_material.shader = GLANZ
		material = _glanz_material


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)


func bump(player: Node) -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.25
	Game.main.hit_enemies_above(global_position)
	if kind == "brick" and player.has_method("is_big") and player.is_big():
		Sfx.play("break")
		var ziegel: Color = {"schnee": Color("8fb4dc"), "vulkan": Color("7a4a42")}.get(Game.main.theme_name, Color("c8642e"))
		Effekte.teilchen(get_parent(), global_position, Color.WHITE, {"bild": "bausch", "n": 12, "tempo": 420.0, "groesse": 19.0, "zeit": 0.9, "schwere": 1400.0, "dreh": 400.0, "ende": 0.8, "flaeche": 14.0,
				"farben": [ziegel, ziegel.darkened(0.2), ziegel.lightened(0.18)]})
		Effekte.staub(get_parent(), global_position + Vector2(0, 14), 1.0)
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(self, "bump_offset", -12.0, 0.07)
	tw.tween_property(self, "bump_offset", 0.0, 0.1)
	if kind == "brick" or used:
		Sfx.play("bump", 1.0, -6.0)
		return
	used = true
	material = null   # benutzter Block glänzt nicht mehr
	Effekte.schein(get_parent(), global_position + Vector2(0, -22), Color(1.0, 0.85, 0.4, 0.5), 80.0)
	Effekte.funkeln(get_parent(), global_position + Vector2(0, -26), Color(1.5, 1.25, 0.6), 7, 190.0)
	queue_redraw()
	if content == "coin":
		var c := CoinScript.new()
		get_parent().add_child(c)
		c.global_position = global_position + Vector2(0, -40)
		c.pop_up()
	else:
		var it := ItemScript.new()
		it.kind = content
		get_parent().add_child(it)
		var hop_dir := 1.0
		if player.has_method("is_alive"):
			hop_dir = float(player.facing)
		it.rise_from(global_position, hop_dir)


func _draw() -> void:
	# Bilder vom Erzeuger (art/welt/): lackierter ?-Block, benutzter Holzblock, weiche Ziegel je Welt
	var name := "block_leer" if used else "block_frage"
	if kind == "brick":
		match Game.main.theme_name:
			"schnee": name = "ziegel_schnee"
			"vulkan": name = "ziegel_vulkan"
			_: name = "ziegel"
	Bilder.zeichne(self, name, Vector2(0, bump_offset))
