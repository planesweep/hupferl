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
## Hoppel und Mimi wohnen überall, danach je Welt einer (wer wo wohnt: scripts/bewohner.gd)
const BEWOHNER_NAMEN := ["bewohner_hase", "bewohner_maus", "bewohner_maulwurf", "bewohner_yeti", "bewohner_frosch", "bewohner_igel",
		"bewohner_schwein", "bewohner_schildi", "bewohner_wolle"]
const BEWOHNER_ZELLE := 320
## Was nur einer kann, liegt hinten auf seinem Bogen (ab Bild 68)
const BEWOHNER_EXTRA := {
	"bewohner_maulwurf": {"graben": {"start": 68, "n": 8, "fps": 16.0}, "husten": {"start": 76, "n": 10, "fps": 9.0}},
	"bewohner_yeti": {"kuscheln": {"start": 68, "n": 12, "fps": 9.0}},
	"bewohner_frosch": {"niesen": {"start": 68, "n": 14, "fps": 10.0}},
	"bewohner_igel": {"verstecken": {"start": 68, "n": 12, "fps": 13.0}},
	"bewohner_schwein": {"werfen": {"start": 68, "n": 8, "fps": 13.0}},
	"bewohner_schildi": {"schwimmen": {"start": 68, "n": 12, "fps": 12.0}},
	"bewohner_wolle": {"schlafen": {"start": 68, "n": 12, "fps": 5.0}},
}
## Eigener Körper: Shader im Studio, Bildgröße, Blickwinkel. Die anderen stehen auf dem Skelett der Spielfiguren (held.gdshaderinc)
const BEWOHNER_FORM := {
	"bewohner_schildi": {"form": "bewohner_schildi", "zelle": Vector2i(448, 320), "hoehe": 2.75, "mitte": 0.10, "yaw": 1.02},
	"bewohner_wolle": {"form": "bewohner_wolle", "zelle": Vector2i(400, 320), "hoehe": 2.75, "mitte": 0.05, "yaw": 0.62},
}


## Ihre Sachen, alle auf einem Bogen
const DINGE := {"form": "bewohner_dinge", "zelle": Vector2i(256, 256), "hoehe": 2.6, "mitte": 0.95, "spalten": 4, "anim": {
	"huegel": {"start": 0, "n": 1}, "holz": {"start": 1, "n": 1}, "torte": {"start": 2, "n": 3}, "socke": {"start": 5, "n": 1},
	"truhe": {"start": 6, "n": 1}, "ente": {"start": 7, "n": 1}, "klecks": {"start": 8, "n": 1}, "schal": {"start": 9, "n": 2},
}}


## Alle Bewegungen eines Bewohners
static func bewohner_plan(name: String) -> Dictionary:
	var plan := BEWOHNER.duplicate()
	plan.merge(BEWOHNER_EXTRA.get(name, {}))
	return plan


static func bilderzahl(plan: Dictionary) -> int:
	var n := 0
	for a: Dictionary in plan.values():
		n = maxi(n, int(a.start) + int(a.n))
	return n


