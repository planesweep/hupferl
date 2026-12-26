extends SceneTree
## Spielzeit am Tag: zählen, ansagen, Feierabend, am nächsten Tag an der Fahne weiter. Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_spielzeit.gd

## Die Prüfung dreht selbst an Uhr und Kalender. Als Text, weil Game beim Start dieser Datei noch nicht da ist
const UHR := """extends "res://scripts/spielzeit.gd"
var datum := ""
func heute() -> String:
	return datum
func _process(_d: float) -> void:
	pass
"""

var _fehler := 0
var _g: Node
var _u: Node


func _initialize() -> void:
	_los.call_deferred()


func _pruefe(gut: bool, text: String) -> void:
	print("ok   " if gut else "FEHLER  ", text)
	_fehler += int(not gut)


func _warte(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func _level(i: int, ab: Dictionary = {}) -> Node:
	_g.main = null
	_g.start_level(i, ab)
	while _g.main == null or _g.main.players.is_empty():
		await process_frame
	await _warte(0.3)
	return _g.main


## Neu gestartetes Spiel: frische Uhr, die nur die Datei kennt
func _neue_uhr(datum: String) -> void:
	if _u:
		_g.remove_child(_u)
		_u.free()
	else:
		_g.remove_child(_g.spielzeit)
		_g.spielzeit.free()
	var s := GDScript.new()
	s.source_code = UHR
	s.reload()
	_u = s.new()
	_u.datum = datum
	_g.spielzeit = _u
	_g.add_child(_u)
	_u.grenze = _u.MINUTEN * 60.0


func _szene() -> String:
	return current_scene.scene_file_path.get_file() if current_scene else ""


func _fahnen(m: Node) -> Array:
	var liste := m.find_children("*", "Area2D", true, false).filter(func(f: Node) -> bool:
		return f.get_script() and f.get_script().resource_path.ends_with("flag.gd") and not f.goal)
	liste.sort_custom(func(a: Node, b: Node) -> bool: return a.global_position.x < b.global_position.x)
	return liste.map(func(f: Node) -> Vector2: return f.global_position)


func _hin(m: Node, pos: Vector2) -> void:
	for p in m.players:
		p.global_position = pos
	await _warte(0.3)


func _los() -> void:
	_g = root.get_node("Game")
	if FileAccess.file_exists(_g.SAVE_PATH) or FileAccess.file_exists("user://spielzeit.cfg"):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	_pruefe(not _g.spielzeit.an(), "bei Prüfungen ohne Fenster ist die Grenze aus")
	_neue_uhr("2026-12-26")
	_pruefe(_u.an() and _u.rest() == 1500.0, "25 Minuten am Tag")
	for i in 2:
		_g.add_player("bot", 90 + i)

	# Zählen
	var m: Node = await _level(1)
	for i in 60:
		_u.tick(1.0)
	_pruefe(absf(_u.verbraucht - 60.0) < 0.1, "im Level zählt jede Sekunde")
	m.open_pause()
	for i in 60:
		_u.tick(1.0)
	_pruefe(absf(_u.verbraucht - 60.0) < 0.1, "Pause zählt nicht")
	m.menu.close()
	_g.goto_map()
	await _warte(0.5)
	_u.tick(1.0)
	_pruefe(absf(_u.verbraucht - 61.0) < 0.1, "die Weltkarte zählt")
	current_scene._ruhe = 99.0
	_u.tick(1.0)
	_pruefe(absf(_u.verbraucht - 61.0) < 0.1, "die Weltkarte zählt nicht, wenn niemand da ist")

	# Neustart hilft nicht, der nächste Tag schon
	_neue_uhr("2026-12-26")
	_pruefe(absf(_u.verbraucht - 61.0) < 0.1, "Spiel beendet und neu gestartet: die Zeit bleibt verbraucht")
	_neue_uhr("2026-12-27")
	_pruefe(_u.verbraucht == 0.0, "neuer Tag, volle Zeit")

	# Ansagen
	m = await _level(1)
	_u.verbraucht = 1199.5
	_u.tick(1.0)
	_pruefe(m.hud._toast == "Noch 5 Minuten!", "Ansage 5 Minuten vorher")
	_u.verbraucht = 1439.5
	_u.tick(1.0)
	_pruefe(m.hud._banner == "Noch 1 Minute!", "Ansage 1 Minute vorher")

	# Schluss mitten im Level
	var f: Array = _fahnen(m)
	await _hin(m, f[0] + Vector2(0, -4))
	_pruefe(m.respawn_point == f[0], "Fahne erreicht")
	var punkte: int = m._fahne.punkte
	m._zeit = 88.0
	m._verluste = 0
	m.punkte = punkte + 500
	_u.verbraucht = 1499.5
	_u.tick(1.0)
	await _warte(0.3)
	_pruefe(_szene() == "feierabend.tscn" and _u.schluss, "Zeit um: Feierabend")
	_u.tick(1.0)
	_neue_uhr("2026-12-27")
	_g.goto_map()
	await _warte(0.3)
	_u.tick(0.1)
	await _warte(0.3)
	_pruefe(_szene() == "feierabend.tscn", "neu gestartet am selben Tag: gleich wieder Feierabend")

	# über Nacht laufen gelassen
	_u.datum = "2026-12-28"
	_u.tick(0.1)
	await _warte(0.5)
	_pruefe(_szene() == "map.tscn" and _u.rest() == 1500.0, "am nächsten Tag geht es von selbst zurück zur Weltkarte")
	_neue_uhr("2026-12-28")
	_pruefe(_u.offenes_level() == 1, "gemerkt: Level 2")
	_pruefe(_u.fortsetzung(0).is_empty() and _u.offenes_level() == 1, "ein anderes Level beginnt vorn und vergisst nichts")
	m = await _level(1, _u.fortsetzung(1))
	_pruefe(m.respawn_point == f[0] and absf(m.players[0].global_position.x - f[0].x) < 60.0, "weiter an der letzten Fahne")
	_pruefe(m._zeit >= 88.0 and m._zeit < 92.0 and m._verluste == 0 and m.punkte < punkte + 500, "Uhr läuft weiter, noch alle heil, Punkte wie an der Fahne")
	_pruefe(_u.offenes_level() == -1, "das gilt nur einmal")
	# gleich wieder Schluss, ohne neue Fahne
	_u.verbraucht = 1500.0
	_u.tick(0.1)
	await _warte(0.3)
	_pruefe(_u.offenes_level() == 1 and _u.offen.pos == f[0], "wieder Schluss vor der nächsten Fahne: Stelle bleibt gemerkt")
	_u.offen.pruef = 1
	_pruefe(_u.offenes_level() == -1, "Level inzwischen umgebaut: lieber von vorn")

	# Level geschafft: erst feiern
	_neue_uhr("2026-12-29")
	m = await _level(1)
	m.level_complete()
	_u.verbraucht = 1500.0
	_u.tick(1.0)
	await _warte(0.2)
	_pruefe(_szene() == "main.tscn" and not _u.schluss, "am Ziel: Es darf fertig gejubelt werden")
	await _warte(6.0)
	_pruefe(_szene() == "map.tscn", "danach Weltkarte")
	_u.tick(0.1)
	await _warte(0.3)
	_pruefe(_szene() == "feierabend.tscn" and _u.offenes_level() == -1, "und dann Feierabend, das Level ist geschafft")
	_pruefe(_g.completed.has(1), "der Fortschritt ist gespeichert")

	# mitten im Endkampf
	_neue_uhr("2026-12-30")
	_g.schwierigkeit = 1
	m = await _level(3)
	f = _fahnen(m)
	await _hin(m, f[-1] + Vector2(0, -4))
	await _hin(m, Vector2(m.arena_left + 3 * 48.0, f[-1].y - 4.0))
	_pruefe(m.boss_active, "Kampf läuft")
	_u.verbraucht = 1500.0
	_u.tick(0.1)
	await _warte(0.3)
	_neue_uhr("2026-12-31")
	m = await _level(3, _u.fortsetzung(3))
	_pruefe(m.respawn_point == f[-1] and not m.boss_active and m._versuch == 2, "Schluss im Endkampf: morgen an der Fahne vor der Arena")

	# abgeschaltet
	_u.grenze = 0.0
	_u.verbraucht = 9999.0
	_pruefe(not _u.an(), "--spielzeit=0 schaltet die Grenze ab")
	print("fertig, Fehler: ", _fehler)
	quit(int(_fehler > 0))
