# Sonda startu zegara piętra (scripts/ui/clock_start.gd) w prawdziwej grze: menu → życie → czas na środku → licznik,
# a po zjeździe (plansza piętra) to samo na piętrze 2. Zrzut co klatkę od `floor_clock_ready`.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 30 res://tests/scenes/clock_start_probe.tscn -- --shots=<kat>
#     [--floors=2] [--from=1] [--every=3] [--rm] [--tail=s po lądowaniu]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const TAIL_S := 0.5

var _arg := {"shots": "", "floors": "1", "every": "3", "from": "1", "tail": str(TAIL_S)}
var _t := -1.0
var _n := 0
var _done := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_arg[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _arg.has("rm")
	Meta.reset()
	TranslationServer.set_locale("pl")
	add_child(MAIN.instantiate())
	EventBus.floor_clock_ready.connect(func(p: Dictionary) -> void:
		_t = 0.0
		RenderingServer.render_loop_enabled = _shooting()
		print("czas gotowy ", p))
	EventBus.floor_clock_started.connect(func(p: Dictionary) -> void:
		print("%.2f zegar rusza %s, pełny=%s" % [_t, p, Run.sand_ticks == Run.phase.floor_time_ticks]))
	EventBus.sand_changed.connect(func(p: Dictionary) -> void:
		if _t >= 0.0:
			print("%.2f piasek %s" % [_t, p]))
	GameAPI.decide.call_deferred({"id": "begin_life", "params": {"seed": 11}})


func _process(delta: float) -> void:
	if _t < 0.0:
		if _done > 0:
			_descend()
		return
	if _n % int(_arg["every"]) == 0 and _arg["shots"] != "" and _shooting():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/p%d_%03d.png" % [_arg["shots"], _done + 1, _n])
	_n += 1
	_t += delta
	if _t > float(DB.balance.get_value("ui.clock_start.seconds")) + float(_arg["tail"]):
		_t = -1.0
		_n = 0
		_done += 1
		RenderingServer.render_loop_enabled = false  # programowy OpenGL jest wolny, a do piętra 2 daleko
		if _done >= int(_arg["floors"]):
			get_tree().quit()


func _shooting() -> bool:
	return _done + 1 >= int(_arg["from"])


func _descend() -> void:
	if Run.phase.moves.holds() or Run.phase.clock.holds():
		return
	if Run.phase.phase == PhaseSystem.OFFER:
		GameAPI.decide({"id": "descend_floor"})
		return
	GameAPI.decide({"id": "debug_skip_phase"})
	for a: Dictionary in GameAPI.available_actions():
		if String(a["id"]) in ["pick_reward", "side_deal_decline", "boss_card_done", "leave_shop", "choice_pick"] \
				and a["enabled"]:
			GameAPI.decide({"id": a["id"], "params": a["params"]})
			break
