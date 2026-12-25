extends RefCounted
## Umdrehen: Figuren drehen sich über vorgerechnete Bilder wirklich um die eigene Achse (rechts -> von vorne -> links).
## Das Studio rechnet dafür BILDER Ansichten von rechts nach links. Von links nach rechts laufen dieselben Bilder gespiegelt,
## deshalb kann der Kopf in beide Richtungen vorauseilen. "blick" läuft von 1 (rechts) nach -1 (links) und zurück.

const BILDER := 6
## Blickwinkel je Bild als Anteil des normalen Winkels (1 = wie beim Laufen, 0 = genau von vorne)
const ANTEIL := [0.82, 0.52, 0.18, -0.18, -0.52, -0.82]


## Fortschritt 0 ... 1 beim Drehen nach "ziel" (1 oder -1)
static func weit(blick: float, ziel: float) -> float:
	return clampf((1.0 + blick * signf(ziel)) * 0.5, 0.0, 1.0)


## Welches Drehbild? -1 = fertig gedreht, normale Bewegung zeigen
static func bild(blick: float, ziel: float) -> int:
	var w := weit(blick, ziel)
	return -1 if w >= 0.999 else mini(int(w * BILDER), BILDER - 1)


## Spiegelung des Bildes: beim Drehen gilt noch die Seite, von der die Figur kommt
static func seite(blick: float, ziel: float) -> float:
	var z := 1.0 if ziel >= 0.0 else -1.0
	return z if bild(blick, ziel) < 0 else -z


# ---------------------------------------------------------------- Für das Studio

static func mitte(i: int) -> float:
	return (i + 0.5) / BILDER


## Wo steht das Licht? 1 = links oben, -1 = rechts oben. Es wandert mit, damit nach dem Spiegeln nichts springt.
static func licht(i: int) -> float:
	return lerpf(1.0, -1.0, smoothstep(0.1, 0.9, mitte(i)))
