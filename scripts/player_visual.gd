extends Node2D
## Zeigt eine Spielfigur (in allen Formen: normal, groß, mini, mit Blasenstab, Feder, Chili).
## Die Bilder kommen aus dem Studio (scripts/figur.gd). Hier wird entschieden, welche Bewegung gerade läuft.
## Eigene Figur: Lege ein Bild als res://art/spieler_1.png (bis spieler_4.png) ab –
## am besten eine Kinderzeichnung mit durchsichtigem Hintergrund, Figur schaut nach rechts.

const Fx := preload("res://scripts/fx.gd")
const Figur := preload("res://scripts/figur.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")
const SchummelEffekte := preload("res://scripts/schummel_effekte.gd")
const FLUEGEL := preload("res://art/figuren/zubehoer_fluegel.png")
const STAB := preload("res://art/figuren/zubehoer_stab.png")
const KRONE := preload("res://art/figuren/zubehoer_krone.png")
const STERN := preload("res://art/figuren/zubehoer_stern.png")
const WOLKE := preload("res://art/figuren/zubehoer_wolke.png")
const SCHUH := preload("res://art/figuren/zubehoer_schuh.png")
const BABYDRACHE := preload("res://art/figuren/zubehoer_babydrache.png")
const HUETE := {"hut": [34.0, 2.0], "muetze": [30.0, 3.0], "partyhut": [22.0, 3.0]}   # Zubehör -> Größe, wie tief er sitzt
const FLUG_HOEHE := [15.0, 6.0, 25.0, 4.0]   # so weit sitzt oder steht jede Figur über ihrem Fluggerät
const Flamme := preload("res://shaders/figuren/flamme.gdshader")
const Blase := preload("res://shaders/figuren/blase.gdshader")
const HEIGHT := 58.0
const SCALES := {"normal": 1.0, "gross": 1.36, "blase": 1.36, "mini": 0.55, "feder": 1.36, "feuer": 1.36}
const CAP_COLORS := {"blase": Color("f4fbff"), "feuer": Color("ff8a1a"), "feder": Color("ffffff")}
const TOPS := [-65.0, -64.0, -61.0, -61.0]   # Kopfoberkante je Figur (für den Kleinkind-Stern)
const GEH_WEITE := 92.0     # so viele Pixel legt ein ganzer Geh-Zyklus zurück
const RENN_WEITE := 138.0
const DREH_TEMPO := 10.0    # Umdrehen dauert 2 / DREH_TEMPO Sekunden

var player: CharacterBody2D
var sx := 1.0
var sy := 1.0
var texture: Texture2D = null
var hut := ""             # Zubehör auf dem Kopf (HUETE): Fundstück aus dem Geheimraum, Feiertage

var _figur: Figur
var _drehpunkt: Node2D
var _hinten: Node2D        # Schatten, Flügel, Feueraura
var _vorne: Node2D         # Stab, Kleinkind-Stern
var _aura: ColorRect       # Feuer-Chili
var _blase: ColorRect      # Seifenblase um die Figur
var _t := 0.0
var _scale := 1.0
var _from_scale := 1.0
var _anim_t := 0.0
var _blick := 1.0          # Umdrehen: 1 = rechts, -1 = links, dazwischen laufen die Drehbilder (scripts/drehung.gd)
var _dreh_ziel := 1
var _dreh_art := "drehen"  # welche Drehbilder: im Gehen, Rennen ...
var _dreh_bild := -1       # gerade gezeigtes Drehbild, -1 = keins
var _blinzeln := 2.0
var _wurf := 0.0
var _spass := ""           # einmalige Bewegung: winken, gag, aua, platt, klatsch
var _warten := 0.0         # so lange steht die Figur schon still
var _naechster := 3.5      # dann kommt der nächste Spaß
var _begruesst := false
var _spass_bild := -1
var _landung := 0.0
var _war_luft := false
var _luft_t := 0.0
var _flug := 0.0           # 0 = am Boden, 1 = in der Luft mit eigenem Fluggerät
var _neigung := 0.0

static var _schatten_tex: GradientTexture2D
static var _hut_bilder := {}


