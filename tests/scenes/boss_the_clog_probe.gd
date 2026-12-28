# Zrzuty bossa the_clog na salach prawdziwą figurą (28.12.2026): marsz, cios, trafienie, śmierć na dwóch tłach.
#   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_the_clog_probe.tscn -- --out=<katalog>
extends Control

const ART := &"boss_fig_the_clog"
const ROOMS: Array[StringName] = [&"room_crypt", &"room_boiler"]
const FLOOR_Y := 860.0
const WALK_PX_S := 35.0

var _out := "user://"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	for room in ROOMS:
		await _shoot(room)
	get_tree().quit()


func _shoot(room: StringName) -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/sprites/v3/cellar/%s.png" % room)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var figs: Array[BossFigure] = []
	for i in 3:
		var b := BossFigure.new()
		add_child(b)
		b.enter({"id": "the_clog", "kind": "main", "figure": String(ART)})
		b._in_t = 1.0
		figs.append(b)
	for f in 60:
		for i in 3:
			figs[i].walk_to(Vector2(380 + 560 * i, FLOOR_Y), WALK_PX_S / 60.0 if i == 0 else 0.0, 1.0)
		if f == 5:
			figs[1].attack_to = 1.0
			figs[1]._in_t = 0.0
		if f == 48:
			figs[2].strike(12)
		await get_tree().process_frame
	await _save("%s_a" % room)
	figs[2].die()
	for f in 34:
		await get_tree().process_frame
	await _save("%s_b" % room)
	print("ART ", figs[0]._art, " tape ", figs[0]._tape.state, " px ", figs[0]._px)
	for b in figs:
		b.queue_free()
	bg.queue_free()


func _save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, n])
