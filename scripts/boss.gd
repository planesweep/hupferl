extends CharacterBody2D
## Endgegner: Körper, Bild, Lebenspunkte und Treffer. Im Level "K", die Art steht im Level-Kopf (; boss=1 bis 7).
## Welcher Angriff wann kommt, entscheidet das Hirn: scripts/boss_hirn.gd und boss_hirn_*.gd.
##   1 = König Grumpel, 2 = Frost-Grumpel, 3 = Sturmvogel, 4 = Vulkan-König, 5 = Krake Krakus, 6 = Schattendrache, 7 = Papa-Kopf
## Die Bilder rechnet das Studio (tools/studio/boss_studio.gd) nach art/figuren/boss_*.png.
##
## Draufspringen tut nur weh, wenn er schwindelig ist oder ausruht (gelber Pfeil über dem Kopf). Sonst macht es "Dong!" und man prallt ab.
## Bei Leicht zählt jeder Sprung, im richtigen Moment 3 statt 2 Schaden. Draufspringen = 2 Schaden, Seifenblase oder Feuerball = 1 (sonst prallen sie ab, nach vier Stück
## zählt es trotzdem einmal). Wer ihn beim Ausholen anpupst, bringt ihn einmal je Phase aus dem Konzept.
## Bei König Grumpel (dem ersten) heißt "Sterne": Jetzt tut nichts von ihm mehr weh. Darum kommen sie erst, wenn seine Wellen ausgerollt sind.
## Drei Phasen (volle, zwei Drittel, ein Drittel der Lebenspunkte), jede bringt einen neuen Angriff.
## Wie schwer das wirklich ist, misst tools/test_schwierigkeit.gd.

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const ProjectileScript := preload("res://scripts/boss_projectile.gd")
const WelleScript := preload("res://scripts/boss_welle.gd")
const Pups := preload("res://scripts/pups.gd")
const PlayerVisual := preload("res://scripts/player_visual.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")
const HIRNE := {1: preload("res://scripts/boss_hirn_grumpel.gd"), 2: preload("res://scripts/boss_hirn_grumpel.gd"), 4: preload("res://scripts/boss_hirn_grumpel.gd"),
		3: preload("res://scripts/boss_hirn_flieger.gd"), 6: preload("res://scripts/boss_hirn_flieger.gd"), 5: preload("res://scripts/boss_hirn_krake.gd"),
		7: preload("res://scripts/boss_hirn_papa.gd")}
const BossShader := preload("res://shaders/figuren/boss.gdshader")
const BILDER := {1: "grumpel", 2: "frost", 3: "vogel", 4: "vulkan", 5: "krake", 6: "drache", 7: "papa"}

## hp = Leben bei Leicht, Normal und Schwer (ein Sprung kostet 2). Ausgemessen mit tools/test_schwierigkeit.gd:
## Normal etwa 6 Versuche, Schwer etwa 10, bei Leicht klappt es meist beim ersten Mal
const CONFIG := {
	1: {"name": "König Grumpel", "hp": [6, 10, 11], "size": Vector2(100, 86), "scale": 2.7},
	2: {"name": "Frost-Grumpel", "hp": [8, 12, 16], "size": Vector2(100, 86), "scale": 2.7},
	3: {"name": "Sturmvogel", "hp": [7, 18, 26], "size": Vector2(110, 80), "scale": 3.2},
	4: {"name": "Vulkan-König", "hp": [8, 12, 14], "size": Vector2(116, 100), "scale": 3.1},
	5: {"name": "Krake Krakus", "hp": [6, 12, 12], "size": Vector2(110, 96), "scale": 3.0},
	6: {"name": "Schattendrache", "hp": [8, 14, 22], "size": Vector2(150, 200), "scale": 0.72},
	7: {"name": "Papa-Kopf", "hp": [12, 16, 22], "size": Vector2(170, 265), "scale": 0.43},
}

## Papa-Kopf: Maße in Spielpixeln, Augen und Mund in Studio-Einheiten (x nach rechts, y nach oben, Kinn = 0)
const PAPA_H := 265.0
const PAPA_W := 190.0
const PAPA_EYES := [Vector2(-0.20, 1.19), Vector2(0.34, 1.19)]
const PAPA_MOUTH := Vector2(0.07, 0.50)

## Drachenmaul in Studio-Einheiten (Blick nach rechts, Füße = 0)
const DRAGON_MOUTH := Vector2(0.72, 1.73)
const DRACHE_RUHT := 145.0   # so hoch ist er, wenn er ausruht (ein normaler Sprung schafft 168)

