extends Node2D
## Die Level-Szene.
## Baut das Level aus einer Textdatei (res://levels/*.txt), verwaltet Mitspieler, Leben,
## Kamera, Checkpoints, Wunder-Zeit, Endgegner und das Ziel.

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const CoinScript := preload("res://scripts/coin.gd")
const BlockScript := preload("res://scripts/block.gd")
const SpringScript := preload("res://scripts/spring.gd")
const FlagScript := preload("res://scripts/flag.gd")
const StarScript := preload("res://scripts/wonder_star.gd")
const ItemScript := preload("res://scripts/item.gd")
const MoverScript := preload("res://scripts/mover.gd")
const BossScript := preload("res://scripts/boss.gd")
const LavaScript := preload("res://scripts/lava.gd")
const CurrentScript := preload("res://scripts/currents.gd")
const TerrainChunk := preload("res://scripts/terrain_chunk.gd")
const BackgroundScript := preload("res://scripts/background.gd")
const WetterScript := preload("res://scripts/wetter.gd")
const ForegroundScript := preload("res://scripts/foreground.gd")
const CameraScript := preload("res://scripts/game_camera.gd")
const GeheimScript := preload("res://scripts/geheim/geheimraum.gd")
const Schummeln := preload("res://scripts/schummeln.gd")
const SchummelEffekte := preload("res://scripts/schummel_effekte.gd")
const Witze := preload("res://scripts/witze.gd")
const ListeScript := preload("res://scripts/bestenliste.gd")
const HudScript := preload("res://scripts/hud.gd")
const MenuScript := preload("res://scripts/menu.gd")
const WasScript := preload("res://scripts/was_ist_was.gd")
const Themes := preload("res://scripts/themes.gd")
const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const CameoScript := preload("res://scripts/papa_cameo.gd")
const KissenScript := preload("res://scripts/pupskissen.gd")
const WackelScript := preload("res://scripts/wackelbrett.gd")
const BewohnerScript := preload("res://scripts/bewohner.gd")
const KerzeScript := preload("res://scripts/kerze.gd")
const PapabildScript := preload("res://scripts/papabild.gd")
const TaktScript := preload("res://scripts/taktstein.gd")
const AufwindScript := preload("res://scripts/aufwind.gd")
const ZapfenScript := preload("res://scripts/zapfen.gd")
const KugelScript := preload("res://scripts/rollkugel.gd")
const SternmuenzeScript := preload("res://scripts/sternmuenze.gd")
const ScheinwandScript := preload("res://scripts/scheinwand.gd")
const DunkelScript := preload("res://scripts/dunkelheit.gd")
const KlangScript := preload("res://scripts/klangspiel.gd")
const KisteScript := preload("res://scripts/kiste.gd")
const TragekissenScript := preload("res://scripts/tragekissen.gd")

const T := 48            # Kachelgröße in Pixel
const CHUNK := 16        # so viele Spalten zeichnet ein Terrain-Stück
const WONDER_DURATION := 12.0
const ARENA_TILES := 13  # so weit links vom Endgegner beginnt die Arena

## Was in welchem Block steckt
const BLOCK_ITEMS := {"?": "coin", "G": "gross", "M": "mini", "W": "blase", "H": "herz",
		"Y": "feder", "R": "feuer", "U": "muschel", "a": "bohne"}
const FREE_ITEMS := {"g": "gross", "m": "mini", "w": "blase", "h": "herz", "y": "feder", "r": "feuer", "u": "muschel", "n": "bohne"}
const ENEMIES := {"E": "walker", "V": "flyer", "X": "spiky", "J": "hopper", "F": "fish", "Q": "jelly",
		"A": "urchin", "D": "dragonling", "N": "salamander", "O": "snowman", "P": "penguin", "T": "cannon",
		"c": "cloud", "i": "bee"}
const CENTER_ENEMIES := ["V", "F", "Q", "A", "D", "c", "i"]
## Wer ist in welcher Welt der Riese ("j")?
const RIESEN := {"wiese": "walker", "schnee": "penguin", "wasser": "fish", "wolken": "hopper", "vulkan": "hopper", "drache": "hopper", "finale": "walker"}
const StormScript := preload("res://scripts/fire_storm.gd")

var grid: Array[String] = []
var cols := 0
var rows := 0
var level_size := Vector2.ZERO
var level_name := ""
var theme_name := "wiese"
var music_track := "music_1"
var boss_variant := 1
var underwater := false
var mood := 0.0

var players: Array = []
var spawn_point := Vector2.ZERO
var respawn_point := Vector2.ZERO

var gravity_scale := 1.0
var wonder_time := 0.0
var wonder_total := WONDER_DURATION
var completing := false
var game_over := false

var boss: Node2D = null
var boss_active := false
var boss_done := false
var arena_left := 0.0

var world: Node2D
var terrain: StaticBody2D
var camera: Camera2D
var hud: Control
var menu: Control

