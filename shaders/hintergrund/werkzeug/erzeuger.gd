extends Node
## Erzeuger für die Hintergrund-Bilder: rechnet weiche 3D-Formen per Raymarching-Shader in einem
## SubViewport (in Kacheln, damit die Grafikkarte nicht ins Zeitlimit läuft) und speichert sie
## unter res://art/hintergrund/. Daten wie Hügel-Profile landen in art/hintergrund/daten.tres.
## Aufruf: shaders/hintergrund/werkzeug/backen.sh [Namensanfang,Namensanfang ...]

const Auftraege := preload("res://shaders/hintergrund/werkzeug/auftraege.gd")
const ZIEL := "res://art/hintergrund/"
const DATEN := "res://art/hintergrund/daten.tres"
const KACHEL := 1024

var _daten := {}
# andere Auftragsliste und Daten-Datei: --auftraege=res://… --daten=res://… (siehe backen_feuer.sh)
var _auftraege: GDScript = Auftraege
var _daten_pfad := DATEN


func _ready() -> void:
	var nur: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nur="):
			nur = a.substr(6).split(",", false)
		elif a.begins_with("--auftraege="):
			_auftraege = load(a.substr(12))
		elif a.begins_with("--daten="):
			_daten_pfad = a.substr(8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ZIEL))
	if ResourceLoader.exists(_daten_pfad):
		var alt: Resource = load(_daten_pfad)
		if alt and alt.has_meta("daten"):
			_daten = alt.get_meta("daten")
	_los.call_deferred(nur)


func _los(nur: PackedStringArray) -> void:
	var start := Time.get_ticks_msec()
	var anzahl := 0
	var atlanten := {}
	for auf: Dictionary in _auftraege.alle():
		if not nur.is_empty():
			var passt := false
			for n in nur:
				if auf.name.begins_with(n) or auf.get("atlas", "").begins_with(n):
					passt = true
			if not passt:
				continue
		var t0 := Time.get_ticks_msec()
		var bild := await _rechne(auf)
		if auf.has("verkleinern"):
			var f: float = auf.verkleinern
			bild.resize(int(bild.get_width() / f), int(bild.get_height() / f), Image.INTERPOLATE_LANCZOS)
		if auf.has("unschaerfe"):
			bild = _unscharf(bild, auf.unschaerfe)
		if auf.has("atlas"):
			if not atlanten.has(auf.atlas):
				atlanten[auf.atlas] = []
			atlanten[auf.atlas].append({"name": auf.name, "bild": bild, "fuss": auf.get("fuss", Vector2(0.5, 1.0)),
					"dichte": auf.get("dichte", 1.0)})
		else:
			_speichern(bild, auf.name)
			if auf.get("profil", false):
				_daten[auf.name] = _profil(bild, auf)
		anzahl += 1
		print("[erzeuger] %s %s in %d ms" % [auf.name, bild.get_size(), Time.get_ticks_msec() - t0])
	for name: String in atlanten:
		_atlas_packen(name, atlanten[name])
	var res := Resource.new()
	res.set_meta("daten", _daten)
	ResourceSaver.save(res, _daten_pfad)
	print("[erzeuger] fertig: %d Bilder in %.1f s" % [anzahl, (Time.get_ticks_msec() - start) / 1000.0])
	get_tree().quit()


## Rechnet ein Bild in Kacheln. Jede Kachel ist ein eigener Durchlauf des Shaders.
func _rechne(auf: Dictionary) -> Image:
	var groesse: Vector2i = auf.groesse
	var bild := Image.create(groesse.x, groesse.y, false, Image.FORMAT_RGBA8)
	var sv := SubViewport.new()
	sv.transparent_bg = true
	sv.use_hdr_2d = false
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var rect := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = load(auf.shader)
	var params: Dictionary = auf.get("params", {})
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	mat.set_shader_parameter("bild_groesse", Vector2(groesse))
	mat.set_shader_parameter("welt", auf.welt)
	rect.material = mat
	sv.add_child(rect)
	add_child(sv)
	var kachel: int = auf.get("kachel", KACHEL)
	for ky in range(0, groesse.y, kachel):
		for kx in range(0, groesse.x, kachel):
			var kg := Vector2i(mini(kachel, groesse.x - kx), mini(kachel, groesse.y - ky))
			sv.size = kg
			rect.position = Vector2.ZERO
			rect.size = Vector2(kg)
			mat.set_shader_parameter("kachel_pos", Vector2(kx, ky))
			mat.set_shader_parameter("kachel_groesse", Vector2(kg))
			sv.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var teil := sv.get_texture().get_image()
			teil.convert(Image.FORMAT_RGBA8)
			bild.blit_rect(teil, Rect2i(Vector2i.ZERO, kg), Vector2i(kx, ky))
	sv.queue_free()
	return bild