func _ready() -> void:
	var path: String = "res://art/spieler_%d.png" % (player.slot + 1)
	if ResourceLoader.exists(path):
		texture = load(path)
	_scale = SCALES[player.form]
	_blick = float(player.facing)
	_dreh_ziel = player.facing
	_hinten = Node2D.new()
	_hinten.draw.connect(_male_hinten)
	add_child(_hinten)
	_aura = _flaeche(Flamme, Rect2(-42, -90, 84, 100))
	_drehpunkt = Node2D.new()
	add_child(_drehpunkt)
	if texture == null:
		_figur = Figur.new(player.slot)
		_drehpunkt.add_child(_figur)
	else:
		_drehpunkt.draw.connect(_male_zeichnung)
	_vorne = Node2D.new()
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	_blase = _flaeche(Blase, Rect2(-40, -66, 80, 80))
	(_blase.material as ShaderMaterial).set_shader_parameter("zeit_versatz", player.slot * 3.7)


func squash(x: float, y: float) -> void:
	sx = x
	sy = y


## Kurze Wurfbewegung (Seifenblase, Feuerball)
func werfen() -> void:
	_wurf = 0.18


## Winken (Taste oder Begrüßung)
func winken() -> void:
	_starte("winken")


## Abklatschen mit einem anderen Mitspieler
func klatschen() -> void:
	_starte("klatsch")


## Getroffen: Zunge raus, Augen drehen sich
func aua() -> void:
	_starte("aua")


## Nach tiefem Fall: platt wie ein Pfannkuchen
func platt() -> void:
	_starte("platt")


## Pupsen: bücken, drücken, erleichtert kichern
func pupsen() -> void:
	if _figur == null:
		player.pups_los()
		return
	_starte("pups")


func _starte(name_: String) -> void:
	if _figur == null:
		return
	_spass = name_
	_spass_bild = -1
	_warten = 0.0
	_figur.anim = ""
	_figur.spiele(name_)


## Wachsen/Schrumpfen: kurz zwischen alter und neuer Größe hin und her flackern
func form_changed(old_form: String, animate: bool) -> void:
	_from_scale = SCALES.get(old_form, 1.0)
	_anim_t = 0.6 if animate else 0.0


func _process(delta: float) -> void:
	_t += delta
	var k := 1.0 - exp(-12.0 * delta)
	sx = lerpf(sx, 1.0, k)
	sy = lerpf(sy, 1.0, k)
	if player.facing != _dreh_ziel:
		_dreh_ziel = player.facing
		_dreh_art = "drehen_lauf" if absf(player.velocity.x) > 250.0 else "drehen"
	_blick = move_toward(_blick, float(player.facing), delta * DREH_TEMPO)
	_dreh_bild = -1
	_wurf = maxf(0.0, _wurf - delta)
	_landung = maxf(0.0, _landung - delta)
	var target: float = SCALES[player.form]
	if _anim_t > 0.0:
		_anim_t -= delta
		_scale = target if int(_anim_t / 0.07) % 2 == 0 else _from_scale
	else:
		_scale = target
	var bubble: bool = not player.is_alive()
	var fliegt: bool = Game.main != null and Game.main.fliegen and not bubble and not player.is_on_floor()
	_flug = move_toward(_flug, 1.0 if fliegt else 0.0, delta * 5.0)
	var neig: float = clampf(player.velocity.y / 1100.0, -0.22, 0.22) + absf(player.velocity.x) / 3800.0 if fliegt else 0.0
	_neigung = lerpf(_neigung, neig, 1.0 - exp(-7.0 * delta))
	if _figur:
		_bewegung(delta, bubble)
		_umdrehen(bubble)
		_figur.tuchfarbe(CAP_COLORS.get(player.form, player.color))
		var schimmer := 0.0
		if player.star_time > 0.0 and not bubble:
			# Glitzermuschel: Regenbogen-Schimmer (blinkt kurz vor dem Ende)
			if not (player.star_time < 2.0 and int(player.star_time * 8.0) % 2 == 0):
				schimmer = 1.0
		_figur.mat.set_shader_parameter("schimmer", schimmer)
	modulate.a = 0.35 if player.invuln > 0.0 and not bubble and int(player.invuln * 14.0) % 2 == 0 else 1.0
	var b := float(player.facing)
	if texture:
		# eine Zeichnung hat keine Drehbilder, sie klappt weich um
		b = signf(_blick) * maxf(absf(_blick), 0.2) if _blick != 0.0 else 0.2
	elif _dreh_bild >= 0:
		b = Drehung.seite(_blick, float(player.facing))
	if bubble:
		var dreh := sin(_t * 2.0) * 0.25
		_drehpunkt.transform = Transform2D(dreh, Vector2(0.72 * b, 0.72), 0.0, Vector2(0, -26) + Vector2(0, 22).rotated(dreh))
	else:
		var hoch: float = (FLUG_HOEHE[player.slot] + sin(_t * 3.4 + player.slot) * 2.0) * _flug * _scale
		var dreh := _neigung * _blick
		_drehpunkt.transform = Transform2D(dreh, Vector2(sx * b * _scale, sy * _scale), 0.0, Vector2(0, -hoch).rotated(dreh))
	_blase.visible = bubble
	_aura.visible = player.form == "feuer" and not bubble
	_aura.scale = Vector2(_scale, _scale)
	_aura.position = Vector2(-42, -90) * _scale
	_hinten.queue_redraw()
	_vorne.queue_redraw()


