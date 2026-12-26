extends ColorRect
## Dunkle Höhle ("; dunkel=0.9" im Level-Kopf): hell ist es nur um die Figuren, um Bewohner und um alles in der Gruppe "licht"
## (Sternmünzen, Fahnen, Zapfen, Riesenkugel ...). Diese Knoten können licht_radius() haben, sonst gelten 120 Pixel.
## Sind es zu viele auf einmal, zählen die nächsten bei den Figuren.

const LICHTER := 14
const RADIUS := 215.0       # Laterne einer Figur
const DUNKEL := preload("res://shaders/welt/dunkelheit.gdshader")

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	material = ShaderMaterial.new()
	material.shader = DUNKEL
	material.set_shader_parameter("staerke", Game.main.dunkel)


func _process(delta: float) -> void:
	_t += delta
	var m: Node = Game.main
	var xf := get_viewport().get_canvas_transform()
	var zoom := xf.get_scale().x
	var lichter := PackedVector3Array()
	for p in m.players:
		var r := RADIUS + (70.0 if p.star_time > 0.0 or p.form == "feuer" else 0.0) + sin(_t * 5.0 + p.slot) * 4.0
		var o: Vector2 = xf * (p.global_position + Vector2(0, -26))
		lichter.append(Vector3(o.x, o.y, r * zoom))
	var mehr := []
	for n in get_tree().get_nodes_in_group("licht") + get_tree().get_nodes_in_group("bewohner"):
		var radius: float = n.licht_radius() if n.has_method("licht_radius") else 120.0
		if radius > 1.0 and m.is_near_view(n.global_position, radius):
			var o: Vector2 = xf * (n.global_position + Vector2(0, -20))
			mehr.append(Vector3(o.x, o.y, radius * zoom))
	if lichter.size() + mehr.size() > LICHTER and not lichter.is_empty():
		var hier := Vector2(lichter[0].x, lichter[0].y)
		mehr.sort_custom(func(a: Vector3, b: Vector3) -> bool: return hier.distance_squared_to(Vector2(a.x, a.y)) < hier.distance_squared_to(Vector2(b.x, b.y)))
	for l: Vector3 in mehr.slice(0, LICHTER - lichter.size()):
		lichter.append(l)
	var n := lichter.size()
	lichter.resize(LICHTER)
	material.set_shader_parameter("lichter", lichter)
	material.set_shader_parameter("anzahl", n)
	material.set_shader_parameter("groesse", size)
	# nach dem Sieg geht das Licht an
	material.set_shader_parameter("staerke", move_toward(material.get_shader_parameter("staerke"), 0.0 if m.completing else m.dunkel, delta))
