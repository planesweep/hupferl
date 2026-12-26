extends Node2D
## Kleine versteckte Witze im ganzen Spiel. Jeder steht für sich in einer Funktion und kostet fast nichts.
## (Eine Liste mit allen Auslösern steht im README unter "Geheimnisse". Kinder: bitte nicht spicken!)

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const FlagScript := preload("res://scripts/flag.gd")
const ROSA := Color("ffb3dc")
const EINSCHLAFEN := 22.0      # Sekunden

## Pausenmenü: beim wievielten Mal es anders heißt
const PAUSEN := {5: "Schon wieder Pause?", 10: "Pipi-Pause?", 15: "Papa braucht Kaffee", 20: "Pausen-Weltmeister!"}
## Feiertage "Monat-Tag": Kopfbedeckung und Gruß
const FEIERTAGE := {"12-6": ["muetze", "Lasst uns froh und munter sein!"], "12-24": ["muetze", "Frohe Weihnachten!"], "12-25": ["muetze", "Frohe Weihnachten!"],
		"12-26": ["muetze", "Frohe Weihnachten!"], "12-31": ["partyhut", "Guten Rutsch!"], "1-1": ["partyhut", "Frohes neues Jahr!"]}

static var heute := {}         # zum Testen: ein anderes Datum, sonst zählt die Uhr des Geräts
static var _pausen := 0
static var _gesagt := {}       # was es nur einmal gibt, bis das Spiel beendet wird

var m: Node
var _t := 0.0
var _linksrum := 0.0
var _links_stufe := 0
var _ruhe := {}                # Spieler -> so lange steht er schon still
var _pupser := {}              # Spieler -> [wann zuletzt, wie oft]
var _konzert := 0
var _konzert_t := 0.0
var _konzert_pause := 0.0
var _gruben := {}              # Loch -> wie oft hineingefallen
var _war_blase := {}
var _luft := {}                # Spieler -> war gerade in der Luft
var _absprung := {}
var _synchron := 0
var _muenzen := 0
var _fertig_t := -1.0


static func haenge_an(main: Node) -> Node2D:
	if Game.demo:
		return null
	var w: Node2D = load("res://scripts/witze.gd").new()
	w.m = main
	main.world.add_child(w)
	return w


static func _datum() -> Dictionary:
	return heute if not heute.is_empty() else Time.get_datetime_dict_from_system()


## Überschrift der Pause
static func pausentitel() -> String:
	_pausen += 1
	return PAUSEN.get(_pausen, "Pause")


## Am 1. April heißt das Spiel anders
static func titel() -> String:
	var d := _datum()
	return "Sternenpupser" if d.month == 4 and d.day == 1 else "Sternenhüpfer"


func _ready() -> void:
	z_index = 40
	process_priority = 10      # nach den Figuren, sonst machen die gleich wieder die Augen auf
	add_to_group("pupszeugen")
	_muenzen = Game.coins
	_feiertag()
	_nachteule()


func _einmal(was: String) -> bool:
	if _gesagt.has(was):
		return false
	_gesagt[was] = true
	return true


func _physics_process(delta: float) -> void:
	_t += delta
	if m.completing:
		_im_ziel(delta)
		return
	if m.game_over or m.players.is_empty():
		return
	_zahlen()
	if m.geheim and m.geheim.drin:
		_ruhe.clear()
		return
	_falsche_richtung(delta)
	_loch()
	_synchronspringen()
	_schlafen(delta)
	_orchester(delta)


# ---------------------------------------------------------------- Kalender und Uhr

func _feiertag() -> void:
	var d := _datum()
	var tag: Array = FEIERTAGE.get("%d-%d" % [d.month, d.day], [])
	if tag.is_empty():
		return
	for p in m.players:
		if p.visual.hut == "":
			p.visual.hut = tag[0]
	get_tree().create_timer(2.0, false).timeout.connect(_feiertag_nachzuegler.bind(tag[0]))
	if _einmal("feiertag"):
		m.hud.toast(tag[1], Color("ffe08a"))


## Wer später einsteigt, bekommt auch eine Mütze
func _feiertag_nachzuegler(hut: String) -> void:
	for p in m.players:
		if is_instance_valid(p) and p.visual.hut == "":
			p.visual.hut = hut
	get_tree().create_timer(2.0, false).timeout.connect(_feiertag_nachzuegler.bind(hut))


func _nachteule() -> void:
	var h: int = _datum().get("hour", 12)
	if (h >= 22 or h < 5) and _einmal("nacht"):
		m.hud.toast("Psst, so spät noch? Nur noch EIN Level, ja?", Color("b9b4ff"))


# ---------------------------------------------------------------- Falsche Richtung

