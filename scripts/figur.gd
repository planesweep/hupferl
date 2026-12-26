extends Node2D
## Spielt die Bilder einer Spielfigur aus dem Studio ab (art/figuren/). Ursprung an den Füßen, Blick nach rechts.
## Nummer 0 bis 3 = Spielfiguren, ab 4 = Bewohner in der Reihenfolge von FigurAnim.BEWOHNER_NAMEN

const FigurAnim := preload("res://scripts/figur_anim.gd")
const FigurShader := preload("res://shaders/figuren/figur.gdshader")
const EINHEIT := 30.0     # Spielpixel je Studio-Einheit bei normaler Größe

var slot := 0
var bild: Sprite2D
var mat: ShaderMaterial
var anim := "stehen"
var zeit := 0.0           # läuft in Bildern
var plan: Dictionary = FigurAnim.HELD


func _init(s: int = 0) -> void:
	slot = clampi(s, 0, 3 + FigurAnim.BEWOHNER_NAMEN.size())
	var name_: String = FigurAnim.HELD_NAMEN[slot] if slot < 4 else FigurAnim.BEWOHNER_NAMEN[slot - 4]
	var bilder := FigurAnim.HELD_BILDER
	var hoehe := FigurAnim.HELD_HOEHE
	var mitte := FigurAnim.HELD_MITTE
	if slot >= 4:
		plan = FigurAnim.bewohner_plan(name_)
		bilder = FigurAnim.bilderzahl(plan)
		var d := FigurAnim.bewohner_form(name_)
		hoehe = d.hoehe
		mitte = d.mitte
	bild = Sprite2D.new()
	bild.texture = FigurAnim.bogen(name_)
	bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bild.hframes = FigurAnim.HELD_SPALTEN
	bild.vframes = ceili(bilder / float(FigurAnim.HELD_SPALTEN))
	var seite := hoehe * EINHEIT
	bild.scale = Vector2.ONE * seite / FigurAnim.bildhoehe(bild.texture, FigurAnim.HELD_SPALTEN, bilder)
	bild.position = Vector2(0, -mitte * EINHEIT + 1.0)
	mat = ShaderMaterial.new()
	mat.shader = FigurShader
	mat.set_shader_parameter("tuch", FigurAnim.bogen(name_ + "_tuch"))
	bild.material = mat
	add_child(bild)


func tuchfarbe(c: Color) -> void:
	mat.set_shader_parameter("tuchfarbe", c)


## Bewegung wählen. Beim Wechsel beginnt sie von vorn, außer zwischen Gehen und Rennen.
func spiele(name_: String) -> void:
	if name_ == anim:
		return
	var weiter: bool = anim in ["gehen", "rennen"] and name_ in ["gehen", "rennen"]
	if weiter:
		zeit = zeit / float(plan[anim].n) * float(plan[name_].n)
	else:
		zeit = 0.0
	anim = name_


## Schritt weiter um "bilder" Bilder; gibt true zurück, wenn die Bewegung einmal durch ist
func weiter(bilder: float) -> bool:
	var n: int = plan[anim].n
	zeit += bilder
	var durch := zeit >= n
	zeit = fposmod(zeit, float(n))
	zeige(int(zeit))
	return durch


func zeige(i: int) -> void:
	bild.frame = plan[anim].start + clampi(i, 0, plan[anim].n - 1)
