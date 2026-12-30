# Sonda samouczka (26.12.2026): prawdziwa gra (main.tscn), droga od pytania samymi akcjami GameAPI, zrzuty 1920×1080
# kroków i wtrąceń po `id` z data/tutorial/steps.json (`ask` – pytanie, `ring` – połączenie przychodzące,
# `hello` – pierwsza kwestia w dużym oknie, `clock` i dalej – punkty w rogu, `all`).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --fixed-fps 12 --path . \
#   res://tests/scenes/tutorial_probe.tscn -- --step=lever,build --shots=<katalog> [--lang=en] [--motion=reduced]
#   [--open=1 – w kroku build otwarta zakładka MASZYNY] [--half – w połowie obrysu]
#   [--film – klatki rysowania kółek]
#   [--menu=main|pause] [--seed=N] [--spin – między krokami kręci automatem: wtrącenia a_*]
#   [--clicks – TAK, ODBIERZ, DALEJ i wskazane elementy klika prawdziwa mysz; wypisuje KLIK OK / KLIK NIC]
#   [--answer=yes|no – klik w pole pytania, zrzut z odciskiem i koniec (do filmu z --write-movie)]
#   krok `bye` – pożegnanie po szkoleniu
#   [--force=life_end – od razu koniec zlecenia i raport]
#   [--replay – start z Ustawień („Powtórz szkolenie”), bez pytania]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const VIEWS := preload("res://scripts/ui/tutorial/call_screen.gd").View
## Czynność gracza dla kroku albo wtrącenia bez DALEJ (jak w test_tutorial_system.gd).
const DO := {
	"lever": [&"pull_lever"], "build": [&"build_machine"], "start_wave": [&"start_wave"], "go_next": [&"advance_room"],
	"break": [&"start_wave"],
	"battle_pull": [&"battle_pull"], "start_horde": [&"start_horde"], "reward": [&"pick_reward"],
	"offer": [&"descend_floor"], "a_bonus": [&"pull_lever"], "a_survivor": [&"reels_survivor_pick"],
	"a_decree": [&"pick_shackle"], "a_event": [&"side_deal_decline"],
	"a_choice": [&"choice_pick"],
}
const ANY: Array = [&"start_wave", &"start_horde", &"pick_reward", &"pick_shackle", &"side_deal_decline",
	&"choice_pick", &"leave_shop", &"advance_room", &"descend_floor", &"close_order"]
const LIMIT := 60000

var _args := {"step": "lever", "shots": "", "lang": "pl", "seed": "11", "open": "0", "menu": ""}
var _want: Array = []
var _done: Array[String] = []
var _over := {}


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


## Wypisuje raz na krok i element, że druk albo kamerka stoi na wskazanym miejscu (po wjeździe).
func _process(_delta: float) -> void:
	var hub := _hub()
	if hub == null or not hub.mark.visible or not hub.live.visible or hub.live._note_t < 1.0:
		return
	var r: Array[Rect2] = hub.live.rects()
	for m: Rect2 in hub.mark.rects:
		for i in r.size():
			var key := "%s %s %s %d" % [Run.tutorial.to_json()["step"], Run.tutorial.aside, hub._part, i]
			if r[i].intersects(m) and not _over.has(key):
				_over[key] = true
				print("NACHODZI %s okno=%s cel=%s" % [key, r[i], m])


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
	Meta.tutorial_replay = _args.has("replay")
	_act([&"next_life"])
	await _wait(1.0)
	if _wants("ask"):
		await _shot("ask")
	if _args.has("answer"):
		await _answer(str(_args["answer"]))
		return
	if _args.has("replay"):
		print("POWTORKA pytanie=%s" % (_hub().call_screen.view == VIEWS.ASK))
	elif _args.has("clicks"):
		await _click(_hub().call_screen.ask.choices[0].get_global_rect().get_center())
	else:
		_act([&"tutorial_start"])
	for i in 600:  # pieczątka i plansza piętra schodzą, dopiero potem dzwoni
		if _hub().call_screen.view == VIEWS.RING:
			break
		await get_tree().process_frame
	await _wait(2.0)
	if _wants("ring"):
		await _shot("ring")
	if _args.has("clicks"):
		await _click(_hub().call_screen.buttons[0].get_global_rect().get_center())
		print("KLIK %s ODBIERZ" % ("OK" if Run.tutorial.to_json()["call_state"] == "call" else "NIC"))
	_act([&"tutorial_answer_call"])
	Rng.set_seed(int(_args["seed"]))
	await _play()
	if _wants("bye"):
		await _wait(1.5)
		await _shot("bye")
	print("ZROBIONE ", _done)
	get_tree().quit()


