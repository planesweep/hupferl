extends Node2D
## Zeichnet einen Streifen des Levels (Boden, Plattformen, Büsche, Blumen).
## Das Level ist in Streifen aufgeteilt, damit Godot nur zeichnet, was im Bild ist.
##
## Der Boden ist eine zusammenhängende Masse: Die Belegung des ganzen Levels liegt als kleine Textur
## vor (ein Texel je Kachel). Ein Schattierer je Welt rechnet daraus Kantenabstand, abgerundete Ecken,
## Material, Licht und die Oberseite (Gras, Schnee ...). Jeder Streifen zeichnet nur ein Netz aus
## Rechtecken rund um Boden und Plattformen, einmal. Wind und Glitzern laufen im Schattierer über TIME.

const Bilder := preload("res://shaders/welt/bilder.gd")
const DEKO := preload("res://shaders/welt/deko.gdshader")
const T := 48
const RAND := 2          # so viele Texel Rand bekommt die Belegungstextur ringsum
const DECKE_OBEN := 14   # Kacheln über dem Level (Kamera darf 600 px in den Himmel schauen)

## Jede Welt hat ihren eigenen Boden-Schattierer shaders/welt/boden_<thema>.gdshader mit denselben
## Parametern. Fehlt die Datei, zeichnet der Wiesen-Schattierer mit den Farben der Welt.
const SCHATTIERER_PFAD := "res://shaders/welt/boden_%s.gdshader"
const SCHATTIERER_ERSATZ := preload("res://shaders/welt/boden_wiese.gdshader")

var x0 := 0
var x1 := 0

# Daten für das ganze Level, einmal gebaut und von allen Streifen geteilt
static var _fuer := 0
static var _boden_material: ShaderMaterial

var _netz: ArrayMesh
var _deko: Node2D


func _ready() -> void:
	var m: Node = Game.main
	if _fuer != m.get_instance_id() or _boden_material == null:
		_fuer = m.get_instance_id()
		_boden_material = _baue_material(m)
	_netz = _baue_netz(m)
	if Game.leicht and _netz:
		_rechne_vor()
	else:
		material = _boden_material
	_deko = Deko.new()
	_deko.x0 = x0
	_deko.x1 = x1
	add_child(_deko)


func _draw() -> void:
	if _netz and not Game.leicht:
		draw_mesh(_netz, null)


## Leichte Grafik: den Streifen einmal in ein Bild rechnen und danach nur noch das Bild zeigen (Gras und Licht stehen still)
func _rechne_vor() -> void:
	var kasten := _netz.get_aabb()
	var ecke := Vector2(kasten.position.x, kasten.position.y)
	var einmal := SubViewport.new()
	einmal.size = Vector2i(ceili(kasten.size.x), ceili(kasten.size.y))
	einmal.transparent_bg = true
	einmal.disable_3d = true
	einmal.render_target_update_mode = SubViewport.UPDATE_ONCE
	var maler := MeshInstance2D.new()
	maler.mesh = _netz
	maler.material = _boden_material
	maler.position = -ecke
	einmal.add_child(maler)
	add_child(einmal)
	var bild := Sprite2D.new()
	bild.texture = einmal.get_texture()
	bild.centered = false
	bild.position = ecke
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	bild.material = m
	add_child(bild)


# ---------------------------------------------------------------- Belegung des Levels

## Sichtbare Belegung: außerhalb des Levels geht der Boden links, rechts und unten einfach weiter,
## oben nur dort, wo die oberste Zeile Boden ist (Decken und hängende Säulen in Flug-Levels).
## scheinwand = true: Scheinwände gelten als Boden (siehe scripts/scheinwand.gd)
static func _zeichen(m: Node, x: int, y: int, scheinwand: bool = false) -> String:
	x = clampi(x, 0, m.cols - 1)
	if y < 0:
		return "#" if m.cell(x, 0) == "#" else "."
	if scheinwand and m.schein.has(Vector2i(x, y)):
		return "#"
	return m.cell(x, mini(y, m.rows - 1))


static func _schattierer(thema: String) -> Shader:
	var pfad := SCHATTIERER_PFAD % thema
	if ResourceLoader.exists(pfad):
		return load(pfad)
	return SCHATTIERER_ERSATZ