## Am Anfang des Levels immer weiter nach links gegen den Rand laufen
func _falsche_richtung(delta: float) -> void:
	var drueckt := false
	for p in m.players:
		drueckt = drueckt or (p.is_normal() and p.facing < 0 and p.global_position.x < 70.0 and p.is_on_wall())
	if not drueckt:
		_linksrum = maxf(0.0, _linksrum - delta * 2.0)
		return
	_linksrum += delta
	if _links_stufe == 0 and _linksrum > 1.6:
		_links_stufe = 1
		m.hud.toast("Falsche Richtung! Das Abenteuer liegt rechts.", ROSA)
		Sfx.play("bump", 0.8)
	elif _links_stufe == 1 and _linksrum > 5.0:
		_links_stufe = 2
		m.hud.toast("Hier ist nichts. Wirklich nicht. Umdrehen!", ROSA)
		Sfx.play("bump", 0.7)
	elif _links_stufe == 2 and _linksrum > 8.5:
		_links_stufe = 3
		m.hud.toast("Na gut, du gibst ja doch keine Ruhe.", Color("ffd23b"))
		Sfx.play("star")
		for i in 10:
			var c: Node2D = m.CoinScript.new()
			c.falling = true
			m._spawn(c, Vector2(40.0 + i * 22.0, m.camera.view_rect().position.y - 20.0 - i * 26.0))


# ---------------------------------------------------------------- Dreimal ins selbe Loch

func _loch() -> void:
	for p in m.players:
		var blase: bool = not p.is_alive()
		if blase and not _war_blase.get(p, false) and p.global_position.y > m.level_size.y - 40.0:
			var wo := int(p.global_position.x / 200.0)
			_gruben[wo] = _gruben.get(wo, 0) + 1
			match _gruben[wo]:
				3: m.hud.toast("Das Loch ist immer noch da!", ROSA)
				5: m.hud.toast("Das Loch kennt euch schon beim Namen.", ROSA)
				8: m.hud.toast("Vielleicht drüber statt hinein?", ROSA)
		_war_blase[p] = blase


# ---------------------------------------------------------------- Alle springen genau gleichzeitig

func _synchronspringen() -> void:
	var alle: Array = m.players.filter(func(p: Node) -> bool: return p.is_normal() and p.kind != "bot")
	for p in alle:
		var oben: bool = p.velocity.y < -450.0
		if oben and not _luft.get(p, false):
			_absprung[p] = _t
			if alle.size() >= 2 and alle.all(func(q: Node) -> bool: return _t - float(_absprung.get(q, -9.0)) < 0.16):
				_synchron += 1
				_absprung.clear()
				if _synchron == 4:
					m.hud.toast("Synchronspringen! Die Jury gibt eine glatte 10.", Color("ffd23b"))
					Sfx.play("goal", 1.3, -4.0)
					for q in alle:
						Effekte.sterne(m.world, q.global_position + Vector2(0, -50), 5)
			elif alle.size() >= 2:
				get_tree().create_timer(0.2, false).timeout.connect(_allein_gesprungen.bind(p.slot))
		_luft[p] = oben


## Ist nach dem Absprung niemand mitgekommen, beginnt das Zählen von vorn
func _allein_gesprungen(slot: int) -> void:
	if _absprung.keys().any(func(p: Node) -> bool: return is_instance_valid(p) and p.slot == slot):
		_synchron = 0


# ---------------------------------------------------------------- Einschlafen

func _schlafen(delta: float) -> void:
	for p in m.players:
		var still: bool = p.is_normal() and p.is_on_floor() and p.velocity.length() < 12.0 and p._pups_pause <= 0.0 and p.kind != "bot" \
				and not m.boss_active
		var war: float = _ruhe.get(p, 0.0)
		_ruhe[p] = war + delta if still else 0.0
		if war < EINSCHLAFEN and _ruhe[p] >= EINSCHLAFEN:
			Sfx.play("kid", 0.5, -8.0)
		elif war >= EINSCHLAFEN and not still:
			Sfx.play("boing", 1.5, -4.0)
			m.hud.toast("Guten Morgen, %s!" % Game.PLAYER_NAMES[p.slot], Game.PLAYER_COLORS[p.slot].lightened(0.35))
	queue_redraw()


func _process(_delta: float) -> void:
	for p in _ruhe:
		if is_instance_valid(p) and _ruhe[p] >= EINSCHLAFEN and p.visual._figur:
			# Augen zu und langsam atmen
			p.visual._warten = 0.0
			p.visual._spass = ""
			p.visual._figur.spiele("blinzeln")
			p.visual._figur.zeige(4)
			p.visual._drehpunkt.scale *= Vector2(1.0 - 0.02 * sin(_t * 2.0), 1.0 + 0.03 * sin(_t * 2.0))