var variant := 1
var display_name := ""
var max_hp := 6
var hp := 6
var active := false
var dir := -1.0

var _size := Vector2(100, 86)
var _scale := 2.7
var phase := 1             # 1 bis 3
var angriffe := 0          # gezählt, damit er sich zu mehreren abwechselnd jeden vornimmt
var drehung := 0.0         # Kugelrolle und Zittern (Bogenmaß)
var _hirn: RefCounted
var _t := 0.0
var _invuln := 0.0
var sanft := 0.0           # so lange schubst er nur, statt weh zu tun
var _blitz := 0.0          # heller Schein nach einem Treffer, klingt weich ab
var _dizzy := 0.0
var _benommen := 0.0       # König Grumpel: so lange wird ihm gleich schwindelig, vorher rollen noch seine Wellen aus
var _dead := false
var _dead_t := 0.0
var _was_air := false
var _floor_y := 0.0
var _wut := 0.0            # Wutanfall zwischen zwei Phasen: Sekunden
var _abgeprallt := 0       # Seifenblasen und Feuerbälle auf den Dickschädel
var _umsonst := 0          # so oft ist jemand vergeblich draufgesprungen
var _gepupst := 0          # Phase, in der ihn schon ein Pups aus dem Konzept gebracht hat
var _gesagt := {}
var _alle_weg := false     # alle Spieler sind in Blasen
var _alt_pos := Vector2.ZERO
var _sicht_v := Vector2.ZERO
var _dong_t := 0.0
var _bild: Sprite2D
var _mat: ShaderMaterial
var _hinten: Node2D        # Schatten und Schein hinter der Figur
var _vorne: Node2D         # Glut, Sternchen
var _daten: Dictionary = {}
var _anim := ""
var _anim_t := 0.0         # läuft in Bildern
var _blick := -1.0         # Umdrehen, siehe scripts/drehung.gd
var _spritz := 0.0         # Krake spritzt gerade
var _aufprall := 0.0
var _jaw := 0.0            # 0 = Mund zu, 1 = ganz offen
var _eyes_shut := 0.0      # Sekunden, die die Augen noch zugekniffen sind
var _glow := 0.0           # Augen glühen (0..1)
var _sink := 0.0           # so tief steckt der Kopf im Boden (Pixel)
var _squash := 0.0         # Plattdrück-Wackeln nach einem Treffer
var _tempo := 1.0


func _ready() -> void:
	var cfg: Dictionary = CONFIG.get(variant, CONFIG[1])
	display_name = cfg.name
	max_hp = _leben()
	hp = max_hp
	_size = cfg.size
	_scale = cfg.scale
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = _size
	cs.shape = r
	cs.position = Vector2(0, -_size.y * 0.5)
	add_child(cs)
	add_to_group("boss")
	z_index = 4
	_daten = FigurAnim.BOSS[BILDER.get(variant, "grumpel")]
	_hinten = Node2D.new()
	_hinten.draw.connect(_male_hinten)
	add_child(_hinten)
	_bild = Sprite2D.new()
	_bild.texture = FigurAnim.bogen("boss_" + BILDER.get(variant, "grumpel"))
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bild.hframes = _daten.spalten
	_bild.vframes = ceili(_daten.bilder / float(_daten.spalten))
	_mat = ShaderMaterial.new()
	_mat.shader = BossShader
	_bild.material = _mat
	add_child(_bild)
	_vorne = Node2D.new()
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	_hirn = HIRNE.get(variant, HIRNE[1]).new(self)
	_floor_y = global_position.y
	_spiele("schweben" if variant == 7 else ("schwimmen" if variant == 5 else ("fliegen" if variant in [3, 6] else "stehen")))
	if variant == 7:
		# vor dem Kampf guckt er nur halb aus dem Boden
		_sink = PAPA_H * 0.5


func _leben() -> int:
	return Game.boss_leben(CONFIG.get(variant, CONFIG[1]).hp[Game.schwierigkeit])


func activate() -> void:
	active = true
	# jetzt erst steht fest, wie viele mitspielen
	max_hp = _leben()
	hp = max_hp
	_tempo = Game.boss_tempo()
	_floor_y = global_position.y
	_alt_pos = global_position
	_hirn.starte()


## Zum Testen und nach einem Treffer: in eine Phase wechseln
func starte_phase(n: int) -> void:
	phase = clampi(n, 1, 3)
	hp = mini(hp, ceili(max_hp * [1.0, 0.66, 0.33][phase - 1]))


## Was die anderen über ihn wissen dürfen (Anzeige, Test-Spieler)
func offen() -> bool:
	return not _dead and _wut <= 0.0 and _hirn.offen()


