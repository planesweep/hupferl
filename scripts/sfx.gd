extends Node
## Soundeffekte und Musik (Autoload "Sfx").
## Eigene Sounds: einfach die WAV-Datei in res://sounds/ mit gleichem Namen ersetzen.

const NAMES := ["jump", "coin", "stomp", "bump", "break", "bubble", "pop", "join",
		"spring", "checkpoint", "goal", "wonder", "kid", "powerup", "powerdown", "shoot",
		"trap", "life", "item", "boss_hit", "boss_down", "shake", "throw", "gameover",
		"thunder", "swim", "flap", "fire", "star", "boing", "kuckuck",
		"pups1", "pups2", "pups3", "pups4", "pups5", "pups6", "boss_stampf", "boss_wende",
		"boss_bruell1", "boss_bruell2", "boss_bruell3", "boss_bruell4", "boss_bruell5", "boss_bruell6", "klang"]

## Pupse nach Länge (gerechnet von tools/pups.py)
const PUPSE := {"kurz": ["pups1", "pups3", "pups4"], "lang": ["pups2", "pups5", "pups6"]}

## Papas echte Stimme: sounds/papa/<name>.ogg, weitere Fassungen <name>2.ogg, <name>3.ogg ... (siehe tools/papa_stimme.sh).
## Fehlt eine Aufnahme, spielt an der Stelle der normale Sound.
const PAPA := ["kuckuck", "huhu", "hihi", "autsch", "start", "feuer", "augen", "plumps", "schwindel", "sauer", "lachen", "verloren"]

var _streams := {}
var _letzter_pups := ""
var _papa := {}                  # Name -> Array[AudioStream]
var _stimme: AudioStreamPlayer   # Papa redet immer nur einen Satz auf einmal
var _mund := 0.0
var _gesagt := {}                # Name -> wann zuletzt (ms), damit er sich nicht ständig wiederholt
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var music: AudioStreamPlayer
var _music_name := ""

## Endgegner-Musik (gerechnet von tools/musik.py): drei Lagen laufen genau gleichzeitig, die zweite und dritte sind stumm,
## bis der Gegner in seine zweite und dritte Phase kommt.
const LAUT := -9.0                # Musik im Level
const LAUT_BOSS := -5.5           # Musik im Kampf
const STUMM := -60.0
var _boss_musik: AudioStreamSynchronized
var _boss_lage := 0               # 0 = kein Kampf, 1 bis 3
var _lage_db: Array[float] = [0.0, STUMM, STUMM]
var _laut := LAUT
var _herz: AudioStreamPlayer      # Herzklopfen vor der Arena
var _naehe := 0.0
var _fanfare: AudioStreamPlayer
var _klang_nah := 0.0             # an den Klangsteinen macht die Musik Platz für die Töne
var _klang_soll := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var path := "res://sounds/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for n in PAPA:
		var fassungen: Array = []
		for k in range(1, 6):
			var path := "res://sounds/papa/%s%s.ogg" % [n, "" if k == 1 else str(k)]
			if ResourceLoader.exists(path):
				fassungen.append(load(path))
		if not fassungen.is_empty():
			_papa[n] = fassungen
	# eigener Kanal, damit sich der Mund nach der Lautstärke bewegen kann
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Papa")
	_stimme = AudioStreamPlayer.new()
	_stimme.bus = "Papa"
	_stimme.volume_db = 1.0
	add_child(_stimme)
	for i in 12:
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		_voices.append(ap)
	music = AudioStreamPlayer.new()
	music.volume_db = LAUT
	add_child(music)
	# die Level-Musik fängt von vorne an, die Kampfmusik hat ihre Schleife selbst
	music.finished.connect(func() -> void:
		if _boss_lage == 0:
			music.play())
	_herz = AudioStreamPlayer.new()
	_herz.volume_db = STUMM
	add_child(_herz)
	_fanfare = AudioStreamPlayer.new()
	_fanfare.volume_db = -4.0
	add_child(_fanfare)


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var s: AudioStream = _streams.get(sound)
	if s == null:
		return
	var ap: AudioStreamPlayer = null
	for v in _voices:
		if not v.playing:
			ap = v
			break
	if ap == null:
		ap = _voices[_next_voice]
		_next_voice = (_next_voice + 1) % _voices.size()
	ap.stream = s
	ap.pitch_scale = pitch
	ap.volume_db = volume_db
	ap.play()


