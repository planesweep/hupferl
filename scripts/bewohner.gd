extends Node2D
## Freundliche Bewohner ("k" im Level). In jeder Welt wohnt ein besonderer mit einem eigenen Spielchen (scripts/bewohner_*.gd),
## dazu überall Hoppel der Hase und Mimi die Maus. Hier steht, was alle können: grüßen, plaudern, zurückwinken, trösten,
## beim ersten Besuch 5 Münzen schenken, über Pupse lachen und zurückpupsen, vor dem Endgegner zittern.
## Was sie sagen, steht in scripts/bewohner_texte.gd.

const Figur := preload("res://scripts/figur.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")
const PlayerVisual := preload("res://scripts/player_visual.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Pups := preload("res://scripts/pups.gd")
const Fx := preload("res://scripts/fx.gd")
const ItemScript := preload("res://scripts/item.gd")
const CoinScript := preload("res://scripts/coin.gd")
const Texte := preload("res://scripts/bewohner_texte.gd")

const T := 48.0
## Wer wohnt in welcher Welt?
const BESONDERE := {"wiese": "buddel", "schnee": "yeti", "wasser": "schildi", "wolken": "wolle", "vulkan": "frosch",
		"drache": "igel", "finale": "schweini"}
const FIGUREN := {"hoppel": 4, "mimi": 5, "buddel": 6, "yeti": 7, "frosch": 8, "igel": 9, "schweini": 10, "schildi": 11, "wolle": 12}
const STIMMEN := {"hoppel": 1.3, "mimi": 1.55, "buddel": 1.0, "yeti": 0.72, "frosch": 0.9, "igel": 1.42, "schweini": 1.15,
		"schildi": 0.82, "wolle": 1.05}
const TUECHER := [Color("ff8ac0"), Color("7ad0ff"), Color("ffb03a"), Color("a58af0"), Color("7ed66a")]
const RAND := 120.0          # so weit außerhalb des Bildes schlafen sie
const NAH := 260.0           # ab hier wird gegrüßt
const FERN := 700.0          # wer so weit weg war, wird neu begrüßt
const FREI := [".", "o", "b", "f", "S", "k"]
## Lange Bewegungen laufen ab diesem Bild im Kreis (vorher: hineinkommen)
const SCHLEIFE_AB := {"verstecken": 4}

static var _bekannt := {}    # wen habt ihr seit dem Start schon getroffen?
static var _kasten: StyleBoxFlat
static var _klaenge := {}

var wer := "hoppel"
var nummer := 0
var groesse := 0.92
var blase_y := -88.0         # Spitze der Sprechblase über den Füßen
var blase_x := 0.0           # zur Seite gerückt, wenn oben jemand steht

var _figur: Figur
var _fuss := Vector2.ZERO    # hier steht die Figur (wer schwebt, rückt sie nach oben)
var _t := 0.0
var _seite := -1.0
var _blick := -1.0
var _spass := ""             # einmalige Bewegung
var _ruhe := "stehen"        # das tut er, wenn nichts los ist
var _beschenkt := false
var _pups_geschenk := false
var _pups_in := -1.0         # so lange, bis er zurückpupst
var _gegruesst := false
var _besuche := 0
var _verluste := 0           # so viele verlorene Leben hat er schon getröstet
var _formen := {}            # Platz des Spielers -> wie er zuletzt aussah
var _wink_t := 0.0
var _wink_nr := 0
var _gewonnen := false
var _blasen_t := 0.0
var _stimme: AudioStreamPlayer

var _zeilen: PackedStringArray = []
var _breite := 0.0
var _text_t := 0.0
var _text_dauer := 1.0
var _still := 0.0            # so lange hat er nichts gesagt
var _reihe: Array[String] = []   # das sagt er gleich noch
var _tipp_nr := 0
var _tipps_noch := 0
var _geplaudert := false
var _vorne: Node2D


## Der erste "k" im Level ist der Bewohner der Welt, danach kommen Hoppel und Mimi, dann wieder er
static func fuer(thema: String, platz: int, level: int) -> Node2D:
	var reihe := [BESONDERE.get(thema, "buddel"), "hoppel", "mimi"] if level % 2 == 0 else [BESONDERE.get(thema, "buddel"), "mimi", "hoppel"]
	var name_: String = reihe[platz % 3]
	var b: Node2D = (load("res://scripts/bewohner_%s.gd" % name_) if platz % 3 == 0 else load("res://scripts/bewohner.gd")).new()
	b.wer = name_
	b.nummer = platz + level
	return b


func _ready() -> void:
	add_to_group("bewohner")
	z_index = 2
	_figur = Figur.new(FIGUREN[wer])
	add_child(_figur)
	_figur.tuchfarbe(TUECHER[nummer % TUECHER.size()])
	_vorne = Node2D.new()
	_vorne.z_index = 6
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	_t = nummer * 1.7
	if wer == "hoppel":
		blase_y = -92.0
	_einrichten()
	_figur.position = _fuss
	_figur.scale = Vector2(-groesse, groesse)


func _process(delta: float) -> void:
	if not Game.main.is_near_view(global_position, RAND):
		if _gegruesst:
			_verabschiedet()
		return
	_t += delta
	var p: Node2D = Game.main.nearest_alive_player(global_position)
	if p:
		_schaut(p.global_position - global_position, p)
	_winkt_zurueck(delta)
	_redet(delta, p)
	if _pups_in > 0.0:
		_pups_in -= delta
		if _pups_in <= 0.0:
			_starte("pups")
	if Game.main.boss_done and not _gewonnen:
		_gewonnen = true
		_sagt(Texte.BOSS_GESCHAFFT[nummer % Texte.BOSS_GESCHAFFT.size()])
		_starte("tanzen")
	elif Game.main.completing and _spass == "" and _ruhe == "stehen":
		_starte("tanzen")
	_eigenes(delta, p)
	_blick = move_toward(_blick, _seite, delta * 8.0)
	_bewegung(delta)
	if Game.main.underwater:
		_blubbert(delta)


# ---------------------------------------------------------------- Das füllt jeder für sich aus

## Eigenes Zubehör anlegen, Größe einstellen
func _einrichten() -> void:
	pass


## Das eigene Spielchen. p = nächster Mitspieler (oder null)
func _eigenes(_delta: float, _p: Node2D) -> void:
	pass


## Jemand hat gepupst: true = er macht etwas Eigenes und lacht jetzt nicht mit
func _eigener_pups() -> bool:
	return false


## Schaut er gerade den Spieler an?
func _schaut_hin() -> bool:
	return true


## Darf er zwischendurch plaudern?
func _hat_zeit() -> bool:
	return true


# ---------------------------------------------------------------- Besuch

## Jemand ist in der Nähe: anschauen, grüßen, beschenken
func _schaut(d: Vector2, p: Node2D) -> void:
	if absf(d.x) > 14.0 and _schaut_hin():
		_seite = signf(d.x)
	var weit := d.length()
	if weit < NAH:
		if not _gegruesst:
			_gegruesst = true
			_gruesst(p)
		_bemerkt(p)
	elif weit > FERN and _gegruesst:
		_verabschiedet()
	if not _beschenkt and _beruehrt(d):
		_beschenkt = true
		if _spass in ["", "winken"]:
			_starte("tanzen")
		_reihe.push_front(Texte.GESCHENK[nummer % Texte.GESCHENK.size()])
		_schenke(5)


func _beruehrt(d: Vector2) -> bool:
	return absf(d.x) < 46.0 and absf(d.y) < (200.0 if Game.main.fliegen else 60.0)


func _verabschiedet() -> void:
	_gegruesst = false
	_reihe.clear()
	_text_t = 0.0
	_vorne.queue_redraw()


func _gruesst(p: Node2D) -> void:
	var neu := not _bekannt.has(wer)
	_bekannt[wer] = true
	_besuche += 1
	_tipps_noch = 4
	_geplaudert = false
	_reihe.clear()
	if _spass == "" and _ruhe == "stehen":
		_starte("winken")
	Sfx.play("kid", STIMMEN[wer], -8.0)
	var getroest := _troestet(p)
	if _vor_dem_boss():
		# stehen mehrere da, sagt jeder etwas anderes
		var i := get_tree().get_nodes_in_group("bewohner").find(self)
		_reihe.append(Texte.BOSS[_boss_nummer()][i % 3])
		_reihe.append(Texte.BOSS[_boss_nummer()][(i + 1) % 3])
	elif neu:
		_reihe.append_array(_texte("hallo"))
	elif getroest == "":
		_reihe.append(_mit_namen(_einer("wieder", _besuche + nummer), p))
	if getroest != "":
		_reihe.append(getroest)
	_formen.erase(p.slot)
	_still = 9.0   # sofort loslegen


## Hat jemand seit dem letzten Mal ein Leben verloren?
func _troestet(p: Node2D) -> String:
	if Game.main._verluste <= _verluste:
		return ""
	_verluste = Game.main._verluste
	return _mit_namen(_einer("trost", _verluste), p)


## Winzig, riesig oder glitzernd: das fällt auf
func _bemerkt(p: Node2D) -> void:
	var f := "muschel" if p.star_time > 0.0 else ("mini" if p.form == "mini" else ("gross" if p.is_big() else ""))
	if _formen.get(p.slot, "") != f:
		_formen[p.slot] = f
		if f != "" and _reihe.size() < 3:
			_reihe.append(_einer(f, 0))
	if _gegruesst and Game.main._verluste > _verluste and p.is_normal():
		_reihe.push_front(_troestet(p))


## Wer winkt, dem wird zurückgewunken; jedes zweite Mal gibt es ein Tänzchen
func _winkt_zurueck(delta: float) -> void:
	_wink_t = maxf(0.0, _wink_t - delta)
	if _wink_t > 0.0 or _spass != "" or _pups_in > 0.0 or _ruhe != "stehen":
		return
	for p in Game.main.players:
		if p.is_normal() and p.visual._spass == "winken" and p.global_position.distance_to(global_position) < NAH + 40.0:
			_wink_t = 5.0
			_starte("winken" if _wink_nr % 2 == 0 else "tanzen")
			if _text_t <= 0.0 and _reihe.is_empty() and not _redet_jemand():
				_sagt(_einer("winken", _wink_nr))
			_wink_nr += 1
			Sfx.play("kid", STIMMEN[wer] * 1.1, -10.0)
			return


func _schenke(n: int) -> void:
	Game.add_coins(n)
	Sfx.play("coin")
	var oben := global_position + Vector2(0, blase_y - 64.0)
	Fx.zahl(get_parent(), oben, "+%d Münzen" % n, Color("ffd23b"), 26)
	Effekte.funkeln(get_parent(), global_position + _fuss + Vector2(0, -40), Color(1.5, 1.25, 0.5), 14, 220.0, 28.0, 0.8)


# ---------------------------------------------------------------- Pupsen

## Jemand hat gepupst!
func riecht() -> void:
	if _pups_in > 0.0 or _spass == "pups":
		return
	if not _pups_geschenk:
		_pups_geschenk = true
		_schenke(3)
	if _eigener_pups():
		return
	_lacht()


func _lacht() -> void:
	if not _redet_jemand():
		_sagt(_einer("pups", randi()), 2.6)
	_starte("tanzen")
	_pups_in = 1.3
	for b in _nachbarn(420.0):
		b._lacht_mit()


## Lachen steckt an. Nur einmal weiter, sonst hört es nie auf.
func _lacht_mit() -> void:
	if _spass == "" and _pups_in <= 0.0 and _ruhe == "stehen":
		_starte("tanzen")


## Ein anderer Bewohner hat gepupst
func _nachbar_pupst(b: Node2D) -> void:
	if _spass == "pups" or _pups_in > 0.0 or _ruhe != "stehen":
		return
	_starte("tanzen")
	if _text_t <= 0.0 and not _redet_jemand():
		_sagt(Texte.NACHBAR_PUPS[randi() % Texte.NACHBAR_PUPS.size()] % Texte.WER[b.wer].name)


# ---------------------------------------------------------------- Bewegung

func _bewegung(delta: float) -> void:
	var b := _seite
	if _spass != "":
		_blick = _seite
		var vorher := int(_figur.zeit)
		var durch: bool = _figur.weiter(delta * float(_figur.plan[_spass].fps))
		if _spass == "pups" and vorher < 4 and int(_figur.zeit) >= 4:
			_pupst()
		if durch:
			var war := _spass
			_spass = ""
			_fertig(war)
	elif Drehung.bild(_blick, _seite) >= 0:
		_figur.spiele("drehen")
		_figur.zeige(Drehung.bild(_blick, _seite))
		b = Drehung.seite(_blick, _seite)
	else:
		if _figur.anim != _ruhe and not (_ruhe == "stehen" and _figur.anim == "blinzeln"):
			_figur.spiele(_ruhe)
		if _figur.weiter(delta * float(_figur.plan[_figur.anim].fps)):
			if _ruhe == "stehen":
				_figur.spiele("blinzeln" if randf() < 0.4 else "stehen")
			elif SCHLEIFE_AB.has(_ruhe):
				_figur.zeit += SCHLEIFE_AB[_ruhe]
				_figur.zeige(int(_figur.zeit))
	_figur.scale = Vector2(b, 1.0) * groesse
	_figur.position = _fuss + Vector2(sin(_t * 46.0) * 1.4 if _zittert() else 0.0, 0.0)


func _starte(was: String) -> void:
	_spass = was
	_figur.anim = ""
	_figur.spiele(was)


## Eine einmalige Bewegung ist zu Ende
func _fertig(_was: String) -> void:
	pass


func _pupst() -> void:
	Sfx.pups("", STIMMEN[wer] * 0.92, -3.0)
	var hinten := global_position + _fuss + Vector2(-_seite * 22.0 * groesse, -21.0 * groesse)
	Pups.wolke(get_parent(), hinten, Vector2(-_seite, -0.2), 0.5)
	for b in _nachbarn(300.0):
		b._nachbar_pupst(self)


## Vor dem Endgegner schlottern allen die Knie, immer wieder ein bisschen
func _zittert() -> bool:
	return _vor_dem_boss() and _spass == "" and fmod(_t, 3.4) < 1.5


func _blubbert(delta: float) -> void:
	_blasen_t -= delta
	if _blasen_t <= 0.0:
		_blasen_t = randf_range(2.2, 4.0)
		Effekte.teilchen(get_parent(), global_position + _fuss + Vector2(_seite * 16.0, blase_y * 0.6 - _fuss.y), Color(0.9, 1.0, 1.0, 0.8),
				{"bild": "blase", "n": 3, "tempo": 34.0, "groesse": 11.0, "zeit": 1.2, "schwere": -150.0, "ende": 1.0})


# ---------------------------------------------------------------- Reden

func _texte(was: String) -> Array:
	return Texte.WER[wer].get(was, [""])


func _einer(was: String, i: int) -> String:
	var liste := _texte(was)
	return liste[i % liste.size()]


func _mit_namen(s: String, p: Node2D) -> String:
	return s % Game.PLAYER_NAMES[p.slot] if "%s" in s else s


func _boss_nummer() -> int:
	return clampi(Game.main.boss_variant, 1, 7)


func _vor_dem_boss() -> bool:
	return Game.main.boss != null and not Game.main.boss_done


## Was er von sich aus erzählt, wenn jemand stehen bleibt
func _tipps() -> Array:
	if _vor_dem_boss():
		return Texte.BOSS[_boss_nummer()]
	if wer != "hoppel" and wer != "mimi":
		return _texte("tipps")
	var liste: Array = Texte.FLIEGEN.duplicate() if Game.main.fliegen else []
	liste.append_array(Texte.WELT.get(Game.main.theme_name, []))
	liste.append_array(_texte("tipps"))
	return liste


func _redet(delta: float, p: Node2D) -> void:
	if _text_t > 0.0:
		_text_t -= delta
		_still = 0.0
		_vorne.queue_redraw()
		return
	_still += delta
	if p == null or p.global_position.distance_to(global_position) > NAH + 90.0:
		_reihe.clear()
		return
	if _still < 0.3 or _redet_jemand():
		return
	if not _reihe.is_empty():
		_sagt(_reihe.pop_front())
	elif _still > 4.5 and _tipps_noch > 0 and _hat_zeit() and _spass == "":
		_tipps_noch -= 1
		var nachbarn := _nachbarn(330.0)
		if not nachbarn.is_empty() and not _geplaudert and nachbarn[0]._reihe.is_empty() and not _vor_dem_boss():
			var g: Array = Texte.GESPRAECH[(nummer + _besuche) % Texte.GESPRAECH.size()]
			_geplaudert = true
			nachbarn[0]._geplaudert = true
			nachbarn[0]._reihe.append(g[1])
			_sagt(g[0] % Texte.WER[nachbarn[0].wer].name)
			return
		var liste := _tipps()
		_sagt(liste[(_tipp_nr + nummer) % liste.size()])
		_tipp_nr += 1


## Es redet immer nur einer, sonst liegen die Sprechblasen aufeinander
func _redet_jemand() -> bool:
	for b in _nachbarn(460.0):
		if b._text_t > 0.0:
			return true
	return false


func _nachbarn(weit: float) -> Array:
	return get_tree().get_nodes_in_group("bewohner").filter(func(b: Node2D) -> bool:
		return b != self and b.global_position.distance_to(global_position) < weit)


func _sagt(text: String, dauer: float = 0.0) -> void:
	if text == "":
		return
	const BREIT := 330.0
	var font: Font = Game.font
	_zeilen = PackedStringArray()
	if _wie_breit(font, text) <= BREIT:
		_zeilen.append(text)
	else:
		# auf zwei möglichst gleich lange Zeilen verteilen
		var bester := INF
		for i in text.length():
			if text[i] != " ":
				continue
			var a := text.substr(0, i)
			var b := text.substr(i + 1)
			var w := maxf(_wie_breit(font, a), _wie_breit(font, b))
			if w < bester:
				bester = w
				_zeilen = PackedStringArray([a, b])
	_breite = 0.0
	for z in _zeilen:
		_breite = maxf(_breite, _wie_breit(font, z))
	_text_dauer = dauer if dauer > 0.0 else clampf(1.7 + text.length() * 0.055, 2.0, 5.0)
	_text_t = _text_dauer
	_still = 0.0
	_vorne.queue_redraw()


## Jetzt sofort, denn es passiert gerade etwas. Nur Tipps zum Endgegner bleiben in der Reihe.
func _ruft(text: String, dauer: float = 0.0) -> void:
	if not _vor_dem_boss():
		_reihe.clear()
	_sagt(text, dauer)


func _wie_breit(font: Font, s: String) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x


func _draw() -> void:
	PlayerVisual.schatten(self, Vector2(0, 1), 27.0 * groesse, 0.55)


## Sprechblase mit Zipfel; sie bleibt immer im Bild
func _male_vorne() -> void:
	if _text_t <= 0.0:
		return
	if _kasten == null:
		_kasten = StyleBoxFlat.new()
		_kasten.bg_color = Color.WHITE
		_kasten.border_color = Color("2b2160")
		_kasten.set_border_width_all(3)
		_kasten.set_corner_radius_all(18)
		_kasten.corner_detail = 10
	var g := Vector2(_breite + 34.0, _zeilen.size() * 27.0 + 15.0)
	var r: Rect2 = Game.main.camera.view_rect()
	var x := clampf(global_position.x + blase_x, r.position.x + g.x * 0.5 + 12.0, r.end.x - g.x * 0.5 - 12.0) - global_position.x
	var y := maxf(global_position.y + blase_y, r.position.y + g.y + 30.0) - global_position.y
	var auf := minf(1.0, minf(_text_t * 6.0, 0.25 + (_text_dauer - _text_t) * 6.0))
	_vorne.draw_set_transform(Vector2(x, y), sin(_t * 4.0) * 0.015, Vector2.ONE * auf)
	_vorne.draw_style_box(_kasten, Rect2(-g.x * 0.5, -g.y - 12.0, g.x, g.y))
	var zipfel := clampf(-x + _fuss.x, -g.x * 0.5 + 30.0, g.x * 0.5 - 30.0)
	_vorne.draw_colored_polygon(PackedVector2Array([Vector2(zipfel - 12.0, -14.0), Vector2(zipfel + 12.0, -14.0), Vector2(zipfel, 3.0)]), Color("2b2160"))
	_vorne.draw_colored_polygon(PackedVector2Array([Vector2(zipfel - 8.5, -16.0), Vector2(zipfel + 8.5, -16.0), Vector2(zipfel, -2.0)]), Color.WHITE)
	for i in _zeilen.size():
		Fx.text(_vorne, Game.font, Vector2(-g.x * 0.5, -g.y + 13.0 + i * 27.0), _zeilen[i], 22, Color("2b2160"), HORIZONTAL_ALIGNMENT_CENTER, g.x, 0)
	_vorne.draw_set_transform_matrix(Transform2D.IDENTITY)


# ---------------------------------------------------------------- Helfer für die besonderen Bewohner

## Bild vom gemeinsamen Bogen mit den Sachen (Ursprung unten am Boden)
static func ding(name_: String, i: int = 0, gross: float = 1.0) -> Sprite2D:
	var d := FigurAnim.DINGE
	var s := Sprite2D.new()
	s.texture = FigurAnim.bogen("bewohner_dinge")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.hframes = d.spalten
	s.vframes = ceili(FigurAnim.bilderzahl(d.anim) / float(d.spalten))
	s.frame = d.anim[name_].start + i
	var zelle := s.texture.get_height() / float(s.vframes)
	s.scale = Vector2.ONE * d.hoehe * Figur.EINHEIT * gross / zelle
	s.offset = Vector2(0, -d.mitte / d.hoehe * zelle)
	return s


## Eigenes Geräusch aus sounds/bewohner/. Fehlt die Datei, bleibt es still.
func _klang(name_: String, hoch: float = 1.0, db: float = 0.0) -> void:
	if not _klaenge.has(name_):
		var pfad := "res://sounds/bewohner/%s.wav" % name_
		_klaenge[name_] = load(pfad) if ResourceLoader.exists(pfad) else null
	if _klaenge[name_] == null:
		return
	if _stimme == null:
		_stimme = AudioStreamPlayer.new()
		_stimme.max_polyphony = 3
		add_child(_stimme)
	if _stimme.stream != _klaenge[name_]:
		_stimme.stream = _klaenge[name_]
	_stimme.pitch_scale = hoch
	_stimme.volume_db = db
	_stimme.play()


## Ein Gegenstand hüpft heraus und bleibt am Boden liegen
func _gib(was: String, wo: Vector2) -> void:
	var it := ItemScript.new()
	it.kind = was
	get_parent().add_child(it)
	it.rise_from(wo, 0.0)


## Für jeden, der gerade mitspielt, einen, nebeneinander auf festem Boden
func _gib_allen(was: String) -> void:
	var platz: Array[float] = []
	for x: float in [44.0, -44.0, 88.0, -88.0, 132.0, -132.0]:
		if _fester_boden(global_position.x + x):
			platz.append(x)
	if platz.is_empty():
		platz.append(0.0)
	for i in maxi(1, Game.main.alive_players().size()):
		_gib(was, global_position + Vector2(platz[i % platz.size()], -24.0))


## Ist an dieser Stelle Boden auf gleicher Höhe und darüber zwei Blöcke Luft?
func _fester_boden(x: float) -> bool:
	var tx := floori(x / T)
	var ty := floori((global_position.y + 4.0) / T)
	var m: Node = Game.main
	return x > 0.0 and m.is_solid(tx, ty) and tx < m.cols and m.cell(tx, ty - 1) in FREI and m.cell(tx, ty - 2) in FREI


func _spieler_nah(weit: float) -> bool:
	for p in Game.main.players:
		if p.is_normal() and p.global_position.distance_to(global_position) < weit:
			return true
	return false
