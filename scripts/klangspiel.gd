extends Node2D
## Klangsteine ("3" bis "9" und "0" im Level = C D E F G A H C): bunte Tasten im Boden. Wer darauf tritt oder landet, spielt den Ton.
## Nebeneinander sind sie ein Klavier. Steht im Level-Kopf "; melodien=entchen,...", bekommt das erste Klavier von links das erste Lied
## und so weiter ("-" = nur zum Klimpern): Ein Notenblatt schwebt darüber, die Steine spielen das Lied vor, und wer es nachspielt, hat es
## gefunden. Falsche Töne schaden nicht, nur bei Schwer geht es von vorn los. Bei Leicht leuchtet immer der nächste Stein.
## Die drei Lieder der Wolkenwelt öffnen das Klangland (Game.klangland_offen).

const Effekte := preload("res://scripts/effekte.gd")
const Fx := preload("res://scripts/fx.gd")
const STEIN := preload("res://art/figuren/zubehoer_taktstein.png")
const T := 48.0
const ZEICHEN := "34567890"
const HALBTON := [0, 2, 4, 5, 7, 9, 11, 12]
const FARBEN := [Color("ff5a5a"), Color("ff9a3c"), Color("ffd83a"), Color("5fd45a"), Color("35cfd0"), Color("4a8dff"), Color("9a6bff"), Color("ff6ec0")]

## suche = Tonstufen, die man nachspielen muss (0 = C ... 7 = hohes C), danach = so geht das Lied weiter, wenn es geschafft ist.
## Daneben stehen die Längen in Schlägen. Alles alte Volkslieder.
const LIEDER := {
	"entchen": {"name": "Alle meine Entchen", "suche": [0, 1, 2, 3, 4, 4], "lang": [1, 1, 1, 1, 2, 2],
			"danach": [5, 5, 5, 5, 4], "danach_lang": [1, 1, 1, 1, 3]},
	"kuckuck": {"name": "Kuckuck, ruft's aus dem Wald", "suche": [4, 2, 4, 2], "lang": [1, 2, 1, 2],
			"danach": [1, 0, 1, 0], "danach_lang": [1, 1, 1, 3]},
	"haenschen": {"name": "Hänschen klein", "suche": [4, 2, 2, 3, 1, 1], "lang": [1, 1, 2, 1, 1, 2],
			"danach": [0, 1, 2, 3, 4, 4, 4], "danach_lang": [1, 1, 1, 1, 1, 1, 2]},
	"jakob": {"name": "Bruder Jakob", "suche": [0, 1, 2, 0, 0, 1, 2, 0], "lang": [1, 1, 1, 1, 1, 1, 1, 1],
			"danach": [2, 3, 4, 2, 3, 4], "danach_lang": [1, 1, 2, 1, 1, 2]},
}
const SCHLAG := 0.36         # Sekunden je Schlag beim Vorspielen
const NAH := 9.0 * T         # so nah muss jemand sein, damit das Klavier vorspielt

signal geschafft

var toene: Array[int] = []   # Tonstufe je Stein, von links nach rechts. Der Ursprung liegt links oben am ersten Stein
var lied := ""               # Name aus LIEDER, "" = nur zum Klimpern

var weiter := 0              # so viele Töne des Liedes stimmen schon
var fertig := false
var _t := 0.0
var _glut: Array[float] = []       # Leuchten je Stein
var _druck: Array[float] = []      # so tief ist er gedrückt
var _stand := {}                   # wer steht auf welchem Stein
var _noten: Array[Dictionary] = [] # aufsteigende Noten: {p, t, farbe}
var _ruhe := 99.0                  # Sekunden, seit das Lied weiterging oder vorgespielt wurde
var _spielt: Array = []            # das spielt es gerade selbst: [Tonstufe, Schläge]
var _spielt_t := 0.0
var _spielt_i := 0
var _feier := false                # spielt gerade zu Ende, weil es geschafft ist
var _nah := 0.0
var _hier := false                 # es war schon jemand da


