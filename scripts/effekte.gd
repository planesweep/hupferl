extends RefCounted
## Kleine Effekte: Ringe, Funkeln, Comic-Sterne, Staub passend zur Welt, Regenbogen-Schatten, Lichtsäule, Feuerwerk.
## Alles kurz, weich und ohne Flackern. Bei leichter Grafik (Fire TV) mit halb so vielen Teilchen.

const Fx := preload("res://scripts/fx.gd")

static var _tex := {}
static var _plus: CanvasItemMaterial


# ---------------------------------------------------------------- Bilder (einmal gerechnet)

static func bild(name_: String) -> Texture2D:
	if _tex.has(name_):
		return _tex[name_]
	const N := 64
	var b := Image.create_empty(N, N, true, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / N * 2.0 - Vector2.ONE
			var r := p.length()
			var f := 1.0
			var a := 0.0
			match name_:
				"funken":    # vierzackiger Glitzerstern
					a = pow(maxf(0.0, 1.0 - absf(p.x)), 3.0) * pow(maxf(0.0, 1.0 - absf(p.y) * 7.0), 1.5)
					a += pow(maxf(0.0, 1.0 - absf(p.y)), 3.0) * pow(maxf(0.0, 1.0 - absf(p.x) * 7.0), 1.5)
					a += pow(maxf(0.0, 1.0 - r * 2.6), 2.0)
				"ring":
					a = smoothstep(0.98, 0.90, r) * smoothstep(0.62, 0.90, r)
				"bausch":    # Plüsch-Wölkchen mit Licht von links oben
					var d := r + 0.07 * sin(atan2(p.y, p.x) * 6.0)
					a = smoothstep(0.96, 0.62, d)
					f = clampf(0.94 - 0.12 * (p.x * 0.5 + p.y * 0.86), 0.80, 1.0)
				"blase":
					a = smoothstep(0.98, 0.90, r) * (0.22 + 0.78 * smoothstep(0.55, 0.92, r))
					a = maxf(a, smoothstep(0.24, 0.10, (p - Vector2(-0.38, -0.40)).length()))
				"stern":     # runder Comic-Stern
					var w := atan2(p.x, -p.y)
					var z := absf(fposmod(w / TAU * 5.0 + 0.5, 1.0) - 0.5) * 2.0
					var rand := lerpf(0.92, 0.50, smoothstep(0.0, 1.0, z))
					a = smoothstep(rand + 0.03, rand - 0.03, r)
					f = 0.72 if r > rand - 0.16 else 1.0
				"blatt":     # Halm, Streusel, Splitter
					a = smoothstep(1.0, 0.86, Vector2(p.x * 2.9, p.y).length())
					f = 0.86 + 0.14 * p.x * 2.9
				_:           # "schein": weicher Lichtfleck
					a = pow(maxf(0.0, 1.0 - r), 2.0)
			b.set_pixel(x, y, Color(f, f, f, clampf(a, 0.0, 1.0)))
	b.generate_mipmaps()
	_tex[name_] = ImageTexture.create_from_image(b)
	return _tex[name_]


static func plus() -> CanvasItemMaterial:
	if _plus == null:
		_plus = CanvasItemMaterial.new()
		_plus.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _plus


# ---------------------------------------------------------------- Bausteine

## Ein Schwung Teilchen. o: bild, n, tempo, groesse (Pixel), zeit, schwere, richtung, faecher, farben (Verlauf je Teilchen),
## hell (addiert Licht), dreh, bremse, flaeche (Radius, in dem sie entstehen), hinten
static func teilchen(parent: Node, pos: Vector2, farbe: Color, o: Dictionary) -> CPUParticles2D:
	if parent == null or not parent.is_inside_tree():
		return null
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	var n: int = o.get("n", 8)
	p.amount = maxi(1, n / 2 if Game.leicht else n)
	p.lifetime = o.get("zeit", 0.6)
	p.explosiveness = o.get("schlag", 1.0)
	p.lifetime_randomness = 0.35
	p.direction = o.get("richtung", Vector2(0, -1))
	p.spread = o.get("faecher", 180.0)
	var tempo: float = o.get("tempo", 200.0)
	p.initial_velocity_min = tempo * 0.35
	p.initial_velocity_max = tempo
	p.gravity = Vector2(0, o.get("schwere", 0.0))
	p.damping_min = o.get("bremse", 0.0)
	p.damping_max = p.damping_min * 1.4
	p.texture = bild(o.get("bild", "bausch"))
	var gr: float = float(o.get("groesse", 14.0)) / 64.0
	p.scale_amount_min = gr * 0.55
	p.scale_amount_max = gr * 1.35
	var k := Curve.new()
	k.add_point(Vector2(0.0, 0.35))
	k.add_point(Vector2(0.18, 1.0))
	k.add_point(Vector2(1.0, float(o.get("ende", 0.2))))
	p.scale_amount_curve = k
	if o.get("dreh", 0.0) > 0.0:
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -o.dreh
		p.angular_velocity_max = o.dreh
	if o.has("flaeche"):
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = o.flaeche
	var g := Gradient.new()
	g.set_color(0, farbe)
	g.set_color(1, Color(farbe, 0.0))
	g.add_point(0.6, Color(farbe, farbe.a * 0.85))
	p.color_ramp = g
	if o.has("farben"):
		var f := Gradient.new()
		f.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var teile := PackedFloat32Array()
		for i in o.farben.size():
			teile.append(float(i) / o.farben.size())
		f.offsets = teile
		f.colors = PackedColorArray(o.farben)
		p.color_initial_ramp = f
	if o.get("hell", false):
		p.material = plus()
	p.z_index = 1 if o.get("hinten", false) else 20
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(p.lifetime + 0.4, false).timeout.connect(p.queue_free)
	return p


## Ring, der sich ausbreitet und verblasst. flach < 1 legt ihn auf den Boden.
static func ring(parent: Node, pos: Vector2, farbe: Color, radius: float = 60.0, zeit: float = 0.35, flach: float = 1.0) -> void:
	_blase_auf(parent, pos, farbe, "ring", radius * 0.25, radius, zeit, flach)


## Kurzer weicher Lichtfleck
static func schein(parent: Node, pos: Vector2, farbe: Color, radius: float = 70.0, zeit: float = 0.3) -> void:
	_blase_auf(parent, pos, farbe, "schein", radius * 0.6, radius, zeit, 1.0)


static func _blase_auf(parent: Node, pos: Vector2, farbe: Color, was: String, von: float, bis: float, zeit: float, flach: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var s := Sprite2D.new()
	s.texture = bild(was)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if was == "schein":
		s.material = plus()   # Ringe decken normal, sonst verschwinden sie vor hellem Himmel
	s.modulate = farbe
	s.z_index = 19
	s.scale = Vector2(von, von * flach) / 32.0
	parent.add_child(s)
	s.global_position = pos
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(bis, bis * flach) / 32.0, zeit).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 0.0, zeit).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)


