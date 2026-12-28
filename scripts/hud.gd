extends Control
## Anzeige oben: Münzen, Mitspieler, Hinweise, Banner.

const Fx := preload("res://scripts/fx.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const HERZ := preload("res://art/figuren/zubehoer_herz.png")
const MUENZE := preload("res://art/figuren/zubehoer_muenze.png")
const STERN := preload("res://art/figuren/zubehoer_stern.png")
const STAB := preload("res://art/figuren/zubehoer_stab.png")
const FLUEGEL := preload("res://art/figuren/zubehoer_fluegel.png")
const PORTRAITS := preload("res://art/figuren/portraits.png")
const Klangspiel := preload("res://scripts/klangspiel.gd")

var _title := ""
var _title_time := 0.0
var _toast := ""
var _toast_color := Color.WHITE
var _toast_time := 0.0
var _banner := ""
var _banner_time := 0.0
var _banner_total := 1.0
var _flash := 0.0
var _t := 0.0
var _koepfe: Array[Texture2D] = []
var _banner_hoehe := 0.45   # Anteil der Bildhöhe
var _punkte_an := 0.0
var _muenzen_an := 0
var _muenz_huepfer := 0.0
var _abr: Dictionary = {}  # Abrechnung am Ende des Levels
var _abr_t := 0.0
var _abr_ton := 0
var _herzen_an := 0
var _herz_weg := 0.0
var _boss_rest := 0.0      # läuft dem Lebensbalken des Endgegners hinterher


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for n in FigurAnim.HELD_NAMEN:
		_koepfe.append(FigurAnim.bogen(n))


func show_title(text: String) -> void:
	_title = text
	_title_time = 3.0


## Am Ziel: Zeile für Zeile, dann zählt die Summe hoch
func zeige_abrechnung(zeilen: Array, mal: float, gesamt: int, unten: String) -> void:
	_abr = {"zeilen": zeilen, "mal": mal, "gesamt": gesamt, "unten": unten}
	_abr_t = -0.6
	_abr_ton = 0


func _male_abrechnung(font: Font, vp: Vector2) -> void:
	if _abr_t < 0.0:
		return
	var n: int = _abr.zeilen.size()
	var h := 118.0 + n * 36.0 + (34.0 if _abr.unten != "" else 0.0)
	var r := Rect2(vp.x * 0.5 - 230, vp.y * 0.53, 460, h)
	var auf := minf(1.0, _abr_t * 5.0)
	draw_set_transform(r.get_center() * (1.0 - auf), 0.0, Vector2(auf, auf))
	var sb := _balken(Color(0.17, 0.13, 0.38, 0.93), 24)
	sb.border_color = Color("ffd23b")
	sb.set_border_width_all(4)
	draw_style_box(sb, r)
	var schritt := int(_abr_t / 0.42)
	if schritt > _abr_ton and _abr_ton <= n:
		_abr_ton = schritt
		Sfx.play("coin", 0.9 + schritt * 0.12, -5.0)
	for i in n:
		if schritt > i:
			var y := r.position.y + 42.0 + i * 36.0
			Fx.text(self, font, Vector2(r.position.x + 30, y), _abr.zeilen[i][0], 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
			Fx.text(self, font, Vector2(r.end.x - 190, y), "+" + Game.zahl(_abr.zeilen[i][1]), 26, Color("fff2b0"), HORIZONTAL_ALIGNMENT_RIGHT, 160, 0)
	if schritt > n:
		var k := clampf((_abr_t - (n + 1) * 0.42) / 0.7, 0.0, 1.0)
		var y := r.position.y + 62.0 + n * 36.0
		draw_line(Vector2(r.position.x + 30, y - 32), Vector2(r.end.x - 30, y - 32), Color(1, 1, 1, 0.35), 2.0, true)
		if _abr.mal > 1.0:
			Fx.text(self, font, Vector2(r.position.x + 30, y + 14), "%s  × %s" % [Game.STUFEN[Game.schwierigkeit], str(_abr.mal).replace(".", ",")], 24, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		Fx.text(self, font, Vector2(r.end.x - 250, y + 18), Game.zahl(int(_abr.gesamt * k)), 44, Color("ffd23b"), HORIZONTAL_ALIGNMENT_RIGHT, 220, 8)
		if _abr.unten != "":
			Fx.text(self, font, Vector2(r.position.x, y + 52), _abr.unten, 23, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func toast(text: String, color: Color = Color.WHITE, dauer: float = 2.2) -> void:
	_toast = text
	_toast_color = color
	_toast_time = dauer


func show_banner(text: String, duration: float, hoehe: float = 0.45) -> void:
	_banner_hoehe = hoehe
	if hoehe < 0.3:
		_title_time = minf(_title_time, 0.2)   # Levelname macht Platz
	_banner = text
	_banner_time = duration
	_banner_total = duration


func flash() -> void:
	_flash = 1.0


func _process(delta: float) -> void:
	_t += delta
	_boss_rest = move_toward(_boss_rest, 0.0, delta * 0.35)
	_herz_weg = move_toward(_herz_weg, 0.0, delta * 1.6)
	_abr_t += delta
	_muenz_huepfer = move_toward(_muenz_huepfer, 0.0, delta * 4.5)
	_title_time = maxf(0.0, _title_time - delta)
	_toast_time = maxf(0.0, _toast_time - delta)
	_banner_time = maxf(0.0, _banner_time - delta)
	_flash = maxf(0.0, _flash - delta * 2.5)
	queue_redraw()


func _draw() -> void:
	var font: Font = Game.font
	var vp := get_viewport_rect().size
	var m: Node = Game.main

	# Leben und Münzen
	_bild(HERZ, Vector2(42, 43), 58.0 * (1.0 + 0.05 * sin(_t * 4.0)))
	Fx.text(self, font, Vector2(68, 56), "× %d" % Game.lives, 34, Color.WHITE)
	if Game.coins != _muenzen_an:
		_muenzen_an = Game.coins
		_muenz_huepfer = 1.0
	_coin_icon(Vector2(170, 44))
	Fx.text(self, font, Vector2(194, 56), "× %d" % Game.coins, 34, Color.WHITE)

	# Punkte in diesem Level, zählen weich hoch
	_punkte_an = move_toward(_punkte_an, float(m.punkte), maxf(4.0, absf(m.punkte - _punkte_an) * 0.12))
	_bild(STERN, Vector2(42, 92), 38.0 * (1.0 + 0.25 * clampf((m.punkte - _punkte_an) / 60.0, 0.0, 1.0)), Color.WHITE, sin(_t * 2.0) * 0.12)
	Fx.text(self, font, Vector2(68, 101), Game.zahl(int(_punkte_an)), 26, Color("fff2b0"))
	# Sternmünzen dieses Levels
	for i in m.sternmuenzen:
		var da: bool = Game.hat_sternmuenze(Game.level_index, i)
		_bild(MUENZE, Vector2(44 + i * 34, 134), 38.0, Color.WHITE if da else Color(0.10, 0.07, 0.22, 0.45))
		if da:
			_bild(STERN, Vector2(44 + i * 34, 134), 21.0)
	# daneben das Klangstein-Lied, falls es hier eins zu finden gibt
	if Game.levels[Game.level_index].lied:
		var hat: bool = Game.klaenge.has(Game.level_id(Game.level_index))
		Klangspiel.note(self, Vector2(44 + m.sternmuenzen * 34, 142), 8.5, Color("ffd23b") if hat else Color(0.10, 0.07, 0.22, 0.45), hat)
	Game.spielzeit.male(self, Vector2(42, 176))
	if not _abr.is_empty():
		_male_abrechnung(font, vp)

	# Endgegner-Lebensbalken
	if m.boss_active and is_instance_valid(m.boss):
		# Balken mit Porträt, der helle Rest zeigt kurz, wie viel der letzte Treffer gekostet hat
		var bw := 440.0
		var br := Rect2(vp.x * 0.5 - bw * 0.5 + 20.0, vp.y - 60, bw, 26)
		var frac: float = clampf(float(m.boss.hp) / float(m.boss.max_hp), 0.0, 1.0)
		_boss_rest = maxf(frac, _boss_rest)
		draw_style_box(_balken(Color(0.13, 0.08, 0.25, 0.85), 18), br.grow(5))
		if _boss_rest > 0.03:
			draw_style_box(_balken(Color(1.0, 0.86, 0.55), 13), Rect2(br.position, Vector2(bw * _boss_rest, br.size.y)))
		if frac > 0.0:
			draw_style_box(_balken(Color("e8304a"), 13), Rect2(br.position, Vector2(bw * frac, br.size.y)))
			draw_style_box(_balken(Color(1.0, 0.62, 0.66, 0.75), 5), Rect2(br.position + Vector2(9, 4), Vector2(maxf(4.0, bw * frac - 18.0), 6)))
		for k in range(1, m.boss.max_hp):
			var x: float = br.position.x + bw * k / float(m.boss.max_hp)
			draw_line(Vector2(x, br.position.y + 3), Vector2(x, br.end.y - 3), Color(0.13, 0.08, 0.25, 0.45), 2.0, true)
		var wackel := sin(_t * 40.0) * 3.0 if _boss_rest > frac + 0.01 else 0.0
		var pc := Vector2(br.position.x - 30 + wackel, br.get_center().y - 6)
		draw_circle(pc, 36.0, Color(0.13, 0.08, 0.25, 0.85), true, -1.0, true)
		draw_circle(pc, 32.0, Color("ffd9a0"), true, -1.0, true)
		draw_texture_rect_region(PORTRAITS, Rect2(pc - Vector2(32, 32), Vector2(64, 64)), Rect2((m.boss.variant - 1) * 256, 0, 256, 256))
		draw_arc(pc, 32.0, 0, TAU, 48, Color("ffc42e"), 4.0, true)
		# Kampfherzen: so viele Treffer gehen noch
		if m.kampf_herzen < _herzen_an:
			_herz_weg = 1.0
		_herzen_an = m.kampf_herzen
		for i in m.kampf_herzen_max:
			var hp := Vector2(br.end.x + 36.0 + i * 38.0, br.get_center().y)
			if i < m.kampf_herzen:
				# das letzte klopft
				_bild(HERZ, hp, 42.0 * (1.0 + (0.16 * absf(sin(_t * 7.0)) if m.kampf_herzen == 1 else 0.04 * sin(_t * 4.0 + i))))
			else:
				_bild(HERZ, hp, 38.0, Color(0.42, 0.36, 0.60, 0.75))
				if i == m.kampf_herzen and _herz_weg > 0.0:
					_bild(HERZ, hp + Vector2(0, -50.0 * (1.0 - _herz_weg)), 42.0 + 30.0 * (1.0 - _herz_weg), Color(1, 1, 1, _herz_weg))
		Fx.text(self, font, Vector2(40, br.position.y - 12), m.boss.display_name, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, vp.x)
	else:
		_boss_rest = 0.0
		_herzen_an = 0

	# Mitspieler-Plätze
	var slot_w := 118.0
	var x0 := vp.x - slot_w * Game.MAX_PLAYERS - 12.0
	for s in Game.MAX_PLAYERS:
		_draw_slot(font, s, Vector2(x0 + s * slot_w + slot_w * 0.5, 42))

	# Wunder-Zeit-Balken
	if m.wonder_time > 0.0:
		var w := 320.0
		var frac: float = m.wonder_time / m.wonder_total
		var r := Rect2(vp.x * 0.5 - w * 0.5, 82, w, 18)
		draw_style_box(_balken(Color(0.13, 0.08, 0.25, 0.8), 13), r.grow(4))
		if frac > 0.03:
			draw_style_box(_balken(Color.from_hsv(fmod(_t * 0.25, 1.0), 0.55, 1.0), 9), Rect2(r.position, Vector2(w * frac, r.size.y)))
		Fx.text(self, font, Vector2(0, 72), "Wunder-Zeit!", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, vp.x)

	# Noch niemand dabei
	if m.players.is_empty():
		var a := 0.75 + 0.25 * sin(_t * 4.0)
		var s := 1.0 + 0.04 * sin(_t * 4.0)
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * 0.42), 0.0, Vector2(s, s))
		Fx.text(self, font, Vector2(-vp.x * 0.5, 0), "Drücke  A  zum Mitspielen!", 58, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 12)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		Fx.text(self, font, Vector2(0, vp.y * 0.42 + 56), "Tastatur: Leertaste (Spieler 1)  oder  W (Spieler 2)", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, vp.x)

	# Level-Titel
	if _title_time > 0.0:
		var a := clampf(_title_time, 0.0, 1.0)
		Fx.text(self, font, Vector2(0, vp.y * 0.28), _title, 50, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 12)

	# Kurze Nachricht unten
	if _toast_time > 0.0:
		var a := clampf(_toast_time * 2.0, 0.0, 1.0)
		var size := font.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
		var ty: float = vp.y - (150.0 if m.boss_active else 92.0)
		var r := Rect2(vp.x * 0.5 - size.x * 0.5 - 24, ty, size.x + 48, 54)
		draw_style_box(_pill(Color(0.1, 0.08, 0.2, 0.75 * a), _toast_color * Color(1, 1, 1, a)), r)
		Fx.text(self, font, Vector2(0, ty + 38), _toast, 30, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 0)

	# Großes Banner
	if _banner_time > 0.0:
		var age := _banner_total - _banner_time
		var pop := minf(1.0, age * 4.0)
		var s := (0.5 + 0.5 * pop) * (1.0 + 0.05 * sin(_t * 6.0))
		var a := clampf(_banner_time * 2.0, 0.0, 1.0)
		draw_set_transform(Vector2(vp.x * 0.5, vp.y * (_banner_hoehe if _abr.is_empty() else 0.40)), sin(_t * 3.0) * 0.03, Vector2(s, s))
		Fx.text(self, font, Vector2(-vp.x * 0.5, 0), _banner, 96, Color(1, 0.92, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, vp.x, 16)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(1, 1, 1, _flash * 0.7))


func _draw_slot(font: Font, s: int, c: Vector2) -> void:
	var entry: Dictionary = {}
	for j in Game.joined:
		if j.slot == s:
			entry = j
	var col: Color = Game.PLAYER_COLORS[s]
	if entry.is_empty():
		var a := 0.45 + 0.35 * sin(_t * 3.0 + s)
		draw_arc(c, 24, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0, true)
		# abwechselnd Controller-Knopf und Taste zeigen (Tastatur nur am PC und solange sie frei ist)
		var taste := ""
		if not OS.has_feature("mobile"):
			taste = "Leertaste" if Game.find_joined("kb1", 0).is_empty() else ("W" if Game.find_joined("kb2", 0).is_empty() else "")
		if taste != "" and fmod(_t, 5.0) > 2.5:
			var b := 82.0 if taste.length() > 1 else 30.0
			var kappe := _balken(Color(0.95, 0.95, 1.0, a + 0.3), 7)
			kappe.border_color = Color(0.55, 0.52, 0.7, a + 0.3)
			kappe.border_width_bottom = 4
			draw_style_box(kappe, Rect2(c + Vector2(-b * 0.5, -15), Vector2(b, 30)))
			Fx.text(self, font, c + Vector2(-b * 0.5, 5), taste, 16, Color(0.17, 0.13, 0.38, a + 0.3), HORIZONTAL_ALIGNMENT_CENTER, b, 0)
		else:
			draw_circle(c, 13.0, Color(0.25, 0.75, 0.3, a + 0.2), true, -1.0, true)
			Fx.text(self, font, c + Vector2(-13, 8), "A", 22, Color(1, 1, 1, a + 0.3), HORIZONTAL_ALIGNMENT_CENTER, 26, 0)
		Fx.text(self, font, c + Vector2(-59, 50), "mitspielen", 16, Color(1, 1, 1, a + 0.2), HORIZONTAL_ALIGNMENT_CENTER, 118, 5)
		return
	draw_circle(c, 29.0, Color(0.12, 0.08, 0.25, 0.35), true, -1.0, true)
	draw_circle(c, 27.0, col.lerp(Color.WHITE, 0.55), true, -1.0, true)
	draw_circle(c + Vector2(0, -5), 21.0, col.lerp(Color.WHITE, 0.78), true, -1.0, true)
	draw_arc(c, 27, 0, TAU, 48, col, 4.0, true)
	_kopf(s, c + Vector2(0, -4), Game.main.player_for_entry(entry))
	var label: String = Game.PLAYER_NAMES[s]
	if entry.kid:
		Fx.star(self, c + Vector2(20, -20), 10, 4.5, Color(1, 0.85, 0.2), 0.0, Color.WHITE, 2.0)
	Fx.text(self, font, c + Vector2(-59, 50), label, 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 118, 5)
	_form_icon(c + Vector2(-22, 20), entry.get("form", "normal"))
	var p: Node = Game.main.player_for_entry(entry)
	if p and not p.is_alive():
		draw_circle(c, 30.0, Color(0.65, 0.92, 1.0, 0.35))
		draw_arc(c, 30, 0, TAU, 32, Color(1, 1, 1, 0.8), 2.0, true)


## Kopf der Figur, macht dieselbe Grimasse wie im Spiel
func _kopf(s: int, c: Vector2, p: Node) -> void:
	var bild: int = FigurAnim.HELD["stehen"].start
	if fmod(_t + s * 0.9, 3.6) < 0.14:
		bild = FigurAnim.HELD["blinzeln"].start + 4
	if p and not p.is_alive():
		bild = FigurAnim.HELD["aua"].start + 3
	elif p and p.star_time > 0.0:
		bild = FigurAnim.HELD["winken"].start + 3
	var z := FigurAnim.bildhoehe(_koepfe[s], FigurAnim.HELD_SPALTEN, FigurAnim.HELD_BILDER)
	var ecke := Vector2((bild % FigurAnim.HELD_SPALTEN) * z, (bild / FigurAnim.HELD_SPALTEN) * z)
	var aus := Rect2(ecke + Vector2(z * 0.18, z * 0.06), Vector2(z * 0.60, z * 0.60))
	# oben ragt der Kopf aus dem Kreis heraus, unten folgt der Ausschnitt dem Kreisrand
	var ziel := Rect2(c - Vector2(33, 34), Vector2(66, 66))
	var mitte := c + Vector2(0, 4)
	var pkt := PackedVector2Array([ziel.position, Vector2(ziel.end.x, ziel.position.y), Vector2(ziel.end.x, mitte.y)])
	for i in 17:
		var w := PI * i / 16.0
		pkt.append(mitte + Vector2(cos(w), sin(w)) * 25.5)
	pkt.append(Vector2(ziel.position.x, mitte.y))
	var uv := PackedVector2Array()
	for q in pkt:
		uv.append((aus.position + (q - ziel.position) / ziel.size * aus.size) / _koepfe[s].get_size())
	draw_colored_polygon(pkt, Color.WHITE, uv, _koepfe[s])


func _form_icon(c: Vector2, form: String) -> void:
	match form:
		"gross":
			Fx.ellipse(self, c, 8, 8, Color("e8413c"), Color.WHITE, 2.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-1, -7), c + Vector2(-7, -12), c + Vector2(2, -10)]), Color("3faa45"))
		"mini":
			Fx.ellipse(self, c, 6, 6, Color("5a6cff"), Color.WHITE, 2.0)
		"blase":
			_bild(STAB, c, 34.0, Color.WHITE, 0.5)
		"feder":
			_bild(FLUEGEL, c + Vector2(4, 0), 36.0)
		"feuer":
			draw_circle(c, 8.0, Color("ff6a1a"))
			draw_circle(c + Vector2(1, -1), 4.0, Color("ffd84a"))


func _coin_icon(c: Vector2) -> void:
	_bild(MUENZE, c, 52.0 * (1.0 + 0.28 * _muenz_huepfer), Color.WHITE, sin(_t * 2.0) * 0.16)


func _bild(tex: Texture2D, p: Vector2, groesse: float, farbe: Color = Color.WHITE, dreh: float = 0.0) -> void:
	draw_set_transform(p, dreh, Vector2.ONE)
	draw_texture_rect(tex, Rect2(-groesse * 0.5, -groesse * 0.5, groesse, groesse), false, farbe)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _balken(farbe: Color, ecke: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = farbe
	sb.set_corner_radius_all(ecke)
	sb.corner_detail = 10
	return sb


func _pill(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(27)
	return sb
