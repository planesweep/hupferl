extends Node
## Messbank: zeichnet einen Shader n-mal bildschirmfüllend und misst die GPU-Zeit.
## godot --path . res://shaders/hintergrund/werkzeug/bank.tscn -- --shader=res://... --n=8 [--param=name:wert]

var _ms: Array[float] = []
var _t := 0.0


func _ready() -> void:
	var pfad := "res://shaders/hintergrund/himmel.gdshader"
	var n := 8
	var params := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shader="):
			pfad = a.substr(9)
		elif a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--tex="):
			var kv := a.substr(6).split("=")
			params[kv[0]] = load(kv[1])
		elif a.begins_with("--param="):
			var kv := a.substr(8).split(":")
			params[kv[0]] = float(kv[1])
	if not OS.get_cmdline_user_args().has("--vsync"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var ebene := CanvasLayer.new()
	add_child(ebene)
	var sh: Shader = load(pfad)
	for i in n:
		var r := ColorRect.new()
		r.size = Vector2(1280, 720)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("groesse", Vector2(1280, 720))
		m.set_shader_parameter("rect_groesse", Vector2(1280, 720))
		for k: String in params:
			m.set_shader_parameter(k, params[k])
		m.set_shader_parameter("struktur", load("res://art/hintergrund/struktur.png"))
		r.material = m
		ebene.add_child(r)
	print("[bank] ", pfad, " x", n, " ", params)


func _process(delta: float) -> void:
	if DisplayServer.window_get_size() != Vector2i(2560, 1440):
		DisplayServer.window_set_size(Vector2i(2560, 1440))
		return
	_t += delta
	if _t > 1.0:
		_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if _t > 4.0:
		_ms.sort()
		print("[bank] GPU Median %.2f ms, Minimum %.2f ms" % [_ms[_ms.size() / 2], _ms[0]])
		get_tree().quit()