## Bildgröße und Ausschnitt eines Bewohners
static func bewohner_form(name: String) -> Dictionary:
	return BEWOHNER_FORM.get(name, {"form": "held", "zelle": Vector2i(BEWOHNER_ZELLE, BEWOHNER_ZELLE), "hoehe": HELD_HOEHE, "mitte": HELD_MITTE})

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
	"taktstein": {"form": "boss_mechanik", "art": 50, "zelle": Vector2i(160, 160), "hoehe": 1.72, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"zapfen": {"form": "boss_mechanik", "art": 51, "zelle": Vector2i(192, 256), "hoehe": 2.2, "mitte": -0.05, "yaw": 0.3, "spalten": 7, "bilder": 7,
		"anim": {"da": {"start": 0, "n": 7, "fps": 1.0}}},
	"kerze": {"form": "boss_mechanik", "art": 52, "zelle": Vector2i(160, 320), "hoehe": 2.62, "mitte": 0.0, "yaw": 0.3, "spalten": 5, "bilder": 5,
		"anim": {"da": {"start": 0, "n": 5, "fps": 1.0}}},
	"rahmen": {"form": "boss_mechanik", "art": 53, "zelle": Vector2i(352, 416), "hoehe": 2.46, "mitte": 0.05, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	# Papa auf dem Bild im Schloss: neun Blicke von links nach rechts, 9 lacht, 10 kneift die Augen zu
	"papabild": {"form": "boss_papa", "art": 0, "zelle": Vector2i(224, 256), "hoehe": 2.62, "mitte": 1.22, "yaw": 0.0, "spalten": 6, "bilder": 11,
		"anim": {"da": {"start": 0, "n": 11, "fps": 1.0}}},
	"stern": {"form": "boss_zubehoer", "art": 22, "zelle": Vector2i(192, 192), "hoehe": 1.9, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	# Requisiten der Geheimräume und Kostüme (tools/studio/geheim_zubehoer.gdshaderinc)
	"tuer": {"form": "geheim_zubehoer", "art": 60, "zelle": Vector2i(352, 352), "hoehe": 2.05, "mitte": 0.8, "yaw": 0.16, "spalten": 2, "bilder": 2, "anim": {"da": {"start": 0, "n": 2, "fps": 1.0}}},
	"fackel": {"form": "geheim_zubehoer", "art": 61, "zelle": Vector2i(160, 256), "hoehe": 1.5, "mitte": 0.02, "yaw": 0.35, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"stein": {"form": "geheim_zubehoer", "art": 62, "zelle": Vector2i(448, 320), "hoehe": 1.75, "mitte": 0.6, "yaw": 0.12, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"excalibuerste": {"form": "geheim_zubehoer", "art": 63, "zelle": Vector2i(224, 512), "hoehe": 2.9, "mitte": 1.28, "yaw": 0.25, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"bart": {"form": "geheim_zubehoer", "art": 64, "zelle": Vector2i(384, 384), "hoehe": 2.95, "mitte": 1.21, "yaw": 0.78, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"liege": {"form": "geheim_zubehoer", "art": 65, "zelle": Vector2i(512, 384), "hoehe": 1.95, "mitte": 0.78, "yaw": 0.3, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"schirm": {"form": "geheim_zubehoer", "art": 66, "zelle": Vector2i(640, 576), "hoehe": 3.1, "mitte": 1.3, "yaw": 0.2, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"creme": {"form": "geheim_zubehoer", "art": 67, "zelle": Vector2i(288, 320), "hoehe": 1.8, "mitte": 0.78, "yaw": 0.1, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"sonnenbrille": {"form": "geheim_zubehoer", "art": 68, "zelle": Vector2i(288, 128), "hoehe": 0.86, "mitte": 0.0, "yaw": 0.45, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"eis": {"form": "geheim_zubehoer", "art": 69, "zelle": Vector2i(192, 320), "hoehe": 2.55, "mitte": 1.14, "yaw": 0.2, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"sonne": {"form": "geheim_zubehoer", "art": 70, "zelle": Vector2i(384, 384), "hoehe": 2.5, "mitte": 0.0, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"ananas": {"form": "geheim_zubehoer", "art": 71, "zelle": Vector2i(640, 832), "hoehe": 3.95, "mitte": 1.8, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"clownfisch": {"form": "geheim_zubehoer", "art": 72, "zelle": Vector2i(320, 192), "hoehe": 1.65, "mitte": 0.02, "yaw": -0.25, "spalten": 4, "bilder": 8, "anim": _SCHLAG},
	"uboot": {"form": "geheim_zubehoer", "art": 73, "zelle": Vector2i(736, 512), "hoehe": 3.0, "mitte": 1.22, "yaw": -0.18, "spalten": 2, "bilder": 4, "anim": {"da": {"start": 0, "n": 4, "fps": 1.0}}},
	"ballon": {"form": "geheim_zubehoer", "art": 75, "zelle": Vector2i(160, 192), "hoehe": 1.45, "mitte": -0.02, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"haus": {"form": "geheim_zubehoer", "art": 76, "zelle": Vector2i(752, 704), "hoehe": 3.15, "mitte": 1.18, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"opabrille": {"form": "geheim_zubehoer", "art": 77, "zelle": Vector2i(320, 256), "hoehe": 1.35, "mitte": -0.14, "yaw": 0.5, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"ring": {"form": "geheim_zubehoer", "art": 78, "zelle": Vector2i(192, 192), "hoehe": 1.75, "mitte": 0.0, "yaw": 0.45, "spalten": 2, "bilder": 2, "anim": {"da": {"start": 0, "n": 2, "fps": 1.0}}},
	"sockel": {"form": "geheim_zubehoer", "art": 79, "zelle": Vector2i(320, 288), "hoehe": 1.5, "mitte": 0.62, "yaw": 0.12, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"kugel": {"form": "geheim_zubehoer", "art": 80, "zelle": Vector2i(384, 384), "hoehe": 2.2, "mitte": 0.0, "yaw": 0.0, "spalten": 4, "bilder": 8, "anim": {"da": {"start": 0, "n": 8, "fps": 1.0}}},
	"hut": {"form": "geheim_zubehoer", "art": 81, "zelle": Vector2i(288, 192), "hoehe": 1.4, "mitte": 0.28, "yaw": 0.45, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"tor": {"form": "geheim_zubehoer", "art": 82, "zelle": Vector2i(224, 512), "hoehe": 3.65, "mitte": 1.7, "yaw": 0.1, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"automat": {"form": "geheim_zubehoer", "art": 83, "zelle": Vector2i(448, 640), "hoehe": 3.3, "mitte": 1.46, "yaw": -0.42, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"gold": {"form": "geheim_zubehoer", "art": 84, "zelle": Vector2i(928, 352), "hoehe": 1.7, "mitte": 0.52, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"tisch": {"form": "geheim_zubehoer", "art": 85, "zelle": Vector2i(960, 576), "hoehe": 2.75, "mitte": 1.24, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"tasse": {"form": "geheim_zubehoer", "art": 86, "zelle": Vector2i(192, 160), "hoehe": 1.25, "mitte": 0.42, "yaw": -0.25, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"kuchen": {"form": "geheim_zubehoer", "art": 87, "zelle": Vector2i(416, 352), "hoehe": 2.35, "mitte": 0.86, "yaw": 0.0, "spalten": 3, "bilder": 7, "anim": {"da": {"start": 0, "n": 7, "fps": 1.0}}},
	"schalter": {"form": "geheim_zubehoer", "art": 88, "zelle": Vector2i(256, 320), "hoehe": 2.0, "mitte": 0.0, "yaw": 0.0, "spalten": 2, "bilder": 2, "anim": {"da": {"start": 0, "n": 2, "fps": 1.0}}},
	"knopfrot": {"form": "geheim_zubehoer", "art": 89, "zelle": Vector2i(320, 192), "hoehe": 1.15, "mitte": 0.36, "yaw": 0.0, "spalten": 2, "bilder": 2, "anim": {"da": {"start": 0, "n": 2, "fps": 1.0}}},
	"muetze": {"form": "geheim_zubehoer", "art": 90, "zelle": Vector2i(304, 224), "hoehe": 1.65, "mitte": 0.36, "yaw": 0.3, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"partyhut": {"form": "geheim_zubehoer", "art": 91, "zelle": Vector2i(160, 256), "hoehe": 1.75, "mitte": 0.62, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"discokugel": {"form": "geheim_zubehoer", "art": 92, "zelle": Vector2i(320, 352), "hoehe": 2.35, "mitte": 0.1, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
	"schild": {"form": "geheim_zubehoer", "art": 94, "zelle": Vector2i(416, 320), "hoehe": 1.95, "mitte": 0.8, "yaw": 0.0, "spalten": 1, "bilder": 1, "anim": _EIN_BILD},
}