var _rain_timer := 0.0
var _cameo_t := -1.0     # Kuckuck-Einlage: Sekunden bis Papa aus dem Boden schaut (-1 = heute nicht)
var _cameo_art := "boden"
var jump_count := 0              # zählt alle Sprünge (für die Echo-Pinguine)
var last_jump_pos := Vector2.ZERO
var punkte := 0                  # in diesem Level gesammelt
var _zeit := 0.0                 # Sekunden im Level
var _verluste := 0               # verlorene Leben
var kampf_herzen := 0            # Endgegner: so viele Treffer gehen noch (0 von 0 = zählt nicht, siehe Game.boss_herzen)
var kampf_herzen_max := 0
var _geschummelt := false        # galt schon, bevor die Spielzeit gestern zu Ende war
var _versuch := 1                # der wievielte Kampf gegen diesen Endgegner
var _fahne := {}                 # letzte Fahne und die Punkte bis dorthin, falls die Spielzeit endet
var _vor_kampf := {}             # letzte Fahne vor der Arena: Hier geht es weiter, wenn der Endgegner gewinnt
var _liste: Control
var _was: Control                # "Was ist was?"
var _rekord := 0                 # Punkte der ganzen Welt, wenn sie in die Bestenliste passen
var fliegen := false             # "; fliegen=1": alle fliegen, Springen halten = steigen
var feuersturm := false          # "; feuersturm=1": Feuerbälle fliegen durchs Level, Lava spuckt
var glatt := false               # "; glatt=1": Boden ist spiegelglatt, man rutscht
var dunkel := 0.0                # "; dunkel=0.9": nur rund um Figuren und Lichter ist es hell
var takt := 0.0                  # gemeinsame Uhr für Geysire
var takt_runde := 0.0            # Uhr der Taktsteine: bei jeder ganzen Zahl wechselt die Farbe
var sternmuenzen := 0            # so viele liegen in diesem Level
var schein := {}                 # Kacheln, die eine Scheinwand verdeckt
var klangwelt := false           # "; klangwelt=1": Regenbogenhimmel wie in der Wunder-Zeit, das ganze Level lang
var klaviere: Array[Node2D] = [] # Klangsteine, von links nach rechts (scripts/klangspiel.gd)
var _melodien: PackedStringArray = []   # "; melodien=entchen,-,jakob": Lied je Klavier
var _tasten: Array[Dictionary] = []     # {x, y, toene}
var _aufwinde: Array[Node2D] = []
var _storm_t := 4.0
var _lava_t := 2.0
var _lava_cells: Array[Vector2i] = []
var _all_bubble_time := 0.0
var schummel: Node2D = null
var geheim: Node2D = null       # Geheimraum rechts hinter dem Level, falls es einen Eingang "d" gibt


func _ready() -> void:
	Game.main = self
	var info: Dictionary = Game.levels[Game.level_index]
	mood = info.get("mood", 0.0)
	_load_level(info.file)
	Game.bg_theme = theme_name
	Game.bg_wonder = false
	Game.bg_mood = mood
	Game.bg_boss = info.boss

	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	Game.hintergrund_in(bg_layer, [BackgroundScript.new(), WetterScript.new()])

	world = Node2D.new()
	world.name = "World"
	add_child(world)
	_build_level()

	camera = CameraScript.new()
	add_child(camera)
	camera.snap_to(spawn_point + Vector2(0, -100))

	# Vordergrund vor dem Spielfeld (unscharfe Gräser, Steine ...)
	var fg_layer := CanvasLayer.new()
	fg_layer.layer = 4
	add_child(fg_layer)
	fg_layer.add_child(ForegroundScript.new())

	if dunkel > 0.0:
		var dl := CanvasLayer.new()
		dl.layer = 3
		add_child(dl)
		dl.add_child(DunkelScript.new())

	# Dunkler Rand bei düsterer Stimmung
	if mood > 0.15 or underwater:
		var vl := CanvasLayer.new()
		vl.layer = 5
		add_child(vl)
		var tr := TextureRect.new()
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.05, 1.05)
		var g := Gradient.new()
		var edge := Color(0.0, 0.05, 0.15) if underwater else Color(0.05, 0.0, 0.08)
		g.set_color(0, Color(edge, 0.0))
		g.set_color(1, Color(edge, 0.25 + mood * 0.4))
		g.add_point(0.55, Color(edge, 0.0))
		gt.gradient = g
		tr.texture = gt
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vl.add_child(tr)

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	hud = HudScript.new()
	hud_layer.add_child(hud)

	var menu_layer := CanvasLayer.new()
	menu_layer.layer = 20
	add_child(menu_layer)
	menu = MenuScript.new()
	menu_layer.add_child(menu)
	_liste = ListeScript.new()
	menu_layer.add_child(_liste)
	_was = WasScript.new()
	menu_layer.add_child(_was)
	_was.zu.connect(func() -> void: open_pause(4))
	_liste.fertig.connect(func() -> void: Game.goto_map())
	# Menü und Namenseingabe brauchen den Platz der Anzeige
	for tafel: Control in [menu, _liste, _was]:
		tafel.visibility_changed.connect(func() -> void: hud.visible = not (menu.visible or _liste.visible or _was.visible))

	if Game.demo and Game.joined.is_empty():
		for i in 3:
			var e := Game.add_player("bot", i)
			e.kid = (i == 2)

	# Mitspieler aus dem vorherigen Level wieder an den Start stellen
	var i := 0
	for entry in Game.joined:
		spawn_player(entry, spawn_point + Vector2((i - (Game.joined.size() - 1) * 0.5) * 30, 0))
		i += 1

	Sfx.play_music(music_track)
	hud.show_title("%s  %s" % [info.label, level_name])
	if not info.boss:
		_plan_cameo()
	schummel = SchummelEffekte.haenge_an(self)
	schummel.geschummelt = schummel.geschummelt or _geschummelt
	Witze.haenge_an(self)


# ---------------------------------------------------------------- Level laden

