# Sonda zejścia na dno głębi: prawdziwa oferta zejścia z 7. piętra (run.phase.offer.paths) na drukach „Co dalej?”.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 5 res://tests/scenes/floor_paths_probe.tscn -- --walked=hell,hell --shot=<plik.png>
# --walked=<rodzaje 6. i 7. piętra>; --deals=<id umów z data/side_deals>; --mid – okazja w połowie
#   piętra (dwie karty); --lang=pl|en. Bez --shot ekran zostaje.
extends "res://tests/scenes/phase_hud_probe.gd"

const FLOOR := 7


func _setup() -> void:
	_arg.merge({"walked": "hell,hell", "deals": "", "shot": ""}, false)
	_flags.append("--real")
	await super._setup()
	_hud.sign_view.clear()
	var p := Run.phase
	p.deep_open = true
	p.depths_total = PhaseSystem.Depth.deep()
	p.depth = FLOOR
	p.paths.walked.assign(str(_arg["walked"]).split(",", false))
	for id: String in str(_arg["deals"]).split(",", false):
		Run.side_deals.accept(id)
	p.wave_idx = 0 if "--mid" in _flags else p.plan.size() - 1
	p._open_offer()
	print("szanse: %s" % [p.paths.options(FLOOR + 1)])
	if _arg["shot"] == "":
		return
	await _wait(1.2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shot"]))
	get_tree().quit()