func _ready() -> void:
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in toene.size():
		_glut.append(0.0)
		_druck.append(0.0)
	if not LIEDER.has(lied):
		lied = ""


func breite() -> float:
	return toene.size() * T


func _physics_process(delta: float) -> void:
	var m: Node = Game.main
	var mitte := global_position + Vector2(breite() * 0.5, -60.0)
	if not m.is_near_view(mitte, breite() * 0.5 + 200.0):
		_stand.clear()
		return
	for p in m.players:
		_tritt(p, p.is_normal() and p.is_on_floor())
	for k in get_tree().get_nodes_in_group("kisten"):
		_tritt(k, k.is_on_floor())
	var jemand := false
	for p in m.alive_players():
		jemand = jemand or (absf(p.global_position.x - mitte.x) < breite() * 0.5 + NAH * 0.5 and absf(p.global_position.y - mitte.y) < 8.0 * T)
	_nah = move_toward(_nah, float(jemand), delta * 2.0)
	if lied == "" or m.completing:
		return
	if jemand:
		Sfx.klang_nah(1.0)       # die Musik macht Platz
	if not _spielt.is_empty():
		_spiele_vor(delta)
	elif jemand and not fertig:
		_ruhe += delta
		if not _hier:
			_hier = true
			_ruhe = 6.2
			m.hud.toast("Klangsteine! Hört zu und spielt das Lied nach.", FARBEN[5], 4.0)
		if _ruhe > (7.0 if weiter == 0 else 9.0):
			_fang_an(_als_noten("suche"))


func _als_noten(was: String) -> Array:
	var l: Dictionary = LIEDER[lied]
	var laengen: Array = l["lang" if was == "suche" else was + "_lang"]
	return range(l[was].size()).map(func(i: int) -> Array: return [l[was][i], laengen[i]])


func _tritt(wer: Node2D, steht: bool) -> void:
	var d := wer.global_position - global_position
	if not steht or absf(d.y) > 8.0 or d.x < 0.0 or d.x >= breite():
		_stand.erase(wer)
		return
	var i := int(d.x / T)
	_druck[i] = 1.0
	if _stand.get(wer, -1) != i:
		_stand[wer] = i
		_schlag(i)


## Jemand hat Stein i gespielt
func _schlag(i: int) -> void:
	_klingt(i, -3.0)
	if lied == "" or fertig or Game.main.completing:
		return
	if not _spielt.is_empty():
		_spielt = []             # wer selbst spielt, muss nicht zuhören
	var suche: Array = LIEDER[lied].suche
	if toene[i] == suche[weiter]:
		weiter += 1
		_ruhe = 0.0
		Effekte.ring(get_parent(), global_position + Vector2((i + 0.5) * T, 0), Color(FARBEN[toene[i]], 0.9), 64.0, 0.3, 0.5)
		if weiter >= suche.size():
			_geschafft()
	elif Game.schwierigkeit == 2 and weiter > 0:
		weiter = 1 if toene[i] == suche[0] else 0
		_ruhe = 3.0


func _klingt(i: int, db: float) -> void:
	_glut[i] = 1.0
	Sfx.play("klang", pow(2.0, HALBTON[toene[i]] / 12.0), db)
	_noten.append({"p": Vector2((i + 0.5) * T + randf_range(-8, 8), -16.0), "t": 0.0, "farbe": FARBEN[toene[i]]})
	if _noten.size() > 14:
		_noten.pop_front()


# ---------------------------------------------------------------- Vorspielen

func _fang_an(was: Array) -> void:
	_spielt = was
	_spielt_i = -1
	_spielt_t = 0.35


func _spiele_vor(delta: float) -> void:
	_spielt_t -= delta
	if _spielt_t > 0.0:
		return
	_spielt_i += 1
	if _spielt_i >= _spielt.size():
		_spielt = []
		_ruhe = 0.0
		if _feier:
			_feier = false
			_belohne()
		return
	var i := toene.find(_spielt[_spielt_i][0])
	if i >= 0:
		_klingt(i, -5.0 if _feier else -10.0)
		_druck[i] = 1.0
	_spielt_t = _spielt[_spielt_i][1] * SCHLAG * (0.72 if _feier else 1.0)


