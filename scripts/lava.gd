extends Node2D
## Lava ("L" im Level). Wer hineinfällt, verliert ein Leben (Kleinkind-Modus: zurück auf sicheren Boden).
## Gezeichnet wird ein einziges Netz, einmal. Fließen, Blasen und Schein macht shaders/welt/lava.gdshader.

const T := 48
const SCHATTIERER := preload("res://shaders/welt/lava.gdshader")
const HOCH := 116.0      # so weit reicht der Schein über die Oberfläche
const SEITE := 64.0      # und so weit neben das Becken

var cells: Array[Vector2i] = []
var _netz: ArrayMesh


func _ready() -> void:
	z_index = 4
	material = ShaderMaterial.new()
	material.shader = SCHATTIERER
	material.set_shader_parameter("stimmung", Game.main.mood)
	_netz = _baue_netz()


func _draw() -> void:
	if _netz:
		draw_mesh(_netz, null)


## Je Becken (zusammenhängende Oberfläche auf einer Höhe) Rechtecke mit UV.x = Abstand zum Beckenrand
## und UV.y = Tiefe. In der Mitte geteilt, damit der Abstand beidseitig stimmt.
func _baue_netz() -> ArrayMesh:
	var da := {}
	for c in cells:
		da[c] = true
	var punkte := PackedVector2Array()
	var uv := PackedVector2Array()
	for c in cells:
		if da.has(c + Vector2i.UP):
			continue
		# nur am linken Ende eines Beckens anfangen
		var links := c + Vector2i.LEFT
		if da.has(links) and not da.has(links + Vector2i.UP):
			continue
		var n := 1
		while da.has(c + Vector2i(n, 0)) and not da.has(c + Vector2i(n, -1)):
			n += 1
		var breite := float(n * T)
		var oben := float(c.y * T)
		var x0 := float(c.x * T)
		for i in n * 2:
			# halbe Kacheln: die Mitte des Beckens liegt immer auf einer Grenze
			var a := i * T * 0.5
			var b := a + T * 0.5
			var tief := 1
			while da.has(c + Vector2i(i / 2, tief)):
				tief += 1
			_viereck(punkte, uv, Rect2(x0 + a, oben - HOCH, b - a, HOCH + tief * T),
					minf(a, breite - a), minf(b, breite - b), oben)
		# Schein neben dem Becken
		_viereck(punkte, uv, Rect2(x0 - SEITE, oben - HOCH, SEITE, HOCH + T), -SEITE, 0.0, oben)
		_viereck(punkte, uv, Rect2(x0 + breite, oben - HOCH, SEITE, HOCH + T), 0.0, -SEITE, oben)
	if punkte.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punkte
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return netz


func _viereck(punkte: PackedVector2Array, uv: PackedVector2Array, r: Rect2, u0: float, u1: float, oben: float) -> void:
	var a := r.position
	var e := r.end
	var v0 := a.y - oben
	var v1 := e.y - oben
	punkte.append_array([a, Vector2(e.x, a.y), e, a, e, Vector2(a.x, e.y)])
	uv.append_array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1)])
