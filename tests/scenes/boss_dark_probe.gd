# Przyciemnione figury bossów (2.01.2027): na posadzce sali stoi obok siebie wygląd zwykły i przyciemniony (materiał,
# kontur i rozmiar z gry, bez dymu). Zrzut na bossa albo film marszu.
#   HOME=<własny> GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/boss_dark_probe.tscn --fixed-fps 10 -- --shots=<kat>
#     [--film=boss_main,boss_fig_the_clog --s=3] z --write-movie <avi>; [--only=<id>,…] [--room=room_floor_cellar_v3]
extends Control

const LOOKS := {"boss_fig_iron_stoker": "boss_fig_iron_stoker_bordo"}
const ARTS: Array[String] = ["boss_main", "boss_mini", "boss_fig_iron_stoker", "boss_fig_boiler_warden",
	"boss_fig_overtime", "boss_fig_bell_bailiff", "boss_fig_distiller", "boss_fig_the_clog", "boss_fig_triple_seven",
	"boss_fig_turned_back", "boss_fig_angel_nimbus", "boss_fig_angel_sulphur"]
const AT: Array[Vector2] = [Vector2(460, 860), Vector2(1100, 860)]
const SPEED := 45.0

var _o := {"shots": "", "film": "", "s": "3", "only": "", "room": "room_floor_cellar_v3"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = false
	add_child(UiAssets.sprite(StringName(_o["room"])))
	_run.call_deferred()


func _run() -> void:
	var list: Array = str(_o["film"] if _o["film"] != "" else _o["only"]).split(",", false)
	for art: String in (ARTS if list.is_empty() else list):
		var figs: Array[BossFigure] = []
		for i in 2:
			var fig := BossFigure.new()
			add_child(fig)
			fig.enter({"figure": art if i == 0 else String(LOOKS.get(art, art + "_ciemny")), "kind": "mini"})
			fig.walk_to(AT[i], 0.0, 1.0)
			figs.append(fig)
		if _o["film"] == "":
			for i in 8:  # wejście ma cztery kroki krycia
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_o["shots"], art])
			print(art)
		else:
			await _walk(figs)
		for fig in figs:
			fig.queue_free()
	get_tree().quit()


func _walk(figs: Array[BossFigure]) -> void:
	var t := 0.0
	while t < float(_o["s"]):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		for i in 2:
			figs[i].walk_to(AT[i] + Vector2(SPEED * (t - float(_o["s"]) * 0.5), 0.0), SPEED * dt, 1.0)
