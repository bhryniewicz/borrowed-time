# Dowolny boss (BossFigure: materiał, cień, skala jak w grze) na tle dwóch sal, obok boss główny; zrzut na stan.
#   GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/boss_figure_probe.tscn -- --shots=<kat>
#     [--figure=boss_fig_boiler_warden] [--rooms=room_floor_boiler,room_floor_crypt_v3]
extends Control

const STATES: Array[StringName] = [&"idle", &"walk", &"attack", &"hit", &"die"]
const HALF := Vector2(960, 1080)
const FEET := Vector2(300, 700)
const GAP := 420.0

var _arg := {"shots": "", "figure": "boss_fig_boiler_warden", "rooms": "room_floor_boiler,room_floor_crypt_v3"}
var _figs: Array[BossFigure] = []


func _ready() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	for a in OS.get_cmdline_user_args():
		_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var rooms := str(_arg["rooms"]).split(",")
	for i in 2:
		_room(StringName(rooms[i]), i)
	await get_tree().process_frame
	for s in STATES:
		for f in _figs:
			f.set_process(false)
			f._in_t = 1.0
			f._tape.play(s, 0, true)
			f._tape.pose(s, int(UiAssets.entry("%s_%s" % [f._art, s]).get("frames", 1)) / 2)
			f._apply()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_arg["shots"], s])
	get_tree().quit()


func _room(floor_id: StringName, i: int) -> void:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(HALF.x * i, 0)
	clip.size = HALF
	add_child(clip)
	var bg := TextureRect.new()
	bg.texture = UiAssets.texture(floor_id)
	bg.position.x = -HALF.x * 0.5
	clip.add_child(bg)
	for k in 2:
		var f := BossFigure.new()
		clip.add_child(f)
		f.enter({"figure": _arg["figure"] if k == 0 else "", "kind": "main"})
		f.walk_to(FEET + Vector2(GAP * k, 0), 0.0, 1.0)
		_figs.append(f)