## Glitzersterne, die kurz aufblinken und sinken
static func funkeln(parent: Node, pos: Vector2, farbe: Color, n: int = 8, tempo: float = 150.0, groesse: float = 26.0, zeit: float = 0.55) -> void:
	teilchen(parent, pos, farbe, {"bild": "funken", "n": n, "tempo": tempo, "groesse": groesse, "zeit": zeit, "schwere": 90.0,
			"bremse": tempo * 1.2, "flaeche": 8.0, "ende": 0.0})


## Comic-Sterne beim Draufspringen
static func sterne(parent: Node, pos: Vector2, n: int = 5, tempo: float = 330.0, groesse: float = 24.0) -> void:
	teilchen(parent, pos, Color.WHITE, {"bild": "stern", "n": n, "tempo": tempo, "groesse": groesse, "zeit": 0.6, "schwere": 700.0, "dreh": 300.0,
			"farben": [Color("ffd23b"), Color("fff2a8"), Color("ff9f43")]})


# ---------------------------------------------------------------- Staub passend zur Welt

const STREUSEL := [Color("ff5f8f"), Color("ffd23b"), Color("5fd0ff"), Color("8ee06a"), Color("ffffff")]

## kraft 0.3 = Schritt, 1 = Landung. richtung: -1 / 1 = nach hinten wegstieben, 0 = nach beiden Seiten
static func staub(parent: Node, pos: Vector2, kraft: float = 1.0, richtung: float = 0.0) -> void:
	var thema: String = Game.main.theme_name if Game.main else "wiese"
	var n := maxi(1, roundi(7.0 * kraft))
	var weg := Vector2(richtung, -0.45).normalized() if richtung != 0.0 else Vector2(0, -1)
	var o := {"n": n, "tempo": 60.0 + 100.0 * kraft, "groesse": 13.0 + 11.0 * kraft, "zeit": 0.35 + 0.22 * kraft, "schwere": -50.0,
			"bremse": 170.0, "richtung": weg, "faecher": 40.0 if richtung != 0.0 else 88.0, "flaeche": 5.0 + 9.0 * kraft, "ende": 0.75}
	var p := pos + Vector2(0, -3)
	match thema:
		"schnee":
			teilchen(parent, p, Color(1, 1, 1, 0.9), o)
			if kraft > 0.6:
				funkeln(parent, p, Color(0.8, 0.95, 1.0), 4, 130.0, 16.0)
		"wasser":
			teilchen(parent, p, Color(0.95, 0.88, 0.66, 0.55), o)
			teilchen(parent, p, Color(0.9, 1.0, 1.0, 0.8), {"bild": "blase", "n": maxi(1, n / 2), "tempo": 60.0, "groesse": 11.0, "zeit": 0.9, "schwere": -170.0, "ende": 1.0})
		"wolken":
			o.groesse *= 1.25
			teilchen(parent, p, Color(1, 0.97, 1.0, 0.9), o)
		"vulkan":
			teilchen(parent, p, Color(0.36, 0.28, 0.34, 0.65), o)
			teilchen(parent, p, Color(2.0, 0.85, 0.25), {"bild": "schein", "n": n, "tempo": 170.0 * kraft + 40.0, "groesse": 9.0, "zeit": 0.6, "schwere": 260.0, "hell": true, "richtung": weg, "faecher": 70.0})
		"drache":
			teilchen(parent, p, Color(0.62, 0.45, 0.88, 0.6), o)
			if kraft > 0.6:
				funkeln(parent, p, Color(0.4, 1.0, 0.95), 4, 140.0, 17.0)
		"finale":
			teilchen(parent, p, Color(1.0, 0.86, 0.94, 0.85), o)
			teilchen(parent, p, Color.WHITE, {"bild": "blatt", "n": n, "tempo": 150.0 * kraft + 40.0, "groesse": 11.0, "zeit": 0.6, "schwere": 620.0, "dreh": 400.0, "farben": STREUSEL, "richtung": weg, "faecher": 70.0})
		_:
			teilchen(parent, p, Color(1.0, 0.95, 0.82, 0.85), o)
			teilchen(parent, p, Color.WHITE, {"bild": "blatt", "n": maxi(1, n / 2), "tempo": 170.0 * kraft + 50.0, "groesse": 13.0, "zeit": 0.55, "schwere": 640.0, "dreh": 360.0,
					"farben": [Color("4fae45"), Color("8edb63"), Color("6cc655")], "richtung": weg, "faecher": 70.0})


