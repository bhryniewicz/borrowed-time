# Sonda samouczka (26.12.2026): prawdziwa gra (main.tscn), droga od pytania akcjami GameAPI do kroku `--step=N` (1–20;
# 0 – pytanie, -1 – połączenie przychodzące), zrzut 1920×1080. Kilka kroków naraz: `--step=2,3,5`.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/tutorial_probe.tscn -- --step=3 --shots=<katalog> [--lang=pl] [--motion=reduced] [--open=1 –
#   otwarta zakładka MASZYNY w kroku build] [--menu=main|pause] [--typing – zrzut w trakcie pisania]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SEED := 11
## Czynność gracza dla kroku albo wtrącenia bez DALEJ (jak w test_tutorial_system.gd).
const DO := {
	"lever": [&"pull_lever"], "build": [&"build_machine"], "start_wave": [&"start_wave"], "break": [&"start_wave"],
	"battle_pull": [&"battle_pull"], "start_horde": [&"start_horde"], "reward": [&"pick_reward"],
	"offer": [&"descend_floor"], "a_bonus": [&"pull_lever"], "a_survivor": [&"reels_survivor_pick"],
	"a_decree": [&"pick_shackle"],
}
const ANY: Array = [&"start_wave", &"start_horde", &"pick_reward", &"pick_shackle", &"side_deal_decline"]

var _shots := ""
var _steps: Array[int] = [1]
var _open := false
var _menu := ""
var _typing := false


func _ready() -> void:
	var lang := "pl"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--step="):
			_steps.clear()
			for s in v.split(","):
				_steps.append(int(s))
		elif a.begins_with("--shots="):
			_shots = v
		elif a.begins_with("--lang="):
			lang = v
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--open="):
			_open = v == "1"
		elif a.begins_with("--menu="):
			_menu = v
		elif a == "--typing":
			_typing = true
	Save.enabled = false
	Settings.persist = false
	Meta.reset()
	MainMenuScreen.skip_intro = true
	TranslationServer.set_locale(lang)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _hub() -> Node:
	return get_tree().get_first_node_in_group(&"tutorial_hub")


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	await _wait(0.5)
	if _menu == "main":
		await _shot("menu")
	_act([&"next_life"])
	await _wait(1.0)
	if 0 in _steps:
		await _shot("00_pytanie")
	_act([&"tutorial_start"])
	await _wait(2.0)
	if -1 in _steps:
		await _shot("00_polaczenie")
	_act([&"tutorial_answer_call"])
	Rng.set_seed(SEED)
	for n in _steps:
		if n < 1:
			continue
		if not await _reach(n):
			push_error("sonda: brak kroku %d (jest %s)" % [n, Run.tutorial.to_json()])
			break
		await _show(n)
	get_tree().quit()


func _reach(n: int) -> bool:
	for i in 6000:
		var t := Run.tutorial.to_json()
		if not t["active"] or int(t["index"]) > n:
			return false
		if int(t["index"]) == n and t["text_key"] != "" and t["aside"] == "":
			return true
		if bool(t["next_enabled"]):
			_act([&"tutorial_next"])
		else:
			var id := str(t["aside"]) if t["aside"] != "" else (str(t["step"]) if t["text_key"] != "" else "")
			_act(DO.get(id, ANY))
		if Run.is_alive:
			GameAPI.advance(1 if bool(t["pauses"]) else 5)
		if i % 40 == 39:
			await get_tree().process_frame
	return false


func _show(n: int) -> void:
	var t := Run.tutorial.to_json()
	if _open and t["step"] == "build":
		await _settle()
		var tabs := (get_tree().root.find_children("SidePanel", "SidePanelJ4", true, false)[0] as SidePanelJ4).tabs()
		tabs.open(&"machines")
		await _wait(1.2)
	await _settle()
	if _menu == "pause":
		_act([&"open_menu"])
		await _wait(0.8)
	await _shot("%02d_%s%s" % [n, t["step"], "_otwarte" if _open else ""])


## Czeka, aż okno rozmowy stanie z całym tekstem (sztandar, bębny i przejścia skończone).
func _settle() -> void:
	for i in 300:
		await _wait(0.1)
		var b: Control = _hub().call_screen.bubble if _hub().call_screen.bubble != null else _hub().live.bubble
		if b.is_visible_in_tree() and (_typing or not b.typing()):
			break
	await _wait(0.5)


func _act(ids: Array) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if ids.has(a["id"]) and bool(a["enabled"]):
			return bool(GameAPI.decide({"id": a["id"], "params": a.get("params", {})})["ok"])
	return false


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var live: Control = _hub().live
	print("ZRZUT %s okno=%s wskazane=%s" % [n, live.rects() if live.visible else [], _hub().mark.rects])
	if _shots != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, n])
