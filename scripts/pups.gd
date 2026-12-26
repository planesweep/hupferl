extends RefCounted
## Alles rund ums Pupsen: grüne Wölkchen und was die Leute drumherum davon halten. Die Geräusche spielt Sfx.pups().

const Effekte := preload("res://scripts/effekte.gd")

const GRUEN := [Color("c4d62e"), Color("e4ee6e"), Color("9fb322")]


## Stinkwolke. richtung = wohin sie bläst, kraft 0.3 = Pups, 1 = Riesenpups
static func wolke(parent: Node, pos: Vector2, richtung: Vector2, kraft: float = 0.6) -> void:
	var weg := richtung.normalized()
	Effekte.teilchen(parent, pos, Color(1, 1, 1, 0.9), {"n": roundi(4.0 + 12.0 * kraft), "tempo": 90.0 + 170.0 * kraft, "groesse": 16.0 + 22.0 * kraft,
			"zeit": 0.6 + 0.6 * kraft, "schwere": -40.0, "bremse": 170.0, "richtung": weg, "faecher": 34.0, "flaeche": 5.0 + 6.0 * kraft, "ende": 1.1,
			"farben": GRUEN})
	if Game.main and Game.main.underwater:
		Effekte.teilchen(parent, pos, Color(0.8, 1.0, 0.6, 0.9), {"bild": "blase", "n": roundi(6.0 + 8.0 * kraft), "tempo": 120.0, "groesse": 14.0,
				"zeit": 1.1, "schwere": -220.0, "richtung": weg, "faecher": 50.0, "ende": 1.0})


## Wer in der Nähe steht, riecht es: Gegner laufen weg, Bewohner lachen, Mitspieler verziehen das Gesicht
static func riechen(pos: Vector2, wer: Node, weit: float = 130.0) -> void:
	var baum: SceneTree = Game.main.get_tree()
	baum.call_group("pupszeugen", "gepupst", wer)   # Geheimräume und versteckte Witze
	for e in baum.get_nodes_in_group("enemies"):
		if not e.is_defeated() and e.global_position.distance_to(pos) < weit:
			e.igitt(pos)
	for k in baum.get_nodes_in_group("kerzen"):
		if absf(k.global_position.x - pos.x) < weit and absf(k.global_position.y - pos.y) < weit:
			k.riecht()
	for k in baum.get_nodes_in_group("bilder"):
		if k.global_position.distance_to(pos) < weit * 1.9:
			k.riecht()
	for b in baum.get_nodes_in_group("bewohner"):
		if b.global_position.distance_to(pos) < weit * 1.8:
			b.riecht()
	for b in baum.get_nodes_in_group("boss"):
		if absf(b.global_position.x - pos.x) < weit * 1.4 and absf(b.global_position.y - pos.y) < weit:
			b.riecht()
	for p in Game.main.players:
		if p.visual._spass == "pups":
			continue   # drückt gerade selbst, sonst käme sein Pups nie heraus
		if p != wer and p.is_normal() and p.is_on_floor() and absf(p.velocity.x) < 30.0 and p.global_position.distance_to(pos) < weit * 0.8:
			p.visual.aua()