func _load_level(path: String) -> void:
	var text := FileAccess.get_file_as_string(path)
	var melodien_text := ""
	if text.is_empty():
		push_error("Level nicht gefunden: %s" % path)
		text = ";name=Notfall-Level\n" + ".".repeat(30) + "\n" + ".S" + ".".repeat(26) + "Z.\n" + "#".repeat(30) + "\n" + "#".repeat(30)
	for raw in text.split("\n"):
		var line := raw.replace("\r", "").replace("\t", "    ")
		if line.begins_with(";"):
			var kv := line.substr(1).split("=", true, 1)
			if kv.size() == 2:
				match kv[0].strip_edges().to_lower():
					"name": level_name = kv[1].strip_edges()
					"thema": theme_name = kv[1].strip_edges().to_lower()
					"musik": music_track = kv[1].strip_edges()
					"boss": boss_variant = int(kv[1].strip_edges())
					"unterwasser": underwater = kv[1].strip_edges() in ["1", "ja", "true"]
					"fliegen": fliegen = kv[1].strip_edges() in ["1", "ja", "true"]
					"feuersturm": feuersturm = kv[1].strip_edges() in ["1", "ja", "true"]
					"glatt": glatt = kv[1].strip_edges() in ["1", "ja", "true"]
					"dunkel": dunkel = clampf(float(kv[1].strip_edges()), 0.0, 1.0)
					"klangwelt": klangwelt = kv[1].strip_edges() in ["1", "ja", "true"]
					"melodien": melodien_text = kv[1].strip_edges()
			continue
		grid.append(line.replace(" ", "."))
	while grid.size() > 0 and grid[grid.size() - 1].strip_edges().is_empty():
		grid.pop_back()
	rows = grid.size()
	for line in grid:
		cols = maxi(cols, line.length())
	for y in rows:
		grid[y] = grid[y].rpad(cols, ".")
	level_size = Vector2(cols * T, rows * T)
	if not Themes.PALETTES.has(theme_name):
		theme_name = "wiese"
	if theme_name == "wasser":
		underwater = true
	_lies_klangsteine(melodien_text)
	geheim = GeheimScript.haenge_an(self)   # cols wächst, level_size bleibt


## Klangsteine sind Boden mit bunter Oberseite: im Gitter werden sie zu "#", gemalt und gespielt wird in klangspiel.gd
func _lies_klangsteine(melodien_text: String) -> void:
	for y in rows:
		var x := 0
		while x < cols:
			var toene: Array[int] = []
			while x + toene.size() < cols and grid[y][x + toene.size()] in KlangScript.ZEICHEN:
				toene.append(KlangScript.ZEICHEN.find(grid[y][x + toene.size()]))
			if not toene.is_empty():
				_tasten.append({"x": x, "y": y, "toene": toene})
				grid[y] = grid[y].left(x) + "#".repeat(toene.size()) + grid[y].substr(x + toene.size())
			x += maxi(1, toene.size())
	_tasten.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	_melodien = melodien_text.split(",", false)


func cell(x: int, y: int) -> String:
	if y < 0 or y >= rows or x < 0 or x >= cols:
		return "."
	return grid[y][x]


func is_solid(x: int, y: int) -> bool:
	if x < 0 or x >= cols or (geheim and geheim.ist_mauer(x)):
		return true
	if y >= rows:
		return cell(x, rows - 1) == "#"
	return cell(x, y) == "#"


func is_solid_at(pos: Vector2) -> bool:
	return is_solid(floori(pos.x / T), floori(pos.y / T))


## Boden oder Plattform an dieser Stelle? (für hüpfende Gegenstände, die durch Blöcke fallen)
func is_floor_at(pos: Vector2) -> bool:
	var x := floori(pos.x / T)
	var y := floori(pos.y / T)
	if x < 0 or x >= cols or (geheim and geheim.ist_mauer(x)):
		return true
	return cell(x, y) == "#" or cell(x, y) == "="


func is_lava_at(pos: Vector2) -> bool:
	return cell(floori(pos.x / T), floori(pos.y / T)) == "L"


## Wasserströmung an dieser Stelle: 1 = nach rechts, -1 = nach links, 0 = keine
func current_at(pos: Vector2) -> float:
	match cell(floori(pos.x / T), floori(pos.y / T)):
		">": return 1.0
		"<": return -1.0
	return 0.0


## Trägt hier ein Aufwind nach oben? 0 = nein, 1 = volle Kraft
func aufwind_at(pos: Vector2) -> float:
	var stark := 0.0
	for a in _aufwinde:
		stark = maxf(stark, a.hebt(pos))
	return stark


func palette() -> Dictionary:
	return Themes.get_palette(theme_name)


