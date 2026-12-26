# Sonda samouczka (26.12.2026): prawdziwa gra (main.tscn), droga od pytania samymi akcjami GameAPI, zrzuty 1920×1080
# kroków i wtrąceń po `id` z data/tutorial/steps.json (`ask` – pytanie, `ring` – połączenie przychodzące, `all`).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --fixed-fps 12 --path . \
#   res://tests/scenes/tutorial_probe.tscn -- --step=lever,build --shots=<katalog> [--lang=en] [--motion=reduced]
#   [--open=1 – w kroku build otwarta zakładka MASZYNY] [--half – w połowie obrysu] [--tick – odhaczenie kroku]
#   [--menu=main|pause] [--seed=N] [--spin – między krokami kręci automatem: wtrącenia a_*]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
## Czynność gracza dla kroku albo wtrącenia bez DALEJ (jak w test_tutorial_system.gd).
const DO := {
	"lever": [&"pull_lever"], "build": [&"build_machine"], "start_wave": [&"start_wave"], "break": [&"start_wave"],
	"battle_pull": [&"battle_pull"], "start_horde": [&"start_horde"], "reward": [&"pick_reward"],
	"offer": [&"descend_floor"], "a_bonus": [&"pull_lever"], "a_survivor": [&"reels_survivor_pick"],
	"a_decree": [&"pick_shackle"], "a_event": [&"side_deal_decline"],
}
const ANY: Array = [&"start_wave", &"start_horde", &"pick_reward", &"pick_shackle", &"side_deal_decline",
	&"leave_shop"]
const LIMIT := 60000

var _args := {"step": "lever", "shots": "", "lang": "pl", "seed": "11", "open": "0", "menu": ""}
var _want: Array = []
var _done: Array[String] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	_want = Array(str(_args["step"]).split(","))
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _args.get("motion", "") == "reduced"
	Meta.reset()
	MainMenuScreen.skip_intro = true
	TranslationServer.set_locale(_args["lang"])
	DB.balance.override("ui.tutorial_char_s", 0.002)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _hub() -> Node:
	return get_tree().get_first_node_in_group(&"tutorial_hub")


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _wants(id: String) -> bool:
	return (_want.has("all") or _want.has(id)) and not _done.has(id)


func _run() -> void:
	await _wait(0.5)
	if _args["menu"] == "main":
		await _shot("menu")
	_act([&"next_life"])
	await _wait(1.0)
	if _wants("ask"):
		await _shot("ask")
	_act([&"tutorial_start"])
	await _wait(2.0)
	if _wants("ring"):
		await _shot("ring")
	_act([&"tutorial_answer_call"])
	Rng.set_seed(int(_args["seed"]))
	await _play()
	print("ZROBIONE ", _done)
	get_tree().quit()


func _play() -> void:
	for i in LIMIT:
		var t := Run.tutorial.to_json()
		if not t["active"] or not _want.has("all") and _want.all(func(w: String) -> bool: return _done.has(w)):
			return
		var id := str(t["aside"]) if t["aside"] != "" else (str(t["step"]) if t["text_key"] != "" else "")
		if id == "start_wave" and _args.has("force"):
			await _force(str(_args["force"]))
			_args.erase("force")
			continue
		if id != "" and _wants(id):
			await _show(id, t)
			continue
		if bool(t["next_enabled"]):
			_act([&"tutorial_next"])
		elif bool(t["pauses"]) or not _args.has("spin") or i % 4 == 0 or not _act([&"pull_lever", &"battle_pull"]):
			_act(DO.get(id, ANY))
		if Run.is_alive:
			GameAPI.advance(1 if bool(t["pauses"]) else 5)
		if i % 40 == 39:
			await get_tree().process_frame


## Rzadkie wtrącenia na żądanie: worek bębnów z jednym symbolem, druk kontrolera albo alarm zegara.
func _force(what: String) -> void:
	await _wait(3.0)
	match what:
		"a_bonus", "a_survivor":
			var sym := "skull" if what == "a_bonus" else "survivor"
			var bag: Array = DB.balance.get_value("reels.symbols", [])
			DB.balance.override("reels.symbols", bag.filter(func(d: Dictionary) -> bool: return str(d["id"]) == sym))
			_act([&"pull_lever"])
		"a_decree":
			Run.years_sys.open_visit_offer(1)
		"a_alarm":
			var alarm := float(DB.balance.get_value("hourglass.alarm_threshold_s", 60.0))
			Run.sand_ticks = DB.balance.s_to_ticks(alarm + 1.0)
			GameAPI.advance(40)


func _show(id: String, t: Dictionary) -> void:
	var tag := "%02d_%s" % [int(t["index"]), id]
	if not await _settle(id):
		_done.append(id)
		print("BEZ OKNA ", id)
		return
	if _args["menu"] == "pause":
		_act([&"open_menu"])
		await _wait(0.8)
	if hub_forms(t):
		await _wait(2.5)
	await _shot(tag)
	if id == "build" and _args["open"] == "1":
		var tabs := (get_tree().root.find_children("SidePanel", "SidePanelJ4", true, false)[0] as SidePanelJ4).tabs()
		tabs.open(&"machines")
		await _wait(1.2)
		await _settle(id)
		await _shot(tag + "_otwarte")
	_done.append(id)
	if id == "a_bonus":
		await _pull()
		return
	if _args.has("tick") and DO.has(id):
		_act(DO[id])
		await _wait(0.4)
		await _shot(tag + "_ptaszek")


## Czeka, aż okno rozmowy stanie z całym tekstem, a obrys i ręka będą gotowe.
func _settle(id: String) -> bool:
	for i in 400:
		await get_tree().process_frame
		var t := Run.tutorial.to_json()
		if str(t["aside"] if t["aside"] != "" else t["step"]) != id:
			return false
		var hub := _hub()
		var b: Control = hub.call_screen.bubble if hub.call_screen.bubble != null else hub.live.bubble
		if id != "hello" and hub.call_screen.bubble != null:
			continue
		if not b.is_visible_in_tree() or b.typing() or hub._cheer > 0.0 or hub.call_screen.leaving() \
				or not hub._sig.begins_with("%s|%s|" % [t["step"], t["aside"]]) and hub.call_screen.bubble == null:
			continue
		if hub.mark.visible and not hub.mark.settled():
			if not (_args.has("half") and hub.mark._t > 0.55):
				continue
		return true
	var h := _hub()
	print("NIE STANELO ", id, " bebny=", h.targets.panel.reels().busy(), " bonus=", h.targets.bonus_playing(),
		" plansza=", h.targets.covered(), " hud=", h.targets.hud().late, h.targets.hud().hold.active(),
		h.targets.hud().pay.pending() if h.targets.hud().pay != null else false)
	return true


## Bonus kręci się wajchą na ekranie – gra musi go dograć, zanim sonda pójdzie dalej.
func _pull() -> void:
	_act([&"pull_lever"])
	for i in 600:
		await get_tree().process_frame
		if not Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM):
			return


func hub_forms(t: Dictionary) -> bool:
	return _hub()._on_form(t["highlight"])


func _act(ids: Array) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if ids.has(a["id"]) and bool(a["enabled"]):
			return bool(GameAPI.decide({"id": a["id"], "params": a.get("params", {})})["ok"])
	return false


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var hub := _hub()
	print("ZRZUT %s okno=%s cele=%s palec=%s" % [n, hub.live.rects() if hub.live.visible else [], hub.mark.rects,
		hub.mark.hand.tip])
	if _args["shots"] != "":
		get_viewport().get_texture().get_image().save_png("%s/krok_%s.png" % [_args["shots"], n])