## Richtungswechsel: über die Drehbilder um die eigene Achse, statt das Bild umzuklappen
func _umdrehen(bubble: bool) -> void:
	if bubble or _spass != "" or _wurf > 0.0 or player.state != player.State.NORMAL:
		_blick = float(player.facing)
		return
	_dreh_bild = Drehung.bild(_blick, float(player.facing))
	if _dreh_bild < 0:
		return
	var art := _dreh_art
	if not player.is_on_floor():
		art = "drehen_flug" if _flug > 0.3 else ("drehen_wasser" if Game.main != null and Game.main.underwater else "drehen_luft")
	_figur.spiele(art)
	_figur.zeige(_dreh_bild)


## Welche Bewegung passt gerade?
func _bewegung(delta: float, bubble: bool) -> void:
	var v: Vector2 = player.velocity
	var tempo := absf(v.x)
	var boden: bool = player.is_on_floor()
	var wasser: bool = Game.main != null and Game.main.underwater
	if _spass != "" and _spass_laeuft(delta, boden, tempo, bubble):
		return
	if bubble:
		_figur.spiele("schweben")
		_figur.weiter(delta * FigurAnim.HELD["schweben"].fps)
		_war_luft = false
		return
	if boden:
		if _war_luft and _luft_t > 0.15:
			_landung = 0.13
		_luft_t = 0.0
	else:
		_luft_t += delta
	_war_luft = not boden
	if not boden or tempo > 20.0:
		_warten = 0.0
	if player.state == player.State.CELEBRATE:
		_figur.spiele("tanzen")
		_figur.weiter(delta * FigurAnim.HELD["tanzen"].fps)
	elif _wurf > 0.0:
		_figur.spiele("wurf")
		_figur.zeige(int((1.0 - _wurf / 0.18) * 3.0))
	elif _flug > 0.3 and not boden:
		_flug_bild(delta)
	elif not boden and wasser:
		_figur.spiele("schwimmen")
		_figur.weiter(delta * FigurAnim.HELD["schwimmen"].fps * (1.5 if v.y < -60.0 else 0.8))
	elif not boden and _luft_t > 0.04:
		_figur.spiele("sprung")
		var i := 0
		if v.y > 260.0:
			i = 3 + int(_t * 9.0) % 2
		elif v.y > -220.0:
			i = 2
		elif _luft_t > 0.10:
			i = 1
		_figur.zeige(i)
	elif tempo > 20.0:
		var rennt := tempo > 300.0
		_figur.spiele("rennen" if rennt else "gehen")
		var weite := (RENN_WEITE if rennt else GEH_WEITE) * maxf(_scale, 0.6)
		_figur.weiter(delta * tempo / weite * FigurAnim.HELD[_figur.anim].n)
	elif _landung > 0.0:
		_figur.spiele("landen")
		_figur.zeige(0 if _landung > 0.06 else 1)
	else:
		_warten += delta
		if not _begruesst and _warten > 0.25:
			_begruesst = true
			winken()
			return
		if _warten > _naechster:
			_naechster = randf_range(5.0, 9.0)
			_starte(["gag", "gag", "winken", "pups"].pick_random())
			return
		if _figur.anim != "blinzeln":
			_figur.spiele("stehen")
		var durch: bool = _figur.weiter(delta * FigurAnim.HELD[_figur.anim].fps)
		_blinzeln -= delta
		if durch and _figur.anim == "blinzeln":
			_figur.spiele("stehen")
		elif durch and _blinzeln <= 0.0:
			_blinzeln = randf_range(1.5, 4.0)
			_figur.spiele("blinzeln")


