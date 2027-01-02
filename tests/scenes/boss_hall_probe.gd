# Wszyscy bossowie po kolei na posadzce sali, z dymem (2.01.2027): figura idzie chwilę, staje i idzie zrzut.
#   HOME=<własny> GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/boss_hall_probe.tscn --fixed-fps 20 -- --shots=<kat>
#     [--only=<id z data/bosses.json>,…] [--room=room_floor_cellar_v3] [--s=4]
extends Control

const AT := Vector2(760, 860)
const SPEED := 45.0

var _o := {"shots": "", "only": "", "room": "room_floor_cellar_v3", "s": "4"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = false
	add_child(UiAssets.sprite(StringName(_o["room"])))
	_run.call_deferred()


func _run() -> void:
	var only := str(_o["only"]).split(",", false)
	for b: Dictionary in DB.bosses:
		var id := str(b["id"])
		if not only.is_empty() and id not in only:
			continue
		var fig := BossFigure.new()
		add_child(fig)
		fig.enter(b.merged({"kind": id if id == "main" else "mini"}))
		RenderingServer.render_loop_enabled = false
		var left := float(_o["s"])
		while left > 0.0:
			await get_tree().process_frame
			left -= get_process_delta_time()
			fig.walk_to(AT - Vector2(SPEED * maxf(left, 0.0), 0.0), SPEED * get_process_delta_time(), 1.0)
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_o["shots"], id])
		print(id)
		fig.queue_free()
	get_tree().quit()
