extends CanvasGroup
## Scheinwand ("%" im Level): sieht aus wie Boden, man kann aber hindurchlaufen. Steht jemand darin, wird sie durchsichtig.
## Was dahinter liegt, zeichnet das Level ganz normal; diese Wand liegt nur darüber.
## Welche Kacheln zu einer Wand gehören, sammelt main.gd (_baue_scheinwaende).

const TerrainChunk := preload("res://scripts/terrain_chunk.gd")
const T := 48

var zellen := {}            # Vector2i -> true

var _netz: ArrayMesh
var _bild: Node2D
var _da := 1.0
var _gefunden := false
static var _fuer := 0
static var _material: ShaderMaterial


func _ready() -> void:
	z_index = 6
	var m: Node = Game.main
	if _fuer != m.get_instance_id() or _material == null:
		_fuer = m.get_instance_id()
		_material = TerrainChunk._baue_material(m, true)
	_baue()
	_bild = Node2D.new()
	_bild.material = _material
	_bild.draw.connect(func() -> void: _bild.draw_mesh(_netz, null))
	add_child(_bild)


## Deckt die Wand und eine Kachel echten Boden ringsum ab, sonst sieht man die Nähte
func _baue() -> void:
	var m: Node = Game.main
	var alle := {}
	for z: Vector2i in zellen:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var k := z + Vector2i(dx, dy)
				if zellen.has(k) or m.cell(k.x, k.y) == "#" or dy == -1:
					alle[k] = true
	var punkte := PackedVector2Array()
	var idx := PackedInt32Array()
	for k: Vector2i in alle:
		var n := punkte.size()
		var a := Vector2(k) * T
		punkte.append_array([a, a + Vector2(T, 0), a + Vector2(T, T), a + Vector2(0, T)])
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punkte
	arrays[Mesh.ARRAY_INDEX] = idx
	_netz = ArrayMesh.new()
	_netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _physics_process(delta: float) -> void:
	var drin := false
	for p in Game.main.players:
		if p.is_alive() and zellen.has(Vector2i(floori(p.global_position.x / T), floori((p.global_position.y - 20.0) / T))):
			drin = true
	if drin and not _gefunden:
		_gefunden = true
		Sfx.play("kid", 1.6, -8.0)
	_da = move_toward(_da, 0.14 if drin else 1.0, delta * 4.0)
	self_modulate.a = _da