## Jeder fliegt auf seine Art: Leo surft, Panti trippelt, Pandi sitzt und mampft, Wuffi macht den Superhund
func _flug_bild(delta: float) -> void:
	match player.slot:
		2:
			_figur.spiele("gag")
			_figur.zeige(5 + int(_t * 8.0) % 16)
		3:
			_figur.spiele("schwimmen")
			_figur.weiter(delta * FigurAnim.HELD["schwimmen"].fps * (1.4 if player.velocity.y < -40.0 else 0.6))
		_:
			_figur.spiele("stehen")
			_figur.weiter(delta * FigurAnim.HELD["stehen"].fps)


## Einmalige Bewegung weiterspielen. Gibt false zurück, sobald sie vorbei ist oder unterbrochen wird.
func _spass_laeuft(delta: float, boden: bool, tempo: float, bubble: bool) -> bool:
	var bricht_ab := false
	match _spass:
		"winken", "gag", "klatsch", "pups":
			bricht_ab = bubble or not boden or tempo > 20.0 or _wurf > 0.0
		"platt":
			bricht_ab = bubble or not boden
	if bricht_ab:
		_spass = ""
		return false
	var durch: bool = _figur.weiter(delta * FigurAnim.HELD[_spass].fps)
	var i := int(_figur.zeit)
	if i != _spass_bild and not durch:
		_spass_bild = i
		if _spass == "gag":
			_gag_ton(i)
		elif _spass == "pups" and i == 4:
			player.pups_los()
	if durch:
		_spass = ""
		_figur.spiele("stehen")
		return false
	return true


## Leise Geräusche zu den Gags (genau zum Bild)
func _gag_ton(i: int) -> void:
	var kopf: Vector2 = player.global_position + Vector2(player.facing * 16.0, -40.0) * _scale
	match player.slot:
		0:
			if i == 7:
				Sfx.play("shake", 1.7, -8.0)
				Fx.burst(player.get_parent(), kopf, Color(1, 1, 1, 0.7), 6, 160.0, 5.0, 0.0, 0.35)
			elif i == 14:
				Sfx.play("boing", 1.4, -8.0)
		2:
			if i >= 4 and i <= 21 and i % 3 == 0:
				Sfx.play("bump", 2.1, -16.0)
				Fx.burst(player.get_parent(), kopf + Vector2(0, 10), Color(0.6, 0.85, 0.35), 3, 70.0, 3.0, 500.0, 0.35)
		3:
			if i < 16 and i % 4 == 0:
				Sfx.play("flap", 1.5, -14.0)
			elif i == 16:
				Sfx.play("boing", 0.8, -10.0)


# ---------------------------------------------------------------- Drumherum

func _male_zeichnung() -> void:
	var w := HEIGHT * texture.get_width() / float(texture.get_height())
	_drehpunkt.draw_texture_rect(texture, Rect2(-w * 0.5, -HEIGHT, w, HEIGHT), false)


## Weicher Schatten auf dem Boden, auch wenn die Figur springt
static func schatten(ci: CanvasItem, mitte: Vector2, breite: float, staerke: float) -> void:
	if _schatten_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.10, 0.05, 0.22, 1.0))
		g.set_color(1, Color(0.10, 0.05, 0.22, 0.0))
		g.add_point(0.45, Color(0.10, 0.05, 0.22, 0.62))
		_schatten_tex = GradientTexture2D.new()
		_schatten_tex.gradient = g
		_schatten_tex.fill = GradientTexture2D.FILL_RADIAL
		_schatten_tex.fill_from = Vector2(0.5, 0.5)
		_schatten_tex.fill_to = Vector2(1.0, 0.5)
		_schatten_tex.width = 128
		_schatten_tex.height = 128
	ci.draw_texture_rect(_schatten_tex, Rect2(mitte - Vector2(breite, breite * 0.20), Vector2(breite * 2.0, breite * 0.40)), false,
			Color(1, 1, 1, staerke))


