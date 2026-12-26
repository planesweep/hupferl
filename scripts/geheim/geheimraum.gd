extends Node2D
## Geheimraum: liegt unsichtbar rechts hinter dem Ende eines Levels, sobald im Level ein "d" (getarnter Eingang) steht.
## main.gd ruft haenge_an() beim Laden auf. level_size, Ziel, Kamera und Endgegner-Arena des Levels bleiben, wie sie sind.
## Der Raum steht in levels/geheim_<thema>.txt: 18 Zeilen, dieselben Zeichen wie im Level, dazu
##   S  hier kommen alle an      d  Ausgang      1 ... 9  Plätze für die Einfälle in scripts/geheim/raum_<thema>.gd
## Solange jemand drin ist, steht die Uhr des Levels still.

const Tuer := preload("res://scripts/geheim/tuer.gd")
const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const BLENDE := preload("res://shaders/geheim/blende.gdshader")
const T := 48
const KOPIE := 3          # so viele Spalten geht das Level hinter seinem Ende weiter wie bisher
const ZWISCHEN := 16      # dann kommt so viel leeres Land, damit man sich nie gegenseitig sieht
const RECHTS := 12
const ZIFFERN := "123456789"
const FUND_MUENZEN := 20

var drin := false
var raum: Node2D          # scripts/geheim/raum_<thema>.gd
var kopf := {}            # Zeilen "; name=..." der Raumdatei
var links := 0.0
var rechts := 0.0
var ankunft := Vector2.ZERO
var ausgang := Vector2.ZERO
var marken := {}          # "1" -> [Fußpunkte]

var _eingang := Vector2.ZERO
var _tuer: Node2D
var _zurueck: Node2D
var _reist := false
var _blende: ColorRect
var _merk := {}           # Kamera, Rücksetzpunkt ... vom Level
var _mauer_von := 0
var _mauer_bis := 0


## Liest den Raum und hängt ihn an das Gitter des Levels. Ohne "d" im Level gibt es keinen (null).
static func haenge_an(m: Node) -> Node2D:
	var wo := Vector2i(-1, -1)
	for y in m.rows:
		var x: int = m.grid[y].find("d")
		if x >= 0:
			m.grid[y] = m.grid[y].replace("d", ".")
			if wo.x < 0:
				wo = Vector2i(x, y)
	var pfad := "res://levels/geheim_%s.txt" % m.theme_name
	if wo.x < 0 or not FileAccess.file_exists(pfad):
		return null
	var g: Node2D = load("res://scripts/geheim/geheimraum.gd").new()
	g.name = "Geheimraum"
	g._lies(m, pfad)
	g._eingang = Vector2((wo.x + 0.5) * T, m.ground_y_below((wo.x + 0.5) * T, wo.y * T))
	return g


func _lies(m: Node, pfad: String) -> void:
	var zeilen: Array[String] = []
	var breit := 0
	for roh in FileAccess.get_file_as_string(pfad).split("\n"):
		var zeile := roh.replace("\r", "")
		if zeile.begins_with(";"):
			var kv := zeile.substr(1).split("=", true, 1)
			if kv.size() == 2:
				kopf[kv[0].strip_edges().to_lower()] = kv[1].strip_edges()
		elif not zeile.strip_edges().is_empty():
			zeilen.append(zeile)
			breit = maxi(breit, zeile.length())
	while zeilen.size() < m.rows:
		zeilen.push_front(zeilen[0])
	var start: int = m.cols + KOPIE + ZWISCHEN
	links = start * T
	rechts = (start + breit) * T
	_mauer_von = m.cols
	_mauer_bis = start
	for y in m.rows:
		var zeile := zeilen[y].rpad(breit, ".")
		for x in breit:
			var c := zeile[x]
			var fuss := Vector2((start + x + 0.5) * T, (y + 1) * T)
			if c == "S":
				ankunft = fuss
			elif c == "d":
				ausgang = fuss
			elif c in ZIFFERN:
				marken[c] = marken.get(c, []) + [fuss]
			else:
				continue
			zeile[x] = "."
		var letzte: String = m.grid[y][m.cols - 1]
		m.grid[y] += (letzte if letzte in "#=" else ".").repeat(KOPIE) + zeile[0].repeat(ZWISCHEN) + zeile + zeile[breit - 1].repeat(RECHTS)
	m.cols += KOPIE + ZWISCHEN + breit + RECHTS


## Zwischen Level und Geheimraum ist für Gegner und Gegenstände alles zu, wie am Levelende
func ist_mauer(x: int) -> bool:
	return x >= _mauer_von and x < _mauer_bis


func _ready() -> void:
	add_to_group("pupszeugen")
	var m: Node = Game.main
	for kante in [links - T, rechts]:
		m._add_rect(m.terrain, Rect2(kante, -2000, T, m.level_size.y + 2000), false)
	m._add_rect(m.terrain, Rect2(links - T, -T if m.underwater else -14 * T, rechts - links + 2 * T, T), false)
	_tuer = Tuer.new()
	_tuer.position = _eingang
	add_child(_tuer)
	_tuer.hinein.connect(betreten)
	_zurueck = Tuer.new()
	_zurueck.versteckt = false
	# die Wand links von der Tür
	var x := floori(ausgang.x / T)
	while x * T > links and not m.is_solid(x - 1, floori(ausgang.y / T) - 1):
		x -= 1
	_zurueck.links_wand = x * T
	_zurueck.position = ausgang
	add_child(_zurueck)
	_zurueck.hinein.connect(verlassen)
	raum = load("res://scripts/geheim/raum_%s.gd" % m.theme_name).new()
	raum.m = m
	raum.g = self
	add_child(raum)
	raum.baue()
	var ebene := CanvasLayer.new()
	ebene.layer = 8
	add_child(ebene)
	_blende = ColorRect.new()
	_blende.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blende.material = ShaderMaterial.new()
	_blende.material.shader = BLENDE
	_blende.visible = false
	ebene.add_child(_blende)


