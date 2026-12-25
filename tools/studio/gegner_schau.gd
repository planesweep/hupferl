extends Node2D
## Übersicht zum Prüfen: alle Gegner und Geschosse in echter Spielgröße, links heller und rechts dunkler Hintergrund.
##   godot --path . --resolution 2560x1440 res://tools/studio/gegner_schau.tscn -- --bild=x.png [--zeit=1.5] [--zoom=1]
##   ... -- --messen   GPU-Zeit im Wechsel mit und ohne Gegner und Geschosse
## Ohne --bild bleibt das Fenster offen und alles bewegt sich.

const EnemyScript := preload("res://scripts/enemy.gd")
const Geschoss := preload("res://scripts/boss_projectile.gd")
const Feuerball := preload("res://scripts/fireball.gd")
const Blase := preload("res://scripts/shot.gd")
const Sturm := preload("res://scripts/fire_storm.gd")
const ARTEN := ["walker", "spiky", "hopper", "salamander", "snowman", "penguin", "cannon", "flyer", "bee", "dragonling",
		"cloud", "fish", "jelly", "urchin", "cannonball"]


## Ersatz für die Spielwelt: alles ist sichtbar, der Boden liegt auf "boden"
class Welt extends Node:
	var theme_name := "wiese"
	var underwater := false
	var completing := true
	var jump_count := 0
	var last_jump_pos := Vector2.ZERO
	var level_size := Vector2(4000, 4000)
	var players := []
	var boden := 0.0
	var camera: Node = null

	func is_near_view(_p: Vector2, _g: float) -> bool:
		return true

	func ground_y_below(_x: float, y: float) -> float:
		return ceilf(y / 150.0) * 150.0

	func is_solid_at(_p: Vector2) -> bool:
		return false

	func is_floor_at(_p: Vector2) -> bool:
		return false

	func is_lava_at(_p: Vector2) -> bool:
		return false


var _args := {}
var _t := 0.0
var _fertig := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		_args[t[0]] = t[1] if t.size() > 1 else "1"
	var welt := Welt.new()
	add_child(welt)
	Game.main = welt
	var gr := Vector2i(2560, 1440)
	DisplayServer.window_set_size(gr)
	var zoom := float(_args.get("zoom", 1.0))
	scale = Vector2.ONE * zoom
	position = -Vector2(float(_args.get("x", 0.0)), float(_args.get("y", 0.0))) * zoom
	for h in 2:
		var x0 := h * 640.0
		for i in ARTEN.size():
			var zeile := i / 8
			var pos := Vector2(x0 + 44 + (i % 8) * 79, 150 * (zeile + 1))
			_gegner(ARTEN[i], pos, "", -1.0 if h == 0 and zeile == 0 else 1.0)
		# Feuerspeier und Aktionen
		welt.theme_name = "drache"
		_gegner("cannon", Vector2(x0 + 44 + 7 * 79, 300), "", 1.0)
		welt.theme_name = "wiese"
		var akt := [["hopper", "ausholen"], ["hopper", "sprung"], ["salamander", "spucken"], ["snowman", "werfen"], ["penguin", "sprung"],
			["cannon", "laden"], ["dragonling", "spucken"], ["cloud", "laden"]]
		for i in akt.size():
			_gegner(akt[i][0], Vector2(x0 + 44 + i * 79, 450), akt[i][1], 1.0)
		for i in 8:
			_gegner(["walker", "snowman", "jelly", "salamander", "flyer", "cloud", "cannon", "penguin"][i], Vector2(x0 + 44 + i * 79, 545), "gefangen", 1.0)
			_gegner(["walker", "spiky", "hopper", "salamander", "snowman", "penguin", "flyer", "fish"][i], Vector2(x0 + 44 + i * 79, 600), "besiegt", 1.0)
		_geschosse(x0)


