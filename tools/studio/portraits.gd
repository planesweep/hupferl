extends SceneTree
## Schneidet aus den fertigen Endgegner-Bögen runde Porträts für die Weltkarte (art/figuren/portraits.png).
##   godot --headless --path . --script res://tools/studio/portraits.gd

const FigurAnim := preload("res://scripts/figur_anim.gd")
const GROESSE := 256
## Reihenfolge = Spalte auf dem Bild. Werte: Bewegung, Bildnummer, Mitte x und y, Ausschnitt (Studio-Einheiten)
const WAHL := [
	["grumpel", "stehen", 0, 0.12, 1.00, 2.35], ["frost", "stehen", 0, 0.12, 1.00, 2.35], ["vogel", "fliegen", 9, 0.22, 1.42, 1.95],
	["vulkan", "stehen", 0, 0.12, 1.10, 2.60], ["krake", "schwimmen", 0, 0.12, 1.42, 2.15], ["drache", "fliegen", 9, 0.42, 2.20, 1.60],
	["papa", "schweben", 0, 0.05, 1.12, 2.30],
]


func _initialize() -> void:
	var aus := Image.create_empty(GROESSE * WAHL.size(), GROESSE, false, Image.FORMAT_RGBA8)
	for k in WAHL.size():
		var w: Array = WAHL[k]
		var d: Dictionary = FigurAnim.BOSS[w[0]]
		var bogen := Image.load_from_file(ProjectSettings.globalize_path("res://art/figuren/boss_%s.png" % w[0]))
		var z: Vector2i = d.zelle
		var n: int = d.anim[w[1]].start + w[2]
		var px: float = z.y / float(d.hoehe)
		var mitte := Vector2((n % int(d.spalten) + 0.5) * z.x + w[3] * px, (n / int(d.spalten) + 0.5) * z.y - (w[4] - float(d.mitte)) * px)
		var kante := int(w[5] * px)
		var teil := Image.create_empty(kante, kante, false, Image.FORMAT_RGBA8)
		var zelle := Rect2i(Vector2i((n % int(d.spalten)) * z.x, (n / int(d.spalten)) * z.y), z)
		var wunsch := Rect2i(Vector2i(mitte) - Vector2i(kante, kante) / 2, Vector2i(kante, kante))
		var quelle := wunsch.intersection(zelle)
		teil.blit_rect(bogen, quelle, quelle.position - wunsch.position)
		teil.resize(GROESSE, GROESSE, Image.INTERPOLATE_LANCZOS)
		for y in GROESSE:
			for x in GROESSE:
				var r := Vector2(x + 0.5 - GROESSE * 0.5, y + 0.5 - GROESSE * 0.5).length()
				var c := teil.get_pixel(x, y)
				c.a *= clampf(GROESSE * 0.5 - 1.0 - r, 0.0, 1.0)
				teil.set_pixel(x, y, c)
		aus.blit_rect(teil, Rect2i(0, 0, GROESSE, GROESSE), Vector2i(k * GROESSE, 0))
	aus.save_png("res://art/figuren/portraits.png")
	print("[studio] portraits fertig")
	quit()
