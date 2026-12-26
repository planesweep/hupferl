extends Node2D
## Was die Schummelcodes im Level anstellen (Tabelle in schummeln.gd). Schaut jeden Moment nach, was gerade an ist.

const Schummeln := preload("res://scripts/schummeln.gd")
const Figur := preload("res://scripts/figur.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Pups := preload("res://scripts/pups.gd")
const DICKKOPF := preload("res://shaders/geheim/dickkopf.gdshader")
const DISCO := preload("res://shaders/geheim/disco.gdshader")
const TAKT := 2.0              # Schläge je Sekunde
const KOPF_GROSS := 1.75       # wie in dickkopf.gdshader
const KOPF_VON := 0.55
const KOPF_BIS := 1.05

var m: Node
var geschummelt := false       # in diesem Level war etwas an, das es leichter macht

var _t := 0.0
var _schweif := {}             # Spieler -> Line2D
var _disco: CanvasLayer
var _steig := {}               # wer -> Tempo nach oben im Moment davor
var _pups_t := 0.0
var _mond := false
var _zwerge := false


static func haenge_an(main: Node) -> Node2D:
	var e: Node2D = load("res://scripts/schummel_effekte.gd").new()
	e.m = main
	main.world.add_child(e)
	return e


## Dickkopf an oder aus für eine Figur aus dem Studio (auch auf der Weltkarte)
static func dickkopf(f: Figur) -> void:
	var soll: Shader = DICKKOPF if Schummeln.ist("kopf") else Figur.FigurShader
	if f.mat.shader != soll:
		f.mat.shader = soll


## So hoch (Studio-Einheiten) sitzt ein Punkt des Kopfes, wenn der Dickkopf an ist
static func kopfhoehe(h: float) -> float:
	if not Schummeln.ist("kopf"):
		return h
	return KOPF_BIS + (KOPF_BIS - KOPF_VON) * (KOPF_GROSS - 1.0) * 0.5 + (h - KOPF_BIS) * KOPF_GROSS


func _ready() -> void:
	z_index = 4
	process_priority = 5       # nach den Figuren
	if Schummeln.macht_leichter():
		m.hud.toast("Geschummelt! Das zählt nicht für die Bestenliste.", Color("ff9ad0"))


func _process(_delta: float) -> void:
	for p in m.players:
		if p.visual._figur:
			dickkopf(p.visual._figur)
	for b in get_tree().get_nodes_in_group("bewohner"):
		if b.get("_figur") is Figur:
			dickkopf(b._figur)
	_tanzen()                  # erst jetzt, Gegner stellen ihr Bild selbst jeden Moment neu


func _physics_process(delta: float) -> void:
	_t += delta
	_pups_t -= delta
	geschummelt = geschummelt or Schummeln.macht_leichter()
	_schwerkraft()
	_zwerg()
	if Schummeln.ist("pups"):
		_huepfer()
	_regenbogen()


func _schwerkraft() -> void:
	if Schummeln.ist("mond"):
		_mond = true
		m.gravity_scale = minf(m.gravity_scale, 0.45)
	elif _mond:
		_mond = false
		m.gravity_scale = 0.5 if m.wonder_time > 0.0 else 1.0


func _zwerg() -> void:
	var an := Schummeln.ist("zwerg")
	if not an and not _zwerge:
		return
	_zwerge = an
	for p in m.players:
		if p.is_normal() and p.form == ("normal" if an else "mini"):
			p.set_form("mini" if an else "normal")


## Wer vom Boden losspringt, pupst: Mitspieler und Gegner. Nur Klang und Wölkchen, sonst liefen alle Gegner davon.
func _huepfer() -> void:
	var neu := {}
	for wer in m.players + get_tree().get_nodes_in_group("enemies"):
		if not wer is CharacterBody2D:
			continue
		neu[wer] = wer.velocity.y
		if wer.velocity.y < -250.0 and float(_steig.get(wer, 0.0)) > -60.0 and m.is_near_view(wer.global_position, 40.0):
			var spieler: bool = wer in m.players
			if spieler and not wer.is_normal():
				continue
			Pups.wolke(wer.get_parent(), wer.global_position + Vector2(0, -6), Vector2(0, 1), 0.35)
			if _pups_t <= 0.0:
				_pups_t = 0.07
				Sfx.pups("kurz", 1.1 + (wer.slot * 0.1 if spieler else 0.45), -3.0 if spieler else -9.0)
	_steig = neu


# ---------------------------------------------------------------- Regenbogen

static var _bunt: GradientTexture2D


func _regenbogen() -> void:
	var an := Schummeln.ist("bunt")
	if not an and _schweif.is_empty():
		return
	for p in m.players:
		if not _schweif.has(p):
			_schweif[p] = _band()
		var l: Line2D = _schweif[p]
		var hier: Vector2 = p.global_position + Vector2(0, -p.body_size().y * 0.45)
		var n := l.get_point_count()
		if n > 0 and l.get_point_position(n - 1).distance_to(hier) > 220.0:
			l.clear_points()       # Tür oder Seifenblase: kein Strich quer durchs Level
			n = 0
		if an and p.is_normal() and (n == 0 or l.get_point_position(n - 1).distance_to(hier) > 3.0):
			l.add_point(hier)
			n += 1
		elif n > 0:
			l.remove_point(0)
		if n > 60:
			l.remove_point(0)
		l.width = 34.0 * p.visual._scale


func _band() -> Line2D:
	if _bunt == null:
		_bunt = GradientTexture2D.new()
		var g := Gradient.new()
		var farben := [Color("ff4d5e"), Color("ff9a3c"), Color("ffe14d"), Color("5fdc6a"), Color("4db4ff"), Color("b06aff")]
		var orte := PackedFloat32Array()
		var toene := PackedColorArray()
		# außen weich, die Farben gehen sanft ineinander über
		orte.append(0.0)
		toene.append(Color(farben[0], 0.0))
		for i in 6:
			orte.append(0.10 + 0.16 * i)
			toene.append(farben[i])
		orte.append(1.0)
		toene.append(Color(farben[5], 0.0))
		g.offsets = orte
		g.colors = toene
		_bunt.gradient = g
		_bunt.width = 8
		_bunt.height = 64
		_bunt.fill_from = Vector2.ZERO
		_bunt.fill_to = Vector2(0, 1)
	var l := Line2D.new()
	l.texture = _bunt
	l.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.gradient = Gradient.new()
	l.gradient.set_color(0, Color(1, 1, 1, 0.0))
	l.gradient.set_color(1, Color(1, 1, 1, 0.92))
	l.gradient.add_point(0.45, Color(1, 1, 1, 0.75))
	add_child(l)
	return l


# ---------------------------------------------------------------- Disco

func _tanzen() -> void:
	var an := Schummeln.ist("disco")
	if an == (_disco != null) and not an:
		return
	if an and _disco == null:
		_disco = _baue_disco()
	elif not an:
		_disco.queue_free()
		_disco = null
	var schlag := _t * TAKT * PI
	for e in get_tree().get_nodes_in_group("enemies"):
		var b: Sprite2D = e.get("_bild")
		if b == null:
			continue
		# alle im selben Takt: links, rechts, dazwischen ein Hüpfer
		b.offset = Vector2(sin(schlag) * 7.0, -absf(cos(schlag)) * 13.0) / b.scale.abs().clamp(Vector2(0.05, 0.05), Vector2(9, 9)) if an else Vector2.ZERO
		b.skew = sin(schlag) * 0.24 if an else 0.0
	if an:
		var puls := maxf(0.0, cos(schlag * 2.0))
		for p in m.players:
			if p.is_on_floor() and absf(p.velocity.x) < 20.0:
				p.visual.squash(1.0 + 0.07 * puls, 1.0 - 0.08 * puls)


func _baue_disco() -> CanvasLayer:
	var ebene := CanvasLayer.new()
	ebene.layer = 3
	add_child(ebene)
	var licht := ColorRect.new()
	licht.set_anchors_preset(Control.PRESET_FULL_RECT)
	licht.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = DISCO
	mat.set_shader_parameter("strahlen", 3 if Game.leicht else 5)
	mat.set_shader_parameter("linear_raum", get_viewport().use_hdr_2d and RenderingServer.get_rendering_device() != null)
	licht.material = mat
	ebene.add_child(licht)
	var kugel := Sprite2D.new()
	kugel.texture = FigurAnim.bogen("zubehoer_discokugel")
	kugel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	kugel.scale = Vector2.ONE * 150.0 / kugel.texture.get_height()
	ebene.add_child(kugel)
	var mitte := func() -> void: kugel.position = Vector2(get_viewport_rect().size.x * 0.5, 70.0)
	mitte.call()
	get_viewport().size_changed.connect(mitte)
	kugel.tree_exiting.connect(func() -> void: get_viewport().size_changed.disconnect(mitte))
	return ebene
