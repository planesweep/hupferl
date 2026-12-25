extends SceneTree
## Drei Computer-Spieler laufen Levels durch. Zeigt je Level: geschafft oder nicht, Sekunden, verlorene Leben und in welcher Spalte.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_levels.gd -- --level=1,2,3 [--stufe=1] [--grenze=240]

var _args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		_args[t[0]] = t[1] if t.size() > 1 else "1"
	_los.call_deferred()


func _los() -> void:
	var game: Node = root.get_node("Game")
	if FileAccess.file_exists(game.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	game.schwierigkeit = int(_args.get("stufe", "1"))
	for i in 3:
		game.add_player("bot", 90 + i)
	var fehler := 0
	for s in str(_args.get("level", "1")).split(","):
		fehler += await _level(game, int(s) - 1)
	quit(1 if fehler > 0 else 0)


func _level(game: Node, n: int) -> int:
	seed(500 + n)
	game.lives = 99
	for e in game.joined:
		e.form = "normal"
	game.start_level(n)
	await physics_frame
	while game.main == null or game.main.players.is_empty():
		await physics_frame
	var m: Node = game.main
	var t := 0.0
	var weit := 0.0
	var wo := {}
	var alt: Dictionary = {}
	while t < float(_args.get("grenze", "240")) and not m.completing:
		await physics_frame
		t += 1.0 / 60.0
		game.lives = 99
		for p in m.players:
			if p.is_normal():
				weit = maxf(weit, p.global_position.x)
			elif alt.get(p, true):
				var spalte := int(p.global_position.x / 48.0) / 5 * 5
				wo[spalte] = wo.get(spalte, 0) + 1
			alt[p] = p.is_normal()
	var gut: bool = m.completing
	var liste := wo.keys()
	liste.sort()
	print("[level] %-5s %-20s %s  %5.1f s  bis Spalte %d von %d  Blasen bei %s" % [game.levels[n].label, game.levels[n].name, "ok    " if gut else "FEHLER", t,
			int(weit / 48.0), m.cols, ", ".join(liste.map(func(k: int) -> String: return "%d:%dx" % [k, wo[k]]))])
	return 0 if gut else 1
