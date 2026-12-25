extends Node2D
## Hintergrund: Himmel, ferne Landschaft, Wolken, Hügel, Wetter und Tiere (bewegen sich langsamer = Tiefenwirkung).
## Liest Game.bg_theme, Game.bg_view, Game.bg_wonder, Game.bg_mood und Game.bg_boss.
## Je höher die Stimmung (bg_mood), desto düsterer – aber bunt: Abendhimmel, Mond, Fledermäuse, Glühwürmchen, Blitze.
##
## Alle Formen sind vorab per Raymarching gerechnete Lichtkanal-Bilder (art/hintergrund/, Erzeuger unter
## shaders/hintergrund/werkzeug/). Erst die Shader färben sie je nach Welt, Tageszeit, Wunder-Zeit und Dunst.
## Der Knotenbaum wird einmal je Welt gebaut; danach werden pro Bild nur Shader-Werte und Verschiebungen gesetzt.

const Themes := preload("res://scripts/themes.gd")

const SH_HIMMEL := preload("res://shaders/hintergrund/himmel.gdshader")
const SH_STREIFEN := preload("res://shaders/hintergrund/streifen.gdshader")
const SH_WOLKE := preload("res://shaders/hintergrund/wolke.gdshader")
const SH_LICHTBAHNEN := preload("res://shaders/hintergrund/lichtbahnen.gdshader")
const SH_DING := preload("res://shaders/hintergrund/ding.gdshader")
const STRUKTUR := preload("res://art/hintergrund/struktur.png")
const DATEN_RES := preload("res://art/hintergrund/daten.tres")
const BILD := "res://art/hintergrund/%s.png"

## Hügel-Ebenen von hinten nach vorne: Parallaxe, Grundlinie (Anteil der Bildhöhe), Höhen-Parallaxe,
## Dunst oben/unten und wie weit die Farbe von "hill_far" zu "hill_near" geht.
const EBENEN := [
	{"faktor": 0.18, "start": 0.0, "grund": 0.6, "hoch": 0.7, "dunst": 0.4, "dunst_unten": 0.62, "mix": 0.15,
			"rand": 0.2},
	{"faktor": 0.32, "start": 300.0, "grund": 0.69, "hoch": 1.0, "dunst": 0.2, "dunst_unten": 0.36, "mix": 0.55,
			"rand": 0.3},
	{"faktor": 0.5, "start": 600.0, "grund": 0.79, "hoch": 1.5, "dunst": 0.03, "dunst_unten": 0.14, "mix": 1.0,
			"rand": 0.4},
]

## Was jede Welt an gerechneten Bildern nutzt (fehlt etwas, springt die Wiese ein)
# Jede Welt hat ihren eigenen Abschnitt am Ende der Datei mit diesen Funktionen (alle bis auf _welt_ freiwillig):
#   _welt_<name>() -> Dictionary   Bildnamen der drei Hügelstreifen {"huegel": [fern, mitte, nah]}
#   _fern_<name>()                 Ferne und Blickfang (wird vor der Burg und den Hügeln gebaut)
#   _deko_<name>(i)                Dinge auf Hügelstreifen i (0 fern .. 2 nah)
#   _himmel_<name>(mat)            Welt-eigene Himmelswerte (Meer, Nordlicht, Regenbogen …), jedes Bild
#   _farben_<name>(f)              Licht- und Dunstfarben anpassen (f ist das Farb-Wörterbuch), jedes Bild
#   _huegel_farben_<name>(j)       [farbe_a, farbe_b] für Hügelstreifen j statt der Mischung aus der Palette
#   _jedes_bild_<name>()           sonstiges, das sich jedes Bild ändert
#   _zeichne_<tierart>(knoten)     eigene Bewegung für Tiere, die mit _neues_leben angelegt wurden
# Fehlt _welt_<name>, nimmt sie die Formen der Wiese in ihren eigenen Farben.

## Burg je Welt: Werkstoffe Fenster, Stein, Anbau, Dach; Dachfarben je Turm (links, Mitte, rechts);
## Leuchten der Fenster bei Tag und bei voller Stimmung, Leuchten des Anbaus.
const BURGEN := {
	"wiese": {"farben": ["6d6aa6", "efe7da", "6fb85a", "ffffff"], "daecher": ["ff8a80", "7fb2ff", "ffd36e"],
			"fenster": Vector2(0.0, 2.2), "anbau": 0.0},
	"schnee": {"farben": ["9fe3ff", "cfe0f5", "ffffff", "8fb4e8"], "daecher": [],
			"fenster": Vector2(0.6, 2.2), "anbau": 0.0},
	"wasser": {"farben": ["9ff0ff", "8fb3c4", "ff8a7a", "4fae9a"], "daecher": [],
			"fenster": Vector2(0.9, 2.0), "anbau": 0.0},
	"wolken": {"farben": ["ffe08a", "f4eefc", "ffffff", "ffffff"], "daecher": ["c3a6ff", "ff9ecf", "9fd8ff"],
			"fenster": Vector2(0.2, 2.0), "anbau": 0.0},
	"vulkan": {"farben": ["ffb347", "4a3a48", "ff7a2a", "7a2e3a"], "daecher": [],
			"fenster": Vector2(2.6, 3.2), "anbau": 2.2},
	"drache": {"farben": ["ffcf6a", "4a3f5e", "b07aff", "2c2440"], "daecher": [],
			"fenster": Vector2(2.0, 3.0), "anbau": 1.1},
	"finale": {"farben": ["7a4a3a", "ffe2a8", "fff3fa", "ffffff"], "daecher": ["ff8fc8", "9fe8c8", "c8a8ff"],
			"fenster": Vector2(0.0, 0.6), "anbau": 0.0},
}

const BLUMEN := [Color("ffffff"), Color("ffc2e2"), Color("fff07a"), Color("c8e6ff"), Color("ffb3c6"), Color("e7c8ff")]

## Zeichnet Ausschnitte aus einem Atlas – einmal, nicht jedes Bild. Bewegung über die Position.
class Teile extends Node2D:
	var tex: Texture2D
	var liste: Array = []   # [Rect2 ziel, Rect2 quelle, Color farbe]

	func _draw() -> void:
		for t: Array in liste:
			draw_texture_rect_region(tex, t[0], t[1], t[2])


## Tiere, die sich jedes Bild bewegen: zeichnet sich neu, aber nur wenige kleine Bilder
class Leben extends Node2D:
	var tex: Texture2D
	var teile: Dictionary
	var art := ""
	var anzahl := 0
	var faktor := 0.2
	var bg: Node

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		bg._zeichne_leben(self)


var _daten: Dictionary = DATEN_RES.get_meta("daten")
var _thema := ""
var _linear := true
var _vp := Vector2.ZERO
var _wunder := 0.0
var _farben := {}

var _himmel: ColorRect
var _himmel_mat: ShaderMaterial
var _huegel: Array[Dictionary] = []    # je Ebene: rect, mat, deko, deko_mat, profil, ...
var _wolken: Array[Dictionary] = []    # je Tiefe: knoten, mat, faktor, wind, breite
var _fern: Array[Dictionary] = []      # ferne Landschaft: knoten, mat, faktor, start, periode, y, dunst, farben
var _fernstreifen: Array[Dictionary] = []   # Bergketten u. Ä. als Streifen hinter den Hügeln
var _drehen: Array[Node2D] = []        # Windmühlenflügel
var _leben: Array[Dictionary] = []     # Tiere: knoten, mat, farben, dunst
var _burg: Dictionary = {}
var _wiegen: Array[Node2D] = []        # Pflanzen, die sich um ihren Fuß wiegen (Seetang)
var _welt_daten := {}                  # freie Ablage für die Abschnitte der einzelnen Welten
var _test_stimmung := -1.0
var _test_wunder := false
var _test_blick := Vector2(-1.0, 0.0)
var _stufe := -1                        # Stimmungsstufe, bei der die Deko gebaut wurde
var _texturen := {}                     # geladene Bilder dieser Welt

var _flash := 0.0
var _next_flash := 6.0
var _bolt := PackedVector2Array()


## Zum Messen: "--hg-aus=himmel,wolken,huegel,deko,fern,alles" blendet Teile aus (nur Werkzeug)
var _aus: PackedStringArray = []


func _ready() -> void:
	_lade_feuer_daten()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hg-aus="):
			_aus = a.substr(9).split(",")
		# Prüf-Schalter für Bilder: feste Stimmung und Wunder-Zeit
		elif a.begins_with("--hg-stimmung="):
			_test_stimmung = a.substr(14).to_float()
		elif a == "--hg-wunder":
			_test_wunder = true
		# Blick: Anteil der Levelbreite (0 = Anfang, 1 = Ende) und Kamera-y, z. B. --hg-blick=1,0
		elif a.begins_with("--hg-blick="):
			var t := a.substr(11).split(",")
			_test_blick = Vector2(t[0].to_float(), t[1].to_float() if t.size() > 1 else -1e9)
	_linear = RenderingServer.get_current_rendering_method() != "gl_compatibility" and get_viewport().use_hdr_2d
	_vp = get_viewport_rect().size
	_baue(Game.bg_theme)


func _process(delta: float) -> void:
	if _test_stimmung >= 0.0:
		Game.bg_mood = _test_stimmung
	if _test_wunder:
		Game.bg_wonder = true
	if _test_blick.x >= 0.0 and is_instance_valid(Game.main):
		var breite: float = Game.main.level_size.x
		Game.bg_view.x = lerpf(640.0, breite - 640.0, _test_blick.x)
		if _test_blick.y > -1e8:
			Game.bg_view.y = _test_blick.y
	if Game.bg_theme != _thema:
		_baue(Game.bg_theme)
	var vp := get_viewport_rect().size
	if vp != _vp:
		_vp = vp
		_baue(_thema)
	elif _stimmungs_stufe() != _stufe:
		_baue(_thema)
	_wunder = move_toward(_wunder, 1.0 if Game.bg_wonder else 0.0, delta * 1.5)
	_gewitter(delta)
	_farben = _berechne_farben()
	_setze_himmel()
	_setze_wolken()
	_setze_huegel()
	_setze_fern()
	if has_method("_jedes_bild_" + _thema):
		call("_jedes_bild_" + _thema)
	var t: float = _farben.t
	for w in _wiegen:
		w.skew = sin(t * 0.8 + w.get_meta("phase", 0.0)) * 0.07
	if not _aus.is_empty():
		_ausblenden()


func _ausblenden() -> void:
	var alles := _aus.has("alles")
	_himmel.visible = not (alles or _aus.has("himmel"))
	for w in _wolken:
		w.knoten.visible = not (alles or _aus.has("wolken"))
	for h in _huegel:
		h.rect.visible = not (alles or _aus.has("huegel"))
		for g: Dictionary in h.deko:
			if g.knoten.is_inside_tree():
				g.knoten.visible = not (alles or _aus.has("deko"))
	for fl in _fern:
		fl.knoten.visible = not (alles or _aus.has("fern"))
	for fs in _fernstreifen:
		fs.rect.visible = not (alles or _aus.has("fern"))