func _build_level() -> void:
	for x0 in range(0, cols, CHUNK):
		var chunk := TerrainChunk.new()
		chunk.x0 = x0
		chunk.x1 = mini(x0 + CHUNK, cols)
		world.add_child(chunk)

	# Kollision für Boden: möglichst große Rechtecke zusammenfassen
	terrain = StaticBody2D.new()
	terrain.name = "Terrain"
	terrain.collision_layer = 1
	terrain.collision_mask = 0
	world.add_child(terrain)
	var used := {}
	for y in rows:
		for x in cols:
			if cell(x, y) != "#" or used.has(Vector2i(x, y)):
				continue
			var w := 1
			while x + w < cols and cell(x + w, y) == "#" and not used.has(Vector2i(x + w, y)):
				w += 1
			var h := 1
			while y + h < rows and _row_free(x, w, y + h, used):
				h += 1
			for yy in range(y, y + h):
				for xx in range(x, x + w):
					used[Vector2i(xx, yy)] = true
			_add_rect(terrain, Rect2(x * T, y * T, w * T, h * T), false)

	# Unsichtbare Wände links und rechts (unter Wasser und beim Fliegen auch oben)
	_add_rect(terrain, Rect2(-T, -2000, T, level_size.y + 2000), false)
	_add_rect(terrain, Rect2(level_size.x, -2000, T, level_size.y + 2000), false)
	if underwater or fliegen:
		_add_rect(terrain, Rect2(-T, -T, level_size.x + 2 * T, T), false)

	# Plattformen: von unten durchspringbar
	var planks := StaticBody2D.new()
	planks.name = "Planks"
	planks.collision_layer = 1
	planks.collision_mask = 0
	planks.add_to_group("oneway")
	world.add_child(planks)
	for y in rows:
		var x := 0
		while x < cols:
			if cell(x, y) == "=":
				var w := 1
				while x + w < cols and cell(x + w, y) == "=":
					w += 1
				_add_rect(planks, Rect2(x * T, y * T, w * T, 16), true)
				x += w
			else:
				x += 1

	# Lava
	var lava_cells: Array[Vector2i] = []
	for y in rows:
		for x in cols:
			if cell(x, y) == "L":
				lava_cells.append(Vector2i(x, y))
	for c in lava_cells:
		if cell(c.x, c.y - 1) != "L":
			_lava_cells.append(c)
	if not lava_cells.is_empty():
		var lava := LavaScript.new()
		lava.cells = lava_cells
		world.add_child(lava)

	# Wasserströmungen
	var current_cells: Array[Vector2i] = []
	for y in rows:
		for x in cols:
			if cell(x, y) == ">" or cell(x, y) == "<":
				current_cells.append(Vector2i(x, y))
	if not current_cells.is_empty():
		var cur := CurrentScript.new()
		cur.cells = current_cells
		world.add_child(cur)

	# Figuren und Gegenstände
	spawn_point = Vector2(2 * T, (rows - 3) * T)
	var bretter := {}
	var bewohner := 0
	_baue_scheinwaende()
	_baue_sternmuenzen()
	for i in _tasten.size():
		var k := KlangScript.new()
		k.toene = _tasten[i].toene
		k.lied = _melodien[i].strip_edges() if i < _melodien.size() else ""
		klaviere.append(k)
		_spawn(k, Vector2(_tasten[i].x * T, _tasten[i].y * T))
	for y in rows:
		for x in cols:
			var c := cell(x, y)
			var center := Vector2(x * T + T * 0.5, y * T + T * 0.5)
			var feet := Vector2(x * T + T * 0.5, (y + 1) * T)
			if BLOCK_ITEMS.has(c):
				var b := BlockScript.new()
				b.kind = "question"
				b.content = BLOCK_ITEMS[c]
				_spawn(b, center)
			elif FREE_ITEMS.has(c):
				var it := ItemScript.new()
				it.kind = FREE_ITEMS[c]
				_spawn(it, center)
			elif ENEMIES.has(c):
				var e := EnemyScript.new()
				e.kind = ENEMIES[c]
				_spawn(e, center if c in CENTER_ENEMIES else feet)
			else:
				match c:
					"S":
						spawn_point = feet
					"o":
						_spawn(CoinScript.new(), center)
					"B":
						var b := BlockScript.new()
						b.kind = "brick"
						_spawn(b, center)
					"^":
						_spawn(SpringScript.new(), feet)
					"C", "Z":
						var f := FlagScript.new()
						f.goal = (c == "Z")
						f.add_to_group("licht")
						_spawn(f, feet)
					"*":
						_spawn(StarScript.new(), center)
					"j":
						var e := EnemyScript.new()
						e.kind = RIESEN.get(theme_name, "walker")
						e.riese = true
						_spawn(e, center if e.kind == "fish" else feet)
					"p":
						_spawn(KissenScript.new(), feet)
					"s":
						_spawn(KisteScript.new(), feet)
					"t":
						_spawn(TragekissenScript.new(), feet)
					"|":
						_spawn(KerzeScript.new(), feet)
					"&":
						_spawn(PapabildScript.new(), center)
					"k":
						_spawn(BewohnerScript.fuer(theme_name, bewohner, Game.level_index), feet)
						bewohner += 1
					"x":
						# zwei oder drei nebeneinander sind ein Brett
						if not bretter.has(Vector2i(x, y)):
							var n := 1
							while n < 3 and cell(x + n, y) == "x":
								n += 1
							for k in n:
								bretter[Vector2i(x + k, y)] = true
							var w := WackelScript.new()
							w.breite = float(n * T)
							w.start = Vector2((x + n * 0.5) * T, y * T)
							_spawn(w, w.start)
					"q":
						for k in 3:
							var m := MoverScript.new()
							m.kreis = k / 3.0
							m.start = center
							_spawn(m, center + Vector2.from_angle(k / 3.0 * TAU) * MoverScript.RADIUS)
					"1", "2":
						# alle gleichen nebeneinander sind ein Brett
						if cell(x - 1, y) != c:
							var t := TaktScript.new()
							while cell(x + t.breite, y) == c:
								t.breite += 1
							t.gruppe = int(c) - 1
							_spawn(t, Vector2((x + t.breite * 0.5) * T, y * T))
					"!":
						if cell(x - 1, y) != "!":
							var a := AufwindScript.new()
							while cell(x + a.breite, y) == "!":
								a.breite += 1
							a.hoehe = 1
							while a.hoehe < AufwindScript.HOCH and y - a.hoehe >= 0 and not range(a.breite).any(func(k: int) -> bool: return cell(x + k, y - a.hoehe) == "#"):
								a.hoehe += 1
							_aufwinde.append(a)
							_spawn(a, Vector2((x + a.breite * 0.5) * T, (y + 1) * T))
					"v":
						_spawn(ZapfenScript.new(), Vector2(center.x, y * T))
					"@":
						_spawn(KugelScript.new(), feet)
					"~", "I":
						var m := MoverScript.new()
						m.vertical = (c == "I")
						m.start = Vector2(x * T + T * 0.5, y * T)
						_spawn(m, m.start)
					"K":
						boss = BossScript.new()
						boss.variant = boss_variant
						_spawn(boss, feet)
						arena_left = maxf(0.0, (x - ARENA_TILES) * T)
	if not Game.weiter.is_empty():
		spawn_point = Game.weiter.pos
		_zeit = Game.weiter.zeit
		punkte = Game.weiter.punkte
		_verluste = Game.weiter.get("verluste", 1)
		_versuch = Game.weiter.get("versuch", 1)
		_geschummelt = Game.weiter.get("geschummelt", false)
		_fahne = {"pos": spawn_point, "punkte": punkte}
		Game.weiter = {}
	respawn_point = spawn_point
	if geheim:
		world.add_child(geheim)