# ---------------------------------------------------------------- Geschafft

func _geschafft() -> void:
	fertig = true
	_feier = true
	_fang_an(_als_noten("danach"))
	_spielt_t = 0.45
	Effekte.sterne(get_parent(), global_position + Vector2(breite() * 0.5, -40.0), 9, 380.0)


func _belohne() -> void:
	var m: Node = Game.main
	var mitte := global_position + Vector2(breite() * 0.5, -120.0)
	Sfx.play("star")
	var r: Rect2 = m.camera.view_rect()
	Fx.confetti(get_parent(), Vector2(r.get_center().x, r.position.y - 10.0), r.size.x * 0.8)
	Effekte.funkeln(get_parent(), mitte, Color(1.6, 1.3, 0.5), 22, 340.0, 32.0, 0.9)
	var titel: String = LIEDER[lied].name
	var neu: bool = Game.finde_klang(Game.level_index) if not Game.levels[Game.level_index].geheim else false
	Game.add_coins(20 if neu else 5)
	Fx.zahl(get_parent(), mitte, "+%d Münzen" % (20 if neu else 5), Color("ffd23b"), 30)
	if neu and Game.klangland_offen():
		Sfx.play("wonder")
		m.hud.show_banner("Geheime Welt gefunden!", 3.2, 0.24)
		m.hud.toast("Auf der Weltkarte ist eine Insel aufgetaucht: das Klangland!", Color("ffd23b"), 6.0)
	elif neu:
		m.hud.show_banner("Lied gefunden!", 2.4, 0.24)
		m.hud.toast("„%s“  ·  Lied %d von %d" % [titel, Game.klaenge.size(), Game.klang_zahl()], Color("ffd23b"), 4.5)
	else:
		m.hud.toast("„%s“" % titel, Color("ffd23b"), 3.0)
	geschafft.emit()


# ---------------------------------------------------------------- Aussehen

func _process(delta: float) -> void:
	_t += delta
	if not Game.main.is_near_view(global_position + Vector2(breite() * 0.5, -60.0), breite() * 0.5 + 120.0):
		return
	for i in toene.size():
		_glut[i] = move_toward(_glut[i], 0.0, delta * 2.4)
		_druck[i] = move_toward(_druck[i], 0.0, delta * 6.0)
	for n in _noten.duplicate():
		n.t += delta
		if n.t > 1.1:
			_noten.erase(n)
	queue_redraw()


func _draw() -> void:
	var naechster := -1
	if lied != "" and not fertig and _spielt.is_empty() and (Game.schwierigkeit == 0 or _ruhe > 6.0):
		naechster = LIEDER[lied].suche[weiter]
	for i in toene.size():
		var farbe: Color = FARBEN[toene[i]]
		var hell := _glut[i]
		if toene[i] == naechster:
			hell = maxf(hell, 0.35 + 0.35 * sin(_t * 7.0))
		var tief := 5.0 * _druck[i]
		var m := Vector2((i + 0.5) * T, T * 0.5 + tief)
		if hell > 0.02:
			draw_texture_rect(Effekte.bild("schein"), Rect2(m - Vector2(70, 84), Vector2(140, 140)), false, Color(farbe, 0.55 * hell))
		draw_rect(Rect2(i * T, 0, T, T), farbe.darkened(0.55))
		draw_texture_rect(STEIN, Rect2(m - Vector2(25, 25), Vector2(50, 50 - tief)), false, farbe.lerp(Color(1.7, 1.7, 1.7), 0.55 * hell))
	if naechster >= 0:
		# wie beim Endgegner: der gelbe Pfeil zeigt, wo es weitergeht
		var x := (toene.find(naechster) + 0.5) * T
		var y := -30.0 - absf(sin(_t * 5.0)) * 14.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 19, y - 22), Vector2(x + 19, y - 22), Vector2(x, y + 4)]), Color(0.17, 0.10, 0.32))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 12, y - 18), Vector2(x + 12, y - 18), Vector2(x, y - 2)]), Color(1.5, 1.2, 0.25))
	for n in _noten:
		var auf: float = n.t / 1.1
		note(self, n.p + Vector2(sin(n.t * 6.0) * 10.0, -110.0 * auf), 11.0, Color(n.farbe, 1.0 - auf * auf), true)
	if lied != "" and _nah > 0.01:
		_male_blatt()


