extends Node2D
## Verstecktes Osterei (Zeichen "e" im Level), eins in jeder Welt. Wer es berührt, lässt etwas Lustiges schlüpfen.
## Beim ersten Mal gibt es 20 Münzen. Mit allen sieben Eiern bekommen die Figuren goldene Kronen.

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const PlayerVisual := preload("res://scripts/player_visual.gd")
const EI := preload("res://art/figuren/zubehoer_ei.png")
const HOCH := 62.0         # so groß ist das Ei im Spiel (Pixel)
const TANZ := 8.0          # so lange dauert die Einlage (Sekunden)

## Wer schlüpft in welcher Welt, wie bewegt er sich und was sagt er?
const GAESTE := {
	"wiese": {"wer": "grumpel", "anim": "gehen", "spruch": "Ich will nur spielen!"},
	"schnee": {"wer": "frost", "anim": "gehen", "spruch": "Ha... ha... hatschi!"},
	"wasser": {"wer": "krake", "anim": "schwimmen", "spruch": "Blubb, blubb, ahoi!"},
	"wolken": {"wer": "vogel", "anim": "fliegen", "spruch": "Bin ich schon groß?"},
	"vulkan": {"wer": "vulkan", "anim": "gehen", "spruch": "Heiß! Heiß! Heiß!"},
	"drache": {"wer": "babydrache", "anim": "da", "spruch": "Bist du meine Mama?"},
	"finale": {"wer": "alle", "anim": "", "spruch": "Partyyy!"},
}

var _gast: Dictionary = {}
var _welt := 0
var _t := 0.0
var _zeit := 0.0
var _state := "ei"        # ei, knackt, tanz, weg
var _nah := 0.0
var _tiere: Array[Sprite2D] = []
var _daten: Array[Dictionary] = []


func _ready() -> void:
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var theme: String = Game.main.theme_name
	for w in Game.WORLDS.size():
		if Game.WORLDS[w].theme == theme:
			_welt = w
	_gast = GAESTE.get(theme, GAESTE.wiese)
	var namen: Array = ["grumpel", "frost", "krake", "vogel", "vulkan", "babydrache"] if _gast.wer == "alle" else [_gast.wer]
	for n in namen:
		var ist_boss: bool = FigurAnim.BOSS.has(n)
		var d: Dictionary = FigurAnim.BOSS[n] if ist_boss else FigurAnim.ZUBEHOER[n]
		var s := Sprite2D.new()
		s.texture = FigurAnim.bogen("%s_%s" % ["boss" if ist_boss else "zubehoer", n])
		s.hframes = d.spalten
		s.vframes = ceili(d.bilder / float(d.spalten))
		s.visible = false
		add_child(s)
		_tiere.append(s)
		_daten.append(d)


func _physics_process(delta: float) -> void:
	_t += delta
	_zeit += delta
	match _state:
		"ei":
			_nah = 0.0
			for p in Game.main.players:
				if not p.is_normal():
					continue
				var d: float = (p.global_position + Vector2(0, -24)).distance_to(global_position + Vector2(0, -HOCH * 0.5))
				_nah = maxf(_nah, 1.0 - d / 230.0)
				if d < 52.0:
					_wechsel("knackt")
					Sfx.play("bump", 1.5)
					break
		"knackt":
			if _zeit > 0.9:
				_schluepfen()
		"tanz":
			_tanze(delta)
			if _zeit > TANZ:
				_wechsel("weg")
				Sfx.play("jump", 1.5)
		"weg":
			_tanze(delta)
			if _zeit > 1.2:
				queue_free()
				return
	queue_redraw()


func _wechsel(s: String) -> void:
	_state = s
	_zeit = 0.0


func _schluepfen() -> void:
	_wechsel("tanz")
	for s in _tiere:
		s.visible = true
	var neu: bool = Game.finde_ei(_welt)
	var n: int = Game.eier.size()
	Sfx.play("pop")
	Sfx.play("powerup", 1.3)
	Fx.confetti(get_parent(), global_position + Vector2(0, -220), 420.0)
	Effekte.verwandlung(get_parent(), global_position + Vector2(0, -HOCH * 0.3), Color(1.6, 1.3, 0.5))
	Effekte.sterne(get_parent(), global_position + Vector2(0, -HOCH * 0.6), 8, 400.0)
	Game.punkte_dazu(300)
	Fx.zahl(get_parent(), global_position + Vector2(0, -HOCH - 10.0), "+300", Color("ffd23b"), 32)
	if neu:
		Game.add_coins(20)
		if n >= Game.WORLDS.size():
			Game.main.hud.show_banner("Alle Ostereier!", 5.0)
			Game.main.hud.toast("Goldene Kronen für alle!", Color("ffd23b"))
			Sfx.play("goal")
		else:
			Game.main.hud.toast("Osterei %d von %d gefunden!  +20 Münzen" % [n, Game.WORLDS.size()], Color("ffd23b"))