## Zusammenhängende "%" sind eine Wand, durch die man hindurchgehen kann. Was in derselben Zeile direkt an ein "%" grenzt
## (Münzen, Gegner, Blöcke), wird mit verdeckt: "%%o+o%%" ist eine Höhle mit drei versteckten Sachen.
func _baue_scheinwaende() -> void:
	for y in rows:
		var x := 0
		while x < cols:
			var bis := x
			while bis < cols and not cell(bis, y) in [".", "#", "="]:
				bis += 1
			if "%" in grid[y].substr(x, bis - x):
				for k in range(x, bis):
					schein[Vector2i(k, y)] = true
			x = maxi(bis, x + 1)
	var fertig := {}
	for y in rows:
		for x in cols:
			if not schein.has(Vector2i(x, y)) or fertig.has(Vector2i(x, y)):
				continue
			var w := ScheinwandScript.new()
			var offen: Array[Vector2i] = [Vector2i(x, y)]
			while not offen.is_empty():
				var z: Vector2i = offen.pop_back()
				if fertig.has(z) or not schein.has(z):
					continue
				fertig[z] = true
				w.zellen[z] = true
				for r in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					offen.append(z + r)
			world.add_child(w)


## Von links nach rechts gezählt, damit der Spielstand weiß, welche schon gefunden ist
func _baue_sternmuenzen() -> void:
	sternmuenzen = 0
	for x in cols:
		for y in rows:
			if cell(x, y) == "+" and sternmuenzen < 3:
				var s := SternmuenzeScript.new()
				s.nummer = sternmuenzen
				sternmuenzen += 1
				_spawn(s, Vector2(x * T + T * 0.5, y * T + T * 0.5))


func _row_free(x: int, w: int, y: int, used: Dictionary) -> bool:
	for xx in range(x, x + w):
		if cell(xx, y) != "#" or used.has(Vector2i(xx, y)):
			return false
	return true


func _add_rect(body: StaticBody2D, r: Rect2, one_way: bool) -> void:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	cs.one_way_collision = one_way
	cs.one_way_collision_margin = 12.0
	body.add_child(cs)


func _spawn(node: Node2D, pos: Vector2) -> Node2D:
	world.add_child(node)
	node.global_position = pos
	return node


## Höhe des Bodens unter einer Stelle (für Fahne nach dem Endgegner)
func ground_y_below(x: float, from_y: float) -> float:
	var tx := floori(x / T)
	for ty in range(maxi(0, floori(from_y / T)), rows):
		if is_solid(tx, ty) or cell(tx, ty) == "=":
			return ty * T
	return level_size.y


# ---------------------------------------------------------------- Spieler

func spawn_player(entry: Dictionary, pos: Vector2, as_bubble: bool = false) -> Node:
	var p := PlayerScript.new()
	p.setup(entry)
	world.add_child(p)
	p.global_position = pos
	p.reset_safe_position()
	players.append(p)
	if as_bubble:
		p.enter_bubble(true)
	return p


func player_for_entry(entry: Dictionary) -> Node:
	for p in players:
		if p.entry == entry:
			return p
	return null


func try_join(kind: String, device: int) -> void:
	if completing or game_over or not Game.find_joined(kind, device).is_empty():
		return
	var entry := Game.add_player(kind, device)
	if entry.is_empty():
		hud.toast("Es spielen schon 4 mit!")
		return
	if alive_players().is_empty():
		spawn_player(entry, respawn_point)
	else:
		var top: float = camera.view_rect().position.y + 80
		spawn_player(entry, Vector2(camera.global_position.x, top), true)
	Sfx.play("join")
	hud.toast("%s spielt mit!" % Game.PLAYER_NAMES[entry.slot], Game.PLAYER_COLORS[entry.slot])


func toggle_kid(entry: Dictionary) -> void:
	entry.kid = not entry.kid
	var p := player_for_entry(entry)
	if p:
		p.set_kid(entry.kid)
	Sfx.play("kid")
	var msg := "Kleinkind-Modus AN" if entry.kid else "Kleinkind-Modus aus"
	hud.toast("%s: %s" % [Game.PLAYER_NAMES[entry.slot], msg], Game.PLAYER_COLORS[entry.slot])


func alive_players() -> Array:
	return players.filter(func(p: Node) -> bool: return p.is_alive())


func nearest_alive_player(pos: Vector2, exclude: Node = null) -> Node:
	var best: Node = null
	var best_d := INF
	for p in players:
		if p == exclude or not p.is_alive():
			continue
		var d := pos.distance_squared_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


## Ein Spieler hat ein Leben verloren (Treffer, Grube, Lava)
func player_died(p: Node) -> void:
	if game_over or completing:
		p.enter_bubble(true)
		return
	if boss_active and kampf_herzen_max > 0:
		_verluste += 1
		kampf_herzen -= 1
		p.enter_bubble(kampf_herzen <= 0)
		if kampf_herzen <= 0:
			_kampf_verloren()
		return
	if not Game.lose_life():
		p.enter_bubble(true)
		_game_over()
		return
	_verluste += 1
	p.enter_bubble()


func respawn_all() -> void:
	_all_bubble_time = 0.0
	var i := 0
	for p in players:
		p.respawn(respawn_point + Vector2((i - (players.size() - 1) * 0.5) * 16, 0))
		i += 1
	camera.snap_to(respawn_point + Vector2(0, -100))
	Sfx.play("pop")


