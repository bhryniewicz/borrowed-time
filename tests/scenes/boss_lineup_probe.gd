# Kilku bossów obok siebie na posadzce jednej sali (2.01.2027): czy figury trzymają jeden język brył.
#   HOME=<własny> GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/boss_lineup_probe.tscn --fixed-fps 20 -- --out=<plik.png>
#     [--only=bell_bailiff,chain_brute,iron_stoker] [--room=room_floor_cellar_v3] [--s=3]
extends Control

const FEET_Y := 800.0
const HALL_W := 1548.0  # szerokość sali, dalej jest prawy panel
const SPEED := 45.0

var _o := {"out": "", "only": "bell_bailiff,chain_brute,iron_stoker", "room": "room_floor_cellar_v3", "s": "3"}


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
	var figs: Array[BossFigure] = []
	for id in only:
		var b: Dictionary = DB.bosses.filter(func(d: Dictionary) -> bool: return d["id"] == id)[0]
		var fig := BossFigure.new()
		add_child(fig)
		fig.enter(b.merged({"kind": id if id == "main" else "mini"}))
		figs.append(fig)
	RenderingServer.render_loop_enabled = false
	var left := float(_o["s"])
	while left > 0.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		left -= dt
		for i in figs.size():
			var at := Vector2(HALL_W * (i + 0.5) / figs.size(), FEET_Y)
			figs[i].walk_to(at - Vector2(SPEED * maxf(left, 0.0), 0.0), SPEED * dt, 1.0)
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_o["out"]))
	get_tree().quit()