func _tanze(delta: float) -> void:
	var weg := _zeit / 1.2 if _state == "weg" else 0.0
	for k in _tiere.size():
		var s := _tiere[k]
		var d: Dictionary = _daten[k]
		var anim: Dictionary = d.anim.get(_gast.anim, d.anim.values()[0])
		if _gast.wer == "alle":
			anim = d.anim.get("gehen", d.anim.values()[0])
		var ph := _t * 7.0 - k * 0.7
		s.frame = int(anim.start) + int(_t * float(anim.fps) * 1.4 + k * 3) % int(anim.n)
		# alle Gäste etwa gleich groß
		var px: float = (28.0 if d.anim.has("da") else 24.0) * float(d.hoehe) / FigurAnim.bildhoehe(s.texture, d.spalten, d.bilder)
		var seite := 1.0 if fmod(_t * 0.9 + k * 0.05, 2.0) < 1.0 else -1.0
		var platz := Vector2.ZERO
		if _tiere.size() > 1:
			# Polonaise hin und her
			platz.x = (k - 2.5) * -62.0 * seite + sin(_t * 1.6) * 90.0
		else:
			platz.x = sin(_t * 2.2) * 34.0
		var hopser := absf(sin(ph)) * 16.0
		var auf := minf(1.0, _zeit * 4.0) if _state == "tanz" else 1.0
		s.scale = Vector2(px * seite * (1.0 + 0.10 * cos(ph * 2.0)), px * (1.0 - 0.10 * cos(ph * 2.0))) * auf
		s.rotation = sin(ph) * 0.16
		s.position = platz + Vector2(0, -float(d.mitte) * 24.0 - hopser - weg * weg * 620.0)
		s.modulate.a = 1.0 - clampf(weg * 1.4 - 0.4, 0.0, 1.0)


# ---------------------------------------------------------------- Zeichnen

func _draw() -> void:
	PlayerVisual.schatten(self, Vector2(0, 1), 30.0, 0.55)
	match _state:
		"ei":
			# wackelt aufgeregt, wenn jemand in die Nähe kommt
			var w := sin(_t * 26.0) * 0.10 * clampf(_nah * 1.6, 0.0, 1.0) + sin(_t * 1.8) * 0.03
			_halb(w, 0.0, Vector2.ZERO, true)
			_halb(w, 0.0, Vector2.ZERO, false)
		"knackt":
			var w := sin(_t * 46.0) * 0.10
			var auf := clampf(_zeit / 0.9, 0.0, 1.0)
			_halb(w, 0.0, Vector2.ZERO, false)
			_halb(w * 1.6, -auf * 7.0, Vector2.ZERO, true)
		"tanz":
			# untere Schale bleibt liegen, die obere fliegt weg
			var a := 1.0 - clampf(_zeit - TANZ + 1.0, 0.0, 1.0)
			_halb(0.0, 0.0, Vector2.ZERO, false, a)
			if _zeit < 1.0:
				_halb(_zeit * 9.0, 0.0, Vector2(150.0 * _zeit, -330.0 * _zeit + 620.0 * _zeit * _zeit), true, 1.0 - _zeit * 0.6)
			if _zeit > 0.4 and _zeit < TANZ - 0.5:
				_blase_text()


## Eine Schalenhälfte, dazwischen ein Zickzack-Rand
func _halb(dreh: float, hebe: float, weg: Vector2, oben: bool, deckt: float = 1.0) -> void:
	var g := HOCH * 1.9 / 1.62
	var pkt := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 9:
		pkt.append(Vector2((i / 8.0 - 0.5) * g, (-4.0 if i % 2 == 0 else 4.0)))
	pkt.append(Vector2(g * 0.5, -g * 0.5 if oben else g * 0.5))
	pkt.append(Vector2(-g * 0.5, -g * 0.5 if oben else g * 0.5))
	for p in pkt:
		uv.append(Vector2((p.x / g + 0.5 + _welt) / 7.0, p.y / g + 0.5))
	draw_set_transform(Vector2(0, -HOCH * 0.5 + hebe) + weg, dreh, Vector2.ONE)
	draw_colored_polygon(pkt, Color(1, 1, 1, deckt), uv, EI)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _blase_text() -> void:
	var font: Font = Game.font
	var text: String = _gast.spruch
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 34.0
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.border_color = Color("2b2160")
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.corner_detail = 10
	draw_set_transform(Vector2(0, -122.0), sin(_t * 5.0) * 0.03, Vector2.ONE * minf(1.0, (_zeit - 0.4) * 6.0))
	draw_style_box(box, Rect2(-w * 0.5, -24, w, 42))
	Fx.text(self, font, Vector2(-w * 0.5, 5), text, 22, Color("2b2160"), HORIZONTAL_ALIGNMENT_CENTER, w, 0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
