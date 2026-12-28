extends "res://scripts/boss_hirn.gd"
## König Grumpel, Frost-Grumpel und Vulkan-König: laufen, springen, rollen.
##   König:  hüpft auf euch zu, rollt wie eine Kugel bis zur Wand; ab Phase 2 Dreisprung mit Wellen, ab Phase 3 Ersatzkrone als Bumerang
##   Frost:  Schneebälle, Rutschpartie bis zur Wand; ab Phase 2 regnet es Eiszapfen, ab Phase 3 rutscht er zweimal
##   Vulkan: springt mit Feuerwellen, wirft Feuerbälle; ab Phase 2 wandernde Feuersäulen und Dreisprung, ab Phase 3 rollt er brennend

const Krone := preload("res://scripts/boss_krone.gd")

var _krone: Node2D
var _seite := 1.0
var _abpraller := 0
var _satz := false          # nach einem Treffer: weg hier
var _staub_t := 0.0


func starte() -> void:
	wechsel("pause")
	t = -0.8


func tick(delta: float) -> void:
	t += delta
	var gelandet: bool = b._land_check()
	if b._dizzy > 0.0:
		b._dizzy -= delta
		if b.variant == 1:
			# Sterne heißt wirklich "jetzt sicher": Auch seine Helfer schauen so lange nur zu
			for e in b.get_tree().get_nodes_in_group("enemies"):
				e.harmlos = maxf(e.harmlos, 0.3)
		b.velocity.x = move_toward(b.velocity.x, 0.0, 900.0 * delta)
		if b._dizzy <= 0.0:
			b.sanft = 0.7      # noch ganz benommen: rempelt nur
			wechsel("pause")
		b._gravity_move(delta)
		return
	if b._benommen > 0.0:
		b.velocity.x = 0.0
		b.rappelt_sich()
		b._gravity_move(delta)
		return
	match zug:
		"pause": _pause()
		"satz":
			if gelandet:
				_plumps(false)
				if b.variant == 1:
					b.sanft = 0.6      # er ist durch euch durch gesprungen: Die Landung selbst darf dann auch nicht weh tun
				wechsel("pause")
		"huepf", "dreisprung": _springt(gelandet)
		"rolle", "rutschen": _rollt(delta)
		"wurf": _wirft()
		"krone": _wirft_krone()
		"regen", "saeulen": _stampft(gelandet)
	b._gravity_move(delta)


func _pause() -> void:
	if not b.is_on_floor():
		return
	var x := ziel_x()
	if absf(x - b.global_position.x) > 10.0:
		b.dir = signf(x - b.global_position.x)
	if _satz:
		_satz = false
		wechsel("satz")
		b.dir = freie_seite()
		b.velocity = Vector2(b.dir * 390.0, -1000.0)
		Sfx.play("jump", 0.5)
		return
	b.velocity.x = b.dir * [45.0, 62.0, 85.0][phase() - 1] * b._tempo
	if t >= [1.25, 0.95, 0.70][phase() - 1] / b._tempo:
		b.angriffe += 1
		wechsel(waehle(_liste(), ["huepf", "dreisprung", "rolle", "rutschen", "regen", "saeulen", "krone"]))
		b.velocity.x = 0.0


func _liste() -> Array:
	var p := phase()
	match b.variant:
		2: return [["wurf", "rutschen"], ["wurf", "rutschen", "regen"], ["wurf", "rutschen", "regen", "huepf"]][p - 1]
		4: return [["huepf", "wurf", "huepf"], ["huepf", "wurf", "saeulen", "dreisprung"], ["wurf", "saeulen", "dreisprung", "rolle"]][p - 1]
	return [["huepf", "rolle"], ["dreisprung", "rolle", "huepf"], ["dreisprung", "rolle", "krone"]][p - 1]


# ---------------------------------------------------------------- Springen

