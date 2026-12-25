extends Node2D
## Freundliche Bewohner ("k" im Level): Hoppel der Hase und Mimi die Maus. Sie winken, sagen etwas und schenken beim ersten
## Besuch 5 Münzen. Pupst jemand neben ihnen, lachen sie sich kaputt und pupsen zurück.

const Figur := preload("res://scripts/figur.gd")
const Drehung := preload("res://scripts/drehung.gd")
const PlayerVisual := preload("res://scripts/player_visual.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Pups := preload("res://scripts/pups.gd")
const Fx := preload("res://scripts/fx.gd")

const GROESSE := 0.92
const TUECHER := [Color("ff8ac0"), Color("7ad0ff"), Color("ffb03a"), Color("a58af0"), Color("7ed66a")]
const SPRUECHE := {
	"wiese": ["Hallo! Schön, dass ihr da seid!", "Drück nach unten: Pups!", "Das rosa Kissen pupst dich hoch!", "König Grumpel hat Bauchweh ..."],
	"schnee": ["Brrr! Pupsen macht warm!", "Pinguine machen euch alles nach!", "Das Brett wackelt. Schnell rüber!"],
	"wasser": ["Blubb! Pupsen macht Bläschen!", "Nicht auf die Quallen hüpfen!", "Der Krake ist kitzelig!"],
	"wolken": ["Von hier oben sieht man alles!", "Nicht runterschauen!", "Die Wolke hat aber schlechte Laune!"],
	"vulkan": ["Heiß hier! Habt ihr ein Eis?", "Bohnen machen Raketen-Pupse!", "Der Vulkan pupst auch. Hörst du?"],
	"drache": ["Psst! Der Drache schläft ... nicht.", "Drachen-Pupse brennen!", "Ihr schafft das!"],
	"finale": ["Willst du ein Stück Torte?", "Papa hat zu viele Bohnen gegessen!"],
}
const PUPS_SPRUECHE := ["Hihihi! Nochmal!", "Puuuh! Das warst du!", "Igitt! Hahaha!", "Warte, ich kann das auch!"]

var art := 0               # 0 = Hase, 1 = Maus
var nummer := 0

var _figur: Figur
var _t := 0.0
var _seite := -1.0
var _blick := -1.0
var _spass := ""
var _beschenkt := false
var _pups_geschenk := false
var _text := ""
var _text_t := 0.0
var _gegruesst := false
var _pups_in := -1.0       # so lange, bis er zurückpupst
var _vorne: Node2D


func _ready() -> void:
	add_to_group("bewohner")
	z_index = 2
	_figur = Figur.new(4 + art)
	add_child(_figur)
	_figur.tuchfarbe(TUECHER[nummer % TUECHER.size()])
	_figur.scale = Vector2(-GROESSE, GROESSE)
	_vorne = Node2D.new()
	_vorne.z_index = 6
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	_t = nummer * 1.7


func _process(delta: float) -> void:
	_t += delta
	_text_t = maxf(0.0, _text_t - delta)
	if not Game.main.is_near_view(global_position, 120.0):
		return
	var p: Node2D = Game.main.nearest_alive_player(global_position)
	if p:
		_schaut(p.global_position - global_position)
	if _pups_in > 0.0:
		_pups_in -= delta
		if _pups_in <= 0.0:
			_starte("pups")
	_blick = move_toward(_blick, _seite, delta * 8.0)
	_bewegung(delta)
	_vorne.queue_redraw()


## Jemand ist in der Nähe: anschauen, grüßen, beschenken
func _schaut(d: Vector2) -> void:
	if absf(d.x) > 14.0:
		_seite = signf(d.x)
	if d.length() < 260.0 and not _gegruesst:
		_gegruesst = true
		var liste: Array = SPRUECHE.get(Game.main.theme_name, SPRUECHE.wiese)
		_starte("winken")
		_sagt(liste[nummer % liste.size()], 4.0)
		Sfx.play("kid", 1.5 if art == 1 else 1.3, -8.0)
	elif d.length() > 700.0:
		_gegruesst = false
	if absf(d.x) < 46.0 and absf(d.y) < 60.0 and not _beschenkt:
		_beschenkt = true
		_starte("tanzen")
		_sagt("Für dich!", 2.0)
		_schenke(5)


func _bewegung(delta: float) -> void:
	var b := _seite
	if _spass != "":
		_blick = _seite
		var vorher := int(_figur.zeit)
		var durch: bool = _figur.weiter(delta * float(_figur.plan[_spass].fps))
		if _spass == "pups" and vorher < 4 and int(_figur.zeit) >= 4:
			Sfx.pups("", 1.35 if art == 1 else 1.1, -3.0)
			Pups.wolke(get_parent(), global_position + Vector2(-_seite * 20.0, -20), Vector2(-_seite, -0.2), 0.5)
		if durch:
			_spass = ""
	elif Drehung.bild(_blick, _seite) >= 0:
		_figur.spiele("drehen")
		_figur.zeige(Drehung.bild(_blick, _seite))
		b = Drehung.seite(_blick, _seite)
	else:
		if not _figur.anim in ["stehen", "blinzeln"]:
			_figur.spiele("stehen")
		if _figur.weiter(delta * float(_figur.plan[_figur.anim].fps)):
			_figur.spiele("blinzeln" if randf() < 0.4 else "stehen")
	_figur.scale = Vector2(b, 1.0) * GROESSE


func _starte(was: String) -> void:
	_spass = was
	_figur.anim = ""
	_figur.spiele(was)


func _sagt(text: String, dauer: float) -> void:
	_text = text
	_text_t = dauer


func _schenke(n: int) -> void:
	Game.add_coins(n)
	Sfx.play("coin")
	Fx.zahl(get_parent(), global_position + Vector2(0, -146), "+%d Münzen" % n, Color("ffd23b"), 26)
	Effekte.funkeln(get_parent(), global_position + Vector2(0, -40), Color(1.5, 1.25, 0.5), 14, 220.0, 28.0, 0.8)


## Jemand hat gepupst!
func riecht() -> void:
	if _pups_in > 0.0 or _spass == "pups":
		return
	_sagt(PUPS_SPRUECHE.pick_random(), 2.6)
	_starte("tanzen")
	_pups_in = 1.3
	if not _pups_geschenk:
		_pups_geschenk = true
		_schenke(3)


func _draw() -> void:
	PlayerVisual.schatten(self, Vector2(0, 1), 25.0, 0.55)


func _male_vorne() -> void:
	if _text_t <= 0.0:
		return
	var font: Font = Game.font
	var w := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 34.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.border_color = Color("2b2160")
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.corner_detail = 10
	# die Sprechblase bleibt im Bild
	var r: Rect2 = Game.main.camera.view_rect()
	var x := clampf(global_position.x, r.position.x + w * 0.5 + 12.0, r.end.x - w * 0.5 - 12.0) - global_position.x
	_vorne.draw_set_transform(Vector2(x, -112.0), sin(_t * 4.0) * 0.02, Vector2.ONE * minf(1.0, _text_t * 6.0))
	_vorne.draw_style_box(box, Rect2(-w * 0.5, -24, w, 42))
	Fx.text(_vorne, font, Vector2(-w * 0.5, 5), _text, 22, Color("2b2160"), HORIZONTAL_ALIGNMENT_CENTER, w, 0)
	_vorne.draw_set_transform_matrix(Transform2D.IDENTITY)
