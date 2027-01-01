# Jedyne wejscie decyzji (wym. 4, 5): UI, pomocnicy i boty wolaja tylko GameAPI.
# decide(action: Dictionary) -> {ok, reason, result} (D45); available_actions() -> pelny ksztalt akcji.
# Kontrakt akcji, zdarzen i snapshotu: docs/mechaniki/API.md.
# Stany (M3): in_life (Run.is_alive) / between_lives (po rozliczeniu albo przed pierwszym zyciem). Miedzy zyciami
# ekrany life_summary → (share_track) i akcje open/close_share_track, share_track_seen, begin_life.
# 21.12.2026 (StartFlow – scripts/systems/start_flow.gd): po rozliczeniu [character_unlock × n]
# (continue_unlock) → life_summary → (share_track) → next_life → character_select (back_from_characters)
# → choose_character → zycie. Jedna trasa, bez wyboru Kregu i poziomu (25.12.2026). begin_life {character?} – start
# od razu (boty).
# 24.12.2026: gamble_shares {accept} na raporcie, gdy trwa oferta „postaw premie” (ShareGambleSystem).
# 26.12.2026: abandon_run (menu glowne z zapisem, menu pauzy) – zlecenie zerwane: raport bez Udzialow (GameMenu).
# M12: stan menu (STATE_MENU): menu glowne (main_menu_open – start gry, po MAIN MENU) i menu pauzy (menu_open,
# pauza &"menu"); w menu tylko akcje kind "menu" (open_menu, resume, main_menu, quit, continue_run)
# + start zycia / Kurs udzialow z menu glownego. Zycie w toku: suspend() (zapis,
# systemy zdjete bez rozliczenia), resume_from_save(d) (CONTINUE). Akcje debug tylko w buildzie debug / symulacji.
extends Node

const REASON_NOT_AVAILABLE: StringName = &"not_available"
const WHY_NO_LIFE: StringName = &"no_life"
const WHY_NO_OFFER: StringName = &"no_offer"
const WHY_DEBUG_ONLY: StringName = &"debug_only"
const KIND_DEBUG: StringName = &"debug"
const KIND_WAIT: StringName = &"wait"
## Akcje otwierajace/zamykajace ekrany decyzji (bez pauzy od D237). BotBase.legal() pomija je domyslnie (M2 §7: boty w
## headless nie otwieraja ekranu Budowy – build_machine jest dostepne bezposrednio).
const KIND_SCREEN: StringName = &"screen"
const KIND_BUILD: StringName = &"build"
const SCREEN_BUILD: StringName = &"build"
const WHY_SCREEN_OPEN: StringName = &"screen_open"
const WHY_NO_SCREEN: StringName = &"no_screen"
## M3: stany gry, ekrany miedzy zyciami (kind meta – boty je widza).
const STATE_IN_LIFE: StringName = &"in_life"
const STATE_BETWEEN_LIVES: StringName = &"between_lives"
const SCREEN_LIFE_SUMMARY: StringName = &"life_summary"
const SCREEN_SHARE_TRACK: StringName = &"share_track"
const KIND_META: StringName = &"meta"
## M4: Sklep, krysztaly. Akcje kind counter/crystal widza boty.
const KIND_COUNTER: StringName = &"counter"
const KIND_CRYSTAL: StringName = &"crystal"
## M5: akcja kind schematic: schematics_mark_seen.
const KIND_SCHEMATIC: StringName = &"schematic"
const WHY_NOT_YET: StringName = &"not_yet"
const WHY_NO_CHOICE: StringName = &"no_choice"
const WHY_CHOSEN: StringName = &"chosen"
## D237 (14.11.2026): czas leci zawsze – ekrany zycia (build) NIE pauzuja piasku. Pauza tylko: menu,
## shackles, debug i pauzy automatu.
## M6: Alembik i pomocnicy – akcje kind survivor / helper widza boty.
const KIND_SURVIVOR: StringName = &"survivor"
const KIND_HELPER: StringName = &"helper"
## M7: Tlum (kind chute) – widza je boty.
const KIND_CHUTE: StringName = &"chute"
## M9: Kajdany (kind shackle – widza je boty).
const KIND_SHACKLE: StringName = &"shackle"
## M11: ekrany miedzy zyciami (between_screen) i powody why_disabled postaci.
const SCREEN_CHARACTER_UNLOCK: StringName = &"character_unlock"
const SCREEN_CHARACTER_SELECT: StringName = &"character_select"
const WHY_SCREEN: StringName = &"wrong_screen"
## M12 – menu, zapis zycia (ustawienia_i_zapis.md §4).
const KIND_MENU: StringName = &"menu"
const STATE_MENU: StringName = &"menu"
const MENU_PAUSE: StringName = &"pause"
const MENU_MAIN: StringName = &"main"
const PAUSE_MENU: StringName = &"menu"
const WHY_NO_RUN: StringName = &"no_run"
const WHY_RUN_SUSPENDED: StringName = &"run_in_progress"
const WHY_DECISION_OPEN: StringName = &"decision_open"

