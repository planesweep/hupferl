extends Node
## Werkzeug: startet ein Level mit Computer-Spielern, speichert Bilder und misst die Bildzeit.
## Aufruf über tools/shot.sh. Argumente nach "--": --level=N --at=4,10 --shot=pfad [--steh] [--bots] [--form=feder,feuer] [--boss] [--kronen] [--ruf=winken|aua|platt|gag|tanzen] [--ziel] [--liste] [--eingabe] [--menue] [--karte] [--frei=7]
## [--spalte=N] stellt alle in diese Spalte, [--was] zeigt "Was ist was?", [--klang] öffnet auf der Karte das Klangland, [--stufe=0..2]

var _times: Array[float] = []
var _out := ""
var _t := 0.0
var _busy := false
var _ms: Array[float] = []
var _groesse := Vector2i.ZERO
var _zum_boss := false
var _menue := false
var _ziel := false
var _liste := ""
var _ruf := ""
var _formen: PackedStringArray = []
var _spalte := -1
var _was := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(4711)
	var level := 1
	var karte := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_out = a.substr(7)
		elif a.begins_with("--at="):
			for s in a.substr(5).split(","):
				_times.append(float(s))
		elif a.begins_with("--level="):
			level = int(a.substr(8))
		elif a == "--karte":
			karte = true
		elif a.begins_with("--form="):
			_formen = a.substr(7).split(",")
		elif a.begins_with("--ruf="):
			_ruf = a.substr(6)
		elif a == "--ziel":
			_ziel = true
		elif a == "--liste" or a == "--eingabe":
			_liste = a.substr(2)
		elif a == "--kronen":
			for w in Game.WORLDS:
				Game.geheimnisse[w.theme] = true
		elif a.begins_with("--spalte="):
			_spalte = int(a.substr(9))
		elif a == "--was":
			_was = true
		elif a == "--klang":
			Game.klangland_frei = true
			Game.klaenge = {"level_09": true}
			Game.map_cursor = Game.klangland()
		elif a.begins_with("--stufe="):
			Game.schwierigkeit = int(a.substr(8))
		elif a == "--menue":
			_menue = true
		elif a == "--boss":
			_zum_boss = true
	var args := OS.get_environment("GROESSE").split("x")
	_groesse = Vector2i(int(args[0]), int(args[1])) if args.size() == 2 else Vector2i(2560, 1440)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 120
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_start.call_deferred(level, karte)


func _start(level: int, karte: bool) -> void:
	# eigener Knoten bleibt beim Szenenwechsel erhalten
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	Game.lives = 99
	if OS.get_cmdline_user_args().has("--steh"):
		# vier Figuren ohne Eingabe: zeigt Winken und Warte-Gags
		for i in 4:
			Game.add_player("joy", 90 + i)
	elif OS.get_cmdline_user_args().has("--bots"):
		for i in 4:
			Game.add_player("bot", 90 + i)
	else:
		Game.demo = true
	if karte:
		Game.demo = false
		Game.direct_start = false
		Game.unlocked = Game.normale
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--frei="):
				Game.unlocked = int(a.substr(7))
				for i in Game.unlocked - 1:
					Game.completed[i] = true
		Game.goto_map()
	else:
		Game.start_level(level - 1)


## Bild des Fensters. Mit HDR 2D liegt es linear vor und muss erst nach sRGB umgerechnet werden.
func _bild() -> Image:
	var quelle := get_viewport().get_texture()
	# Compatibility kennt kein HDR 2D, auch wenn es eingeschaltet ist
	if not get_viewport().use_hdr_2d or RenderingServer.get_rendering_device() == null:
		return quelle.get_image()
	var roh := quelle.get_image()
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


func _process(delta: float) -> void:
	if _out == "" or _busy:
		return
	# Windows vergrößert das Fenster je nach Bildschirm-Skalierung: feste Größe erzwingen
	if DisplayServer.window_get_size() != _groesse:
		DisplayServer.window_set_size(_groesse)
		_ms.clear()
		return
	_t += delta
	if _zum_boss and _t > 0.3 and Game.main and Game.main.boss and not Game.main.players.is_empty():
		# gleich in die Arena, damit der Endkampf ohne langen Weg zu sehen ist
		_zum_boss = false
		var x: float = Game.main.arena_left + Game.main.T * 3.0
		for p in Game.main.players:
			p.global_position = Vector2(x, Game.main.ground_y_below(x, 0) - 4.0)
			x += 40.0
	if not _formen.is_empty() and _t > 0.5 and Game.main and not Game.main.players.is_empty():
		for i in Game.main.players.size():
			Game.main.players[i].set_form(_formen[i % _formen.size()], false)
		_formen = []
	if _ruf != "" and Game.main and Game.main.players.size() == 4 and _t > _times[0] - 0.35:
		# alle vier zeigen dieselbe Bewegung, etwas auseinander gestellt
		var k := 0
		for p in Game.main.players:
			p.global_position.x = Game.main.spawn_point.x + 70.0 * k + (0.0 if _ruf != "winken" or k % 2 == 0 else -20.0)
			k += 1
		match _ruf:
			"winken":
				Game.main.players[0]._winken()
				Game.main.players[2]._winken()
			"tanzen":
				for p in Game.main.players:
					p.celebrate()
					p._celebrate_timer = 99.0
			_:
				for p in Game.main.players:
					p.visual._starte(_ruf)
		_ruf = ""
	if _ziel and _t > 1.5 and Game.main:
		_ziel = false
		Game.main.punkte = 840
		Game.main.level_complete()
	if _liste != "" and _t > 0.6:
		var szene := get_tree().current_scene
		if szene and szene.get("liste"):
			for e in [["Mia", 8450, [0, 2]], ["Papa", 7120, [0, 1, 2, 3]], ["Leon", 5300, [1]]]:
				Game.joined = e[2].map(func(k: int) -> Dictionary: return {"kind": "x", "device": k, "slot": k, "kid": false, "form": "normal"})
				Game.eintragen(1, e[0], e[1])
			if _liste == "liste":
				szene.liste.zeige(1, 1)
			else:
				szene.liste.frage_namen(1, 6210)
				for c in "ANNA":
					szene.liste._tippe(c)
			_liste = ""
	if _spalte >= 0 and _t > 0.3 and Game.main and not Game.main.players.is_empty():
		for k in Game.main.players.size():
			var x: float = (_spalte + 0.5 + k * 1.3) * Game.main.T
			Game.main.players[k].global_position = Vector2(x, Game.main.ground_y_below(x, 6) - 4.0)
		_spalte = -1
	if _was and _t > 1.0 and Game.main:
		_was = false
		Game.main._was.zeige()
	if _menue and _t > 1.0 and Game.main:
		_menue = false
		Game.main.open_pause()
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	for v: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		if v.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
			ms += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
	_ms.append(ms)
	if _times.is_empty():
		get_tree().quit()
		return
	if _t < _times[0]:
		return
	_busy = true
	var at: float = _times.pop_front()
	await RenderingServer.frame_post_draw
	var img := await _bild()
	img.save_png("%s_%d.png" % [_out, int(at)])
	_ms.sort()
	print("[shot] %s_%d.png %s  GPU Mittel %.2f ms, 95%% %.2f ms, %d fps" % [_out, int(at), img.get_size(),
			_ms[_ms.size() / 2], _ms[int(_ms.size() * 0.95)], Engine.get_frames_per_second()])
	_ms.clear()
	_busy = false