func _draw() -> void:
	for p in _ruhe:
		if not is_instance_valid(p) or _ruhe[p] < EINSCHLAFEN:
			continue
		for i in 3:
			var k := fposmod(_t * 0.45 + i / 3.0, 1.0)
			var ort: Vector2 = p.global_position + Vector2(16.0 + 22.0 * k + sin(_t * 2.0 + i * 2.0) * 5.0, -p.body_size().y - 22.0 - 60.0 * k)
			draw_set_transform(ort, sin(_t * 1.6 + i) * 0.25, Vector2.ONE)
			Fx.text(self, Game.font, Vector2.ZERO, "Z" if i == 0 else "z", int(16.0 + 16.0 * k), Color(1, 1, 1, sin(k * PI)), HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# ---------------------------------------------------------------- Pups-Orchester

func gepupst(wer: Node) -> void:
	if not wer in m.players or m.completing or (m.geheim and m.geheim.drin):
		return
	var n: int = _pupser.get(wer, [0.0, 0])[1] + 1
	_pupser[wer] = [_t, n]
	if n == 12:
		m.hud.toast("%s, das reicht! Fenster auf!" % Game.PLAYER_NAMES[wer.slot], Color("c8ec78"))
		Effekte.teilchen(m.world, wer.global_position + Vector2(-260, -90), Color.WHITE, {"bild": "blatt", "n": 26, "tempo": 620.0, "groesse": 18.0, "zeit": 1.3,
				"richtung": Vector2(1, -0.1), "faecher": 12.0, "flaeche": 70.0, "schwere": 40.0, "dreh": 300.0, "farben": Effekte.STREUSEL})
		Sfx.play("flap", 0.6)
	if _konzert_pause > 0.0:
		return
	var zusammen := _pupser.values().filter(func(e: Array) -> bool: return _t - e[0] < 1.1).size()
	if zusammen >= 2:
		if _konzert == 0:
			_konzert_t = 0.9       # vielleicht kommt noch jemand dazu
		_konzert = maxi(_konzert, zusammen)


func _orchester(delta: float) -> void:
	_konzert_pause = maxf(0.0, _konzert_pause - delta)
	if _konzert == 0:
		return
	_konzert_t -= delta
	if _konzert_t > 0.0 and _konzert < 4:
		return
	m.hud.show_banner(["Pups-Duett!", "Pups-Trio!", "PUPS-ORCHESTER!"][_konzert - 2], 2.0, 0.24)
	Game.add_coins(_konzert)
	for i in _konzert * 2 + 1:
		get_tree().create_timer(0.16 * i, false).timeout.connect(Sfx.pups.bind("kurz", [0.8, 1.0, 1.2, 1.35, 1.6, 1.35, 1.2, 1.0, 0.7][i], -5.0))
	_konzert = 0
	_konzert_pause = 15.0


# ---------------------------------------------------------------- Besondere Zahlen

func _zahlen() -> void:
	if Game.coins == _muenzen:
		return
	var vorher := _muenzen
	_muenzen = Game.coins
	if vorher < 42 and _muenzen >= 42 and _einmal("42"):
		m.hud.toast("42 Münzen! Das ist die Antwort. Aber auf welche Frage?", Color("9ae8ff"))
	elif vorher < 99 and _muenzen == 99:
		_luftballons()


## 99 Münzen: Luftballons steigen auf
func _luftballons() -> void:
	m.hud.toast("99 … Luftballons!", Color("ff8a8a"))
	var ebene := CanvasLayer.new()
	ebene.layer = 3
	add_child(ebene)
	var vp := get_viewport_rect().size
	var tex := FigurAnim.bogen("zubehoer_ballon")
	for i in 11:
		var b := Sprite2D.new()
		b.texture = tex
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.modulate = Color.from_hsv(randf(), 0.55, 1.0)
		b.scale = Vector2.ONE * randf_range(70.0, 120.0) / tex.get_height()
		b.position = Vector2(vp.x * (i + 0.5) / 11.0 + randf_range(-30, 30), vp.y + 80.0)
		ebene.add_child(b)
		var tw := b.create_tween()
		var dauer := randf_range(3.6, 6.0)
		tw.tween_property(b, "position:y", -120.0, dauer).set_delay(randf() * 1.6)
		tw.parallel().tween_property(b, "position:x", b.position.x + randf_range(-90, 90), dauer).set_trans(Tween.TRANS_SINE)
	get_tree().create_timer(8.0, false).timeout.connect(ebene.queue_free)


# ---------------------------------------------------------------- Im Ziel

func _im_ziel(delta: float) -> void:
	if _fertig_t < 0.0:
		_fertig_t = 0.0
		for f in m.world.get_children():
			if f.get_script() == FlagScript and f.goal and f.active:
				for p in m.players:
					if absf(p.global_position.x - f.global_position.x) < 60.0 and f.global_position.y - p.global_position.y > 3.0 * m.T:
						m.hud.toast("Von ganz oben! Haltungsnote 10,0.  +5 Münzen", Color("ffd23b"))
						Game.add_coins(5)
						Effekte.sterne(m.world, p.global_position, 9, 420.0)
						return
	var vorher := _fertig_t
	_fertig_t += delta
	if vorher < 3.4 and _fertig_t >= 3.4 and int(m.hud._abr.get("gesamt", 0)) > 9000:
		m.hud.toast("Das sind ja … über NEUNTAUSEND!", Color("ffb03a"))
		Sfx.play("thunder", 1.2, -6.0)
