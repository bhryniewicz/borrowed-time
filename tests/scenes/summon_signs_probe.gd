# Arkusz znaków przywołania Maszyny (Grafik, 18.12.2026): shader `summon_floor` dla każdego znaku – z góry (bez
# perspektywy) i w rzucie posadzki na prawdziwym tle `cellar_floor_v4` (MachineSummonFx.FLOOR_*: horyzont, skrót głębi,
# kreska przerywana na fugach). Kolumny: pentagram odwrócony (Wyrok), wieniec z krzyżem (Pokuta), waga A (wdrożona),
# waga B, waga C (warianty Próby). Zapis PNG 1920×1080 do `--out=<plik>`.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/summon_signs_probe.tscn -- --out=<plik.png>
extends Control

const SHADER := preload("res://shaders/summon_floor.gdshader")
const KINDS: Array = [
	[MachineSummonFx.SIGN_PENTAGRAM, &"verdict"], [MachineSummonFx.SIGN_WREATH, &"penance"],
	[MachineSummonFx.SIGN_SCALES, &"trial"], [MachineSummonFx.SIGN_SCALES_B, &"trial"],
	[MachineSummonFx.SIGN_SCALES_C, &"trial"],
]
const TOP := 300.0
const COL_W := 380.0
const BG_AT := Vector2(500, 560)  # wycinek tła posadzki pod znakiem (px pliku)

var _out := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tex := UiAssets.texture(&"cellar_floor_v4")
	for i in KINDS.size():
		var c := MachineSummonFx.colors_for(KINDS[i][1])
		var x := 4.0 + i * COL_W
		_sign(Rect2(x + (COL_W - TOP) * 0.5, 90, TOP, TOP), KINDS[i][0], c, false, null, Vector2.ZERO)
		# posadzka: wycinek tła, znak w rzucie
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(x, 520)
		clip.size = Vector2(COL_W - 8.0, 300)
		add_child(clip)
		var tr := TextureRect.new()
		tr.texture = tex
		tr.position = -BG_AT
		tr.size = Vector2(tex.get_size())
		clip.add_child(tr)
		var k := MachineSummonFx.FLOOR_R * MachineSummonFx.FLOOR_ASPECT / MachineSummonFx.FLOOR_HORIZON
		var back := (1.0 / (1.0 + k) - 1.0) * MachineSummonFx.FLOOR_HORIZON
		var front := (1.0 / (1.0 - k) - 1.0) * MachineSummonFx.FLOOR_HORIZON
		var w := MachineSummonFx.FLOOR_R / (1.0 - k)
		var base := Vector2((COL_W - 8.0) * 0.5, 140)
		var r := Rect2(base + Vector2(-w, back), Vector2(2.0 * w, front - back))
		_sign(r, KINDS[i][0], c, true, clip, -BG_AT, base)
	_shot.call_deferred()


func _sign(r: Rect2, kind: int, c: Dictionary, persp: bool, parent: Control, bg_pos: Vector2,
		base := Vector2.ZERO) -> void:
	var cr := ColorRect.new()
	cr.position = r.position
	cr.size = r.size
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for k: String in ["mantle", "deep", "core"]:
		m.set_shader_parameter(StringName(k), c[k])
	m.set_shader_parameter(&"sign_kind", kind)
	m.set_shader_parameter(&"sigil", 1.0)
	m.set_shader_parameter(&"sweep", 1.0)
	m.set_shader_parameter(&"heat", 1.0)
	m.set_shader_parameter(&"rect_px", r.size)
	if persp:
		m.set_shader_parameter(&"center_px", base - r.position)
		m.set_shader_parameter(&"radius", MachineSummonFx.FLOOR_R)
		m.set_shader_parameter(&"horizon", MachineSummonFx.FLOOR_HORIZON)
		m.set_shader_parameter(&"aspect", MachineSummonFx.FLOOR_ASPECT)
		var tex := UiAssets.texture(&"cellar_floor_v4")
		m.set_shader_parameter(&"bg_tex", tex)
		m.set_shader_parameter(&"bg_off", bg_pos - r.position)
		m.set_shader_parameter(&"bg_size", Vector2(tex.get_size()))
		m.set_shader_parameter(&"use_bg", 1.0)
	else:
		m.set_shader_parameter(&"center_px", r.size * 0.5)
		m.set_shader_parameter(&"radius", r.size.x * 0.5)
		m.set_shader_parameter(&"horizon", 1e6)
		m.set_shader_parameter(&"aspect", 1.0)
	cr.material = m
	(self if parent == null else parent).add_child(cr)


func _shot() -> void:
	for i in 4:
		await get_tree().process_frame
	if _out != "":
		get_viewport().get_texture().get_image().save_png(_out)
	get_tree().quit()
