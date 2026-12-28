# Sonda „Co dalej?” z pieczęcią firmy (FloorFirm) w prawdziwej grze: podpisuje umowy, dochodzi do oferty zejścia na
# piętrze 1 i stawia prawdziwą mysz na pieczęci na karcie „Schodzę” (dymka ma nie być).
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/floor_firm_probe.tscn -- --real --firm=nimbus --shot=<plik.png>
# Opcje: --firm=nimbus|sulphur (bez niej: bez umów); --n=1|2 – ile umów; --no-hover; --lang=pl|en; --shot=<plik>.
#   --deep – glebia otwarta: oferta po bossie glownym (Zamykam zlecenie / Schodze glebiej).
# Wypisuje run.phase.offer.firm i run.side_deals.ally.
extends "res://tests/scenes/phase_hud_probe.gd"

const DEALS := {"nimbus": ["merit_bonus", "staff_rate"], "sulphur": ["overpressure", "head_contract"]}


func _setup() -> void:
	_arg.merge({"firm": "", "n": "2", "shot": ""}, false)
	_arg["phase"] = PhaseSystem.PREP_START
	await super._setup()
	RenderingServer.render_loop_enabled = false  # do zrzutu nie rysuje: programowy OpenGL jest wolny
	var ids: Array = DEALS.get(_arg["firm"], [])
	for id: String in ids.slice(0, int(_arg["n"])):
		Run.side_deals.accept(id)
	_hud.sign_view.clear()
	if "--deep" in _flags:
		_to_base_boss()
	else:
		_skip_to(PhaseSystem.REWARD, 1, 1)
		Run.phase.decide(PhaseReward.ACTION_PICK, {"id": Run.phase.reward.choices[0]})
	var s := _hud.offer.screen
	while s.state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame
	print(JSON.stringify([PhaseSystem.Readout.offer(Run.phase)["firm"], Run.side_deals.to_json()["ally"]]))
	await _wait(1.0)
	RenderingServer.render_loop_enabled = true
	var seal := s.forms()[-1].find_child("FirmSeal", true, false) as Control
	if seal != null and not "--no-hover" in _flags:
		_target = seal.get_global_rect().get_center()
		for i in 12:
			_move(_target + Vector2(i % 2, 0))
			await get_tree().process_frame
	await _wait(1.5)
	if _arg["shot"] != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(_arg["shot"]))
	get_tree().quit()


func _to_base_boss() -> void:
	Run.phase.deep_open = true
	var base := Run.phase.depths_total
	for d in base:
		_skip_to(PhaseSystem.PREP_START, 1, d + 1)
	_skip_to(PhaseSystem.OFFER, Run.phase.plan.size(), base)


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