func _springt(gelandet: bool) -> void:
	if teil == 0:
		# ducken, dann los. Beim Dreisprung ist jeder Sprung anders hoch, damit man hinschauen muss
		b.velocity.x = 0.0
		if t < (0.34 if zahl == 0 else 0.15) / b._tempo:
			return
		teil = 1
		t = 0.0
		var hoch := -1000.0
		if zug == "dreisprung":
			hoch = -720.0 if (zahl + b.angriffe) % 2 == 0 else -1040.0
		var zeit := -2.0 * hoch / 2300.0
		var weit := clampf((ziel_x() - b.global_position.x) / zeit, -265.0, 265.0) if zug == "huepf" or zahl < 2 else clampf((ziel_x() - b.global_position.x) / zeit, -220.0, 220.0)
		if absf(weit) > 20.0:
			b.dir = signf(weit)
		if b.variant == 4 and schwer() < 2:
			weit = clampf(weit, -185.0, 185.0)      # der Vulkan-König ist schwer, dafür spritzt es bei ihm
		b.velocity = Vector2(weit, hoch)
		Sfx.play("jump", 0.5 + 0.06 * zahl)
	elif gelandet:
		zahl += 1
		_plumps(true)
		if zug == "dreisprung" and zahl < 3:
			teil = 0
			t = 0.0
			return
		if b.variant == 4 and phase() >= 3:
			b._fontaene()
		if phase() >= 3 and b.variant != 2:
			helfer("hopper" if b.variant == 4 else "walker")
		b.schwindlig((1.45 if zug == "huepf" else 1.9) + (0.25 if b.variant == 4 and schwer() < 2 else 0.0))


func _plumps(mit_welle: bool) -> void:
	b.erschuettert()
	# bei Leicht rollen beim König erst ab Phase 2 Wellen los
	if not mit_welle or (schwer() == 0 and phase() == 1):
		return
	var w: float = [230.0, 300.0, 460.0][schwer()] * 0.8
	for s in [-1.0, 1.0]:
		welle(s, (190.0 if b.variant == 4 else 215.0) * b._tempo, w, b.variant == 4)


# ---------------------------------------------------------------- Rollen und Rutschen

func _rollt(delta: float) -> void:
	var g := grenzen()
	if teil == 0:
		# erst zittern und ein Stück Anlauf nehmen
		if t == 0.0 or zahl == 0:
			zahl = 1
			_abpraller = 0
			b.dir = signf(ziel_x() - b.global_position.x) if absf(ziel_x() - b.global_position.x) > 10.0 else b.dir
			_seite = b.dir
			Sfx.play("boss_hit", 0.7, -8.0)
		b.velocity.x = -_seite * 34.0
		if t > warnzeit(0.85):
			teil = 1
			t = 0.0
			Sfx.play("swim" if b.variant == 2 else "throw", 0.55)
		return
	var v: float = [320.0, 360.0, 395.0][phase() - 1] * b._tempo * (0.85 if schwer() == 0 else 1.0)
	b.dir = _seite
	b.velocity.x = move_toward(b.velocity.x, _seite * v, 1500.0 * delta)
	if zug == "rolle":
		b.drehung += b.velocity.x * delta / 46.0
	_staub_t -= delta
	if _staub_t <= 0.0 and b.is_on_floor():
		_staub_t = 0.06
		if b.variant == 4:
			Effekte.teilchen(b.get_parent(), b.global_position + Vector2(-_seite * 36.0, -14), Color(2.0, 0.8, 0.2), {"bild": "schein", "n": 3, "tempo": 120.0, "groesse": 18.0, "zeit": 0.45, "schwere": -160.0, "hell": true})
		else:
			Effekte.staub(b.get_parent(), b.global_position + Vector2(-_seite * 40.0, 0), 0.6, -_seite)
	if (b.global_position.x <= g.x and _seite < 0.0) or (b.global_position.x >= g.y and _seite > 0.0):
		_abpraller += 1
		b.erschuettert()
		Sfx.play("boing", 0.6, -4.0)
		if _abpraller < ([0, maxi(1, phase() - 1), maxi(1, phase() - 1), 0, 1][b.variant] if schwer() < 2 or b.variant != 1 else phase()):
			# prallt ab und kommt zurück; manchmal hüpft er dabei, dann muss man unten durch
			_seite = -_seite
			b.velocity.x = _seite * v * 0.75
			b.velocity.y = -760.0 if phase() == 3 and randf() < 0.5 else -240.0
		else:
			b.velocity = Vector2(-_seite * 170.0, -260.0)
			b.drehung = 0.0
			b.schwindlig(1.9)


# ---------------------------------------------------------------- Werfen

func _wirft() -> void:
	b.velocity.x = 0.0
	if teil == 0 and t > warnzeit(0.55):
		teil = 1
		t = 0.0
		if b.variant == 2:
			b._throw("snow", (2 if schwer() > 0 else 1) + phase())
		else:
			b._throw("fire", (2 if schwer() > 1 else 1) + phase())
	elif teil == 1 and t > 0.45:
		wechsel("pause")
		t = 0.35