func _physics_process(delta: float) -> void:
	if drin and not _reist:
		raum.t += delta
		raum.tick(delta)


## Jemand hat gepupst (Gruppe "pupszeugen", gemeldet von pups.gd)
func gepupst(wer: Node) -> void:
	if drin:
		raum.gepupst(wer)


# ---------------------------------------------------------------- Hinein und hinaus

func betreten() -> void:
	var m: Node = Game.main
	if drin or _reist or m.boss_active or m.completing or m.game_over:
		return
	_reise(func() -> void:
		drin = true
		_merk = {"min": m.camera._lock_min, "max": m.camera._lock_max, "respawn": m.respawn_point, "fliegen": m.fliegen}
		m.respawn_point = ankunft
		m.fliegen = false
		m.camera.lock_x(links, rechts, float(kopf.get("zoom", "0.95")))
		_versetze(ankunft)
		_zurueck.taster.sperren(m)
		_ebenen(raum.eigener_hintergrund)
		raum.t = 0.0
		raum.betreten()
		_melde())


func verlassen() -> void:
	var m: Node = Game.main
	if not drin or _reist or m.completing or m.game_over:
		return
	_reise(func() -> void:
		raum.verlassen()
		drin = false
		m.respawn_point = _merk.respawn
		m.fliegen = _merk.fliegen
		m.camera.lock_x(_merk.min, _merk.max)
		_versetze(_eingang)
		_tuer.taster.sperren(m)
		_ebenen(false))


## Zum ersten Mal hier? Dann zählt es, wird gespeichert und gefeiert.
func _melde() -> void:
	var m: Node = Game.main
	if Game.finde_geheimnis(m.theme_name):
		Sfx.play("wonder")
		Game.add_coins(FUND_MUENZEN)
		var n: int = Game.geheimnisse.size()
		m.hud.show_banner("Geheimnis gefunden!", 2.4, 0.27)
		m.hud.toast("Alle 7 Geheimnisse! Goldene Kronen für alle!" if Game.alle_geheimnisse() else "%s  ·  Geheimnis %d von %d" % [kopf.get("name", ""), n, Game.WORLDS.size()], Color("ffd23b"))
	else:
		Sfx.play("checkpoint")
		m.hud.toast(kopf.get("name", ""), Color("ffd23b"))


## Sternblende zu, umziehen, Sternblende auf. Solange halten alle still.
func _reise(umziehen: Callable) -> void:
	var m: Node = Game.main
	_reist = true
	_halte(true)
	Sfx.play("flap", 0.6, -2.0)
	_blende.visible = true
	_blende.material.set_shader_parameter("fenster", get_viewport_rect().size)
	_ziele()
	var tw := create_tween()
	tw.tween_method(_radius, 1.0, 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		umziehen.call()
		_halte(false)
		_reist = false
		m.camera.force_update_scroll()
		_ziele())
	tw.tween_interval(0.12)
	tw.tween_method(_radius, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _blende.visible = false)


func _radius(r: float) -> void:
	_blende.material.set_shader_parameter("radius", r)


## Mitte der Blende: die Mitspieler
func _ziele() -> void:
	var m: Node = Game.main
	var da: Array = m.alive_players()
	var ort: Vector2 = m.camera.global_position if da.is_empty() else da[0].global_position + Vector2(0, -34)
	var mitte: Vector2 = (ort - m.camera.global_position) * m.camera.zoom + get_viewport_rect().size * 0.5
	_blende.material.set_shader_parameter("mitte", mitte)


func _halte(an: bool) -> void:
	for p in Game.main.players:
		p.process_mode = Node.PROCESS_MODE_DISABLED if an else Node.PROCESS_MODE_INHERIT


## Alle zusammen umsetzen, auch wer gerade in einer Blase steckt
func _versetze(ziel: Vector2) -> void:
	var m: Node = Game.main
	var n: int = m.players.size()
	for i in n:
		var p: Node2D = m.players[i]
		p.global_position = ziel + Vector2((i - (n - 1) * 0.5) * 30.0, -1.0 if p.is_alive() else -70.0)
		p.velocity = Vector2.ZERO
		p.offscreen_time = 0.0
		p.jump_buffer = 0.0
		p._prev_jump = true      # wer noch drückt, springt nicht gleich los
		p.invuln = maxf(p.invuln, 1.2)
		p.reset_safe_position()
	m.camera.snap_to(ziel + Vector2(0, -100))


## Höhlen haben ihren eigenen Hintergrund: Himmel und Vordergrund der Welt pausieren
func _ebenen(eigen: bool) -> void:
	for c in Game.main.get_children():
		if c is CanvasLayer and c.layer in [-10, 4]:
			c.visible = not eigen