## Pups! art = "kurz", "lang" oder "" für irgendeinen. Nie zweimal hintereinander derselbe.
func pups(art: String = "", tonhoehe: float = 1.0, db: float = 0.0) -> void:
	var alle: Array = PUPSE[art] if PUPSE.has(art) else PUPSE.kurz + PUPSE.lang
	var wahl := alle.filter(func(n: String) -> bool: return n != _letzter_pups)
	_letzter_pups = wahl.pick_random()
	play(_letzter_pups, tonhoehe * randf_range(0.93, 1.08), db)


func _process(delta: float) -> void:
	var laut := 0.0
	if _stimme.playing:
		var b := AudioServer.get_bus_index("Papa")
		laut = clampf(db_to_linear(maxf(AudioServer.get_bus_peak_volume_left_db(b, 0), AudioServer.get_bus_peak_volume_right_db(b, 0))) * 2.4, 0.0, 1.0)
	_mund = maxf(laut, move_toward(_mund, 0.0, delta * 7.0))
	# Musik etwas leiser, solange Papa redet; vor der Arena macht sie dem Herzklopfen Platz
	_klang_nah = move_toward(_klang_nah, _klang_soll, delta * 1.5)
	_klang_soll = 0.0
	var soll := _laut - (7.0 if _stimme.playing else 0.0) - _naehe * 17.0 - _klang_nah * 15.0
	music.volume_db = move_toward(music.volume_db, soll, delta * 30.0)
	_mische_boss(delta)
	if _herz.stream:
		_herz.volume_db = move_toward(_herz.volume_db, lerpf(-34.0, -5.0, _naehe) if _naehe > 0.02 else STUMM, delta * 40.0)
		if _naehe <= 0.02 and _herz.playing and _herz.volume_db <= STUMM + 1.0:
			_herz.stop()


## Papa sagt etwas. Ohne Aufnahme spielt der Ersatz-Sound. "wichtig" darf ihm selbst ins Wort fallen.
func papa(was: String, ersatz: String = "", tonhoehe: float = 1.0, db: float = 0.0, wichtig: bool = false) -> void:
	if not _papa.has(was):
		if ersatz != "":
			play(ersatz, tonhoehe, db)
		return
	var jetzt := Time.get_ticks_msec()
	if not wichtig and (_stimme.playing or jetzt - int(_gesagt.get(was, -99999)) < 9000):
		return
	_gesagt[was] = jetzt
	_stimme.stream = _papa[was].pick_random()
	_stimme.play()


func papa_spricht() -> bool:
	return _stimme.playing


## Wie weit Papas Mund gerade offen ist (0 ... 1)
func papa_mund() -> float:
	return _mund


func play_music(track: String) -> void:
	if track == _music_name and music.playing:
		return
	var path := "res://sounds/%s.wav" % track
	if not ResourceLoader.exists(path):
		path = "res://sounds/%s.ogg" % track
	if not ResourceLoader.exists(path):
		music.stop()
		return
	_music_name = track
	_boss_lage = 0
	_boss_musik = null
	_laut = LAUT
	_fanfare.stop()
	music.stream = load(path)
	music.pitch_scale = 1.0
	music.play()


## Jemand steht am Klavier (scripts/klangspiel.gd meldet es in jedem Bild)
func klang_nah(wie: float) -> void:
	_klang_soll = maxf(_klang_soll, wie)


func set_music_speed(speed: float) -> void:
	music.pitch_scale = speed


