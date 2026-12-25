extends Node2D
## Wetter und Schwebendes hinter dem Spielfeld: Schnee, Glut, Bläschen, Sporen, Konfetti, Pusteblumen, Sternchen.
## Liest Game.bg_theme, bg_view, bg_mood (mehr und schneller) und bg_wonder (bunt). Liegt im Hintergrund-CanvasLayer
## nach background.gd, also immer hinter Figuren, Gegnern und Münzen.
## Je Schicht ein MultiMesh; bewegt wird nur in shaders/hintergrund/wetter.gdshader, hier laufen ein paar Zahlen mit.

const SCHATTIERER := preload("res://shaders/hintergrund/wetter.gdshader")

enum { FLOCKE, GLUT, ASCHE, BLASE, FUNKE, KONFETTI, STREUSEL, SCHIRMCHEN, STERN, FEDER }

const TAKT := 60.0   # Sekunden, nach denen Taumeln und Glimmen von vorne beginnen (ohne Sprung)

## Schichten je Welt, hinten zuerst. zahl = Teilchen bei voller Menge, faktor = Tiefe (1 = wie das Spielfeld),
## tempo = mittlere Pixel je Sekunde (Vorzeichen: rechts/unten positiv), boe = Seitenwind bei düsterer Stimmung
const WELTEN := {
	"wiese": [
		{"form": GLUT, "zahl": 56, "faktor": 0.3, "groesse": Vector2(4.5, 9.0), "tempo": Vector2(9, -6), "taumeln": 26.0,
			"deck": 0.6, "farben": [Color("fff3b0"), Color("ffe9a0"), Color("fffbe0")]},
		{"form": SCHIRMCHEN, "zahl": 13, "faktor": 0.42, "groesse": Vector2(10.0, 15.0), "tempo": Vector2(20, 7), "taumeln": 30.0,
			"deck": 0.95, "drehen": 0.0, "farben": [Color("ffffff")]},
		{"form": SCHIRMCHEN, "zahl": 5, "faktor": 0.6, "groesse": Vector2(18.0, 25.0), "tempo": Vector2(30, 10), "taumeln": 42.0,
			"deck": 0.85, "drehen": 0.0, "unscharf": 0.05, "farben": [Color("ffffff")]},
	],
	"schnee": [
		{"form": FLOCKE, "zahl": 150, "faktor": 0.16, "groesse": Vector2(2.2, 3.8), "tempo": Vector2(-7, 24), "taumeln": 12.0,
			"boe": 50.0, "deck": 0.8, "farben": [Color("ffffff")]},
		{"form": FLOCKE, "zahl": 80, "faktor": 0.36, "groesse": Vector2(4.4, 8.0), "tempo": Vector2(-11, 40), "taumeln": 22.0,
			"boe": 85.0, "deck": 0.88, "farben": [Color("ffffff")]},
		{"form": FLOCKE, "zahl": 22, "faktor": 0.65, "groesse": Vector2(14.0, 26.0), "tempo": Vector2(-18, 64), "taumeln": 34.0,
			"boe": 130.0, "deck": 0.5, "unscharf": 0.6, "farben": [Color("ffffff")]},
	],
	"wasser": [
		{"form": FLOCKE, "zahl": 70, "faktor": 0.3, "groesse": Vector2(1.4, 3.0), "tempo": Vector2(6, 5), "taumeln": 22.0,
			"deck": 0.36, "unscharf": 0.5, "farben": [Color("d8fff4"), Color("c0f0ff")]},
		{"form": BLASE, "zahl": 40, "faktor": 0.32, "groesse": Vector2(3.0, 7.0), "tempo": Vector2(0, -30), "taumeln": 9.0,
			"deck": 0.62, "drehen": 0.0, "farben": [Color("c8f6ff"), Color("b0ecff")]},
		{"form": BLASE, "zahl": 11, "faktor": 0.55, "groesse": Vector2(10.0, 19.0), "tempo": Vector2(0, -46), "taumeln": 16.0,
			"deck": 0.5, "drehen": 0.0, "farben": [Color("c8f6ff")]},
	],
	"wolken": [
		{"form": STERN, "zahl": 46, "faktor": 0.24, "groesse": Vector2(3.0, 6.0), "tempo": Vector2(-6, 9), "taumeln": 18.0,
			"deck": 0.72, "farben": [Color("ffffff"), Color("ffe3f6"), Color("dfe6ff"), Color("fff6d8")]},
		{"form": FEDER, "zahl": 13, "faktor": 0.42, "groesse": Vector2(10.0, 16.0), "tempo": Vector2(-12, 20), "taumeln": 46.0,
			"boe": 40.0, "deck": 0.85, "drehen": 0.0, "farben": [Color("ffffff"), Color("ffe6f4"), Color("e4e8ff")]},
		{"form": FEDER, "zahl": 4, "faktor": 0.62, "groesse": Vector2(24.0, 32.0), "tempo": Vector2(-18, 30), "taumeln": 64.0,
			"boe": 60.0, "deck": 0.42, "drehen": 0.0, "unscharf": 0.16, "farben": [Color("ffffff")]},
	],
	"vulkan": [
		{"form": ASCHE, "zahl": 55, "faktor": 0.28, "groesse": Vector2(1.8, 4.2), "tempo": Vector2(-10, 17), "taumeln": 24.0,
			"boe": 40.0, "deck": 0.6, "farben": [Color("8d7480"), Color("6d5564"), Color("a78c90")]},
		{"form": GLUT, "zahl": 75, "faktor": 0.32, "groesse": Vector2(4.5, 9.5), "tempo": Vector2(8, -34), "taumeln": 20.0,
			"boe": 25.0, "deck": 0.85, "farben": [Color("ff8a2e"), Color("ff6a24"), Color("ffb04a")]},
		{"form": GLUT, "zahl": 12, "faktor": 0.6, "groesse": Vector2(13.0, 22.0), "tempo": Vector2(12, -52), "taumeln": 34.0,
			"boe": 40.0, "deck": 0.3, "farben": [Color("ff7a2a"), Color("ff9a3c")]},
	],
	"drache": [
		{"form": GLUT, "zahl": 60, "faktor": 0.28, "groesse": Vector2(5.0, 10.0), "tempo": Vector2(6, -13), "taumeln": 26.0,
			"deck": 0.7, "farben": [Color("6af0ff"), Color("c08aff"), Color("ff8ad8")]},
		{"form": FUNKE, "zahl": 26, "faktor": 0.42, "groesse": Vector2(8.0, 14.0), "tempo": Vector2(8, -20), "taumeln": 32.0,
			"deck": 0.75, "drehen": 0.0, "farben": [Color("7af4ff"), Color("d0a0ff"), Color("ff9ae0")]},
		{"form": GLUT, "zahl": 9, "faktor": 0.62, "groesse": Vector2(16.0, 26.0), "tempo": Vector2(12, -28), "taumeln": 44.0,
			"deck": 0.26, "farben": [Color("8ae8ff"), Color("c08aff")]},
	],
	"finale": [
		{"form": STREUSEL, "zahl": 46, "faktor": 0.26, "groesse": Vector2(3.5, 5.5), "tempo": Vector2(-5, 26), "taumeln": 14.0,
			"deck": 0.8, "farben": [Color("ff8fc0"), Color("8fdcff"), Color("a8ecae"), Color("fff4f8")]},
		{"form": KONFETTI, "zahl": 46, "faktor": 0.4, "groesse": Vector2(6.0, 9.5), "tempo": Vector2(-8, 36), "taumeln": 28.0,
			"boe": 30.0, "deck": 0.82, "farben": [Color("ff86b8"), Color("7fd0ff"), Color("c6a2ff"), Color("9ee8b4")]},
		{"form": KONFETTI, "zahl": 7, "faktor": 0.65, "groesse": Vector2(18.0, 27.0), "tempo": Vector2(-14, 54), "taumeln": 44.0,
			"boe": 40.0, "deck": 0.34, "unscharf": 0.22, "farben": [Color("ff9ac6"), Color("9adcff"), Color("d2b8ff")]},
	],
}

