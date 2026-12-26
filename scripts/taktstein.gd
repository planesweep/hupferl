extends StaticBody2D
## Taktsteine ("1" und "2" im Level, nebeneinander ergeben sie ein Brett): Die rosa und die blauen sind immer abwechselnd da.
## Kurz vor dem Wechsel blinken sie dreimal und es tickt. Von unten durchspringbar, wie ein Brett.

const BILD := preload("res://art/figuren/zubehoer_taktstein.png")
const Effekte := preload("res://scripts/effekte.gd")
const T := 48.0
const FARBEN := [Color(1.0, 0.44, 0.70), Color(0.28, 0.74, 0.98)]
const WARNEN := 0.84        # so lange vorher blinkt es (dreimal)

var gruppe := 0             # 0 = "1" (rosa), 1 = "2" (blau)
var breite := 1             # Kacheln

var _an := true
var _auf := 1.0             # 1 = ganz da, 0 = nur noch Umriss
var _cs: CollisionShape2D
static var _tick := -1      # damit nicht jedes Brett tickt


## So lange ist eine Farbe da
static func dauer() -> float:
	return [3.4, 2.6, 2.3][Game.schwierigkeit]


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_cs = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(breite * T, 16)
	_cs.shape = r
	_cs.position = Vector2(0, 8)
	_cs.one_way_collision = true
	_cs.one_way_collision_margin = 12.0
	add_child(_cs)
	add_to_group("oneway")
	add_to_group("wechselhaft")   # hierhin setzt player.gd kein Kleinkind zurück
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_an = _dran()
	_auf = float(_an)
	_cs.disabled = not _an


func _dran() -> bool:
	return int(Game.main.takt_runde) % 2 == gruppe


## Sekunden bis zum nächsten Wechsel
func _rest() -> float:
	return (1.0 - fmod(Game.main.takt_runde, 1.0)) * dauer()


func _physics_process(delta: float) -> void:
	var an := _dran()
	var nah: bool = Game.main.is_near_view(global_position, breite * T)
	if an != _an:
		_an = an
		_cs.set_deferred("disabled", not an)
		if an and nah:
			Effekte.ring(get_parent(), global_position + Vector2(0, 24), Color(FARBEN[gruppe], 0.5), 30.0 + breite * 16.0, 0.3)
	var ruhig := _auf == float(an)
	_auf = move_toward(_auf, float(an), delta * 7.0)
	if not nah:
		return
	var rest := _rest()
	var schlag := int(Game.main.takt_runde) * 4 + (0 if rest > WARNEN else 3 - int(rest / WARNEN * 2.999))
	if schlag != _tick:
		_tick = schlag
		Sfx.play("bump" if schlag % 4 else "pop", 1.9 if schlag % 4 else 1.35, -15.0 if schlag % 4 else -11.0)
	# nur neu zeichnen, solange sich etwas ändert
	if not ruhig or rest < WARNEN + 0.1:
		queue_redraw()


func _draw() -> void:
	var rest := _rest()
	var farbe: Color = FARBEN[gruppe]
	if _an and rest < WARNEN and fmod(rest, WARNEN / 3.0) < WARNEN / 6.0:
		farbe = farbe.lerp(Color(1.5, 1.5, 1.5), 0.6)
	for i in breite:
		var m := Vector2((i - (breite - 1) * 0.5) * T, T * 0.5)
		if _auf > 0.02:
			var g := T * 1.08 * (0.55 + 0.45 * _auf)
			draw_texture_rect(BILD, Rect2(m - Vector2(g, g) * 0.5, Vector2(g, g)), false, Color(farbe, _auf))
		if _auf < 0.98:
			# Umriss zeigt, wo er gleich wieder auftaucht
			var a := (1.0 - _auf) * (0.75 if not _an and rest < WARNEN else 0.42)
			for k in 4:
				for s in 2:
					var w := k * PI * 0.5
					var p := Vector2(-18.0 + s * 21.0, -20.0).rotated(w)
					draw_line(m + p, m + p + Vector2(14.0, 0).rotated(w), Color(farbe.lightened(0.25), a), 3.5, true)