# ---------------------------------------------------------------- Endgegner

## Je näher die Arena (0 = weit weg, 1 = gleich davor), desto leiser die Musik und desto lauter das Herz
func vor_boss(naehe: float) -> void:
	_naehe = clampf(naehe, 0.0, 1.0)
	if _naehe > 0.02 and not _herz.playing:
		if _herz.stream == null and ResourceLoader.exists("res://sounds/music_vorboss.ogg"):
			_herz.stream = load("res://sounds/music_vorboss.ogg")
		if _herz.stream:
			_herz.volume_db = -40.0
			_herz.play()


## Kampf beginnt: Rumms, Gebrüll, und das eigene Stück dieses Gegners
func play_boss(variant: int) -> void:
	_naehe = 0.0
	_herz.stop()
	var lagen: Array = range(1, 4).map(func(k: int) -> String: return "res://sounds/music_boss%d_%d.ogg" % [variant, k])
	if not lagen.all(func(p: String) -> bool: return ResourceLoader.exists(p)):
		play_music("music_boss")
		return
	_boss_musik = AudioStreamSynchronized.new()
	_boss_musik.stream_count = 3
	_lage_db = [0.0, STUMM, STUMM]
	for k in 3:
		_boss_musik.set_sync_stream(k, load(lagen[k]))
		_boss_musik.set_sync_stream_volume(k, _lage_db[k])
	_music_name = "boss%d" % variant
	_boss_lage = 1
	_laut = LAUT_BOSS
	_fanfare.stop()
	music.stream = _boss_musik
	music.pitch_scale = 1.0
	music.volume_db = LAUT_BOSS
	music.play()
	play("boss_bruell%d" % variant, 1.0, -1.0)      # Papa hat kein Gebrüll, der redet selbst


## Lebenspunkte des Gegners (0 ... 1), jedes Bild gemeldet. Ab zwei Dritteln kommt die zweite Lage dazu, ab einem Drittel die dritte.
func boss_stand(rest: float) -> void:
	if _boss_lage == 0:
		return
	var lage := 1 if rest > 0.667 else (2 if rest > 0.334 else 3)
	if lage > _boss_lage:
		play("boss_wende", 1.0, -3.0)
	_boss_lage = lage


func _mische_boss(delta: float) -> void:
	if _boss_musik == null or _boss_lage == 0:
		return
	for k in range(1, 3):
		var soll := 0.0 if _boss_lage > k else STUMM
		if _lage_db[k] == soll:
			continue
		# schnell herein (der Trommelschlag verdeckt es), langsam hinaus
		_lage_db[k] = move_toward(maxf(_lage_db[k], -30.0) if soll == 0.0 else _lage_db[k], soll, delta * 45.0)
		_boss_musik.set_sync_stream_volume(k, _lage_db[k])


## Besiegt! Die Musik bricht ab, die Fanfare kommt, wenn der Gegner fertig gepurzelt ist
func boss_sieg(variant: int) -> void:
	stop_music()
	var pfad := "res://sounds/music_sieg%d.ogg" % variant
	if ResourceLoader.exists(pfad):
		_fanfare.stream = load(pfad)
		get_tree().create_timer(0.55, true, false, true).timeout.connect(func() -> void:
			if _boss_lage == 0 and not music.playing:
				_fanfare.play())


## Alles aus. mit_fanfare = auch den Siegesjubel (am Ziel spielt der Zielsound)
func stop_music(mit_fanfare: bool = false) -> void:
	_boss_lage = 0
	_boss_musik = null
	_naehe = 0.0
	_laut = LAUT
	_music_name = ""
	music.stop()
	_herz.stop()
	if mit_fanfare and _fanfare.playing:
		var tw := create_tween()
		tw.tween_property(_fanfare, "volume_db", -40.0, 0.5)
		tw.tween_callback(func() -> void:
			_fanfare.stop()
			_fanfare.volume_db = -4.0)
