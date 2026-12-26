extends Node2D
## Hängezapfen ("v" im Level, die Kachel direkt unter Decke, Brett oder Block): Läuft jemand darunter durch, zittert er
## und fällt herunter. Er trifft auch Gegner. Nach ein paar Sekunden wächst ein neuer.
## Je Welt anders: Eichel, Eiszapfen, Koralle, Hagelkorn, Lavastein, Kristall, Kirsche.

const Effekte := preload("res://scripts/effekte.gd")
const BILD := preload("res://art/figuren/zubehoer_zapfen.png")
const WELTEN := ["wiese", "schnee", "wasser", "wolken", "vulkan", "drache", "finale"]
const SPLITTER := [Color("d09a48"), Color("c8f0ff"), Color("f49a84"), Color("ffffff"), Color("6a5058"), Color("d08aff"), Color("ff5a78")]
const HOCH := 58.0          # so lang ist er im Spiel (Pixel)
const NACHWACHSEN := 3.2

var _state := "haengt"      # haengt, zittert, faellt, weg, waechst
var _zeit := 0.0
var _t := 0.0
var _v := 0.0
var _heim := Vector2.ZERO
var _welt := 0
var _tiefer := 0.0          # so weit reicht die freie Luft darunter


func _ready() -> void:
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_welt = maxi(0, WELTEN.find(Game.main.theme_name))
	_t = randf() * 6.0
	(func() -> void:
		_heim = global_position
		_tiefer = _boden_darunter()).call_deferred()
	if Game.main.dunkel > 0.0:
		add_to_group("licht")   # glimmt, damit man ihn in dunklen Höhlen kommen sieht


## Oberkante des ersten Bodens, Bretts oder Blocks unter dem Zapfen
func _boden_darunter() -> float:
	var m: Node = Game.main
	var x := floori(_heim.x / m.T)
	for y in range(floori(_heim.y / m.T) + 1, m.rows):
		if m.cell(x, y) in ["#", "=", "B"] or m.BLOCK_ITEMS.has(m.cell(x, y)):
			return y * m.T
	return m.level_size.y


func licht_radius() -> float:
	return 0.0 if _state == "weg" else 62.0


func _warnt() -> float:
	return [0.75, 0.52, 0.36][Game.schwierigkeit]


func _physics_process(delta: float) -> void:
	_t += delta
	_zeit += delta
	match _state:
		"haengt":
			for p in Game.main.players:
				var d: Vector2 = p.global_position - _heim
				if p.is_normal() and absf(d.x) < 50.0 + absf(p.velocity.x) * 0.12 and d.y > 20.0 and p.global_position.y < _tiefer + 12.0:
					_wechsel("zittert")
					Sfx.play("break", 1.8, -14.0)
					break
			return
		"zittert":
			if _zeit > _warnt():
				_wechsel("faellt")
				_v = 60.0
		"faellt":
			_v = minf(_v + (1500.0 if not Game.main.underwater else 420.0) * delta, 820.0 if not Game.main.underwater else 260.0)
			global_position.y += _v * delta
			_trifft()
			var spitze := global_position + Vector2(0, HOCH)
			if spitze.y >= _tiefer or Game.main.is_solid_at(spitze) or Game.main.is_lava_at(spitze) or spitze.y > Game.main.level_size.y + 90.0:
				_zerspringt()
		"weg":
			if _zeit > NACHWACHSEN:
				_wechsel("waechst")
				global_position = _heim
		"waechst":
			if _zeit > 0.6:
				_wechsel("haengt")
	if _state != "weg" or _zeit < 0.1:
		queue_redraw()


func _trifft() -> void:
	var ich := Rect2(global_position + Vector2(-15, 4), Vector2(30, HOCH - 8.0))
	for p in Game.main.players:
		var s: Vector2 = p.body_size()
		if p.is_normal() and ich.intersects(Rect2(p.global_position + Vector2(-s.x * 0.5, -s.y), s)):
			p.hurt()
			_zerspringt()
			return
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_defeated() and ich.grow(12.0).has_point(e.global_position + Vector2(0, -14)):
			e.defeat()


func _zerspringt() -> void:
	if _state != "faellt":
		return
	_wechsel("weg")
	var p := global_position + Vector2(0, HOCH - 6.0)
	if Game.main.is_near_view(p, 60.0):
		Sfx.play("break", 1.5, -7.0)
		Effekte.teilchen(get_parent(), p, SPLITTER[_welt], {"bild": "blatt", "n": 10, "tempo": 260.0, "groesse": 16.0, "zeit": 0.6, "schwere": 900.0, "dreh": 500.0, "ende": 0.5})
		Effekte.staub(get_parent(), p, 0.5)


func _wechsel(s: String) -> void:
	_state = s
	_zeit = 0.0


func _draw() -> void:
	if _state == "weg":
		return
	var auf := 1.0 if _state != "waechst" else clampf(_zeit / 0.6, 0.05, 1.0)
	var z := sin(_t * 60.0) * 0.10 if _state == "zittert" else sin(_t * 1.6) * 0.015
	var h := HOCH * 2.2 / 1.78
	var b := h * 0.75
	draw_set_transform(Vector2(0, -2), z, Vector2(auf, auf))
	draw_texture_rect_region(BILD, Rect2(-b * 0.5, -h * 0.09, b, h), Rect2(_welt * 192, 0, 192, 256))
	draw_set_transform_matrix(Transform2D.IDENTITY)
