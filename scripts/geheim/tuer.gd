extends Node2D
## Geheimtür. Im Level ("d") tarnt sie sich als Busch der Welt: Darin blinzeln Augen, und wer eine Weile in der Nähe bleibt,
## spürt einen Luftzug mit Glitzer. Wer davor stehen bleibt, bei dem springt die Tür auf. Springen/nach oben = hinein.
## Im Geheimraum steht sie offen da (Ausgang); dort reicht es auch, gegen die Wand zu laufen.

signal hinein

const Bilder := preload("res://shaders/welt/bilder.gd")
const Effekte := preload("res://scripts/effekte.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Taster := preload("res://scripts/geheim/taster.gd")
const Fx := preload("res://scripts/fx.gd")

const EINHEIT := 58.0
const TARNUNG := {"wiese": "busch_wiese_rot", "schnee": "busch_schnee", "wasser": "koralle_lila", "wolken": "busch_wolken",
		"vulkan": "dornbusch", "drache": "kristalle_pink", "finale": "lolli_lila"}
## So groß ist die Tarnung im Vergleich zu den echten Büschen: ein bisschen zu groß, das ist der faire Hinweis
const TARN_GROESSE := {"wasser": 1.75, "drache": 1.45, "finale": 1.4}

var versteckt := true
var links_wand := 0.0        # Ausgang: hier ist die Wand, gegen die man laufen kann (0 = keine)
var taster := Taster.new()

var _offen := 0.0            # 0 = nur der Busch, 1 = Tür ganz da
var _auf := false
var _busch: Node2D
var _tuer: Sprite2D
var _vorne: Node2D
var _t := randf() * 3.0
var _nah := 0.0
var _hauch := 0.0
var _kichern := false
var _schiebt := 0.0
var _pfeil := 0.0


func _ready() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	taster.ort = global_position
	var d: Dictionary = FigurAnim.ZUBEHOER.tuer
	_tuer = Sprite2D.new()
	_tuer.texture = FigurAnim.bogen("zubehoer_tuer")
	_tuer.hframes = 2
	_tuer.offset.y = -d.mitte / d.hoehe * _tuer.texture.get_height()
	_tuer.frame = 0 if versteckt else 1
	add_child(_tuer)
	_auf = not versteckt
	_offen = 0.0 if versteckt else 1.0
	if versteckt:
		_busch = Node2D.new()
		_busch.draw.connect(_male_busch)
		_busch.scale = Vector2.ONE * TARN_GROESSE.get(Game.main.theme_name, 1.35)
		add_child(_busch)
	_vorne = Node2D.new()
	_vorne.z_index = 6
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	_stelle()


func _physics_process(delta: float) -> void:
	var m: Node = Game.main
	_t += delta
	if not m.is_near_view(global_position, 200.0):
		return
	if _offen < 1.0 and _auf:
		_offen = minf(1.0, _offen + delta * 2.6)
		_stelle()
	var wer: Node = taster.tick(delta, m)
	var naechster: Node2D = m.nearest_alive_player(global_position)
	if naechster == null:
		return
	var weg: float = naechster.global_position.distance_to(global_position)
	if weg < 150.0:
		_nah += delta
	else:
		_nah = maxf(0.0, _nah - delta * 0.5)
	if versteckt and not _auf:
		_hauch -= delta
		if _nah > 0.9 and _hauch <= 0.0:
			_luftzug()
		if taster.bereit():
			_oeffne()
	elif wer or _gegen_wand(delta):
		hinein.emit()
	_pfeil = move_toward(_pfeil, 1.0 if _auf and _offen >= 1.0 and (weg < 130.0 or not versteckt) else 0.0, delta * 5.0)
	if _busch:
		_busch.queue_redraw()
	_vorne.queue_redraw()


## Blätter und Glitzer ziehen zur Tür hin, dazu kichert der Busch
func _luftzug() -> void:
	_hauch = 0.7
	var hier := global_position + Vector2(0, -26)
	for s in [-1.0, 1.0]:
		Effekte.teilchen(get_parent(), hier + Vector2(s * 96.0, randf_range(-26, 10)), Color(1, 1, 1, 0.8),
				{"bild": "blase" if Game.main.underwater else "blatt", "n": 2, "tempo": 135.0, "groesse": 13.0, "zeit": 0.75, "schwere": 0.0,
				"richtung": Vector2(-s, -0.05), "faecher": 6.0, "ende": 0.3, "dreh": 200.0})
	Effekte.funkeln(get_parent(), hier, Color(1.5, 1.3, 0.6), 4, 70.0, 22.0, 0.7)
	if not _kichern:
		_kichern = true
		Sfx.play("kid", 1.9, -12.0)


func _oeffne() -> void:
	_auf = true
	Sfx.play("spring", 0.7, -4.0)
	Sfx.play("item", 0.8, -4.0)
	Effekte.staub(get_parent(), global_position, 1.0)
	Effekte.funkeln(get_parent(), global_position + Vector2(0, -50), Color(1.5, 1.3, 0.6), 14, 220.0, 28.0, 0.8)


## Der Busch hüpft zur Seite, dahinter ploppt die Tür aus dem Boden
func _stelle() -> void:
	var s := EINHEIT * FigurAnim.ZUBEHOER.tuer.hoehe / _tuer.texture.get_height()
	var hoch := Tween.interpolate_value(0.0, 1.0, _offen, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT) as float
	_tuer.visible = _offen > 0.0
	_tuer.scale = Vector2(s * (2.0 - minf(1.0, hoch)), s * hoch) if _offen < 1.0 else Vector2(s, s)
	_tuer.frame = 1 if _offen >= 1.0 else 0
	if _busch:
		_busch.position = Vector2(66.0 * smoothstep(0.0, 1.0, _offen), -34.0 * sin(_offen * PI))


## Ausgang für ganz Kleine: einfach weiter gegen die Wand laufen
func _gegen_wand(delta: float) -> bool:
	if links_wand == 0.0:
		return false
	var schiebt := false
	for p in Game.main.players:
		if p.is_normal() and p.kind != "bot" and p.is_on_wall() and p.facing < 0 and p.global_position.x < links_wand + 34.0:
			schiebt = true
	_schiebt = _schiebt + delta if schiebt else 0.0
	return _schiebt > 0.35


func _male_busch() -> void:
	Bilder.zeichne(_busch, TARNUNG.get(Game.main.theme_name, "busch_wiese_rot"), Vector2.ZERO)
	# zwei Augen schauen neugierig heraus und verschwinden wieder
	var takt := fmod(_t, 4.6)
	var da := smoothstep(0.0, 0.18, takt) * smoothstep(3.0, 2.8, takt)
	if _offen > 0.0 or da <= 0.01:
		return
	var zu := 0.12 if takt > 1.5 and takt < 1.64 else 1.0
	var p: Node2D = Game.main.nearest_alive_player(global_position)
	var blick := Vector2.ZERO
	if p:
		blick = (p.global_position + Vector2(0, -30) - global_position).normalized() * 1.5
	for s in [-1.0, 1.0]:
		var c := Vector2(s * 6.0, -24.0)
		_busch.draw_set_transform(c, 0.0, Vector2(1.0, 1.15 * zu) * da)
		_busch.draw_circle(Vector2(0, 0.6), 5.4, Color(0.10, 0.05, 0.22, 0.55), true, -1.0, true)
		_busch.draw_circle(Vector2.ZERO, 4.8, Color.WHITE, true, -1.0, true)
		_busch.draw_circle(blick, 2.5, Color("2b2160"), true, -1.0, true)
		_busch.draw_circle(blick + Vector2(-0.9, -0.9), 0.9, Color.WHITE, true, -1.0, true)
	_busch.draw_set_transform_matrix(Transform2D.IDENTITY)


## Blase mit Pfeil nach oben
func _male_vorne() -> void:
	if _pfeil > 0.01:
		pfeil(_vorne, Vector2(0, -150.0 + sin(_t * 4.0) * 5.0), _pfeil, "" if versteckt else "Zurück")


static func pfeil(ci: CanvasItem, ort: Vector2, gr: float, text: String = "") -> void:
	var font: Font = Game.font
	var w := 46.0
	if text != "":
		w += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 10.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.border_color = Color("2b2160")
	box.set_border_width_all(3)
	box.set_corner_radius_all(20)
	box.corner_detail = 10
	ci.draw_set_transform(ort, 0.0, Vector2(gr, gr))
	ci.draw_style_box(box, Rect2(-w * 0.5, -21, w, 42))
	var c := Vector2(-w * 0.5 + 23.0, 0)
	var spitze := PackedVector2Array([c + Vector2(0, -12), c + Vector2(12, 2), c + Vector2(5, 2), c + Vector2(5, 11), c + Vector2(-5, 11), c + Vector2(-5, 2), c + Vector2(-12, 2)])
	ci.draw_colored_polygon(spitze, Color("e8304a"))
	spitze.append(spitze[0])
	ci.draw_polyline(spitze, Color("e8304a"), 1.6, true)
	if text != "":
		Fx.text(ci, font, Vector2(-w * 0.5 + 42.0, 8), text, 22, Color("2b2160"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
