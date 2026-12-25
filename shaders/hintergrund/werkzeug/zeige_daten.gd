extends SceneTree
func _initialize() -> void:
	var d: Dictionary = load("res://art/hintergrund/daten.tres").get_meta("daten")
	for k in d:
		var v = d[k]
		if v.has("hoehen"):
			var h: Array = v.hoehen
			print(k, " schritt=", v.schritt, " n=", h.size(), " min=", h.min(), " max=", h.max(), " oben=", v.oben, " unten=", v.unten)
		else:
			print(k, " ", v.keys(), " ", v.get("groesse"))
			if v.has("teile"):
				for t in v.teile:
					print("   ", t, " ", v.teile[t])
	quit()
