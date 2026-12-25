extends SceneTree
## Halb so große Bögen für Fire TV (art/klein). Viele Sticks schaffen nur Bilder bis 4096 Pixel und haben wenig Speicher.
## Nach jeder Änderung an Figuren oder Endgegnern neu laufen lassen:
##   godot --headless --path . --script res://tools/studio/klein.gd

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/klein"))
	var n := 0
	for f in DirAccess.get_files_at("res://art/figuren"):
		if not f.ends_with(".png") or f.begins_with("zubehoer") or f.begins_with("portraits"):
			continue
		var bild := Image.load_from_file(ProjectSettings.globalize_path("res://art/figuren/" + f))
		if bild.get_format() == Image.FORMAT_RGBA8:
			bild.fix_alpha_edges()
		bild.resize(bild.get_width() / 2, bild.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		bild.save_png("res://art/klein/" + f)
		n += 1
	print("[studio] %d kleine Bögen fertig" % n)
	quit()
