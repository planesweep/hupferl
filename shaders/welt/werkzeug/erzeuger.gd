extends SceneTree
## Werkzeug (Bereich welt): rechnet die Einzelstücke der Spielwelt (Pflanzen, Blöcke, Gegenstände)
## einmal per Raymarching (formen.gdshader) in einem SubViewport und legt sie als PNG unter art/welt/ ab.
## Das Spiel zeichnet danach nur noch diese Bilder.
##
## Aufruf (mit Fenster, nicht headless):
##   godot --path . --position 12000,0 --script res://shaders/welt/werkzeug/erzeuger.gd -- [Name ...] [--bogen=pfad.png]
## Ohne Namen werden alle Stücke gerechnet. --bogen legt zusätzlich einen Übersichtsbogen an.

const ZIEL := "res://art/welt/"
const DICHTE := 4.0        # Bildpunkte je Spielpixel (STIL.md: 3 bis 4)

## Stücke: Name -> Einstellungen. bereich = x0, y0 (unten), Breite, Höhe in Spielpixeln (y nach oben).
## Pflanzen stehen mit dem Fuß bei y = 0, Blöcke und Gegenstände sind um (0, 0) zentriert.
var stuecke := {
	"busch_wiese_rot": {"form": 1, "variante": 0, "f1": Color("2f9a3c"), "f2": Color("7fdc6a"), "f3": Color("ff3d5e"), "bereich": Rect2(-38, -5, 76, 54), "schatten": 30.0},
	"busch_wiese_gelb": {"form": 1, "variante": 0, "f1": Color("2f9a3c"), "f2": Color("7fdc6a"), "f3": Color("ffc21a"), "bereich": Rect2(-38, -5, 76, 54), "schatten": 30.0},
	"busch_wiese_lila": {"form": 1, "variante": 0, "f1": Color("2f9a3c"), "f2": Color("7fdc6a"), "f3": Color("9a6bff"), "bereich": Rect2(-38, -5, 76, 54), "schatten": 30.0},
	"busch_schnee": {"form": 1, "variante": 1, "f1": Color("2a7a66"), "f2": Color("5cb48c"), "f3": Color("ff4d6d"), "bereich": Rect2(-38, -5, 76, 56), "schatten": 30.0},
	"busch_wolken": {"form": 1, "variante": 2, "f1": Color("d9a6ff"), "f2": Color("fbeaff"), "bereich": Rect2(-40, -5, 80, 54), "schatten": 30.0},
	"dornbusch": {"form": 2, "f1": Color("4a2d55"), "f2": Color("7d4a86"), "f3": Color("e8304a"), "bereich": Rect2(-42, -5, 84, 58), "schatten": 30.0},
	"pilz": {"form": 4, "f1": Color("e8333d"), "f2": Color("f3eadb"), "bereich": Rect2(-18, -4, 36, 34), "schatten": 12.0},
	"leuchtpilz_tuerkis": {"form": 4, "variante": 1, "f1": Color("6affd2"), "f2": Color("e8e0f0"), "bereich": Rect2(-22, -4, 44, 40), "schatten": 10.0, "schein": Vector4(0, 15, 21, 0.5)},
	"leuchtpilz_rosa": {"form": 4, "variante": 1, "f1": Color("ffa6ff"), "f2": Color("e8e0f0"), "bereich": Rect2(-22, -4, 44, 40), "schatten": 10.0, "schein": Vector4(0, 15, 21, 0.5)},
	"dornspross": {"form": 5, "f1": Color("5a3866"), "f2": Color("8a5a94"), "bereich": Rect2(-22, -4, 38, 42), "schatten": 8.0},
	"koralle_rosa": {"form": 6, "f1": Color("ff6f8a"), "f2": Color("ffb8c6"), "bereich": Rect2(-24, -4, 46, 44), "schatten": 14.0},
	"koralle_orange": {"form": 6, "f1": Color("ff9a4a"), "f2": Color("ffd29e"), "bereich": Rect2(-24, -4, 46, 44), "schatten": 14.0},
	"koralle_lila": {"form": 6, "f1": Color("b46aff"), "f2": Color("e2c0ff"), "bereich": Rect2(-24, -4, 46, 44), "schatten": 14.0},
	"seetang": {"form": 7, "f1": Color("22804a"), "f2": Color("72d48c"), "bereich": Rect2(-18, -4, 36, 56), "schatten": 10.0},
	"kristalle_tuerkis": {"form": 8, "f1": Color("6af0ff"), "bereich": Rect2(-32, -4, 62, 52), "schatten": 24.0, "schein": Vector4(0, 16, 30, 0.45)},
	"kristalle_pink": {"form": 8, "f1": Color("ff6ad8"), "bereich": Rect2(-32, -4, 62, 52), "schatten": 24.0, "schein": Vector4(0, 16, 30, 0.45)},
	"kristalle_lila": {"form": 8, "f1": Color("b48cff"), "bereich": Rect2(-32, -4, 62, 52), "schatten": 24.0, "schein": Vector4(0, 16, 30, 0.45)},
	"lolli_rosa": {"form": 10, "f1": Color("ff5f9a"), "bereich": Rect2(-17, -4, 34, 58), "schatten": 8.0},
	"lolli_tuerkis": {"form": 10, "f1": Color("3fd8f0"), "bereich": Rect2(-17, -4, 34, 58), "schatten": 8.0},
	"lolli_gelb": {"form": 10, "f1": Color("ffc61a"), "bereich": Rect2(-17, -4, 34, 58), "schatten": 8.0},
	"lolli_lila": {"form": 10, "f1": Color("9b7bff"), "bereich": Rect2(-17, -4, 34, 58), "schatten": 8.0},
	"bonbon_rosa": {"form": 11, "f1": Color("ff5f9a"), "bereich": Rect2(-24, -4, 48, 24), "schatten": 16.0},
	"bonbon_gruen": {"form": 11, "f1": Color("4fd468"), "bereich": Rect2(-24, -4, 48, 24), "schatten": 16.0},
	"bonbon_orange": {"form": 11, "f1": Color("ffa52a"), "bereich": Rect2(-24, -4, 48, 24), "schatten": 16.0},
	"blume_rosa": {"form": 3, "f1": Color("ff6b8a"), "f2": Color("ffd23b"), "bereich": Rect2(-14, -4, 28, 40), "schatten": 8.0},
	"blume_gelb": {"form": 3, "f1": Color("ffd23b"), "f2": Color("ff8a3c"), "bereich": Rect2(-14, -4, 28, 40), "schatten": 8.0},
	"blume_lila": {"form": 3, "f1": Color("9b7bff"), "f2": Color("ffd23b"), "bereich": Rect2(-14, -4, 28, 40), "schatten": 8.0},
	"blume_orange": {"form": 3, "f1": Color("ff9a3c"), "f2": Color("ffe14d"), "bereich": Rect2(-14, -4, 28, 40), "schatten": 8.0},
	"blume_weiss": {"form": 3, "f1": Color("fffaf0"), "f2": Color("ffd23b"), "bereich": Rect2(-14, -4, 28, 40), "schatten": 8.0},
	"muenze": {"form": 30, "bereich": Rect2(-19, -19, 38, 38), "bilder": 24, "spalten": 6},
	"beere_gross": {"form": 31, "bereich": Rect2(-28, -28, 56, 56)},
	"beeren_mini": {"form": 32, "bereich": Rect2(-28, -28, 56, 56)},
	"blasenstab": {"form": 33, "bereich": Rect2(-28, -28, 56, 56)},
	"herz": {"form": 34, "bereich": Rect2(-28, -28, 56, 56)},
	"feder": {"form": 35, "bereich": Rect2(-28, -28, 56, 56)},
	"chili": {"form": 36, "bereich": Rect2(-28, -28, 56, 56)},
	"muschel": {"form": 37, "bereich": Rect2(-28, -28, 56, 56)},
	"zauberstern": {"form": 38, "bereich": Rect2(-34, -34, 68, 68), "toenung": true},
	"feder_sockel": {"form": 40, "bereich": Rect2(-22, -2, 44, 12)},
	"feder_spirale": {"form": 41, "bereich": Rect2(-13, -1, 26, 17)},
	"feder_kappe": {"form": 42, "bereich": Rect2(-25, -2, 50, 13)},
	"mast_fuss": {"form": 43, "variante": 0, "bereich": Rect2(-16, -2, 32, 18)},
	"mast_stange": {"form": 43, "variante": 1, "bereich": Rect2(-4, 0, 8, 16)},
	"mast_kugel": {"form": 43, "variante": 2, "bereich": Rect2(-9, -9, 18, 18)},
	"pfeil": {"form": 45, "f1": Color("ffffff"), "bereich": Rect2(-7, -8, 14, 16)},
	"lift_wiese": {"form": 44, "variante": 0, "f1": Color("c98b4a"), "f2": Color("8a5526"), "bereich": Rect2(-76, -30, 152, 34)},
	"lift_schnee": {"form": 44, "variante": 1, "f1": Color("b98a5a"), "f2": Color("7d5530"), "bereich": Rect2(-76, -30, 152, 38)},
	"lift_wolken": {"form": 44, "variante": 2, "f1": Color("d6c8ff"), "f2": Color("ffffff"), "bereich": Rect2(-82, -30, 164, 36)},
	"lift_vulkan": {"form": 44, "variante": 3, "f1": Color("6a5862"), "f2": Color("2f262b"), "bereich": Rect2(-76, -30, 152, 34)},
	"lift_wasser": {"form": 44, "variante": 4, "f1": Color("e9826e"), "f2": Color("a8504a"), "bereich": Rect2(-76, -30, 152, 34)},
	"lift_drache": {"form": 44, "variante": 5, "f1": Color("7a6a8a"), "f2": Color("3a2e48"), "f3": Color("6af0ff"), "bereich": Rect2(-76, -30, 152, 34)},
	"lift_finale": {"form": 44, "variante": 6, "f1": Color("8a4a2a"), "bereich": Rect2(-76, -30, 152, 34)},
	"block_frage": {"form": 20, "variante": 0, "f1": Color("ffbf2a"), "f2": Color("fff6dc"), "bereich": Rect2(-25, -25, 50, 50)},
	"block_leer": {"form": 20, "variante": 1, "f1": Color("a77f52"), "f2": Color("fff6dc"), "bereich": Rect2(-25, -25, 50, 50)},
	"ziegel": {"form": 21, "variante": 0, "f1": Color("cf6a33"), "f2": Color("8c4a2c"), "bereich": Rect2(-25, -25, 50, 50)},
	"ziegel_schnee": {"form": 21, "variante": 1, "f1": Color("8fb2d6"), "f2": Color("5f7fa8"), "bereich": Rect2(-25, -25, 50, 50)},
	"ziegel_vulkan": {"form": 21, "variante": 0, "f1": Color("82503e"), "f2": Color("3e2a2c"), "bereich": Rect2(-25, -25, 50, 50)},
}


