extends Node2D
## Aufwind ("!" im Level, die Kachel am Boden): trägt Spieler nach oben, bis zu acht Kacheln oder bis zur nächsten Decke.
## Oben schwebt man auf der Stelle und kann in Ruhe abspringen. Mehrere nebeneinander ergeben eine breite Säule.
## Je Welt anders: Wind mit Blättern, warmer Dampf, Luftblasen, im Vulkan ein Geysir und im Finale eine Brausefontäne.
## Geysir und Brause machen Pausen; vorher brodelt es.

const Effekte := preload("res://scripts/effekte.gd")
const STROM := preload("res://shaders/welt/aufwind.gdshader")
const T := 48.0
const HOCH := 8             # Kacheln
const TEMPO := 430.0
const AN := [4.2, 3.4, 3.2]  # nur Geysir und Brause, je Schwierigkeit: so lange an ...
const AUS := 1.5            # ... und so lange Pause
const FARBEN := {"wiese": Color(0.92, 1.0, 0.86), "schnee": Color(1.0, 1.0, 1.0), "wasser": Color(0.70, 0.95, 1.0), "wolken": Color(1.0, 0.93, 1.0),
		"vulkan": Color(1.0, 0.86, 0.74), "drache": Color(0.86, 0.74, 1.0), "finale": Color(1.0, 0.62, 0.84)}

var breite := 1             # Kacheln
var hoehe := HOCH           # Kacheln
var stoss := false          # Geysir und Brause

var _t := 0.0
var _kraft := 1.0
var _staub_t := 0.0
var _saeule: ColorRect


func _ready() -> void:
	z_index = 1
	stoss = Game.main.theme_name in ["vulkan", "finale"]
	_saeule = ColorRect.new()
	_saeule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_saeule.size = Vector2(breite, hoehe) * T
	_saeule.position = Vector2(-breite * 0.5, -hoehe) * T
	var mat := ShaderMaterial.new()
	mat.shader = STROM
	mat.set_shader_parameter("groesse", _saeule.size)
	mat.set_shader_parameter("farbe", FARBEN.get(Game.main.theme_name, Color.WHITE))
	mat.set_shader_parameter("blasen", 1.0 if Game.main.theme_name in ["wasser", "finale"] else 0.0)
	_saeule.material = mat
	add_child(_saeule)


## Sekunden seit dem letzten Ausbruch
func zyklus() -> float:
	return fmod(Game.main.takt, AN[Game.schwierigkeit] + AUS)


## So lange bläst es noch (negativ = so lange dauert es bis zum nächsten Ausbruch)
func noch() -> float:
	if not stoss:
		return 99.0
	var z := zyklus()
	return AN[Game.schwierigkeit] - z if z < AN[Game.schwierigkeit] else z - AN[Game.schwierigkeit] - AUS


func _physics_process(delta: float) -> void:
	_kraft = move_toward(_kraft, 0.0 if stoss and zyklus() > AN[Game.schwierigkeit] else 1.0, delta * 5.0)
	if not Game.main.is_near_view(global_position + Vector2(0, -hoehe * T * 0.5), hoehe * T):
		return
	_t += delta
	_saeule.material.set_shader_parameter("kraft", _kraft)
	_staub_t -= delta
	if _staub_t > 0.0:
		return
	_staub_t = 0.16 if not Game.leicht else 0.34
	var farbe: Color = FARBEN.get(Game.main.theme_name, Color.WHITE)
	var unten := global_position + Vector2(0, -6)
	if _kraft < 0.5:
		# es brodelt schon wieder
		Effekte.teilchen(get_parent(), unten, Color(farbe, 0.8), {"bild": "blase", "n": 2, "tempo": 70.0, "groesse": 12.0, "zeit": 0.5, "schwere": 160.0, "flaeche": breite * 18.0, "ende": 0.6})
		return
	var bild: String = {"wiese": "blatt", "wasser": "blase", "drache": "funken", "finale": "blase"}.get(Game.main.theme_name, "bausch")
	var bunt: Color = Color(0.55, 0.85, 0.35) if Game.main.theme_name == "wiese" else farbe
	Effekte.teilchen(get_parent(), unten, Color(bunt, 0.9), {"bild": bild, "n": breite, "tempo": 330.0, "groesse": 17.0 if bild != "blatt" else 20.0, "zeit": 1.1, "schwere": -60.0,
			"flaeche": breite * 20.0, "richtung": Vector2.UP, "faecher": 5.0, "dreh": 200.0, "ende": 0.5})


## Wie stark hebt es an dieser Stelle? 0 = gar nicht, 1 = voll, ganz oben wird es sanft weniger
func hebt(pos: Vector2) -> float:
	var d := pos - global_position
	if _kraft < 0.3 or absf(d.x) > breite * T * 0.5 + 4.0 or d.y > 4.0 or d.y < -hoehe * T - 10.0:
		return 0.0
	return maxf(0.02, clampf((d.y + hoehe * T) / 70.0, 0.0, 1.0)) * _kraft
