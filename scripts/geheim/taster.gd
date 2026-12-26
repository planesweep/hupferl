extends RefCounted
## Merkt, ob jemand vor etwas STEHT und danach neu springt oder nach oben drückt (Geheimtür, Klingel, Spielautomat).
## Mitten im Sprung vorbeifliegen oder rennend springen löst nichts aus. Geht mit Controller, Tastatur und Fernbedienung.

const STEHEN := 0.3        # so lange muss man davor stehen
const NACHSICHT := 0.15    # der Sprung hat im selben Moment schon angefangen

var ort := Vector2.ZERO    # Fußpunkt
var weit := 40.0
var zeit := {}             # Spieler -> so lange steht er schon davor
var _nachsicht := {}
var _vorher := {}
var _gesperrt := {}        # wer gerade angekommen ist, muss erst einmal weggehen


## Gibt die Figur zurück, die gerade gedrückt hat, sonst null
func tick(delta: float, m: Node) -> Node:
	var wer: Node = null
	for p in m.players:
		if p.kind == "bot":
			continue
		var d: Vector2 = p.global_position - ort
		var nah: bool = p.is_normal() and absf(d.x) < weit and d.y > -70.0 and d.y < 20.0
		if not nah:
			_gesperrt.erase(p)
		var schwebt: bool = m.underwater or m.fliegen
		var still: bool = (p.is_on_floor() and absf(p.velocity.x) < 40.0) or (schwebt and p.velocity.length() < 100.0)
		if nah and still and not _gesperrt.has(p):
			zeit[p] = zeit.get(p, 0.0) + delta
			_nachsicht[p] = NACHSICHT
		else:
			_nachsicht[p] = _nachsicht.get(p, 0.0) - delta
			if _nachsicht[p] <= 0.0:
				zeit[p] = 0.0
		var drueckt: bool = p.jump_held or _oben(p)
		if drueckt and not _vorher.get(p, true) and nah and zeit.get(p, 0.0) >= STEHEN:
			wer = p
			zeit[p] = 0.0
		_vorher[p] = drueckt
	return wer


## Steht gerade jemand richtig davor? (dann zeigt sich der Pfeil)
func bereit() -> bool:
	for t in zeit.values():
		if t >= STEHEN:
			return true
	return false


func sperren(m: Node) -> void:
	for p in m.players:
		_gesperrt[p] = true
		zeit[p] = 0.0


## Am Controller zählt auch "nach oben"
func _oben(p: Node) -> bool:
	return p.kind == "joy" and (Input.is_joy_button_pressed(p.device, JOY_BUTTON_DPAD_UP) or Input.get_joy_axis(p.device, JOY_AXIS_LEFT_Y) < -0.7)
