extends SceneTree
## Figuren-Studio: rechnet die Spielfiguren als weiche 3D-Formen und speichert Bilderbögen.
##   godot --path . --script res://tools/studio/studio.gd -- --figur=leo                 alle Bilder nach art/figuren/
##   godot --path . --script res://tools/studio/studio.gd -- --figur=leo --probe=x.png   Übersicht einzelner Posen
##     dazu --posen=stehen:0,rennen:2  --zelle=512  --proben=2
##   --figur=bewohner_hase, bewohner_maulwurf ... rechnet die freundlichen Bewohner (Namen in figur_anim.gd),
##   --figur=bewohner_dinge ihre Sachen (Maulwurfshügel, Torten, Schal ...)
##   --nur=drehen,winken rechnet nur diese Bewegungen neu und lässt die anderen Bilder stehen

const Rig := preload("res://tools/studio/rig.gd")
const TierRig := preload("res://tools/studio/bewohner_rig.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")

var _vp: SubViewport
var _mat: ShaderMaterial
var _args := {}
var _form := {}      # Bewohner mit eigenem Körper: Eintrag aus FigurAnim.BEWOHNER_FORM
var _name := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		_args[t[0]] = t[1] if t.size() > 1 else "1"
	_los.call_deferred()


func _los() -> void:
	var name: String = _args.get("figur", "leo")
	_name = name
	var art := FigurAnim.HELD_NAMEN.find(name)
	var zelle := Vector2i.ONE * int(_args.get("zelle", FigurAnim.HELD_ZELLE))
	var hoehe := FigurAnim.HELD_HOEHE
	var mitte := FigurAnim.HELD_MITTE
	var form := "held"
	if art < 0:
		art = 4 + FigurAnim.BEWOHNER_NAMEN.find(name)
		_form = FigurAnim.DINGE if name == "bewohner_dinge" else FigurAnim.bewohner_form(name)
		zelle = _form.zelle
		if _args.has("zelle"):
			zelle = zelle * int(_args.zelle) / zelle.y
		hoehe = _form.hoehe
		mitte = _form.mitte
		form = _form.form
	_vp = SubViewport.new()
	_vp.size = zelle
	_vp.transparent_bg = true
	_vp.use_hdr_2d = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var flaeche := ColorRect.new()
	flaeche.size = Vector2(zelle)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\n#define ART %d\n#include \"res://tools/studio/%s.gdshaderinc\"\n" % [art, form]
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	flaeche.material = _mat
	_vp.add_child(flaeche)
	_mat.set_shader_parameter("bild", Vector2(zelle))
	_mat.set_shader_parameter("cam_hoehe", hoehe)
	_mat.set_shader_parameter("cam_ziel", Vector3(0, mitte, 0))
	_mat.set_shader_parameter("proben", int(_args.get("proben", 3)))
	var t0 := Time.get_ticks_msec()
	if _args.has("probe"):
		await _probe(art, zelle)
	else:
		await _bogen(art, name, zelle)
	print("[studio] %s fertig in %.1f s" % [name, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


func _bild(art: int, anim: String, i: int, modus: int) -> Image:
	_mat.set_shader_parameter("modus", modus)
	if _form.get("form", "held") != "held":
		_mat.set_shader_parameter("j", TierRig.pose(_name, anim, i))
		_mat.set_shader_parameter("cam_yaw", TierRig.winkel(_name, anim, i))
	else:
		var j := Rig.pose(art, anim, i)
		_mat.set_shader_parameter("j", j)
		# j[17].z = zusätzliche Drehung um die eigene Achse (Tanzen, Schwanzjagen)
		_mat.set_shader_parameter("cam_yaw", Rig.winkel(art, anim, i) + j[17].z)
	_mat.set_shader_parameter("licht_x", Drehung.licht(i) if anim.begins_with("drehen") else 1.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _probe(art: int, zelle: Vector2i) -> void:
	var posen: PackedStringArray = _args.get("posen", "stehen:0,winken:3,rennen:1,sprung:1,aua:1,klatsch:2,tanzen:2,platt:0").split(",")
	var sp := mini(int(_args.get("spalten", 4)), posen.size())
	var bogen := Image.create_empty(zelle.x * sp, zelle.y * ceili(posen.size() / float(sp)), false, Image.FORMAT_RGBA8)
	bogen.fill(Color(_args.get("grund", "8fc7e8")))
	for n in posen.size():
		var p := posen[n].split(":")
		var img := await _bild(art, p[0], int(p[1]), int(_args.get("modus", 0)))
		bogen.blend_rect(img, Rect2i(Vector2i.ZERO, zelle), Vector2i(n % sp, n / sp) * zelle)
	bogen.save_png(_args.probe)


func _bogen(art: int, name: String, zelle: Vector2i) -> void:
	var dinge := name == "bewohner_dinge"
	var sp := FigurAnim.HELD_SPALTEN if not dinge else FigurAnim.DINGE.spalten as int
	var plan: Dictionary = FigurAnim.DINGE.anim if dinge else (FigurAnim.HELD if art < 4 else FigurAnim.bewohner_plan(name))
	var groesse := Vector2i(sp, ceili((FigurAnim.HELD_BILDER if art < 4 and not dinge else FigurAnim.bilderzahl(plan)) / float(sp))) * zelle
	var farbe := Image.create_empty(groesse.x, groesse.y, false, Image.FORMAT_RGBA8)
	var maske := Image.create_empty(groesse.x, groesse.y, false, Image.FORMAT_RGBA8)
	_alter_bogen(farbe, "res://art/figuren/%s.png" % name)
	if _args.has("nur") and not dinge:
		var alt := Image.load_from_file(ProjectSettings.globalize_path("res://art/figuren/%s_tuch.png" % name))
		alt.convert(Image.FORMAT_RGBA8)
		maske.resize(groesse.x / 2, groesse.y / 2)
		maske.blit_rect(alt, Rect2i(Vector2i.ZERO, alt.get_size()), Vector2i.ZERO)
	for anim in plan:
		if not _nur(anim):
			continue
		var d: Dictionary = plan[anim]
		for i in d.n:
			var n: int = d.start + i
			var ziel := Vector2i(n % sp, n / sp) * zelle
			farbe.blit_rect(await _bild(art, anim, i, 0), Rect2i(Vector2i.ZERO, zelle), ziel)
			if dinge:
				continue
			var m := await _bild(art, anim, i, 1)
			if _args.has("nur"):
				m.resize(zelle.x / 2, zelle.y / 2, Image.INTERPOLATE_BILINEAR)
				maske.blit_rect(m, Rect2i(Vector2i.ZERO, zelle / 2), ziel / 2)
			else:
				maske.blit_rect(m, Rect2i(Vector2i.ZERO, zelle), ziel)
	DirAccess.make_dir_recursive_absolute("res://art/figuren")
	farbe.save_png("res://art/figuren/%s.png" % name)
	if dinge:
		return
	# Maske: halbe Größe und nur Graustufen genügen
	if not _args.has("nur"):
		maske.resize(groesse.x / 2, groesse.y / 2, Image.INTERPOLATE_BILINEAR)
	maske.convert(Image.FORMAT_L8)
	maske.save_png("res://art/figuren/%s_tuch.png" % name)


## Mit --nur=drehen,winken bleiben alle anderen Bilder des vorhandenen Bogens, wie sie sind
func _nur(anim: String) -> bool:
	return not _args.has("nur") or anim in _args.nur.split(",")


func _alter_bogen(neu: Image, pfad: String) -> void:
	var datei := ProjectSettings.globalize_path(pfad)
	if not _args.has("nur") or not FileAccess.file_exists(datei):
		return
	var alt := Image.load_from_file(datei)
	alt.convert(neu.get_format())
	neu.blit_rect(alt, Rect2i(Vector2i.ZERO, alt.get_size()), Vector2i.ZERO)