## Alle Kampfherzen weg: Der Endgegner lacht, das kostet ein Leben, und gleich geht es an der Fahne vor der Arena wieder los
func _kampf_verloren() -> void:
	if not Game.lose_life():
		_game_over()
		return
	game_over = true
	_end_wonder()
	Sfx.stop_music()
	Sfx.play("gameover", 1.15)
	if boss_variant == 7:
		Sfx.papa("lachen", "kuckuck", 0.8)
	var rest: float = float(boss.hp) / float(boss.max_hp)
	hud.show_banner("Ganz knapp! Nochmal!" if rest < 0.26 else ("Schon fast geschafft!" if rest < 0.5 else "Nochmal!"), 2.4)
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = 2.4
	add_child(tm)
	tm.timeout.connect(_nochmal_kaempfen)
	tm.start()


func _nochmal_kaempfen() -> void:
	_vor_kampf.zeit = _zeit      # die Uhr läuft weiter
	Game.start_level(Game.level_index, _vor_kampf)


func _game_over() -> void:
	if game_over:
		return
	game_over = true
	_end_wonder()
	Sfx.stop_music()
	Sfx.play("gameover")
	hud.show_banner("Game Over", 2.5)
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = 2.5
	add_child(tm)
	tm.timeout.connect(_show_game_over_menu)
	tm.start()


func _show_game_over_menu() -> void:
	menu.open_menu("Keine Leben mehr!", ["Nochmal versuchen" if _vor_kampf.is_empty() else "Nochmal kämpfen", "Zur Weltkarte"], _on_game_over_choice, false)


func _on_game_over_choice(i: int) -> void:
	Game.lives = Game.start_leben()
	if i == 1:
		Game.goto_map()
	elif _vor_kampf.is_empty():
		Game.start_level(Game.level_index)
	else:
		_nochmal_kaempfen()


# ---------------------------------------------------------------- Eingabe

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		var entry := Game.find_joined("joy", event.device)
		if event.button_index == JOY_BUTTON_START:
			open_pause()
			get_viewport().set_input_as_handled()
		elif entry.is_empty():
			if event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]:
				try_join("joy", event.device)
		elif event.button_index == JOY_BUTTON_BACK:
			toggle_kid(entry)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_P, KEY_MENU:
				open_pause()
				get_viewport().set_input_as_handled()
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_UP:
				try_join("kb1", 0)
			KEY_W:
				try_join("kb2", 0)
			KEY_BACKSPACE:
				var e1 := Game.find_joined("kb1", 0)
				if not e1.is_empty():
					toggle_kid(e1)
			KEY_TAB:
				var e2 := Game.find_joined("kb2", 0)
				if not e2.is_empty():
					toggle_kid(e2)


func _notification(what: int) -> void:
	# Zurück-Taste auf der Fire-TV-Fernbedienung / Android: Pause statt Beenden
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for d in Input.get_connected_joypads():
			if Input.is_joy_button_pressed(d, JOY_BUTTON_B):
				return
		if menu.visible:
			menu.cancel()
		else:
			open_pause()


func open_pause(auswahl: int = 0) -> void:
	if completing or game_over or menu.visible or _was.visible:
		return
	menu.open_menu(Witze.pausentitel() if auswahl == 0 else "Pause", ["Weiter spielen", "Level neu starten", "Zur Weltkarte", "Schwierigkeit: " + Game.STUFEN[Game.schwierigkeit], "Was ist was?", "Spiel beenden"]
			+ (["Schummelzettel"] if Schummeln.bekannt else []), _on_pause_choice, true,
			["A = springen    X/B = rennen & Blasen", "Y = winken, Kissen tragen    nach unten = pupsen", "Select/View = Kleinkind-Modus"])
	menu.sel = auswahl


func _on_pause_choice(i: int) -> void:
	match i:
		1: Game.start_level(Game.level_index)
		2: Game.goto_map()
		3:
			Game.naechste_stufe()
			open_pause(3)
		4: _was.zeige()
		5: get_tree().quit()
		6: Schummeln.zettel(menu)


# ---------------------------------------------------------------- Spielablauf

func _physics_process(delta: float) -> void:
	takt += delta
	takt_runde += delta / TaktScript.dauer()
	if geheim and geheim.drin:
		# im Geheimraum stehen Uhr, Feuersturm und Endgegner still
		_check_offscreen(delta)
		_check_all_bubbles(delta)
		return
	if not completing and not players.is_empty():
		_zeit += delta
	_check_offscreen(delta)
	_check_all_bubbles(delta)
	_check_boss_trigger()
	_cameo_tick(delta)
	if feuersturm:
		_storm_tick(delta)


func _process(delta: float) -> void:
	if _stopp_bis > 0 and Time.get_ticks_usec() >= _stopp_bis:
		_stopp_ende()
	Game.bg_view = camera.global_position
	if boss_active and is_instance_valid(boss):
		Sfx.boss_stand(float(boss.hp) / boss.max_hp)
	Game.bg_wonder = wonder_time > 0.0 or klangwelt
	if wonder_time > 0.0:
		wonder_time -= delta
		_rain_timer -= delta
		if _rain_timer <= 0.0:
			_rain_timer = 0.16
			var r: Rect2 = camera.view_rect()
			var c := CoinScript.new()
			c.falling = true
			_spawn(c, Vector2(randf_range(r.position.x + 30, r.end.x - 30), r.position.y - 30))
		if wonder_time <= 0.0:
			_end_wonder()


func _check_offscreen(delta: float) -> void:
	# Wer weit zurückfällt, wird zur Blase und schwebt zu den anderen (kostet kein Leben).
	if players.size() < 2 or completing or game_over:
		return
	var rect: Rect2 = camera.view_rect().grow(60)
	for p in players:
		if not p.is_normal() or p.global_position.y > level_size.y:
			p.offscreen_time = 0.0
			continue
		if rect.has_point(p.global_position + Vector2(0, -24)):
			p.offscreen_time = 0.0
		else:
			p.offscreen_time += delta
			if p.offscreen_time > 0.7:
				p.enter_bubble()