func zustand() -> String:
	return _hirn.zug


func landeplatz() -> Variant:
	return _hirn.landeplatz()


func tempo_sichtbar() -> Vector2:
	return _sicht_v


func schwebt() -> bool:
	return variant in [3, 5, 6, 7]


func am_boden() -> bool:
	return schwebt() or is_on_floor()


## Hat er das schon einmal gesagt? Hinweise kommen nur einmal je Kampf
func sage_einmal(was: String, text: String) -> void:
	if not _gesagt.has(was):
		_gesagt[was] = true
		Game.main.hud.toast(text, Color("ffd23b"))


func schwindlig(sekunden: float) -> void:
	velocity.x = 0.0
	if variant == 1 and _wellen_rollen():
		_benommen = sekunden
		return
	_benommen = 0.0
	_dizzy = Game.boss_pause(sekunden)
	_pupst()


## Liegt da und rappelt sich: die Sterne kommen, sobald die letzte Welle weg ist (ruft das Hirn in jedem Bild auf)
func rappelt_sich() -> void:
	if not _wellen_rollen():
		schwindlig(_benommen)


func _wellen_rollen() -> bool:
	return get_parent().get_children().any(func(k: Node) -> bool: return k is WelleScript and not k.is_queued_for_deletion())


func erschuettert() -> void:
	Game.main.camera.shake(8.0, 0.35)
	Sfx.play("shake")
	Sfx.play("boss_stampf", 1.08 - 0.05 * phase, -5.0 + phase)      # je wütender, desto schwerer
	Fx.dust(get_parent(), Vector2(global_position.x - 45.0, _floor_y))
	Fx.dust(get_parent(), Vector2(global_position.x + 45.0, _floor_y))
	_aufprall = 0.16


func _bounds() -> Vector2:
	return Vector2(Game.main.arena_left + 70.0, Game.main.level_size.x - 70.0)


# ---------------------------------------------------------------- Ablauf

func _physics_process(delta: float) -> void:
	_t += delta
	_invuln = maxf(0.0, _invuln - delta)
	_dong_t = maxf(0.0, _dong_t - delta)
	sanft = maxf(0.0, sanft - delta)
	_eyes_shut = maxf(0.0, _eyes_shut - delta)
	_squash = maxf(0.0, _squash - delta)
	_zeige(delta)
	if _dead:
		_dead_t += delta
		velocity.y += 1800.0 * delta
		global_position += velocity * delta
		rotation += delta * 6.0
		if _dead_t > 2.0:
			queue_free()
		return
	if not active or Game.main.completing:
		return
	_pause_machen()
	if _wut > 0.0:
		_wueten(delta)
	else:
		_hirn.tick(delta)
	_sicht_v = (global_position - _alt_pos) / maxf(delta, 0.001)
	_alt_pos = global_position
	_check_players()


## Sind alle in Blasen, bricht er ab und räumt seine Geschosse weg: Nach dem Neustart gibt es keinen Treffer aus dem Nichts
func _pause_machen() -> void:
	var weg: bool = Game.main.alive_players().is_empty()
	if weg and not _alle_weg:
		for k in get_parent().get_children():
			if k.get_script() and k.get_script().resource_path.get_file() in ["boss_projectile.gd", "boss_welle.gd", "boss_schlag.gd", "boss_krone.gd"]:
				k.queue_free()
	elif _alle_weg and not weg:
		_hirn.atempause()
	_alle_weg = weg


## Übergang in die nächste Phase: er tobt, pupst sich den Ärger weg und bläst alle ein Stück zurück. In der Zeit tut niemand niemandem weh.
func _wueten(delta: float) -> void:
	var vorher := _wut
	_wut -= delta
	velocity.x = 0.0
	drehung = sin(_t * 46.0) * 0.07
	if variant in [1, 2, 4]:
		_gravity_move(delta)
	elif variant != 7:
		global_position.y = move_toward(global_position.y, _floor_y - 200.0, 260.0 * delta)
	if vorher > 0.9 and _wut <= 0.9:
		Sfx.play("boss_hit", 0.42, 2.0)
		_pupst()
		Game.main.camera.shake(12.0, 0.7)
		var mitte := global_position + Vector2(0, -_size.y * 0.5)
		for k in 3:
			Effekte.ring(get_parent(), mitte, Color(1.0, 0.45, 0.25, 0.75), 180.0 + k * 110.0, 0.5 + k * 0.15)
		for p in Game.main.players:
			if p.is_normal() and p.global_position.distance_to(mitte) < 330.0:
				p.velocity = Vector2(signf(p.global_position.x - mitte.x) * 420.0, -320.0)
	if _wut <= 0.0:
		drehung = 0.0
		if variant != 5:
			_hirn.getroffen()