func _stimmungs_stufe() -> int:
	return int(Game.bg_mood * 7.0)


# ---------------------------------------------------------------- Aufbau

func _bild(name: String) -> Texture2D:
	if not _texturen.has(name):
		var pfad := BILD % name
		_texturen[name] = load(pfad) if ResourceLoader.exists(pfad) else null
	return _texturen[name]


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("linear_raum", _linear)
	m.set_shader_parameter("struktur", STRUKTUR)
	return m


func _baue(thema: String) -> void:
	for c in get_children():
		c.queue_free()
	_huegel.clear()
	_wolken.clear()
	_fern.clear()
	_fernstreifen.clear()
	_drehen.clear()
	_leben.clear()
	_wiegen.clear()
	_welt_daten = {}
	_burg = {}
	_stufe = _stimmungs_stufe()
	if thema != _thema:
		_texturen.clear()
	_thema = thema

	_himmel = ColorRect.new()
	_himmel.size = _vp
	_himmel_mat = _material(SH_HIMMEL)
	_himmel.material = _himmel_mat
	_himmel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_himmel)

	# Wolkenbänke weit hinten, dann zwei Tiefen am Himmel
	if not _unter_wasser():
		var baenke := ["wolke_7", "wolke_8", "wolke_9"]
		var haufen := ["wolke_1", "wolke_2", "wolke_3", "wolke_4", "wolke_5", "wolke_6"]
		_neue_wolken(baenke, 6, 1.1, 1.4, 0.47, 0.06, 0.03, 3.0, 0.55, 7)
		_neue_wolken(haufen, 4, 0.45, 0.6, 0.16, 0.18, 0.08, 5.0, 0.3, 3)
		_neue_wolken(haufen, 4, 0.65, 0.95, 0.06, 0.2, 0.16, 9.0, 0.0, 11)

	if has_method("_fern_" + thema):
		call("_fern_" + thema)
	_neue_burg()
	_neue_tiere_himmel()

	for i in EBENEN.size():
		_neue_huegel(i, _streifen_name(i))
		if has_method("_deko_" + thema):
			call("_deko_" + thema, i)
	_neue_tiere_vorne()


## Bildname des Hügelstreifens i der aktuellen Welt (Wiese, solange es für die Welt noch keinen gibt)
func _streifen_name(i: int) -> String:
	var welt: Dictionary = call("_welt_" + _thema) if has_method("_welt_" + _thema) else _welt_wiese()
	var name: String = welt.huegel[i]
	if _bild(name) == null:
		name = _welt_wiese().huegel[i]
	return name


func _unter_wasser() -> bool:
	return Themes.get_palette(_thema).get("underwater", false)


## Eine Tiefe voller Wolken: n Stück, Größe, Höhe (Anteil der Bildhöhe), Parallaxe, Wind, Dunst
func _neue_wolken(namen: Array, n: int, s_min: float, s_max: float, y0: float, y_streu: float, faktor: float,
		wind: float, dunst: float, saat: int) -> void:
	var atlas := _bild("wolken")
	var info: Dictionary = _daten.get("wolken", {})
	if atlas == null or info.is_empty():
		return
	var knoten := Teile.new()
	knoten.tex = atlas
	var mat := _material(SH_WOLKE)
	mat.set_shader_parameter("atlas", atlas)
	knoten.material = mat
	var breite := _vp.x + 700.0
	var rng := RandomNumberGenerator.new()
	rng.seed = saat
	for i in n:
		var teil: Dictionary = info.teile[namen[rng.randi() % namen.size()]]
		var quelle: Rect2 = teil.rect
		var s := rng.randf_range(s_min, s_max) / float(teil.dichte)
		var groesse := quelle.size * s
		var x := (i + rng.randf_range(0.0, 0.7)) * breite / n
		var y := _vp.y * (y0 + rng.randf_range(0.0, y_streu))
		for k in 2:
			var ziel := Rect2(Vector2(x + k * breite, y) - groesse * Vector2(0.5, 0.6), groesse)
			knoten.liste.append([ziel, quelle, Color(1, 1, 1, rng.randf_range(0.85, 1.0) if k == 0 else 1.0)])
	add_child(knoten)
	_wolken.append({"knoten": knoten, "mat": mat, "faktor": faktor, "wind": wind, "breite": breite, "dunst": dunst})


func _neue_huegel(i: int, name: String) -> void:
	var tex := _bild(name)
	var prof: Dictionary = _daten.get(name, {})
	if tex == null or prof.is_empty():
		return
	var e: Dictionary = EBENEN[i]
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := _material(SH_STREIFEN)
	mat.set_shader_parameter("kanaele", tex)
	mat.set_shader_parameter("periode", prof.periode)
	mat.set_shader_parameter("welt_hoehe", prof.oben - prof.unten)
	rect.material = mat
	add_child(rect)
	var tiefste: float = (prof.hoehen as Array).min()
	_huegel.append({"rect": rect, "mat": mat, "e": e, "oben": prof.oben, "periode": prof.periode, "profil": prof,
			"tiefste": tiefste, "deko": []})


## Ein Streifen weit hinten (z. B. Bergkette), gleicher Shader wie die Hügel.
## e: faktor, start, grund (Anteil Bildhöhe), hoch (senkrechte Parallaxe), dunst, dunst_unten,
##    a, b (Farben für Farbton 0 und 1), optional leuchten_b, rand
func _neuer_fernstreifen(name: String, e: Dictionary) -> void:
	var tex := _bild(name)
	var prof: Dictionary = _daten.get(name, {})
	if tex == null or prof.is_empty():
		return
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := _material(SH_STREIFEN)
	mat.set_shader_parameter("kanaele", tex)
	mat.set_shader_parameter("periode", prof.periode)
	mat.set_shader_parameter("welt_hoehe", prof.oben - prof.unten)
	rect.material = mat
	add_child(rect)
	_fernstreifen.append({"rect": rect, "mat": mat, "e": e, "oben": prof.oben})


func _setze_fernstreifen(cam: Vector2) -> void:
	var f := _farben
	var mood: float = f.mood
	var vy := -(cam.y - 432.0) * 0.08
	for fs in _fernstreifen:
		var e: Dictionary = fs.e
		var grund: float = _vp.y * e.grund + vy * e.hoch
		var rect: ColorRect = fs.rect
		rect.position = Vector2(0.0, grund - fs.oben)
		# unten nur bis knapp unter die tiefste Kante der fernen Hügel
		var unten := grund + 120.0
		if not _huegel.is_empty():
			var e0: Dictionary = EBENEN[0]
			unten = minf(unten, _vp.y * e0.grund + vy * e0.hoch - _huegel[0].tiefste + 8.0)
		rect.size = Vector2(_vp.x, maxf(unten - rect.position.y, 4.0))
		var a: Color = (e.a as Color).lerp(Color(0.1, 0.3, 0.5), mood * 0.4).lerp(f.dunkel, mood * 0.1)
		var b: Color = (e.b as Color).lerp(Color(0.55, 0.6, 0.85), mood * 0.4)
		var mat: ShaderMaterial = fs.mat
		mat.set_shader_parameter("rect_groesse", rect.size)
		mat.set_shader_parameter("versatz", cam.x * e.faktor + e.start)
		mat.set_shader_parameter("farbe_a", _rgb(a))
		mat.set_shader_parameter("farbe_b", _rgb(b))
		mat.set_shader_parameter("sonne", _rgb(f.sonne))
		mat.set_shader_parameter("himmel", _rgb(f.himmel))
		mat.set_shader_parameter("licht", f.licht)
		mat.set_shader_parameter("rand_farbe", _rgb((f.rand as Color).lerp(b, 0.3)))
		mat.set_shader_parameter("rand_staerke", e.get("rand", 0.2))
		mat.set_shader_parameter("dunst", _rgb(f.haze))
		mat.set_shader_parameter("dunst_oben", e.dunst)
		mat.set_shader_parameter("dunst_unten", e.dunst_unten)
		mat.set_shader_parameter("dunst_hoehe", fs.oben + 60.0)
		mat.set_shader_parameter("leuchten_b", e.get("leuchten_b", 0.0))


## Höhe der Hügel-Oberkante (Spielpixel über der Grundlinie) an Stelle x des Streifens
func _profil_hoehe(prof: Dictionary, x: float) -> float:
	var hoehen: Array = prof.hoehen
	var n := hoehen.size()
	var f := fposmod(x, prof.periode) / float(prof.schritt)
	var i := int(f)
	return lerpf(hoehen[i % n], hoehen[(i + 1) % n], f - i)


## Eine Gruppe von Dingen aus einem Atlas mit eigenen Werkstoff-Farben (Shader ding.gdshader)
func _gruppe(atlas_name: String, farben: Array, toenung := Vector3(0, 0, 1), leuchten := Vector3.ZERO) -> Dictionary:
	var tex := _bild(atlas_name)
	var info: Dictionary = _daten.get(atlas_name, {})
	if tex == null or info.is_empty():
		return {}
	var knoten := Teile.new()
	knoten.tex = tex
	var mat := _material(SH_DING)
	mat.set_shader_parameter("atlas", tex)
	mat.set_shader_parameter("toenung", toenung)
	mat.set_shader_parameter("leuchten", leuchten)
	knoten.material = mat
	return {"knoten": knoten, "mat": mat, "info": info, "farben": farben}


## Ein Ding in eine Gruppe legen: Fußpunkt p (lokal), Größe s (1 = gerechnete Größe)
func _lege(g: Dictionary, name: String, p: Vector2, s: float, farbe := Color.WHITE) -> Rect2:
	var teil: Dictionary = g.info.teile[name]
	var quelle: Rect2 = teil.rect
	var gr: Vector2 = quelle.size * s / float(teil.dichte)
	var ziel := Rect2(p - gr * (teil.fuss as Vector2), gr)
	g.knoten.liste.append([ziel, quelle, farbe])
	return ziel


## Verteilt Dinge auf der Oberkante eines Hügelstreifens (eine Periode, für die Bildbreite wiederholt)
func _auf_huegel(h: Dictionary, g: Dictionary, auswahl: Array, abstand: float, skala: Vector2, chance: float,
		saat: int, farbig: Array = [], tiefer := 3.0, steil := 12.0) -> void:
	if g.is_empty():
		return
	var prof: Dictionary = h.profil
	var periode: float = prof.periode
	var rng := RandomNumberGenerator.new()
	rng.seed = saat
	var x := rng.randf() * abstand
	var wiederholen := int(ceil((_vp.x + 300.0) / periode)) + 1
	while x < periode:
		var hl := _profil_hoehe(prof, x - 5.0)
		var hr := _profil_hoehe(prof, x + 5.0)
		if rng.randf() < chance and absf(hl - hr) < steil:
			var name: String = auswahl[rng.randi() % auswahl.size()]
			var s := rng.randf_range(skala.x, skala.y)
			var farbe: Color = farbig[rng.randi() % farbig.size()] if not farbig.is_empty() else Color.WHITE
			var y := -minf(minf(hl, hr), _profil_hoehe(prof, x)) + tiefer * s
			for k in wiederholen:
				_lege(g, name, Vector2(x + k * periode, y), s, farbe)
		x += abstand * rng.randf_range(0.6, 1.4)
	add_child(g.knoten)
	h.deko.append(g)


