extends SceneTree
## Rechnet die Weltkarte (art/karte/karte.png) und ihre Daten (art/karte/karte_daten.png). Braucht die Grafikkarte, also ohne --headless:
##   godot --path . --script res://tools/studio/karte.gd [-- --klein]

const Weg := preload("res://scripts/karte_weg.gd")
const GRUND0 := Vector2(-40, -60)
const GRUND := Vector2(1360, 1340)
const SN := 0.62
const CS := 0.7846
const TEIL := 2.0        # Datenbild halb so fein wie die Grundfläche
const BODEN_H := 14.0    # Höhe des Wegs

var _breite := 2560


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("--klein"):
		_breite = 1280
	_los.call_deferred()


## Bildpunkt auf Weghöhe -> Grundfläche (x, z)
func _auf_grund(p: Vector2, hoehe: float = BODEN_H) -> Vector2:
	return Vector2(p.x, (p.y + hoehe * CS) / SN)


func _daten() -> Image:
	var b := int(GRUND.x / TEIL)
	var h := int(GRUND.y / TEIL)
	var weg := PackedFloat32Array()
	weg.resize(b * h)
	weg.fill(400.0)
	var fort := PackedFloat32Array()
	fort.resize(b * h)
	var n := Weg.PUNKTE.size()
	var schritte := (n - 1) * 34
	const R := 125
	for i in schritte + 1:
		var s := float(i) / schritte * (n - 1)
		var m := (_auf_grund(Weg.punkt(s)) - GRUND0) / TEIL
		for y in range(maxi(0, int(m.y) - R), mini(h, int(m.y) + R + 1)):
			var dy := y + 0.5 - m.y
			for x in range(maxi(0, int(m.x) - R), mini(b, int(m.x) + R + 1)):
				var dx := x + 0.5 - m.x
				var d := sqrt(dx * dx + dy * dy) * TEIL
				var k := y * b + x
				if d < weg[k]:
					weg[k] = d
					fort[k] = s
	var bild := Image.create_empty(b, h, false, Image.FORMAT_RGF)
	for y in h:
		for x in b:
			bild.set_pixel(x, y, Color(weg[y * b + x], fort[y * b + x], 0.0))
	return bild


func _rechne(mat: ShaderMaterial, groesse: Vector2i, hdr: bool) -> Image:
	var v := SubViewport.new()
	v.size = groesse
	v.use_hdr_2d = hdr
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = groesse
	r.material = mat
	v.add_child(r)
	root.add_child(v)
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var bild := v.get_texture().get_image()
	v.queue_free()
	return bild


func _los() -> void:
	var t0 := Time.get_ticks_msec()
	var d := _daten()
	print("[karte] Weg-Daten nach %d ms" % (Time.get_ticks_msec() - t0))
	var dtex := ImageTexture.create_from_image(d)

	var hm := ShaderMaterial.new()
	hm.shader = load("res://tools/studio/karte_hoehe.gdshader")
	hm.set_shader_parameter("daten", dtex)
	# Berge (Bildpunkt des Fußes, Radius, Höhe); negativ = Vulkan
	var berge := [
		[Vector2(708, 482), 50.0, 54.0], [Vector2(846, 480), 56.0, 62.0], [Vector2(972, 494), 44.0, 44.0], [Vector2(1128, 560), 48.0, 46.0], [Vector2(588, 504), 40.0, 34.0],
		[Vector2(164, 158), 92.0, -118.0], [Vector2(408, 152), 84.0, -98.0], [Vector2(40, 196), 40.0, 34.0],
		[Vector2(640, 158), 52.0, 62.0], [Vector2(752, 150), 60.0, 84.0], [Vector2(858, 158), 48.0, 54.0], [Vector2(964, 156), 56.0, 70.0],
	]
	var liste := []
	for g in berge:
		var p := _auf_grund(g[0], 8.0)
		liste.append(Vector4(p.x, p.y, g[1], g[2]))
	hm.set_shader_parameter("gipfel_n", liste.size())
	while liste.size() < 24:
		liste.append(Vector4.ZERO)
	hm.set_shader_parameter("gipfel", liste)
	var hoehe := await _rechne(hm, Vector2i(GRUND), true)
	hoehe.convert(Image.FORMAT_RGBAF)
	var htex := ImageTexture.create_from_image(hoehe)
	print("[karte] Höhen: %.1f am ersten Punkt" % (hoehe.get_pixelv(Vector2i(_auf_grund(Weg.PUNKTE[0]) - GRUND0)).r - 20.0))

	var km := ShaderMaterial.new()
	km.shader = load("res://tools/studio/karte.gdshader")
	km.set_shader_parameter("daten", dtex)
	km.set_shader_parameter("hoehe", htex)
	var tp := _auf_grund(Vector2(1222, 176))
	km.set_shader_parameter("torte", Vector4(tp.x, tp.y, 38.0, 0.0))
	var mp := _auf_grund(Vector2(300, 470))
	km.set_shader_parameter("muehle", Vector4(mp.x, mp.y, 0.0, 0.0))

	# in Kacheln und doppelter Auflösung rechnen, dann verkleinern (glatte Kanten)
	var fein := _breite * 2
	var ganz := Image.create_empty(fein, fein * 9 / 16, false, Image.FORMAT_RGBA8)
	const K := 640
	var skala := fein / 1280.0
	for y in range(0, ganz.get_height(), K):
		for x in range(0, fein, K):
			var g := Vector2i(mini(K, fein - x), mini(K, ganz.get_height() - y))
			km.set_shader_parameter("kachel", Vector4(x / skala, y / skala, g.x / skala, g.y / skala))
			var stueck := await _rechne(km, g, false)
			stueck.convert(Image.FORMAT_RGBA8)
			ganz.blit_rect(stueck, Rect2i(Vector2i.ZERO, g), Vector2i(x, y))
	ganz.fix_alpha_edges()
	ganz.resize(_breite, _breite * 9 / 16, Image.INTERPOLATE_LANCZOS)
	ganz.save_png("res://art/karte/karte.png")

	# Daten fürs Spiel in Bildpunkten: R = Fortschritt auf dem Weg, G = Nähe zur Küste (für Schaum), B = Welt-Lagune
	var klein := Image.create_empty(640, 360, false, Image.FORMAT_RGB8)
	for y in 360:
		for x in 640:
			var g := Vector2(x + 0.5, y + 0.5) * 2.0
			var xz := Vector2(g.x, g.y / SN) - GRUND0
			var hp := Vector2i(clampi(int(xz.x), 0, int(GRUND.x) - 1), clampi(int(xz.y), 0, int(GRUND.y) - 1))
			var f := d.get_pixelv(Vector2i(Vector2(hp) / TEIL).min(d.get_size() - Vector2i.ONE))
			var ku := hoehe.get_pixelv(hp).b - 64.0
			klein.set_pixel(x, y, Color(f.g / 25.0 if f.r < 390.0 else 1.0, clampf(0.5 + ku / 160.0, 0.0, 1.0), clampf(f.r / 160.0, 0.0, 1.0)))
	klein.save_png("res://art/karte/karte_daten.png")
	print("[karte] fertig nach %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit()