func _speichern(bild: Image, name: String) -> void:
	var pfad := ZIEL + name + ".png"
	bild.save_png(pfad)
	_import_datei(pfad)


## Schreibt eine .import-Datei mit Mipmaps, falls noch keine da ist (Godot ergänzt den Rest beim Importieren).
func _import_datei(pfad: String) -> void:
	var imp := pfad + ".import"
	if FileAccess.file_exists(imp):
		return
	var f := FileAccess.open(imp, FileAccess.WRITE)
	f.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\n" +
			"compress/mode=0\nmipmaps/generate=true\nmipmaps/limit=-1\nprocess/fix_alpha_border=true\n" +
			"process/premult_alpha=false\ndetect_3d/compress_to=0\n")


## Oberkante je Spalte (in Spielpixeln über der Grundlinie), für Bäume und Blumen auf den Hügeln.
func _profil(bild: Image, auf: Dictionary) -> Dictionary:
	var welt: Rect2 = Rect2(auf.welt.x, auf.welt.y, auf.welt.z, auf.welt.w)
	var schritt := 4.0   # Spielpixel
	var px_je := bild.get_width() / welt.size.x
	var hoehen: Array[float] = []
	var x := 0.0
	while x < welt.size.x:
		var bx := clampi(int(x * px_je), 0, bild.get_width() - 1)
		var top := bild.get_height() - 1
		for by in bild.get_height():
			if bild.get_pixel(bx, by).a > 0.5:
				top = by
				break
		# Bildzeile -> Weltkoordinate (y nach oben)
		var wy := welt.position.y + (1.0 - (top + 0.5) / bild.get_height()) * welt.size.y
		hoehen.append(snappedf(wy, 0.1))
		x += schritt
	return {"schritt": schritt, "hoehen": hoehen, "periode": welt.size.x,
			"oben": welt.position.y + welt.size.y, "unten": welt.position.y}


## Einfache Unschärfe (für den Vordergrund: wie bei einer Kamera mit wenig Tiefenschärfe)
func _unscharf(bild: Image, radius: float) -> Image:
	var b := bild.duplicate() as Image
	var w := b.get_width()
	var h := b.get_height()
	var klein := maxf(1.0, radius / 3.0)
	b.resize(maxi(1, int(w / klein)), maxi(1, int(h / klein)), Image.INTERPOLATE_LANCZOS)
	# vormultiplizieren, damit die Ränder nicht dunkel werden
	b.premultiply_alpha()
	for durchgang in 3:
		b.resize(maxi(1, b.get_width() / 2), maxi(1, b.get_height() / 2), Image.INTERPOLATE_BILINEAR)
		b.resize(maxi(1, b.get_width() * 2), maxi(1, b.get_height() * 2), Image.INTERPOLATE_CUBIC)
	b.resize(w, h, Image.INTERPOLATE_CUBIC)
	# zurück zu geradem Alpha
	for y in h:
		for x in w:
			var c := b.get_pixel(x, y)
			if c.a > 0.002:
				b.set_pixel(x, y, Color(c.r / c.a, c.g / c.a, c.b / c.a, c.a))
	return b


## Packt mehrere Bilder in einen Atlas (Regale von links nach rechts) und merkt sich die Lage.
func _atlas_packen(name: String, teile: Array) -> void:
	teile.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.bild.get_height() > b.bild.get_height())
	var breite := 2048
	var flaeche := 0
	for t: Dictionary in teile:
		flaeche += (t.bild.get_width() + 4) * (t.bild.get_height() + 4)
		breite = maxi(breite, t.bild.get_width() + 4)
	if flaeche > 2048 * 2048 * 0.8:
		breite = 4096
	var x := 2
	var y := 2
	var zeile := 0
	var lage := {}
	for t: Dictionary in teile:
		var b: Image = t.bild
		if x + b.get_width() + 2 > breite:
			x = 2
			y += zeile + 4
			zeile = 0
		lage[t.name] = {"rect": Rect2(x, y, b.get_width(), b.get_height()), "fuss": t.fuss, "dichte": t.dichte}
		x += b.get_width() + 4
		zeile = maxi(zeile, b.get_height())
	var hoehe := y + zeile + 2
	hoehe = int(pow(2.0, ceilf(log(float(hoehe)) / log(2.0))))
	var atlas := Image.create(breite, hoehe, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	for t: Dictionary in teile:
		var r: Rect2 = lage[t.name].rect
		atlas.blit_rect(t.bild, Rect2i(Vector2i.ZERO, t.bild.get_size()), Vector2i(r.position))
	_speichern(atlas, name)
	_daten[name] = {"groesse": Vector2(breite, hoehe), "teile": lage}
	print("[erzeuger] Atlas %s %dx%d mit %d Teilen" % [name, breite, hoehe, teile.size()])
