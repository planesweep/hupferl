extends RefCounted
## Schummelcodes. Sie gelten, bis das Spiel beendet wird, und werden nie gespeichert.
## Auf der Weltkarte das Wort eintippen, oder auf Karte oder Pausenmenü: hoch hoch runter runter links rechts links rechts B A
## (Fernbedienung: am Ende zweimal OK). Dann erscheint Papas Schummelzettel mit allen Codes zum An- und Ausschalten.
## Neuer Code: hier eine Zeile, dazu die Wirkung in schummel_effekte.gd. "leichter" = zählt nicht für die Bestenliste.

const TABELLE := {
	"kopf": {"wort": "DICKKOPF", "name": "Dickköpfe", "an": "Alle haben einen Dickkopf!", "aus": "Köpfe wieder normal.", "ton": ["boing", 0.6]},
	"disco": {"wort": "DISCO", "name": "Disco", "an": "Disco! Alle Gegner tanzen!", "aus": "Licht an, die Disco ist vorbei.", "ton": ["wonder", 1.3]},
	"pups": {"wort": "PUPS", "name": "Pups-Hüpfer", "an": "Wer hüpft, der pupst!", "aus": "Endlich frische Luft.", "ton": ["", 0.8]},
	"bunt": {"wort": "BUNT", "name": "Regenbogen-Schweif", "an": "Regenbogen für alle!", "aus": "Der Regenbogen macht Pause.", "ton": ["star", 1.2]},
	"mond": {"wort": "MOND", "name": "Mond-Hüpfen", "an": "Hüpfen wie auf dem Mond!", "aus": "Zurück auf der Erde.", "ton": ["spring", 0.6], "leichter": true},
	"zwerg": {"wort": "ZWERG", "name": "Zwerge", "an": "Alle sind Zwerge!", "aus": "Wieder groß geworden.", "ton": ["powerdown", 1.7], "leichter": true},
	"leben": {"wort": "LEBEN", "name": "30 Leben", "an": "30 Leben, wie früher!", "ton": ["life", 1.0], "leichter": true, "einmal": true},
}
const FOLGE := "oouulrlr"      # oben, unten, links, rechts; danach B A
const ZEIT := 1800             # so viele Millisekunden darf man zwischen zwei Tasten überlegen

static var an := {}            # eingeschaltete Codes -> true
static var bekannt := false    # der Zettel steht ab jetzt auch im Menü
static var _bis_schluss := false   # 30 Leben kann man nicht zurückgeben
static var _folge := ""
static var _schluss := 0
static var _getippt := ""
static var _zuletzt := 0
static var _stick_frei := true
static var _satz := ""


static func ist(was: String) -> bool:
	return an.has(was)


## Macht gerade etwas das Spiel leichter? Dann kommt das Ergebnis nicht in die Bestenliste
static func macht_leichter() -> bool:
	return _bis_schluss or an.keys().any(func(k: String) -> bool: return TABELLE[k].has("leichter"))


## Schaltet einen Code um und gibt den Satz für die Anzeige zurück
static func schalte(was: String) -> String:
	var d: Dictionary = TABELLE[was]
	bekannt = true
	var neu := d.has("einmal") or not an.has(was)
	if was == "leben":
		Game.lives = maxi(Game.lives, 30)
		_bis_schluss = true
	elif neu:
		an[was] = true
	else:
		an.erase(was)
	Sfx.play(d.ton[0], d.ton[1] if neu else d.ton[1] * 0.7)
	Sfx.pups("lang" if neu else "kurz", 1.0 if was == "pups" else 1.5, 0.0 if was == "pups" else -7.0)
	_satz = d.an if neu else d.aus
	if neu and d.has("leichter"):
		_satz += " (zählt nicht für die Bestenliste)"
	return _satz


static func aktive_namen() -> String:
	var namen := an.keys().map(func(k: String) -> String: return TABELLE[k].name)
	if _bis_schluss:
		namen.append(TABELLE.leben.name)
	return ", ".join(namen)


## Tasten mitlesen. Antwort: "" = nichts, "schluck" = Taste gehört zum Code, "zettel" = Code komplett, sonst der getippte Schummelcode
static func eingabe(event: InputEvent, mit_woertern: bool) -> String:
	var jetzt := Time.get_ticks_msec()
	var z := _zeichen(event)
	var buchstabe := ""
	if mit_woertern and event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_A and event.keycode <= KEY_Z:
		buchstabe = char(event.keycode)
	if z == "" and buchstabe == "":
		return ""
	if jetzt - _zuletzt > ZEIT:
		_folge = ""
		_schluss = 0
		_getippt = ""
	_zuletzt = jetzt
	if _folge == FOLGE and z in ["B", "A"]:
		_schluss += 1
		if _schluss < 2:
			return "schluck"
		_folge = ""
		_schluss = 0
		if z == "B":
			return "schluck"
		bekannt = true
		return "zettel"
	if z in ["o", "u", "l", "r"]:
		_schluss = 0
		_folge = (_folge + z).right(FOLGE.length())
		while not FOLGE.begins_with(_folge):
			_folge = _folge.substr(1)
	elif z != "":
		_folge = ""
	if buchstabe != "":
		_getippt = (_getippt + buchstabe).right(12)
		for k in TABELLE:
			if _getippt.ends_with(TABELLE[k].wort):
				_getippt = ""
				return k
	return ""


static func _zeichen(event: InputEvent) -> String:
	if event is InputEventJoypadButton and event.pressed:
		return {JOY_BUTTON_DPAD_UP: "o", JOY_BUTTON_DPAD_DOWN: "u", JOY_BUTTON_DPAD_LEFT: "l", JOY_BUTTON_DPAD_RIGHT: "r",
				JOY_BUTTON_A: "A", JOY_BUTTON_B: "B"}.get(event.button_index, "")
	if event is InputEventKey and event.pressed and not event.echo:
		return {KEY_UP: "o", KEY_DOWN: "u", KEY_LEFT: "l", KEY_RIGHT: "r", KEY_A: "A", KEY_B: "B",
				KEY_ENTER: "A", KEY_KP_ENTER: "A", KEY_SPACE: "A"}.get(event.keycode, "")
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if absf(event.axis_value) < 0.3:
			_stick_frei = true
		elif _stick_frei and absf(event.axis_value) > 0.5:
			_stick_frei = false
			if event.axis == JOY_AXIS_LEFT_X:
				return "r" if event.axis_value > 0.0 else "l"
			return "u" if event.axis_value > 0.0 else "o"
	return ""


## Papas Schummelzettel im normalen Menü. Nach jeder Wahl bleibt er offen.
static func zettel(menu: Control, auswahl: int = 0) -> void:
	var zeilen: Array = []
	for k in TABELLE:
		zeilen.append(TABELLE[k].name if TABELLE[k].has("einmal") else "%s: %s" % [TABELLE[k].name, "an" if an.has(k) else "aus"])
	zeilen.append("Fertig")
	menu.open_menu("Papas Schummelzettel", zeilen, _gewaehlt.bind(menu), true, [_satz if _satz != "" else "Psst! Nicht weitersagen."])
	menu.sel = auswahl


static func _gewaehlt(i: int, menu: Control) -> void:
	if i >= 0 and i < TABELLE.size():
		schalte(TABELLE.keys()[i])
		zettel(menu, i)
	else:
		_satz = ""
