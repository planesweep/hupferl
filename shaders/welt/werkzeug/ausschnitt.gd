extends SceneTree
## Werkzeug (Bereich welt): schneidet aus einem Bild einen Ausschnitt und vergrößert ihn optional.
## godot --headless --path . --script res://shaders/welt/werkzeug/ausschnitt.gd -- ein.png aus.png x y w h [faktor]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	var r := Rect2i(int(a[2]), int(a[3]), int(a[4]), int(a[5]))
	var aus := img.get_region(r)
	if a.size() > 6:
		var f := float(a[6])
		aus.resize(int(r.size.x * f), int(r.size.y * f), Image.INTERPOLATE_NEAREST if f >= 2.0 else Image.INTERPOLATE_LANCZOS)
	aus.save_png(a[1])
	quit()
