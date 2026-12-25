extends Node2D
## Kuckuck-Einlage: Knet-Papa taucht genau 3-mal im ganzen Spiel auf (siehe CAMEOS in main.gd), jedes Mal anders:
##   "boden"  – schaut aus dem Boden
##   "oben"   – hängt kopfüber von oben ins Bild
##   "ballon" – schwebt an drei Luftballons vorbei und winkt
## Ganz harmlos. Wer ihn antippt oder draufhüpft: Papa kneift die Augen zu und es gibt 5 Münzen.

const Fx := preload("res://scripts/fx.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const BossShader := preload("res://shaders/figuren/boss.gdshader")

const KOPF_H := 104.0     # so hoch ist der Kopf im Spiel (Pixel)
const STAY := 5.5         # so lange schaut er heraus (Sekunden)
const REWARD := 5         # Münzen fürs Draufhüpfen
const STUDIO_H := 2.25    # Kopf samt Haaren in Studio-Einheiten

var art := "boden"

var _bild: Sprite2D
var _hand: Sprite2D
var _mat: ShaderMaterial
var _vorne: Node2D
var _drum: Node2D         # Ballons und Schnüre hinter dem Kopf
var _einheit := KOPF_H / STUDIO_H
var _out := 0.0           # 0 = versteckt, 1 = ganz da
var _state := "up"        # up, look, hit, down
var _t := 0.0
var _stay := STAY
var _hit := false
var _say := "Kuckuck!"
var _say_t := 0.0
var _called_again := false
var _rel := Vector2.ZERO    # Platz im Bild (Ballon und Kopfüber-Papa wandern mit der Kamera)
var _bild_t := 0.0


func _ready() -> void:
	z_index = 3
	add_to_group("cameo")
	_drum = Node2D.new()
	_drum.draw.connect(_male_ballons)
	add_child(_drum)
	var d: Dictionary = FigurAnim.BOSS.papa
	_bild = Sprite2D.new()
	_bild.texture = FigurAnim.bogen("boss_papa")
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bild.hframes = d.spalten
	_bild.vframes = ceili(d.bilder / float(d.spalten))
	_mat = ShaderMaterial.new()
	_mat.shader = BossShader
	_bild.material = _mat
	add_child(_bild)
	if art == "ballon":
		_hand = Sprite2D.new()
		_hand.texture = FigurAnim.bogen("boss_papa_hand")
		_hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_hand.scale = Vector2.ONE * 62.0 / _hand.texture.get_height()
		_hand.offset = Vector2(0, -0.27 * _hand.texture.get_height())
		add_child(_hand)
		_say = "Huhu!"
		_stay = 14.0
		_rel = Vector2(Game.main.camera.view_rect().size.x + 90.0, 0.0)
	_vorne = Node2D.new()
	_vorne.draw.connect(_male_vorne)
	add_child(_vorne)
	Sfx.papa("huhu" if art == "ballon" else "kuckuck", "kuckuck", 1.0, 0.0, true)
	_say_t = 2.4
	if art == "boden":
		Fx.dust(get_parent(), global_position)
	_stelle()


func _physics_process(delta: float) -> void:
	_t += delta
	_bild_t += delta
	_say_t = maxf(0.0, _say_t - delta)
	match _state:
		"up":
			_out = move_toward(_out, 1.0, delta * 2.6)
			if _out >= 1.0:
				_state = "look"
		"look":
			_stay -= delta
			if not _called_again and _stay < (7.0 if art == "ballon" else STAY * 0.45):
				# zwischendurch noch einmal rufen
				_called_again = true
				Sfx.papa("huhu" if art == "ballon" else "kuckuck", "kuckuck", 1.08, -3.0)
				_say_t = 1.8
			if _stay <= 0.0:
				_state = "down"
		"hit":
			_stay -= delta
			if _stay <= 0.0:
				_state = "down"
		"down":
			_out = move_toward(_out, 0.0, delta * 2.2)
			if _out <= 0.0:
				queue_free()
				return
	var r: Rect2 = Game.main.camera.view_rect()
	if art == "ballon":
		# schwebt nach links durchs Bild, nach dem Antippen steigt er davon
		_rel.x -= (r.size.x + 210.0) / 13.0 * delta
		if _hit:
			_rel.y -= 190.0 * delta
		global_position = r.position + Vector2(_rel.x, r.size.y * 0.50 + _rel.y + sin(_t * 1.6) * 12.0)
		if _rel.x < -120.0 or _rel.y < -r.size.y * 0.5 - 40.0:
			queue_free()
			return
	elif art == "oben":
		# zwischen Münzstand und Mitspielern, dort verdeckt ihn nichts
		global_position = r.position + Vector2(r.size.x * 0.47, 0.0)
	if not _hit and _out > 0.55:
		_check_players()
	_stelle()


## Mitte des Kopfs (lokal)
func _mitte() -> Vector2:
	match art:
		"oben": return Vector2(0, KOPF_H * (_out - 0.5))
		"ballon": return Vector2(0, -KOPF_H * 0.5)
	return Vector2(0, -KOPF_H * (_out - 0.5))


func _stelle() -> void:
	var d: Dictionary = FigurAnim.BOSS.papa
	var anim := "schweben"
	if _hit:
		anim = "aua"
	elif _say_t > 0.4 or Sfx.papa_spricht():
		anim = "mund"
	var a: Dictionary = d.anim[anim]
	var i := int(_bild_t * a.fps) % int(a.n)
	if anim == "mund":
		i = roundi(Sfx.papa_mund() * 5.0) if Sfx.papa_spricht() else 1 + int(absf(sin(_t * 9.0)) * 2.5)
	_bild.frame = a.start + i
	var s := float(d.hoehe) * _einheit / FigurAnim.bildhoehe(_bild.texture, d.spalten, d.bilder)
	var sq := 1.0
	if _state == "hit":
		sq = 1.0 - 0.18 * sin(clampf(1.0 - _stay, 0.0, 1.0) * PI)
	var wackel := sin(_t * 4.0) * 0.08 if _state == "look" else 0.0
	# Bildmitte liegt "mitte" Einheiten über dem Kinn
	var kopf_mitte := Vector2(0, (STUDIO_H * 0.5 - float(d.mitte)) * _einheit)
	var dreh := wackel + (PI if art == "oben" else 0.0)
	var m := _mitte()
	_bild.transform = Transform2D(dreh, Vector2(s * (2.0 - sq), s * sq), 0.0, m + kopf_mitte.rotated(dreh))
	if art == "boden":
		_mat.set_shader_parameter("boden_y", global_position.y)
	if _hand:
		_hand.position = m + Vector2(-66, 22)
		_hand.rotation = -0.35 + sin(_t * 8.0) * 0.45
		_hand.visible = not _hit
	_drum.queue_redraw()
	_vorne.queue_redraw()


func _check_players() -> void:
	var c := global_position + _mitte()
	for p in Game.main.players:
		if not p.is_normal():
			continue
		var pp: Vector2 = p.global_position
		if art == "boden":
			var top := global_position.y - KOPF_H * _out
			if absf(pp.x - global_position.x) < 48.0 and p.velocity.y > 0.0 and pp.y >= top - 8.0 and pp.y <= top + 28.0:
				p.stomp_bounce()
				p.velocity.y = -720.0
				_ouch()
				return
		elif (pp + Vector2(0, -26)).distance_to(c) < 74.0:
			_ouch()
			return


## Erwischt: Augen zu, Boing, Münzen
func _ouch() -> void:
	_hit = true
	_state = "hit"
	_stay = 1.0 if art != "ballon" else 6.0
	_say = "Autsch!" if art == "boden" else "Hihi!"
	_say_t = 1.4
	Sfx.play("boing")
	Sfx.papa("autsch" if art == "boden" else "hihi", "", 1.0, 0.0, true)
	Sfx.play("coin")
	Game.add_coins(REWARD)
	Fx.burst(get_parent(), global_position + _mitte(), Color("ffd23b"), 14, 300.0, 6.0, 500.0, 0.6)


func is_hit() -> bool:
	return _hit


# ---------------------------------------------------------------- Drumherum

func _male_ballons() -> void:
	if art != "ballon":
		return
	var oben := _mitte() + Vector2(10, -KOPF_H * 0.42)
	var farben := [Color("ff5a6e"), Color("ffc93a"), Color("4aa8ff")]
	for i in 3:
		var p := oben + Vector2((i - 1) * 40.0 + sin(_t * 1.7 + i) * 5.0, -92.0 - (18.0 if i == 1 else 0.0) + cos(_t * 1.3 + i * 2.0) * 4.0)
		_drum.draw_polyline(PackedVector2Array([oben, (oben + p) * 0.5 + Vector2(sin(_t * 2.0 + i) * 5.0, 6), p + Vector2(0, 30)]), Color(1, 1, 1, 0.8), 2.0, true)
		var c: Color = farben[i]
		for k in 16:
			# weicher Verlauf von sattem Rand zu hellem Glanzpunkt
			var u := k / 15.0
			_drum.draw_set_transform(p + Vector2(-7, -9) * u, 0.0, Vector2(1.0, 1.2))
			_drum.draw_circle(Vector2.ZERO, 25.0 * (1.0 - u * 0.80), c.darkened(0.15 * (1.0 - u)).lerp(Color.WHITE, 0.38 * u * u), true, -1.0, true)
		_drum.draw_set_transform_matrix(Transform2D.IDENTITY)
		_drum.draw_circle(p + Vector2(-9, -13), 4.0, Color(1, 1, 1, 0.8), true, -1.0, true)


func _male_vorne() -> void:
	var m := _mitte()
	if art == "boden":
		# kleiner Erdhügel
		var erde: Color = Game.main.palette().get("top", Color("7a5a3a"))
		Fx.ellipse(_vorne, Vector2(0, 3), 46.0, 9.0, erde.darkened(0.28))
		Fx.ellipse(_vorne, Vector2(0, 1), 40.0, 6.0, erde)
	if _say_t > 0.0 and _out > 0.5:
		var font: Font = Game.font
		var pos := m + (Vector2(44, 34) if art == "oben" else Vector2(44, -58))
		var box := StyleBoxFlat.new()
		box.bg_color = Color.WHITE
		box.border_color = Color("2b2160")
		box.set_border_width_all(3)
		box.set_corner_radius_all(18)
		var pop := minf(1.0, (2.4 - _say_t) * 6.0) if _say_t > 2.0 else 1.0
		var w := 132.0
		_vorne.draw_set_transform(pos, sin(_t * 5.0) * 0.03, Vector2(pop, pop))
		_vorne.draw_style_box(box, Rect2(Vector2(0, -24), Vector2(w, 42)))
		Fx.text(_vorne, font, Vector2(0, 6), _say, 24, Color("2b2160"), HORIZONTAL_ALIGNMENT_CENTER, w, 0)
		_vorne.draw_set_transform_matrix(Transform2D.IDENTITY)
