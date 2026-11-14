# M12: menu glowne i menu pauzy, zapis zycia w toku – logika akcji kind "menu" (wydzielona z GameAPI; stan –
# GameAPI.menu_open / main_menu_open). Bez wezlow: wyjscie z gry = zdarzenie quit_requested (main.gd zamyka).
# Spec: docs/mechaniki/ustawienia_i_zapis.md §3–4, API.md §2.7.
class_name GameMenu
extends RefCounted


## Menu glowne: continue_run, start zycia (next_life / begin_life jak miedzy zyciami), Drzewo Blizn, Krag, quit,
## samouczek. Akcje Drzewa (buy_perk) – na ekranie Drzewa (po open_scar_tree), nie w menu.
static func main_actions(out: Array[Dictionary]) -> void:
	var info := Save.run_info()
	var has := not info.is_empty()
	var c := GameAPI._action(&"continue_run", GameAPI.KIND_MENU, {}, {}, has, &"" if has else GameAPI.WHY_NO_RUN,
		"ACTION_CONTINUE_RUN")
	c["preview"] = info
	out.append(c)
	GameAPI._start_actions(out)
	out.append(GameAPI._action(&"open_scar_tree", GameAPI.KIND_SCREEN, {}, {}, true, &"", "ACTION_OPEN_SCAR_TREE"))
	common_actions(out, false)