func _gegner(kind: String, pos: Vector2, was: String, dir: float) -> void:
	var e := EnemyScript.new()
	e.kind = kind
	e.dir = dir
	var mitte: bool = e._centered()
	add_child(e)
	e.position = pos - (Vector2(0, 52 if was == "" or was == "laden" or was == "spucken" else 16) if mitte else Vector2.ZERO)
	e.set_physics_process(false)
	e._blick = dir
	e.velocity.x = e.speed
	e._spit_timer = 1.0
	e._hop_timer = 1.0
	match was:
		"gefangen":
			e.set_physics_process(true)
			e._trapped = true
			e._trap_t = 0.4
			e.set_physics_process(false)
			e.set_process(true)
		"besiegt":
			e._defeated = true
			e._defeat_t = 0.22
		"":
			pass
		_:
			e.set_meta("was", was)
			e.set_process(false)
			e._setze(was, {"ausholen": 2, "sprung": 1, "spucken": 6, "werfen": 4, "laden": 6}[was])
			if kind == "dragonling":
				e._anim_t = 5
			e._bild.frame = EnemyScript.Bogen.start(e._art, e._anim) + int(e._anim_t)


func _geschosse(x0: float) -> void:
	var i := 0
	for k in [["fire", false, Vector2(300, 0)], ["fire", true, Vector2(230, -160)], ["comet", false, Vector2(-400, 0)], ["snow", false, Vector2(100, -100)],
			["ink", false, Vector2(100, 0)], ["drop", true, Vector2(0, 200)], ["feather", false, Vector2.ZERO]]:
		var p := Geschoss.new()
		p.kind = k[0]
		p.small = k[1]
		p.velocity = k[2]
		add_child(p)
		p.set_physics_process(false)
		p._bewege_bild()
		p.position = Vector2(x0 + 50 + i * 62, 655)
		i += 1
	var f := Feuerball.new()
	add_child(f)
	f.set_physics_process(false)
	f.position = Vector2(x0 + 500, 655)
	var b := Blase.new()
	add_child(b)
	b.set_physics_process(false)
	b._bild.scale = Vector2.ONE * 13.0 * 2.24 / 4.0
	b.position = Vector2(x0 + 540, 655)
	var s := Sturm.new()
	s._bild = Sturm.Effekt.feld("warnung", Vector2(5.5, 3.2) * 24.0, Vector2(-1.15 * 24.0, 0))
	s.add_child(s._bild)
	add_child(s)
	s.set_physics_process(false)
	s.position = Vector2(x0 + 605, 645)
	var l := Sturm.new()
	l._bild = Sturm.Effekt.feld("lavablubb", Vector2(80, 48), Vector2(0, -14), {"fort": 0.8}, true)
	l.add_child(l._bild)
	add_child(l)
	l.set_physics_process(false)
	l.position = Vector2(x0 + 440, 700)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 720), Color("bfe6ff"))
	draw_rect(Rect2(640, 0, 640, 720), Color("2a1a4a"))
	for y in [150, 300, 450]:
		draw_rect(Rect2(0, y, 640, 10), Color("7ccf6a"))
		draw_rect(Rect2(640, y, 640, 10), Color("4a3a6a"))


## Schaltet alles abwechselnd an und aus, damit schwankender Takt der Grafikkarte sich herausmittelt
func _messen() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var werte := [[], []]
	for runde in 24:
		var an := runde % 2
		for k in get_children():
			if k is Node2D:
				k.visible = an == 1
		for i in 40:
			await get_tree().process_frame
			if i >= 12:
				werte[an].append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	for an in 2:
		werte[an].sort()
	var w: Array = [werte[0], werte[1]].map(func(l: Array) -> float: return l[l.size() / 2])
	print("[schau] GPU leer %.3f ms, mit %d Figuren und Geschossen %.3f ms, Unterschied %.3f ms" % [w[0], get_child_count() - 1, w[1], w[1] - w[0]])
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta
	if _args.has("messen"):
		if not _fertig and _t > 1.0:
			_fertig = true
			_messen()
		return
	if not _args.has("bild") or _fertig or _t < float(_args.get("zeit", 1.5)):
		return
	_fertig = true
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if get_viewport().use_hdr_2d and RenderingServer.get_current_rendering_method() != "gl_compatibility":
		# HDR liegt linear vor
		img.convert(Image.FORMAT_RGBAF)
		_nach_srgb(img)
	img.convert(Image.FORMAT_RGB8)
	img.save_png(_args.bild)
	print("[schau] ", _args.bild, " ", img.get_size())
	get_tree().quit()


func _nach_srgb(img: Image) -> void:
	var d := img.get_data().to_float32_array()
	for i in d.size():
		var v := clampf(d[i], 0.0, 1.0)
		d[i] = v * 12.92 if v < 0.0031308 else 1.055 * pow(v, 1.0 / 2.4) - 0.055
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBAF, d.to_byte_array())