func _male_hinten() -> void:
	if not player.is_alive():
		return
	var s := _scale
	if player.is_on_floor():
		schatten(_hinten, Vector2(0, 1), 27.0 * s, 0.62)
	elif Game.main and not Game.main.underwater:
		var gy: float = Game.main.ground_y_below(player.global_position.x, player.global_position.y - 4.0)
		var h: float = gy - player.global_position.y
		if gy < Game.main.level_size.y and h < 320.0:
			var nah := 1.0 - h / 320.0
			schatten(_hinten, Vector2(0, h + 1.0), 27.0 * s * (0.55 + 0.45 * nah), 0.5 * nah)
	if player.form == "feder" or (player.slot == 3 and _flug > 0.05):
		_draw_wings(_spiegel(s) * Transform2D(0.0, Vector2(0, -4.0 * _flug)), not player.is_on_floor())
	if player.slot == 2 and _flug > 0.05:
		# Babydrache unter Pandi, die Flügel schlagen beim Steigen schneller
		var bild := int(_t * (22.0 if player.velocity.y < -40.0 else 11.0)) % 8
		if _dreh_bild >= 0:
			# dreht sich mit
			var von := Drehung.seite(_blick, float(player.facing))
			_flug_teil(_hinten, BABYDRACHE, Vector2i(4, 4), 8 + _dreh_bild, Vector2(9.0 * _blick * von, -20), 32.0 * 2.35, s, von)
		else:
			_flug_teil(_hinten, BABYDRACHE, Vector2i(4, 4), bild, Vector2(9, -20), 32.0 * 2.35, s)
	_hinten.draw_set_transform_matrix(Transform2D.IDENTITY)


## Fluggerät zeichnen: ploppt beim Abheben auf und neigt sich mit
func _flug_teil(ci: Node2D, tex: Texture2D, felder: Vector2i, bild: int, mitte: Vector2, hoehe: float, s: float, seite: float = 0.0) -> void:
	var auf := _flug * (1.0 + 0.35 * sin(_flug * PI))
	ci.draw_set_transform_matrix(_spiegel(s, seite) * Transform2D(0.0, Vector2(auf, auf), 0.0, mitte))
	var z := Vector2(tex.get_size()) / Vector2(felder)
	var g := Vector2(z.x / z.y * hoehe, hoehe)
	ci.draw_texture_rect_region(tex, Rect2(-g * 0.5, g), Rect2(Vector2(bild % felder.x, bild / felder.x) * z, z))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Blickrichtung und Größe wie die Figur
func _spiegel(s: float, seite: float = 0.0) -> Transform2D:
	if seite == 0.0:
		seite = signf(_blick + 0.001)
	return Transform2D(_neigung * seite, Vector2(sx * seite * s, sy * s), 0.0, Vector2.ZERO)


func _male_vorne() -> void:
	if not player.is_alive():
		return
	var s := _scale
	if _flug > 0.05 and player.slot == 0:
		_flug_teil(_vorne, WOLKE, Vector2i.ONE, 0, Vector2(0, -7), 40.0 * 1.55, s)
	elif _flug > 0.05 and player.slot == 1:
		var bild := int(_t * (24.0 if player.velocity.y < -40.0 else 12.0)) % 8
		for k in 2:
			_flug_teil(_vorne, SCHUH, Vector2i(4, 2), (bild + k * 3) % 8, Vector2(-6 + k * 15, -9 + sin(_t * 9.0 + k * PI) * 1.5), 23.0 * 1.7, s)
	if player.form == "blase":
		_draw_wand(_spiegel(s))
	if hut != "":
		_male_hut(s)
	elif Game.alle_geheimnisse():
		# Belohnung für alle sieben Geheimräume
		var kopf := _kopfhoehe()
		_vorne.draw_set_transform_matrix(_spiegel(s) * Transform2D(-0.10, Vector2(4, kopf + 1.0 + sin(_t * 2.6) * 1.2 - (FLUG_HOEHE[player.slot] * _flug))))
		_vorne.draw_texture_rect(KRONE, Rect2(-15, -11.25, 30, 22.5), false)
		_vorne.draw_set_transform_matrix(Transform2D.IDENTITY)
	if player.kid:
		# Kleinkind-Modus: kleiner goldener Stern schwebt über dem Kopf
		var top := _kopfhoehe()
		_teil(_vorne, STERN, Vector2(0, top * s - (38.0 if Game.alle_geheimnisse() else 18.0) + sin(_t * 3.0) * 3.0), 34.0, sin(_t * 2.0) * 0.22)
	_vorne.draw_set_transform_matrix(Transform2D.IDENTITY)