# ---------------------------------------------------------------- Wiese

func _welt_wiese() -> Dictionary:
	return {"huegel": ["wiese_huegel_fern", "wiese_huegel_mitte", "wiese_huegel_nah"]}


## Meer am Horizont, auf dem die Filztürme stehen
func _himmel_wiese(m: ShaderMaterial) -> void:
	var f := _farben
	var sea := Color("5fc6e8").lerp(Color("2a3a7a"), f.mood * 0.6)
	m.set_shader_parameter("meer", 1.0)
	m.set_shader_parameter("meer_y", _vp.y * 0.55 + 30.0)
	m.set_shader_parameter("meer_farbe", _rgb(sea.lerp(f.haze, 0.2)))
	m.set_shader_parameter("meer_dunst", _rgb(sea.lerp(f.haze, 0.65)))
	m.set_shader_parameter("meer_versatz", Game.bg_view.x * 0.06)


func _deko_wiese(i: int) -> void:
	if _huegel.size() <= i:
		return
	var h: Dictionary = _huegel[i]
	var mood: float = Game.bg_mood
	var baeume := ["baum_1", "baum_2", "baum_3", "baum_4"]
	var holz := Color("7a4a2a")
	var apfel := Color("e8413c")
	var skala: Vector2 = [Vector2(0.5, 0.6), Vector2(0.72, 0.85), Vector2(0.95, 1.1)][i]
	if i == 0:
		# Windmühle als Blickfang auf dem höchsten fernen Hügel
		_muehle(h)
	if mood >= 0.25 and i == 0:
		var kahl := _gruppe("wiese_deko", [holz.darkened(0.3), holz, holz])
		_auf_huegel(h, kahl, ["baum_kahl_1", "baum_kahl_2", "baum_kahl_3"], 260.0, Vector2(0.5, 0.65),
				mood * 0.55, 71)
	if mood < 0.6:
		var g := _gruppe("wiese_deko", [holz, Color("4fa843"), apfel])
		_auf_huegel(h, g, baeume, [170.0, 220.0, 280.0][i], skala, [0.6, 0.5, 0.45][i] * (1.0 - mood), 10 + i)
	if i >= 1:
		var b := _gruppe("wiese_deko", [Color("4f9a3c"), Color("ffffff"), Color("ffcf3a")], Vector3(0, 1, 0))
		_auf_huegel(h, b, ["blume_1", "blume_2", "blume_3"], [0.0, 22.0, 15.0][i], skala * 0.9,
				[0.0, 0.1, 0.26][i], 20 + i, BLUMEN, 4.0, 30.0)


func _muehle(h: Dictionary) -> void:
	var g := _gruppe("wiese_fern", [Color("6b4a32"), Color("f4e6cf"), Color("d9534f")])
	if g.is_empty():
		return
	var prof: Dictionary = h.profil
	var periode: float = prof.periode
	# höchste Stelle in der Nähe des Startbilds
	var von := 700.0
	if not _burg.is_empty():
		# nicht hinter oder vor die Burg stellen
		var d := fposmod(_burg.x - von, periode)
		if d < 760.0 or d > periode - 260.0:
			von = _burg.x + 260.0
	var best := von + 200.0
	var x := von
	while x < von + 500.0:
		if _profil_hoehe(prof, x) > _profil_hoehe(prof, best):
			best = x
		x += 8.0
	var s := 1.0
	var y := -_profil_hoehe(prof, best) + 4.0
	var fl := _gruppe("wiese_fern", [Color("8a5a36"), Color("fff4e0"), Color("6b4a32")])
	var wiederholen := int(ceil((_vp.x + 300.0) / periode)) + 1
	for k in wiederholen:
		_lege(g, "muehle", Vector2(best + k * periode, y), s)
	add_child(g.knoten)
	h.deko.append(g)
	for k in wiederholen:
		var dreh := Teile.new()
		dreh.tex = fl.knoten.tex
		dreh.material = fl.mat
		dreh.position = Vector2(best + k * periode, y - 62.0 * s)
		dreh.liste.append([Rect2(Vector2(-64, -64) * s, Vector2(128, 128) * s), fl.info.teile["fluegel"].rect, Color.WHITE])
		g.knoten.add_child(dreh)
		_drehen.append(dreh)
	fl.knoten.free()
	h.deko.append({"knoten": _drehen[0], "mat": fl.mat, "farben": fl.farben, "info": fl.info})


func _fern_wiese() -> void:
	var fels := Color("e7a7c4")
	var moos := Color("9fdc8a")
	# zwei Reihen Felstürme im Meer, hinten blasser
	for reihe in 2:
		var g := _gruppe("wiese_fern", [fels.darkened(0.12), fels, moos])
		if g.is_empty():
			return
		var periode := 2048.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 300 + reihe
		var s := 0.55 if reihe == 0 else 0.8
		var x := rng.randf_range(0.0, 200.0)
		var wiederholen := int(ceil((_vp.x + 300.0) / periode)) + 1
		while x < periode:
			var name := "turm_%d" % (1 + rng.randi() % 4)
			var gs := s * rng.randf_range(0.85, 1.15)
			for k in wiederholen:
				_lege(g, name, Vector2(x + k * periode, 0.0), gs)
			x += rng.randf_range(300.0, 620.0) * s
		add_child(g.knoten)
		_fern.append({"knoten": g.knoten, "mat": g.mat, "farben": g.farben, "faktor": 0.05 if reihe == 0 else 0.1,
				"start": 300.0 if reihe == 0 else 0.0, "periode": periode, "y": 0.55 if reihe == 0 else 0.55,
				"y_plus": 38.0 if reihe == 0 else 46.0, "dunst": 0.6 if reihe == 0 else 0.4})
		g.mat.set_shader_parameter("wasser_y", _vp.y * 0.55 + 30.0)


# ---------------------------------------------------------------- Tiere und Burg

func _neues_leben(art: String, anzahl: int, farben: Array, dunst: float, toenung := Vector3.ZERO,
		leuchten := Vector3.ZERO, atlas := "tiere") -> Leben:
	var tex := _bild(atlas)
	var info: Dictionary = _daten.get(atlas, {})
	if tex == null or info.is_empty() or anzahl <= 0:
		return null
	var k := Leben.new()
	k.tex = tex
	k.teile = info.teile
	k.art = art
	k.anzahl = anzahl
	k.bg = self
	var mat := _material(SH_DING)
	mat.set_shader_parameter("atlas", tex)
	mat.set_shader_parameter("toenung", toenung)
	mat.set_shader_parameter("leuchten", leuchten)
	mat.set_shader_parameter("struktur_staerke", 0.05)
	k.material = mat
	add_child(k)
	_leben.append({"knoten": k, "mat": mat, "farben": farben, "dunst": dunst})
	return k


## Vögel oder Fledermäuse am Himmel, Drachen in der Drachenwelt
func _neue_tiere_himmel() -> void:
	var mood: float = Game.bg_mood
	if _thema == "drache":
		_neues_leben("drache", 2, [Color("3a1f5c"), Color("5a2f7a"), Color("ffb347")], 0.35, Vector3.ZERO,
				Vector3(0, 0, 2.5))
	if _unter_wasser():
		return
	if mood >= 0.45:
		_neues_leben("fledermaus", int((mood - 0.35) * 12.0), [Color("3b2450"), Color("4a2d63"), Color("ff4a4a")],
				0.1, Vector3.ZERO, Vector3(0, 0, 3.0))
	elif _thema != "vulkan" and _thema != "wasser":
		_neues_leben("vogel", 4, [Color("6f87c9"), Color("8fa6e0"), Color("ffb347")], 0.25)


## Schmetterlinge vor den Hügeln
func _neue_tiere_vorne() -> void:
	if _thema == "wiese" and Game.bg_mood < 0.4:
		_neues_leben("falter", 6, [Color("4a3a3a"), Color("ffffff"), Color("fff6e0")], 0.0, Vector3(0, 1, 0))


## Burg der Endgegner: fest mit dem fernen Hügelstreifen verbunden (gleiche Verschiebung), Fuß hinter der Hügelkante.
## Der Streifen wird erst danach gezeichnet und verdeckt den Fuß, darum kann sie nie schweben.
func _neue_burg() -> void:
	var art: Dictionary = BURGEN.get(_thema, BURGEN.wiese)
	var name := "burg_" + (_thema if BURGEN.has(_thema) else "wiese")
	var info: Dictionary = _daten.get("burgen", {})
	var tex := _bild("burgen")
	var prof: Dictionary = _daten.get(_streifen_name(0), {})
	if tex == null or info.is_empty() or prof.is_empty() or not info.teile.has(name):
		return
	var teil: Dictionary = info.teile[name]
	var knoten := Teile.new()
	knoten.tex = tex
	var mat := _material(SH_DING)
	mat.set_shader_parameter("atlas", tex)
	mat.set_shader_parameter("vier", true)
	mat.set_shader_parameter("toenung", Vector3.ZERO)
	mat.set_shader_parameter("toenung3", 1.0)
	knoten.material = mat
	# in drei senkrechten Streifen zeichnen, damit jeder Turm sein eigenes Dach bekommt
	var s := 0.9
	var quelle: Rect2 = teil.rect
	var gr: Vector2 = quelle.size * s / float(teil.dichte)
	var fuss: Vector2 = teil.fuss
	var daecher: Array = art.daecher
	var grenzen := [0.0, 0.36, 0.64, 1.0]
	for i in 3:
		var u0: float = grenzen[i]
		var u1: float = grenzen[i + 1]
		var q := Rect2(quelle.position + Vector2(quelle.size.x * u0, 0.0), Vector2(quelle.size.x * (u1 - u0), quelle.size.y))
		var z := Rect2(Vector2(gr.x * (u0 - fuss.x), -gr.y * fuss.y), Vector2(gr.x * (u1 - u0), gr.y))
		var farbe := Color(daecher[i]) if not daecher.is_empty() else Color.WHITE
		knoten.liste.append([z, q, farbe])
	add_child(knoten)
	var farben: Array = []
	for c: String in art.farben:
		farben.append(Color(c))
	_burg = {"knoten": knoten, "mat": mat, "farben": farben, "art": art, "profil": prof, "breite": gr.x,
			"x": -1.0, "einsinken": 6.0}
	_burg_platz()