func _answer(what: String) -> void:
	var ask: Control = _hub().call_screen.ask
	await _click(ask.choices[0 if what == "yes" else 1].get_global_rect().get_center())
	while is_instance_valid(ask) and ask._stamp_t < ask.UP_S + SurvivorForm.LIFT_S + 0.1:
		await get_tree().process_frame
	await _shot("ask_" + what)
	await _wait(1.2)
	print("ODPOWIEDZ %s ekran=%s" % [what, GameAPI.between_screen])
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
		"life_end":
			GameAPI.end_life(&"level_closed")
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
	if hub_forms(t):  # druki wjeżdżają, potem kółko dookoła każdego
		await _wait(2.5)
		await _settle(id)
	await _shot(tag)
	if id == "build" and _args["open"] == "1":
		var tabs := (get_tree().root.find_children("SidePanel", "SidePanelJ4", true, false)[0] as SidePanelJ4).tabs()
		tabs.open(&"machines")
		await _wait(1.2)
		await _settle(id)
		await _shot(tag + "_otwarte")
		var ms := tabs.find_child("MachinesScreen", true, false) as MachinesScreen
		ms.build(&"horn_crusher")  # 27.12.2026: po pieczątce gniazda w sali
		ms.finish_stamp()
		await _wait(1.0)
		await _settle(id)
		await _shot(tag + "_gniazda")
	_done.append(id)
	if _args.has("clicks"):
		await _press(id, t)
		for i in 4:  # budowa: zębatka → druk → pieczątka → gniazdo, za każdym razem nowy cel
			if id != "build" or str(Run.tutorial.to_json()["step"]) != id:
				return
			await _wait(2.5)
			await _settle(id)
			await _shot("%s_klik%d" % [tag, i + 1])
			await _press(id, Run.tutorial.to_json())
		return
	if id == "a_bonus":
		await _pull()
		return


## Czeka, aż okno rozmowy stanie z całym tekstem, a obrys i ręka będą gotowe.
func _settle(id: String) -> bool:
	var film := 0
	for i in 400:
		await get_tree().process_frame
		if _args.has("film") and _hub().mark.visible and film < 16:
			await _shot("%s_film%02d" % [id, film])
			film += 1
		var t := Run.tutorial.to_json()
		if str(t["aside"] if t["aside"] != "" else t["step"]) != id:
			return false
		var hub := _hub()
		var b: Control = hub.call_screen.bubble if hub.call_screen.bubble != null else hub.live.bubble
		if id != "hello" and hub.call_screen.bubble != null:
			continue
		if not b.is_visible_in_tree() or b.typing() or hub.call_screen.leaving() \
				or not hub._sig.begins_with("%s|%s|" % [t["step"], t["aside"]]) and hub.call_screen.bubble == null:
			continue
		if hub.mark.visible and not hub.mark.settled():
			if not (_args.has("half") and hub.mark.progress() > 0.45):
				continue
		return true
	var h := _hub()
	print("NIE STANELO ", id, " bebny=", h.targets.panel.reels().busy(), " bonus=", h.targets.bonus_playing(),
		" plansza=", h.targets.covered(), " hud=", h.targets.hud().late, h.targets.hud().hold.active(),
		h.targets.hud().pay.pending() if h.targets.hud().pay != null else false)
	return true


## Prawdziwy klik myszą: ruch, wciśnięcie, puszczenie.
func _click(at: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	Input.parse_input_event(mv)
	for down: bool in [true, false]:
		await get_tree().process_frame
		await get_tree().process_frame
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.position = at
		mb.global_position = at
		Input.parse_input_event(mb)
	await get_tree().process_frame
	await get_tree().process_frame


## --clicks: klik w DALEJ albo w zakreślony element; mówi, czy szkolenie poszło dalej (jak nie – zrobi to akcja).
func _press(id: String, t: Dictionary) -> void:
	var hub := _hub()
	var b: Control = hub.call_screen.bubble if hub.call_screen.bubble != null else hub.live.bubble
	var what := "DALEJ"
	var at := Vector2.ZERO
	if bool(t["next_enabled"]):
		at = b.next.get_global_rect().get_center()
	elif not hub.mark.rects.is_empty():
		what = "cel"
		at = (hub.mark.rects[-1] as Rect2).get_center()
	else:
		print("KLIK BEZ CELU ", id)
		return
	var part := str(hub._part)
	await _click(at)
	for i in 40:
		await get_tree().process_frame
		if str(hub._part) != part:
			print("KLIK OK %s %s → %s" % [id, part, hub._part])
			return
		var n := Run.tutorial.to_json()
		if not n["active"] or str(n["step"]) != str(t["step"]) or str(n["aside"]) != str(t["aside"]):
			print("KLIK OK %s (%s %s)" % [id, what, at.round()])
			return
	print("KLIK NIC %s (%s %s)" % [id, what, at.round()])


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
	print("ZRZUT %s okno=%s cele=%s" % [n, hub.live.rects() if hub.live.visible else [], hub.mark.rects])
	if _args["shots"] != "":
		get_viewport().get_texture().get_image().save_png("%s/krok_%s.png" % [_args["shots"], n])
