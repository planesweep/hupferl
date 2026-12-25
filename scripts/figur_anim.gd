extends RefCounted
## Aufteilung der vorberechneten Bilder: welche Bewegung liegt wo auf dem Bogen, wie viele Bilder, wie schnell.
## Wird vom Studio (tools/studio) beim Berechnen und vom Spiel beim Abspielen benutzt.

## Bogen laden: "leo", "boss_papa" ... Fire TV bekommt die halb so großen aus art/klein ("-- --leicht" probiert es am PC)
static func bogen(name: String) -> Texture2D:
	var klein := "res://art/klein/%s.png" % name
	if (OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--leicht")) and ResourceLoader.exists(klein):
		return load(klein)
	return load("res://art/figuren/%s.png" % name)


## So hoch ist ein einzelnes Bild auf dem Bogen (Pixel)
static func bildhoehe(tex: Texture2D, spalten: int, bilder: int) -> float:
	return tex.get_height() / float(ceili(bilder / float(spalten)))


## Spieler: "n" Bilder, "fps" Bilder je Sekunde, "start" = erstes Bild auf dem Bogen
const HELD := {
	"stehen": {"start": 0, "n": 12, "fps": 9.0},
	"blinzeln": {"start": 12, "n": 12, "fps": 14.0},
	"gehen": {"start": 24, "n": 12, "fps": 18.0},
	"rennen": {"start": 36, "n": 10, "fps": 20.0},
	"sprung": {"start": 46, "n": 5, "fps": 12.0},
	"landen": {"start": 51, "n": 2, "fps": 16.0},
	"schwimmen": {"start": 53, "n": 10, "fps": 12.0},
	"tanzen": {"start": 63, "n": 16, "fps": 14.0},
	"wurf": {"start": 79, "n": 3, "fps": 18.0},
	"schweben": {"start": 82, "n": 8, "fps": 6.0},
	"winken": {"start": 90, "n": 12, "fps": 15.0},
	"gag": {"start": 102, "n": 24, "fps": 10.0},
	"aua": {"start": 126, "n": 6, "fps": 12.0},
	"klatsch": {"start": 132, "n": 5, "fps": 14.0},
	"platt": {"start": 137, "n": 3, "fps": 8.0},
	# Umdrehen von rechts nach links (scripts/drehung.gd): im Gehen, Rennen, Springen, Schwimmen, Fliegen
	"drehen": {"start": 140, "n": 6, "fps": 1.0},
	"drehen_lauf": {"start": 146, "n": 6, "fps": 1.0},
	"drehen_luft": {"start": 152, "n": 6, "fps": 1.0},
	"drehen_wasser": {"start": 158, "n": 6, "fps": 1.0},
	"drehen_flug": {"start": 164, "n": 6, "fps": 1.0},
	"pups": {"start": 170, "n": 10, "fps": 11.0},
}
const HELD_BILDER := 180
const HELD_SPALTEN := 10
const HELD_ZELLE := 384          # Pixel je Bild
const HELD_HOEHE := 2.95         # so viele Studio-Einheiten ist ein Bild hoch
const HELD_MITTE := 1.21         # Bildmitte über den Füßen (Studio-Einheiten)
const HELD_NAMEN := ["leo", "panti", "pandi", "wuffi"]

## Freundliche Bewohner: gleiche Bewegungen wie die Spieler, aber nur die, die sie brauchen
const BEWOHNER := {
	"stehen": {"start": 0, "n": 12, "fps": 9.0},
	"blinzeln": {"start": 12, "n": 12, "fps": 14.0},
	"winken": {"start": 24, "n": 12, "fps": 15.0},
	"tanzen": {"start": 36, "n": 16, "fps": 14.0},
	"pups": {"start": 52, "n": 10, "fps": 11.0},
	"drehen": {"start": 62, "n": 6, "fps": 1.0},
}
const BEWOHNER_BILDER := 68
const BEWOHNER_NAMEN := ["bewohner_hase", "bewohner_maus"]

const _GRUMPEL := {
	"stehen": {"start": 0, "n": 10, "fps": 9.0},
	"gehen": {"start": 10, "n": 12, "fps": 14.0},
	"sprung": {"start": 22, "n": 4, "fps": 10.0},
	"schwindel": {"start": 26, "n": 10, "fps": 10.0},
	"wurf": {"start": 36, "n": 6, "fps": 10.0},
	"drehen": {"start": 42, "n": 6, "fps": 1.0},
}

## Endgegner. "zelle" = Pixel je Bild, "hoehe" und "mitte" in Studio-Einheiten, "einheit" = Spielpixel je Studio-Einheit,
## "yaw" = Blickwinkel, "form" und "art" = Shader im Studio
const BOSS := {
	"grumpel": {"form": "boss_grumpel", "art": 1, "zelle": Vector2i(640, 640), "hoehe": 3.6, "mitte": 1.42, "einheit": 50.0,
		"yaw": 0.50, "spalten": 7, "bilder": 48, "anim": _GRUMPEL},
	"frost": {"form": "boss_grumpel", "art": 2, "zelle": Vector2i(640, 640), "hoehe": 3.6, "mitte": 1.42, "einheit": 50.0,
		"yaw": 0.50, "spalten": 7, "bilder": 48, "anim": _GRUMPEL},
	"vulkan": {"form": "boss_grumpel", "art": 4, "zelle": Vector2i(704, 704), "hoehe": 3.8, "mitte": 1.55, "einheit": 56.0,
		"yaw": 0.50, "spalten": 7, "bilder": 48, "anim": _GRUMPEL},
	"vogel": {"form": "boss_vogel", "art": 3, "zelle": Vector2i(1040, 880), "hoehe": 4.0, "mitte": 1.55, "einheit": 44.0,
		"yaw": 0.55, "spalten": 6, "bilder": 32, "anim": {
			"fliegen": {"start": 0, "n": 12, "fps": 18.0},
			"sturz": {"start": 12, "n": 4, "fps": 14.0},
			"schwindel": {"start": 16, "n": 10, "fps": 10.0},
			"drehen": {"start": 26, "n": 6, "fps": 1.0},
		}},
	"krake": {"form": "boss_krake", "art": 5, "zelle": Vector2i(800, 720), "hoehe": 3.2, "mitte": 1.30, "einheit": 45.0,
		"yaw": 0.40, "spalten": 6, "bilder": 34, "anim": {
			"schwimmen": {"start": 0, "n": 12, "fps": 11.0},
			"spritzen": {"start": 12, "n": 6, "fps": 12.0},
			"schwindel": {"start": 18, "n": 10, "fps": 9.0},
			"drehen": {"start": 28, "n": 6, "fps": 1.0},
		}},
	"drache": {"form": "boss_drache", "art": 6, "zelle": Vector2i(1200, 960), "hoehe": 4.0, "mitte": 1.55, "einheit": 76.0,
		"yaw": 0.58, "spalten": 6, "bilder": 38, "anim": {
			"fliegen": {"start": 0, "n": 12, "fps": 14.0},
			"feuer": {"start": 12, "n": 6, "fps": 10.0},
			"sturz": {"start": 18, "n": 4, "fps": 12.0},
			"schwindel": {"start": 22, "n": 10, "fps": 9.0},
			"drehen": {"start": 32, "n": 6, "fps": 1.0},
		}},
	"papa_hand": {"form": "boss_hand", "art": 8, "zelle": Vector2i(256, 256), "hoehe": 1.7, "mitte": 0.45, "einheit": 40.0,
		"yaw": 0.0, "spalten": 1, "bilder": 1, "anim": {"winken": {"start": 0, "n": 1, "fps": 1.0}}},
	"papa": {"form": "boss_papa", "art": 7, "zelle": Vector2i(720, 900), "hoehe": 3.0, "mitte": 1.10, "einheit": 118.0,
		"yaw": 0.12, "spalten": 8, "bilder": 32, "anim": {
			"schweben": {"start": 0, "n": 12, "fps": 9.0},
			"mund": {"start": 12, "n": 6, "fps": 14.0},
			"augen": {"start": 18, "n": 4, "fps": 8.0},
			"aua": {"start": 22, "n": 4, "fps": 12.0},
			"schwindel": {"start": 26, "n": 6, "fps": 8.0},
		}},
}

## Zubehör der Spielfiguren (ein Bild je Teil, bewegt wird es im Spiel)
const _EIN_BILD := {"da": {"start": 0, "n": 1, "fps": 1.0}}
const _SCHLAG := {"da": {"start": 0, "n": 8, "fps": 14.0}}
const ZUBEHOER := {
	"ei": {"form": "boss_ei", "art": 40, "zelle": Vector2i(224, 224), "hoehe": 1.9, "mitte": 0.0, "yaw": 0.35, "spalten": 7, "bilder": 7,
		"anim": {"da": {"start": 0, "n": 7, "fps": 1.0}}},
	"krone": {"form": "boss_ei", "art": 41, "zelle": Vector2i(256, 192), "hoehe": 1.5, "mitte": 0.18, "yaw": 0.25, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"wolke": {"form": "boss_flug", "art": 30, "zelle": Vector2i(256, 192), "hoehe": 1.55, "mitte": 0.02, "yaw": 0.45, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"schuh": {"form": "boss_flug", "art": 31, "zelle": Vector2i(192, 192), "hoehe": 1.7, "mitte": 0.34, "yaw": -0.25, "spalten": 4, "bilder": 8, "anim": _SCHLAG},
	"babydrache": {"form": "boss_flug", "art": 32, "zelle": Vector2i(384, 320), "hoehe": 2.35, "mitte": 0.68, "yaw": 0.95, "spalten": 4, "bilder": 14,
		"anim": {"da": {"start": 0, "n": 8, "fps": 14.0}, "drehen": {"start": 8, "n": 6, "fps": 1.0}}},
	"fluegel": {"form": "boss_zubehoer", "art": 20, "zelle": Vector2i(384, 384), "hoehe": 2.9, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"stab": {"form": "boss_zubehoer", "art": 21, "zelle": Vector2i(256, 256), "hoehe": 1.9, "mitte": 0.62, "yaw": 0.25, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"knopf": {"form": "boss_zubehoer", "art": 23, "zelle": Vector2i(192, 192), "hoehe": 1.9, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"knopfrand": {"form": "boss_zubehoer", "art": 24, "zelle": Vector2i(192, 192), "hoehe": 1.9, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"herz": {"form": "boss_zubehoer", "art": 25, "zelle": Vector2i(192, 192), "hoehe": 1.75, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"muenze": {"form": "boss_zubehoer", "art": 26, "zelle": Vector2i(192, 192), "hoehe": 1.75, "mitte": 0.0, "yaw": 0.35, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"pupskissen": {"form": "boss_zubehoer", "art": 27, "zelle": Vector2i(320, 192), "hoehe": 1.35, "mitte": 0.42, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"bohne": {"form": "boss_zubehoer", "art": 28, "zelle": Vector2i(224, 224), "hoehe": 1.9, "mitte": 0.0, "yaw": 0.25, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"stern": {"form": "boss_zubehoer", "art": 22, "zelle": Vector2i(192, 192), "hoehe": 1.9, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
}
