extends SceneTree
## Endgegner wirklich besiegen: ein Spieler fällt ihm immer wieder auf den Kopf. Danach Namenseingabe und Karte.
## Nur mit leerem Spielstand-Ordner (APPDATA umlenken), Levelnummer mit Endgegner angeben:
##   godot --headless --path . --fixed-fps 60 --script res://tools/test_endgegner.gd -- 4
var _t := 0.0
var _n := 0.0
var _treffer := 0
var _hp := -1
var _fertig := 0.0
var _name := false
func _initialize() -> void:
	_los.call_deferred()
func _los() -> void:
	var G: Node = root.get_node("Game")
	if FileAccess.file_exists(G.SAVE_PATH):
		print("Abbruch: hier liegt ein echter Spielstand. Bitte APPDATA auf einen leeren Ordner setzen."); quit(1); return
	G.bestenliste = {}; G.lauf = {}
	G.lives = 99
	for i in 2: G.add_player("bot", 90 + i)
	G.start_level(int(OS.get_cmdline_user_args()[0]) - 1)
func _process(d: float) -> bool:
	var G: Node = root.get_node("Game")
	_t += d
	if _t > 150.0:
		print("FEHLER: Zeit vorbei, hp ", _hp, " Treffer ", _treffer, " fertig ", _fertig, " Name ", _name, " main ", G.main, " Szene ", current_scene, " Liste ", G.main._liste.visible if G.main else "-", " completing ", G.main.completing if G.main else "-", " rekord ", G.main._rekord if G.main else "-"); return true
	var m: Node = G.main
	if _name and current_scene and current_scene.name.to_lower().contains("map") or (_name and m == null):
		print("ok: Endgegner besiegt nach ", int(_fertig), " s mit ", _treffer, " Treffern, eingetragen: ", G.bestenliste); return true
	if m == null: return false
	if m.completing:
		if _fertig == 0.0: _fertig = _t
		if m._liste.visible and m._liste._t > 2.0:
			if m._liste._eingabe:
				for c in "TEST": m._liste._tippe(c)
				m._liste._abschliessen()
			else:
				_name = true
				var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_A; e.pressed = true
				m._liste._input(e)
		return false
	_n -= d
	var p: Node = m.players[0] if not m.players.is_empty() else null
	if p == null: return false
	if m.boss_done:
		if _n < -3.0 and p.is_normal(): _n = 6.0; p.global_position.x = m.arena_left + 60.0
		return false
	if m.boss == null or not is_instance_valid(m.boss) or not m.boss_active:
		# gleich in die Arena, den Weg davor prüft test_wege.gd
		if m.boss != null and _n <= 0.0: _n = 0.5; p.global_position = Vector2(m.arena_left + 200.0, m.boss.global_position.y - 40.0); p.velocity = Vector2.ZERO
		return false
	if m.boss.hp != _hp:
		if _hp >= 0: _treffer += 1
		_hp = m.boss.hp
	if _n <= 0.0 and p.is_normal():
		# unter Wasser sinkt man langsam und schwimmt sonst weg: näher und öfter
		_n = 0.4 if m.underwater else 0.9
		p.global_position = Vector2(m.boss._hit_rect().get_center().x, m.boss._hit_rect().position.y - (12.0 if m.underwater else 60.0))
		p.velocity = Vector2(0, 200)
	return false