var _thema := ""
var _schichten: Array[Dictionary] = []   # je Schicht: mat, mm, feld, rand, faktor, phase, versatz, tempo, boe
var _vp := Vector2.ZERO
var _takt := 0.0
var _menge := 0.0
var _bunt := 0.0
var _blende := 0.0
var _linear := true


func _ready() -> void:
	_linear = RenderingServer.get_current_rendering_method() != "gl_compatibility" and get_viewport().use_hdr_2d
	_vp = get_viewport_rect().size
	_menge = _ziel_menge()
	_baue(Game.bg_theme)
	_blende = 1.0
	_setze(0.0)


func _process(delta: float) -> void:
	var vp := get_viewport_rect().size
	if Game.bg_theme != _thema:
		# Weltkarte: altes Wetter aus-, neues einblenden
		_blende = move_toward(_blende, 0.0, delta * 4.0)
		if _blende == 0.0:
			_vp = vp
			_baue(Game.bg_theme)
	else:
		_blende = move_toward(_blende, 1.0, delta * 2.0)
		if vp != _vp:
			_vp = vp
			_baue(_thema)
	_takt = fposmod(_takt + delta / TAKT, 1.0)
	_menge = move_toward(_menge, _ziel_menge(), delta * 0.5)
	_bunt = move_toward(_bunt, 1.0 if Game.bg_wonder else 0.0, delta * 1.5)
	_setze(delta)


