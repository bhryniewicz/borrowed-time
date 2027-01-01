# Sonda ożywionej ilustracji (scripts/ui/living_art.gd) na pełnym ekranie, bez druków i paska trasy.
# Najprościej przez art/v3/living_art/podglad.sh (zrzuty albo film); pełny opis: art/v3/living_art/README.md.
#   … godot … --fixed-fps 30 res://tests/scenes/living_art_probe.tscn -- --id=<id ilustracji> [opcje]
# --shots=<katalog> --at=<s,s,…> – klatki z tych sekund pętli i koniec;  --s=<długość> – koniec po tylu sekundach (film)
# --clock=<s> – od której sekundy pętli;  --still – „Ogranicz ruch”;  --mouse – kursor krąży po ekranie (paralaksa)
# --rig – środki obrotu, zawiasy, zgięcia i światła na wierzchu. Bez --s i --shots sonda zostaje otwarta.
extends Control

const LIVING := preload("res://scripts/ui/living_art.gd")
const RIG := preload("res://tests/scenes/living_art_rig.gd")

var _id := &"encounter_bad_escape_bg"
var _len := 0.0
var _clock := 0.0
var _shots := ""
var _at: PackedFloat64Array = [0.5, 3.0, 6.0, 9.0, 12.0, 15.0]
var _mouse := false
var _rig := false
var _t := 0.0
var _living: Node


func _ready() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		_option(a.get_slice("=", 0), a.get_slice("=", 1))
	LIVING.seek(_clock)
	var pic := LevelPaper.art(UiAssets.texture(_id), Rect2())
	add_child(pic)
	UiBits.cover(pic, size, Vector2.ONE * 0.5)
	_living = LIVING.attach(pic, _id)
	if _living == null:
		print("SONDA: brak data/living_art/%s.json albo ui.living_art.on = false" % _id)
	elif _rig:
		_living.add_child(RIG.new(_living))
	if _shots != "":
		_shoot.call_deferred()


func _option(key: String, v: String) -> void:
	match key:
		"--id":
			_id = StringName(v)
		"--s":
			_len = float(v)
		"--shots":
			_shots = v
		"--at":
			_at = v.split_floats(",")
		"--still":
			Settings.reduce_motion = true
		"--mouse":
			_mouse = true
		"--rig":
			_rig = true
		"--clock":
			_clock = float(v)


func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(_shots)
	for s in _at:
		if _living != null:
			_living.set(&"amount", 1.0)
			_living.set(&"age", s)
			LIVING.seek(s)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shots.path_join("%06.2f.png" % s))
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta
	if _mouse:
		var e := InputEventMouseMotion.new()
		e.position = size * (Vector2.ONE * 0.5 + Vector2(sin(_t * 0.7), cos(_t * 0.5)) * 0.4)
		Input.parse_input_event(e)
	if _len > 0.0 and _t >= _len:
		get_tree().quit()
