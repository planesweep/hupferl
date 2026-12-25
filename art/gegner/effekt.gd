extends RefCounted
## Helfer für leuchtende Effekte (Flammen, Blasen, Tropfen): ein rechteckiges Feld mit einem Shader aus diesem Ordner.
## Gleiche Effekte teilen sich ein Material, damit nichts doppelt übersetzt wird.

const ORDNER := "res://art/gegner/"

static var _weiss: ImageTexture
static var _materialien := {}


## Feld der Größe "groesse" (Spielpixel), Mitte bei "mitte". "werte" sind Shader-Einstellungen.
static func feld(shader: String, groesse: Vector2, mitte := Vector2.ZERO, werte := {}, eigenes := false) -> Sprite2D:
	if _weiss == null:
		var img := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_weiss = ImageTexture.create_from_image(img)
	var s := Sprite2D.new()
	s.texture = _weiss
	s.scale = groesse / 4.0
	s.position = mitte
	s.material = material(shader, werte, eigenes)
	return s


static func material(shader: String, werte := {}, eigenes := false) -> ShaderMaterial:
	var name := shader + str(werte)
	if not eigenes and _materialien.has(name):
		return _materialien[name]
	var m := ShaderMaterial.new()
	m.shader = load(ORDNER + shader + ".gdshader")
	for w in werte:
		m.set_shader_parameter(w, werte[w])
	if not eigenes:
		_materialien[name] = m
	return m


## Feuerball mit Schweif: Ursprung im Kopf des Feuerballs, Flugrichtung = +x. "radius" ist der Kopfradius.
static func feuer(radius: float, schweif := 3.6, hell := 1.0) -> Node2D:
	var n := Node2D.new()
	n.add_child(feld("feuer", Vector2(6.4, 3.6) * radius, Vector2(-1.4, 0.0) * radius, {"schweif": schweif, "hell": hell}))
	return n