## Platz eines Teilchens auf einer Achse, so rechnet auch der Shader. k muss ganz sein, dann ist der Umlauf glatt.
static func umlauf(start: float, k: float, phase: float, versatz: float, feld: float) -> float:
	return fposmod((start + k * phase) * feld + versatz, feld)


func _ziel_menge() -> float:
	return 0.5 + 0.5 * clampf(Game.bg_mood, 0.0, 1.0)


func _baue(thema: String) -> void:
	_thema = thema
	for s in _schichten:
		s.knoten.queue_free()
	_schichten.clear()
	var zufall := RandomNumberGenerator.new()   # eigener Zufall: das Spiel soll davon nichts merken
	var netz := QuadMesh.new()
	netz.size = Vector2(2, 2)
	for def: Dictionary in WELTEN.get(thema, []):
		zufall.seed = 77 + _schichten.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_custom_data = true
		mm.mesh = netz
		mm.instance_count = def.zahl
		for i in int(def.zahl):
			mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
			# x und Rang gleichmäßig verteilt (R2-Folge), sonst entstehen Klumpen und Löcher
			mm.set_instance_custom_data(i, Color(fposmod(0.5 + i * 0.7548777, 1.0), fposmod(0.5 + i * 0.5698403, 1.0),
					(i + 0.5) / float(def.zahl), zufall.randf()))
		var mat := ShaderMaterial.new()
		mat.shader = SCHATTIERER
		var rand: float = def.groesse.y * 1.5 + def.taumeln * 1.4
		var feld := _vp + Vector2.ONE * rand * 2.0
		var farben := PackedVector3Array()
		for c: Color in def.farben:
			farben.append(Vector3(c.r, c.g, c.b))
		mat.set_shader_parameter("linear_raum", _linear)
		mat.set_shader_parameter("form", def.form)
		mat.set_shader_parameter("feld", feld)
		mat.set_shader_parameter("rand", rand)
		mat.set_shader_parameter("groesse", def.groesse)
		mat.set_shader_parameter("taumeln", def.taumeln)
		mat.set_shader_parameter("drehen", def.get("drehen", 1.0))
		mat.set_shader_parameter("deck", def.deck)
		mat.set_shader_parameter("unscharf", def.get("unscharf", 0.0))
		mat.set_shader_parameter("richtung", Vector2(signf(def.tempo.x), signf(def.tempo.y)))
		mat.set_shader_parameter("farben_zahl", farben.size())
		while farben.size() < 4:
			farben.append(farben[0])
		mat.set_shader_parameter("farben", farben)
		var knoten := MultiMeshInstance2D.new()
		knoten.multimesh = mm
		knoten.material = mat
		add_child(knoten)
		# die Plätze kennt nur der Shader: Umriss von Hand, sonst wird die Schicht als unsichtbar verworfen
		RenderingServer.canvas_item_set_custom_rect(knoten.get_canvas_item(), true, Rect2(Vector2.ONE * -rand, feld))
		_schichten.append({"knoten": knoten, "mat": mat, "mm": mm, "feld": feld, "faktor": def.faktor, "tempo": def.tempo,
				"boe": def.get("boe", 0.0), "leuchtet": def.form in [GLUT, FUNKE, STERN], "phase": Vector2.ZERO, "versatz": Vector2.ZERO})


func _setze(delta: float) -> void:
	var mood := clampf(Game.bg_mood, 0.0, 1.0)
	for s in _schichten:
		# die Vielfachen im Shader sind 2, 3, 4: im Mittel das Dreifache der Phase
		var weg := Vector2((absf(s.tempo.x) + s.boe * mood) / 3.0, absf(s.tempo.y) * (1.0 + 0.6 * mood) / 3.0) * delta
		s.phase = Vector2(fposmod(s.phase.x + weg.x / s.feld.x, 1.0), fposmod(s.phase.y + weg.y / s.feld.y, 1.0))
		s.versatz = Vector2(fposmod(-Game.bg_view.x * s.faktor, s.feld.x), fposmod(-Game.bg_view.y * s.faktor, s.feld.y))
		var m: ShaderMaterial = s.mat
		m.set_shader_parameter("phase", s.phase)
		m.set_shader_parameter("versatz", s.versatz)
		m.set_shader_parameter("takt", _takt)
		m.set_shader_parameter("menge", _menge)
		m.set_shader_parameter("bunt", _bunt)
		m.set_shader_parameter("blende", _blende)
		m.set_shader_parameter("licht", 1.0 if s.leuchtet else 1.0 - 0.45 * mood)
