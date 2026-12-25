extends Node
## Soundeffekte und Musik (Autoload "Sfx").
## Eigene Sounds: einfach die WAV-Datei in res://sounds/ mit gleichem Namen ersetzen.

const NAMES := ["jump", "coin", "stomp", "bump", "break", "bubble", "pop", "join",
		"spring", "checkpoint", "goal", "wonder", "kid", "powerup", "powerdown", "shoot",
		"trap", "life", "item", "boss_hit", "boss_down", "shake", "throw", "gameover",
		"thunder", "swim", "flap", "fire", "star", "boing", "kuckuck",
		"pups1", "pups2", "pups3", "pups4", "pups5", "pups6"]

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
	music.volume_db = -9.0
	add_child(music)
	music.finished.connect(func() -> void: music.play())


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
	# Musik etwas leiser, solange Papa redet
	music.volume_db = move_toward(music.volume_db, -16.0 if _stimme.playing else -9.0, delta * 30.0)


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
		music.stop()
		return
	_music_name = track
	music.stream = load(path)
	music.pitch_scale = 1.0
	music.play()


func set_music_speed(speed: float) -> void:
	music.pitch_scale = speed
