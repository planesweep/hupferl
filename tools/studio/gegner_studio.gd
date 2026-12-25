extends SceneTree
## Gegner-Studio: rechnet die Gegner als weiche 3D-Formen und speichert Bilderbögen nach art/gegner/.
##   godot --path . --script res://tools/studio/gegner_studio.gd -- --art=walker                 ein Bogen
##   godot --path . --script res://tools/studio/gegner_studio.gd -- --art=alle                   alle Bögen
##   godot --path . --script res://tools/studio/gegner_studio.gd -- --art=walker --probe=x.png   Übersicht einzelner Posen
##     dazu --posen=lauf:0,lauf:3,besiegt:0  --gross=2 (Vergrößerung)  --proben=2  --sp=4  --grund=8fc7e8

const Rig := preload("res://tools/studio/gegner_rig.gd")
const Bogen := preload("res://art/gegner/bogen.gd")
const Drehung := preload("res://scripts/drehung.gd")

## Art -> [Shader-Datei, ART-Nummer]
const SHADER := {
	"walker": ["grumpel", 0], "spiky": ["grumpel", 1], "flyer": ["flatterling", 0], "bee": ["biene", 0],
	"dragonling": ["drachling", 0], "cloud": ["wolke", 0], "fish": ["fisch", 0], "jelly": ["qualle", 0],
	"urchin": ["seeigel", 0], "hopper": ["hopsi", 0], "salamander": ["molch", 0], "snowman": ["schneemann", 0],
	"penguin": ["pinguin", 0], "cannon": ["kanone", 0], "feuerspeier": ["kanone", 1], "cannonball": ["kugel", 0],
}

var _vp: SubViewport
var _flaeche: ColorRect
var _mat: ShaderMaterial
var _args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		_args[t[0]] = t[1] if t.size() > 1 else "1"
	_los.call_deferred()


func _los() -> void:
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.use_hdr_2d = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_flaeche = ColorRect.new()
	_vp.add_child(_flaeche)
	var wahl: String = _args.get("art", "walker")
	var arten: Array = Bogen.ARTEN.keys() if wahl == "alle" else Array(wahl.split(","))
	for art in arten:
		var t0 := Time.get_ticks_msec()
		_einrichten(art, float(_args.get("gross", 1.0)) if _args.has("probe") else 1.0)
		if _args.has("probe"):
			await _probe(art)
		else:
			await _bogen(art)
		print("[gegner-studio] %s fertig in %.1f s" % [art, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


func _einrichten(art: String, gross: float) -> void:
	var d: Dictionary = Bogen.ARTEN[art]
	var px := Vector2i(Vector2(d.zelle) * gross)
	_vp.size = px
	_flaeche.size = px
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\n#define ART %d\n#include \"res://tools/studio/gegner_%s.gdshaderinc\"\n" % [SHADER[art][1], SHADER[art][0]]
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_flaeche.material = _mat
	_mat.set_shader_parameter("bild", Vector2(px))
	_mat.set_shader_parameter("cam_hoehe", d.zelle.y / (Bogen.PIXEL * Bogen.EINHEIT))
	_mat.set_shader_parameter("cam_ziel", Vector3(0, d.mitte, 0))
	_mat.set_shader_parameter("proben", int(_args.get("proben", 4)))


func _bild(art: String, anim: String, i: int, modus: int) -> Image:
	_mat.set_shader_parameter("j", Rig.pose(art, anim, i))
	_mat.set_shader_parameter("modus", modus)
	var dreht := anim == "drehen"
	_mat.set_shader_parameter("cam_yaw", Rig.WINKEL[art] * (Drehung.ANTEIL[i] if dreht else 1.0))
	_mat.set_shader_parameter("licht_x", Drehung.licht(i) if dreht else 1.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Bild einer Pose; durchscheinende Teile (Maske) bekommen weniger Deckkraft
func _fertig(art: String, anim: String, i: int) -> Image:
	var img := await _bild(art, anim, i, 0)
	var durch: float = Bogen.ARTEN[art].get("durch", 0.0)
	if durch > 0.0:
		var m := await _bild(art, anim, i, 1)
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				c.a *= 1.0 - durch * m.get_pixel(x, y).r
				img.set_pixel(x, y, c)
	return img


func _probe(art: String) -> void:
	var posen := PackedStringArray()
	if _args.has("posen"):
		posen = _args.posen.split(",")
	else:
		for a in Bogen.ARTEN[art].anim:
			for i in Bogen.ARTEN[art].anim[a][0]:
				posen.append("%s:%d" % [a, i])
	var z := _vp.size
	var sp := mini(int(_args.get("sp", 4)), posen.size())
	var bogen := Image.create_empty(z.x * sp, z.y * ceili(posen.size() / float(sp)), false, Image.FORMAT_RGBA8)
	bogen.fill(Color(_args.get("grund", "8fc7e8")))
	for n in posen.size():
		var p := posen[n].split(":")
		var img := await _fertig(art, p[0], int(p[1]))
		bogen.blend_rect(img, Rect2i(Vector2i.ZERO, z), Vector2i((n % sp) * z.x, (n / sp) * z.y))
	bogen.save_png(_args.probe.replace("%", art))


func _bogen(art: String) -> void:
	var d: Dictionary = Bogen.ARTEN[art]
	var z: Vector2i = d.zelle
	var sp: int = d.sp
	var zeilen := ceili(Bogen.bilder(art) / float(sp))
	var farbe := Image.create_empty(z.x * sp, z.y * zeilen, false, Image.FORMAT_RGBA8)
	var glut := farbe.duplicate() as Image
	var n := 0
	_alter_bogen(farbe, "res://art/gegner/%s.png" % art)
	var halb := z / 2
	if _args.has("nur") and d.get("glut", false):
		glut.resize(glut.get_width() / 2, glut.get_height() / 2)
		_alter_bogen(glut, "res://art/gegner/%s_glut.png" % art)
	for anim in d.anim:
		if not _nur(anim):
			n += d.anim[anim][0]
			continue
		for i in d.anim[anim][0]:
			var ziel := Vector2i((n % sp) * z.x, (n / sp) * z.y)
			farbe.blit_rect(await _fertig(art, anim, i), Rect2i(Vector2i.ZERO, z), ziel)
			if d.get("glut", false):
				var g := await _bild(art, anim, i, 1)
				if _args.has("nur"):
					g.resize(halb.x, halb.y, Image.INTERPOLATE_BILINEAR)
					glut.blit_rect(g, Rect2i(Vector2i.ZERO, halb), ziel / 2)
				else:
					glut.blit_rect(g, Rect2i(Vector2i.ZERO, z), ziel)
			n += 1
	DirAccess.make_dir_recursive_absolute("res://art/gegner")
	farbe.save_png("res://art/gegner/%s.png" % art)
	if d.get("glut", false):
		# Glut-Maske: halbe Größe und Graustufen genügen
		if not _args.has("nur"):
			glut.resize(z.x * sp / 2, z.y * zeilen / 2, Image.INTERPOLATE_BILINEAR)
		glut.convert(Image.FORMAT_L8)
		glut.save_png("res://art/gegner/%s_glut.png" % art)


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
