extends SceneTree
## Übersetzt alle Shader unter res://shaders/hintergrund/ (Fehler erscheinen direkt nach dem Namen).
## godot --headless --path . --script res://shaders/hintergrund/werkzeug/pruefen.gd


func _initialize() -> void:
	var pfade := _suche("res://shaders/hintergrund")
	for pfad in pfade:
		print("übersetze ", pfad)
		var sh := load(pfad) as Shader
		sh.get_shader_uniform_list()
	print("geprüft: %d Shader" % pfade.size())
	quit(0)


func _suche(ordner: String) -> PackedStringArray:
	var gefunden := PackedStringArray()
	for datei in DirAccess.get_files_at(ordner):
		if datei.get_extension() == "gdshader":
			gefunden.append(ordner.path_join(datei))
	for unter in DirAccess.get_directories_at(ordner):
		gefunden.append_array(_suche(ordner.path_join(unter)))
	return gefunden