## Stelle der Burg im Streifen (Streifen-x, periodisch) und wie tief ihr Fuß liegt
func _burg_platz() -> void:
	var prof: Dictionary = _burg.profil
	var periode: float = prof.periode
	var e: Dictionary = EBENEN[0]
	var ziel := periode * 0.5
	if is_instance_valid(Game.main) and Game.main.level_size.x > 0.0:
		# am Levelende (Endgegner-Arena) gut sichtbar rechts im Bild
		var ende: float = Game.main.level_size.x - 700.0
		ziel = ende * e.faktor + e.start + _vp.x * 0.66
	var halb: float = _burg.breite * 0.42
	var hindernisse := _fern_im_blick()
	var beste := ziel
	var wert := -1e9
	var x := ziel - 420.0
	while x <= ziel + 340.0:
		# niedrigste Kante unter der ganzen Grundfläche: dort steht der Fuß
		var tief := 1e9
		var u := x - halb
		while u <= x + halb:
			tief = minf(tief, _profil_hoehe(prof, u))
			u += 6.0
		var w := tief - absf(x - ziel) * 0.12
		# nicht genau vor einem Vulkan oder Kristallberg, sonst verschmelzen beide
		var bild_x := x - ziel + _vp.x * 0.66
		for h: Vector3 in hindernisse:
			w -= maxf(0.0, halb + h.y - absf(bild_x - h.x)) * h.z
		if w > wert:
			wert = w
			beste = x
			_burg.tief = tief
		x += 8.0
	_burg.x = fposmod(beste, periode)


## Große Dinge in der Ferne am Levelende: x = Mitte im Bild, y = halbe Breite, z = wie sehr sie stören
func _fern_im_blick() -> Array[Vector3]:
	var aus: Array[Vector3] = []
	if not (is_instance_valid(Game.main) and Game.main.level_size.x > 0.0):
		return aus
	var ende: float = Game.main.level_size.x - 700.0
	for f in _fern:
		if not f.has("plaetze") or f.y < 0.6:
			continue
		var weg := fposmod(ende * f.faktor + f.start, f.periode)
		for p: Array in f.plaetze:
			var teil: Dictionary = _daten[f.atlas].teile[p[0]]
			var breit: float = (teil.rect as Rect2).size.x / float(teil.dichte) * p[2] * 0.36
			for k in range(-1, 2):
				aus.append(Vector3(p[1] + k * f.periode - weg, breit, 0.9 if f.dunst < 0.3 else 0.35))
	return aus


func _setze_burg(cam: Vector2) -> void:
	if _burg.is_empty():
		return
	var k: Node2D = _burg.knoten
	k.visible = Game.bg_boss or _thema == "drache" or _thema == "finale"
	if not k.visible:
		return
	var e: Dictionary = EBENEN[0]
	var vy := -(cam.y - 432.0) * 0.08
	var grund: float = _vp.y * e.grund + vy * e.hoch
	var versatz: float = cam.x * e.faktor + e.start
	var periode: float = _burg.profil.periode
	var b: float = _burg.breite
	var x := fposmod(_burg.x - versatz + b, periode) - b
	k.position = Vector2(x, grund - _burg.tief + _burg.einsinken)
	k.visible = x < _vp.x + b and (_aus.is_empty() or not (_aus.has("alles") or _aus.has("fern")))
	var art: Dictionary = _burg.art
	var mood: float = _farben.mood
	var nacht := clampf(mood * 1.4, 0.0, 1.0)
	_setze_ding_licht(_burg.mat, _burg.farben, e.dunst + 0.04)
	_burg.mat.set_shader_parameter("leuchten", Vector3(lerpf(art.fenster.x, art.fenster.y, nacht), 0.0, art.anbau))


func _zeichne_leben(k: Leben) -> void:
	if has_method("_zeichne_" + k.art):
		call("_zeichne_" + k.art, k)
		return
	var t: float = _farben.get("t", 0.0)
	var cam: Vector2 = Game.bg_view
	var vp := _vp
	for i in k.anzahl:
		var p := Vector2.ZERO
		var phase := 0.0
		var s := 1.0
		var farbe := Color.WHITE
		match k.art:
			"vogel":
				p = Vector2(fposmod(i * 410.0 + t * (45.0 + i * 5.0) - cam.x * 0.2, vp.x + 100.0) - 50.0,
						160.0 + float((i * 67) % 120) + sin(t * 1.5 + i) * 15.0)
				phase = t * 8.0 + i
				s = 1.0 + 0.15 * (i % 2)
			"fledermaus":
				p = Vector2(fposmod(i * 311.0 + t * (60.0 + i * 7.0) - cam.x * 0.2, vp.x + 100.0) - 50.0,
						120.0 + float((i * 97) % 200) + sin(t * 2.0 + i) * 20.0)
				phase = t * 14.0 + i
				s = 0.75
			"falter":
				p = Vector2(fposmod(i * 233.0 + t * (25.0 + i * 4.0) - cam.x * 0.5, vp.x + 100.0) - 50.0,
						vp.y * 0.72 + sin(t * 1.7 + i * 2.0) * 40.0 + float((i * 37) % 60))
				phase = t * 16.0 + i
				s = 1.35
				farbe = Color.from_hsv(float(i) / 6.0, 0.55, 1.0)
			"drache":
				p = Vector2(fposmod(i * 700.0 + t * (40.0 + i * 15.0) - cam.x * 0.05, vp.x + 400.0) - 200.0,
						140.0 + i * 70.0 + sin(t * 0.8 + i) * 20.0)
				phase = t * 4.0 + i
				s = 0.7 + i * 0.25
		# drei Flügelstellungen: oben, Mitte, unten, Mitte ...
		var z := sin(phase)
		var bild := 1 if absf(z) < 0.5 else (0 if z > 0.0 else 2)
		var teil: Dictionary = k.teile.get("%s_%d" % [k.art, bild + 1], {})
		if teil.is_empty():
			continue
		var quelle: Rect2 = teil.rect
		var g: Vector2 = quelle.size * s / float(teil.dichte)
		k.draw_texture_rect_region(k.tex, Rect2(p - g * 0.5, g), quelle, farbe)


# ---------------------------------------------------------------- Farben je Welt, Stimmung und Wunder-Zeit

func _berechne_farben() -> Dictionary:
	var pal: Dictionary = Themes.get_palette(_thema)
	var mood: float = Game.bg_mood
	var t := Time.get_ticks_msec() / 1000.0
	var top: Color = (pal.sky_top as Color).lerp(pal.dark_top, mood)
	var bottom: Color = (pal.sky_bottom as Color).lerp(pal.dark_bottom, mood)
	if _wunder > 0.0:
		var hue := fmod(t * 0.25, 1.0)
		top = top.lerp(Color.from_hsv(hue, 0.55, 0.95), _wunder)
		bottom = bottom.lerp(Color.from_hsv(fmod(hue + 0.33, 1.0), 0.35, 1.0), _wunder)
	var mid := top.lerp(bottom, 0.55)
	var haze := bottom.lerp(Color.WHITE, 0.32 * (1.0 - mood * 0.6))
	var glow := bottom.lerp(Color(1.0, 0.97, 0.88), 0.45 * (1.0 - mood * 0.7))
	var moon := clampf(mood * 1.3 - 0.2, 0.0, 1.0)
	# Licht auf den Formen: tagsüber warmweiß, abends rosa-orange; Schatten kühl-violett
	var sonne := Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.6, 0.52), smoothstep(0.1, 0.9, mood))
	sonne = sonne.lerp(pal.sun, 0.2)
	var himmel_licht := Color(0.6, 0.72, 1.0).lerp(top, 0.25).lerp(Color(0.48, 0.36, 0.86), mood * 0.8)
	var f := {
		"pal": pal, "mood": mood, "t": t, "top": top, "bottom": bottom, "mid": mid, "haze": haze, "glow": glow,
		"moon": moon, "sun_col": (pal.sun as Color).lerp(Color(1.0, 0.42, 0.4), moon),
		"sonne": sonne, "himmel": himmel_licht, "licht": lerpf(1.15, 0.72, mood),
		"rand": Color(1.0, 0.97, 0.86).lerp(Color(1.0, 0.7, 0.8), mood),
		"dunkel": Color(0.18, 0.08, 0.28),
	}
	if has_method("_farben_" + _thema):
		call("_farben_" + _thema, f)
	return f


func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


# ---------------------------------------------------------------- Pro Bild: nur Werte setzen

func _setze_himmel() -> void:
	var f := _farben
	var m := _himmel_mat
	var mood: float = f.mood
	_himmel.size = _vp
	m.set_shader_parameter("groesse", _vp)
	m.set_shader_parameter("farbe_oben", _rgb(f.top))
	m.set_shader_parameter("farbe_mitte", _rgb(f.mid))
	m.set_shader_parameter("farbe_glanz", _rgb(f.glow))
	m.set_shader_parameter("farbe_unten", _rgb(f.bottom))
	m.set_shader_parameter("sonne_pos", Vector2(_vp.x - 170.0, 120.0))
	m.set_shader_parameter("sonne_farbe", _rgb(f.sun_col))
	m.set_shader_parameter("mond", f.moon)
	m.set_shader_parameter("strahlen", clampf(1.0 - f.moon * 1.6, 0.0, 1.0))
	m.set_shader_parameter("sterne", clampf((mood - 0.35) * 1.8, 0.0, 1.0) * (1.0 - _wunder))
	m.set_shader_parameter("sterne_wunder", _wunder)
	var cam: Vector2 = Game.bg_view
	m.set_shader_parameter("sterne_versatz", cam.x * 0.02)
	m.set_shader_parameter("meer", 0.0)
	m.set_shader_parameter("nordlicht", 0.0)
	m.set_shader_parameter("regenbogen", 0.0)
	if has_method("_himmel_" + _thema):
		call("_himmel_" + _thema, m)
	# Blitz
	m.set_shader_parameter("blitz", 1.0 if _flash > 0.15 else 0.0)
	m.set_shader_parameter("blitz_hell", _flash)
	if _flash > 0.0:
		m.set_shader_parameter("blitz_pkt", _bolt)
		m.set_shader_parameter("blitz_anzahl", _bolt.size())