func _gravity_move(delta: float) -> void:
	velocity.y = minf(velocity.y + 2300.0 * delta, 1200.0)
	move_and_slide()
	if is_on_wall():
		dir = -dir


func _land_check() -> bool:
	var landed := is_on_floor() and _was_air
	_was_air = not is_on_floor()
	return landed


## Schwindelig und dann das: PFFFT!
func _pupst() -> void:
	Sfx.pups("lang", 0.62 if variant != 7 else 0.55, 0.0)
	var hinten := global_position + Vector2(-dir * _size.x * 0.5, -_size.y * 0.25)
	if variant == 7:
		for s in [-1.0, 1.0]:
			Pups.wolke(get_parent(), global_position + Vector2(s * 80.0, -10), Vector2(s, -0.4), 1.6)
	else:
		Pups.wolke(get_parent(), hinten, Vector2(-dir, -0.25), 1.3)


func _throw(kind: String, count: int) -> void:
	var target: Node2D = _hirn.ziel()
	var tx := target.global_position.x if target else global_position.x + dir * 300.0
	Sfx.play("throw")
	for i in count:
		var p := ProjectileScript.new()
		p.kind = kind
		var spread := 0.55 + 0.9 * (float(i) / maxf(1.0, count - 1.0))
		var dx := (tx - global_position.x) * spread
		p.velocity = Vector2(clampf(dx / 1.35, -520.0, 520.0), -600.0 - i * 25.0)
		p.velocity.x *= [0.9, 1.0, 1.0][Game.schwierigkeit]
		get_parent().add_child(p)
		p.global_position = global_position + Vector2(dir * 30.0, -_size.y - 10.0)


## Punkt am Drachen (Studio-Einheiten) -> Position in der Welt
func _dragon_point(p: Vector2) -> Vector2:
	return global_position + Vector2(p.x * dir, -p.y) * float(_daten.einheit)


func _ink(count: int) -> void:
	var target: Node2D = _hirn.ziel()
	var origin := global_position + Vector2(0, -_size.y * 0.45)
	# er zielt dahin, wo jemand hinschwimmt (nicht bei Leicht)
	var voraus: Vector2 = target.velocity * 0.5 if target and Game.schwierigkeit > 0 else Vector2.ZERO
	var aim := (target.global_position + voraus + Vector2(0, -20) - origin).normalized() if target else Vector2(dir, 0)
	Sfx.play("throw", 0.6)
	for i in count:
		var p := ProjectileScript.new()
		p.kind = "ink"
		var spread := (i - (count - 1) * 0.5) * (0.28 if count < 5 else 0.24)
		p.velocity = aim.rotated(spread) * [165.0, 215.0, 225.0][Game.schwierigkeit] * _tempo
		get_parent().add_child(p)
		p.global_position = origin


# ---------------------------------------------------------------- Papa-Kopf

## Landeplatz ohne Bretter darüber suchen (sonst kann man nicht draufhüpfen)
func _papa_slam_x(x: float) -> float:
	var m: Node = Game.main
	var b := _bounds()
	var center := (b.x + b.y) * 0.5
	var fr := floori(_floor_y / m.T)
	var step := 24.0 * signf(center - x)
	for k in 40:
		var cx := x + step * k
		var free := true
		for tx in range(floori((cx - 80.0) / m.T), floori((cx + 80.0) / m.T) + 1):
			for ty in range(fr - 4, fr):
				if m.cell(tx, ty) == "=":
					free = false
		if free:
			return cx
	return center


## Verformung des Papa-Kopfs: Kinn unten in der Mitte ist der Fußpunkt
func _papa_xf() -> Transform2D:
	var sq := 0.0
	if _squash > 0.0:
		sq = sin((1.0 - _squash / 0.4) * PI) * 0.16
	var rot := sin(_t * 5.0) * 0.07 if _hirn.zug == "ruht" else 0.0
	var bob := sin(_t * 2.4) * 3.0 if _hirn.zug in ["schwebt", "mund", "augen", "ring"] else 0.0
	return Transform2D(rot, Vector2(1.0 + sq, 1.0 - sq), 0.0, Vector2(0, _sink + bob))


## Punkt am Papa-Kopf (Studio-Einheiten) -> lokale Position
func _papa_punkt(v: Vector2) -> Vector2:
	return _papa_xf() * (Vector2(v.x, -v.y) * float(_daten.einheit))