func _check_all_bubbles(delta: float) -> void:
	# Sind alle in Blasen, geht's am letzten Checkpoint weiter.
	if players.is_empty() or completing or game_over:
		return
	if alive_players().is_empty():
		_all_bubble_time += delta
		if _all_bubble_time > 1.6:
			respawn_all()
	else:
		_all_bubble_time = 0.0


func is_near_view(pos: Vector2, margin: float) -> bool:
	return camera.view_rect().grow(margin).has_point(pos)


func set_checkpoint(pos: Vector2) -> void:
	respawn_point = pos
	_fahne = {"pos": pos, "punkte": punkte}
	hud.toast("Checkpoint!")


## Die Spielzeit ist um: Hier geht es beim nächsten Mal weiter. {} = Level geschafft, verloren oder noch keine Fahne erreicht
func stand_zum_merken() -> Dictionary:
	if completing or boss_done or (game_over and _vor_kampf.is_empty()):
		return {}
	var stand := _fahne if _vor_kampf.is_empty() else _vor_kampf
	if stand.is_empty():
		return {}
	return {"pos": stand.pos, "punkte": stand.punkte, "zeit": _zeit, "verluste": _verluste,
			"versuch": stand.get("versuch", _versuch), "geschummelt": schummel.geschummelt}


func hit_enemies_above(block_center: Vector2) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_defeated():
			continue
		if absf(e.global_position.x - block_center.x) < 40.0 and absf(e.global_position.y - (block_center.y - T * 0.5)) < 24.0:
			e.defeat()


# ---------------------------------------------------------------- Kurzer Zeitstopp bei großen Treffern

var _stopp_bis := 0
var _stopp_vorher := 1.0


func hit_stop(dauer: float) -> void:
	if _stopp_bis == 0:
		_stopp_vorher = Engine.time_scale
	_stopp_bis = maxi(_stopp_bis, Time.get_ticks_usec() + int(dauer * 1000000.0))
	Engine.time_scale = minf(Engine.time_scale, 0.05)


func _stopp_ende() -> void:
	if _stopp_bis > 0:
		Engine.time_scale = _stopp_vorher
		_stopp_bis = 0


func _exit_tree() -> void:
	_stopp_ende()
	if Game.main == self:
		Game.main = null


# ---------------------------------------------------------------- Wunder-Zeit

func start_wonder() -> void:
	wonder_time = WONDER_DURATION
	gravity_scale = 0.5
	_rain_timer = 0.0
	Sfx.play("wonder")
	Sfx.set_music_speed(1.12)
	hud.flash()
	hud.show_banner("Wunder-Zeit!", 2.0)
	hud.toast("Ihr springt doppelt so hoch: Holt die Münzen ganz oben!", Color("ffd23b"), 3.5)


func _end_wonder() -> void:
	wonder_time = 0.0
	gravity_scale = 1.0
	Sfx.set_music_speed(1.0)


# ---------------------------------------------------------------- Endgegner

func _check_boss_trigger() -> void:
	if boss == null or boss_active or boss_done or completing or game_over or not is_instance_valid(boss):
		return
	# auf den letzten 25 Kacheln vor der Arena klopft das Herz
	var vorn := -INF
	for p in alive_players():
		vorn = maxf(vorn, p.global_position.x)
	Sfx.vor_boss(1.0 - (arena_left - vorn) / (25.0 * T) if arena_left > 8.0 * T and vorn > -INF else 0.0)
	for p in alive_players():
		if p.global_position.x > arena_left + 2 * T:
			_start_boss_fight()
			return


func _start_boss_fight() -> void:
	boss_active = true
	_vor_kampf = {"pos": respawn_point, "punkte": punkte, "versuch": _versuch + 1}
	kampf_herzen_max = Game.boss_herzen()
	kampf_herzen = kampf_herzen_max
	camera.lock_x(arena_left, level_size.x)
	_add_rect(terrain, Rect2(arena_left - T, -2000, T, level_size.y + 2000), false)
	respawn_point = Vector2(arena_left + 2.5 * T, ground_y_below(arena_left + 2.5 * T, 0))
	boss.activate()
	Sfx.play_boss(boss_variant)
	hud.show_banner(boss.display_name, 2.5, 0.2)   # weit oben, damit man den Endgegner sieht
	if kampf_herzen_max > 0:
		hud.toast("Eure %d Kampfherzen!" % kampf_herzen_max if _versuch == 1 else "%d. Versuch" % _versuch, Color("ff8aa8"))


