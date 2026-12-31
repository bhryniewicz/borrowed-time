# Sonda jackpota wielkiego bębna w prawdziwej grze: rzut kliknięty wajchą, pokaz sejfu, wybór perka na drukach, stempel,
# pasek perków z nowym poziomem.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/jackpot_probe.tscn -- --real --shots=<katalog> [--lang=pl|en] [--rm]
#     [--perks=careful_hands:1,force_annex:2] [--seed=<n>] [--pick=<druk od 0>]
# Zrzuty: jackpot_sejf, jackpot_wybor, jackpot_najechanie, jackpot_stempel, jackpot_po.
# Film: --write-movie <out>.avi --fixed-fps 30 bez --shots; na stdout `KADR <klatka> <chwila>`.
extends "res://tests/scenes/phase_hud_probe.gd"

const JACKPOT := "jackpot"

var _screen: ChoiceFullscreen


func _setup() -> void:
	_arg.merge({"seed": "5", "pick": "0"}, false)
	if _arg["perks"] == "0":
		_arg["perks"] = "careful_hands:1,force_annex:2,quartz_seed:1"
	var levels := {}
	for p: String in str(_arg["perks"]).split(",", false):
		levels[p.get_slice(":", 0)] = maxi(1, int(p.get_slice(":", 1)))
	DB.balance.override("reels.bonus.symbols", (DB.balance.get_value("reels.bonus.symbols") as Array).map(
		func(s: Dictionary) -> Dictionary: return s.merged({"weight": int(s["id"] == JACKPOT)}, true)))
	GameAPI.start_life({"seed": int(_arg["seed"]), "perks": levels.keys(), "perk_levels": levels, "overrides": {
		"phase.enabled": true, "phase.transitions.start_title": false,
		"reels.bonus.symbols": DB.balance.get_value("reels.bonus.symbols")}})
	Run.earn(&"blood", 400, &"probe")
	_build_traps()
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_cursor = ProbeCursor.add_to(self, REST)
	_screen = (get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow).jackpot
	await _wait(1.0)
	await _throw()
	await _show()
	await _choose()
	get_tree().quit()


## Maszyna od razu w trybie bonusu (jak po wczytaniu zapisu) i klik w gałkę.
func _throw() -> void:
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	var bonus := get_tree().root.find_child("ReelBonus", true, false) as ReelBonus
	bonus.reset_from_snapshot()
	await _wait(1.0)
	_mark("start")
	var lever := _lever()
	_target = lever.get_global_transform_with_canvas() * (SidePanelSlots.rect("lever_knob_c").position
		- SidePanelSlots.rect("lever").position)
	await _wait(1.0)
	_click()
	_target = REST
	while int(bonus.drum._st) != ReelBonusDrum.St.PRIZE:
		await get_tree().process_frame
	_mark("sejf")


func _show() -> void:
	await _wait(1.5)
	await _shot("jackpot_sejf")
	while _screen.state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame
	_mark("wybor %s" % str(Run.jackpot.options.map(func(o: Dictionary) -> String:
		return "%s %d-%d" % [o["perk"], o["level_from"], o["level_to"]])))
	await _wait(1.6)
	await _shot("jackpot_wybor")


func _choose() -> void:
	_target = _screen.forms()[int(_arg["pick"])].get_global_rect().get_center()
	await _wait(1.4)
	await _shot("jackpot_najechanie")
	_click()
	_mark("klik")
	await _wait(0.6)
	await _shot("jackpot_stempel")
	_target = REST
	while GameAPI.overlay() == Hourglass.PAUSE_JACKPOT:
		await get_tree().process_frame
	await _wait(2.0)
	_mark("po %s" % str(Run.perk_levels))
	await _shot("jackpot_po")


func _mark(what: String) -> void:
	print("KADR %d %s" % [Engine.get_frames_drawn(), what])


func _shot(file: String) -> void:
	if not _arg.has("shots"):
		return
	DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))
