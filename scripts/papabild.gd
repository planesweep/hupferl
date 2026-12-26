extends Node2D
## Papas Bild an der Schlosswand ("&" im Level): Die Augen schauen dem nächsten Spieler nach. Pupst jemand davor, kneift er die Augen zu.

const RAHMEN := preload("res://art/figuren/zubehoer_rahmen.png")
const BILD := preload("res://art/figuren/zubehoer_papabild.png")
const HOCH := 190.0

var _t := 0.0
var _blick := 4.0
var _igitt := 0.0
var _gelacht := false


func _ready() -> void:
	add_to_group("bilder")
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func riecht() -> void:
	if _igitt <= 0.0:
		Sfx.papa("autsch", "boing", 1.0, -5.0)
	_igitt = 1.6


func _process(delta: float) -> void:
	if not Game.main.is_near_view(global_position, 160.0):
		return
	_t += delta
	_igitt = maxf(0.0, _igitt - delta)
	var p: Node2D = Game.main.nearest_alive_player(global_position)
	if p:
		var dx := (p.global_position.x - global_position.x) / 330.0
		_blick = lerpf(_blick, clampf(4.0 + dx * 4.0, 0.0, 8.0), 1.0 - exp(-7.0 * delta))
		if not _gelacht and absf(dx) < 0.25:
			_gelacht = true
			Sfx.papa("hihi", "", 1.0, -6.0)
	queue_redraw()


func _draw() -> void:
	var gr := Vector2(HOCH * RAHMEN.get_size().x / RAHMEN.get_size().y, HOCH)
	draw_texture_rect(RAHMEN, Rect2(-gr * 0.5, gr), false)
	var bild := roundi(_blick)
	if _igitt > 0.0:
		bild = 10
	elif _gelacht and fmod(_t, 6.0) < 0.9:
		bild = 9
	var zelle := Vector2(BILD.get_size().x / 6.0, BILD.get_size().y / 2.0)
	var ph := HOCH * 0.70
	var pb := ph * zelle.x / zelle.y
	draw_texture_rect_region(BILD, Rect2(-pb * 0.5, -ph * 0.5 + 6.0, pb, ph), Rect2(Vector2(bild % 6, bild / 6) * zelle, zelle))
