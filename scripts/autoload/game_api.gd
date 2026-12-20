# Jedyne wejscie decyzji (wym. 4, 5): UI, pomocnicy, samouczek i boty wolaja tylko GameAPI.
# decide(action: Dictionary) -> {ok, reason, result} (D45); available_actions() -> pelny ksztalt akcji.
# Kontrakt akcji, zdarzen i snapshotu: docs/mechaniki/API.md.
# Stany (M3): in_life (Run.is_alive) / between_lives (po rozliczeniu albo przed pierwszym zyciem). Miedzy zyciami
# ekrany life_summary → (scar_tree) i akcje buy_perk, reset_tree, open/close_scar_tree, begin_life.
# M11 (postacie, Pakt od Kregu V): po rozliczeniu [character_unlock × n] (continue_unlock / play_as) →
# life_summary → (scar_tree) → next_life → [pact_choice] (pact_choose) → [character_select] → begin_life {character}.
# M12: stan menu (STATE_MENU): menu glowne (main_menu_open – start gry, po MAIN MENU) i menu pauzy (menu_open,
# pauza &"menu"); w menu tylko akcje kind "menu" (open_menu, resume, main_menu, quit, continue_run, select_circle,
# skip_tutorial, reset_tutorial) + start zycia / Drzewo Blizn z menu glownego. Zycie w toku: suspend() (zapis,
# systemy zdjete bez rozliczenia), resume_from_save(d) (CONTINUE). Akcje debug tylko w buildzie debug / symulacji.
extends Node

const REASON_NOT_AVAILABLE: StringName = &"not_available"
const WHY_NO_LIFE: StringName = &"no_life"
const WHY_DEBUG_ONLY: StringName = &"debug_only"
const WHY_NO_SPEECH: StringName = &"no_speech"
const KIND_DEBUG: StringName = &"debug"
const KIND_WAIT: StringName = &"wait"
const KIND_UI: StringName = &"ui"
## Akcje otwierajace/zamykajace ekrany decyzji (bez pauzy od D237). BotBase.legal() pomija je domyslnie (M2 §7: boty w
## headless nie otwieraja ekranu Budowy – build_machine jest dostepne bezposrednio).
const KIND_SCREEN: StringName = &"screen"
const KIND_BUILD: StringName = &"build"
const KIND_PLACE: StringName = &"place"
const SCREEN_BUILD: StringName = &"build"
const WHY_SCREEN_OPEN: StringName = &"screen_open"
const WHY_NO_SCREEN: StringName = &"no_screen"
## M3: stany gry, ekrany miedzy zyciami, akcje Drzewa Blizn (kind meta – boty je widza).
const STATE_IN_LIFE: StringName = &"in_life"
const STATE_BETWEEN_LIVES: StringName = &"between_lives"
const SCREEN_LIFE_SUMMARY: StringName = &"life_summary"
const SCREEN_SCAR_TREE: StringName = &"scar_tree"
const KIND_META: StringName = &"meta"
const WHY_NO_PERKS: StringName = &"no_perks"
## M4: Lada, Zaplecze (czas plynie – D237), krysztaly. Akcje kind counter/crystal/backroom widza boty.
const KIND_COUNTER: StringName = &"counter"
const KIND_CRYSTAL: StringName = &"crystal"
const KIND_BACKROOM: StringName = &"backroom"
const SCREEN_COUNTER: StringName = &"counter"
const SCREEN_BACKROOM: StringName = &"backroom"
## M5: Stol kreslarski i oferta schematu (bez pauzy – D237). Akcje kind schematic widza boty.
const KIND_SCHEMATIC: StringName = &"schematic"
const SCREEN_DRAFTING: StringName = &"drafting"
const SCREEN_OFFER: StringName = &"offer"
const WHY_NOT_YET: StringName = &"not_yet"
const WHY_NO_CHOICE: StringName = &"no_choice"
const WHY_CHOSEN: StringName = &"chosen"
## D237 (14.11.2026): czas leci zawsze – ekrany zycia (build, counter, drafting, offer, upgrade_tree, backroom,
## pomieszczenia) NIE pauzuja piasku. Pauza tylko: menu, tutorial_modal, shackles, demon_scene, game_end, debug.
const WHY_NO_BACKROOM: StringName = &"no_backroom"
const WHY_NO_ROOM_SCREEN: StringName = &"no_room_screen"
const WHY_ROOM_CLOSED: StringName = &"room_closed"
## M6: Ocaleni (karta, Prog, Chor, Alembik) i pomocnicy – akcje kind survivor / helper widza boty.
const KIND_SURVIVOR: StringName = &"survivor"
const KIND_HELPER: StringName = &"helper"
## M7: Trofea, Haki, Rozaniec (kind trophy) i Tlum/Sito (kind chute) – widza je boty.
const KIND_TROPHY: StringName = &"trophy"
const KIND_CHUTE: StringName = &"chute"
## Z24: Danina (pay_tribute).
const KIND_TRIBUTE: StringName = &"tribute"
## M8: Koperty (kind envelope – zakup i sesja otwierania), Reka (kind hand), okno Reki (kind ui).
const KIND_ENVELOPE: StringName = &"envelope"
const KIND_HAND: StringName = &"hand"
const WHY_NO_OFFER: StringName = &"no_offer"
const WHY_NO_SESSION: StringName = &"no_session"
const WHY_NOT_READY: StringName = &"not_ready"
const WHY_HAND_CLOSED: StringName = &"hand_closed"
const WHY_HAND_OPEN: StringName = &"hand_open"
## M9: Lata, Kajdany, Scena, koniec gry (kind years – widza je boty). Stan game_won: koniec gry trwa (continue_end).
const KIND_YEARS: StringName = &"years"
const STATE_GAME_WON: StringName = &"game_won"
const WHY_NO_ALARM: StringName = &"no_alarm"
## M10: drzewko Maszyny (kind upgrade – widza je boty; zakup bez otwartego ekranu).
const KIND_UPGRADE: StringName = &"upgrade"
const SCREEN_UPGRADE_TREE: StringName = &"upgrade_tree"
## M11: ekrany miedzy zyciami (between_screen) i powody why_disabled postaci / Paktu.
const SCREEN_CHARACTER_UNLOCK: StringName = &"character_unlock"
const SCREEN_CHARACTER_SELECT: StringName = &"character_select"
const SCREEN_PACT_CHOICE: StringName = &"pact_choice"
const WHY_PACT_CHOICE: StringName = &"pact_choice"
const WHY_NO_PACT_CHOICE: StringName = &"no_pact_choice"
const WHY_SCREEN: StringName = &"wrong_screen"
const FLOW_CELLAR: StringName = &"cellar"
## M12 – menu, zapis zycia (ustawienia_i_zapis.md §4).
const KIND_MENU: StringName = &"menu"
const STATE_MENU: StringName = &"menu"
const MENU_PAUSE: StringName = &"pause"
const MENU_MAIN: StringName = &"main"
const PAUSE_MENU: StringName = &"menu"
const WHY_NO_RUN: StringName = &"no_run"
const WHY_RUN_SUSPENDED: StringName = &"run_in_progress"
const WHY_TUTORIAL_OFF: StringName = &"tutorial_off"
const WHY_DECISION_OPEN: StringName = &"decision_open"
const WHY_LOCKED_CIRCLE: StringName = &"circle_locked"
## Kamienie, w ktorych ekrany pomieszczen dzialaja (open_room) – od M7 wszystkie (Hakownia/Piec).
const ROOM_SCREEN_MILESTONES: Array[String] = ["M4", "M6", "M7"]
## Prawdziwe smierci (dymki demona przechodza na kolejne zycie – Q-034b): koniec piasku i oddanie calego ciala (D249).
const DEATH_REASONS: Array[StringName] = [&"sand_out", &"body_gone"]

## > 0: advance() konczy zycie powodem &"max_ticks" po tylu tickach (runner: --max-ticks). 0 = bez limitu.
var max_ticks: int = 0
## true = advance() dozwolone takze w buildzie release (runner symulacji).
var sim_mode: bool = false
## Podsumowanie ostatniego rozliczonego zycia (life_settled).
var last_summary: Dictionary = {}
## Ekran miedzy zyciami: life_summary / scar_tree / "" (przed pierwszym zyciem albo w zyciu);
## M11: character_unlock (kolejka pending_unlocks), pact_choice, character_select.
var between_screen: StringName = &""
## M11: postacie odblokowane w ostatnim rozliczeniu, ktorych plansze jeszcze czekaja (pierwsza = biezaca).
var pending_unlocks: Array[StringName] = []
## M11: true = begin_life {character} przyjmuje tez zablokowane postacie (symulacja --allow-locked).
var allow_locked: bool = false
## M11: > 0 = Krag kolejnych zyc ustalony z gory (runner --circle) – wybor Paktu liczony dla niego.
var forced_circle: int = 0
## M12: menu pauzy otwarte (Esc w zyciu; pauza &"menu").
var menu_open: bool = false
## M12: menu glowne (start gry, po MAIN MENU). Ustawia scripts/main/main.gd (enter_main_menu) i akcja main_menu.
var main_menu_open: bool = false
## M12: Drzewo Blizn otwarte z menu glownego (close_scar_tree wraca do menu).
var _tree_from_menu: bool = false
## in_life / game_won (M9: koniec gry na ekranie, zycie jeszcze trwa) / between_lives / menu (M12) – tylko odczyt.
var state: StringName:
	get:
		if menu_open or main_menu_open:
			return STATE_MENU
		if Run.is_alive and Run.years_sys != null and Run.years_sys.won:
			return STATE_GAME_WON
		return STATE_IN_LIFE if Run.is_alive else STATE_BETWEEN_LIVES