## > 0: advance() konczy zycie powodem &"max_ticks" po tylu tickach (runner: --max-ticks). 0 = bez limitu.
var max_ticks: int = 0
## true = advance() dozwolone takze w buildzie release (runner symulacji).
var sim_mode: bool = false
## Podsumowanie ostatniego rozliczonego zycia (life_settled).
var last_summary: Dictionary = {}
## Ekran miedzy zyciami: life_summary / share_track / "" (przed pierwszym zyciem albo w zyciu);
## M11: character_unlock (kolejka pending_unlocks), character_select.
var between_screen: StringName = &""
## M11: postacie odblokowane w ostatnim rozliczeniu, ktorych plansze jeszcze czekaja (pierwsza = biezaca).
var pending_unlocks: Array[StringName] = []
## M11: true = begin_life {character} przyjmuje tez zablokowane postacie (symulacja --allow-locked).
var allow_locked: bool = false
## > 0 = Krag kolejnych zyc ustalony z gory (runner --circle); 0 = Krag trasy z danych (LevelSystem.circle).
var forced_circle: int = 0
## true = jest okno samouczka (ustawia main.gd): pytanie przy pierwszej grze i pozycja w menu. Bez ekranu – wylaczony.
var tutorial_ui: bool = false
## true = jest ekran gry (ustawia main.gd): zegar pietra czeka na animacje startu (FloorClock). Bez ekranu – wylaczony.
var clock_ui: bool = false
## M12: menu pauzy otwarte (Esc w zyciu; pauza &"menu").
var menu_open: bool = false
## M12: menu glowne (start gry, po MAIN MENU). Ustawia scripts/main/main.gd (enter_main_menu) i akcja main_menu.
var main_menu_open: bool = false
## Kurs udzialow otwarty z menu glownego (close_share_track wraca do menu).
var _track_from_menu: bool = false
## Wybor postaci otwarty z menu glownego (back_from_characters wraca do menu, inaczej do raportu).
var _start_from_menu: bool = false
## Zagniezdzone decide (UI wola je w reakcji na zdarzenie): samouczek przetwarza kolejke dopiero po zewnetrznym.
var _decide_depth: int = 0
## in_life / between_lives / menu (M12) – tylko odczyt.
var state: StringName:
	get:
		if menu_open or main_menu_open:
			return STATE_MENU
		return STATE_IN_LIFE if Run.is_alive else STATE_BETWEEN_LIVES


## Start zycia. opts: seed (brak = z zegara), difficulty (brak = pierwszy poziom),
## character, circle (brak – LevelSystem.circle; blokade postaci
## sprawdza begin_life), overrides {sciezka: wartosc} (DB.balance),
## perks [id], perk_levels {id: poziom} – perki tego zycia (testy, symulacja).
## Trwajace zycie jest najpierw konczone powodem &"restarted".
func start_life(opts: Dictionary = {}) -> Dictionary:
	if Run.is_alive:
		end_life(&"restarted")
	Run.tutorial.on_life_start()
	ShareGambleSystem.leave()
	# M12: nowe zycie przy zapisanym zyciu w toku = porzucenie zapisu (bez rozliczenia – ROBOCZE, KOLEJKA).
	if Save.has_run():
		Save.clear_run(&"abandoned")
	menu_open = false
	main_menu_open = false
	_track_from_menu = false
	var overrides: Variant = opts.get("overrides", {})
	if overrides is Dictionary:
		for path: Variant in overrides:
			DB.balance.override(str(path), overrides[path])
	var life_seed: int = int(opts["seed"]) if opts.has("seed") else Rng.random_seed()
	Rng.set_seed(life_seed)
	Hourglass.reset()
	var circle := int(opts.get("circle", 0))
	if circle <= 0:
		circle = LevelSystem.circle()
	var character := StringName(str(opts.get("character", Meta.DEFAULT_CHARACTER)))
	if CharacterSystem.def_of(character) == null and not DB.all(&"characters").is_empty():
		push_error("GameAPI.start_life: nieznana postac '%s' – Skazaniec" % character)
		character = Meta.DEFAULT_CHARACTER
	Run.start({
		"seed": life_seed,
		"difficulty": opts.get("difficulty", ""),
		"life_index": Meta.lives_played + 1,
		"character": character,
		"circle": circle,
		"perks": opts.get("perks", []),
		"perk_levels": opts.get("perk_levels", {}),
	})
	last_summary = {}
	between_screen = &""
	pending_unlocks = []
	Run.Difficulty.apply(Run.effects, Run.difficulty)
	# M11: kolejnosc efektow startu – postac (character:<id>) → perki (12 §2.6).
	var char_effects := CharacterSystem.apply(Run.effects, Run.character)
	var perks: Array = []
	for p in Run.effects.apply_life_start():
		perks.append(String(p))
	Run.life.on_life_start()
	EventBus.emit(&"life_started", {
		"life": Run.life_index,
		"seed": life_seed,
		"character": String(Run.character),
		"circle": Run.circle,
		"difficulty": String(Run.difficulty),
		"waves": Run.chute.waves_total(),
		"tick_seconds": DB.balance.tick_seconds,
		"start_sand_s": Hourglass.sand_s(),
		"perks": perks,
		"character_effects": char_effects,
		"start_machine": String(CharacterSystem.start_machine(Run.character)),
	})
	Hourglass.announce()
	Run.start_floor()
	Save.reset_autosave()
	return {"ok": true, "life": Run.life_index, "seed": life_seed}


