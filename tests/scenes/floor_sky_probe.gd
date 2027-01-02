# Sonda planszy wejścia na piętro wg jego ścieżki (scripts/ui/transitions/floor_title.gd): prawdziwe zejście z piętra
# base na pierwsze piętro głębi, rodzaj piętra wymuszony wagami.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/floor_sky_probe.tscn -- --real --path=nimbus --shot=<plik.png>
# --path=hell|nimbus|sulphur|wander; --to=<n> – piętro docelowe (domyślnie pierwsze pod base); --lang=pl|en;
# --seconds=<s> – jak długo stoi plansza (film; domyślnie z danych);
# bez --shot gra zostaje.
extends "res://tests/scenes/phase_hud_probe.gd"

const HUB := preload("res://scripts/ui/transitions/_hub.gd")
const KEY := "phase.floor_paths.kinds.%s.weight"


func _setup() -> void:
	_arg.merge({"path": "nimbus", "shot": "", "to": "0", "seconds": "0"}, false)
	await super._setup()
	_hud.sign_view.clear()
	for id: String in PhaseSystem.FloorPath.kinds():
		DB.balance.override(KEY % id, 1000.0 if id == _arg["path"] else 0.0)
	if float(_arg["seconds"]) > 0.0:
		DB.balance.override("phase.transitions.floor_title_seconds", float(_arg["seconds"]))
	var p := Run.phase
	p.deep_open = true
	p.depths_total = PhaseSystem.Depth.deep()
	p.depth = maxi(PhaseSystem.Depth.base(), int(_arg["to"]) - 1)
	p.wave_idx = p.plan.size() - 1
	p._open_offer()
	await _wait(0.5)
	_hud.offer.drop()
	GameAPI.decide({"id": PhaseSystem.ACTION_DESCEND})
	var hub := get_tree().root.find_child("Transitions", true, false) as HUB
	print("piętro %d, ścieżka %s, plansza %s" % [p.depth, p.paths.current(), hub.title._art])
	if _arg["shot"] == "":
		return
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shot"]))
	get_tree().quit()
