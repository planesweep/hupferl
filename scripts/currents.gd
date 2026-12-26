extends Node2D
## Wasserströmung (">" nach rechts, "<" nach links). Schiebt Spieler sanft in eine Richtung.
## Im Finale ist sie fließender Zuckerguss, der auch über Stufen nach unten läuft: eine Rutsche.

const T := 48

var cells: Array[Vector2i] = []


const STROEMUNG := preload("res://shaders/welt/stroemung.gdshader")


func _ready() -> void:
	z_index = 1
	# gezeichnet wird einmal; das Fließen macht shaders/welt/stroemung.gdshader
	var mat := ShaderMaterial.new()
	mat.shader = STROEMUNG
	mat.set_shader_parameter("guss", Game.main.theme_name == "finale")
	material = mat


## Richtung einer Zelle (1 rechts, -1 links, 0 keine Strömung). Lücken mitten in der Strömung
## (Münzen, Gegner) gehören sichtbar dazu.
func _richtung(alle: Dictionary, x: int, y: int) -> int:
	var k := Vector2i(x, y)
	if alle.has(k):
		return alle[k]
	var l: int = alle.get(Vector2i(x - 1, y), 0)
	var r: int = alle.get(Vector2i(x + 1, y), 0)
	if l != 0 and l == r:
		return l
	var o: int = alle.get(Vector2i(x, y - 1), 0)
	var u: int = alle.get(Vector2i(x, y + 1), 0)
	if o != 0 and o == u:
		return o
	return 0


func _draw() -> void:
	var alle := {}
	for c in cells:
		alle[c] = 1 if Game.main.cell(c.x, c.y) == ">" else -1
	# sichtbare Zellen: Strömung plus gefüllte Lücken
	var sicht := {}
	var x0 := 1 << 30
	var x1 := -(1 << 30)
	var y0 := 1 << 30
	var y1 := -(1 << 30)
	for c in cells:
		x0 = mini(x0, c.x)
		x1 = maxi(x1, c.x)
		y0 = mini(y0, c.y)
		y1 = maxi(y1, c.y)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := _richtung(alle, x, y)
			if d != 0:
				sicht[Vector2i(x, y)] = d
	for k in sicht:
		var d: int = sicht[k]
		var farbe := Color(1.0 if d > 0 else 0.0, 1.0 if sicht.has(k + Vector2i.UP) else 0.0,
				1.0 if sicht.has(k + Vector2i.DOWN) else 0.0, 1.0)
		# über eine Stufe herunter (nur der Zuckerguss malt das)
		if not sicht.has(k + Vector2i(-d, 0)) and sicht.has(k + Vector2i(-d, -1)):
			farbe.a -= 0.25
		if not sicht.has(k + Vector2i(d, 0)) and sicht.has(k + Vector2i(d, 1)):
			farbe.a -= 0.5
		var uv := Vector2(1.0 if sicht.has(k + Vector2i.LEFT) else 0.0, 1.0 if sicht.has(k + Vector2i.RIGHT) else 0.0)
		var r := Rect2(k.x * T, k.y * T, T, T)
		draw_primitive(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([farbe, farbe, farbe, farbe]), PackedVector2Array([uv, uv, uv, uv]))