## Harte Landung: Staub und ein flacher Ring am Boden
static func landung(parent: Node, pos: Vector2, fall: float) -> void:
	var kraft := clampf(fall / 800.0, 0.45, 1.3)
	staub(parent, pos, kraft)
	if fall > 620.0:
		ring(parent, pos + Vector2(0, -3), Color(1.0, 0.7, 0.45, 0.3) if Game.main and Game.main.theme_name == "vulkan" else Color(1, 1, 1, 0.36), 46.0 + 34.0 * kraft, 0.32, 0.26)


# ---------------------------------------------------------------- Größere Momente

## Bunter Schatten der Figur, der kurz stehen bleibt (Unverwundbar, Superlauf)
static func nachbild(parent: Node, vorlage: Sprite2D, farbe: Color, zeit: float = 0.32) -> void:
	var s := Sprite2D.new()
	s.texture = vorlage.texture
	s.hframes = vorlage.hframes
	s.vframes = vorlage.vframes
	s.frame = vorlage.frame
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.material = plus()
	s.modulate = farbe
	s.z_index = 1
	parent.add_child(s)
	s.global_transform = vorlage.global_transform
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, zeit)
	tw.tween_callback(s.queue_free)


## Gegenstand eingesammelt: Lichtsäule, Ring und aufsteigende Funken
static func verwandlung(parent: Node, pos: Vector2, farbe: Color) -> void:
	var s := Sprite2D.new()
	s.texture = bild("schein")
	s.material = plus()
	s.modulate = Color(farbe.r * 0.6, farbe.g * 0.6, farbe.b * 0.6, 0.55)   # sonst blendet es, wenn alle vier zugleich etwas bekommen
	s.z_index = 18
	s.scale = Vector2(0.4, 5.0)
	parent.add_child(s)
	s.global_position = pos + Vector2(0, -56)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(2.6, 6.0), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector2(0.2, 7.0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.42)
	tw.tween_callback(s.queue_free)
	ring(parent, pos + Vector2(0, -28), Color(farbe, 0.8), 92.0, 0.45)
	teilchen(parent, pos + Vector2(0, -8), farbe, {"bild": "funken", "n": 16, "tempo": 210.0, "groesse": 28.0, "zeit": 0.8, "schwere": -120.0, "hell": true,
			"flaeche": 24.0, "faecher": 32.0, "schlag": 0.55, "bremse": 90.0, "ende": 0.0})


