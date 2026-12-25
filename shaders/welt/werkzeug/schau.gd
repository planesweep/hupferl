extends Node
## Werkzeug (Bereich welt): startet ein Level ohne Spieler, stellt die Kamera nacheinander an feste
## Stellen und speichert dort je ein Bild. Misst dabei die GPU-Zeit des ganzen Bildes.
## Aufruf über schau.sh. Argumente nach "--":
##   --level=N               Level in Kartenreihenfolge (1 = erstes Wiesen-Level)
##   --ziele=x,y,z;x,y,z     Kamera-Mitte in Kacheln und Zoom (1.1 = nah wie im Spiel, 0.6 = weit)
##   --bild=pfad             Zielpfad ohne Endung, es entsteht pfad_0.png, pfad_1.png ...
##   --warte=0.6             Sekunden je Stelle vor dem Bild (Animationen, Schattierer übersetzen)
##   --ausschnitt=x,y,w,h    zusätzlich ein Ausschnitt in Bildpunkten (pfad_0_aus.png ...)
##   --bots                  Computer-Spieler mitlaufen lassen (Kamera bleibt trotzdem fest)
##   --hud                   Anzeige (Herzen, Münzen, Hinweise) nicht ausblenden
##   --ohne-vorne            Vordergrund-Ebene (unscharfe Gräser) ausblenden
##   --datei=pfad            statt der Leveldatei diese Datei laden (z. B. ein Level aus einem anderen Stand)

