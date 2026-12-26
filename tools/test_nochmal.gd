extends SceneTree
## Game Over beim Endgegner: "Nochmal kämpfen" beginnt an der letzten Fahne vor der Arena, mit vollen Leben, und Uhr und Punkte laufen weiter.
## Game Over unterwegs: ganz von vorn. Dazu die Kampfherzen (Normal und Schwer). Nur mit leerem Spielstand-Ordner (APPDATA umlenken):
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_nochmal.gd

var _fehler := 0
var _g: Node


func _initialize() -> void:
	_los.call_deferred()


func _pruefe(gut: bool, text: String) -> void:
	print("ok   " if gut else "FEHLER  ", text)
	_fehler += int(not gut)


func _warte(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func _neu() -> Node:
	while _g.main == null or _g.main.players.is_empty():
		await process_frame
	await _warte(0.3)
	return _g.main


func _los() -> void:
	_g = root.get_node("Game")
	if FileAccess.file_exists(_g.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen.")
		quit(1)
		return
	_g.schwierigkeit = 1
	for i in 2:
		_g.add_player("bot", 90 + i)
	for level in [4, 12, 27]:
		_g.lives = 1
		_g.start_level(level - 1)
		var m: Node = await _neu()
		var start: Vector2 = m.spawn_point
		var fahne := Vector2.ZERO
		for f in m.find_children("*", "Area2D", true, false):
			if f.get_script() and f.get_script().resource_path.ends_with("flag.gd") and not f.goal and f.global_position.x < m.arena_left and f.global_position.x > fahne.x:
				fahne = f.global_position
		# unterwegs verloren
		m._game_over()
		await _warte(0.2)
		_g.main = null
		m._on_game_over_choice(0)
		m = await _neu()
		_pruefe(m.spawn_point == start and _g.lives == _g.start_leben(), "Level %d: unterwegs verloren, von vorn mit vollen Leben" % level)
		# beim Endgegner verloren
		for p in m.players:
			p.global_position = fahne + Vector2(0, -4)
		await _warte(0.3)
		m.punkte = 1230
		m._zeit = 77.0
		for p in m.players:
			p.global_position = Vector2(m.arena_left + 3 * 48.0, fahne.y - 4.0)
		await _warte(0.3)
		_pruefe(m.boss_active, "Level %d: Kampf läuft" % level)
		_g.lives = 0
		m._game_over()
		await _warte(0.2)
		_g.main = null
		m._on_game_over_choice(0)
		m = await _neu()
		_pruefe(absf(m.players[0].global_position.x - fahne.x) < 60.0 and m.respawn_point == fahne, "Level %d: weiter an der letzten Fahne (%d Kacheln vor der Arena)" % [level, (m.arena_left - fahne.x) / 48.0])
		_pruefe(m.punkte >= 1230 and m._zeit > 77.0 and m._verluste > 0, "Level %d: Punkte und Uhr laufen weiter, kein Heil-Bonus" % level)
		_pruefe(_g.lives == _g.start_leben() and not m.boss_active and m.boss.hp == m.boss.max_hp, "Level %d: volle Leben, Endgegner wieder frisch" % level)
		# Kampfherzen: der letzte Treffer kostet ein Leben, dann geht es von selbst an der Fahne weiter. Bei Leicht wie sonst
		for stufe in [1, 2, 0]:
			_g.schwierigkeit = stufe
			_g.lives = 7
			_g.main = null
			_g.start_level(level - 1)
			m = await _neu()
			for p in m.players:
				p.global_position = fahne + Vector2(0, -4)
			await _warte(0.3)
			for p in m.players:
				p.global_position = Vector2(m.arena_left + 3 * 48.0, fahne.y - 4.0)
			await _warte(0.3)
			var n: int = m.kampf_herzen_max
			_pruefe(n == [0, 5, 5][stufe], "Level %d, %s zu zweit: %d Kampfherzen" % [level, _g.STUFEN[stufe], n])
			if stufe == 0:
				m.player_died(m.players[0])
				_pruefe(_g.lives == 6 and not m.game_over, "Level %d, Leicht: ein Treffer kostet ein Leben, der Kampf geht weiter" % level)
				continue
			for k in n - 1:
				m.player_died(m.players[k % 2])
			_pruefe(_g.lives == 7 and not m.game_over and m.kampf_herzen == 1, "Level %d, %s: noch ein Herz, kein Leben verloren" % [level, _g.STUFEN[stufe]])
			m.player_died(m.players[0])
			_pruefe(_g.lives == 6 and m.game_over, "Level %d, %s: verloren, kostet ein Leben" % [level, _g.STUFEN[stufe]])
			var nummer: int = m.get_instance_id()
			for i in 600:
				if is_instance_valid(_g.main) and _g.main.get_instance_id() != nummer:
					break
				await physics_frame
			m = await _neu()
			_pruefe(absf(m.players[0].global_position.x - fahne.x) < 60.0 and m._versuch == 2 and not m.boss_active, "Level %d, %s: von selbst zurück an der Fahne, 2. Versuch" % [level, _g.STUFEN[stufe]])
		_g.schwierigkeit = 1
		# normal neu gestartet: wieder am Anfang
		_g.main = null
		_g.start_level(level - 1)
		m = await _neu()
		_pruefe(m.spawn_point == start and m._zeit < 5.0, "Level %d: Neustart im Menü beginnt vorn" % level)
	print("fertig, Fehler: ", _fehler)
	quit(int(_fehler > 0))
