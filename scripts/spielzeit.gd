extends Node
## Höchstens MINUTEN Spielzeit am Tag, danach gehen alle schlafen (feierabend.gd). Hängt am Autoload Game.
## Gezählt wird im Level und auf der Weltkarte. Pause zählt nicht, und eine Weltkarte, an der niemand etwas drückt, auch nicht.
## Mitten im Level geht nichts verloren: Beim nächsten Mal geht es an der letzten Fahne weiter.
## Für Eltern: Start mit "-- --spielzeit=40" ändert die Minuten, 0 schaltet die Grenze ab.

const Fx := preload("res://scripts/fx.gd")
const MINUTEN := 25.0
const PFAD := "user://spielzeit.cfg"
const ANSAGEN := [300.0, 60.0]       # so viele Sekunden vor Schluss wird Bescheid gesagt
const RUHE := 30.0                   # so lange nichts gedrückt: Die Weltkarte zählt nicht mehr
const FEIERN := 120.0                # Ziel erreicht: So lange darf danach noch gejubelt und der Name eingetragen werden

var grenze := MINUTEN * 60.0         # Sekunden am Tag, 0 = keine Grenze
var verbraucht := 0.0                # Sekunden, die heute schon gespielt wurden
var tag := ""
var offen := {}                      # hier wurde aufgehört: level, pos, zeit, punkte, versuch, verluste, geschummelt, pruef
var schluss := false                 # Feierabend-Bild ist da

var _uhr := 0
var _gespeichert := 0.0
var _drueber := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spielzeit="):
			grenze = maxf(0.0, float(a.substr(12))) * 60.0
	if DisplayServer.get_name() == "headless":
		grenze = 0.0                 # Prüfungen laufen länger als 25 Minuten
	_lade()
	_uhr = Time.get_ticks_msec()


func an() -> bool:
	return grenze > 0.0 and not Game.demo


func rest() -> float:
	return maxf(0.0, grenze - verbraucht)


## Eigener Name für den Tag, damit die Prüfung ihn umstellen kann
func heute() -> String:
	return Time.get_date_string_from_system()


func _process(_delta: float) -> void:
	# echte Zeit statt delta (Zeitlupe bei Treffern); ein Sprung ist ein schlafender Rechner und zählt nicht
	var jetzt := Time.get_ticks_msec()
	var d := minf((jetzt - _uhr) / 1000.0, 1.0)
	_uhr = jetzt
	if an():
		tick(d)


func tick(d: float) -> void:
	if tag != heute():
		tag = heute()
		verbraucht = 0.0
		_drueber = 0.0
		sichere()
		if schluss:
			schluss = false
			Game.goto_map()
			return
	if schluss:
		return
	var vorher := rest()
	if _zaehlt():
		verbraucht += d
		if verbraucht - _gespeichert > 10.0:
			sichere()
	for s in ANSAGEN:
		if vorher > s and rest() <= s and grenze > s:
			_ansage("Noch 1 Minute!" if s <= 60.0 else "Noch %d Minuten!" % int(s / 60.0), s <= 60.0)
	if rest() > 0.0:
		return
	_drueber += d
	if not (_feiert() and _drueber < FEIERN):
		_feierabend()


func _level() -> Node:
	return Game.main if is_instance_valid(Game.main) and Game.main.is_inside_tree() else null


func _zaehlt() -> bool:
	if get_tree().paused:
		return false
	if _level():
		return true
	var karte := get_tree().current_scene
	return karte != null and karte.get("_ruhe") != null and karte._ruhe < RUHE


## Endgegner besiegt oder Ziel erreicht: Das wird noch zu Ende gefeiert
func _feiert() -> bool:
	var m := _level()
	return m != null and (m.completing or m.boss_done)


func _ansage(text: String, gross: bool) -> void:
	var m := _level()
	if m:
		if gross:
			m.hud.show_banner(text, 2.5, 0.2)
		else:
			m.hud.toast(text, Color("ffd23b"))
	elif get_tree().current_scene and get_tree().current_scene.has_method("_show_toast"):
		get_tree().current_scene._show_toast(text)
	Sfx.play("kid")


func _feierabend() -> void:
	schluss = true
	var m := _level()
	if m:
		var stand: Dictionary = m.stand_zum_merken()
		if not stand.is_empty():
			stand.level = Game.level_id(Game.level_index)
			stand.pruef = _pruef(Game.level_index)
			offen = stand
	sichere()
	Game.feierabend()


## Wo beim letzten Mal Schluss war (für Game.start_level), {} wenn das Level von vorn beginnt. Gilt nur einmal.
func fortsetzung(i: int) -> Dictionary:
	if offenes_level() != i:
		return {}
	var ab := offen
	offen = {}
	sichere()
	return ab


## Nummer des Levels, in dem beim letzten Mal Schluss war, sonst -1
func offenes_level() -> int:
	if offen.is_empty():
		return -1
	var i: int = Game.level_nummer(offen.level)
	# nach einem Umbau des Levels steht an der Stelle vielleicht eine Wand
	return i if i >= 0 and offen.pruef == _pruef(i) else -1


func _pruef(i: int) -> int:
	return FileAccess.get_file_as_string(Game.levels[i].file).hash()


func sichere() -> void:
	if not an():
		return
	_gespeichert = verbraucht
	var cfg := ConfigFile.new()
	cfg.set_value("heute", "tag", tag)
	cfg.set_value("heute", "sekunden", verbraucht)
	cfg.set_value("weiter", "stand", offen)
	cfg.save(PFAD)


func _lade() -> void:
	tag = heute()
	var cfg := ConfigFile.new()
	if cfg.load(PFAD) != OK:
		return
	if cfg.get_value("heute", "tag", "") == tag:
		verbraucht = maxf(0.0, float(cfg.get_value("heute", "sekunden", 0.0)))
	_gespeichert = verbraucht
	offen = cfg.get_value("weiter", "stand", {})


func _notification(what: int) -> void:
	# Fire TV: Home-Taste beendet das Spiel ohne weiteren Bescheid
	if what == NOTIFICATION_APPLICATION_PAUSED:
		sichere()


func _exit_tree() -> void:
	sichere()


## Kleine Uhr für Anzeige und Weltkarte: Das goldene Stück ist die Zeit, die noch übrig ist
func male(ci: CanvasItem, c: Vector2) -> void:
	if not an():
		return
	var r := rest()
	var farbe := Color("ffd23b") if r > ANSAGEN[0] else (Color("ff9a3c") if r > ANSAGEN[1] else Color("ff5a5a"))
	var k := 15.0 * (1.0 + (0.12 * absf(sin(Time.get_ticks_msec() * 0.005)) if r <= ANSAGEN[1] else 0.0))
	ci.draw_circle(c, k + 3.0, Color(0.13, 0.08, 0.25, 0.85), true, -1.0, true)
	ci.draw_circle(c, k, Color(1, 1, 1, 0.28), true, -1.0, true)
	var teil := clampf(r / grenze, 0.0, 1.0)
	if teil > 0.004:
		ci.draw_arc(c, k * 0.5, -PI * 0.5 - TAU * teil, -PI * 0.5, 40, farbe, k)
	var text := "%d:%02d" % [int(r) / 60, int(r) % 60] if r < ANSAGEN[0] else "%d min" % ceili(r / 60.0)
	Fx.text(ci, Game.font, c + Vector2(26, 9), text, 24, Color.WHITE if r > ANSAGEN[0] else farbe)
