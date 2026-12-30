# M12: menu glowne i menu pauzy, zapis zycia w toku – logika akcji kind "menu" (wydzielona z GameAPI; stan –
# GameAPI.menu_open / main_menu_open). Bez wezlow: wyjscie z gry = zdarzenie quit_requested (main.gd zamyka).
# Spec: docs/mechaniki/ustawienia_i_zapis.md §3–4, API.md §2.7.
class_name GameMenu
extends RefCounted


## Menu glowne: continue_run, abandon_run (zapisane zlecenie),
## start zycia (next_life / begin_life jak miedzy zyciami – StartFlow), Kurs udzialow, quit.
static func main_actions(out: Array[Dictionary]) -> void:
	var info := Save.run_info()
	var has := not info.is_empty()
	var c := GameAPI._action(&"continue_run", GameAPI.KIND_MENU, {}, {}, has, &"" if has else GameAPI.WHY_NO_RUN,
		"ACTION_CONTINUE_RUN")
	c["preview"] = info
	out.append(c)
	var ab := GameAPI._action(&"abandon_run", GameAPI.KIND_MENU, {}, {}, has, &"" if has else GameAPI.WHY_NO_RUN,
		"ACTION_ABANDON_RUN")
	ab["preview"] = info
	out.append(ab)
	StartFlow.start_actions(out)
	out.append(GameAPI._action(&"open_share_track", GameAPI.KIND_SCREEN, {}, {}, true, &"", "ACTION_OPEN_SHARE_TRACK"))
	common_actions(out, false)


## Menu pauzy: resume, main_menu (zapis – tylko gdy wolno zapisac), abandon_run, quit.
static func pause_actions(out: Array[Dictionary]) -> void:
	out.append(GameAPI._action(&"resume", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_RESUME"))
	var block := save_block()
	var mm := GameAPI._action(&"main_menu", GameAPI.KIND_MENU, {}, {}, block == &"", block, "ACTION_MAIN_MENU")
	mm["preview"] = {"saves": block == &""}
	out.append(mm)
	out.append(GameAPI._action(&"abandon_run", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_ABANDON_RUN"))
	out.append(GameAPI._action(&"quit", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_QUIT"))


## Wspolne: main_menu (miedzy zyciami), quit.
static func common_actions(out: Array[Dictionary], between: bool) -> void:
	if between:
		out.append(GameAPI._action(&"main_menu", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_MAIN_MENU"))
	out.append(GameAPI._action(&"quit", GameAPI.KIND_MENU, {}, {}, true, &"", "ACTION_QUIT"))


## Powod, dla ktorego nie wolno teraz zapisac zycia ("" = wolno): brak zycia, wygrana, nakladka Kajdan,
## otwarty ekran (takze Stol bez pauzy – Krag III), pauza inna niz menu, przejscie,
## karta bossa, start zegara, samouczek, wybor drzwi i spotkanie (D29: bez zapisu w pozostalych pauzach decyzji).
static func save_block() -> StringName:
	if not Run.is_alive or Run.machines == null:
		return GameAPI.WHY_NO_LIFE
	if Run.years_sys != null and Run.years_sys.overlay() != &"":
		return GameAPI.WHY_DECISION_OPEN
	if Run.phase != null \
			and not [&"", Hourglass.PAUSE_BOSS_CARD, Hourglass.PAUSE_PHASE_CHOICE, Hourglass.PAUSE_ENCOUNTER] \
				.has(Run.phase.overlay()):
		return GameAPI.WHY_DECISION_OPEN
	if not Run.screens.is_empty():
		return GameAPI.WHY_DECISION_OPEN
	for r in Hourglass.pause_reasons():
		if not [GameAPI.PAUSE_MENU, Hourglass.PAUSE_TRANSITION, Hourglass.PAUSE_TUTORIAL,
				Hourglass.PAUSE_BOSS_CARD, Hourglass.PAUSE_CLOCK_START, Hourglass.PAUSE_WAVE_READY,
				Hourglass.PAUSE_PHASE_CHOICE, Hourglass.PAUSE_ENCOUNTER].has(r):
			return GameAPI.WHY_DECISION_OPEN
	return &""


## Akcje menu (decide): {result} albo {ok: false, reason, result} (blad wczytania).
static func decide(id: StringName) -> Dictionary:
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
			return _load_saved()
		&"abandon_run":
			return _abandon()
	return {"ok": false, "reason": "unknown_menu_action", "result": {}}


## CONTINUE: zycie z zapisu; blad wczytania – z powrotem menu glowne.
static func _load_saved() -> Dictionary:
	GameAPI.main_menu_open = false
	var res := {"loaded": Save.load_run()}
	if not bool(res["loaded"]):
		enter_main(&"continue_failed")
		return {"ok": false, "reason": "load_failed", "result": res}
	return {"result": res}


## Porzucenie zlecenia (26.12.2026): zycie w toku albo zapisane (najpierw wczytane) konczy sie powodem abandoned –
## raport ze statystykami (summary.outcome abandoned), 0 Udzialow, bez oferty „postaw premie”.
static func _abandon() -> Dictionary:
	if not Run.is_alive:
		var loaded := _load_saved()
		if loaded.has("ok"):
			return loaded
	return {"result": GameAPI.end_life(LevelSystem.REASON_ABANDONED)}


## Menu glowne (start gry z main.gd, MAIN MENU, powrot z Kursu udzialow) -> menu_opened {kind: main}.
static func enter_main(source: StringName) -> void:
	ShareGambleSystem.leave()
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
	Run.tutorial.reset()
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
## circle, codec_ok}. Bez powitania demona (21.12.2026) – dziennik jak ciagly przebieg.
static func resume_from_save(d: Dictionary) -> Dictionary:
	if Run.is_alive:
		suspend()
	var why := Save.apply_run_dict(d)
	if why != "" and why != "codec":
		return {"ok": false, "why": why}
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	GameAPI._track_from_menu = false
	GameAPI.between_screen = &""
	GameAPI.last_summary = {}
	GameAPI.pending_unlocks = []
	Save.reset_autosave()
	EventBus.emit(&"run_loaded", {"life": Run.life_index, "tick": Run.tick_count, "sand_s": Hourglass.sand_s(),
		"character": String(Run.character), "circle": Run.circle, "codec_ok": why == ""})
	return {"ok": true, "life": Run.life_index, "tick": Run.tick_count}


## Stan menu dla UI i botow (snapshot.menu): {open: "" | pause | main, can_save, why_no_save, has_run, run}.
static func to_json() -> Dictionary:
	var block := save_block()
	var open := ""
	if GameAPI.main_menu_open:
		open = String(GameAPI.MENU_MAIN)
	elif GameAPI.menu_open:
		open = String(GameAPI.MENU_PAUSE)
	return {
		"open": open, "can_save": block == &"", "why_no_save": String(block), "has_run": Save.has_run(),
		"run": Save.run_info(),
	}
