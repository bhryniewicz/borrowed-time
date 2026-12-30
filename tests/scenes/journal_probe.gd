# Sonda prawego panelu i Dziennika (28.12.2026): złota ikona, Statystyki, Stwory, start fali, przystanek Sklepu
# i wyjście paskiem trasy.
# Liczby statystyk i część spotkań wpisuje sonda; stan gry prawdziwy. Klika prawdziwą myszą.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/journal_probe.tscn -- --shots=<kat> [--locale=en]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const MAX_STEPS := 4000
const DAMAGE := {"horn_crusher": 4820, "salt_pump": 3175, "exorcism_bell": 1240, "relic_mill": 860,
	"resonance_cage": 300, "soul_separator": 41}
const SPELLS := {"bolt": [910, 6], "blast": [1480, 4], "mark": [0, 5], "repair": [0, 2], "blood_rain": [0, 3]}
const DECISIONS := ["pick_reward", "side_deal_decline", "boss_card_done", "descend_floor", "choice_pick",
	"choose_event_door"]

var _dir := ""
var _panel: SidePanelJ4


func _ready() -> void:
	var locale := "pl"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_dir = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			locale = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Meta.reset()
	TranslationServer.set_locale(locale)
	add_child(MAIN.instantiate())
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	GameAPI.decide({"id": "begin_life", "params": {"seed": 11}})
	await _wait(1.0)
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	await _settled()
	_mouse(Vector2(700, 600))
	await _shot("1_spoczynek")
	var id := 900
	for def: String in DAMAGE:
		id += 1
		Run.journal.machines[id] = {"def": def, "damage": DAMAGE[def], "kills": 3}
	for s: String in SPELLS:
		Run.journal.spells[s] = {"damage": SPELLS[s][0], "kills": 0, "casts": SPELLS[s][1]}
	for key: String in ["light", "medium", "contrite", "boss:mini", "boss:overtime"]:
		Meta.bestiary[key] = 7 * (key.length() % 5) + 1
	Meta.bestiary_new.append_array(["medium", "boss:overtime"])
	EventBus.emit(&"journal_discovered", {"id": "medium", "kind": "creature", "group": "common", "name_key": "",
		"new_count": 2})
	await _wait(3.3)
	await _shot("2_nowe")
	await _press(_panel.tabs().button(&"journal"))
	await _wait(1.5)
	await _shot("3_stwory")
	print("po otwarciu: nowe=", Meta.bestiary_new, " swieci=", _panel.tabs().button(&"journal").fresh)
	await _press(_panel.find_child("Stone_stats", true, false) as Control)
	await _wait(1.0)
	await _shot("4_statystyki")
	await _press(_panel.tabs().button(&"journal"))
	await _wait(1.0)
	if await _until_shop():
		await _wait(2.5)
		await _shot("5_sklep")
		print("sklep: ", _panel.tabs().open_tab)
		await _press(_panel.tabs().find_child("Gate", true, false) as Control)
		await _wait(2.0)
		await _shot("6_po_sklepie")
		print("po wyjsciu: faza=", Run.phase.phase, " otwarte=", _panel.tabs().open_tab)
	else:
		print("nie doszlo do Sklepu: ", Run.phase.phase)
	get_tree().quit()


func _until_shop() -> bool:
	for i in MAX_STEPS:
		if Run.phase.phase == PhaseSystem.SHOP:
			return true
		if not Run.is_alive:
			return false
		var play: Dictionary = Run.phase.play.to_json()
		if bool(play["waiting"]):
			GameAPI.decide({"id": play["action"]})
		GameAPI.decide({"id": "debug_skip_phase"})
		for a: Dictionary in GameAPI.available_actions():
			if String(a["id"]) in DECISIONS and a["enabled"]:
				GameAPI.decide({"id": a["id"], "params": a["params"]})
				break
		await get_tree().process_frame
	return false


## Plansza piętra zeszła, czas wpadł do licznika, przycisk stoi.
func _settled() -> void:
	for i in 600:
		await get_tree().process_frame
		if not SceneTransition3D.covering(get_tree()) and not Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
				and StartButton.of(self).ready_to_press():
			break
	await _wait(0.6)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _mouse(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = Vector2.ONE
	Input.parse_input_event(m)
	get_viewport().warp_mouse(at)


func _press(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	_mouse(at)
	await _wait(0.2)
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		Input.parse_input_event(b)
		await _wait(0.1)
	_mouse(Vector2(700, 1060))


func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, n])
	RenderingServer.render_loop_enabled = false  # programowy OpenGL jest wolny
	print(n, " ", Run.phase.phase, " ", Run.phase.play.to_json())