## Oberkante des Kopfes, der Schummelcode "Dickkopf" schiebt sie nach oben
func _kopfhoehe() -> float:
	return -SchummelEffekte.kopfhoehe(-TOPS[player.slot] / 30.0) * 30.0 if texture == null else -HEIGHT


## Hut aus dem Studio, sitzt schräg auf dem Kopf und wippt beim Atmen mit
func _male_hut(s: float) -> void:
	var d: Dictionary = FigurAnim.ZUBEHOER[hut]
	var kopf := _kopfhoehe()
	var g: Vector2 = Vector2(d.zelle) / float(d.zelle.y) * d.hoehe * float(HUETE[hut][0]) * (1.6 if kopf < TOPS[player.slot] - 1.0 else 1.0)
	_vorne.draw_set_transform_matrix(_spiegel(s) * Transform2D(-0.08, Vector2(3, kopf + HUETE[hut][1] + 6.0 + sin(_t * 2.6) * 1.0 - FLUG_HOEHE[player.slot] * _flug)))
	if not _hut_bilder.has(hut):
		_hut_bilder[hut] = FigurAnim.bogen("zubehoer_" + hut)
	_vorne.draw_texture_rect(_hut_bilder[hut], Rect2(-g.x * 0.5, -g.y * (0.5 + d.mitte / d.hoehe), g.x, g.y), false)
	_vorne.draw_set_transform_matrix(Transform2D.IDENTITY)


## Fläche mit eigenem Shader (Flammen, Seifenblase)
func _flaeche(sh: Shader, r: Rect2) -> ColorRect:
	var f := ColorRect.new()
	f.position = r.position
	f.size = r.size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.visible = false
	var m := ShaderMaterial.new()
	m.shader = sh
	f.material = m
	add_child(f)
	return f


## Zubehör-Bild mittig auf p zeichnen
func _teil(ci: Node2D, tex: Texture2D, p: Vector2, groesse: float, dreh: float, farbe: Color = Color.WHITE) -> void:
	ci.draw_set_transform(p, dreh, Vector2.ONE)
	ci.draw_texture_rect(tex, Rect2(-groesse * 0.5, -groesse * 0.5, groesse, groesse), false, farbe)


## Flug-Feder: zwei Plüschflügel am Rücken, der hintere etwas dunkler
func _draw_wings(basis: Transform2D, in_air: bool) -> void:
	var schlag := sin(_t * 18.0) * 0.62 if in_air else sin(_t * 2.2) * 0.10
	for k in 2:
		var dreh := -0.30 - schlag + (0.34 if k == 0 else 0.0)
		var platz := Transform2D(dreh, Vector2(-9.0 + (7.0 if k == 0 else 0.0), -27.0))
		if k == 0 and absf(_blick) < 0.7:
			# mitten im Umdrehen sieht man die Figur von vorne: ein Flügel auf jeder Seite
			platz = Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO) * platz
		_hinten.draw_set_transform_matrix(basis * platz)
		_hinten.draw_texture_rect(FLUEGEL, Rect2(-46, -46, 92, 92), false, Color(0.72, 0.78, 0.95) if k == 0 else Color.WHITE)


## Blasenstab in der Pfote, im Ring schillert die Seifenhaut. In der Schneewelt steckt ein Schneeball darin
func _draw_wand(basis: Transform2D) -> void:
	_vorne.draw_set_transform_matrix(basis * Transform2D(0.42 + sin(_t * 2.6) * 0.06, Vector2(15, -14)))
	var g := 54.0
	var e := g / 1.9
	var farbton := fmod(_t * 0.35, 1.0)
	if Game.main and Game.main.theme_name == "schnee":
		_vorne.draw_circle(Vector2(0, -1.10 * e), 0.36 * e, Color(0.66, 0.78, 0.93), true, -1.0, true)
		_vorne.draw_circle(Vector2(-0.03 * e, -1.14 * e), 0.31 * e, Color(0.95, 0.98, 1.0), true, -1.0, true)
	else:
		_vorne.draw_circle(Vector2(0, -1.10 * e), 0.29 * e, Color.from_hsv(farbton, 0.30, 1.0, 0.55), true, -1.0, true)
	_vorne.draw_texture_rect(STAB, Rect2(-g * 0.5, -g * 0.5 - 0.62 * e, g, g), false)