func _setze_wolken() -> void:
	var f := _farben
	var cam: Vector2 = Game.bg_view
	var mood: float = f.mood
	var pal: Dictionary = f.pal
	var weiss: Color = (pal.cloud as Color)
	var licht := weiss.lerp(Color(0.62, 0.48, 0.78), mood * 0.8)
	licht = Color(licht.lerp(f.top, 1.0 - weiss.a), 1.0)
	licht = licht.lerp(f.sonne, 0.15)
	var schatten := Color(0.6, 0.6, 0.9).lerp(f.top, 0.3).lerp(licht, 0.15).lerp(Color(0.32, 0.22, 0.55), mood * 0.5)
	for w in _wolken:
		var mat: ShaderMaterial = w.mat
		mat.set_shader_parameter("licht_farbe", _rgb(licht))
		mat.set_shader_parameter("schatten_farbe", _rgb(schatten))
		mat.set_shader_parameter("rand_farbe", _rgb(f.glow.lerp(Color.WHITE, 0.4)))
		mat.set_shader_parameter("dunst", _rgb(f.haze))
		mat.set_shader_parameter("dunst_menge", w.dunst)
		mat.set_shader_parameter("sonne_pos", Vector2(_vp.x - 170.0, 120.0))
		mat.set_shader_parameter("sonne_farbe", _rgb(f.sun_col))
		var x: float = cam.x * w.faktor - f.t * (w.wind + mood * w.wind * 1.5)
		(w.knoten as Node2D).position.x = -fposmod(x, w.breite) - 250.0


func _setze_huegel() -> void:
	var f := _farben
	var cam: Vector2 = Game.bg_view
	var mood: float = f.mood
	var pal: Dictionary = f.pal
	var vy := -(cam.y - 432.0) * 0.08
	var hf: Color = pal.hill_far
	var hn: Color = pal.hill_near
	for j in _huegel.size():
		var h: Dictionary = _huegel[j]
		var e: Dictionary = h.e
		var grund: float = _vp.y * e.grund + vy * e.hoch
		var rect: ColorRect = h.rect
		rect.position = Vector2(0.0, grund - h.oben)
		# unten abschneiden, wo die nächste Ebene sicher alles verdeckt (spart Füllrate)
		var unten := _vp.y + 2.0
		if j + 1 < _huegel.size():
			var n: Dictionary = _huegel[j + 1]
			var en: Dictionary = n.e
			unten = minf(unten, _vp.y * en.grund + vy * en.hoch - n.tiefste + 8.0)
		rect.size = Vector2(_vp.x, maxf(unten - rect.position.y, 4.0))
		var mat: ShaderMaterial = h.mat
		# abends kühler und blaugrüner statt bräunlich (bunt bleiben, nicht grau)
		var a: Color = hf.lerp(hn, e.mix).lerp(Color(0.1, 0.42, 0.55), mood * 0.55).lerp(f.dunkel, mood * 0.1)
		var b: Color = a.lerp(hf, 0.45).lightened(0.12)
		if has_method("_huegel_farben_" + _thema):
			var ab: Array = call("_huegel_farben_" + _thema, j)
			a = ab[0]
			b = ab[1]
		mat.set_shader_parameter("rect_groesse", rect.size)
		mat.set_shader_parameter("versatz", cam.x * e.faktor + e.start)
		mat.set_shader_parameter("farbe_a", _rgb(a))
		mat.set_shader_parameter("farbe_b", _rgb(b))
		mat.set_shader_parameter("sonne", _rgb(f.sonne))
		mat.set_shader_parameter("himmel", _rgb(f.himmel))
		mat.set_shader_parameter("licht", f.licht)
		mat.set_shader_parameter("rand_farbe", _rgb((f.rand as Color).lerp(b.lightened(0.3), 0.35)))
		mat.set_shader_parameter("rand_staerke", e.rand)
		mat.set_shader_parameter("dunst", _rgb(f.haze))
		mat.set_shader_parameter("dunst_oben", e.dunst)
		mat.set_shader_parameter("dunst_unten", e.dunst_unten)
		var versatz: float = cam.x * e.faktor + e.start
		for g: Dictionary in h.deko:
			var k: Node2D = g.knoten
			if k.get_parent() == self:
				k.position = Vector2(-fposmod(versatz, h.periode), grund)
			_setze_ding_licht(g.mat, g.farben, e.dunst + 0.02)


## Licht, Dunst und Werkstoff-Farben (mit Stimmung abgedunkelt) für eine Ding-Gruppe
func _setze_ding_licht(mat: ShaderMaterial, farben: Array, dunst: float) -> void:
	var f := _farben
	var mood: float = f.mood
	for j in farben.size():
		mat.set_shader_parameter("werk%d" % j, _rgb((farben[j] as Color).lerp(f.dunkel, mood * 0.3)))
	mat.set_shader_parameter("sonne", _rgb(f.sonne))
	mat.set_shader_parameter("himmel", _rgb(f.himmel))
	mat.set_shader_parameter("licht", f.licht)
	mat.set_shader_parameter("rand_farbe", _rgb(f.rand))
	mat.set_shader_parameter("dunst", _rgb(f.haze))
	mat.set_shader_parameter("dunst_menge", dunst)


func _setze_fern() -> void:
	var cam: Vector2 = Game.bg_view
	for fl in _fern:
		var k: Node2D = fl.knoten
		k.position = Vector2(-fposmod(cam.x * fl.faktor + fl.start, fl.periode), _vp.y * fl.y + fl.y_plus)
		_setze_ding_licht(fl.mat, fl.farben, fl.dunst)
	var t: float = _farben.t
	for d in _drehen:
		d.rotation = t * 0.5
	for l in _leben:
		_setze_ding_licht(l.mat, l.farben, l.dunst)
	_setze_fernstreifen(cam)
	_setze_burg(cam)


# ---------------------------------------------------------------- Schnee

func _welt_schnee() -> Dictionary:
	return {"huegel": ["schnee_huegel_fern", "schnee_huegel_mitte", "schnee_huegel_nah"]}


## Schneeberge mit Kappen in der Ferne; Blickfang ist das Nordlicht (am Tag zart, abends kräftig)
func _fern_schnee() -> void:
	_neuer_fernstreifen("schnee_berge", {"faktor": 0.07, "start": 500.0, "grund": 0.57, "hoch": 0.45,
			"dunst": 0.5, "dunst_unten": 0.66, "a": Color("8394cc"), "b": Color("f7faff"), "rand": 0.3})


func _himmel_schnee(m: ShaderMaterial) -> void:
	m.set_shader_parameter("nordlicht", 0.55 + 0.45 * clampf(_farben.mood * 2.0, 0.0, 1.0))
	m.set_shader_parameter("nordlicht_versatz", Game.bg_view.x * 0.01)


func _deko_schnee(i: int) -> void:
	if _huegel.size() <= i:
		return
	var h: Dictionary = _huegel[i]
	var mood: float = Game.bg_mood
	var skala: Vector2 = [Vector2(0.5, 0.62), Vector2(0.72, 0.88), Vector2(0.95, 1.15)][i]
	if mood >= 0.25 and i == 0:
		var holz := Color("6a4a3a")
		var kahl := _gruppe("wiese_deko", [holz.darkened(0.3), holz, holz])
		_auf_huegel(h, kahl, ["baum_kahl_1", "baum_kahl_2", "baum_kahl_3"], 300.0, Vector2(0.5, 0.65),
				mood * 0.5, 81)
	var g := _gruppe("schnee_deko", [Color("7a4a2a"), Color("3f8f72"), Color("f7faff")], Vector3.ZERO)
	_auf_huegel(h, g, ["tanne_1", "tanne_2", "tanne_3"], [110.0, 150.0, 200.0][i], skala, [0.8, 0.6, 0.5][i],
			30 + i, [], 4.0, 16.0)
	if i == 1:
		# nur klein und dunstig in der Mitte, damit sie niemand mit dem Schneemann-Gegner verwechselt
		var sm := _gruppe("schnee_deko", [Color("ff7a3a"), Color("f7faff"), Color("3a3350")], Vector3.ZERO)
		_auf_huegel(h, sm, ["schneemann"], 600.0, skala * 0.8, 0.3, 41, [], 3.0, 10.0)


# ---------------------------------------------------------------- Wasser

func _welt_wasser() -> Dictionary:
	return {"huegel": ["wasser_huegel_fern", "wasser_huegel_mitte", "wasser_huegel_nah"]}


## Unter Wasser: kühles Licht von oben, blaugrüner Tiefendunst
func _farben_wasser(f: Dictionary) -> void:
	var mood: float = f.mood
	f.haze = (f.top as Color).lerp(f.bottom, 0.42).lerp(Color("2f8fb0"), 0.3)
	f.sonne = Color(1.0, 0.98, 0.9).lerp(Color(0.6, 0.72, 1.0), mood)
	f.himmel = Color(0.25, 0.5, 0.8).lerp(Color(0.25, 0.2, 0.6), mood * 0.7)
	f.licht = lerpf(1.1, 0.75, mood)
	f.rand = Color(0.8, 1.0, 1.0)


## Ferne blau, Mitte meergrüner Sand, vorne warmer Sand; abends tiefblau
func _huegel_farben_wasser(j: int) -> Array:
	var mood: float = _farben.mood
	var a: Color = [Color("3a7fa6"), Color("5f9aa0"), Color("d6a764")][j]
	var b: Color = [Color("5b9cc0"), Color("8fc0b4"), Color("f2d088")][j]
	# abends tiefblau, der Sand vorne nur leicht türkis, damit er nicht grau wird
	var tief: Color = [Color(0.12, 0.26, 0.52), Color(0.12, 0.3, 0.52), Color(0.36, 0.62, 0.66)][j]
	return [a.lerp(tief, mood * 0.5), b.lerp(tief, mood * 0.45)]


func _himmel_wasser(m: ShaderMaterial) -> void:
	m.set_shader_parameter("wasser", 1.0)
	m.set_shader_parameter("wasser_licht", _rgb(Color(0.8, 1.0, 0.95).lerp(Color(0.6, 0.7, 1.0), _farben.mood)))
	m.set_shader_parameter("wasser_versatz", Game.bg_view.x * 0.05)
	m.set_shader_parameter("sonne_pos", Vector2(-10000.0, -10000.0))
	m.set_shader_parameter("strahlen", 0.0)
	m.set_shader_parameter("sterne", 0.0)


## Ferne Felsriffe, davor zieht langsam ein Wal (Blickfang); bei düsterer Stimmung leuchtende Quallen
func _fern_wasser() -> void:
	_neuer_fernstreifen("wasser_riff", {"faktor": 0.07, "start": 300.0, "grund": 0.58, "hoch": 0.45,
			"dunst": 0.58, "dunst_unten": 0.72, "a": Color("3b7fa3"), "b": Color("6aa9bf"), "rand": 0.15})
	# keine Quallen im Hintergrund: Quallen sind in der Wasserwelt Gegner
	_neues_leben("wal", 1, [Color("2a2440"), Color("5b7fc4"), Color("e3ecf7")], 0.42, Vector3.ZERO, Vector3.ZERO,
			"wasser_tiere")