## Menu pauzy: resume, main_menu (zapis – tylko gdy wolno zapisac), quit, samouczek.
static func pause_actions(out: Array[Dictionary]) -> void:
	out.append(GameAPI._action(&"resume", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_RESUME"))
	var block := save_block()
	var mm := GameAPI._action(&"main_menu", GameAPI.KIND_MENU, {}, {}, block == &"", block, "ACTION_MAIN_MENU")
	mm["preview"] = {"saves": block == &""}
	out.append(mm)
	out.append(GameAPI._action(&"quit", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_QUIT"))
	tutorial_actions(out)


## Wspolne: select_circle (1..Meta.circle_unlocked), main_menu (miedzy zyciami), quit, samouczek.
static func common_actions(out: Array[Dictionary], between: bool) -> void:
	var cur := GameAPI.next_circle()
	for n in range(1, maxi(1, Meta.circle_unlocked) + 1):
		var chosen := n == cur
		var a := GameAPI._action(&"select_circle", GameAPI.KIND_MENU, {"circle": n}, {}, not chosen,
			GameAPI.WHY_CHOSEN if chosen else &"", "ACTION_SELECT_CIRCLE")
		a["preview"] = {"circle": n, "rule_key": str(DB.circle(n).get("rule_key", "")),
			"rule_args": DB.circle_rule_args(n)}
		out.append(a)
	if between:
		out.append(GameAPI._action(&"main_menu", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_MAIN_MENU"))
	out.append(GameAPI._action(&"quit", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_QUIT"))
	tutorial_actions(out)


## D240: okno samouczka otwarte – tutorial_next {preview: krok}; w zyciu open_menu (menu pauzy: TUTORIAL OFF
## zamyka okno), miedzy zyciami quit + skip/reset_tutorial.
static func tutorial_modal_actions(out: Array[Dictionary], alive: bool) -> void:
	var a := GameAPI._action(&"tutorial_next", TutorialSystem.KIND_ACTION, {}, {}, true, &"", "ACTION_TUTORIAL_NEXT")
	a["preview"] = TutorialSystem.active_json()
	out.append(a)
	if alive:
		out.append(GameAPI._action(&"open_menu", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_OPEN_MENU"))
		return
	out.append(GameAPI._action(&"quit", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_QUIT"))
	tutorial_actions(out)


static func tutorial_actions(out: Array[Dictionary]) -> void:
	var off := Settings.tutorial_skip
	out.append(GameAPI._action(&"skip_tutorial", GameAPI.KIND_MENU, {}, {}, not off,
		GameAPI.WHY_TUTORIAL_OFF if off else &"", "ACTION_SKIP_TUTORIAL"))
	out.append(GameAPI._action(&"reset_tutorial", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_RESET_TUTORIAL"))


## Powod, dla ktorego nie wolno teraz zapisac zycia ("" = wolno): brak zycia, wygrana, nakladka Lat, stol Koperty,
## otwarty ekran (takze Stol bez pauzy – Krag III), pauza inna niz menu (D29: bez zapisu w pauzach decyzji).
static func save_block() -> StringName:
	if not Run.is_alive or Run.machines == null:
		return GameAPI.WHY_NO_LIFE
	if Run.years_sys != null and (Run.years_sys.won or Run.years_sys.overlay() != &""):
		return GameAPI.WHY_DECISION_OPEN
	if Run.envelopes != null and Run.envelopes.busy():
		return GameAPI.WHY_DECISION_OPEN
	if not Run.screens.is_empty():
		return GameAPI.WHY_DECISION_OPEN
	for r in Hourglass.pause_reasons():
		# D240: okno samouczka nie blokuje zapisu (okno sie nie zapisuje – wraca po wczytaniu).
		if r != GameAPI.PAUSE_MENU and r != TutorialSystem.PAUSE_MODAL:
			return GameAPI.WHY_DECISION_OPEN
	return &""


## Akcje menu (decide): {result} albo {ok: false, reason, result} (blad wczytania).
static func decide(id: StringName, listed: Dictionary) -> Dictionary:
	match id:
		&"open_menu":
			return {"result": _open_pause()}
		&"resume":
			return {"result": _close_pause()}
		&"main_menu":
			return {"result": _to_main_menu()}
		&"quit":
			return {"result": _quit()}
		&"continue_run":
			GameAPI.main_menu_open = false
			var res := {"loaded": Save.load_run()}
			if not bool(res["loaded"]):
				enter_main(&"continue_failed")
				return {"ok": false, "reason": "load_failed", "result": res}
			return {"result": res}
		&"select_circle":
			var n := int(listed["params"]["circle"])
			Settings.set_value(&"circle", n)
			EventBus.emit(&"circle_selected", {"circle": n, "unlocked": Meta.circle_unlocked})
			return {"result": {"circle": n}}
		&"skip_tutorial":
			Settings.set_value(&"tutorial_skip", true)
			TutorialSystem.skip_active()
			if Run.tutorial != null:
				Run.tutorial.clear_queue(&"skipped")
			if Run.demon != null and not Run.demon.current.is_empty() \
					and Run.demon.current["kind"] == DemonSystem.KIND_TUTORIAL:
				Run.demon.dismiss()
			return {"result": {"tutorial_skip": true}}
		&"reset_tutorial":
			var cleared := TutorialSystem.reset_flags()
			Settings.set_value(&"tutorial_skip", false)
			Save.save_meta()
			return {"result": {"cleared": cleared}}
	return {"ok": false, "reason": "unknown_menu_action", "result": {}}


## Menu glowne (start gry z main.gd, MAIN MENU, powrot z Drzewa) -> menu_opened {kind: main}.
static func enter_main(source: StringName) -> void:
	GameAPI.main_menu_open = true
	GameAPI.between_screen = &""
	EventBus.emit(&"menu_opened", {"kind": String(GameAPI.MENU_MAIN), "source": String(source),
		"has_run": Save.has_run()})


static func _open_pause() -> Dictionary:
	GameAPI.menu_open = true
	Hourglass.push_pause(GameAPI.PAUSE_MENU)
	var block := save_block()
	EventBus.emit(&"menu_opened", {"kind": String(GameAPI.MENU_PAUSE), "source": "esc", "can_save": block == &"",
		"why_no_save": String(block)})
	return {"menu": String(GameAPI.MENU_PAUSE), "can_save": block == &""}


## Zamyka menu pauzy (resume; takze koniec zycia przy otwartym menu – bez zdarzenia, gdy quiet).
static func close_pause(quiet: bool = false) -> void:
	GameAPI.menu_open = false
	if Hourglass.is_paused_by(GameAPI.PAUSE_MENU):
		Hourglass.pop_pause(GameAPI.PAUSE_MENU)
	if not quiet:
		EventBus.emit(&"menu_closed", {"kind": String(GameAPI.MENU_PAUSE)})


static func _close_pause() -> Dictionary:
	close_pause()
	return {"menu": ""}


## MAIN MENU: w zyciu zapis + suspend(); miedzy zyciami – od razu menu glowne.
static func _to_main_menu() -> Dictionary:
	if Run.is_alive:
		var saved := Save.save_run(&"main_menu")
		suspend()
		enter_main(&"pause_menu")
		return {"saved": saved, "menu": String(GameAPI.MENU_MAIN)}
	GameAPI.pending_unlocks = []
	enter_main(&"between_lives")
	return {"saved": false, "menu": String(GameAPI.MENU_MAIN)}


## QUIT: zapis zycia (jesli wolno; inaczej zostaje ostatni autosave) i Meta -> quit_requested (main.gd zamyka
## gre; headless nikt nie slucha).
static func _quit() -> Dictionary:
	var saved := false
	if Run.is_alive:
		saved = Save.save_run(&"quit")
	if not saved:
		Save.save_meta()
	EventBus.emit(&"quit_requested", {"saved_run": saved, "in_life": Run.is_alive})
	return {"saved": saved, "quit": true}


## Zawiesza zycie w toku bez rozliczenia (po zapisie – MAIN MENU): systemy odlaczone, piasek/pauzy wyzerowane,
## Run.is_alive = false, end_reason suspended. Zapis zycia zostaje (CONTINUE).
static func suspend() -> Dictionary:
	if not Run.is_alive:
		return {}
	var info := {"life": Run.life_index, "tick": Run.tick_count, "sand_s": Hourglass.sand_s()}
	GameAPI.menu_open = false
	GameAPI._paused_screens = []
	Hourglass.reset()
	Run.dispose_systems()
	Run.is_alive = false
	Run.end_reason = &"suspended"
	GameAPI.last_summary = {}
	GameAPI.between_screen = &""
	GameAPI.pending_unlocks = []
	EventBus.emit(&"run_suspended", info)
	return info


## CONTINUE: odtwarza zycie z zapisu (Save.run_to_dict) i je wznawia: run_loaded {life, tick, sand_s, character,
## circle, codec_ok}. save.resume_greeting = kwestia demona save.resume_line_key (false – dziennik jak ciagly
## przebieg).
static func resume_from_save(d: Dictionary) -> Dictionary:
	if Run.is_alive:
		suspend()
	var why := Save.apply_run_dict(d)
	if why != "" and why != "codec":
		return {"ok": false, "why": why}
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	GameAPI._tree_from_menu = false
	GameAPI.between_screen = &""
	GameAPI.last_summary = {}
	GameAPI.pending_unlocks = []
	var st: Variant = JSON.to_native(d.get("state", {}))
	var paused: Array[StringName] = []
	if st is Dictionary:
		for x: Variant in ((st as Dictionary).get("game_api", {}) as Dictionary).get("paused_screens", []):
			paused.append(StringName(str(x)))
	GameAPI._paused_screens = paused
	Save.reset_autosave()
	EventBus.emit(&"run_loaded", {"life": Run.life_index, "tick": Run.tick_count, "sand_s": Hourglass.sand_s(),
		"character": String(Run.character), "circle": Run.circle, "codec_ok": why == ""})
	if bool(DB.balance.get_value("save.resume_greeting", false)) and Run.demon != null:
		Run.demon.say(DemonSystem.KIND_DIALOG, str(DB.balance.get_value("save.resume_line_key", "")))
	return {"ok": true, "life": Run.life_index, "tick": Run.tick_count}


## Stan menu dla UI i botow (snapshot.menu): {open: "" | pause | main, can_save, why_no_save, has_run, run,
## circle, circle_setting, circles_unlocked, tutorial_skip, first_life}.
static func to_json() -> Dictionary:
	var block := save_block()
	var open := ""
	if GameAPI.main_menu_open:
		open = String(GameAPI.MENU_MAIN)
	elif GameAPI.menu_open:
		open = String(GameAPI.MENU_PAUSE)
	return {
		"open": open, "can_save": block == &"", "why_no_save": String(block), "has_run": Save.has_run(),
		"run": Save.run_info(), "circle": GameAPI.next_circle(), "circle_setting": Settings.circle,
		"circles_unlocked": Meta.circle_unlocked, "tutorial_skip": Settings.tutorial_skip,
		"first_life": TutorialSystem.is_first_life(), "circles": circles_json(),
	}


## v3 (wybor Kregu w menu): wszystkie Kregi z danych – {circle, unlocked, chosen, threshold, stage_pcts (ulamki),
## rule_key, rule_args}. Zablokowane tylko do pokazania (select_circle jest tylko dla odblokowanych).
static func circles_json() -> Array:
	var out: Array = []
	var cur := GameAPI.next_circle()
	for n in range(1, DB.circle_count() + 1):
		var c := DB.circle(n)
		out.append({"circle": n, "unlocked": n <= maxi(1, Meta.circle_unlocked), "chosen": n == cur,
			"threshold": float(c.get("threshold", 0.0)), "stage_pcts": (c.get("stage_pcts", []) as Array).duplicate(),
			"rule_key": str(c.get("rule_key", "")), "rule_args": DB.circle_rule_args(n)})
	return out
