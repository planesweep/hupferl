extends RefCounted
## Der Weg über die Weltkarte: ein Punkt je Level (Bildpunkte bei 1280x720), dazwischen eine weiche Kurve.
## Wird vom Spiel (map.gd) und vom Karten-Studio (tools/studio/karte.gd) benutzt. Nach Änderungen die Karte neu rechnen!

const PUNKTE: Array[Vector2] = [
	Vector2(105, 548), Vector2(232, 506), Vector2(362, 552), Vector2(495, 508),             # Wiese
	Vector2(645, 550), Vector2(778, 506), Vector2(912, 552), Vector2(1050, 508),            # Schnee
	Vector2(1168, 400), Vector2(1034, 356), Vector2(900, 402), Vector2(765, 358),           # Wasser
	Vector2(622, 400), Vector2(490, 356), Vector2(356, 402), Vector2(212, 360),             # Wolken
	Vector2(104, 244), Vector2(226, 200), Vector2(346, 246), Vector2(466, 202),             # Vulkan
	Vector2(590, 246), Vector2(694, 202), Vector2(798, 246), Vector2(902, 202), Vector2(1008, 244),   # Drache
	Vector2(1158, 196),                                                                     # Finale
]
## Schild mit dem Namen der Welt (Mitte)
const SCHILDER: Array[Vector2] = [Vector2(134, 604), Vector2(660, 600), Vector2(893, 317), Vector2(318, 320), Vector2(287, 124), Vector2(632, 293), Vector2(1168, 262)]


## Punkt auf der Kurve, s = 0 ... PUNKTE.size() - 1
static func punkt(s: float) -> Vector2:
	var n := PUNKTE.size()
	s = clampf(s, 0.0, n - 1.0)
	var i := mini(int(s), n - 2)
	var a := PUNKTE[maxi(i - 1, 0)]
	var d := PUNKTE[mini(i + 2, n - 1)]
	return PUNKTE[i].cubic_interpolate(PUNKTE[i + 1], a, d, s - i)
