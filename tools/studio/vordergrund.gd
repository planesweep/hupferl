extends SceneTree
## Unscharfe Bilder für den Vordergrund (art/vordergrund.png): nimmt die Pflanzen und Dinge aus art/welt und rechnet sie
## weich wie bei einer Kamera, dazu Grasbüschel, Schneehaufen, Steine und einen Lichtpunkt.
##   godot --headless --path . --script res://tools/studio/vordergrund.gd

const Liste := preload("res://scripts/foreground.gd")
const Z := 192          # Pixel je Bild
const RADIUS := 4.2     # Unschärfe (Sigma in Pixeln)


func _initialize() -> void:
	var n: int = Liste.BILDER.size()
	var bogen := Image.create_empty(Z * Liste.SPALTEN, Z * ceili(n / float(Liste.SPALTEN)), false, Image.FORMAT_RGBA8)
	for i in n:
		var name_: String = Liste.BILDER[i]
		var b: Image
		match name_:
			"gras": b = _gras()
			"stein": b = _haufen([[96, 92, 56], [54, 108, 36], [142, 112, 34]], Color("6b5560"), 0.35)
			"schnee": b = _haufen([[96, 92, 56], [44, 108, 34], [150, 106, 36]], Color("f4f8ff"), 0.12)
			"licht": b = _licht()
			_: b = _aus_datei(name_)
		if name_ != "licht":
			b = _weich(_nach_oben(b))
		bogen.blit_rect(b, Rect2i(0, 0, Z, Z), Vector2i(i % Liste.SPALTEN, i / Liste.SPALTEN) * Z)
	bogen.fix_alpha_edges()
	bogen.save_png("res://art/vordergrund.png")
	print("[studio] Vordergrund fertig, %d Bilder" % n)
	quit()


## Alle Dinge beginnen oben auf gleicher Höhe, der untere Teil liegt im Spiel außerhalb des Bildes
func _nach_oben(b: Image) -> Image:
	var r := b.get_used_rect()
	var aus := Image.create_empty(Z, Z, false, Image.FORMAT_RGBA8)
	aus.blit_rect(b, r, Vector2i(r.position.x, 18))
	return aus


## Bild unten mittig einpassen, mit Rand für die Unschärfe
func _aus_datei(name_: String) -> Image:
	var q := Image.load_from_file(ProjectSettings.globalize_path("res://art/welt/%s.png" % name_))
	q.convert(Image.FORMAT_RGBA8)
	var inhalt := q.get_used_rect()
	q = q.get_region(inhalt)
	var f := minf(160.0 / q.get_width(), 170.0 / q.get_height())
	q.resize(maxi(1, int(q.get_width() * f)), maxi(1, int(q.get_height() * f)), Image.INTERPOLATE_LANCZOS)
	var b := Image.create_empty(Z, Z, false, Image.FORMAT_RGBA8)
	b.blit_rect(q, Rect2i(Vector2i.ZERO, q.get_size()), Vector2i((Z - q.get_width()) / 2, Z - q.get_height()))
	return b


func _gras() -> Image:
	var b := Image.create_empty(Z, Z, false, Image.FORMAT_RGBA8)
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 7
	for h in 15:
		var x0 := 34.0 + h * 9.0
		var hoch := zufall.randf_range(80.0, 158.0) * (1.0 - absf(h - 7.0) * 0.05)
		var neig := (h - 7.0) * 3.2 + zufall.randf_range(-9.0, 9.0)
		var c := Color("4fb84a").lerp(Color("8fe070"), zufall.randf())
		for s in 90:
			var t := s / 89.0
			var p := Vector2(x0 + neig * t * t, Z - hoch * t)
			var r := lerpf(6.5, 1.6, t)
			_scheibe(b, p, r, c.darkened(0.30 * (1.0 - t)))
	return b


func _scheibe(b: Image, p: Vector2, r: float, c: Color) -> void:
	for y in range(maxi(0, int(p.y - r)), mini(Z, int(p.y + r) + 1)):
		for x in range(maxi(0, int(p.x - r)), mini(Z, int(p.x + r) + 1)):
			if Vector2(x, y).distance_to(p) <= r:
				b.set_pixel(x, y, c)


## runde Haufen aus Kugeln, Licht von links oben
func _haufen(kugeln: Array, farbe: Color, dunkel: float) -> Image:
	var b := Image.create_empty(Z, Z, false, Image.FORMAT_RGBA8)
	for y in Z:
		for x in Z:
			var vorn := -1.0
			for k in kugeln:
				var d := Vector2(x - k[0], minf(0.0, y - k[1])) / float(k[2])   # unter der Mitte gerade nach unten
				var l := d.length_squared()
				if l < 1.0:
					var z := sqrt(1.0 - l)
					if z * k[2] > vorn:
						vorn = z * k[2]
						var hell := clampf(Vector3(d.x, d.y, z).dot(Vector3(-0.45, -0.7, 0.55)) * 0.5 + 0.5, 0.0, 1.0)
						b.set_pixel(x, y, farbe.darkened(dunkel).lerp(farbe.lightened(dunkel * 0.6), hell))
	return b


## Lichtpunkt: weiche Scheibe ohne Rand
func _licht() -> Image:
	var b := Image.create_empty(Z, Z, false, Image.FORMAT_RGBA8)
	for y in Z:
		for x in Z:
			var d := Vector2(x - Z * 0.5, y - Z * 0.5).length() / 80.0
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.4)
			b.set_pixel(x, y, Color(1, 1, 1, a))
	return b


## Gaußsche Unschärfe mit vormultiplizierter Deckung. Unten läuft das Bild weiter, damit dort kein Rand entsteht.
func _weich(b: Image) -> Image:
	var n := int(RADIUS * 2.6)
	var kern := PackedFloat32Array()
	var summe := 0.0
	for i in range(-n, n + 1):
		kern.append(exp(-0.5 * (i / RADIUS) * (i / RADIUS)))
		summe += kern[-1]
	var q := PackedColorArray()
	q.resize(Z * Z)
	for y in Z:
		for x in Z:
			var c := b.get_pixel(x, y)
			q[y * Z + x] = Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
	for richtung in 2:
		var ziel := PackedColorArray()
		ziel.resize(Z * Z)
		for y in Z:
			for x in Z:
				var s := Color(0, 0, 0, 0)
				for i in range(-n, n + 1):
					var px := x + i if richtung == 0 else x
					var py := mini(y + i, Z - 1) if richtung == 1 else y
					if px >= 0 and px < Z and py >= 0:
						s += q[py * Z + px] * (kern[i + n] / summe)
				ziel[y * Z + x] = s
		q = ziel
	var aus := Image.create_empty(Z, Z, false, Image.FORMAT_RGBA8)
	for y in Z:
		for x in Z:
			var c := q[y * Z + x]
			if c.a > 0.002:
				aus.set_pixel(x, y, Color(c.r / c.a, c.g / c.a, c.b / c.a, c.a))
	return aus