func _papa_spit() -> void:
	var target: Node2D = _hirn.ziel()
	var mouth := global_position + _papa_punkt(PAPA_MOUTH)
	var aim := (target.global_position + Vector2(0, -20) - mouth).normalized() if target else Vector2(0, 1)
	var n: int = [2, 3, 5][Game.schwierigkeit] + phase
	Sfx.play("fire", 0.6)
	for i in n:
		var p := ProjectileScript.new()
		p.kind = "fire"
		p.gravity_strength = 420.0
		p.velocity = aim.rotated((i - (n - 1) * 0.5) * 0.24) * 300.0 * _tempo
		get_parent().add_child(p)
		p.global_position = mouth


func _papa_eye_shot() -> void:
	var target: Node2D = _hirn.ziel()
	Sfx.play("fire", 1.3, -4.0)
	for e in PAPA_EYES:
		var from: Vector2 = global_position + _papa_punkt(e)
		var aim := (target.global_position + Vector2(0, -22) - from).normalized() if target else Vector2(0, 1)
		var p := ProjectileScript.new()
		p.kind = "fire"
		p.small = true
		p.gravity_strength = 0.0
		p.velocity = aim * 310.0 * _tempo
		get_parent().add_child(p)
		p.global_position = from


## Papa ab Phase 2 und Vulkan-König in Phase 3: beim Aufprall spritzen kleine Feuerbälle hoch
func _fontaene() -> void:
	for i in [2, 4, 4][Game.schwierigkeit]:
		var p := ProjectileScript.new()
		p.kind = "fire"
		p.small = true
		p.gravity_strength = 900.0
		var side := -1.0 if i < 2 else 1.0
		p.velocity = Vector2(side * (130.0 + (i % 2) * 120.0), -520.0)
		get_parent().add_child(p)
		p.global_position = global_position + Vector2(side * 60.0, -20.0)


## Augen zukneifen und plattgedrückt wackeln
func _ouch() -> void:
	if _eyes_shut < 0.5:
		Sfx.play("boing", randf_range(0.9, 1.15))
	_eyes_shut = 0.9
	_squash = 0.4


# ---------------------------------------------------------------- Treffer

func _hit_rect() -> Rect2:
	if variant == 7:
		var h := maxf(10.0, _size.y - _sink)
		return Rect2(global_position + Vector2(-_size.x * 0.5, -h), Vector2(_size.x, h))
	if _hirn.zug == "rolle":
		# zusammengekugelt ist er kleiner
		return Rect2(global_position + Vector2(-_size.x * 0.40, -_size.y * 0.80), Vector2(_size.x * 0.80, _size.y * 0.80))
	if variant == 6 and _hirn.zug == "ruht":
		# lässt den Kopf hängen: so kommt man auch ohne Rennen und ohne Brett hinauf
		return Rect2(global_position + Vector2(-_size.x * 0.5, -DRACHE_RUHT), Vector2(_size.x, DRACHE_RUHT))
	return Rect2(global_position + Vector2(-_size.x * 0.5, -_size.y), _size)


func _check_players() -> void:
	var me := _hit_rect()
	for p in Game.main.players:
		if not p.is_normal():
			continue
		var pp: Vector2 = p.global_position
		var s: Vector2 = p.body_size()
		var pr := Rect2(pp + Vector2(-s.x * 0.5, -s.y), s)
		if not me.intersects(pr):
			continue
		var away := signf(pp.x - global_position.x)
		if away == 0.0:
			away = 1.0
		if p.velocity.y > 0.0 and pp.y < me.position.y + 30.0:
			p.stomp_bounce()
			p.velocity.y = -760.0
			p.velocity.x = away * 320.0
			if _verwundbar() or p.star_time > 0.0:
				if variant == 7:
					_ouch()
				damage(3 if Game.schwierigkeit == 0 and offen() else 2)
			elif _invuln <= 0.0:
				_dong(p)
			continue
		var harmless: bool = offen() or _wut > 0.0 or sanft > 0.0 or _benommen > 0.0 or (_hirn.has_method("harmlos") and _hirn.harmlos())
		if _invuln > 0.35:
			harmless = true   # gerade getroffen: er ist mit sich selbst beschäftigt
		if variant in [3, 6] and _hirn.zug == "steigt" and _floor_y - global_position.y < 130.0:
			harmless = true   # beim Abheben wird man nur weggepustet
		if p.kid or harmless:
			# Schwindelig/ruhend: schubst nur weg
			p.velocity = Vector2(away * 450.0, -380.0)
		else:
			p.hurt()
			if variant == 7:
				Sfx.papa("lachen")


