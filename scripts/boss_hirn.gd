extends RefCounted
## Das Hirn eines Endgegners: entscheidet, welcher Angriff als Nächstes kommt, und führt ihn aus. Der Körper (Bild, Treffer,
## Lebenspunkte) steckt in boss.gd. Für jede Art gibt es ein eigenes Hirn: boss_hirn_grumpel.gd (König, Frost, Vulkan),
## boss_hirn_flieger.gd (Sturmvogel, Schattendrache), boss_hirn_krake.gd und boss_hirn_papa.gd.
##
## Regeln für alle: Jeder Angriff kündigt sich an. Nie zweimal hintereinander derselbe. Spätestens nach zwei Angriffen kommt einer,
## nach dem er schwindelig ist oder ausruht (offen()), denn nur dann tut Draufspringen weh.

const Fx := preload("res://scripts/fx.gd")
const Effekte := preload("res://scripts/effekte.gd")
const Geschoss := preload("res://scripts/boss_projectile.gd")
const Welle := preload("res://scripts/boss_welle.gd")
const Schlag := preload("res://scripts/boss_schlag.gd")
const EnemyScript := preload("res://scripts/enemy.gd")

var b: Node2D               # der Körper
var zug := "pause"          # laufender Angriff
var t := 0.0                # Sekunden seit seinem Beginn
var teil := 0               # Abschnitt innerhalb des Angriffs
var zahl := 0
var letzter := ""
var ohne_chance := 0        # so viele Angriffe ohne Verschnaufpause gab es zuletzt
var nur: Array = []         # nur diese Angriffe (zum Testen)


func _init(koerper: Node2D) -> void:
	b = koerper


# ---------------------------------------------------------------- Das füllen die einzelnen Hirne

func starte() -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Getroffen (er lebt noch): in Sicherheit bringen
func getroffen() -> void:
	pass


## Tut Draufspringen gerade weh?
func offen() -> bool:
	return b._dizzy > 0.0


## Kreisen Sterne über ihm? Sonst zeigt nur der gelbe Pfeil: draufspringen geht, aber aufpassen
func sterne() -> bool:
	return offen()


## Landeplatz, der am Boden blinkt, sonst null
func landeplatz() -> Variant:
	return null


## Alle Spieler waren in Blasen: Angriff abbrechen und kurz Luft holen
func atempause() -> void:
	wechsel("pause")


# ---------------------------------------------------------------- Werkzeug

func wechsel(z: String) -> void:
	zug = z
	t = 0.0
	teil = 0
	zahl = 0


## Nächsten Angriff wählen. chancen = Angriffe, nach denen er offen ist
func waehle(alle: Array, chancen: Array) -> String:
	var liste: Array = nur if not nur.is_empty() else alle.filter(func(z: String) -> bool: return z != letzter)
	if nur.is_empty() and ohne_chance >= 1:
		var gut := liste.filter(func(z: String) -> bool: return z in chancen)
		if not gut.is_empty():
			liste = gut
	if liste.is_empty():
		liste = alle        # er kann (noch) nur eines
	letzter = liste.pick_random()
	ohne_chance = 0 if letzter in chancen else ohne_chance + 1
	return letzter


func ziel() -> Node2D:
	# zu mehreren nimmt er sich abwechselnd jeden vor
	var da: Array = Game.main.alive_players().filter(func(p: Node) -> bool: return p.is_normal())
	if da.is_empty():
		return Game.main.nearest_alive_player(b.global_position)
	return da[b.angriffe % da.size()]


func ziel_x() -> float:
	var z := ziel()
	return z.global_position.x if z else b.global_position.x


func phase() -> int:
	return b.phase


func schwer() -> int:
	return Game.schwierigkeit


func grenzen() -> Vector2:
	return b._bounds()


## Von der Mitte weg schauen: wohin ist mehr Platz?
func freie_seite() -> float:
	var g := grenzen()
	return 1.0 if b.global_position.x < (g.x + g.y) * 0.5 else -1.0


func schuss(art: String, pos: Vector2, tempo: Vector2, schwere: float, klein: bool = false) -> Node2D:
	var p := Geschoss.new()
	p.kind = art
	p.small = klein
	p.gravity_strength = schwere
	p.velocity = tempo
	b.get_parent().add_child(p)
	p.global_position = pos
	return p


func welle(seite: float, tempo: float, weite: float, feuer: bool) -> void:
	var w := Welle.new()
	w.velocity = Vector2(seite * tempo, 0)
	w.weite = weite
	w.feuer = feuer
	b.get_parent().add_child(w)
	w.global_position = Vector2(b.global_position.x + seite * 62.0, b._floor_y)


## Eine Stelle blinkt, dann schlägt es dort ein (scripts/boss_schlag.gd)
func schlag(art: String, x: float, warnen: float, halten: float = 0.5) -> void:
	var g := grenzen()
	var s := Schlag.new()
	s.art = art
	s.warnen = warnen
	s.halten = halten
	b.get_parent().add_child(s)
	s.global_position = Vector2(clampf(x, g.x - 40.0, g.y + 40.0), b._floor_y)


## Helfer rufen, aber nie mehr als zwei auf einmal
func helfer(art: String, hoch: float = 10.0) -> void:
	if b.get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return not e.is_defeated() and Game.main.is_near_view(e.global_position, 300.0)).size() >= 2:
		return
	for seite in [-1.0, 1.0]:
		var e := EnemyScript.new()
		e.kind = art
		e.dir = seite
		if b.variant == 1:
			e.harmlos = 0.9    # taucht direkt neben den Spielern auf: erst schauen lassen, dann rempeln
		b.get_parent().add_child(e)
		e.global_position = b.global_position + Vector2(seite * 90.0, -hoch)


## Vorwarnzeiten sind bei Leicht länger und bei Schwer kürzer
func warnzeit(normal: float) -> float:
	return normal * [1.45, 0.92, 0.80][schwer()]