## Start zycia. opts: seed (brak = z zegara), character, circle (brak / 0 = Meta.circle_unlocked – najwyzszy
## odblokowany; wybor Kregu w menu – M12, Q-166 p. 14), overrides {sciezka: wartosc} (DB.balance).
## Trwajace zycie jest najpierw konczone powodem &"restarted".
func start_life(opts: Dictionary = {}) -> Dictionary:
	if Run.is_alive:
		end_life(&"restarted")
	# M12: nowe zycie przy zapisanym zyciu w toku = porzucenie zapisu (bez rozliczenia – ROBOCZE, KOLEJKA).
	if Save.has_run():
		Save.clear_run(&"abandoned")
	menu_open = false
	main_menu_open = false
	_tree_from_menu = false
	# Dymki demona przechodza na nowe zycie tylko po prawdziwej smierci (DEATH_REASONS; np. TUT_FIRST_DEATH przed
	# „Again. Life n.”, DEMON_BODY_GONE).
	# Q-034b: biezacy dymek konczy sie w starym zyciu zdarzeniem demon_speech_ended {reason: carried}, a w nowym
	# wraca demon_speech z carried: true (metryki dymkow licza tylko carried == false).
	var carry: Array = Run.demon.hand_over() if Run.demon != null and DEATH_REASONS.has(Run.end_reason) else []
	var overrides: Variant = opts.get("overrides", {})
	if overrides is Dictionary:
		for path: Variant in overrides:
			DB.balance.override(str(path), overrides[path])
	var life_seed: int = int(opts["seed"]) if opts.has("seed") else Rng.random_seed()
	Rng.set_seed(life_seed)
	Hourglass.reset()
	var circle := int(opts.get("circle", 0))
	var character := StringName(str(opts.get("character", Meta.DEFAULT_CHARACTER)))
	if CharacterSystem.def_of(character) == null and not DB.all(&"characters").is_empty():
		push_error("GameAPI.start_life: nieznana postac '%s' – Skazaniec" % character)
		character = Meta.DEFAULT_CHARACTER
	Run.start({
		"seed": life_seed,
		"life_index": Meta.lives_played + 1,
		"character": character,
		"circle": circle if circle > 0 else default_circle(),
		"demon_carry": carry,
	})
	last_summary = {}
	between_screen = &""
	pending_unlocks = []
	# M11: kolejnosc efektow startu – postac (character:<id>) → perki → Pakty (12 §2.6, 16 §2.3).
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
		"tick_seconds": DB.balance.tick_seconds,
		"start_sand_s": Hourglass.sand_s(),
		"perks": perks,
		"character_effects": char_effects,
		"start_machine": String(CharacterSystem.start_machine(Run.character)),
		"pacts": ScarTreeSystem.active_pacts(Run.circle).map(func(x: StringName) -> String: return String(x)),
	})
	Hourglass.announce()
	Run.start_floor()
	Run.life.after_life_started()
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
	ReelPause.release()  # pauzy logiki automatu (bonus / Ocalony) nie przechodza za smierc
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
	if TutorialSystem.modal_active():  # D250: okno samouczka – tylko tutorial_next (+ Esc / quit)
		GameMenu.tutorial_modal_actions(out, alive)
		return out
	out.append(_action(&"noop", KIND_WAIT, {}, {}, alive, why, "ACTION_NOOP"))
	var has_speech := alive and Run.demon != null and not Run.demon.current.is_empty()
	out.append(_action(&"dismiss_speech", KIND_UI, {}, {}, has_speech,
		&"" if has_speech else (why if not alive else WHY_NO_SPEECH), "ACTION_DISMISS_SPEECH"))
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
		out.append(_action(&"debug_add_key", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_ADD_KEY"))
		out.append(_action(&"debug_add_crystals", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_ADD_CRYSTALS"))
		out.append(_action(&"debug_buy_schematics", KIND_DEBUG, {}, {}, dbg_ok, dbg_why, "ACTION_DEBUG_BUY_SCHEMATICS"))
		out.append(_action(&"debug_add_years", KIND_DEBUG, {"n": int(DB.balance.get_value("debug.years_step", 0))}, {},
			dbg_ok, dbg_why, "ACTION_DEBUG_ADD_YEARS"))
		for c in range(1, DB.circle_count() + 1):
			var cur := Meta.circle_unlocked == c
			out.append(_action(&"debug_set_circle", KIND_DEBUG, {"circle": c}, {}, debug and not cur,
				(WHY_CHOSEN if cur else &"") if debug else WHY_DEBUG_ONLY, "ACTION_DEBUG_SET_CIRCLE"))
	if alive:
		out.append(_action(&"open_menu", KIND_MENU, {}, {}, true, &"", "ACTION_OPEN_MENU"))
	# M9: nakladka Lat (wybor Kajdan / Scena / koniec gry) – blokuje wszystkie inne akcje (kamien §7 p. 10).
	if alive and Run.years_sys != null and Run.years_sys.overlay() != &"":
		var only: Array[Dictionary] = []
		_overlay_actions(only)
		only.append(_action(&"open_menu", KIND_MENU, {}, {}, true, &"", "ACTION_OPEN_MENU"))
		return only
	if alive and Run.envelopes != null and Run.envelopes.busy():
		# M8: stol Koperty – tylko akcje sesji (kamien M8 §7 p. 11); od D237 piasek leci w trakcie sesji.
		_session_actions(out)
		return out
	if alive and Run.tribute != null:
		_tribute_actions(out)
	if alive and Run.machines != null:
		_floor_actions(out)
		_m4_actions(out)
		_schematic_actions(out)
		_survivor_actions(out)
		_helper_actions(out)
		_m7_actions(out)
		_m8_actions(out)
		_m9_actions(out)
		_upgrade_actions(out)
		out.append_array(Run.trough.actions() + Run.reels.actions())  # P-100 A Koryto (API.md §2.8); automat pull_lever
	if not alive:
		_between_actions(out)
		GameMenu.common_actions(out, true)
	return out


## D250: otwarte okno samouczka (pola jak tutorial_step) albo {} – UI sprawdza po otwarciu ekranu.
func tutorial_active() -> Dictionary:
	return TutorialSystem.active_json()


## Z24 (D225, D228): pay_tribute {currency: blood|souls} – tylko w oknie decyzji Daniny (stan demanded);
## cost = kwota zadania; why no_currency. Poza oknem akcji nie ma na liscie.
## D256 T3 Nadplata: pay_tribute {currency, overpay: true} (po zwyklych) – cost = kwota × tribute.overpay_mult, why
## no_currency | limit (tribute.overpay_limit na zycie); preview.sand_s = +piasek (poza limitem zabojstw).
func _tribute_actions(out: Array[Dictionary]) -> void:
	if Run.tribute.state != TributeSystem.DEMANDED:
		return
	for overpay: bool in [false, true]:
		for cur: StringName in TributeSystem.CURRENCIES:
			var c := Run.tribute.can_pay(cur, overpay)
			var a := _action(&"pay_tribute", KIND_TRIBUTE, TributeSystem.action_params(cur, overpay),
				{String(cur): Run.tribute.price(cur, overpay)}, bool(c["ok"]), c["why"],
				"ACTION_PAY_TRIBUTE_OVERPAY" if overpay else "ACTION_PAY_TRIBUTE")
			a["preview"] = Run.tribute.action_preview(overpay)
			out.append(a)


## M3, miedzy zyciami: begin_life, open/close_scar_tree, reset_tree, buy_perk (kazda definicja perka, takze
## wylaczone – tooltip). Akcje Drzewa nie wymagaja otwartego ekranu (boty go nie otwieraja).
func _between_actions(out: Array[Dictionary]) -> void:
	# M11: plansza odblokowania – tylko continue_unlock / play_as (kamien §7 p. 9).
	_prune_unlocks()
	if between_screen == SCREEN_CHARACTER_UNLOCK and not pending_unlocks.is_empty():
		_unlock_actions(out)
		return
	_start_actions(out)
	var tree_open := between_screen == SCREEN_SCAR_TREE
	out.append(_action(&"open_scar_tree", KIND_SCREEN, {}, {}, not tree_open, WHY_SCREEN_OPEN if tree_open else &"",
		"ACTION_OPEN_SCAR_TREE"))
	out.append(_action(&"close_scar_tree", KIND_SCREEN, {}, {}, tree_open, &"" if tree_open else WHY_NO_SCREEN,
		"ACTION_CLOSE_SCAR_TREE"))
	var has_perks := not Meta.perks_owned.is_empty()
	# M12: zycie w toku zawieszone (zapis) – Drzewo tylko do podgladu (CARVE disabled jak w zyciu, kamien §2).
	var suspended := Save.has_run()
	var reset := _action(&"reset_tree", KIND_META, {}, {}, has_perks and not suspended,
		WHY_RUN_SUSPENDED if suspended else (&"" if has_perks else WHY_NO_PERKS), "ACTION_RESET_TREE")
	reset["preview"] = {"count": Meta.perks_owned.size(), "refund": ScarTreeSystem.refund_total()}
	out.append(reset)
	_perk_option_actions(out)
	_carry_actions(out)
	for def in ScarTreeSystem.all_defs():
		var can := ScarTreeSystem.can_buy(def.id)
		var a := _action(&"buy_perk", KIND_META, {"perk": String(def.id)}, {"scars": ScarTreeSystem.price(def.id)},
			bool(can["ok"]) and not suspended, WHY_RUN_SUSPENDED if suspended and bool(can["ok"]) else can["why"],
			"ACTION_BUY_PERK")
		a["preview"] = ScarTreeSystem.node_json(def)
		out.append(a)


## M11: kolejka plansz tylko z postaci nadal odblokowanych w Meta (Meta wczytana/wyzerowana po rozliczeniu –
## np. --meta, testy); pusta przy ekranie planszy -> podsumowanie.
func _prune_unlocks() -> void:
	pending_unlocks = pending_unlocks.filter(func(c: StringName) -> bool: return Meta.characters_unlocked.has(c))
	if between_screen == SCREEN_CHARACTER_UNLOCK and pending_unlocks.is_empty():
		between_screen = SCREEN_LIFE_SUMMARY if not last_summary.is_empty() else &""


## M11: plansza odblokowania – continue_unlock i play_as {character} dla biezacej (pierwszej w kolejce).
func _unlock_actions(out: Array[Dictionary]) -> void:
	var cur := pending_unlocks[0]
	var c := _action(&"continue_unlock", KIND_META, {}, {}, true, &"", "ACTION_CONTINUE_UNLOCK")
	c["preview"] = {"character": String(cur), "left": pending_unlocks.size()}
	out.append(c)
	var p := _action(&"play_as", KIND_META, {"character": String(cur)}, {}, true, &"", "ACTION_PLAY_AS")
	var d := CharacterSystem.def_of(cur)
	p["preview"] = CharacterSystem.character_json(d) if d != null else {}
	out.append(p)


## M11: start zycia – next_life (BEGIN LIFE: ekran Paktu / wyboru postaci albo od razu zycie), pact_choose per
## wyryty Pakt + NO PACT (pact ""), begin_life per postac (zablokowane – why locked; --allow-locked) i begin_life {}
## (ostatnia postac). Przy oczekujacym wyborze Paktu begin_life stoi (why pact_choice).
func _start_actions(out: Array[Dictionary]) -> void:
	var circle := next_circle()
	var pact_needed := ScarTreeSystem.pact_choice_needed(circle)
	var nl := _action(&"next_life", KIND_META, {}, {}, true, &"", "ACTION_NEXT_LIFE")
	nl["preview"] = start_flow_json()
	out.append(nl)
	if pact_needed:
		for pid in ScarTreeSystem.carved_pacts():
			var a := _action(&"pact_choose", KIND_META, {"pact": String(pid)}, {}, true, &"", "ACTION_PACT_CHOOSE")
			var pd := ScarTreeSystem.def_of(pid)
			a["preview"] = {"perk": String(pid), "effects": pd.effects.duplicate(true) if pd != null else [],
				"price_effects": pd.price_effects.duplicate(true) if pd != null else [],
				"name_key": pd.name_key if pd != null else "", "circle": circle}
			out.append(a)
	var none := _action(&"pact_choose", KIND_META, {"pact": ""}, {}, pact_needed,
		&"" if pact_needed else WHY_NO_PACT_CHOICE, "ACTION_PACT_CHOOSE")
	none["preview"] = {"perk": "", "circle": circle}
	out.append(none)
	var why_pact: StringName = WHY_PACT_CHOICE if pact_needed else &""
	for d in CharacterSystem.all_defs():
		var can := CharacterSystem.can_play(d.id, allow_locked)
		var why: StringName = why_pact if bool(can["ok"]) else can["why"]
		var b := _action(&"begin_life", KIND_META, {"character": String(d.id)}, {}, why == &"", why,
			"ACTION_BEGIN_LIFE")
		b["preview"] = {"character": String(d.id), "start_machine": String(CharacterSystem.start_machine(d.id)),
			"unlocked": CharacterSystem.is_unlocked(d.id)}
		out.append(b)
	var g := _action(&"begin_life", KIND_META, {}, {}, not pact_needed, why_pact, "ACTION_BEGIN_LIFE")
	g["preview"] = {"character": String(CharacterSystem.default_character())}
	out.append(g)


## Krag zycia bez jawnego circle: wybor z menu (Settings.circle, D133) w granicach odblokowanych, inaczej
## najwyzszy odblokowany. Symulacja: Settings.circle = 0 – jak przed M12.
func default_circle() -> int:
	var top := maxi(1, Meta.circle_unlocked)
	return Settings.circle if Settings.circle >= 1 and Settings.circle <= top else top


## Krag nastepnego zycia (begin_life bez circle = Meta.circle_unlocked – D133; runner --circle – forced_circle).
func next_circle() -> int:
	# M12 (D133): Krag wybrany w menu (Settings.circle, select_circle); 0 albo powyzej odblokowanego = najwyzszy.
	return forced_circle if forced_circle > 0 else default_circle()


## M11: przeplyw startu (UI routera, boty): {next: pact_choice | character_select | cellar, pact_choice,
## character_select, selected, circle, carved_pacts, active_pacts, active_pact, unlocks_pending}.
func start_flow_json() -> Dictionary:
	var circle := next_circle()
	var pact := ScarTreeSystem.pact_choice_needed(circle)
	var sel := CharacterSystem.select_needed()
	var nxt := SCREEN_PACT_CHOICE if pact else (SCREEN_CHARACTER_SELECT if sel else FLOW_CELLAR)
	return {
		"next": String(nxt), "pact_choice": pact, "character_select": sel,
		"selected": String(CharacterSystem.default_character()), "circle": circle,
		"carved_pacts": ScarTreeSystem.carved_pacts().map(func(x: StringName) -> String: return String(x)),
		"active_pacts": ScarTreeSystem.active_pacts(circle).map(func(x: StringName) -> String: return String(x)),
		"active_pact": String(Meta.active_pact),
		"unlocks_pending": pending_unlocks.map(func(x: StringName) -> String: return String(x)),
	}


## M2: open_build, close_screen, build_machine (kazda definicja), dismantle (kazda Maszyna), place_victim (kazda
## para ofiara przy pierscieniu × wolna Maszyna; tylko enabled – pary z zajetymi Maszynami nie sa generowane).
func _floor_actions(out: Array[Dictionary]) -> void:
	var open := Run.screen() != &""
	out.append(_action(&"open_build", KIND_SCREEN, {}, {}, not open, WHY_SCREEN_OPEN if open else &"",
		"ACTION_OPEN_BUILD"))
	out.append(_action(&"close_screen", KIND_SCREEN, {}, {}, open, &"" if open else WHY_NO_SCREEN,
		"ACTION_CLOSE_SCREEN"))
	for def: Resource in DB.all(&"machines"):
		var md := def as MachineDef
		if md == null or not Run.machines.is_unlocked(md):
			continue
		var can := Run.machines.can_build(md.id)
		var a := _action(&"build_machine", KIND_BUILD, {"machine": String(md.id)}, Run.machines.build_cost(md),
			bool(can["ok"]), can["why"], "ACTION_BUILD_MACHINE")
		var built := 0
		for inst in Run.machines.instances:
			if inst.def_id == md.id:
				built += 1
		a["preview"] = {"family": String(md.family), "tier": md.tier, "slot_size": md.slot_size,
			"work_time_s": md.work_time_s, "series_size": md.series_size, "crystal_slots": md.crystal_slots,
			"rule": String(md.special_rule), "loot_bonus_pct": md.loot_bonus_pct, "built": built,
			"desc_args": TextFmt.args(md.desc_args, md)}
		out.append(a)
	for m in Run.machines.instances:
		var cd := Run.machines.can_dismantle(m.id)
		var def := DB.machine(m.def_id) as MachineDef
		var a2 := _action(&"dismantle", KIND_BUILD, {"machine": m.id}, {}, bool(cd["ok"]), cd["why"],
			"ACTION_DISMANTLE")
		a2["preview"] = {"refund_scrap": Run.machines.dismantle_refund(def) if def != null else 0}
		out.append(a2)
	var idle := Run.machines.idle_machines()
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		for m in idle:
			var a3 := _action(&"place_victim", KIND_PLACE, {"victim": v.id, "machine": m.id}, {}, true, &"",
				"ACTION_PLACE_VICTIM")
			a3["preview"] = Run.resolve.preview(m, v)
			out.append(a3)


## M4: Lada (open_counter, buy_counter per pozycja; Szal – per Maszyna), Zaplecze (open_backroom, open_room,
## build_room, use_key per cel, sacrifice per czesc), krysztaly (insert_crystal per Maszyna ze slotem × krysztal
## w zapasie; tylko pary z wolnym slotem i zapasem – jak place_victim).
func _m4_actions(out: Array[Dictionary]) -> void:
	var open := Run.screen() != &""
	out.append(_action(&"open_counter", KIND_SCREEN, {}, {}, not open, WHY_SCREEN_OPEN if open else &"",
		"ACTION_OPEN_COUNTER"))
	out.append(_action(&"open_backroom", KIND_SCREEN, {}, {}, not open, WHY_SCREEN_OPEN if open else &"",
		"ACTION_OPEN_BACKROOM"))
	var in_backroom := Run.screen() == SCREEN_BACKROOM
	for res: Resource in DB.all(&"rooms"):
		var rd := res as RoomDef
		if rd == null:
			continue
		var why: StringName = &""
		if not in_backroom:
			why = WHY_NO_BACKROOM
		elif rd.screen_id == &"":
			why = WHY_NO_ROOM_SCREEN
		elif not Run.backroom.is_open(rd.id):
			why = WHY_ROOM_CLOSED
		elif not ROOM_SCREEN_MILESTONES.has(rd.screen_milestone):
			why = CounterSystem.WHY_NOT_YET
		var ar := _action(&"open_room", KIND_SCREEN, {"room": String(rd.id)}, {}, why == &"", why, "ACTION_OPEN_ROOM")
		ar["preview"] = {"screen": String(rd.screen_id), "milestone": rd.screen_milestone}
		out.append(ar)
		if rd.kind == BackroomSystem.KIND_BUILD:
			var cb := Run.backroom.can_build(rd.id)
			out.append(_action(&"build_room", KIND_BACKROOM, {"room": String(rd.id)}, Run.backroom.build_cost(rd),
				bool(cb["ok"]), cb["why"], "ACTION_BUILD_ROOM"))
	for t in Run.backroom.key_targets():
		var ck := Run.backroom.can_use_key(t)
		out.append(_action(&"use_key", KIND_BACKROOM, {"target": String(t)}, {"keys": 1}, bool(ck["ok"]), ck["why"],
			"ACTION_USE_KEY"))
	# D249 (Rzeznia): jedna akcja na rodzaj czesci, poki zostaly sztuki; po Glowie reszta why head_gone.
	for sp: Variant in DB.sacrifices:
		var part := StringName(str((sp as Dictionary).get("part", "")))
		var left := Run.backroom.parts_left(part)
		if left <= 0:
			continue
		var cs := Run.backroom.can_sacrifice(part)
		var a := _action(&"sacrifice", KIND_BACKROOM, {"part": String(part)}, {}, bool(cs["ok"]), cs["why"],
			"ACTION_SACRIFICE")
		a["preview"] = {"sand_s": Run.backroom.sand_for(part), "left": left,
			"count": BackroomSystem.part_count(part), "head": BackroomSystem.is_head(part),
			"fatal": Run.backroom.is_fatal(part)}
		out.append(a)
	for it: Variant in DB.counter_items:
		var item := StringName(str((it as Dictionary).get("id", "")))
		var cur := str((it as Dictionary).get("currency", ""))
		var price := Run.counter.price(item)
		var cost := {cur: price} if price >= 0 else {}
		if StringName(str((it as Dictionary).get("target", ""))) == CounterSystem.TARGET_MACHINE \
				and not Run.machines.instances.is_empty():
			for m in Run.machines.instances:
				var cm := Run.counter.can_buy(item, {"machine": m.id})
				# Feedback 14.11.2026: cena zalezna od Maszyny (HARTOWANIE – machine_level).
				var mp := Run.counter.price(item, {"machine": m.id})
				out.append(_action(&"buy_counter", KIND_COUNTER, {"item": String(item), "machine": m.id},
					{cur: mp} if mp >= 0 else {}, bool(cm["ok"]), cm["why"], "ACTION_BUY_COUNTER"))
			continue
		# M9: Zerwanie Kajdan – akcja per noszone (zwykle) Kajdany; bez Kajdan – jedna akcja z why.
		if StringName(str((it as Dictionary).get("target", ""))) == CounterSystem.TARGET_SHACKLE \
				and not Run.years_sys.shackles.is_empty():
			for sh in Run.years_sys.shackles:
				var csh := Run.counter.can_buy(item, {"shackle": String(sh)})
				out.append(_action(&"buy_counter", KIND_COUNTER, {"item": String(item), "shackle": String(sh)}, cost,
					bool(csh["ok"]), csh["why"], "ACTION_BUY_COUNTER"))
			continue
		var c := Run.counter.can_buy(item)
		var ca := _action(&"buy_counter", KIND_COUNTER, {"item": String(item)}, cost, bool(c["ok"]), c["why"],
			"ACTION_BUY_COUNTER")
		var eff: Dictionary = (it as Dictionary).get("effect", {})
		if str(eff.get("type", "")) == "chute_upgrade":
			# Z08: podglad poziomu Zsypu (Tlum: +pierscien, fala, interwal, wycena; Sito: wycena, rzadcy, Lekcy).
			var path := StringName(str(eff.get("path", "")))
			ca["preview"] = {"path": String(path), "level": Run.chute.level_of(path),
				"max": DB.chute_max_level(path), "next": Run.chute.next_level(path)}
		out.append(ca)
	var stock: Array[StringName] = []
	for res2: Resource in DB.all(&"crystals"):
		if Run.crystal_count(res2.get(&"id")) > 0:
			stock.append(res2.get(&"id"))
	for m2 in Run.machines.instances:
		if Run.machines.crystal_slots(m2) <= 0 or m2.crystal != &"":
			continue
		for cid in stock:
			var ai := _action(&"insert_crystal", KIND_CRYSTAL, {"machine": m2.id, "crystal": String(cid)},
				{"crystal": String(cid)}, true, &"", "ACTION_INSERT_CRYSTAL")
			var cdef := DB.crystal(cid) as CrystalDef
			ai["preview"] = {"family": String(m2.family), "effects": cdef.effects_json(m2.family),
				"desc_key": str(cdef.desc_key_by_family.get(String(m2.family), "")),
				"desc_args": TextFmt.args(cdef.desc_args, cdef.desc_holder(m2.family))}
			out.append(ai)


## M5: Stol kreslarski (open_drafting – ekran bez pauzy, D237; buy_schematic per wezel, takze zamkniete – tooltip/why),
## oferta demona (open_offer – bez pauzy, D237; pick_offer per karta, decline_offer, reroll_offer – NOT YET do M9).
## buy_schematic i pick_offer nie wymagaja otwartego ekranu (boty go nie otwieraja).
func _schematic_actions(out: Array[Dictionary]) -> void:
	var sch := Run.schematics
	var open := Run.screen() != &""
	out.append(_action(&"open_drafting", KIND_SCREEN, {}, {}, not open, WHY_SCREEN_OPEN if open else &"",
		"ACTION_OPEN_DRAFTING"))
	for d in SchematicSystem.all_defs():
		var can := sch.can_buy(d.id)
		var a := _action(&"buy_schematic", KIND_SCHEMATIC, {"schematic": String(d.id)}, sch.price(d.id),
			bool(can["ok"]), can["why"], "ACTION_BUY_SCHEMATIC")
		a["preview"] = sch.node_json(d)
		var need := int(sch.price(d.id)["crystals"])
		if need > 0:
			(a["preview"] as Dictionary)["crystals_auto"] = sch.choose_crystals(need).map(
				func(c: StringName) -> String: return String(c))
		out.append(a)
	var has := sch.has_offer()
	var why_offer: StringName = &"" if has else SchematicSystem.WHY_NO_OFFER
	# M8: open_offer otwiera tez Drobny Druk (oferty sie nie nakladaja – jedna naraz).
	var fp := Run.envelopes != null and Run.envelopes.fine_print_active()
	var can_open := (has or fp) and not open
	var ao := _action(&"open_offer", KIND_SCREEN, {}, {}, can_open,
		&"" if can_open else (why_offer if not (has or fp) else WHY_SCREEN_OPEN), "ACTION_OPEN_OFFER")
	ao["preview"] = {"type": "fine_print" if fp else ("schematic" if has else "")}
	out.append(ao)
	for card: Variant in sch.offer_cards():
		var cd: Dictionary = card
		var ap := _action(&"pick_offer", KIND_SCHEMATIC, {"schematic": cd["id"]},
			{} if bool(cd["free"]) else cd["price"], true, &"", "ACTION_PICK_OFFER")
		ap["preview"] = cd
		out.append(ap)
	out.append(_action(&"decline_offer", KIND_SCHEMATIC, {}, {}, has, why_offer, "ACTION_DECLINE_OFFER"))
	# M9: reroll oferty za Lata (3 + 1 za uzycie; Krag VI ×1.25).
	var cr := sch.can_reroll()
	var ar := _action(&"reroll_offer", KIND_SCHEMATIC, {}, {"years": sch.reroll_price()}, bool(cr["ok"]), cr["why"],
		"ACTION_REROLL_OFFER")
	ar["preview"] = {"rerolls": sch.rerolls, "price": sch.reroll_price()}
	out.append(ar)
	out.append(sch.mark_seen_action())  # schematics_mark_seen {} (+ ids w decide) – zakladka Maszyn: nowe schematy


## M5, miedzy zyciami: wybor opcji perka (Remembered Drawing – rodzina, gdy efekt schematic_goal_met bez family).
## Jedna akcja na opcje; wybrana – disabled (chosen). Perk musi byc wyryty.
func _perk_option_actions(out: Array[Dictionary]) -> void:
	for def in ScarTreeSystem.all_defs():
		var opts := perk_options(def)
		if opts.is_empty():
			continue
		var owned := Meta.perks_owned.has(def.id)
		var cur := str(Meta.perk_choices.get(String(def.id), ""))
		for o in opts:
			var why: StringName = &""
			if not owned:
				why = WHY_NO_CHOICE
			elif cur == o:
				why = WHY_CHOSEN
			var a := _action(&"choose_perk_option", KIND_META, {"perk": String(def.id), "option": o}, {}, why == &"",
				why, "ACTION_CHOOSE_PERK_OPTION")
			var fallback := String(SchematicSystem.perk_family_choice(def.id)) if opts[0] != String(HelperSystem.CLASSES[0]) \
				else ""
			a["preview"] = {"current": cur if cur != "" else fallback}
			out.append(a)


## Opcje wyboru perka: efekt schematic_goal_met bez pola family → rodziny (M5); start_with_helper z class choice →
## klasy pomocnika (M6, Pact of the Flock). Pusta = perk bez wyboru.
static func perk_options(def: PerkDef) -> Array[String]:
	var out: Array[String] = []
	for e in def.effects:
		if str(e.get("type", "")) == "schematic_goal_met" and str(e.get("family", "")) == "":
			for f in SchematicSystem.FAMILIES:
				out.append(String(f))
			break
		if str(e.get("type", "")) == "start_with_helper" and str(e.get("class", "")) == String(HelperSystem.CLASS_CHOICE):
			for c in HelperSystem.CLASSES:
				out.append(String(c))
			break
	return out


## Wykonuje akcje z listy available_actions() (id + params zgodne, enabled). Inaczej {ok: false, reason: not_available}.
func decide(action: Dictionary) -> Dictionary:
	var id := StringName(str(action.get("id", "")))
	var params: Dictionary = action.get("params", {}) if action.get("params", {}) is Dictionary else {}
	if id == &"pact_choose" and params.has("pact") and params["pact"] == null:
		params = params.duplicate()
		params["pact"] = ""
	var listed := _find_listed(id, params)
	if listed.is_empty() or not bool(listed.get("enabled", false)):
		var why: String = String(listed.get("why_disabled", &"")) if not listed.is_empty() else "unlisted"
		why = String(TutorialSystem.WHY_MODAL) if listed.is_empty() and TutorialSystem.modal_active() else why
		EventBus.emit(&"action", {"id": String(id), "params": params, "ok": false, "reason": why})
		return {"ok": false, "reason": String(REASON_NOT_AVAILABLE), "result": {"why_disabled": why}}
	EventBus.emit(&"action", {"id": String(id), "params": params, "ok": true})
	var result: Dictionary = {}
	match id:
		&"noop":
			pass
		&"dismiss_speech":
			result = {"dismissed": Run.demon.dismiss()}
		&"tutorial_next":
			result = TutorialSystem.next()
		&"pay_tribute":
			result = Run.tribute.pay(StringName(str(listed["params"]["currency"])),
				bool(listed["params"].get("overpay", false)))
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
			Meta.scars += n
			EventBus.emit(&"scars_changed", {"delta": n, "scars": Meta.scars, "source": "debug"})
			result = {"scars": Meta.scars}
		&"begin_life":
			main_menu_open = false
			result = _begin_life(params)
		&"next_life":
			main_menu_open = false
			result = _next_life(params)
		&"continue_unlock":
			result = _pop_unlock()
		&"play_as":
			var who := StringName(str(listed["params"]["character"]))
			Meta.last_character = who
			Save.save_meta()
			EventBus.emit(&"character_selected", {"character": String(who), "source": "play_as", "locked": false})
			result = _pop_unlock()
			result["character"] = String(who)
		&"pact_choose":
			result = _pact_choose(StringName(str(listed["params"]["pact"])))
		&"open_scar_tree":
			_tree_from_menu = main_menu_open
			main_menu_open = false
			between_screen = SCREEN_SCAR_TREE
			EventBus.emit(&"screen_opened", {"id": String(SCREEN_SCAR_TREE), "machine": ""})
			result = {"screen": String(SCREEN_SCAR_TREE),
				"tutorial_key": TutorialSystem.trigger_meta(&"FIRST_SCAR_TREE")}
		&"close_scar_tree":
			between_screen = SCREEN_LIFE_SUMMARY if not last_summary.is_empty() and not _tree_from_menu else &""
			EventBus.emit(&"screen_closed", {"id": String(SCREEN_SCAR_TREE)})
			result = {"screen": String(between_screen)}
			if _tree_from_menu:
				_tree_from_menu = false
				GameMenu.enter_main(&"scar_tree")
				result["menu"] = String(MENU_MAIN)
		&"buy_perk":
			var perk := StringName(str(listed["params"]["perk"]))
			var price := ScarTreeSystem.buy(perk)
			result = {"perk": String(perk), "price": price, "scars": Meta.scars,
				"tutorial_key": TutorialSystem.trigger_meta(&"FIRST_PERK")}
		&"reset_tree":
			result = ScarTreeSystem.reset()
			result["scars"] = Meta.scars
		&"open_build":
			result = _open_screen(SCREEN_BUILD, str(params.get("machine", "")))
		&"open_counter":
			result = _open_screen(SCREEN_COUNTER, "")
		&"open_backroom":
			result = _open_screen(SCREEN_BACKROOM, "")
		&"open_room":
			# M7: ekran pomieszczenia = RoomDef.screen_id (Piec otwiera Hakownie).
			var rdef := DB.room(StringName(str(listed["params"]["room"]))) as RoomDef
			result = _open_screen(rdef.screen_id if rdef != null and rdef.screen_id != &"" \
				else StringName(str(listed["params"]["room"])), "")
		&"close_screen":
			var top: StringName = Run.screens.pop_back()
			EventBus.emit(&"screen_closed", {"id": String(top)})
			result = {"screen": String(top)}
		&"buy_counter":
			var bp: Dictionary = listed["params"]
			result = Run.counter.buy(StringName(str(bp["item"])), bp)
		&"insert_crystal":
			result = Run.machines.insert_crystal(int(listed["params"]["machine"]),
				StringName(str(listed["params"]["crystal"])))
		&"build_room":
			result = Run.backroom.build(StringName(str(listed["params"]["room"])))
		&"use_key":
			result = Run.backroom.use_key(StringName(str(listed["params"]["target"])))
		&"sacrifice":
			result = Run.backroom.sacrifice(StringName(str(listed["params"]["part"])))
		&"debug_add_key":
			Run.add_keys(1, &"debug")
			result = {"keys": Run.keys}
		&"debug_add_crystals":
			for res: Resource in DB.all(&"crystals"):
				Run.add_crystal(res.get(&"id"), 1, &"debug")
			result = {"crystals": Run.crystals.duplicate()}
		&"debug_buy_schematics":
			for d in SchematicSystem.all_defs():
				if not d.legendary:
					Run.schematics.grant(d.id, SchematicSystem.SOURCE_DEBUG)
			result = {"bought": Run.schematics.bought.size()}
		&"open_drafting":  # params.schematic (opcjonalnie) – wezel do zaznaczenia; nieznany -> "" (screen_opened)
			var sch := str(params.get("schematic", ""))
			result = _open_screen(SCREEN_DRAFTING, "", {"schematic": sch if SchematicSystem.def_of(sch) != null else ""})
		&"open_offer":
			if Run.envelopes != null and Run.envelopes.fine_print_active():
				result = Run.envelopes.open_fine_print()
			else:
				result = _open_screen(SCREEN_OFFER, "")
		&"buy_schematic":
			var chosen: Variant = params.get("crystals", [])
			result = Run.schematics.buy(StringName(str(listed["params"]["schematic"])),
				chosen if chosen is Array else [])
			if result.is_empty():
				return {"ok": false, "reason": String(SchematicSystem.WHY_BAD_CRYSTALS), "result": {}}
		&"pick_offer":
			result = Run.schematics.pick_offer(StringName(str(listed["params"]["schematic"])))
			_close_offer_screen()
		&"decline_offer":
			Run.schematics.decline_offer()
			_close_offer_screen()
		&"schematics_mark_seen":
			result = Run.schematics.mark_seen(params.get("ids", null))
		&"choose_perk_option":
			var perk_id := str(listed["params"]["perk"])
			Meta.perk_choices[perk_id] = str(listed["params"]["option"])
			Save.save_meta()
			EventBus.emit(&"perk_option_chosen", {"perk": perk_id, "option": Meta.perk_choices[perk_id]})
			result = {"perk": perk_id, "option": Meta.perk_choices[perk_id]}
		&"build_machine":
			var m := Run.machines.build(StringName(str(listed["params"]["machine"])))
			result = {"machine": m.id if m != null else -1}
		&"dismantle":
			result = {"refund_scrap": Run.machines.dismantle(int(listed["params"]["machine"]))}
		&"place_victim":
			result = _place_victim(int(listed["params"]["victim"]), int(listed["params"]["machine"]))
		&"survivor_choir", &"survivor_alembic":
			result = Run.survivors.decide(int(listed["params"]["survivor"]),
				SurvivorSystem.CHOICE_CHOIR if id == &"survivor_choir" else SurvivorSystem.CHOICE_ALEMBIC)
		&"survivor_recruit", &"choir_recruit":
			var lp: Dictionary = listed["params"]
			var key := "survivor" if id == &"survivor_recruit" else "member"
			result = Run.helpers.recruit(int(lp[key]), id == &"choir_recruit", StringName(str(lp["class"])),
				int(params.get("machine", -1)))
		&"choir_buy_seat":
			result = Run.survivors.buy_seat()
		&"alembic_buy_cauldron":
			result = Run.survivors.buy_cauldron()
		&"alembic_collect", &"alembic_insert": result = AlembicChambers.decide(Run.survivors, id, listed["params"])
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
		&"trophy_hang":
			result = Run.trophies.hang(int(listed["params"]["trophy"]))
		&"trophy_burn":
			result = Run.trophies.burn(int(listed["params"]["trophy"]))
		&"trophy_unhang_burn":
			result = Run.trophies.unhang_burn(int(listed["params"]["trophy"]))
		&"buy_hook":
			result = Run.trophies.buy_hook()
		&"rosary_pick":
			result = Run.trophies.rosary_pick(int(listed["params"]["member"]), StringName(str(listed["params"]["class"])))
		&"buy_envelope":
			var bp2: Dictionary = listed["params"]
			result = Run.envelopes.buy(StringName(str(bp2["envelope"])), bool(bp2.get("free", false)))
		&"tear_envelope":
			result = Run.envelopes.tear()
		&"reveal_card":
			result = Run.envelopes.reveal(int(listed["params"]["index"]))
		&"reveal_all":
			result = {"cards": Run.envelopes.reveal_all()}
		&"pick_card":
			result = Run.envelopes.pick(int(listed["params"]["index"]))
		&"reroll_envelope":
			result = Run.envelopes.reroll()
		&"take_envelope":
			result = Run.envelopes.take()
		&"discard_for_hand":
			result = Run.envelopes.discard_for_hand(int(listed["params"]["index"]))
		&"sign_fine_print":
			result = Run.envelopes.sign()
		&"refuse_fine_print":
			result = Run.envelopes.refuse()
		&"play_card":
			result = Run.hand.play(int(listed["params"]["index"]))
			if not bool(result.get("ok", true)):
				return {"ok": false, "reason": String(result["why"]), "result": {}}
		&"open_hand", &"close_hand":
			Run.hand.window_open = id == &"open_hand"
			EventBus.emit(&"screen_opened" if Run.hand.window_open else &"screen_closed",
				{"id": "hand", "machine": ""} if Run.hand.window_open else {"id": "hand"})
			result = {"open": Run.hand.window_open}
		&"pick_shackle":
			result = Run.years_sys.pick_shackle(StringName(str(listed["params"]["shackle"])))
		&"seal_pick":
			result = Run.years_sys.seal_pick(StringName(str(listed["params"]["shackle"])))
		&"continue_scene":
			result = Run.years_sys.continue_scene()
		&"continue_end":
			Run.years_sys.close_end()
			result = end_life(&"game_won")
		&"use_last_chance":
			result = Run.counter.buy(&"last_chance", {})
		&"reroll_offer":
			result = Run.schematics.reroll_offer()
		&"debug_add_years":
			Run.years_sys.add_years(float(listed["params"]["n"]), &"debug")
			result = {"years": Run.years}
		&"debug_set_circle":
			Meta.circle_unlocked = int(listed["params"]["circle"])
			EventBus.emit(&"circle_changed", {"circle": Meta.circle_unlocked, "source": "debug"})
			result = {"circle_unlocked": Meta.circle_unlocked}
		&"open_upgrade_tree":
			result = _open_screen(SCREEN_UPGRADE_TREE, str(params.get("machine", "")))
		&"buy_upgrade":
			result = Run.upgrades.buy(StringName(str(listed["params"]["node"])))
		&"trough_pick", &"trough_deepen": result = Run.trough.decide(id, listed["params"])
		&"pull_lever", &"reels_survivor_pick", &"reels_class_power": result = Run.reels.decide(id, listed["params"])
		&"open_menu", &"resume", &"main_menu", &"quit", &"continue_run", &"select_circle", &"skip_tutorial", \
				&"reset_tutorial":
			var m := GameMenu.decide(id, listed)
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


## M6: Ocaleni na karcie i na Progu (survivor_choir / survivor_alembic / survivor_recruit × klasa), Chor
## (choir_recruit per czlonek × klasa, choir_buy_seat), Alembik (alembic_buy_cauldron; reszta – AlembicChambers).
## Bez otwartego ekranu (Zaplecze nie pauzuje; boty go nie otwieraja).
func _survivor_actions(out: Array[Dictionary]) -> void:
	var sv := Run.survivors
	var hs := Run.helpers
	var rcost := {"sand_s": hs.recruit_cost_s()}
	var can_rec := {}
	for cls0 in HelperSystem.CLASSES:
		can_rec[cls0] = hs.can_recruit(cls0)
	for s in sv.pending_all():
		var sj := s.to_json()
		var where := String(s.state)
		var cc := sv.can_choir(s)
		var a := _action(&"survivor_choir", KIND_SURVIVOR, {"survivor": s.id}, {}, bool(cc["ok"]), cc["why"],
			"ACTION_SURVIVOR_CHOIR")
		var inc_key := "survivors.choir_income_innocent" if s.kind == SurvivorSystem.KIND_INNOCENT \
			else "survivors.choir_income"
		a["preview"] = {"survivor": sj, "where": where, "income": int(DB.balance.get_value(inc_key, 0)),
			"every_s": float(DB.balance.get_value("survivors.choir_every_s", 0.0))}
		out.append(a)
		var ca := sv.can_alembic(s)
		var b := _action(&"survivor_alembic", KIND_SURVIVOR, {"survivor": s.id}, {}, bool(ca["ok"]), ca["why"],
			"ACTION_SURVIVOR_ALEMBIC")
		b["preview"] = {"survivor": sj, "where": where, "table": sv.alembic_weights(s.kind),
			"time_s": DB.balance.ticks_to_s(sv.alembic_ticks())}
		out.append(b)
		for cls in HelperSystem.CLASSES:
			var why: StringName = &"" if s.can_recruit() else SurvivorSystem.WHY_CANT_RECRUIT
			if why == &"" and not bool(can_rec[cls]["ok"]):
				why = can_rec[cls]["why"]
			var r := _action(&"survivor_recruit", KIND_SURVIVOR, {"survivor": s.id, "class": String(cls)}, rcost,
				why == &"", why, "ACTION_SURVIVOR_RECRUIT")
			r["preview"] = _recruit_preview(cls)
			(r["preview"] as Dictionary)["survivor"] = sj
			(r["preview"] as Dictionary)["where"] = where
			out.append(r)
	for m in sv.choir:
		for cls in HelperSystem.CLASSES:
			var r2 := _action(&"choir_recruit", KIND_SURVIVOR, {"member": m.id, "class": String(cls)}, rcost,
				bool(can_rec[cls]["ok"]), can_rec[cls]["why"], "ACTION_CHOIR_RECRUIT")
			r2["preview"] = _recruit_preview(cls)
			out.append(r2)
	var seat := sv.next_seat_cost()
	var cs := sv.can_buy_seat()
	var a2 := _action(&"choir_buy_seat", KIND_SURVIVOR, {}, {"souls": seat} if seat >= 0 else {}, bool(cs["ok"]),
		cs["why"], "ACTION_CHOIR_BUY_SEAT")
	a2["preview"] = {"next": sv.seats() + 1, "max": int(DB.balance.get_value("survivors.choir_slots_max", 0))}
	out.append(a2)
	var cauldron := sv.next_cauldron_cost()
	var cb := sv.can_buy_cauldron()
	var a3 := _action(&"alembic_buy_cauldron", KIND_SURVIVOR, {}, {"souls": cauldron} if cauldron >= 0 else {},
		bool(cb["ok"]), cb["why"], "ACTION_ALEMBIC_BUY_CAULDRON")
	a3["preview"] = {"next": sv.cauldrons.size() + 1, "max": sv.cauldrons_max()}
	out.append(a3)
	out.append_array(AlembicChambers.actions(sv))  # alembic_collect + alembic_insert (3 komory, 17.12.2026)


func _recruit_preview(cls: StringName) -> Dictionary:
	var free := Run.helpers.free_machines_for(cls)
	var single := bool(DB.balance.get_value("helpers.auto_assign_single", false)) and free.size() == 1
	var def := HelperSystem.def_of(cls)
	return {"auto_machine": free[0] if single else -1,
		"families": def.families.map(func(f: StringName) -> String: return String(f))}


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


## Pola piasku po limicie C3 w preview trophy_burn / trophy_unhang_burn (P-050 A, F9).
func _burn_sand_preview(kind: StringName, unhung: bool) -> Dictionary:
	var pv := TrophySystem.burn_preview(kind, unhung)
	return {"sand_s": pv["sand_s"], "sand_requested_s": pv["sand_requested_s"], "sand_capped": pv["sand_capped"],
		"sand_capped_s": pv["sand_capped_s"], "kill_capped": pv["kill_capped"], "kill_cap_left_s": pv["kill_cap_left_s"]}


## M7: Trofea (trophy_hang / trophy_burn per Trofeum na tacy, trophy_unhang_burn per powieszone, buy_hook),
## Rozaniec (rosary_pick per czlonek Choru × klasa – tylko gdy czeka wybor). Z08 (D220): Tlum/Sito/kucie
## pierscieni – tylko Lada (buy_counter crowd/sieve); buy_crowd/buy_sieve usuniete.
## Bez otwartego ekranu (Hakownia nie pauzuje; boty go nie otwieraja).
func _m7_actions(out: Array[Dictionary]) -> void:
	var tsys := Run.trophies
	for t in tsys.tray:
		var tj := tsys.trophy_json(t)
		var ch := tsys.can_hang(t)
		var a := _action(&"trophy_hang", KIND_TROPHY, {"trophy": t.id}, {}, bool(ch["ok"]), ch["why"],
			"ACTION_TROPHY_HANG")
		a["preview"] = {"trophy": tj, "bonus_pct": tsys.effects.stat(&"hook_bonus_each"),
			"hooks_bonus_after": tsys.hooks_bonus() + tsys.effects.stat(&"hook_bonus_each")}
		out.append(a)
		var b := _action(&"trophy_burn", KIND_TROPHY, {"trophy": t.id}, {}, true, &"", "ACTION_TROPHY_BURN")
		b["preview"] = {"trophy": tj, "effect": TrophySystem.burn_effects(t.kind)}
		(b["preview"] as Dictionary).merge(_burn_sand_preview(t.kind, false))
		out.append(b)
	for t2 in tsys.hung:
		var tj2 := tsys.trophy_json(t2)
		var c := _action(&"trophy_unhang_burn", KIND_TROPHY, {"trophy": t2.id}, {}, true, &"",
			"ACTION_TROPHY_UNHANG_BURN")
		c["preview"] = {"trophy": tj2, "effect": TrophySystem.burn_effects(t2.kind, true),
			"hooks_bonus_after": tsys.hooks_bonus() - tsys.effects.stat(&"hook_bonus_each")}
		(c["preview"] as Dictionary).merge(_burn_sand_preview(t2.kind, true))
		out.append(c)
	var hc := tsys.next_hook_cost()
	var ch2 := tsys.can_buy_hook()
	var d := _action(&"buy_hook", KIND_TROPHY, {}, {"blood": hc} if hc >= 0 else {}, bool(ch2["ok"]), ch2["why"],
		"ACTION_BUY_HOOK")
	d["preview"] = {"next": tsys.hooks() + 1, "max": tsys.hooks_max()}
	out.append(d)
	if tsys.rosary_pending > 0:
		for m in tsys.rosary_members():
			var ms := m as SurvivorSystem.SurvivorInst
			for cls in HelperSystem.CLASSES:
				var cr := tsys.can_rosary_pick(cls)
				var r := _action(&"rosary_pick", KIND_TROPHY, {"member": ms.id, "class": String(cls)}, {},
					bool(cr["ok"]), cr["why"], "ACTION_ROSARY_PICK")
				r["preview"] = _recruit_preview(cls)
				(r["preview"] as Dictionary)["survivor"] = ms.to_json()
				out.append(r)


## M8: Koperty w zakladce (buy_envelope per Koperta sklepu; darmowa z Talii – params free: true, cost {} = FREE –
## D89, D111), Drobny Druk (sign/refuse bez otwierania stolu – boty), Reka (play_card per karta, open/close_hand).
func _m8_actions(out: Array[Dictionary]) -> void:
	var env := Run.envelopes
	for e in EnvelopeSystem.shop_defs():
		# Darmowa (Talia) przed platna: _find_listed dopasowuje params {envelope, free: true} do niej, a {envelope}
		# (bez free) – do platnej.
		if Run.free_envelopes > 0 and EnvelopeSystem.free_choices().has(String(e.id)):
			var cf := env.can_buy(e.id, true)
			var af := _action(&"buy_envelope", KIND_ENVELOPE, {"envelope": String(e.id), "free": true}, {},
				bool(cf["ok"]), cf["why"], "ACTION_BUY_ENVELOPE")
			af["preview"] = {"free": Run.free_envelopes, "name_key": e.name_key, "mode": String(e.pick),
				"cards": e.card_count, "bought": int(env.bought.get(e.id, 0))}
			out.append(af)
		var cb := env.can_buy(e.id)
		var a := _action(&"buy_envelope", KIND_ENVELOPE, {"envelope": String(e.id)}, env.price(e.id), bool(cb["ok"]),
			cb["why"], "ACTION_BUY_ENVELOPE")
		a["preview"] = {"bought": int(env.bought.get(e.id, 0)), "name_key": e.name_key, "mode": String(e.pick),
			"cards": e.card_count, "free": Run.free_envelopes if EnvelopeSystem.free_choices().has(String(e.id)) else 0}
		out.append(a)
	var fp := env.fine_print_active()
	var why_fp: StringName = &"" if fp else WHY_NO_OFFER
	var sa := _action(&"sign_fine_print", KIND_ENVELOPE, {}, {}, fp, why_fp, "ACTION_SIGN_FINE_PRINT")
	if fp:
		sa["preview"] = {"seals": int(env.fp_offer["seals"]), "left_s": env.fp_left_s()}
	out.append(sa)
	out.append(_action(&"refuse_fine_print", KIND_ENVELOPE, {}, {}, fp, why_fp, "ACTION_REFUSE_FINE_PRINT"))
	var hs := Run.hand
	for i in hs.cards.size():
		var cp := hs.can_play(i)
		var ap := _action(&"play_card", KIND_HAND, {"index": i}, {}, bool(cp["ok"]), cp["why"], "ACTION_PLAY_CARD")
		var d := EnvelopeSystem.card_def(hs.cards[i]["card"])
		ap["preview"] = d.to_json() if d != null else {}
		out.append(ap)
	out.append(_action(&"open_hand", KIND_UI, {}, {}, not hs.window_open, WHY_HAND_OPEN if hs.window_open else &"",
		"ACTION_OPEN_HAND"))
	out.append(_action(&"close_hand", KIND_UI, {}, {}, hs.window_open, &"" if hs.window_open else WHY_HAND_CLOSED,
		"ACTION_CLOSE_HAND"))


## M8: stol Koperty – tear_envelope (stan closed, v3), reveal_card per zakryta karta, reveal_all, pick_card
## (Popielata), reroll_envelope (perk), take_envelope, discard_for_hand per karta rzedu (pelna Reka), sign/refuse.
func _session_actions(out: Array[Dictionary]) -> void:
	var env := Run.envelopes
	var st: StringName = env.session.get("state", &"")
	var n: int = (env.session.get("cards", []) as Array).size()
	if st == EnvelopeSystem.ST_SIGN:
		out.append(_action(&"sign_fine_print", KIND_ENVELOPE, {}, {}, true, &"", "ACTION_SIGN_FINE_PRINT"))
		out.append(_action(&"refuse_fine_print", KIND_ENVELOPE, {}, {}, true, &"", "ACTION_REFUSE_FINE_PRINT"))
		return
	if st == EnvelopeSystem.ST_CLOSED:
		# v3: Koperta zamknieta na stole – tylko CLICK TO TEAR IT OPEN (reroll/TAKE dopiero po rozerwaniu).
		out.append(_action(&"tear_envelope", KIND_ENVELOPE, {}, {}, true, &"", "ACTION_TEAR_ENVELOPE"))
		return
	if st == EnvelopeSystem.ST_HAND_FULL:
		for i in env.discard_options():
			out.append(_action(&"discard_for_hand", KIND_ENVELOPE, {"index": i}, {}, true, &"", "ACTION_DISCARD_FOR_HAND"))
		return
	var any_hidden := false
	for i in n:
		var ok := env.can_reveal(i)
		any_hidden = any_hidden or ok
		if ok:
			out.append(_action(&"reveal_card", KIND_ENVELOPE, {"index": i}, {}, true, &"", "ACTION_REVEAL_CARD"))
	out.append(_action(&"reveal_all", KIND_ENVELOPE, {}, {}, any_hidden, &"" if any_hidden else WHY_NOT_READY,
		"ACTION_REVEAL_ALL"))
	if st == EnvelopeSystem.ST_PICK:
		for i2 in n:
			out.append(_action(&"pick_card", KIND_ENVELOPE, {"index": i2}, {}, true, &"", "ACTION_PICK_CARD"))
	var cr := env.can_reroll()
	var ar := _action(&"reroll_envelope", KIND_ENVELOPE, {}, {}, bool(cr["ok"]), cr["why"], "ACTION_REROLL_ENVELOPE")
	ar["preview"] = {"left": maxi(0, int(Run.effects.stat(&"envelope_reroll_uses")) - env.reroll_used)}
	out.append(ar)
	var ready := env.can_take()
	out.append(_action(&"take_envelope", KIND_ENVELOPE, {}, {}, ready, &"" if ready else WHY_NOT_READY,
		"ACTION_TAKE_ENVELOPE"))


## M6, miedzy zyciami: One Stays – wybor klasy pomocnika na nastepne zycie (opcje z podsumowania).
func _carry_actions(out: Array[Dictionary]) -> void:
	var opts: Variant = last_summary.get("carry_options", [])
	if not opts is Array:
		return
	for c: Variant in opts:
		var chosen := String(Meta.carried_helper) == str(c)
		out.append(_action(&"carry_helper", KIND_META, {"class": str(c)}, {}, not chosen,
			WHY_CHOSEN if chosen else &"", "ACTION_CARRY_HELPER"))


## Po wyborze/odmowie oferty: zamyka ekran oferty, gdy jest na wierzchu.
func _close_offer_screen() -> void:
	if Run.screen() == SCREEN_OFFER:
		Run.screens.pop_back()
		EventBus.emit(&"screen_closed", {"id": String(SCREEN_OFFER)})


## Otwiera ekran zycia (stos Run.screens) bez pauzy (D237) -> screen_opened {id, machine} + extra.
func _open_screen(id: StringName, focus: String, extra: Dictionary = {}) -> Dictionary:
	Run.screens.append(id)
	EventBus.emit(&"screen_opened", {"id": String(id), "machine": focus}.merged(extra))
	return {"screen": String(id)}.merged(extra)


## M9: nakladka Lat – wybor Kajdan (pick_shackle per karta; seal_pick per karta, gdy Pieczec na etapie z 2 Kajdanami),
## Scena (continue_scene), koniec gry (continue_end).
func _overlay_actions(out: Array[Dictionary]) -> void:
	var ys := Run.years_sys
	match ys.overlay():
		YearsSystem.OVERLAY_PICK:
			for c: Variant in ys.offer["cards"]:
				var id := StringName(str(c))
				var d := YearsSystem.shackle(id)
				var cp := ys.can_pick(id)
				var a := _action(&"pick_shackle", KIND_YEARS, {"shackle": String(id)}, {}, bool(cp["ok"]), cp["why"],
					"ACTION_PICK_SHACKLE")
				a["preview"] = d.to_json() if d != null else {}
				out.append(a)
				if bool(ys.offer["seal"]):
					var cs := ys.can_seal_pick(id)
					out.append(_action(&"seal_pick", KIND_YEARS, {"shackle": String(id)}, {}, bool(cs["ok"]), cs["why"],
						"ACTION_SEAL_PICK"))
		YearsSystem.OVERLAY_SCENE:
			var sc := _action(&"continue_scene", KIND_YEARS, {}, {}, true, &"", "ACTION_CONTINUE_SCENE")
			sc["preview"] = {"step": int(ys.scene["step"]), "cut": int(ys.scene["cut"])}
			out.append(sc)
		YearsSystem.OVERLAY_END:
			out.append(_action(&"continue_end", KIND_YEARS, {}, {}, true, &"", "ACTION_CONTINUE_END"))


## M9: przycisk Ostatniej Szansy przy alarmie (use_last_chance = zakup last_chance z Lady – uzbrojenie, Q-166 p. 3):
## why armed (zapas jest), no_alarm, limit, no_currency.
func _m9_actions(out: Array[Dictionary]) -> void:
	var ys := Run.years_sys
	var price := Run.counter.price(&"last_chance")
	var c := Run.counter.can_buy(&"last_chance")
	var why: StringName = c["why"]
	if ys.last_chance_stock > 0:
		why = YearsSystem.WHY_ARMED
	elif why == &"" and not Hourglass.alarm:
		why = WHY_NO_ALARM
	var a := _action(&"use_last_chance", KIND_YEARS, {}, {"years": price} if price >= 0 else {}, why == &"", why,
		"ACTION_USE_LAST_CHANCE")
	a["preview"] = {"armed": ys.last_chance_stock > 0, "used": ys.last_chance_used,
		"limit": Run.counter.limit_of(&"last_chance"), "sand_s": Run.effects.stat(&"last_chance_sand_s")}
	out.append(a)


## M10: drzewko Maszyny – open_upgrade_tree (ekran bez pauzy – D237; close_screen wspolne) i buy_upgrade per
## wezel available (enabled), poor (why need_blood | need_souls | need_sand – D255) albo planned (D269: why planned);
## cost = niezerowe skladniki ceny {blood, souls, sand_s}; zainstalowane i zablokowane nie sa na liscie.
## Zakup nie wymaga otwartego ekranu (boty kupuja bez ekranu – kamien §7 p. 6).
func _upgrade_actions(out: Array[Dictionary]) -> void:
	var open := Run.screen() != &""
	out.append(_action(&"open_upgrade_tree", KIND_SCREEN, {}, {}, not open, WHY_SCREEN_OPEN if open else &"",
		"ACTION_OPEN_UPGRADE_TREE"))
	var up := Run.upgrades
	if up == null:
		return
	for d in UpgradeTreeSystem.all_defs():
		if d.is_hub():
			continue
		var st := up.state(d.id)
		if st == UpgradeTreeSystem.STATE_INSTALLED or st == UpgradeTreeSystem.STATE_LOCKED:
			continue
		var can := up.can_buy(d.id)
		var a := _action(&"buy_upgrade", KIND_UPGRADE, {"node": String(d.id)}, UpgradeTreeSystem.action_cost(d.id),
			bool(can["ok"]), can["why"], "ACTION_BUY_UPGRADE")
		a["preview"] = up.node_json(d)
		out.append(a)


## M11: begin_life – postac z params (inaczej ostatnia grywalna), walidacja odblokowania (allow_locked – sim),
## Meta.last_character (tylko odblokowana), character_selected, start_life. {ok: false, why} = odmowa.
func _begin_life(params: Dictionary) -> Dictionary:
	var who := StringName(str(params["character"])) if params.has("character") \
		else CharacterSystem.default_character()
	var can := CharacterSystem.can_play(who, allow_locked)
	if not bool(can["ok"]):
		return {"ok": false, "why_disabled": String(can["why"])}
	var unlocked := CharacterSystem.is_unlocked(who)
	if unlocked:
		Meta.last_character = who
	EventBus.emit(&"character_selected", {"character": String(who), "source": "begin_life", "locked": not unlocked})
	var opts := {"character": who}
	for key: String in ["seed", "circle"]:
		if params.has(key):
			opts[key] = params[key]
	return start_life(opts)


## M11: BEGIN LIFE – ekran Paktu (Krag V+, >= 2 wyryte, brak wyboru), potem wybor postaci (> 1 odblokowana),
## inaczej od razu zycie ostatnia postacia (params seed/circle przechodza). Ekrany: screen_opened {id}.
func _next_life(params: Dictionary) -> Dictionary:
	var flow := start_flow_json()
	if bool(flow["pact_choice"]):
		return _open_between(SCREEN_PACT_CHOICE, &"pact_choice_first")
	if bool(flow["character_select"]):
		return _open_between(SCREEN_CHARACTER_SELECT, &"FIRST_CHARACTER_SELECT")
	return _begin_life(params)


## Ekran miedzy zyciami (pact_choice / character_select) -> screen_opened; kwestia samouczka raz na gre.
func _open_between(id: StringName, tutorial_flag: StringName) -> Dictionary:
	between_screen = id
	EventBus.emit(&"screen_opened", {"id": String(id), "machine": ""})
	return {"screen": String(id), "tutorial_key": TutorialSystem.trigger_meta(tutorial_flag),
		"selected": String(CharacterSystem.default_character())}


## M11 (D13, D13b): wybor Paktu na cala gre na Kregu – Meta.active_pact (&"" = NO PACT: zadne efekty i ceny),
## Meta.pact_circle, zapis, pact_chosen. Z ekranu Paktu dalej: wybor postaci (> 1 odblokowana) albo bez ekranu.
func _pact_choose(pact: StringName) -> Dictionary:
	var circle := next_circle()
	Meta.active_pact = pact
	Meta.pact_circle = circle
	Save.save_meta()
	EventBus.emit(&"pact_chosen", {
		"pact": String(pact), "circle": circle, "auto": false,
		"carved": ScarTreeSystem.carved_pacts().map(func(x: StringName) -> String: return String(x)),
	})
	var res := {"pact": String(pact), "circle": circle, "screen": ""}
	if between_screen == SCREEN_PACT_CHOICE:
		EventBus.emit(&"screen_closed", {"id": String(SCREEN_PACT_CHOICE)})
		between_screen = SCREEN_LIFE_SUMMARY if not last_summary.is_empty() else &""
		if CharacterSystem.select_needed():
			res.merge(_open_between(SCREEN_CHARACTER_SELECT, &"FIRST_CHARACTER_SELECT"), true)
	return res


## M11: zamyka biezaca plansze odblokowania (screen_closed); nastepna -> screen_opened, inaczej podsumowanie.
func _pop_unlock() -> Dictionary:
	var cur: StringName = pending_unlocks.pop_front()
	EventBus.emit(&"screen_closed", {"id": String(SCREEN_CHARACTER_UNLOCK), "character": String(cur)})
	if not pending_unlocks.is_empty():
		EventBus.emit(&"screen_opened", {"id": String(SCREEN_CHARACTER_UNLOCK), "machine": "",
			"character": String(pending_unlocks[0])})
		return {"screen": String(SCREEN_CHARACTER_UNLOCK), "next": String(pending_unlocks[0])}
	between_screen = SCREEN_LIFE_SUMMARY
	return {"screen": String(SCREEN_LIFE_SUMMARY), "next": ""}


func _place_victim(victim_id: int, machine_id: int) -> Dictionary:
	return Run.machines.place_from_ring(Run.machines.get_inst(machine_id), victim_id, MachineSystem.PLACED_BY_PLAYER)


## M9: biezaca nakladka Lat (shackles / demon_scene / game_end / "") – UI i boty.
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


func overlay() -> StringName:
	return Run.years_sys.overlay() if Run.is_alive and Run.years_sys != null else &""


## Stan dla botow i UI: {state, screen, overlay, run, meta, summary, scar_tree, actions} (API.md §4).
func snapshot() -> Dictionary:
	return {
		"state": String(state), "screen": String(between_screen), "run": Run.snapshot(), "meta": Meta.to_dict(),
		"overlay": String(overlay()),
		"summary": last_summary.duplicate(true), "scar_tree": ScarTreeSystem.to_json(Run.circle),
		"circle_rules": _circle_rules_json(),
		"characters": CharacterSystem.to_json(), "start_flow": start_flow_json(),
		"menu": menu_json(),
		"tutorial": tutorial_active(),
		"actions": _actions_json(),
	}


## Q-176: zasady wszystkich Kregow dla ekranow miedzy zyciami (NEW CIRCLE UNLOCKED, wybor Kregu):
## [{circle, rule_key, rule_args (DB.circle_rule_args)}], kolejno 1..circle_count.
func _circle_rules_json() -> Array:
	var out: Array = []
	for n in range(1, DB.circle_count() + 1):
		out.append({"circle": n, "rule_key": str(DB.circle(n).get("rule_key", "")), "rule_args": DB.circle_rule_args(n)})
	return out


func _settle() -> Dictionary:
	var seconds := Run.seconds()
	var summary := {
		"life": Run.life_index,
		"seed": Run.run_seed,
		"character": String(Run.character),
		"circle": Run.circle,
		"ticks": Run.tick_count,
		"seconds": seconds,
		"reason": String(Run.end_reason),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
		"scars_gained": 0,
		"kills": Run.kills,
		"spared": Run.spared,
		"blood_total": Run.blood_total_earned,
		"souls_total": Run.souls_total_earned,
		"machines_built": Run.machines.built_count if Run.machines != null else 0,
		"streak_max": Run.streak.max_reached if Run.streak != null else 0,
		"survivors": Run.survivors.survivors_total if Run.survivors != null else 0,
		"trophies": Run.trophies_pending,
		"scales": String(Run.profile.scales_state()) if Run.profile != null else "even",
		"perks": Meta.perks_owned.map(func(p: StringName) -> String: return String(p)),
	}
	_settle_m4(summary)
	if Run.schematics != null:
		Run.schematics.settle(summary)
	if Run.survivors != null:
		Run.survivors.settle(summary)
	if Run.helpers != null:
		Run.helpers.settle(summary)
	_settle_m7(summary)
	if Run.envelopes != null:
		Run.envelopes.settle(summary)
	if Run.hand != null:
		Run.hand.settle(summary)
	if Run.upgrades != null:
		Run.upgrades.settle(summary)
	if Run.tribute != null:
		Run.tribute.settle(summary)
	# M3: Blizny, liczniki, premie, Meta (scars, lives_played, totals, best_life_s, machines_known) – LifeSystem.
	if Run.life != null:
		summary = Run.life.settle(summary)
	else:
		Meta.lives_played += 1
	# M11: cele postaci i odblokowania – wylacznie tutaj (H3: na life_settled); plansze przed podsumowaniem.
	pending_unlocks = CharacterSystem.settle(summary)
	Save.save_meta()
	last_summary = summary
	between_screen = SCREEN_CHARACTER_UNLOCK if not pending_unlocks.is_empty() else SCREEN_LIFE_SUMMARY
	EventBus.emit(&"life_settled", summary.duplicate(true))
	EventBus.flush()
	return summary


## M7: pola podsumowania (Trofea, Haki, Lata, Zsyp, rzadcy, Naznaczeni) – API.md §4.5.
func _settle_m7(summary: Dictionary) -> void:
	if Run.trophies != null:
		Run.trophies.settle(summary)
	if Run.years_sys != null:
		Run.years_sys.settle(summary)
	if Run.chute != null:
		summary["crowd_level"] = Run.chute.crowd_level
		summary["sieve_level"] = Run.chute.sieve_level
	if Run.victims != null:
		summary["victims_rolled"] = Run.victims.rolled_total
		summary["rare_victims"] = Run.victims.rare_total.duplicate()
		summary["marked_total"] = Run.victims.marked_total
	summary.merge({"trough": Run.trough.summary()} if Run.trough != null and TroughSystem.enabled() else {})  # P-100 A


## M4: pola podsumowania dla Analityka (Lada, Zaplecze, krysztaly) – API.md §4.5.
func _settle_m4(summary: Dictionary) -> void:
	if Run.counter != null:
		summary["counter_spent"] = Run.counter.spent.duplicate()
		var uses := {}
		for k: Variant in Run.counter.uses:
			uses[String(k)] = int(Run.counter.uses[k])
		summary["counter_uses"] = uses
		summary["ransom_level"] = Run.counter.ransom_level
		summary["sand_bought_s"] = DB.balance.ticks_to_s(Run.counter.sand_bought_ticks)
	if Run.backroom != null:
		summary["keys_used"] = Run.backroom.keys_used.duplicate()
		summary["keys_left"] = Run.keys
		summary["sacrificed"] = Run.backroom.sacrificed.map(func(x: Dictionary) -> String: return str(x["part"]))
		summary["sacrifice_sand_s"] = Run.backroom.sacrifice_sand_s()
		summary["head_given"] = Run.backroom.head_given
		summary["head_only"] = Run.backroom.head_only
		var built_at: float = -1.0
		if Run.backroom.opened_at.has(&"scrapyard"):
			built_at = DB.balance.ticks_to_s(int(Run.backroom.opened_at[&"scrapyard"]))
		summary["scrapyard_built_at_s"] = built_at
		summary["rooms_open"] = Run.backroom.rooms.keys().filter(func(r: StringName) -> bool:
			return Run.backroom.is_open(r) and (DB.room(r) as RoomDef).kind != BackroomSystem.KIND_START).map(
				func(r: StringName) -> String: return String(r))
	var unused := 0
	for c: Variant in Run.crystals:
		unused += int(Run.crystals[c])
	for c2: Variant in Run.crystals_machines_only:
		unused += int(Run.crystals_machines_only[c2])
	summary["crystals_unused"] = unused
	var inserted := {}
	if Run.machines != null:
		for m in Run.machines.instances:
			if m.crystal != &"":
				inserted[String(m.crystal)] = int(inserted.get(String(m.crystal), 0)) + 1
	summary["crystals_inserted"] = inserted


func _action(id: StringName, kind: StringName, params: Dictionary, cost: Dictionary, enabled: bool,
		why_disabled: StringName, label_key: String) -> Dictionary:
	return {"id": id, "kind": kind, "params": params, "cost": cost, "enabled": enabled, "why_disabled": why_disabled,
		"label_key": label_key}


## Pierwsza akcja z listy o tym id, ktorej params sa podzbiorem podanych; D256: najpierw dokladne dopasowanie
## kluczy (pay_tribute {currency} vs {currency, overpay: true}).
func _find_listed(id: StringName, params: Dictionary) -> Dictionary:
	var first := {}
	for a in available_actions():
		if a["id"] != id:
			continue
		var listed_params: Dictionary = a["params"]
		# M11: begin_life {} (ostatnia postac) nie przyjmuje jawnej postaci – ta idzie tylko do wpisu tej postaci.
		if id == &"begin_life" and params.has("character") and not listed_params.has("character"):
			continue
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
