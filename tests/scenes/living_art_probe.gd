# Sonda ożywionej ilustracji (scripts/ui/living_art.gd) na pełnym ekranie, bez druków i paska trasy.
#   GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . --write-movie <plik.avi> --fixed-fps 30 res://tests/scenes/living_art_probe.tscn --
#     [--id=<id ilustracji>] [--s=<długość>] [--shot=<plik.png>] [--still] [--mouse]
# --still – „Ogranicz ruch”; --mouse – kursor powoli krąży po ekranie (paralaksa); --shot – klatka po --s i koniec;
# --clock=<s> – od której sekundy pętli. Bez --s sonda zostaje otwarta.
extends Control

const LIVING := preload("res://scripts/ui/living_art.gd")

var _id := &"encounter_bad_escape_bg"
var _len := 0.0
var _shot := ""
var _mouse := false
var _t := 0.0


func _ready() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--id":
				_id = StringName(v)
			"--s":
				_len = float(v)
			"--shot":
				_shot = v
			"--still":
				Settings.reduce_motion = true
			"--mouse":
				_mouse = true
			"--clock":
				LIVING.seek(float(v))
	var pic := LevelPaper.art(UiAssets.texture(_id), Rect2())
	add_child(pic)
	UiBits.cover(pic, size, Vector2.ONE * 0.5)
	LIVING.attach(pic, _id)


func _process(delta: float) -> void:
	_t += delta
	if _mouse:
		var e := InputEventMouseMotion.new()
		e.position = size * (Vector2.ONE * 0.5 + Vector2(sin(_t * 0.7), cos(_t * 0.5)) * 0.4)
		Input.parse_input_event(e)
	if _len > 0.0 and _t >= _len:
		_len = 0.0
		if _shot != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_shot)
		get_tree().quit()