func _initialize() -> void:
	_los.call_deferred()


func _los() -> void:
	var namen: Array[String] = []
	var bogen := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bogen="):
			bogen = a.substr(8)
		else:
			namen.append(a)
	if namen.is_empty():
		for n in stuecke:
			namen.append(n)
	var shader: Shader = load("res://shaders/welt/werkzeug/formen.gdshader")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ZIEL))
	var bilder: Array[Image] = []
	for n in namen:
		if not stuecke.has(n):
			push_error("Unbekanntes Stück: %s" % n)
			continue
		var img := await _rechne(shader, stuecke[n])
		var pfad := ZIEL + n + ".png"
		img.save_png(pfad)
		_import_datei(pfad)
		bilder.append(img)
		print("[erzeuger] %s %s" % [pfad, img.get_size()])
	_tabelle_schreiben()
	if bogen != "":
		_bogen(bilder, bogen)
	quit()


## Maße aller Stücke als GDScript-Tabelle, damit das Spiel weiß, wo der Fuß bzw. die Mitte liegt
func _tabelle_schreiben() -> void:
	var t := "extends RefCounted\n## Von shaders/welt/werkzeug/erzeuger.gd geschrieben, nicht von Hand ändern.\n"
	t += "## Bereich je Bild in Spielpixeln: x0, y0 (unten), Breite, Höhe, y zeigt nach oben.\n\n"
	t += "const BEREICH := {\n"
	var namen := stuecke.keys()
	namen.sort()
	for n in namen:
		var b: Rect2 = stuecke[n].bereich
		t += "\t\"%s\": Rect2(%s, %s, %s, %s),\n" % [n, b.position.x, b.position.y, b.size.x, b.size.y]
	t += "}\n\nconst BILDER := {\n"
	for n in namen:
		if stuecke[n].get("bilder", 1) > 1:
			t += "\t\"%s\": Vector2i(%d, %d),\n" % [n, stuecke[n].bilder, stuecke[n].get("spalten", stuecke[n].bilder)]
	t += "}\n"
	var f := FileAccess.open(ZIEL + "stuecke.gd", FileAccess.WRITE)
	f.store_string(t)
	f.close()


