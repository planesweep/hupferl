extends Node
## Globaler Spielzustand (Autoload "Game").
## Bleibt zwischen Levels erhalten: Mitspieler, Leben, Münzen, Spielstand.

const TILE := 48
const START_LIVES := 5
const COINS_FOR_LIFE := 100
const SAVE_PATH := "user://spielstand.cfg"

## Welten und ihre Levels (Dateien in res://levels/). Das letzte Level jeder Welt ist der Endgegner.
const WORLDS := [
	{"name": "Wiesenwelt", "theme": "wiese", "color": Color("5cc94a"),
		"levels": ["level_01", "level_02", "level_03", "level_04"]},
	{"name": "Schneewelt", "theme": "schnee", "color": Color("7cc4f2"),
		"levels": ["level_05", "level_06", "level_07", "level_08"]},
	{"name": "Wasserwelt", "theme": "wasser", "color": Color("2fb6d6"),
		"levels": ["level_16", "level_17", "level_18", "level_19"]},
	{"name": "Wolkenwelt", "theme": "wolken", "color": Color("a993f2"),
		"levels": ["level_09", "level_10", "level_11", "level_12"]},
	{"name": "Vulkanwelt", "theme": "vulkan", "color": Color("ff7a3c"),
		"levels": ["level_13", "level_14", "level_25", "level_15"]},
	{"name": "Drachenwelt", "theme": "drache", "color": Color("d04aa0"),
		"levels": ["level_20", "level_21", "level_22", "level_26", "level_23"]},
	{"name": "Finale", "theme": "finale", "color": Color("ff5fa8"),
		"levels": ["level_27", "level_24"]},
]

## Das Klangland: geheime Welt mit einem Level, hängt hinter den anderen in "levels" (geheim = true) und auf der Karte neben der Wolkenwelt.
## Offen, sobald alle Klangstein-Lieder der normalen Level gefunden sind.
const KLANGLAND := "klangland"

const MAX_PLAYERS := 4
const PLAYER_COLORS := [Color("e8413c"), Color("f2c230"), Color("3cc45a"), Color("2f86e8")]
const PLAYER_NAMES := ["Leo", "Panti", "Pandi", "Wuffi"]   # Halstuch: Löwe rot, Panther gelb, Panda grün, Welpe blau

## Alle Levels hintereinander: {"file", "world", "num", "label", "boss", "name", "mood", "geheim", "lied"}
## lied = hier gibt es ein Klangstein-Lied zu finden (scripts/klangspiel.gd)
var levels: Array = []
var normale := 0           # so viele davon stehen auf dem normalen Weg, dahinter kommt nur noch das Klangland
var level_index := 0
var map_cursor := -1

var coins := 0
var lives := START_LIVES
var unlocked := 1          # so viele Levels sind freigeschaltet
var completed := {}        # Level-Index -> true
var geheimnisse := {}      # gefundene Geheimräume: Name der Welt (theme) -> true
var bestenliste := {}      # Name der Welt (theme) -> [{"name", "punkte", "figuren", "stufe"}], bester zuerst
var weiter := {}           # nach Game Over beim Endgegner: pos, zeit, punkte (siehe start_level)
var sternmuenzen := {}     # Level (Dateiname) -> gefundene Sternmünzen als Bits (1, 2, 4)
var klaenge := {}          # Level (Dateiname) -> true: Klangstein-Lied gefunden
var klangland_frei := false   # vom Eltern-Trick aufgesperrt
var lauf := {}             # laufende Runde: theme -> {Level: Punkte}, wird nach dem Endgegner eingetragen
var schwierigkeit := 0     # 0 = leicht, 1 = normal, 2 = schwer

const STUFEN := ["Leicht", "Normal", "Schwer"]
const STUFEN_TEXT := ["Viele Leben, gemütliche Gegner", "Genau richtig", "Wenig Leben, flinke Gegner"]

