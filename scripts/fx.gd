extends RefCounted
## Kleine Helfer für Effekte (Partikel) und zum Zeichnen von Formen.


static var _weich: GradientTexture2D


## Kleine Zahl, die aufsteigt und verblasst (Punkte)
static func zahl(parent: Node, pos: Vector2, text_: String, farbe: Color, gr: int = 22) -> void:
	var l := Label.new()
	l.text = text_
	l.add_theme_font_override("font", Game.font)
	l.add_theme_font_size_override("font_size", gr)
	l.add_theme_color_override("font_color", farbe)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.2, 0.9))
	l.add_theme_constant_override("outline_size", 7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(160, 30)
	l.position = pos - Vector2(80, 30)
	l.pivot_offset = Vector2(80, 15)
	l.scale = Vector2(0.4, 0.4)
	l.z_index = 20
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", l.position.y - 46.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.55)
	tw.tween_callback(l.queue_free)


## Weiche runde Scheibe für Teilchen (sonst wären es harte Quadrate)
static func weich() -> Texture2D:
	if _weich == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.55, Color(1, 1, 1, 0.95))
		g.add_point(0.80, Color(1, 1, 1, 0.35))
		_weich = GradientTexture2D.new()
		_weich.gradient = g
		_weich.fill = GradientTexture2D.FILL_RADIAL
		_weich.fill_from = Vector2(0.5, 0.5)
		_weich.fill_to = Vector2(1.0, 0.5)
		_weich.width = 32
		_weich.height = 32
	return _weich


## Kreisförmige Partikel-Explosion (Staub, Glitzer, Trümmer ...)
static func burst(parent: Node, pos: Vector2, color: Color, amount: int = 12,
		speed: float = 260.0, size: float = 6.0, gravity: float = 900.0,
		lifetime: float = 0.6) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.texture = weich()
	p.scale_amount_min = size * 0.6 / 20.0
	p.scale_amount_max = size * 1.5 / 20.0
	var kurve := Curve.new()
	kurve.add_point(Vector2(0.0, 0.7))
	kurve.add_point(Vector2(0.2, 1.0))
	kurve.add_point(Vector2(1.0, 0.25))
	p.scale_amount_curve = kurve
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color, 0.0))
	p.color_ramp = g
	p.z_index = 20
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(lifetime + 0.5, false).timeout.connect(p.queue_free)


## Staubwölkchen beim Landen
static func dust(parent: Node, pos: Vector2) -> void:
	burst(parent, pos + Vector2(-8, -2), Color(1, 1, 1, 0.75), 6, 110.0, 13.0, -60.0, 0.45)
	burst(parent, pos + Vector2(8, -2), Color(1, 1, 1, 0.55), 6, 150.0, 9.0, -90.0, 0.40)


## Bunter Konfetti-Regen über die ganze Bildschirmbreite
static func confetti(parent: Node, pos: Vector2, width: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 120
	p.lifetime = 3.5
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width * 0.5, 10)
	p.direction = Vector2(0, 1)
	p.spread = 40.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 7.0
	p.scale_amount_max = 12.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PackedColorArray([Color("ff4d4d"), Color("ffb02e"), Color("ffe14d"),
			Color("4dd96b"), Color("4da6ff"), Color("b56bff")])
	p.color_initial_ramp = g
	p.z_index = 30
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(5.0, false).timeout.connect(p.queue_free)


## Punkte einer Ellipse
static func ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * i / segments
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Gefüllte Ellipse mit optionalem Rand
static func ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, color: Color,
		outline: Color = Color(0, 0, 0, 0), width: float = 0.0) -> void:
	var pts := ellipse_points(center, rx, ry)
	ci.draw_colored_polygon(pts, color)
	if width > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, outline, width, true)


## Stern mit n Zacken
static func star_points(center: Vector2, outer: float, inner: float, rot: float = 0.0, points: int = 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var r := outer if i % 2 == 0 else inner
		var a := rot - PI / 2 + PI * i / points
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


static func star(ci: CanvasItem, center: Vector2, outer: float, inner: float, color: Color,
		rot: float = 0.0, outline: Color = Color(0, 0, 0, 0), width: float = 0.0) -> void:
	var pts := star_points(center, outer, inner, rot)
	ci.draw_colored_polygon(pts, color)
	if width > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, outline, width, true)


## Text mit dunklem Rand (gut lesbar auf jedem Hintergrund)
static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
		outline: int = 8) -> void:
	if outline > 0:
		ci.draw_string_outline(font, pos, s, align, width, size, outline, Color(0.1, 0.08, 0.2, 0.85 * color.a * color.a))
	ci.draw_string(font, pos, s, align, width, size, color)


## Herz (für Leben)
static func heart(ci: CanvasItem, c: Vector2, size: float, color: Color, outline: Color = Color.WHITE, width: float = 3.0) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y) * (size / 16.0))
	ci.draw_colored_polygon(pts, color)
	if width > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, outline, width, true)
	ci.draw_circle(c + Vector2(-size * 0.45, -size * 0.35), size * 0.18, Color(1, 1, 1, 0.5))


## Krone (Endgegner)
static func crown(ci: CanvasItem, c: Vector2, size: float, color: Color) -> void:
	var s := size
	var pts := PackedVector2Array([
		c + Vector2(-s, s * 0.5), c + Vector2(-s, -s * 0.4), c + Vector2(-s * 0.5, s * 0.05),
		c + Vector2(0, -s * 0.7), c + Vector2(s * 0.5, s * 0.05), c + Vector2(s, -s * 0.4),
		c + Vector2(s, s * 0.5)])
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, color.darkened(0.45), 2.5, true)
	ci.draw_circle(c + Vector2(0, s * 0.15), s * 0.16, Color("e8413c"))
	ci.draw_circle(c + Vector2(-s * 0.55, s * 0.22), s * 0.11, Color("3c8ce8"))
	ci.draw_circle(c + Vector2(s * 0.55, s * 0.22), s * 0.11, Color("3cc45a"))