func _rechne(shader: Shader, e: Dictionary) -> Image:
	var bilder: int = e.get("bilder", 1)
	if bilder == 1:
		return await _rechne_bild(shader, e, 0.0)
	# Bildfolge: Einzelbilder in einem Raster nebeneinander
	var spalten: int = e.get("spalten", bilder)
	var zeilen := ceili(bilder / float(spalten))
	var erstes := await _rechne_bild(shader, e, 0.0)
	var w := erstes.get_width()
	var h := erstes.get_height()
	var bogen := Image.create(w * spalten, h * zeilen, false, Image.FORMAT_RGBA8)
	bogen.blit_rect(erstes, Rect2i(0, 0, w, h), Vector2i.ZERO)
	for i in range(1, bilder):
		var img := await _rechne_bild(shader, e, float(i) / bilder)
		bogen.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((i % spalten) * w, (i / spalten) * h))
	return bogen


func _rechne_bild(shader: Shader, e: Dictionary, zeit: float) -> Image:
	var bereich: Rect2 = e.bereich
	var groesse := Vector2i(roundi(bereich.size.x * DICHTE), roundi(bereich.size.y * DICHTE))
	var sv := SubViewport.new()
	sv.size = groesse
	sv.transparent_bg = true
	sv.use_hdr_2d = false
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cr := ColorRect.new()
	cr.size = Vector2(groesse)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("form", e.form)
	mat.set_shader_parameter("variante", e.get("variante", 0))
	mat.set_shader_parameter("farbe1", e.get("f1", Color.WHITE))
	mat.set_shader_parameter("farbe2", e.get("f2", Color.WHITE))
	mat.set_shader_parameter("farbe3", e.get("f3", Color.WHITE))
	mat.set_shader_parameter("bereich", Vector4(bereich.position.x, bereich.position.y, bereich.size.x, bereich.size.y))
	mat.set_shader_parameter("boden_schatten", e.get("schatten", 0.0))
	mat.set_shader_parameter("schein", e.get("schein", Vector4.ZERO))
	mat.set_shader_parameter("toenung", 1.0 if e.get("toenung", false) else 0.0)
	mat.set_shader_parameter("zeit", zeit)
	cr.material = mat
	sv.add_child(cr)
	root.add_child(sv)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Import-Einstellungen: verlustfrei, mit Mipmaps (wird von Godot beim nächsten Import ergänzt)
func _import_datei(pfad: String) -> void:
	var imp := pfad + ".import"
	if FileAccess.file_exists(imp):
		return
	var f := FileAccess.open(imp, FileAccess.WRITE)
	f.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=true\n")
	f.close()


## Übersicht aller gerechneten Stücke auf einem Wiesen-Hintergrund
func _bogen(bilder: Array[Image], pfad: String) -> void:
	var zelle := 320
	var spalten := 5
	var zeilen := ceili(bilder.size() / float(spalten))
	var b := Image.create(zelle * spalten, zelle * zeilen, false, Image.FORMAT_RGBA8)
	for y in b.get_height():
		var t := float(y % zelle) / zelle
		var c := Color("8fd0ff").lerp(Color("d8f1ff"), t)
		for x in b.get_width():
			b.set_pixel(x, y, c)
	for i in bilder.size():
		var img := bilder[i]
		var ox := (i % spalten) * zelle + (zelle - img.get_width()) / 2
		var oy := (i / spalten) * zelle + (zelle - img.get_height()) / 2
		b.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(ox, oy))
	b.save_png(pfad)