## Das Notenblatt: jede Note in der Farbe ihres Steins, gespielte sind voll, die anderen blass
func _male_blatt() -> void:
	var suche: Array = LIEDER[lied].suche
	var b := maxf(230.0, 54.0 * suche.size() + 60.0)
	var mitte := Vector2(breite() * 0.5, -5.15 * T + sin(_t * 1.8) * 5.0)
	draw_set_transform(mitte, sin(_t * 1.1) * 0.012, Vector2(_nah, _nah))
	var blatt := StyleBoxFlat.new()
	blatt.bg_color = Color("fff8e4")
	blatt.border_color = Color("ffd23b") if fertig else Color("7a5ad0")
	blatt.set_border_width_all(4)
	blatt.set_corner_radius_all(18)
	blatt.corner_detail = 10
	blatt.shadow_color = Color(0.10, 0.05, 0.25, 0.35)
	blatt.shadow_size = 6
	blatt.shadow_offset = Vector2(0, 4)
	draw_style_box(blatt, Rect2(-b * 0.5, -62, b, 124))
	for i in 5:
		draw_line(Vector2(-b * 0.5 + 16, 30.0 - i * 13.0), Vector2(b * 0.5 - 16, 30.0 - i * 13.0), Color(0.36, 0.30, 0.55, 0.45), 2.0, true)
	for i in suche.size():
		var da := fertig or i < weiter
		var jetzt := not da and not _feier and _spielt_i == i and not _spielt.is_empty()
		var x := (i - (suche.size() - 1) * 0.5) * 54.0
		var y: float = 43.0 - suche[i] * 6.5         # C liegt unter der untersten Linie
		if suche[i] == 0:
			draw_line(Vector2(x - 17, y), Vector2(x + 17, y), Color(0.36, 0.30, 0.55, 0.45), 2.0, true)
		var farbe: Color = FARBEN[suche[i]]
		note(self, Vector2(x, y - (5.0 if jetzt else 0.0)), 12.0 if jetzt else 10.5, farbe if da or jetzt else farbe.lerp(Color("fff8e4"), 0.45), da)
		if da:
			draw_arc(Vector2(x, y), 17.0, 0.0, TAU, 28, Color(1.0, 0.78, 0.15), 3.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Eine Note: Kopf, Hals und Fähnchen. voll = mit dunklem Rand, einfarbig = ohne (für dunklen Hintergrund)
static func note(ci: CanvasItem, p: Vector2, r: float, farbe: Color, voll: bool = true, einfarbig: bool = false) -> void:
	var rand := farbe if einfarbig else Color(0.17, 0.10, 0.32, farbe.a * (0.9 if voll else 0.35))
	var hals := p + Vector2(r * 0.95, -r * 0.2)
	var oben := hals + Vector2(0, -r * 3.0)
	ci.draw_line(hals, oben, rand, r * 0.42, true)
	ci.draw_colored_polygon(PackedVector2Array([oben + Vector2(-r * 0.2, 0), oben + Vector2(r * 1.15, r * 0.95), oben + Vector2(r * 1.0, r * 1.75), oben + Vector2(-r * 0.2, r * 0.95)]), rand)
	Fx.ellipse(ci, p, r * 1.22, r * 0.95, rand)
	Fx.ellipse(ci, p, r * 0.96, r * 0.70, farbe)