## Bei Leicht zählt jeder Sprung auf den Kopf, im richtigen Moment aber doppelt
func _verwundbar() -> bool:
	return offen() or (Game.schwierigkeit == 0 and _wut <= 0.0)


## Draufgesprungen, aber er ist hellwach: Dong!
func _dong(p: Node) -> void:
	p.set_meta("umsonst_n", int(p.get_meta("umsonst_n", 0)) + 1)
	_dong_t = 0.3
	_squash = 0.4
	Sfx.play("bump", 0.55, 2.0)
	Sfx.play("coin", 0.42, -9.0)
	var oben := Vector2(p.global_position.x, _hit_rect().position.y)
	Effekte.sterne(get_parent(), oben, 5, 300.0)
	Effekte.ring(get_parent(), oben, Color(0.85, 0.92, 1.0, 0.8), 70.0, 0.3, 0.5)
	Fx.zahl(get_parent(), oben + Vector2(0, -34.0), "Dong!", Color("dfe8ff"), 34)
	if not p.kid:
		_umsonst += 1
	if _umsonst >= 2:
		_umsonst = -3
		Game.main.hud.toast("Erst wenn er schwindelig ist!", Color("ffd23b"))


## Jemand hat ihn angepupst: Beim Ausholen bringt ihn das einmal je Phase völlig aus dem Konzept
func riecht() -> void:
	if not active or _dead or _wut > 0.0 or offen() or _benommen > 0.0 or _gepupst >= phase or not variant in [1, 2, 4] or not is_on_floor():
		return
	_gepupst = phase
	Fx.zahl(get_parent(), global_position + Vector2(0, -_size.y - 26.0), "Igitt!", Color("c8ec78"), 34)
	_hirn.wechsel("pause")
	drehung = 0.0
	schwindlig(1.5)


func hit_by_bubble() -> void:
	if _verwundbar():
		damage(1)
		return
	_abgeprallt += 1
	_dong_t = 0.2
	Sfx.play("bump", 1.3, -8.0)
	if _abgeprallt >= 4 and _wut <= 0.0:
		_abgeprallt = 0
		damage(1)


func damage(n: int) -> void:
	if _dead or _invuln > 0.0 or _wut > 0.0:
		return
	hp -= n
	_invuln = 1.6 if variant in [1, 2, 4] else 1.2
	_blitz = 1.0
	_abgeprallt = 0
	Game.punkte_dazu(150 * n)
	Fx.zahl(get_parent(), global_position + Vector2(0, -_size.y - 20.0), "+%d" % (150 * n), Color("ffd23b"), 32)
	Sfx.play("boss_hit")
	Game.main.camera.shake(5.0, 0.2)
	Game.main.hit_stop(0.07)
	Effekte.volltreffer(get_parent(), global_position + Vector2(0, -_size.y * 0.7))
	if hp <= 0:
		_die()
		return
	var neu := 1 if hp > max_hp * 0.667 else (2 if hp > max_hp * 0.334 else 3)
	var sauer := neu > phase
	if n > 1 or offen():
		_dizzy = 0.0
		_benommen = 0.0
		if not sauer or variant in [5, 7]:
			_hirn.getroffen()
	if variant == 7:
		Sfx.papa("sauer" if sauer else "autsch", "", 1.0, 0.0, true)
		_ouch()
	if sauer:
		phase = neu
		_wut = 1.5
		_dizzy = 0.0
		_benommen = 0.0
		velocity = Vector2.ZERO
		Game.main.hud.show_banner(["", "Jetzt wird er sauer!", "Jetzt wird er richtig wild!"][phase - 1], 1.5, 0.2)


func _die() -> void:
	_dead = true
	if variant == 7:
		_eyes_shut = 99.0
		_jaw = 1.0
		_sink = 0.0
	collision_layer = 0
	set_deferred("collision_mask", 0)
	velocity = Vector2(dir * -120.0, -700.0)
	Sfx.play("boss_down")
	if variant == 7:
		Sfx.papa("verloren", "", 1.0, 0.0, true)
	Game.add_coins(10)
	var mitte := global_position + Vector2(0, -_size.y * 0.5)
	Effekte.volltreffer(get_parent(), mitte)
	for k in 3:
		Effekte.ring(get_parent(), mitte, Color(1.0, 0.85, 0.45, 0.7), 200.0 + k * 90.0, 0.55 + k * 0.18)
	Effekte.funkeln(get_parent(), mitte, Color(1.6, 1.25, 0.5), 30, 520.0, 38.0, 1.2)
	Game.main.boss_defeated(global_position)


# ---------------------------------------------------------------- Bilder