func _deko_wasser(i: int) -> void:
	if _huegel.size() <= i:
		return
	var h: Dictionary = _huegel[i]
	var skala: Vector2 = [Vector2(0.5, 0.62), Vector2(0.72, 0.88), Vector2(0.95, 1.1)][i]
	_seetang(h, i, skala)
	var bunt := [Color("ff8aa0"), Color("ffa860"), Color("c58cff"), Color("ffd86a"), Color("7fe0d8")]
	var k := _gruppe("wasser_deko", [Color("e8d8c0"), Color("ffffff"), Color("fff4e0")], Vector3(0, 1, 0))
	_auf_huegel(h, k, ["koralle_1", "koralle_2", "koralle_3"], [120.0, 150.0, 190.0][i], skala,
			[0.6, 0.55, 0.5][i], 60 + i, bunt, 3.0, 14.0)
	var r := _gruppe("wasser_deko", [Color("c08a60"), Color("ffffff"), Color("ffe6b0")], Vector3(0, 1, 1))
	_auf_huegel(h, r, ["hirnkoralle", "faecher"], [200.0, 240.0, 300.0][i], skala, 0.6, 70 + i, bunt, 3.0, 12.0)
	if i == 0:
		# Lichtbahnen liegen vor der fernen Landschaft, Fische schwimmen dazwischen
		var lb := ColorRect.new()
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lb.size = _vp
		lb.material = _material(SH_LICHTBAHNEN)
		add_child(lb)
		_welt_daten.lichtbahnen = lb
		var f := _neues_leben("fisch", 10, [Color("ffffff"), Color("ffffff"), Color("2a2440")], 0.18,
				Vector3(1, 1, 0), Vector3.ZERO, "wasser_tiere")
		if f != null:
			f.faktor = 0.15
	elif i == 1:
		var f := _neues_leben("fisch", 5, [Color("ffffff"), Color("ffffff"), Color("2a2440")], 0.14,
				Vector3(1, 1, 0), Vector3.ZERO, "wasser_tiere")
		if f != null:
			f.faktor = 0.32


## Seetang einzeln anlegen, damit jeder sich um seinen eigenen Fuß wiegt
func _seetang(h: Dictionary, i: int, skala: Vector2) -> void:
	var g := _gruppe("wasser_deko", [Color("4f7a3a"), Color("74b04e"), Color("e0c860")], Vector3.ZERO)
	if g.is_empty():
		return
	var prof: Dictionary = h.profil
	var periode: float = prof.periode
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + i
	var abstand: float = [90.0, 120.0, 160.0][i]
	var x := rng.randf() * abstand
	var wiederholen := int(ceil((_vp.x + 300.0) / periode)) + 1
	while x < periode:
		var hl := _profil_hoehe(prof, x - 4.0)
		var hr := _profil_hoehe(prof, x + 4.0)
		if rng.randf() < 0.55 and absf(hl - hr) < 14.0:
			var name := "seetang_%d" % (1 + rng.randi() % 2)
			var s := rng.randf_range(skala.x, skala.y)
			var y := -minf(minf(hl, hr), _profil_hoehe(prof, x)) + 4.0 * s
			for k in wiederholen:
				var t := Teile.new()
				t.tex = g.knoten.tex
				t.use_parent_material = true
				t.position = Vector2(x + k * periode, y)
				t.set_meta("phase", x * 0.013 + i)
				_lege({"info": g.info, "knoten": t}, name, Vector2.ZERO, s)
				g.knoten.add_child(t)
				_wiegen.append(t)
		x += abstand * rng.randf_range(0.5, 1.5)
	add_child(g.knoten)
	h.deko.append(g)


func _jedes_bild_wasser() -> void:
	var f := _farben
	for j in _huegel.size():
		var mat: ShaderMaterial = _huegel[j].mat
		mat.set_shader_parameter("kaustik", [0.0, 0.45, 0.6][j])
		mat.set_shader_parameter("kaustik_farbe", _rgb(Color(0.85, 1.0, 0.95).lerp(Color(0.6, 0.7, 1.0), f.mood)))
	var lb: ColorRect = _welt_daten.get("lichtbahnen")
	if lb != null:
		var m: ShaderMaterial = lb.material
		lb.size = _vp
		m.set_shader_parameter("groesse", _vp)
		m.set_shader_parameter("versatz", Game.bg_view.x * 0.05)
		m.set_shader_parameter("farbe", _rgb(Color(0.8, 1.0, 0.95).lerp(Color(0.6, 0.7, 1.0), f.mood)))


## Fischschwärme: je fünf Fische, abwechselnd nach rechts und links
func _zeichne_fisch(k: Leben) -> void:
	var t: float = _farben.get("t", 0.0)
	var cam: Vector2 = Game.bg_view
	var bunt := [Color("ff8a2a"), Color("ffd030"), Color("ff6aa0"), Color("40e0d0")]
	for i in k.anzahl:
		var schwarm := i / 5
		var j := i % 5
		var richtung := 1.0 if (schwarm + int(k.faktor * 10.0)) % 2 == 0 else -1.0
		var tempo := 28.0 + schwarm * 7.0
		var breite := _vp.x + 300.0
		var cx := fposmod(schwarm * 517.0 + richtung * t * tempo - cam.x * k.faktor, breite) - 150.0
		var cy := _vp.y * (0.3 + 0.14 * schwarm + k.faktor * 0.5) + sin(t * 0.5 + schwarm) * 18.0
		var p := Vector2(cx, cy) + Vector2(sin(j * 2.3) * 34.0 + cos(t * 0.9 + j) * 6.0,
				cos(j * 1.7) * 18.0 + sin(t * 1.3 + j * 2.0) * 5.0)
		var teil: Dictionary = k.teile.get("fisch_%d" % (1 if sin(t * 9.0 + i * 1.7) > 0.0 else 2), {})
		if teil.is_empty():
			continue
		var quelle: Rect2 = teil.rect
		var g: Vector2 = quelle.size * (0.7 + 0.1 * (j % 3)) * (0.8 + k.faktor) / float(teil.dichte)
		k.draw_set_transform(p, 0.0, Vector2(richtung, 1.0))
		k.draw_texture_rect_region(k.tex, Rect2(-g * 0.5, g), quelle, bunt[(schwarm + int(k.faktor * 10.0)) % 4])
	k.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Der Wal zieht langsam durch die Ferne
func _zeichne_wal(k: Leben) -> void:
	var t: float = _farben.get("t", 0.0)
	var teil: Dictionary = k.teile.get("wal", {})
	if teil.is_empty():
		return
	var x := fposmod(t * 14.0 - Game.bg_view.x * 0.03 + 1100.0, _vp.x + 800.0) - 400.0
	var p := Vector2(x, _vp.y * 0.26 + sin(t * 0.25) * 12.0)
	var quelle: Rect2 = teil.rect
	var g: Vector2 = quelle.size * 1.1 / float(teil.dichte)
	k.draw_set_transform(p, sin(t * 0.25 + 1.2) * 0.03, Vector2.ONE)
	k.draw_texture_rect_region(k.tex, Rect2(-g * 0.5, g), quelle)
	k.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- Wolken

const PASTELL := [Color("ffb3d9"), Color("8ec5ff"), Color("c9a2ff"), Color("9ff0d0"), Color("ffd890")]


func _welt_wolken() -> Dictionary:
	return {"huegel": ["wolkenland_huegel_fern", "wolkenland_huegel_mitte", "wolkenland_huegel_nah"]}


## Wolkenhügel weiß bis flieder, abends rosa-violett
func _huegel_farben_wolken(j: int) -> Array:
	var mood: float = _farben.mood
	# vorne etwas fliederfarben, damit sich die weißen Wolken-Plattformen davon abheben
	var a: Color = [Color("bfaef2"), Color("d6cbfb"), Color("d7c8fa")][j]
	var b: Color = [Color("efe8ff"), Color("fbf8ff"), Color("efe6ff")][j]
	return [a.lerp(Color(0.55, 0.42, 0.8), mood * 0.45), b.lerp(Color(0.95, 0.75, 0.9), mood * 0.4)]


## Regenbogen als Blickfang, gegenüber der Sonne; verblasst bei düsterer Stimmung
func _himmel_wolken(m: ShaderMaterial) -> void:
	var cam: Vector2 = Game.bg_view
	var vy := -(cam.y - 432.0) * 0.08
	var staerke := 0.85 * clampf(1.0 - (_farben.mood - 0.3) * 1.6, 0.0, 1.0) * (1.0 - _wunder * 0.5)
	m.set_shader_parameter("regenbogen", staerke)
	m.set_shader_parameter("regenbogen_pos", Vector2(_vp.x * 0.34 - cam.x * 0.012, _vp.y * 0.8 + vy * 0.4))
	m.set_shader_parameter("regenbogen_r", 380.0)


## Schwebende Inseln in zwei Tiefen und Heißluftballone in der Ferne
func _fern_wolken() -> void:
	var fels := [Color("a8869e"), Color("8fdc8a"), Color("ffffff")]
	var fern := _neues_leben("insel", 3, fels, 0.5, Vector3(0, 0, 1), Vector3.ZERO, "wolkenland_deko")
	if fern != null:
		fern.faktor = 0.04
		fern.set_meta("skala", 0.62)
	var ballon := _neues_leben("ballon", 3, [Color("a0703c"), Color("ffffff"), Color("fff6ec")], 0.4,
			Vector3(0, 1, 0), Vector3.ZERO, "wolkenland_deko")
	if ballon != null:
		ballon.faktor = 0.06
		ballon.set_meta("skala", 0.6)
	var nah := _neues_leben("insel", 2, fels, 0.36, Vector3(0, 0, 1), Vector3.ZERO, "wolkenland_deko")
	if nah != null:
		nah.faktor = 0.09
		nah.set_meta("skala", 0.95)


## Zuckerwatte-Bäume (Wiesen-Bäume in Pastell, Äpfel als kleine Lichter); näher ziehen zwei größere Ballone
func _deko_wolken(i: int) -> void:
	if _huegel.size() <= i:
		return
	var h: Dictionary = _huegel[i]
	var skala: Vector2 = [Vector2(0.5, 0.6), Vector2(0.72, 0.85), Vector2(0.95, 1.1)][i]
	var g := _gruppe("wiese_deko", [Color("f2e8ff"), Color("ffffff"), Color("fff0b0")], Vector3(0, 1, 0),
			Vector3(0, 0, 0.6))
	_auf_huegel(h, g, ["baum_1", "baum_2", "baum_3", "baum_4"], [200.0, 260.0, 330.0][i], skala,
			[0.4, 0.32, 0.25][i], 80 + i, PASTELL)
	if i == 0:
		var b := _neues_leben("ballon", 2, [Color("a0703c"), Color("ffffff"), Color("fff6ec")], 0.3,
				Vector3(0, 1, 0), Vector3.ZERO, "wolkenland_deko")
		if b != null:
			b.faktor = 0.16
			b.set_meta("skala", 0.85)


