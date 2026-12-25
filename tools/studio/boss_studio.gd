extends SceneTree
## Wie studio.gd, aber für Endgegner (FigurAnim.BOSS) und Zubehör (FigurAnim.ZUBEHOER):
##   godot --path . --script res://tools/studio/boss_studio.gd -- --figur=papa [--probe=x.png --posen=mund:3 --teil=0.5]

const Rig := preload("res://tools/studio/boss_rig.gd")
const FigurAnim := preload("res://scripts/figur_anim.gd")
const Drehung := preload("res://scripts/drehung.gd")

var _vp: SubViewport
var _mat: ShaderMaterial
var _args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.trim_prefix("--").split("=", true, 1)
		_args[t[0]] = t[1] if t.size() > 1 else "1"
	_los.call_deferred()


func _los() -> void:
	var name: String = _args.get("figur", "papa")
	var d: Dictionary = FigurAnim.BOSS.get(name, FigurAnim.ZUBEHOER.get(name, {}))
	var z := Vector2i(Vector2(d.zelle) * float(_args.get("teil", 1.0)))
	_vp = SubViewport.new()
	_vp.size = z
	_vp.transparent_bg = true
	_vp.use_hdr_2d = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var flaeche := ColorRect.new()
	flaeche.size = Vector2(z)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\n#define ART %d\n#include \"res://tools/studio/%s.gdshaderinc\"\n" % [d.art, d.form]
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	flaeche.material = _mat
	_vp.add_child(flaeche)
	_mat.set_shader_parameter("bild", Vector2(z))
	_mat.set_shader_parameter("cam_hoehe", d.hoehe)
	_mat.set_shader_parameter("cam_ziel", Vector3(0, d.mitte, 0))
	_mat.set_shader_parameter("proben", int(_args.get("proben", 2 if _args.has("probe") else 3)))
	_mat.set_shader_parameter("fell_dichte", d.get("fell_dichte", 34.0))
	var t0 := Time.get_ticks_msec()
	if _args.has("probe"):
		await _probe(name, d, z)
	else:
		await _bogen(name, d, z)
	print("[studio] %s fertig in %.1f s" % [name, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


func _probe(name: String, d: Dictionary, z: Vector2i) -> void:
	var posen: PackedStringArray = _args.get("posen", "").split(",")
	var sp := mini(int(_args.get("spalten", 4)), posen.size())
	var bogen := Image.create_empty(z.x * sp, z.y * ceili(posen.size() / float(sp)), false, Image.FORMAT_RGBA8)
	bogen.fill(Color(_args.get("grund", "8fc7e8")))
	for n in posen.size():
		var p := posen[n].split(":")
		var ziel := Vector2i((n % sp) * z.x, (n / sp) * z.y)
		bogen.blend_rect(await _bild(name, d, p[0], int(p[1])), Rect2i(Vector2i.ZERO, z), ziel)
	bogen.save_png(_args.probe)


func _bogen(name: String, d: Dictionary, z: Vector2i) -> void:
	var sp: int = d.spalten
	var bogen := Image.create_empty(sp * z.x, ceili(d.bilder / float(sp)) * z.y, false, Image.FORMAT_RGBA8)
	var pfad := "res://art/figuren/%s_%s.png" % ["boss" if FigurAnim.BOSS.has(name) else "zubehoer", name]
	_alter_bogen(bogen, pfad)
	for anim in d.anim:
		if not _nur(anim):
			continue
		for i in d.anim[anim].n:
			var n: int = d.anim[anim].start + i
			var ziel := Vector2i((n % sp) * z.x, (n / sp) * z.y)
			bogen.blit_rect(await _bild(name, d, anim, i), Rect2i(Vector2i.ZERO, z), ziel)
	bogen.save_png(pfad)


func _bild(name: String, d: Dictionary, anim: String, i: int) -> Image:
	_mat.set_shader_parameter("j", Rig.pose(name, anim, i))
	var dreht := anim == "drehen"
	_mat.set_shader_parameter("cam_yaw", d.anim[anim].get("yaw", d.yaw) * (Drehung.ANTEIL[i] if dreht else 1.0))
	_mat.set_shader_parameter("licht_x", Drehung.licht(i) if dreht else 1.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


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