func _spiele(name_: String) -> void:
	if _anim != name_:
		_anim = name_
		_anim_t = 0.0


func _bildnr(i: int) -> void:
	var d: Dictionary = _daten.anim[_anim]
	_bild.frame = d.start + clampi(i, 0, d.n - 1)


func _lauf(delta: float, tempo: float = 1.0) -> void:
	var d: Dictionary = _daten.anim[_anim]
	_anim_t = fposmod(_anim_t + delta * d.fps * tempo, float(d.n))
	_bildnr(int(_anim_t))


## Passende Bewegung wählen und die Figur hinstellen
func _zeige(delta: float) -> void:
	_spritz = maxf(0.0, _spritz - delta)
	_aufprall = maxf(0.0, _aufprall - delta)
	_blick = move_toward(_blick, 1.0 if dir >= 0.0 else -1.0, delta * 7.0)
	if variant == 7:
		_zeige_papa(delta)
	elif _dead or (_dizzy > 0.0 and _aufprall <= 0.0):
		_spiele("schwindel")
		_lauf(delta)
	elif (_aufprall > 0.0 or _benommen > 0.0) and variant in [1, 2, 4]:
		_spiele("sprung")
		_bildnr(3)
	elif not active or _wut > 0.0:
		_spiele("schwimmen" if variant == 5 else ("fliegen" if variant in [3, 6] else "stehen"))
		_lauf(delta, 1.0 if _wut <= 0.0 else 2.4)
	else:
		var pose: Array = _hirn.pose()
		_spiele(pose[0])
		if pose[1] < 0:
			_lauf(delta, pose[2])
		else:
			_bildnr(pose[1])
	_blitz = maxf(0.0, _blitz - delta * 4.5)
	# ein einzelner Schein, danach nur noch sanftes Pulsieren (kein Flackern)
	_mat.set_shader_parameter("blitz", maxf(0.42 * _blitz, 0.14 * (0.5 + 0.5 * sin(_t * 14.0)) if _invuln > 0.0 else 0.0))
	var e: float = _daten.einheit
	_bild.scale = Vector2.ONE * float(_daten.hoehe) * e / FigurAnim.bildhoehe(_bild.texture, _daten.spalten, _daten.bilder)
	_bild.position = Vector2(0, -float(_daten.mitte) * e + 1.0)
	if variant == 7:
		var xf := _papa_xf()
		_bild.transform = xf * Transform2D(0.0, _bild.scale, 0.0, _bild.position)
		_mat.set_shader_parameter("boden_y", _floor_y if _sink > 0.0 and not _dead else 1000000.0)
	else:
		var seite := 1.0 if dir >= 0.0 else -1.0
		if _dead or _anim in ["schwindel", "sprung", "sturz"]:
			_blick = seite
		elif Drehung.bild(_blick, seite) >= 0:
			# um die eigene Achse drehen
			_bild.frame = _daten.anim["drehen"].start + Drehung.bild(_blick, seite)
			seite = Drehung.seite(_blick, seite)
		_bild.scale.x *= seite
		if _hirn.has_method("zittert") and _hirn.zittert():
			_bild.position.x = sin(_t * 60.0) * 3.0
		if _dong_t > 0.0:
			_bild.scale *= Vector2(1.0 + 0.5 * _dong_t, 1.0 - 0.5 * _dong_t)
			_bild.position.y += 24.0 * _dong_t
		# um die Körpermitte drehen
		_bild.rotation = drehung
		var mitte := Vector2(0, -_size.y * 0.5)
		_bild.position = mitte + (_bild.position - mitte).rotated(drehung)
	_hinten.queue_redraw()
	_vorne.queue_redraw()


func _zeige_papa(delta: float) -> void:
	if _eyes_shut > 0.0:
		_spiele("aua")
		_lauf(delta)
	elif _hirn.zug == "ruht":
		_spiele("schwindel")
		_lauf(delta)
	elif maxf(_jaw, Sfx.papa_mund()) > 0.08:
		# beim Reden folgt der Mund der Lautstärke
		_spiele("mund")
		_bildnr(roundi(maxf(_jaw, Sfx.papa_mund()) * 5.0))
	elif _glow > 0.02:
		_spiele("augen")
		_bildnr(roundi(_glow * 3.0))
	else:
		_spiele("schweben")
		_lauf(delta)


static var _schein_tex: GradientTexture2D


