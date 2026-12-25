extends Area2D
## Sprungfeder: draufspringen und ganz hoch fliegen!

const Bilder := preload("res://shaders/welt/bilder.gd")

var _squish := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(40, 26)
	cs.shape = r
	cs.position = Vector2(0, -13)
	add_child(cs)
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _physics_process(delta: float) -> void:
	var vorher := _squish
	_squish = move_toward(_squish, 0.0, delta * 4.0)
	for b in get_overlapping_bodies():
		if b.has_method("spring_bounce") and b.is_normal() and b.velocity.y >= 0.0:
			b.spring_bounce()
			_squish = 1.0
	# nur neu zeichnen, solange die Feder federt
	if _squish != vorher:
		queue_redraw()


func _draw() -> void:
	# Bilder vom Erzeuger: Sockel, Spirale (wird gestaucht) und rote Kappe
	var top := -26.0 + _squish * 12.0
	var unten := -5.0
	var oben := top + 8.0
	draw_texture_rect(Bilder.tex("feder_spirale"), Rect2(-13, oben, 26, maxf(unten - oben, 1.0)), false)
	Bilder.zeichne(self, "feder_sockel", Vector2(0, 0))
	Bilder.zeichne(self, "feder_kappe", Vector2(0, top + 9.0))