func boss_defeated(pos: Vector2) -> void:
	boss_active = false
	boss_done = true
	Sfx.boss_sieg(boss_variant)
	hud.show_banner("Gewonnen!", 2.5)
	camera.shake(10.0, 0.6)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_defeated():
			e.defeat()
	# Zielfahne fällt vom Himmel
	var fx := clampf(pos.x, arena_left + 3 * T, level_size.x - 3 * T)
	var gy := ground_y_below(fx, 0)
	var f := FlagScript.new()
	f.goal = true
	_spawn(f, Vector2(fx, gy - 700))
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(f, "global_position:y", gy, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Ziel

func level_complete() -> void:
	if completing or game_over:
		return
	completing = true
	_end_wonder()
	_abrechnung()
	Game.level_won()
	if Game.demo:
		print("[demo] Level geschafft: ", level_name, " nach ", Time.get_ticks_msec() / 1000.0, " s")
	for p in players:
		p.celebrate()
	Sfx.stop_music(true)
	Sfx.play("goal")
	var is_final: bool = not Game.has_next_level() and not Game.levels[Game.level_index].geheim
	hud.show_banner("Alle Welten gerettet!" if is_final else "Super gemacht!", 7.0 if is_final else 5.0)
	var r: Rect2 = camera.view_rect()
	Fx.confetti(world, Vector2(r.get_center().x, r.position.y - 20), r.size.x)
	Effekte.feuerwerk(world, r, 14 if is_final else 7, 6.0 if is_final else 4.0)
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = 7.0 if is_final else 5.0
	add_child(tm)
	tm.timeout.connect(_after_complete)
	tm.start()


## Punkte zusammenzählen: Gesammeltes, Zeit-Bonus, "alle heil" und die Schwierigkeit
func _abrechnung() -> void:
	var zeit := maxi(0, 240 - int(_zeit)) * 5
	var heil := 500 if _verluste == 0 else 0
	var mal: float = [1.0, 1.5, 2.0][Game.schwierigkeit]
	var gesamt := roundi((punkte + zeit + heil) * mal)
	var zeilen: Array = [["Gesammelt", punkte], ["Zeit-Bonus", zeit]]
	if heil > 0:
		zeilen.append(["Alle heil geblieben", heil])
	if schummel.geschummelt:
		hud.zeige_abrechnung(zeilen, mal, gesamt, "Geschummelt! Zählt nicht für die Bestenliste.")
		return
	var info: Dictionary = Game.levels[Game.level_index]
	if info.geheim:
		# das Klangland gehört zu keiner Welt und zu keiner Bestenliste
		hud.zeige_abrechnung(zeilen, mal, gesamt, "")
		return
	Game.lauf_melden(Game.level_index, gesamt)
	var summe: int = Game.lauf_summe(info.world)
	hud.zeige_abrechnung(zeilen, mal, gesamt, "" if info.num == 1 else "%s zusammen: %s" % [Game.WORLDS[info.world].name, Game.zahl(summe)])
	if info.boss:
		# Welt geschafft: Runde ist zu Ende, die nächste beginnt bei null
		if Game.platz_fuer(info.world, summe) >= 0 and not Game.demo:
			_rekord = summe
		Game.lauf.erase(Game.WORLDS[info.world].theme)


func _after_complete() -> void:
	if _rekord > 0:
		_liste.frage_namen(Game.levels[Game.level_index].world, _rekord)
		return
	if Game.demo and Game.has_next_level():
		Game.start_level(Game.level_index + 1)
	else:
		Game.goto_map()


# ---------------------------------------------------------------- Kuckuck-Einlage

## Papa taucht genau 3-mal im ganzen Spiel auf, jedes Mal anders. "-- --kuckuck=ballon" erzwingt es zum Testen.
const CAMEOS := {"level_02": "boden", "level_10": "oben", "level_20": "ballon"}


func _plan_cameo() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kuckuck"):
			_cameo_art = a.get_slice("=", 1) if "=" in a else "boden"
			_cameo_t = 2.5
			return
	var datei: String = Game.levels[Game.level_index].file.get_file().get_basename()
	if CAMEOS.has(datei):
		_cameo_art = CAMEOS[datei]
		_cameo_t = 22.0


func _cameo_tick(delta: float) -> void:
	if _cameo_t < 0.0 or completing or game_over or boss_active or menu.visible or players.is_empty():
		return
	_cameo_t -= delta
	if _cameo_t > 0.0:
		return
	_cameo_t = -1.0 if spawn_cameo() else 2.0


## Sucht vor den Spielern ein Stück festen Boden und lässt Papa dort herausschauen.
func spawn_cameo() -> bool:
	if not get_tree().get_nodes_in_group("cameo").is_empty():
		return false
	var r: Rect2 = camera.view_rect()
	if _cameo_art != "boden":
		var c := CameoScript.new()
		c.art = _cameo_art
		_spawn(c, Vector2(r.get_center().x + r.size.x * 0.15, r.position.y))
		return true
	for attempt in 10:
		var x := r.get_center().x + randf_range(90.0, r.size.x * 0.4)
		x = (floorf(x / T) + 0.5) * T
		var gy := ground_y_below(x, r.position.y + 80.0)
		if gy >= level_size.y or gy > r.end.y - 40.0 or gy < r.position.y + 170.0:
			continue
		var tx := floori(x / T)
		var ty := floori(gy / T)
		if cell(tx, ty) != "#" or not cell(tx, ty - 1) in [".", "b", "f", "o"] or not cell(tx, ty - 2) in [".", "o"]:
			continue
		var near := false
		for p in players:
			if absf(p.global_position.x - x) < 70.0:
				near = true
		if near:
			continue
		_spawn(CameoScript.new(), Vector2(x, gy))
		return true
	return false


# ---------------------------------------------------------------- Feuersturm

## Alle paar Sekunden fliegt ein großer Feuerball von rechts durchs Bild (mit Vorwarnung),
## und aus der Lava springen Feuerbälle hoch.
func _storm_tick(delta: float) -> void:
	if completing or game_over or boss_active or menu.visible:
		return
	var lead: Node2D = null
	for p in players:
		if p.is_normal() and (lead == null or p.global_position.x > lead.global_position.x):
			lead = p
	if lead == null:
		return
	_storm_t -= delta
	if _storm_t <= 0.0:
		_storm_t = randf_range(3.2, 4.6)
		var gy := ground_y_below(lead.global_position.x, lead.global_position.y - 40.0)
		if gy < level_size.y:
			# tief = drüberspringen, hoch = nicht springen
			var high := randf() < 0.4
			var y := gy - (118.0 if high else 26.0)
			var w := StormScript.new()
			world.add_child(w)
			w.setup(y)
	_lava_t -= delta
	if _lava_t <= 0.0:
		_lava_t = randf_range(1.2, 2.2)
		var r: Rect2 = camera.view_rect()
		var cand: Array[Vector2i] = []
		for c in _lava_cells:
			var px := c.x * T + T * 0.5
			if px > r.position.x + 40.0 and px < r.end.x - 40.0:
				cand.append(c)
		if not cand.is_empty():
			var c: Vector2i = cand[randi() % cand.size()]
			var j := StormScript.new()
			world.add_child(j)
			j.setup_lava(Vector2(c.x * T + T * 0.5, c.y * T + 6.0))