## Weicher Lichtschein (Werte über 1 glühen)
func _schein(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	if _schein_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.42))
		_schein_tex = GradientTexture2D.new()
		_schein_tex.gradient = g
		_schein_tex.fill = GradientTexture2D.FILL_RADIAL
		_schein_tex.fill_from = Vector2(0.5, 0.5)
		_schein_tex.fill_to = Vector2(1.0, 0.5)
		_schein_tex.width = 128
		_schein_tex.height = 128
	ci.draw_texture_rect(_schein_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


func _male_hinten() -> void:
	if _dead:
		return
	# Schatten am Boden, je höher der Gegner, desto kleiner
	var h := maxf(0.0, _floor_y - global_position.y) if active else 0.0
	if _sink <= 0.0 and h < 420.0:
		var nah := 1.0 - h / 420.0
		PlayerVisual.schatten(_hinten, Vector2(0, h + 1.0), _size.x * (0.45 + 0.35 * nah), 0.65 * nah)
	var platz: Variant = landeplatz()
	if platz != null:
		# hier landet er gleich
		var z: Vector2 = platz - global_position
		var puls := 0.5 + 0.5 * sin(_t * 22.0)
		_hinten.draw_set_transform(z + Vector2(0, -3), 0.0, Vector2(1.0, 0.24))
		_hinten.draw_circle(Vector2.ZERO, _size.x * 0.62, Color(1.0, 0.25, 0.15, 0.20 + 0.20 * puls), true, -1.0, true)
		_hinten.draw_arc(Vector2.ZERO, _size.x * (0.62 + 0.10 * puls), 0.0, TAU, 40, Color(1.6, 0.45, 0.2, 0.9), 7.0, true)
		_hinten.draw_set_transform_matrix(Transform2D.IDENTITY)
	var mitte := Vector2(0, -_size.y * 0.5)
	match variant:
		4: _schein(_hinten, mitte, 130.0, Color(1.3, 0.45, 0.1, 0.30 + 0.08 * sin(_t * 4.0)))
		6: _schein(_hinten, mitte, 210.0, Color(1.2, 0.35, 0.2, 0.26 + 0.05 * sin(_t * 3.0)))
		7:
			if _sink <= 0.0:
				_schein(_hinten, mitte, 230.0, Color(1.1, 0.4, 0.55, 0.22 + 0.05 * sin(_t * 3.0)))


func _male_vorne() -> void:
	if _dead:
		return
	if variant == 4:
		# Glut steigt aus der Krone
		for i in 7:
			var k := fmod(_t * 0.7 + i * 0.143, 1.0)
			var x := sin(i * 2.4 + _t * 1.5) * (10.0 + 22.0 * k)
			_schein(_vorne, Vector2(x, -_size.y - 14.0 - k * 60.0), 6.0 * (1.0 - k) + 2.0, Color(2.4, 1.0 - 0.5 * k, 0.2, 0.9 * (1.0 - k)))
	if variant == 6 and _hirn.zug == "feuer":
		var m := _dragon_point(DRAGON_MOUTH) - global_position
		_schein(_vorne, m, 44.0 + 8.0 * sin(_t * 30.0), Color(2.2, 0.8, 0.15, 0.7))
	if variant == 7:
		if _hirn.zug == "mund":
			_schein(_vorne, _papa_punkt(PAPA_MOUTH - Vector2(0, 0.12)), 46.0 + 8.0 * sin(_t * 30.0), Color(2.4, 0.9, 0.2, 0.9 * _jaw))
		if _glow > 0.02 and _eyes_shut <= 0.0:
			for e in PAPA_EYES:
				_schein(_vorne, _papa_punkt(e), 60.0 * _glow, Color(2.6, 0.7, 0.15, 0.85 * _glow))
	if offen():
		var oben := -(_size.y - _sink) - 16.0
		for i in 4 if _hirn.sterne() else 0:
			var a := _t * 5.0 + TAU * i / 4.0
			var gr := 0.75 + 0.25 * sin(a)
			Fx.star(_vorne, Vector2(cos(a) * _size.x * 0.42, oben + sin(a) * 10.0), 11.0 * gr, 5.0 * gr, Color(1.5, 1.2, 0.3), _t * 4.0, Color.WHITE, 1.5)
		# gelber Pfeil: jetzt draufspringen!
		var auf := oben - 34.0 - absf(sin(_t * 7.0)) * 16.0
		_vorne.draw_colored_polygon(PackedVector2Array([Vector2(-21, auf - 24), Vector2(21, auf - 24), Vector2(0, auf + 4)]), Color(0.17, 0.10, 0.32))
		_vorne.draw_colored_polygon(PackedVector2Array([Vector2(-14, auf - 20), Vector2(14, auf - 20), Vector2(0, auf - 2)]), Color(1.5, 1.2, 0.25))