static func _baue_material(m: Node, scheinwand: bool = false) -> ShaderMaterial:
	var pal: Dictionary = m.palette()
	var breite: int = m.cols + 2 * RAND
	var hoehe: int = m.rows + 2 * RAND
	var boden := PackedByteArray()
	boden.resize(breite * hoehe)
	var brett := PackedByteArray()
	brett.resize(breite * hoehe)
	for ty in hoehe:
		for tx in breite:
			var z := _zeichen(m, tx - RAND, ty - RAND, scheinwand)
			boden[ty * breite + tx] = 1 if z == "#" else 0
			brett[ty * breite + tx] = 1 if z == "=" else 0

	# grober Abstand zur Luft (Fasen-Abstand, zwei Durchläufe)
	var ab := PackedFloat32Array()
	ab.resize(breite * hoehe)
	for i in ab.size():
		ab[i] = 99.0 if boden[i] == 1 else 0.0
	for ty in hoehe:
		for tx in breite:
			var i := ty * breite + tx
			if ab[i] == 0.0:
				continue
			var v := ab[i]
			if tx > 0: v = minf(v, ab[i - 1] + 1.0)
			if ty > 0: v = minf(v, ab[i - breite] + 1.0)
			if tx > 0 and ty > 0: v = minf(v, ab[i - breite - 1] + 1.414)
			if tx < breite - 1 and ty > 0: v = minf(v, ab[i - breite + 1] + 1.414)
			ab[i] = v
	for ty in range(hoehe - 1, -1, -1):
		for tx in range(breite - 1, -1, -1):
			var i := ty * breite + tx
			if ab[i] == 0.0:
				continue
			var v := ab[i]
			if tx < breite - 1: v = minf(v, ab[i + 1] + 1.0)
			if ty < hoehe - 1: v = minf(v, ab[i + breite] + 1.0)
			if tx < breite - 1 and ty < hoehe - 1: v = minf(v, ab[i + breite + 1] + 1.414)
			if tx > 0 and ty < hoehe - 1: v = minf(v, ab[i + breite - 1] + 1.414)
			ab[i] = v

	# Lichtschein der Lava: von jeder Lavazelle in die Umgebung streuen
	var lava := PackedFloat32Array()
	lava.resize(breite * hoehe)
	var zeilen: int = m.rows
	var spalten: int = m.cols
	for y in zeilen:
		for x in spalten:
			if m.cell(x, y) != "L":
				continue
			var oben: bool = m.cell(x, y - 1) != "L"
			var staerke := 1.0 if oben else 0.55
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					var tx := x + dx + RAND
					var ty := y + dy + RAND
					if tx < 0 or ty < 0 or tx >= breite or ty >= hoehe:
						continue
					var d := Vector2(dx, dy * (1.0 if dy < 0 else 1.6)).length()
					var w := clampf(1.0 - d / 3.6, 0.0, 1.0) * staerke
					var i := ty * breite + tx
					lava[i] = maxf(lava[i], w)

	# A: im Boden Tiefe unter der Oberkante (obere 4 Bit) und ob links/rechts Luft ist (Bit 0/1)
	var img := Image.create(breite, hoehe, false, Image.FORMAT_RGBA8)
	for tx in breite:
		# Boden, der oben aus dem Level hinausgeht, hat dort keine Oberseite
		var tiefe := 15 if boden[tx] == 1 else 0
		for ty in hoehe:
			var i := ty * breite + tx
			var a := 0
			if boden[i] == 1:
				a = mini(tiefe, 15) << 4
				if tx == 0 or boden[i - 1] == 0:
					a |= 1
				if tx == breite - 1 or boden[i + 1] == 0:
					a |= 2
				tiefe += 1
			else:
				tiefe = 0
				a = 255 if brett[i] == 1 else 0
			img.set_pixel(tx, ty, Color(float(boden[i]), minf(ab[i], 6.0) / 6.0, minf(lava[i], 1.0), a / 255.0))

	var mat := ShaderMaterial.new()
	mat.shader = _schattierer(m.theme_name)
	mat.set_shader_parameter("belegung", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("belegung_groesse", Vector2(breite, hoehe))
	mat.set_shader_parameter("rand_texel", float(RAND))
	mat.set_shader_parameter("stimmung", float(m.mood))
	mat.set_shader_parameter("farbe_erde", pal.dirt)
	mat.set_shader_parameter("farbe_erde_dunkel", pal.dirt_dark)
	mat.set_shader_parameter("farbe_kante", pal.edge)
	mat.set_shader_parameter("farbe_oben", pal.top)
	mat.set_shader_parameter("farbe_oben_hell", pal.top_light)
	mat.set_shader_parameter("farbe_brett", pal.plank)
	mat.set_shader_parameter("farbe_brett_dunkel", pal.plank_dark)
	return mat


## Rechtecke um alles, was der Schattierer zeichnen muss: Boden, Plattformen und eine Kachel Rand
## (Halme, Schatten). Je Spalte werden zusammenhängende Kacheln zu einem Rechteck.
func _baue_netz(m: Node) -> ArrayMesh:
	var punkte := PackedVector2Array()
	var idx := PackedInt32Array()
	var zeilen: int = m.rows
	for x in range(x0, x1):
		# Decken und hängende Säulen reichen so weit nach oben, wie die Kamera in den Himmel schauen kann
		var y := -1
		for dx in range(-1, 2):
			if _zeichen(m, x + dx, 0) == "#":
				y = -DECKE_OBEN
		while y < zeilen:
			if not _wichtig(m, x, y):
				y += 1
				continue
			var y_start := y
			while y < zeilen and _wichtig(m, x, y):
				y += 1
			var n := punkte.size()
			punkte.append_array([Vector2(x * T, y_start * T), Vector2((x + 1) * T, y_start * T),
					Vector2((x + 1) * T, y * T), Vector2(x * T, y * T)])
			idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if punkte.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punkte
	arrays[Mesh.ARRAY_INDEX] = idx
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return netz


func _wichtig(m: Node, x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var z := _zeichen(m, x + dx, y + dy)
			if z == "#" or z == "=":
				return true
	return false


# ---------------------------------------------------------------- Pflanzen und Deko

## Pflanzen und Deko ("b", "f") als Bilder vom Erzeuger (art/welt/). Gezeichnet wird einmal,
## das Wiegen im Wind und das Leuchten macht shaders/welt/deko.gdshader.
class Deko extends Node2D:
	var x0 := 0
	var x1 := 0

	func _ready() -> void:
		var m: Node = Game.main
		var thema: String = m.theme_name
		var mat := ShaderMaterial.new()
		mat.shader = DEKO
		mat.set_shader_parameter("stimmung", m.mood)
		var wind := 1.0
		match thema:
			"wasser": wind = 1.6      # Strömung
			"drache": wind = 0.0      # Kristalle und Leuchtpilze stehen still
			"finale": wind = 0.35
		mat.set_shader_parameter("wind_staerke", wind)
		mat.set_shader_parameter("leuchten", 0.6 if thema == "drache" else 0.0)
		material = mat
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var m: Node = Game.main
		var pal: Dictionary = m.palette()
		var thema: String = m.theme_name
		var mood: float = m.mood
		var wasser: bool = pal.get("underwater", false)
		for y in m.rows:
			for x in range(x0, x1):
				var c: String = m.cell(x, y)
				if c != "b" and c != "f":
					continue
				var h := _hash(x, y)
				var fuss := Vector2(x * T + 24, (y + 1) * T)
				var name := ""
				if c == "b":
					if wasser:
						name = ["koralle_rosa", "koralle_orange", "koralle_lila"][h % 3]
					elif thema == "drache":
						name = ["kristalle_tuerkis", "kristalle_pink", "kristalle_lila"][h % 3]
					elif thema == "finale":
						name = ["lolli_rosa", "lolli_tuerkis", "lolli_gelb", "lolli_lila"][h % 4]
					elif mood >= 0.45:
						name = "dornbusch"
					elif thema == "schnee":
						name = "busch_schnee"
					elif thema == "wolken":
						name = "busch_wolken"
					else:
						name = ["busch_wiese_rot", "busch_wiese_gelb", "busch_wiese_lila"][h % 3]
				else:
					if wasser:
						name = "seetang"
					elif thema == "drache":
						name = "leuchtpilz_tuerkis" if h % 2 == 0 else "leuchtpilz_rosa"
					elif thema == "finale":
						name = ["bonbon_rosa", "bonbon_gruen", "bonbon_orange"][h % 3]
					elif mood >= 0.65:
						name = "dornspross"
					elif mood >= 0.35:
						name = "pilz"
					else:
						name = ["blume_rosa", "blume_gelb", "blume_lila", "blume_orange", "blume_weiss"][h % 5]
					# kleine Pflanzen stehen nicht alle genau in der Mitte der Kachel
					fuss.x += float((h >> 5) % 9) - 4.0
				Bilder.zeichne(self, name, fuss, (h >> 4) % 2 == 0)

	func _hash(x: int, y: int) -> int:
		return absi((x * 73856093) ^ (y * 19349663))