## Koniec zycia -> life_ended -> rozliczenie -> life_settled(summary). Zwraca summary (pusty, gdy nie bylo zycia).
func end_life(reason: StringName = &"sand_out") -> Dictionary:
	if not Run.is_alive:
		return {}
	if menu_open:
		GameMenu.close_pause(true)
	Run.is_alive = false
	Run.end_reason = reason
	Run.phase.release()
	Run.jackpot.release()
	Save.clear_run(&"life_ended")
	EventBus.emit(&"life_ended", {
		"life": Run.life_index, "reason": String(reason), "ticks": Run.tick_count,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})
	return _settle()


## Tylko headless/debug: n krokow stalych bez czekania. Pilnuje max_ticks.
func advance(ticks: int) -> void:
	if not (OS.is_debug_build() or sim_mode):
		push_error("GameAPI.advance: tylko w buildzie debug albo w trybie symulacji")
		return
	for i in ticks:
		if not Run.is_alive:
			return
		if max_ticks > 0 and Run.tick_count >= max_ticks:
			end_life(&"max_ticks")
			return
		Run.tick()
	if Run.is_alive and max_ticks > 0 and Run.tick_count >= max_ticks:
		end_life(&"max_ticks")


## Wszystkie akcje w pelnym ksztalcie: {id, kind, params, cost, enabled, why_disabled, label_key}.
## Akcje kind "debug" tylko w buildzie debug albo w symulacji; boty je pomijaja (BotBase.legal, Q-019b).
func available_actions() -> Array[Dictionary]:
	var out := _actions_base()
	Run.tutorial.actions(out)  # takze przy nakladkach, ktore zostawiaja tylko swoje akcje
	return out