func _zeichne_insel(k: Leben) -> void:
	var t: float = _farben.get("t", 0.0)
	var cam: Vector2 = Game.bg_view
	var vy := -(cam.y - 432.0) * 0.08
	var skala: float = k.get_meta("skala", 1.0)
	var weite := _vp.x + 500.0
	for i in k.anzahl:
		var teil: Dictionary = k.teile.get("insel_%d" % ((i + int(k.faktor * 100.0)) % 3 + 1), {})
		if teil.is_empty():
			continue
		var x := fposmod(i * 640.0 + k.faktor * 4000.0 - cam.x * k.faktor, weite) - 250.0
		# oben im Himmel bleiben, weg von Plattformen und Münzen
		var y := _vp.y * (0.17 + 0.07 * ((i * 2 + int(k.faktor * 100.0)) % 3)) + vy * 0.5 + sin(t * 0.4 + i * 1.9) * 6.0
		var quelle: Rect2 = teil.rect
		var g: Vector2 = quelle.size * skala / float(teil.dichte)
		k.draw_texture_rect_region(k.tex, Rect2(Vector2(x, y) - g * 0.5, g), quelle,
				PASTELL[(i + int(k.faktor * 100.0)) % PASTELL.size()])


func _zeichne_ballon(k: Leben) -> void:
	var t: float = _farben.get("t", 0.0)
	var cam: Vector2 = Game.bg_view
	var vy := -(cam.y - 432.0) * 0.08
	var skala: float = k.get_meta("skala", 1.0)
	var bunt := [Color("ff7a8a"), Color("ffc857"), Color("7ab8ff"), Color("9be38a"), Color("c99bff")]
	var weite := _vp.x + 400.0
	for i in k.anzahl:
		var n := i + int(k.faktor * 100.0)
		var teil: Dictionary = k.teile.get("ballon_%d" % (n % 2 + 1), {})
		if teil.is_empty():
			continue
		var x := fposmod(n * 457.0 + t * (5.0 + (n % 3) * 2.0) - cam.x * k.faktor, weite) - 200.0
		var y := _vp.y * (0.11 + 0.07 * (n % 3)) + vy * 0.6 + sin(t * 0.3 + n * 2.1) * 12.0
		var quelle: Rect2 = teil.rect
		var g: Vector2 = quelle.size * skala * (0.9 + 0.1 * (n % 3)) / float(teil.dichte)
		k.draw_set_transform(Vector2(x, y), sin(t * 0.7 + n) * 0.04, Vector2.ONE)
		k.draw_texture_rect_region(k.tex, Rect2(-g * 0.5, g), quelle, bunt[n % bunt.size()])
	k.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- Gewitter

func _gewitter(delta: float) -> void:
	var mood: float = Game.bg_mood
	var stormy: bool = is_instance_valid(Game.main) and not Themes.get_palette(_thema).get("underwater", false) \
			and (mood >= 0.7 or (Game.bg_boss and mood >= 0.5))
	if stormy:
		_next_flash -= delta
		if _next_flash <= 0.0:
			_next_flash = randf_range(5.0, 10.0)
			_flash = 0.35
			_make_bolt()
			Sfx.play("thunder", randf_range(0.8, 1.1), -6.0)
	_flash = maxf(0.0, _flash - delta)


func _make_bolt() -> void:
	var x := randf_range(_vp.x * 0.15, _vp.x * 0.85)
	var y := 0.0
	_bolt = PackedVector2Array([Vector2(x, y)])
	while y < _vp.y * 0.55 and _bolt.size() < 16:
		y += randf_range(25, 55)
		x += randf_range(-35, 35)
		_bolt.append(Vector2(x, y))


# ================================================================ Vulkan, Drachenwelt, Finale
# Eigene Bilder (backen_feuer.sh) und Daten; die Hügel nutzen streifen_feuer.gdshader mit Zierstoff
# (Glut, Kristall, Sahne) statt der einfachen zwei Farben.

const SH_STREIFEN_FEUER := preload("res://shaders/hintergrund/streifen_feuer.gdshader")
const SH_RAUCH := preload("res://shaders/hintergrund/rauch.gdshader")
const DATEN_FEUER := "res://art/hintergrund/daten_feuer.tres"

var _schweben: Array[Dictionary] = []   # Einträge aus _fern, die auf und ab schweben: fern, y, weite, tempo, phase


func _lade_feuer_daten() -> void:
	if ResourceLoader.exists(DATEN_FEUER):
		_daten = _daten.duplicate()
		_daten.merge(load(DATEN_FEUER).get_meta("daten"))


## Hügelstreifen i umfärben. o: a, b (Stein), zier (Farbe), leuchten, tal (Glut unten), tal_staerke, fluss, glanz
func _feuer_huegel(i: int, o: Dictionary) -> void:
	var mat: ShaderMaterial = _huegel[i].mat
	mat.shader = SH_STREIFEN_FEUER
	var f := _berechne_farben()
	for k: String in o:
		var v: Variant = o[k]
		if v is Color:
			v = _rgb((v as Color).lerp(f.dunkel, f.mood * (0.12 if k in ["zier", "tal"] else 0.25)))
		mat.set_shader_parameter(k, v)


## Eine Reihe Dinge weit hinten. plaetze: [Name, x, Größe, Farbe?]; y = Anteil der Bildhöhe
func _feuer_reihe(atlas: String, farben: Array, plaetze: Array, faktor: float, start: float, y: float, dunst: float,
		leuchten := Vector3.ZERO, leuchten3 := 0.0, toenung := Vector3.ZERO) -> Dictionary:
	var g := _gruppe(atlas, farben, toenung, leuchten)
	if g.is_empty():
		return {}
	g.mat.set_shader_parameter("vier", true)
	g.mat.set_shader_parameter("leuchten3", leuchten3)
	var periode := 2048.0
	var wiederholen := int(ceil((_vp.x + 500.0) / periode)) + 1
	for p: Array in plaetze:
		for k in range(-1, wiederholen):
			_lege(g, p[0], Vector2(p[1] + k * periode, 0.0), p[2], p[3] if p.size() > 3 else Color.WHITE)
	add_child(g.knoten)
	var fern := {"knoten": g.knoten, "mat": g.mat, "farben": g.farben, "faktor": faktor, "start": start,
			"periode": periode, "y": y, "y_plus": 0.0, "dunst": dunst, "plaetze": plaetze, "atlas": atlas}
	_fern.append(fern)
	return fern


## Dinge auf einem Hügelstreifen mit vier Werkstoffen
func _feuer_deko(i: int, atlas: String, farben: Array, namen: Array, abstand: float, skala: Vector2, chance: float,
		saat: int, leuchten := Vector3.ZERO, leuchten3 := 0.0, toenung := Vector3.ZERO, bunt: Array = [], fuss := 16.0) -> void:
	var g := _gruppe(atlas, farben, toenung, leuchten)
	if g.is_empty():
		return
	g.mat.set_shader_parameter("vier", true)
	g.mat.set_shader_parameter("leuchten3", leuchten3)
	var h: Dictionary = _huegel[i]
	var prof: Dictionary = h.profil
	var periode: float = prof.periode
	var rng := RandomNumberGenerator.new()
	rng.seed = saat
	var x := rng.randf() * abstand
	while x < periode - 30.0:
		var name: String = namen[rng.randi() % namen.size()]
		var s := rng.randf_range(skala.x, skala.y)
		var farbe: Color = bunt[rng.randi() % bunt.size()] if not bunt.is_empty() else Color.WHITE
		# auf der tiefsten Stelle unter der Standfläche stehen, an Stufen gar nicht: nichts darf überhängen
		var halb: float = fuss * s
		var tief := 1e9
		var hoch := -1e9
		var u := -halb
		while u <= halb:
			var hoehe := _profil_hoehe(prof, x + u)
			tief = minf(tief, hoehe)
			hoch = maxf(hoch, hoehe)
			u += 4.0
		if rng.randf() < chance and hoch - tief < 7.0 + halb * 0.55:
			for k in int(ceil((_vp.x + 300.0) / periode)) + 1:
				_lege(g, name, Vector2(x + k * periode, -tief + 3.0 * s), s, farbe)
			x += halb
		x += abstand * rng.randf_range(0.35, 1.1)
	add_child(g.knoten)
	h.deko.append(g)


# ---------------------------------------------------------------- Vulkan

func _welt_vulkan() -> Dictionary:
	return {"huegel": ["vulkan_huegel_fern", "vulkan_huegel_mitte", "vulkan_huegel_nah"]}


## Rauchende Vulkane mit Lavaströmen, die hintere Reihe blasser
func _fern_vulkan() -> void:
	var fels := [Color("4a2436"), Color("7a3f4a"), Color("a82a16"), Color("ff8a26")]
	var hinten := [["vulkan_2", 380.0, 0.86], ["vulkan_3", 1010.0, 0.76], ["vulkan_1", 1640.0, 0.9]]
	var vorne := [["vulkan_1", 330.0, 1.32], ["vulkan_3", 1130.0, 1.1], ["vulkan_2", 1790.0, 1.22]]
	for reihe in 2:
		var plaetze: Array = [hinten, vorne][reihe]
		var fern := _feuer_reihe("vulkan_fern", fels, plaetze, [0.045, 0.09][reihe], [-50.0, 0.0][reihe],
				[0.665, 0.70][reihe], [0.52, 0.18][reihe], Vector3(0.0, 0.0, 0.35), [0.9, 1.35][reihe])
		if fern.is_empty():
			return
		var teile: Dictionary = _daten["vulkan_fern"].teile
		for p: Array in plaetze:
			for k in range(-1, 2):
				# der Krater liegt knapp unter der Bildoberkante des Vulkans
				var hoch: float = _krater_hoehe(teile[p[0]]) * p[2]
				var r := ColorRect.new()
				r.mouse_filter = Control.MOUSE_FILTER_IGNORE
				r.size = Vector2(300.0, 270.0) * p[2]
				r.position = Vector2(p[1] + k * 2048.0 - r.size.x * 0.4, -hoch - r.size.y + 10.0)
				var mat := _material(SH_RAUCH)
				mat.set_shader_parameter("groesse", r.size)
				mat.set_shader_parameter("phase", p[1] * 0.013 + reihe)
				mat.set_shader_parameter("dichte", [0.55, 0.85][reihe])
				var f := _berechne_farben()
				mat.set_shader_parameter("farbe", _rgb(Color("6d4a5e").lerp(f.haze, [0.5, 0.18][reihe])))
				mat.set_shader_parameter("schatten", _rgb(Color("35203a").lerp(f.haze, [0.45, 0.12][reihe])))
				mat.set_shader_parameter("glut", _rgb(Color("ff8a3c")))
				r.material = mat
				fern.knoten.add_child(r)


## Höhe des Kraters über dem Fuß (aus dem gerechneten Bild: Deckung in der Mitte)
func _krater_hoehe(teil: Dictionary) -> float:
	if teil.has("krater"):
		return teil.krater
	var bild := _bild("vulkan_fern").get_image()
	if bild.is_compressed():
		bild.decompress()
	var r: Rect2 = teil.rect
	var x := int(r.position.x + r.size.x * (teil.fuss as Vector2).x)
	var y := int(r.position.y)
	while y < int(r.end.y) and bild.get_pixel(x, y).a < 0.5:
		y += 1
	return (r.size.y * (teil.fuss as Vector2).y - (y - r.position.y)) / float(teil.dichte)