## Mitspieler. Jeder Eintrag: {"kind": "joy"/"kb1"/"kb2"/"bot", "device", "kid", "slot", "form"}
var joined: Array = []

## Referenz auf die laufende Level-Szene (main.gd), sonst null
var main: Node = null

var leicht := false         # leichte Grafik für Fire TV: Boden vorgerechnet, Hintergrund kleiner ("-- --leicht" am PC)
var demo := false           # Computer-Spieler (Start mit "-- --demo")
var direct_start := false   # gleich ins Level statt auf die Weltkarte

var font: Font
var spielzeit: Node         # wie lange heute noch gespielt werden darf

## Für den Hintergrund (wird von Level und Weltkarte gesetzt)
var bg_theme := "wiese"
var bg_view := Vector2.ZERO
var bg_wonder := false
var bg_mood := 0.0      # 0 = fröhlich hell ... 1 = düster und gewittrig
var bg_boss := false    # Burg im Hintergrund


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists("res://fonts/Andika-Bold.ttf"):
		font = load("res://fonts/Andika-Bold.ttf")
	else:
		font = ThemeDB.fallback_font
	_build_level_list()
	load_progress()
	var args := OS.get_cmdline_user_args()
	leicht = OS.has_feature("mobile") or args.has("--leicht")
	if leicht:
		# alles in 1280x720 rechnen und erst zum Schluss vergrößern
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	demo = args.has("--demo")
	direct_start = demo
	for a in args:
		if a.begins_with("--level="):
			level_index = clampi(int(a.substr(8)) - 1, 0, levels.size() - 1)
			direct_start = true
	if args.has("--alles-frei"):
		unlock_all()
	if demo:
		lives = 99
	spielzeit = load("res://scripts/spielzeit.gd").new()   # erst hier: braucht selbst Game und Sfx
	add_child(spielzeit)
	map_cursor = spielzeit.offenes_level()
	# Fertiges Spiel am PC gleich im Vollbild starten (im Editor nicht).
	if not OS.has_feature("editor") and not demo and OS.get_name() in ["Windows", "Linux", "macOS"]:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## Hintergrund einhängen. Bei leichter Grafik in ein kleines Bild gerechnet und vergrößert (er ist ohnehin weich).
func hintergrund_in(ebene: CanvasLayer, teile: Array[Node]) -> void:
	if not leicht:
		for t in teile:
			ebene.add_child(t)
		return
	var gross := get_viewport().get_visible_rect().size
	var klein := SubViewport.new()
	klein.size = Vector2i(gross * 0.5)
	klein.size_2d_override = Vector2i(gross)
	klein.size_2d_override_stretch = true
	klein.disable_3d = true
	klein.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	ebene.add_child(klein)
	for t in teile:
		klein.add_child(t)
	var bild := TextureRect.new()
	bild.texture = klein.get_texture()
	bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	ebene.add_child(bild)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


# ---------------------------------------------------------------- Levels

func _build_level_list() -> void:
	var total := 0
	for w in WORLDS.size():
		total += WORLDS[w].levels.size()
	for w in WORLDS.size():
		var lv: Array = WORLDS[w].levels
		for n in lv.size():
			var path := "res://levels/%s.txt" % lv[n]
			var head := _read_header(path)
			var boss: bool = n == lv.size() - 1
			# Stimmung: von Level zu Level etwas düsterer, Endgegner noch ein bisschen mehr
			var mood := float(levels.size()) / maxf(1.0, total - 1.0) * 0.85 + (0.15 if boss else 0.0)
			if head.has("stimmung"):
				mood = float(head.stimmung)
			levels.append({
				"file": path, "world": w, "num": n + 1,
				"label": "%d-%d" % [w + 1, n + 1],
				"boss": boss,
				"name": head.get("name", "?"),
				"mood": clampf(mood, 0.0, 1.0),
				"geheim": false,
				"lied": head.has("melodien"),
			})
	normale = levels.size()
	var pfad := "res://levels/%s.txt" % KLANGLAND
	var kopf := _read_header(pfad)
	var welt := WORLDS.find_custom(func(w: Dictionary) -> bool: return w.theme == kopf.get("thema", "wolken"))
	levels.append({"file": pfad, "world": welt, "num": 0, "label": "Geheime Welt", "boss": false, "name": kopf.get("name", "?"), "mood": float(kopf.get("stimmung", "0")),
			"geheim": true, "lied": false})