func _actions_base() -> Array[Dictionary]:
	var alive := Run.is_alive
	var why: StringName = &"" if alive else WHY_NO_LIFE
	var out: Array[Dictionary] = []
	# M12: menu (glowne / pauzy) – tylko akcje menu.
	if main_menu_open:
		GameMenu.main_actions(out)
		return out
	if menu_open and alive:
		GameMenu.pause_actions(out)
		return out
	out.append(_action(&"noop", KIND_WAIT, {}, {}, alive, why, "ACTION_NOOP"))
	var debug := OS.is_debug_build() or sim_mode
	var dbg_ok := alive and debug
	var dbg_why: StringName = &"" if dbg_ok else (why if not alive else WHY_DEBUG_ONLY)
	# M12: w buildzie release (bez --sim) akcji debug nie ma na liscie (AC: release bez debug_*).
	if debug:
		var step: float = float(DB.balance.get_value("debug.sand_step_s", 0.0))
		out.append(_action(&"debug_add_sand", KIND_DEBUG, {"s": step}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_ADD_SAND"))
		out.append(_action(&"debug_remove_sand", KIND_DEBUG, {"s": step}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_REMOVE_SAND"))
		out.append(_action(&"debug_pause", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_PAUSE"))
		out.append(_action(&"debug_end_life", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_END_LIFE"))
		out.append(_action(&"debug_add_scars", KIND_DEBUG, {"n": int(DB.balance.get_value("debug.scars_step", 0))}, {},
			debug, &"" if debug else WHY_DEBUG_ONLY, "ACTION_DEBUG_ADD_SCARS"))
		out.append(_action(&"debug_add_crystals", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_ADD_CRYSTALS"))
		out.append(_action(&"debug_buy_schematics", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_BUY_SCHEMATICS"))
		if Run.phase != null:
			out.append(Run.phase.debug_action(dbg_ok, dbg_why))
	if alive:
		out.append(_action(&"open_menu", KIND_MENU, {}, {}, true, &"", "ACTION_OPEN_MENU"))
	# M9: nakladka Kajdan – blokuje wszystkie inne akcje (kamien §7 p. 10).
	if alive and Run.years_sys != null and Run.years_sys.overlay() != &"":
		var only: Array[Dictionary] = []
		_overlay_actions(only)
		only.append(_action(&"open_menu", KIND_MENU, {}, {}, true, &"", "ACTION_OPEN_MENU"))
		return only
	# Jackpot bebna bonusowego: wybor perka – jak nakladka Kajdan.
	if alive and Run.jackpot != null and Run.jackpot.is_open():
		var cards := Run.jackpot.actions()
		cards.append(_action(&"open_menu", KIND_MENU, {}, {}, true, &"", "ACTION_OPEN_MENU"))
		return cards
	# Petla pietra: wybor perka po hordzie i oferta zejscia – jak nakladka Kajdan.
	if alive and Run.phase != null and Run.phase.overlay() != &"":
		var offer := Run.phase.actions()
		offer.append(_action(&"open_menu", KIND_MENU, {}, {}, true, &"", "ACTION_OPEN_MENU"))
		return offer
	if alive and Run.machines != null:
		_floor_actions(out)
		out.append_array(Run.phase.actions())
		_m4_actions(out)
		_schematic_actions(out)
		_survivor_actions(out)
		_helper_actions(out)
		# Automat pull_lever; automat bitewny battle_pull.
		out.append_array(Run.reels.actions() + Run.battle.actions())
		out.append(Run.journal.action())
		Run.phase.lock_actions(out)
	if not alive:
		_between_actions(out)
		GameMenu.common_actions(out, true)
	return out


## M3, miedzy zyciami: begin_life i spolka (StartFlow), Kurs udzialow (ShareTrackSystem.actions).
func _between_actions(out: Array[Dictionary]) -> void:
	if Run.tutorial.on_screen():
		return
	# M11: plansza odblokowania – tylko continue_unlock / play_as (kamien §7 p. 9).
	if StartFlow.unlock_pending():
		StartFlow.unlock_actions(out)
		return
	ShareGambleSystem.actions(out)
	StartFlow.start_actions(out)
	ShareTrackSystem.actions(out)
	_carry_actions(out)


## M2: open_build, close_screen, build_machine (kazda definicja), dismantle i move_machine (kazda Maszyna).
## build_machine i move_machine maja `slots`: miejsca, ktore mozna podac w params.slot (bez slot – pierwsze z nich).
func _floor_actions(out: Array[Dictionary]) -> void:
	var open := Run.screen() != &""
	out.append(_action(&"open_build", KIND_SCREEN, {}, {}, not open, WHY_SCREEN_OPEN if open else &"",
		"ACTION_OPEN_BUILD"))
	out.append(_action(&"close_screen", KIND_SCREEN, {}, {}, open, &"" if open else WHY_NO_SCREEN,
		"ACTION_CLOSE_SCREEN"))
	var free := {}  # liczba miejsc → wolne sloty
	for def: Resource in DB.all(&"machines"):
		var md := def as MachineDef
		if md == null or not (Run.machines.is_unlocked(md) or Run.is_family_locked(md.family)):
			continue
		var can := Run.machines.can_build(md.id)
		var a := _action(&"build_machine", KIND_BUILD, {"machine": String(md.id)}, Run.machines.build_cost(md),
			bool(can["ok"]), can["why"], "ACTION_BUILD_MACHINE")
		var built := 0
		for inst in Run.machines.instances:
			if inst.def_id == md.id:
				built += 1
		a["preview"] = {"family": String(md.family), "tier": md.tier, "slot_size": md.slot_size,
			"work_time_s": md.work_time_s, "crystal_slots": Run.machines.crystal_slots_of(md), "built": built,
			"desc_args": TextFmt.args(md.desc_args, md)}.merged(TrapSystem.def_json(md))
		var need := Run.machines.floor_cells(md)
		if not free.has(need):
			free[need] = Run.floor_sys.free_slots(need)
		a["slots"] = (free[need] as Array).duplicate()
		out.append(a)
	for m in Run.machines.instances:
		var cd := Run.machines.can_dismantle(m.id)
		var def := DB.machine(m.def_id) as MachineDef
		var a2 := _action(&"dismantle", KIND_BUILD, {"machine": m.id}, {}, bool(cd["ok"]), cd["why"],
			"ACTION_DISMANTLE")
		a2["preview"] = {"refund_scrap": Run.machines.dismantle_refund(def) if def != null else 0}
		out.append(a2)
	if Run.floor_sys.nested:
		for m2 in Run.machines.instances:
			var cv := Run.machines.can_move(m2.id)
			var a3 := _action(&"move_machine", KIND_BUILD, {"machine": m2.id}, {}, bool(cv["ok"]), cv["why"],
				"ACTION_MOVE_MACHINE")
			a3["slots"] = Run.floor_sys.free_slots()
			out.append(a3)


## M4: sklep (buy_counter per pozycja – bez ekranu Lady od 21.12.2026; Szal – per Maszyna),
## krysztaly (insert_crystal per Maszyna ze slotem × krysztal
## w zapasie; tylko pary z wolnym slotem i zapasem).
func _m4_actions(out: Array[Dictionary]) -> void:
	for it: Variant in Run.counter.shelf_items():
		var item := StringName(str((it as Dictionary).get("id", "")))
		var cur := str((it as Dictionary).get("currency", ""))
		var price := Run.counter.price(item)
		var cost := {cur: price} if price >= 0 else {}
		if StringName(str((it as Dictionary).get("target", ""))) == CounterSystem.TARGET_MACHINE \
				and not Run.machines.instances.is_empty():
			for m in Run.machines.instances:
				var cm := Run.counter.can_buy(item, {"machine": m.id})
				out.append(_action(&"buy_counter", KIND_COUNTER, {"item": String(item), "machine": m.id}, cost,
					bool(cm["ok"]), cm["why"], "ACTION_BUY_COUNTER"))
			continue
		var c := Run.counter.can_buy(item)
		var ca := _action(&"buy_counter", KIND_COUNTER, {"item": String(item)}, cost, bool(c["ok"]), c["why"],
			"ACTION_BUY_COUNTER")
		var eff: Dictionary = (it as Dictionary).get("effect", {})
		if str(eff.get("type", "")) == "chute_upgrade":
			# Z08: podglad poziomu Zsypu (Tlum: +pierscien, fala, interwal, wycena).
			var path := StringName(str(eff.get("path", "")))
			ca["preview"] = {"path": String(path), "level": Run.chute.level_of(path),
				"max": DB.chute_max_level(path), "next": Run.chute.next_level(path)}
		out.append(ca)
	# Reset sklepu: akcja jest tylko w sklepie, ktory go ma; why reset_used | nothing_to_reset | no_currency.
	if Run.counter.reset_here:
		var rs := Run.counter.can_reset()
		out.append(_action(&"counter_reset", KIND_COUNTER, {}, {String(Run.counter.reset_currency()):
			Run.counter.reset_price()}, bool(rs["ok"]), rs["why"], "ACTION_COUNTER_RESET"))
	var stock: Array[StringName] = []
	for res2: Resource in DB.all(&"crystals"):
		if Run.crystal_count(res2.get(&"id")) > 0:
			stock.append(res2.get(&"id"))
	for m2 in Run.machines.instances:
		if m2.crystals().size() >= Run.machines.crystal_slots(m2):
			continue
		for cid in stock:
			var ai := _action(&"insert_crystal", KIND_CRYSTAL, {"machine": m2.id, "crystal": String(cid)},
				{"crystal": String(cid)}, true, &"", "ACTION_INSERT_CRYSTAL")
			var cdef := DB.crystal(cid) as CrystalDef
			ai["preview"] = {"family": String(m2.family), "slot": m2.crystals().size(), "effects": cdef.effects_json(m2.family),
				"desc_key": str(cdef.desc_key_by_family.get(String(m2.family), "")),
				"desc_args": TextFmt.args(cdef.desc_args, cdef.desc_holder(m2.family))}
			out.append(ai)


## schematics_mark_seen – zakladka Maszyn: nowe schematy z bonusu.
func _schematic_actions(out: Array[Dictionary]) -> void:
	out.append(Run.schematics.mark_seen_action())  # schematics_mark_seen {} (+ ids w decide)


## Powod akcji spoza listy: insert_crystal ma wlasny (occupied, no_crystal…), reszta "unlisted".
func _unlisted_why(id: StringName, params: Dictionary) -> String:
	if id != &"insert_crystal" or Run.machines == null:
		return "unlisted"
	var can := Run.machines.can_insert(int(params.get("machine", 0)), StringName(str(params.get("crystal", ""))))
	return String(can["why"]) if not bool(can["ok"]) else "unlisted"


## build_machine i move_machine przyjmuja `slot` spoza listy (indeks floor.cells): powod odmowy albo "".
func _slot_why(id: StringName, params: Dictionary) -> StringName:
	if not params.has("slot") or not (id == &"build_machine" or id == &"move_machine"):
		return &""
	var slot: Variant = params["slot"]
	if not (slot is int or slot is float) or float(slot) != floorf(float(slot)):
		return MachineSystem.WHY_NO_NEST
	var need := 1
	if id == &"build_machine":
		need = Run.machines.floor_cells(DB.machine(StringName(str(params["machine"]))) as MachineDef)
	return Run.machines.slot_error(int(slot), need)


## Wykonuje akcje z listy available_actions() (id + params zgodne, enabled). Inaczej {ok: false, reason: not_available}.
func decide(action: Dictionary) -> Dictionary:
	_decide_depth += 1
	var out := _decide(action)
	_decide_depth -= 1
	if _decide_depth == 0 and Run.tutorial.active:
		Run.tutorial.process()
	return out


## Akcja z listy; begin_life i set_difficulty przyjmuja dowolny zestaw swoich pol.
func _listed(id: StringName, params: Dictionary) -> Dictionary:
	match id:
		&"begin_life":
			return StartFlow.begin_listed(params)
		&"set_difficulty":
			return StartFlow.difficulty_listed(params)
	return _find_listed(id, params)


func _decide(action: Dictionary) -> Dictionary:
	var id := StringName(str(action.get("id", "")))
	var params: Dictionary = action.get("params", {}) if action.get("params", {}) is Dictionary else {}
	var listed := _listed(id, params)
	var usable := not listed.is_empty() and bool(listed.get("enabled", false))
	var slot_why := _slot_why(id, params) if usable else &""
	if not usable or slot_why != &"":
		var why := String(slot_why)
		if not usable:
			why = String(listed.get("why_disabled", &"")) if not listed.is_empty() else _unlisted_why(id, params)
		EventBus.emit(&"action", {"id": String(id), "params": params, "ok": false, "reason": why})
		return {"ok": false, "reason": String(REASON_NOT_AVAILABLE), "result": {"why_disabled": why}}
	EventBus.emit(&"action", {"id": String(id), "params": params, "ok": true})
	var result: Dictionary = {}
	match id:
		&"noop":
			pass
		&"debug_add_sand":
			Hourglass.add_sand(DB.balance.s_to_ticks(float(listed["params"]["s"])), &"debug")
			result = {"sand_s": Hourglass.sand_s()}
		&"debug_remove_sand":
			var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(float(listed["params"]["s"])), &"debug")
			result = {"sand_s": Hourglass.sand_s(), "removed_s": DB.balance.ticks_to_s(taken)}
		&"debug_pause":
			if Hourglass.is_paused_by(&"debug"):
				Hourglass.pop_pause(&"debug")
			else:
				Hourglass.push_pause(&"debug")
			result = {"paused": Hourglass.is_paused()}
		&"debug_end_life":
			result = end_life(&"end_life_action")
		&"debug_add_scars":
			var n := int(listed["params"]["n"])
			var fresh := ShareTrackSystem.earn(n, "debug")
			CharacterSystem.check_unlocks()
			Save.save_meta()
			result = {"scars": Meta.scars, "unlocks": fresh}
		&"begin_life":
			result = StartFlow.begin(params)
		&"next_life", &"choose_character", &"back_from_characters", &"continue_unlock", &"play_as", \
				&"set_difficulty":
			result = StartFlow.decide(id, listed["params"])
		&"tutorial_start", &"tutorial_answer_call", &"tutorial_next", &"tutorial_refuse", &"tutorial_replay":
			result = Run.tutorial.decide(id, params)
		&"gamble_shares":
			result = ShareGambleSystem.resolve(bool(listed["params"]["accept"]))
		&"open_share_track":
			ShareGambleSystem.leave()
			_track_from_menu = main_menu_open
			main_menu_open = false
			between_screen = SCREEN_SHARE_TRACK
			EventBus.emit(&"screen_opened", {"id": String(SCREEN_SHARE_TRACK), "machine": ""})
			result = {"screen": String(SCREEN_SHARE_TRACK)}
		&"close_share_track":
			result = _close_share_track()
		&"share_track_seen":
			result = ShareTrackSystem.mark_seen()
		&"open_build":
			result = _open_screen(SCREEN_BUILD, str(params.get("machine", "")))
		&"close_screen":
			var top: StringName = Run.screens.pop_back()
			EventBus.emit(&"screen_closed", {"id": String(top)})
			result = {"screen": String(top)}
		&"buy_counter":
			var bp: Dictionary = listed["params"]
			result = Run.counter.buy(StringName(str(bp["item"])), bp)
		&"counter_reset":
			result = Run.counter.reset_offer()
		&"insert_crystal":
			result = Run.machines.insert_crystal(int(listed["params"]["machine"]),
				StringName(str(listed["params"]["crystal"])))
		&"debug_add_crystals":
			for res: Resource in DB.all(&"crystals"):
				Run.add_crystal(res.get(&"id"), 1, &"debug")
			result = {"crystals": Run.crystals.duplicate()}
		&"debug_buy_schematics":
			for d in SchematicSystem.all_defs():
				if not d.legendary:
					Run.schematics.grant(d.id, SchematicSystem.SOURCE_DEBUG)
			result = {"bought": Run.schematics.bought.size()}
		&"schematics_mark_seen":
			result = Run.schematics.mark_seen(params.get("ids", null))
		&"journal_seen":
			result = Run.journal.mark_seen()
		&"build_machine":
			var m := Run.machines.build(StringName(str(listed["params"]["machine"])), false, int(params.get("slot", -1)))
			result = {"machine": m.id if m != null else -1, "slot": m.cells[0] if m != null else -1}
		&"move_machine":
			result = Run.machines.move(int(listed["params"]["machine"]), int(params.get("slot", -1)))
		&"dismantle":
			result = {"refund_scrap": Run.machines.dismantle(int(listed["params"]["machine"]))}
		&"alembic_distill":
			result = AlembicDistill.distill(Run.survivors, int(listed["params"]["cauldron"]))
		&"alembic_collect":
			result = Run.survivors.collect(int(listed["params"]["cauldron"]))
		&"helper_assign":
			var hp: Dictionary = listed["params"]
			Run.helpers.assign(Run.helpers.get_helper(int(hp["helper"])), int(hp["machine"]), false)
			result = {"helper": int(hp["helper"]), "machine": int(hp["machine"])}
		&"helper_unassign":
			Run.helpers.unassign(Run.helpers.get_helper(int(listed["params"]["helper"])), &"player")
			result = {"helper": int(listed["params"]["helper"])}
		&"helper_dismiss":
			Run.helpers.dismiss(Run.helpers.get_helper(int(listed["params"]["helper"])))
			result = {"helper": int(listed["params"]["helper"])}
		&"pick_shackle":
			result = Run.years_sys.pick_shackle(StringName(str(listed["params"]["shackle"])))
		&"jackpot_pick":
			result = Run.jackpot.pick(int(listed["params"]["index"]))
		&"pull_lever", &"reels_survivor_pick", &"reels_class_power": result = Run.reels.decide(id, listed["params"])
		&"start_wave", &"start_horde", &"stay_floor", &"descend_floor", &"pick_reward", &"repair_machine", \
				&"debug_skip_phase", &"skip_transition", &"start_floor_clock", &"leave_shop", &"advance_room", \
				&"boss_card_done", &"boss_pass", &"side_deal_accept", &"side_deal_decline", &"choose_event_door", \
				&"close_order", &"choice_pick", &"crystal_trade_take", &"gift_take", &"wager_accept", \
				&"encounter_accept", &"encounter_pay", &"contracts_sign", &"regroup_pick", \
				&"leave_encounter":
			result = Run.phase.decide(id, listed["params"])
		&"battle_pull", &"battle_set_stake", &"battle_cast": result = Run.battle.decide(id, listed["params"])
		&"open_menu", &"resume", &"main_menu", &"quit", &"continue_run", &"abandon_run":
			var m := GameMenu.decide(id)
			if m.has("ok"):
				return m
			result = m["result"]
		&"carry_helper":
			Meta.carried_helper = StringName(str(listed["params"]["class"]))
			last_summary["carried"] = String(Meta.carried_helper)
			Save.save_meta()
			EventBus.emit(&"helper_carried", {"class": String(Meta.carried_helper)})
			result = {"class": String(Meta.carried_helper)}
	return {"ok": true, "reason": "", "result": result}


## M6: Alembik (odbior, destylacja – AlembicChambers). Los Ocalonego: reels_survivor_pick (ReelSystem).
func _survivor_actions(out: Array[Dictionary]) -> void:
	out.append_array(AlembicChambers.actions(Run.survivors))


## M6: pomocnicy – helper_assign (kazda para pomocnik × Maszyna), helper_unassign, helper_dismiss.
func _helper_actions(out: Array[Dictionary]) -> void:
	for h in Run.helpers.list:
		for m in Run.machines.instances:
			var ca := Run.helpers.can_assign(h, m.id)
			var a := _action(&"helper_assign", KIND_HELPER, {"helper": h.id, "machine": m.id}, {}, bool(ca["ok"]),
				ca["why"], "ACTION_HELPER_ASSIGN")
			a["preview"] = {"family": String(m.family), "def": String(m.def_id)}
			out.append(a)
		var assigned := h.machine >= 0
		out.append(_action(&"helper_unassign", KIND_HELPER, {"helper": h.id}, {}, assigned,
			&"" if assigned else HelperSystem.WHY_UNASSIGNED, "ACTION_HELPER_UNASSIGN"))
		out.append(_action(&"helper_dismiss", KIND_HELPER, {"helper": h.id}, {}, true, &"", "ACTION_HELPER_DISMISS"))


## M6, miedzy zyciami: One Stays – wybor klasy pomocnika na nastepne zycie (opcje z podsumowania).
func _carry_actions(out: Array[Dictionary]) -> void:
	var opts: Variant = last_summary.get("carry_options", [])
	if not opts is Array:
		return
	for c: Variant in opts:
		var chosen := String(Meta.carried_helper) == str(c)
		out.append(_action(&"carry_helper", KIND_META, {"class": str(c)}, {}, not chosen,
			WHY_CHOSEN if chosen else &"", "ACTION_CARRY_HELPER"))


## Otwiera ekran zycia (stos Run.screens) bez pauzy (D237) -> screen_opened {id, machine} + extra.
func _open_screen(id: StringName, focus: String, extra: Dictionary = {}) -> Dictionary:
	Run.screens.append(id)
	EventBus.emit(&"screen_opened", {"id": String(id), "machine": focus}.merged(extra))
	return {"screen": String(id)}.merged(extra)


## Nakladka Kajdan – wybor (pick_shackle per karta z oferty).
func _overlay_actions(out: Array[Dictionary]) -> void:
	var ys := Run.years_sys
	for c: Variant in ys.offer["cards"]:
		var id := StringName(str(c))
		var cp := ys.can_pick(id)
		var a := _action(&"pick_shackle", KIND_SHACKLE, {"shackle": String(id)}, {}, bool(cp["ok"]), cp["why"],
			"ACTION_PICK_SHACKLE")
		a["preview"] = ys.card_json(id)
		out.append(a)


# --- M12: menu, zapis zycia w toku (logika: GameMenu – scripts/systems/game_menu.gd) ---------------------------

## Powod, dla ktorego nie wolno teraz zapisac zycia ("" = wolno) – GameMenu.save_block().
func run_save_block() -> StringName:
	return GameMenu.save_block()


## Menu glowne na starcie gry (scripts/main/main.gd) – bez zycia.
func enter_main_menu() -> void:
	GameMenu.enter_main(&"boot")


## Zawiesza zycie w toku bez rozliczenia (MAIN MENU) – GameMenu.suspend().
func suspend() -> Dictionary:
	return GameMenu.suspend()


## CONTINUE: odtwarza zycie ze slownika Save.run_to_dict() – GameMenu.resume_from_save().
func resume_from_save(d: Dictionary) -> Dictionary:
	return GameMenu.resume_from_save(d)


## snapshot.menu – GameMenu.to_json().
func menu_json() -> Dictionary:
	return GameMenu.to_json()


## Biezaca nakladka: Kajdany (shackles), jackpot automatu (jackpot), petla pietra (phase_reward, phase_offer,
## side_deal, boss_card, phase_choice, encounter) albo "" – UI i boty.
func overlay() -> StringName:
	if not Run.is_alive or Run.years_sys == null:
		return &""
	if Run.years_sys.overlay() != &"":
		return Run.years_sys.overlay()
	return Hourglass.PAUSE_JACKPOT if Run.jackpot.is_open() else Run.phase.overlay()


## Stan dla botow i UI: {state, screen, overlay, run, meta, summary, share_track, actions} (API.md §4).
func snapshot() -> Dictionary:
	return {
		"state": String(state), "screen": String(between_screen), "run": Run.snapshot(), "meta": Meta.to_dict(),
		"overlay": String(overlay()),
		"summary": last_summary.duplicate(true), "share_track": ShareTrackSystem.to_json(),
		"characters": CharacterSystem.to_json(), "start_flow": StartFlow.to_json(),
		"menu": menu_json(),
		"actions": _actions_json(),
	}


func _settle() -> Dictionary:
	var seconds := Run.seconds()
	var summary := {
		"life": Run.life_index,
		"seed": Run.run_seed,
		"character": String(Run.character),
		"circle": Run.circle,
		"difficulty": String(Run.difficulty),
		"ticks": Run.tick_count,
		"seconds": seconds,
		"reason": String(Run.end_reason),
		"outcome": LevelSystem.outcome(Run.end_reason),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
		"scars_gained": 0,
		"kills": Run.kills,
		"blood_total": Run.blood_total_earned,
		"souls_total": Run.souls_total_earned,
		"machines_built": Run.machines.built_count if Run.machines != null else 0,
		"survivors": Run.survivors.survivors_total if Run.survivors != null else 0,
		"scales": String(Run.profile.scales_state()) if Run.profile != null else "even",
		"perks": Run.perks.map(func(p: StringName) -> String: return String(p)),
		"perk_levels": Run.perk_levels_json(),
	}
	_settle_m4(summary)
	if Run.schematics != null:
		Run.schematics.settle(summary)
	if Run.survivors != null:
		Run.survivors.settle(summary)
	if Run.helpers != null:
		Run.helpers.settle(summary)
	_settle_m7(summary)
	Run.phase.settle(summary)
	Run.journal.settle()
	# M3: Blizny, liczniki, premie, Meta (scars, lives_played, totals, best_life_s, machines_known) – LifeSystem.
	if Run.life != null:
		summary = Run.life.settle(summary)
	else:
		Meta.lives_played += 1
	# Wygrany bieg (summary.won) i fale – przed CharacterSystem, ktory z `won` zapisuje ukonczenie gry postacia.
	LevelSystem.settle(summary)
	# M11: cele postaci i odblokowania – wylacznie tutaj (H3: na life_settled); plansze przed podsumowaniem.
	pending_unlocks = CharacterSystem.settle(summary)
	Save.save_meta()
	last_summary = summary
	between_screen = StartFlow.screen_after_settle()
	EventBus.emit(&"life_settled", summary.duplicate(true))
	Run.tutorial.on_settled(Run.end_reason)
	EventBus.flush()
	return summary


## M7: pola podsumowania (Kajdany, Zsyp) – API.md §4.5.
func _settle_m7(summary: Dictionary) -> void:
	if Run.years_sys != null:
		Run.years_sys.settle(summary)
	if Run.chute != null:
		summary["crowd_level"] = Run.chute.crowd_level
	if Run.victims != null:
		summary["victims_rolled"] = Run.victims.rolled_total


## M4: pola podsumowania dla Analityka (Sklep, krysztaly) – API.md §4.5.
func _settle_m4(summary: Dictionary) -> void:
	if Run.counter != null:
		summary["counter_spent"] = Run.counter.spent.duplicate()
		var uses := {}
		for k: Variant in Run.counter.uses:
			uses[String(k)] = int(Run.counter.uses[k])
		summary["counter_uses"] = uses
		summary["counter_resets"] = Run.counter.resets
		summary["sand_bought_s"] = DB.balance.ticks_to_s(Run.counter.sand_bought_ticks)
	var unused := 0
	for c: Variant in Run.crystals:
		unused += int(Run.crystals[c])
	for c2: Variant in Run.crystals_machines_only:
		unused += int(Run.crystals_machines_only[c2])
	summary["crystals_unused"] = unused
	var inserted := {}
	if Run.machines != null:
		for m in Run.machines.instances:
			for cid in m.crystals():
				inserted[String(cid)] = int(inserted.get(String(cid), 0)) + 1
	summary["crystals_inserted"] = inserted


func _action(id: StringName, kind: StringName, params: Dictionary, cost: Dictionary, enabled: bool,
		why_disabled: StringName, label_key: String) -> Dictionary:
	return {"id": id, "kind": kind, "params": params, "cost": cost, "enabled": enabled, "why_disabled": why_disabled,
		"label_key": label_key}


## Pierwsza akcja z listy o tym id, ktorej params sa podzbiorem podanych; najpierw dokladne dopasowanie
## kluczy.
func _find_listed(id: StringName, params: Dictionary) -> Dictionary:
	var first := {}
	for a in available_actions():
		if a["id"] != id:
			continue
		var listed_params: Dictionary = a["params"]
		var same := true
		for key: Variant in listed_params:
			if not params.has(key) or params[key] != listed_params[key]:
				same = false
				break
		if same and (a["params"] as Dictionary).size() == params.size():
			return a
		if same and first.is_empty():
			first = a
	return first


func _actions_json() -> Array:
	var out: Array = []
	for a in available_actions():
		var d := a.duplicate(true)
		d["id"] = String(d["id"])
		d["kind"] = String(d["kind"])
		d["why_disabled"] = String(d["why_disabled"])
		out.append(d)
	return out


## Zamkniecie Kursu udzialow: z menu glownego -> z powrotem menu; po podsumowaniu zlecenia -> dalej, do wyboru
## postaci (jak next_life); przed pierwszym zyciem -> "".
func _close_share_track() -> Dictionary:
	between_screen = &""
	EventBus.emit(&"screen_closed", {"id": String(SCREEN_SHARE_TRACK)})
	if _track_from_menu:
		_track_from_menu = false
		GameMenu.enter_main(SCREEN_SHARE_TRACK)
		return {"screen": "", "menu": String(MENU_MAIN)}
	if last_summary.is_empty():
		return {"screen": ""}
	return StartFlow.decide(&"next_life", {})