func _deko_vulkan(i: int) -> void:
	if _huegel.size() <= i:
		return
	var h: Dictionary = _huegel[i]
	_feuer_huegel(i, {"a": [Color("6b3347"), Color("4c2438"), Color("33192b")][i],
			"b": [Color("8a4a55"), Color("6a3747"), Color("4a2839")][i], "zier": Color("ff6a1a"),
			"leuchten": [1.1, 1.3, 1.1][i], "tal": Color("ff5a1e"), "tal_staerke": [0.30, 0.34, 0.22][i],
			"fluss": 1.0, "glanz": 0.0})
	_feuer_deko(i, "vulkan_deko", [Color("2f1a2b"), Color("56303f"), Color("56303f"), Color("ff7a1e")],
			["nadeln_1", "nadeln_2", "nadeln_3"], [190.0, 260.0, 330.0][i], [Vector2(0.5, 0.7), Vector2(0.7, 0.95),
			Vector2(0.85, 1.2)][i], 0.8, 210 + i, Vector3.ZERO, 1.0, Vector3.ZERO, [], 42.0)
	var holz := Color("2c1826")
	_auf_huegel(h, _gruppe("wiese_deko", [holz, holz, holz]), ["baum_kahl_1", "baum_kahl_2", "baum_kahl_3"], 420.0,
			[Vector2(0.45, 0.6), Vector2(0.6, 0.8), Vector2(0.8, 1.0)][i], 0.45, 220 + i, [], 4.0, 24.0)


# ---------------------------------------------------------------- Drachenwelt

func _welt_drache() -> Dictionary:
	return {"huegel": ["drache_huegel_fern", "drache_huegel_mitte", "drache_huegel_nah"]}


## Kristallberge, davor schwebende Felsen in zwei Tiefen
func _fern_drache() -> void:
	_schweben.clear()
	var berg := [Color("4a2f6e"), Color("a45cf0"), Color("38c8dc"), Color("f0d4ff")]
	_feuer_reihe("drache_fern", berg, [["kristallberg_1", 260.0, 1.0], ["kristallberg_3", 900.0, 0.85],
			["kristallberg_2", 1560.0, 1.05]], 0.045, 100.0, 0.66, 0.46, Vector3(0.0, 0.35, 0.35), 0.5)
	_feuer_reihe("drache_fern", berg, [["kristallberg_2", 640.0, 1.25], ["kristallberg_1", 1310.0, 1.1],
			["kristallberg_3", 1990.0, 1.25]], 0.09, 0.0, 0.71, 0.18, Vector3(0.0, 0.3, 0.3), 0.6)
	var fels := [Color("6a4c98"), Color("4fe0c0"), Color("5fe6ee"), Color("ffffff")]
	var plaetze := [["schwebefels_1", 210.0, 0.62, 0.36, 0.42], ["schwebefels_2", 880.0, 0.95, 0.31, 0.12],
			["schwebefels_3", 1500.0, 0.7, 0.4, 0.36], ["schwebefels_1", 1870.0, 1.0, 0.25, 0.10]]
	for i in plaetze.size():
		var p: Array = plaetze[i]
		var fern := _feuer_reihe("drache_fern", fels, [[p[0], p[1], p[2]]], 0.07 + p[2] * 0.06, 0.0, p[3], p[4],
				Vector3(0.0, 0.10, 0.7))
		if not fern.is_empty():
			_schweben.append({"fern": fern, "weite": 5.0 + 5.0 * p[2], "tempo": 0.45 + 0.1 * i, "phase": i * 2.1})


func _himmel_drache(_m: ShaderMaterial) -> void:
	for s in _schweben:
		s.fern.y_plus = sin(_farben.t * s.tempo + s.phase) * s.weite


func _deko_drache(i: int) -> void:
	if _huegel.size() <= i:
		return
	_feuer_huegel(i, {"a": [Color("7a4a96"), Color("5d3682"), Color("43276a")][i],
			"b": [Color("a06ab0"), Color("7f4f9e"), Color("5f3f86")][i],
			"zier": [Color("c08cf4"), Color("5fdcea"), Color("b070ff")][i], "leuchten": [0.35, 0.5, 0.5][i],
			"tal": Color("6a5cff"), "tal_staerke": 0.10, "fluss": 0.0, "glanz": 0.7})
	if i == 1:
		_skelett()
	var gruppen := [[Color("6af0ff"), Color("e2feff")], [Color("ff7ae0"), Color("ffe2f8")]]
	for k in 2:
		_feuer_deko(i, "drache_deko", [Color("4a3566"), Color("ffffff"), gruppen[k][0], gruppen[k][1]],
				["kristalle_1", "kristalle_2", "kristalle_3"], [230.0, 300.0, 360.0][i], [Vector2(0.5, 0.65),
				Vector2(0.7, 0.95), Vector2(0.9, 1.2)][i], 0.55, 310 + i * 5 + k, Vector3(0.0, 0.0, 0.55), 0.7)
	if i > 0:
		_feuer_deko(i, "drache_deko", [Color("ffffff"), Color("e8dcff"), Color("8a5cf0"), Color("8ff6ff")],
				["pilz_1", "pilz_2", "pilz_3"], [0.0, 330.0, 290.0][i], [Vector2.ONE, Vector2(0.6, 0.8),
				Vector2(0.75, 1.05)][i], 0.55, 330 + i, Vector3(0.0, 0.0, 0.3), 1.3)


## Blickfang: das riesige, freundliche Drachenskelett ruht auf dem mittleren Hügel
func _skelett() -> void:
	var h: Dictionary = _huegel[1]
	var g := _gruppe("drache_fern", [Color("7af6ff"), Color("fff2dc"), Color("6fae9c"), Color("c07cff")])
	if g.is_empty():
		return
	g.mat.set_shader_parameter("vier", true)
	g.mat.set_shader_parameter("leuchten", Vector3(2.2, 0.16, 0.0))
	g.mat.set_shader_parameter("leuchten3", 0.7)
	var prof: Dictionary = h.profil
	# breite, hohe und möglichst ebene Stelle suchen
	var s := 0.98
	var beste := 0.0
	var wert := -1e9
	var tief := 0.0
	var x := 0.0
	while x < float(prof.periode):
		var unten := 1e9
		var oben := -1e9
		var u := -190.0
		while u <= 170.0:
			var hoehe := _profil_hoehe(prof, x + u * s)
			unten = minf(unten, hoehe)
			oben = maxf(oben, hoehe)
			u += 10.0
		var w := unten - (oben - unten) * 0.8
		if w > wert:
			wert = w
			beste = x
			tief = lerpf(unten, oben, 0.35)
		x += 16.0
	for k in range(-1, int(ceil((_vp.x + 500.0) / float(prof.periode))) + 1):
		_lege(g, "skelett", Vector2(beste + k * float(prof.periode), -tief + 8.0), s)
	add_child(g.knoten)
	# hinter den Hügel: der Streifen verdeckt die Füße der Rippen
	move_child(g.knoten, (h.rect as Node).get_index())
	h.deko.append(g)


# ---------------------------------------------------------------- Finale

const BONBON := [Color("ff5f9a"), Color("5fc8ff"), Color("ffd23f"), Color("8fe07a"), Color("b98cff"), Color("ff9a4a")]


func _welt_finale() -> Dictionary:
	return {"huegel": ["finale_huegel_fern", "finale_huegel_mitte", "finale_huegel_nah"]}


## Riesentorte mit Kerzen als Blickfang, davor und dahinter Luftballons
func _fern_finale() -> void:
	_schweben.clear()
	_feuer_reihe("finale_fern", [Color("ffc04a"), Color("ffb5cf"), Color("fff6ee"), Color("ff4a6a")],
			[["riesentorte", 860.0, 1.12]], 0.09, 0.0, 0.655, 0.16, Vector3(1.6, 0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 6:
		var plaetze := []
		var s := rng.randf_range(0.55, 0.75) if i < 3 else rng.randf_range(0.85, 1.15)
		for k in 2:
			plaetze.append(["ballon", (i + k * 3.0 + rng.randf_range(0.1, 0.5)) * 340.0, s,
					BONBON[(i * 2 + k * 3) % BONBON.size()]])
		var fern := _feuer_reihe("finale_deko", [Color("fff4fa"), Color.WHITE, Color.WHITE, Color.WHITE], plaetze,
				0.05 + s * 0.09, 0.0, rng.randf_range(0.2, 0.42), 0.34 if i < 3 else 0.06, Vector3(0.0, 0.0, 0.08), 0.0,
				Vector3(0, 0, 1))
		if not fern.is_empty():
			fern.mat.set_shader_parameter("toenung3", 1.0)
			_schweben.append({"fern": fern, "weite": 9.0 + 6.0 * s, "tempo": 0.5 + 0.07 * i, "phase": i * 1.7})


func _himmel_finale(_m: ShaderMaterial) -> void:
	for s in _schweben:
		s.fern.y_plus = sin(_farben.t * s.tempo + s.phase) * s.weite


func _deko_finale(i: int) -> void:
	if _huegel.size() <= i:
		return
	_feuer_huegel(i, {"a": [Color("f0a6b8"), Color("e8b07a"), Color("a8623f")][i],
			"b": [Color("ffc4c8"), Color("f6cd9a"), Color("c98256")][i],
			"zier": [Color("fff0f6"), Color("fff6ea"), Color("ffc6e0")][i], "leuchten": 0.04,
			"tal": Color("ff9ad0"), "tal_staerke": 0.0, "fluss": 0.0, "glanz": 0.0})
	var gross: Vector2 = [Vector2(0.42, 0.55), Vector2(0.62, 0.82), Vector2(0.8, 1.0)][i]
	_feuer_deko(i, "finale_deko", [Color("fff8f0"), Color("fff8fb"), Color.WHITE, Color("ffd23f")],
			["lutscher_1", "lutscher_2", "lutscher_3"], [170.0, 230.0, 300.0][i], gross, 0.6, 410 + i, Vector3.ZERO, 0.0,
			Vector3(0, 0, 1), BONBON)
	_feuer_deko(i, "finale_deko", [Color.WHITE, Color("fffaf6"), Color("f0344e"), Color.WHITE], ["zuckerstange"],
			[260.0, 330.0, 380.0][i], gross, 0.55, 420 + i)
	_feuer_deko(i, "finale_deko", [Color.WHITE, Color("d9925a"), Color("fff4f8"), Color("f0263e")], ["toertchen"],
			[280.0, 340.0, 400.0][i], gross * 0.85, 0.5, 430 + i, Vector3.ZERO, 0.0, Vector3(1, 0, 0), BONBON)
