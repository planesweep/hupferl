extends SceneTree
## Werkzeug zum Ansehen von Bildern: legt mehrere Bilder verkleinert auf einen Bogen
## oder schneidet einen Ausschnitt vergrößert heraus.
## godot --headless --path . --script res://shaders/hintergrund/werkzeug/bildbogen.gd -- \
##     --aus=bogen.png [--breite=1280] [--spalten=2] [--ausschnitt=x,y,b,h] bild1.png bild2.png ...


func _initialize() -> void:
	var aus := ""
	var breite := 1280
	var spalten := 2
	var ausschnitt := Rect2i()
	var vorschau := ""
	var zurueck := false
	var bilder: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aus="):
			aus = a.substr(6)
		elif a.begins_with("--breite="):
			breite = int(a.substr(9))
		elif a.begins_with("--spalten="):
			spalten = int(a.substr(10))
		elif a.begins_with("--vorschau="):
			vorschau = a.substr(11)
		elif a == "--linear":
			# Bilder aus dem Compatibility-Renderer: tools/shot.gd wandelt dort doppelt nach sRGB, hier zurück
			zurueck = true
		elif a.begins_with("--ausschnitt="):
			var z := a.substr(13).split(",")
			ausschnitt = Rect2i(int(z[0]), int(z[1]), int(z[2]), int(z[3]))
		else:
			bilder.append(a)
	if aus == "" or bilder.is_empty():
		printerr("Aufruf: --aus=datei.png bilder...")
		quit(2)
		return
	var teile: Array[Image] = []
	for pfad in bilder:
		var img := Image.load_from_file(pfad)
		if img == null:
			printerr("Bild fehlt: ", pfad)
			continue
		img.convert(Image.FORMAT_RGBA8)
		if ausschnitt.size.x > 0:
			img = img.get_region(ausschnitt)
		var h := int(round(float(img.get_height()) * breite / img.get_width()))
		img.resize(breite, h, Image.INTERPOLATE_LANCZOS if breite < img.get_width() else Image.INTERPOLATE_NEAREST)
		if zurueck:
			img.convert(Image.FORMAT_RGBA8)
			img.srgb_to_linear()
		if vorschau != "":
			img = _einfaerben(img, vorschau)
		teile.append(img)
	var zeilen := ceili(float(teile.size()) / spalten)
	var hoehe := 0
	var zeilen_h: Array[int] = []
	for z in zeilen:
		var m := 0
		for s in spalten:
			var i := z * spalten + s
			if i < teile.size():
				m = maxi(m, teile[i].get_height())
		zeilen_h.append(m)
		hoehe += m + 4
	var bogen := Image.create(breite * mini(spalten, teile.size()) + 4 * (mini(spalten, teile.size()) - 1), hoehe - 4, false, Image.FORMAT_RGBA8)
	bogen.fill(Color(0.1, 0.1, 0.1))
	var y := 0
	for z in zeilen:
		for s in spalten:
			var i := z * spalten + s
			if i < teile.size():
				bogen.blit_rect(teile[i], Rect2i(Vector2i.ZERO, teile[i].get_size()), Vector2i(s * (breite + 4), y))
		y += zeilen_h[z] + 4
	bogen.save_png(aus)
	print("Bogen: ", aus, " ", bogen.get_size())
	quit(0)


## Lichtkanal-Bilder (R direkt, G Umgebung, B Farbton/Rand, A Deckung) grob wie im Spiel einfärben
func _einfaerben(img: Image, art: String) -> Image:
	var himmel := Color("8fc4f0")
	var aus := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var sonne := Color(1.0, 0.93, 0.8)
	var schatten := Color(0.55, 0.5, 0.85)
	for y in img.get_height():
		var hg := himmel.lerp(Color("d8eeff"), float(y) / img.get_height())
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var f: Color
			if art == "wolke":
				var hell := Color(1, 0.98, 0.95).lerp(Color(1, 1, 1), 0.5)
				f = schatten.lerp(hell, c.r) * lerpf(0.75, 1.0, c.g)
				f = f.lerp(Color(1, 1, 0.95), c.b * 0.5)
			elif art == "burg":
				# vier Werkstoffe: Fenster gelb, Stein hell, Anbau grün, Dach rot
				var w := [Color("ffd04a"), Color("e8e0d4"), Color("5fbf55"), Color("e0605a")]
				var t := c.b * 3.0
				var i := mini(int(t), 2)
				var alb: Color = (w[i] as Color).lerp(w[i + 1], t - i)
				var r := c.r / 0.85
				f = Color(alb.r * (sonne.r * r * 1.05 + schatten.r * c.g * 0.55),
						alb.g * (sonne.g * r * 1.05 + schatten.g * c.g * 0.55),
						alb.b * (sonne.b * r * 1.05 + schatten.b * c.g * 0.55))
			else:
				var alb := Color("5fbf55").lerp(Color("8fd468"), c.b)
				var r := c.r / 0.85
				f = Color(alb.r * (sonne.r * r * 1.05 + schatten.r * c.g * 0.55),
						alb.g * (sonne.g * r * 1.05 + schatten.g * c.g * 0.55),
						alb.b * (sonne.b * r * 1.05 + schatten.b * c.g * 0.55))
			aus.set_pixel(x, y, hg.lerp(f, c.a))
	return aus