func _wirft_krone() -> void:
	b.velocity.x = 0.0
	if teil == 0:
		b.dir = signf(ziel_x() - b.global_position.x) if absf(ziel_x() - b.global_position.x) > 10.0 else b.dir
		if t > warnzeit(0.6):
			teil = 1
			t = 0.0
			_krone = Krone.new()
			_krone.werfer = b
			_krone.seite = b.dir
			# mal unten, mal oben
			_krone.hoch = 24.0 if randf() < 0.6 else 104.0
			_krone.weite = minf(660.0, absf((grenzen().y if b.dir > 0.0 else grenzen().x) - b.global_position.x) + 40.0)
			_krone.dauer = [3.4, 2.9, 2.2][schwer()]
			b.get_parent().add_child(_krone)
			_krone.los(b.global_position + Vector2(b.dir * 40.0, -90.0))
			Sfx.play("throw", 0.8)
			b.sage_einmal("krone", "Er schaut nur auf seine Krone!")
	elif not is_instance_valid(_krone):
		Sfx.play("coin", 0.7)
		b.sanft = 0.6
		wechsel("pause")


## Solange er der Krone hinterherschaut, passt er nicht auf
func offen() -> bool:
	return b._dizzy > 0.0 or (zug == "krone" and teil == 1)


## Die Krone fliegt noch herum, da wären Sterne gelogen
func sterne() -> bool:
	return b._dizzy > 0.0


## Auf der Flucht nach einem Treffer rempelt er nur
func harmlos() -> bool:
	return zug == "satz" or (_satz and b.variant == 1)


# ---------------------------------------------------------------- Stampfen: Eiszapfen und Feuersäulen

func _stampft(gelandet: bool) -> void:
	if teil == 0:
		b.velocity.x = 0.0
		if t > 0.30:
			teil = 1
			b.velocity = Vector2(0, -820.0)
			Sfx.play("jump", 0.45)
	elif teil == 1:
		if gelandet:
			teil = 2
			t = 0.0
			b.erschuettert()
			if zug == "regen":
				# erst um die Spieler herum, der Rest verteilt, immer mit Lücken
				var n: int = [3, 4, 6][schwer()] + (1 if phase() == 3 else 0)
				var g := grenzen()
				for i in n:
					var x: float = ziel_x() + [0.0, 120.0, -120.0][i % 3] * (1.0 + i / 3) if i < 3 else randf_range(g.x, g.y)
					schlag("eis", x, warnzeit(0.85) + i * 0.16)
				zahl = n
			else:
				var n: int = [3, 4, 5][schwer()]
				for i in n:
					for s in [-1.0, 1.0]:
						schlag("feuer", b.global_position.x + s * (124.0 + i * 122.0), warnzeit(0.72) + i * 0.27, 0.38)
				zahl = n
	elif t > warnzeit(0.7) + zahl * (0.17 if zug == "regen" else 0.24):
		# außer Puste vom Stampfen
		b.schwindlig(1.6)


# ---------------------------------------------------------------- Aussehen und Treffer

func getroffen() -> void:
	b.drehung = 0.0
	b._benommen = 0.0
	_satz = true
	wechsel("pause")
	if is_instance_valid(_krone):
		_krone.queue_free()


func atempause() -> void:
	b._dizzy = 0.0
	b._benommen = 0.0
	b.drehung = 0.0
	b.velocity = Vector2.ZERO
	if is_instance_valid(_krone):
		_krone.queue_free()
	wechsel("pause")
	t = -1.2


## Welche Bewegung zeigt das Bild? [Name, Bildnummer oder -1 für laufend, Tempo]
func pose() -> Array:
	match zug:
		"huepf", "dreisprung":
			if teil == 0:
				return ["sprung", 0, 1.0]
		"rolle", "rutschen":
			return ["sprung", 0, 1.0]
		"wurf", "krone":
			if teil == 0:
				return ["wurf", int(clampf(t / warnzeit(0.55), 0.0, 1.0) * 4.0), 1.0]
			return ["wurf", 4 if t < 0.1 else 5, 1.0]
		"regen", "saeulen":
			if teil == 0:
				return ["sprung", 0, 1.0]
	if not b.is_on_floor():
		return ["sprung", 1 if b.velocity.y < 0.0 else 2, 1.0]
	if absf(b.velocity.x) > 5.0:
		return ["gehen", -1, absf(b.velocity.x) / 65.0]
	return ["stehen", -1, 1.0]


func zittert() -> bool:
	return zug in ["rolle", "rutschen"] and teil == 0