func _read_header(path: String) -> Dictionary:
	var out := {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line := f.get_line()
		if not line.begins_with(";"):
			break
		var kv := line.substr(1).split("=", true, 1)
		if kv.size() == 2:
			out[kv[0].strip_edges().to_lower()] = kv[1].strip_edges()
	return out


## ab = {} ganz von vorn, sonst dort weitermachen, wo der Endgegner einen besiegt hat (main.gd, _start_boss_fight)
func start_level(i: int, ab: Dictionary = {}) -> void:
	weiter = ab
	level_index = clampi(i, 0, levels.size() - 1)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func goto_map() -> void:
	get_tree().paused = false
	main = null
	get_tree().change_scene_to_file("res://scenes/map.tscn")


## Spielzeit für heute ist um
func feierabend() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	main = null
	get_tree().change_scene_to_file("res://scenes/feierabend.tscn")


func level_won() -> void:
	completed[level_index] = true
	if levels[level_index].geheim:
		map_cursor = level_index
	else:
		unlocked = maxi(unlocked, mini(level_index + 2, normale))
		map_cursor = mini(level_index + 1, normale - 1)
	save_progress()


func has_next_level() -> bool:
	return level_index + 1 < normale


func unlock_all() -> void:
	unlocked = normale
	klangland_frei = true
	save_progress()


# ---------------------------------------------------------------- Münzen & Leben

func add_coins(n: int = 1) -> void:
	coins += n
	punkte_dazu(n * 10)
	while coins >= COINS_FOR_LIFE:
		coins -= COINS_FOR_LIFE
		add_life()


func add_life() -> void:
	lives = mini(lives + 1, 99)
	Sfx.play("life")
	if main:
		main.hud.toast("+1 Leben!", Color("ff5a7a"))


## Zieht ein Leben ab. Gibt false zurück, wenn keine Leben mehr da waren (Game Over).
func lose_life() -> bool:
	if lives <= 0:
		return false
	lives -= 1
	return true


# ---------------------------------------------------------------- Mitspieler

func find_joined(kind: String, device: int) -> Dictionary:
	for j in joined:
		if j.kind == kind and j.device == device:
			return j
	return {}


func free_slot() -> int:
	for s in MAX_PLAYERS:
		var used := false
		for j in joined:
			if j.slot == s:
				used = true
		if not used:
			return s
	return -1


func add_player(kind: String, device: int) -> Dictionary:
	var slot := free_slot()
	if slot < 0:
		return {}
	var entry := {"kind": kind, "device": device, "kid": false, "slot": slot, "form": "normal"}
	joined.append(entry)
	return entry


# ---------------------------------------------------------------- Spielstand

## Merkt sich einen Geheimraum (Name der Welt). true = zum ersten Mal gefunden
func finde_geheimnis(theme: String) -> bool:
	if geheimnisse.has(theme):
		return false
	geheimnisse[theme] = true
	save_progress()
	return true


## Alle sieben gefunden? Dann tragen die Figuren goldene Kronen
func alle_geheimnisse() -> bool:
	return geheimnisse.size() >= WORLDS.size()


## Sternmünzen: drei je Level, nummer = 0 bis 2
func hat_sternmuenze(i: int, nummer: int) -> bool:
	return int(sternmuenzen.get(level_id(i), 0)) & (1 << nummer) != 0


## true = zum ersten Mal gefunden
func finde_sternmuenze(i: int, nummer: int) -> bool:
	if hat_sternmuenze(i, nummer):
		return false
	sternmuenzen[level_id(i)] = int(sternmuenzen.get(level_id(i), 0)) | (1 << nummer)
	save_progress()
	return true


func zahl_sternmuenzen(i: int) -> int:
	var n := 0
	for k in 3:
		n += int(hat_sternmuenze(i, k))
	return n


## Wie viele Klangstein-Lieder gibt es zu finden?
func klang_zahl() -> int:
	return levels.filter(func(l: Dictionary) -> bool: return l.lied).size()


## Klangstein-Lied dieses Levels nachgespielt. true = zum ersten Mal
func finde_klang(i: int) -> bool:
	if klaenge.has(level_id(i)):
		return false
	klaenge[level_id(i)] = true
	save_progress()
	return true


func klangland_offen() -> bool:
	return klangland_frei or klaenge.size() >= klang_zahl()


## Nummer des Klanglands in "levels"
func klangland() -> int:
	return normale


# ---------------------------------------------------------------- Punkte und Bestenliste

const PLAETZE := 5


func punkte_dazu(n: int) -> void:
	if main and not main.completing:
		main.punkte += n


## 12345 -> "12.345"
func zahl(n: int) -> String:
	var s := str(n)
	var aus := ""
	while s.length() > 3:
		aus = "." + s.right(3) + aus
		s = s.left(-3)
	return s + aus


## Bestes Ergebnis je Level zählt, bis der Endgegner der Welt besiegt ist
func lauf_melden(i: int, punkte: int) -> void:
	var theme: String = WORLDS[levels[i].world].theme
	var l: Dictionary = lauf.get(theme, {})
	l[level_id(i)] = maxi(punkte, l.get(level_id(i), 0))
	lauf[theme] = l


func lauf_summe(welt: int) -> int:
	var summe := 0
	for p in lauf.get(WORLDS[welt].theme, {}).values():
		summe += int(p)
	return summe


## Welcher Platz wäre das? -1 = nicht unter den besten fünf
func platz_fuer(welt: int, punkte: int) -> int:
	var liste: Array = bestenliste.get(WORLDS[welt].theme, [])
	for i in liste.size():
		if punkte > int(liste[i].punkte):
			return i
	return liste.size() if liste.size() < PLAETZE else -1


func eintragen(welt: int, name_: String, punkte: int) -> int:
	var i := platz_fuer(welt, punkte)
	if i >= 0:
		var liste: Array = bestenliste.get(WORLDS[welt].theme, [])
		liste.insert(i, {"name": name_, "punkte": punkte, "stufe": schwierigkeit, "figuren": joined.map(func(e: Dictionary) -> int: return e.slot)})
		bestenliste[WORLDS[welt].theme] = liste.slice(0, PLAETZE)
		save_progress()
	return i


## Schon einmal eingetragene Namen, damit Kinder nicht jedes Mal tippen müssen
func bekannte_namen() -> Array:
	var aus: Array = []
	for liste in bestenliste.values():
		for e in liste:
			if not aus.has(e.name):
				aus.append(e.name)
	return aus.slice(-5)


# ---------------------------------------------------------------- Schwierigkeit

func start_leben() -> int:
	return [9, START_LIVES, 3][schwierigkeit]


## Kampfherzen: So viele Treffer verträgt das Team bei einem Endgegner, danach geht es an der Fahne davor neu los.
## 0 = keine (bei Leicht verliert man wie sonst Leben, und der Endgegner bleibt angeschlagen)
func boss_herzen() -> int:
	var spieler := joined.filter(func(e: Dictionary) -> bool: return not e.kid).size()
	return 0 if schwierigkeit == 0 or spieler == 0 else [0, 3, 3][schwierigkeit] + 2 * (spieler - 1)


## So schnell sind Gegner im Vergleich zu normal
func gegner_tempo() -> float:
	return [0.72, 1.0, 1.25][schwierigkeit]


## Trefferpunkte eines Endgegners. Jeder weitere Mitspieler macht ihn etwas zäher (wer im Kleinkind-Modus spielt, zählt nicht).
func boss_leben(allein: int) -> int:
	var spieler := joined.filter(func(e: Dictionary) -> bool: return not e.kid).size()
	return maxi(3, roundi(allein * (1.0 + 0.15 * maxi(0, spieler - 1))))


## So schnell sind Endgegner im Vergleich zu normal
func boss_tempo() -> float:
	return [0.85, 1.08, 1.18][schwierigkeit]


## So lange (Sekunden) hat man Zeit zum Draufspringen, wenn ein Endgegner schwindelig ist oder ausruht
func boss_pause(normal: float) -> float:
	return normal * [1.35, 0.95, 0.88][schwierigkeit]


## So lange ist man nach einem Treffer geschützt
func schutzzeit() -> float:
	return [2.6, 1.6, 1.2][schwierigkeit]


func naechste_stufe() -> void:
	var vorher := start_leben()
	schwierigkeit = (schwierigkeit + 1) % STUFEN.size()
	if lives == vorher or schwierigkeit == 0:
		lives = maxi(lives, start_leben()) if schwierigkeit == 0 else start_leben()
	save_progress()
	Sfx.play("coin", [1.4, 1.1, 0.8][schwierigkeit])


# ---------------------------------------------------------------- Speichern

## Dateiname eines Levels ohne Endung, z. B. "level_07"
func level_id(i: int) -> String:
	return levels[i].file.get_file().get_basename()


## Platz eines Levels in der Reihenfolge, -1 wenn es das nicht gibt
func level_nummer(id: String) -> int:
	for i in levels.size():
		if level_id(i) == id:
			return i
	return -1


func save_progress() -> void:
	if demo:
		return
	var cfg := ConfigFile.new()
	# Dateinamen statt Nummern: so dürfen später Levels eingefügt werden
	cfg.set_value("fortschritt", "bis_level", level_id(unlocked - 1))
	cfg.set_value("fortschritt", "geschaffte_level", completed.keys().map(level_id))
	cfg.set_value("fortschritt", "geheimnisse", geheimnisse.keys())
	cfg.set_value("fortschritt", "sternmuenzen", sternmuenzen)
	cfg.set_value("fortschritt", "klaenge", klaenge.keys())
	cfg.set_value("fortschritt", "klangland_frei", klangland_frei)
	cfg.set_value("bestenliste", "listen", bestenliste)
	cfg.set_value("bestenliste", "lauf", lauf)
	cfg.set_value("einstellung", "schwierigkeit", schwierigkeit)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	# "ostereier" aus älteren Spielständen zählt nicht mehr
	var themen := WORLDS.map(func(w: Dictionary) -> String: return w.theme)
	for id in cfg.get_value("fortschritt", "geheimnisse", []):
		if id in themen:
			geheimnisse[id] = true
	schwierigkeit = clampi(int(cfg.get_value("einstellung", "schwierigkeit", 0)), 0, STUFEN.size() - 1)
	sternmuenzen = cfg.get_value("fortschritt", "sternmuenzen", {})
	for id in cfg.get_value("fortschritt", "klaenge", []):
		if level_nummer(id) >= 0 and levels[level_nummer(id)].lied:
			klaenge[id] = true
	klangland_frei = cfg.get_value("fortschritt", "klangland_frei", false)
	bestenliste = cfg.get_value("bestenliste", "listen", {})
	lauf = cfg.get_value("bestenliste", "lauf", {})
	lives = start_leben()
	var bis: String = cfg.get_value("fortschritt", "bis_level", "")
	unlocked = clampi(level_nummer(bis) + 1, 1, normale)
	for id in cfg.get_value("fortschritt", "geschaffte_level", []):
		if level_nummer(id) >= 0:
			completed[level_nummer(id)] = true
			# falls "bis_level" fehlt oder umbenannt wurde: hinter einem geschafften Level geht es immer weiter
			if not levels[level_nummer(id)].geheim:
				unlocked = maxi(unlocked, mini(level_nummer(id) + 2, normale))