## Endgegner getroffen
static func volltreffer(parent: Node, pos: Vector2) -> void:
	schein(parent, pos, Color(1.0, 0.85, 0.45, 0.55), 150.0, 0.3)
	ring(parent, pos, Color(1.0, 0.92, 0.6, 0.8), 150.0, 0.42)
	sterne(parent, pos, 9, 520.0, 34.0)


## Feuerwerk über dem Bild, wenn das Ziel erreicht ist
static func feuerwerk(parent: Node, kasten: Rect2, anzahl: int = 7, dauer: float = 4.0) -> void:
	const FARBEN := [Color(1.0, 0.25, 0.38), Color(1.0, 0.70, 0.08), Color(0.15, 0.80, 0.38), Color(0.18, 0.52, 1.0), Color(0.72, 0.28, 0.98)]
	for i in anzahl:
		# reihum links, rechts, Mitte, damit sie nicht aufeinander platzen
		var pos := kasten.position + Vector2(kasten.size.x * ([0.2, 0.78, 0.5, 0.34, 0.66][i % 5] + randf_range(-0.05, 0.05)), kasten.size.y * randf_range(0.14, 0.36))
		var farbe: Color = FARBEN[i % FARBEN.size()]
		# nur die Nummer merken: ist das Level inzwischen weg, passiert einfach nichts
		parent.get_tree().create_timer(0.3 + dauer * i / anzahl, false).timeout.connect(_rakete.bind(parent.get_instance_id(), pos, farbe))


static func _rakete(wohin: int, pos: Vector2, farbe: Color) -> void:
	var parent := instance_from_id(wohin) as Node
	if parent == null or not parent.is_inside_tree():
		return
	schein(parent, pos, Color(farbe, 0.5), 130.0, 0.35)
	for k in 2:
		teilchen(parent, pos, farbe if k == 0 else Color(1.5, 1.45, 1.2), {"bild": "funken" if k == 1 else "schein", "n": 34 if k == 0 else 14, "tempo": 400.0 if k == 0 else 270.0,
				"groesse": 24.0 if k == 0 else 34.0, "zeit": 1.35, "schwere": 150.0, "bremse": 230.0, "ende": 0.1})
	Sfx.play("pop", randf_range(0.6, 0.85), -8.0)