var _ziele: Array[Vector3] = []
var _bild := ""
var _warte := 0.6
var _aus := Rect2i()
var _t := 0.0
var _i := 0
var _ms: Array[float] = []
var _bereit := false
var _busy := false
var _groesse := Vector2i(2560, 1440)
var _hud := false
var _ohne_vorne := false
var _ohne_hinten := false   # Hintergrund ausblenden (Fehlersuche)
var _verstecke := ""        # Knoten mit diesem Skriptnamen ausblenden (Fehlersuche)
var _vielfach := 1          # Boden so oft übereinander zeichnen (Messung: Mehrkosten / (N-1) = ein Boden)
var _vervielfacht := false
var _volllast := false      # ohne Bildratenbremse: die GPU bleibt im hohen Takt, Messwerte schwanken weniger
var _datei := ""
var _liste := Vector3.ZERO   # Weltstelle (Kacheln) und Radius: dort gezeichnete Knoten auflisten


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(4711)
	var level := 1
	var bots := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			level = int(a.substr(8))
		elif a.begins_with("--ziele="):
			for z in a.substr(8).split(";", false):
				var w := z.split(",")
				_ziele.append(Vector3(float(w[0]), float(w[1]), float(w[2]) if w.size() > 2 else 1.1))
		elif a.begins_with("--bild="):
			_bild = a.substr(7)
		elif a.begins_with("--liste="):
			var t := a.substr(8).split(",")
			_liste = Vector3(float(t[0]), float(t[1]), float(t[2]))
		elif a.begins_with("--warte="):
			_warte = float(a.substr(8))
		elif a.begins_with("--ausschnitt="):
			var w := a.substr(13).split(",")
			_aus = Rect2i(int(w[0]), int(w[1]), int(w[2]), int(w[3]))
		elif a == "--bots":
			bots = true
		elif a == "--hud":
			_hud = true
		elif a == "--ohne-vorne":
			_ohne_vorne = true
		elif a == "--volllast":
			_volllast = true
		elif a.begins_with("--vielfach="):
			_vielfach = int(a.substr(11))
		elif a.begins_with("--verstecke="):
			_verstecke = a.substr(12)
		elif a == "--ohne-hinten":
			_ohne_hinten = true
		elif a.begins_with("--datei="):
			_datei = a.substr(8)
	var g := OS.get_environment("GROESSE").split("x")
	if g.size() == 2:
		_groesse = Vector2i(int(g[0]), int(g[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0 if _volllast else 120
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_start.call_deferred(level, bots)


func _start(level: int, bots: bool) -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.demo = bots
	Game.lives = 99
	if _datei != "":
		Game.levels[level - 1].file = _datei
	Game.start_level(level - 1)


## Bild des Fensters. Mit HDR 2D liegt es linear vor und wird nach sRGB umgerechnet.
func _bild_holen() -> Image:
	var quelle := get_viewport().get_texture()
	var roh := quelle.get_image()
	if not get_viewport().use_hdr_2d or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		roh.convert(Image.FORMAT_RGB8)
		return roh
	var sv := SubViewport.new()
	sv.size = roh.get_size()
	sv.use_hdr_2d = false
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(roh)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; render_mode unshaded, blend_disabled; void fragment() { vec3 c = clamp(texture(TEXTURE, UV).rgb, 0.0, 1.0); COLOR = vec4(mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)), 1.0); }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	tr.material = mat
	sv.add_child(tr)
	add_child(sv)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	return img


func _kamera() -> Camera2D:
	var m: Node = Game.main
	if m == null or not is_instance_valid(m) or not m.is_inside_tree() or m.camera == null:
		return null
	return m.camera


func _process(delta: float) -> void:
	if _busy:
		return
	if DisplayServer.window_get_size() != _groesse:
		DisplayServer.window_set_size(_groesse)
		return
	var cam := _kamera()
	if cam == null:
		return
	if _i >= _ziele.size():
		get_tree().quit()
		return
	var z := _ziele[_i]
	var m: Node = Game.main
	if not _hud and m.hud:
		m.hud.get_parent().visible = false
	if _vielfach > 1 and not _vervielfacht:
		for k in m.world.get_children():
			var sk: Script = k.get_script()
			if sk and sk.resource_path.ends_with("terrain_chunk.gd") and k.get_meta("kopie", false) == false:
				_vervielfacht = true
				for i in _vielfach - 1:
					var d: Node2D = sk.new()
					d.x0 = k.x0
					d.x1 = k.x1
					d.set_meta("kopie", true)
					m.world.add_child(d)
	if _verstecke != "":
		for k in m.world.get_children():
			var sk: Script = k.get_script()
			if sk and sk.resource_path.contains(_verstecke):
				k.visible = false
	if _ohne_hinten:
		for k in m.get_children():
			if k is CanvasLayer and k.layer == -10:
				k.visible = false
	if _ohne_vorne:
		for k in m.get_children():
			if k is CanvasLayer and k.layer == 4:
				k.visible = false
	cam.set_physics_process(false)
	cam.zoom = Vector2(z.z, z.z)
	cam.global_position = cam._clamp_center(Vector2(z.x, z.y) * 48.0, z.z)
	cam.offset = Vector2.ZERO
	_t += delta
	if _t > 0.25:
		_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if _t < _warte:
		return
	_busy = true
	await RenderingServer.frame_post_draw
	if _liste.z > 0.0:
		_knoten_auflisten(get_tree().root, Vector2(_liste.x, _liste.y) * 48.0, _liste.z * 48.0)
		for k in m.get_children():
			if k is CanvasLayer:
				for kk in k.get_children():
					var skript: Script = kk.get_script()
					print("[schau] Ebene %d: %s (%s) sichtbar %s" % [k.layer, kk.name, skript.resource_path if skript else kk.get_class(), str(kk.visible if kk is CanvasItem else "-")])
	var img := await _bild_holen()
	var pfad := "%s_%d.png" % [_bild, _i]
	img.save_png(pfad)
	if _aus.size.x > 0:
		img.get_region(_aus).save_png("%s_%d_aus.png" % [_bild, _i])
	_ms.sort()
	var mittel := _ms[_ms.size() / 2] if not _ms.is_empty() else 0.0
	var p95 := _ms[int(_ms.size() * 0.95)] if not _ms.is_empty() else 0.0
	# 5 %: die schnellsten Bilder, kaum gestört von anderen Programmen auf derselben GPU
	var p05 := _ms[int(_ms.size() * 0.05)] if not _ms.is_empty() else 0.0
	print("[schau] %s  Kamera %s Zoom %.2f  GPU 5%% %.2f ms, Mittel %.2f ms, 95%% %.2f ms, %d Bilder, %d fps" % [pfad, Vector2(z.x, z.y), z.z, p05, mittel, p95, _ms.size(), Engine.get_frames_per_second()])
	_ms.clear()
	_t = 0.0
	_i += 1
	_busy = false


## Gibt alle sichtbaren CanvasItems nahe einer Weltstelle aus (Fehlersuche: wer zeichnet was)
func _knoten_auflisten(n: Node, ort: Vector2, r: float) -> void:
	if n is Node2D and (n as Node2D).is_visible_in_tree():
		var g := (n as Node2D).global_position
		if g.distance_to(ort) < r:
			var skript: Script = n.get_script()
			print("[schau] Knoten %s (%s) bei %s, z %d" % [n.get_path(), skript.resource_path if skript else n.get_class(), g / 48.0, (n as Node2D).z_index])
	for k in n.get_children():
		_knoten_auflisten(k, ort, r)
