# Globalne zdarzenia gry + dziennik JSONL (wymaganie symulacji 6).
# Kazde zdarzenie: EventBus.emit(&"nazwa", {payload}) -> sygnal `nazwa(payload: Dictionary)` + linia w dzienniku.
# Lista zdarzen i payloadow: docs/mechaniki/API.md §Zdarzenia (nowe zdarzenie = sygnal tutaj + wiersz w API.md).
# Linia dziennika: {"t": tick, "sand": sand_ticks, "life": n, "seed": s, "e": nazwa, "p": payload}.
extends Node

# Wszystkie sygnaly maja jeden argument: payload (Dictionary, tylko typy JSON).
@warning_ignore("unused_signal")
signal life_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal life_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal life_settled(payload: Dictionary)
@warning_ignore("unused_signal")
signal tick_1s(payload: Dictionary)
@warning_ignore("unused_signal")
signal settings_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal action(payload: Dictionary)
# M1 – Klepsydra, efekty, samouczek, demon (API.md §3)
@warning_ignore("unused_signal")
signal sand_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_rate_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_added(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_removed(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_out(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_stopped(payload: Dictionary)
@warning_ignore("unused_signal")
signal sand_resumed(payload: Dictionary)
@warning_ignore("unused_signal")
signal pause_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal alarm_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal alarm_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal kill_bonus_capped(payload: Dictionary)
@warning_ignore("unused_signal")
signal effect_added(payload: Dictionary)
@warning_ignore("unused_signal")
signal effect_removed(payload: Dictionary)
@warning_ignore("unused_signal")
signal tutorial_shown(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_speech(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_speech_ended(payload: Dictionary)

# M2 – Posadzka, Maszyny, Zsyp, lup, Passa, Waga, ekrany decyzji (API.md §3)
@warning_ignore("unused_signal")
signal machine_built(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_dismantled(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_state_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_cycle_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_cycle_finished(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_arrived(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_placed(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_died(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_spared(payload: Dictionary)
@warning_ignore("unused_signal")
signal victims_revalued(payload: Dictionary)
@warning_ignore("unused_signal")
signal wave_fell(payload: Dictionary)
@warning_ignore("unused_signal")
## D204 (Z07): nadwyzka fali przepadla (brak wolnego pierscienia) – licznik −N nad Zsypem.
signal wave_lost(payload: Dictionary)
@warning_ignore("unused_signal")
signal trial_resolved(payload: Dictionary)
@warning_ignore("unused_signal")
signal trophy_dropped(payload: Dictionary)
@warning_ignore("unused_signal")
signal survivor_appeared(payload: Dictionary)
@warning_ignore("unused_signal")
signal streak_changed(payload: Dictionary)
## P-100 A: Koryto (TroughSystem, trough.enabled – domyslnie wylaczone).
@warning_ignore("unused_signal")
signal trough_filled(payload: Dictionary)
@warning_ignore("unused_signal")
signal trough_drained(payload: Dictionary)
@warning_ignore("unused_signal")
signal trough_offered(payload: Dictionary)
@warning_ignore("unused_signal")
signal trough_picked(payload: Dictionary)
@warning_ignore("unused_signal")
signal trough_deepened(payload: Dictionary)
## Automat 3×3 (ReelSystem.spin, akcja pull_lever; po pobraniu kosztu, przed wyplata): {grid: [9 id], lines: [indeksy
## reels.lines placacych], spin_n, wins: [{line (-1 scatter), sym, cells, res blood|souls|sand|bonus, amount,
## grade 1–3 (poziom okrzyku nad maszyna: reels.symbols[].grade), wild_cells: [pola z wildem w tej wygranej; sym =
## symbol, jako ktory liczy sie linia – ReelWild, reels.wild]}], wild_cells (wszystkie pola wildow w wygranych),
## total: {blood, souls, sand (s)}, tier 0–3,
## cost: {sand (s)}, mode "normal", bonus_triggered (wyzwalacz reels.bonus.triggers: tier >= tier_min albo
## linia sym_line -> tryb bonus), bonus_spins (darmowe spiny bonusu po tym spinie), survivor_pending (Ocaleni
## z automatu czekajacy na wybor po tym spinie – linia res "survivor", amount = liczba), survivor_routed: [miejsce
## choir|alembic|threshold] (Ocaleni skierowani domyslna trasa, gdy zadna z 3 opcji nie byla dostepna), trigger_sym,
## streak, okrzyk: shout_tier 0–4, shout_mult (×N, 0 = brak), shout_mult_src ("streak" seria | "payout" wyplata linii
## >= tier4_payout_x × baza | "seal" linia + pieczecie; "" gdy mult 0), shout_streak; respin: respin, respin_reel,
## full_total, class_power}. Przy bonus_triggered / survivor_pending > 0 pauza logiki (Hourglass.PAUSE_REELS_BONUS /
## PAUSE_REELS_SURVIVOR, pause_changed) jest juz wlozona, gdy przychodzi to zdarzenie.
@warning_ignore("unused_signal")
signal reels_spun(payload: Dictionary)
## Wybor losu Ocalonego z automatu (akcja reels_survivor_pick; ReelSystem.pick_survivor): {target executioner|
## confessor|alembic, ok, survivor (id SurvivorInst), helper (id pomocnika albo -1), cauldron (indeks kotla albo -1),
## pending (pozostali po wyborze)}. pending 0 -> pauza PAUSE_REELS_SURVIVOR juz zdjeta. Przed nim w tym samym
## wywolaniu: survivor_decided {from "reels"} + helper_added / helper_recruited {source "reels", free true} albo
## alembic_started.
@warning_ignore("unused_signal")
signal reels_survivor_picked(payload: Dictionary)
## Spin maszyny bonusowej (ReelSystem.spin_bonus, pull_lever w trybie bonus; przed wyplata; 3 bebny):
## {grid: [3 id nagrod, beben 0..2], prizes: [{sym, reel (0..2), cells: [reel], res blood|souls|sand|schematic,
## amount (po mult), mult (1 albo line_mult przy trojce), ids (schematy)}], total: {blood, souls, sand (s),
## schematics: [id]}, triple (3 takie same), jackpot (trojka jackpot_sym), spins_left, spin_n, mode "bonus",
## big (= jackpot, wielki pokaz)}. spins_left 0 -> tryb normal, pauza PAUSE_REELS_BONUS juz zdjeta (UI trzyma
## wlasna PAUSE_REELS_BONUS_ANIM do konca powrotu).
@warning_ignore("unused_signal")
signal reels_bonus_spun(payload: Dictionary)
## Moc klasy na automacie (ReelClassPower; czaszka nad bebnami). Zmiana ladunku (spin, uzycie -> 0):
## {id (postac), charge, max, ready}.
@warning_ignore("unused_signal")
signal reels_class_power_charged(payload: Dictionary)
## Uzycie mocy (akcja reels_class_power): {id, effect free_spin|blood_x2|respin|va_banque|refund, charge_used,
## armed ("" albo uzbrojony efekt), reel (tylko respin)}.
@warning_ignore("unused_signal")
signal reels_class_power_used(payload: Dictionary)
## Rozliczenie efektu mocy: {id, effect, result}. result: free_spin {saved: {sand}}, blood_x2 {mult, extra: {blood}},
## refund {refunded: {sand}} (na nastepnym spinie, po reels_spun i wyplacie); respin {reel, grid, paid, full_total,
## old_total}; va_banque {won, chance, amounts: {blood, souls, sand}} (od razu po used).
@warning_ignore("unused_signal")
signal reels_class_power_resolved(payload: Dictionary)
@warning_ignore("unused_signal")
signal currency_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal scales_changed(payload: Dictionary)
## Ekran zycia otwarty: {id, machine (fokus Maszyny albo "")}; drafting (akcja open_drafting {schematic?}) +
## schematic (id wezla do zaznaczenia na Stole; "" = brak / nieznany).
@warning_ignore("unused_signal")
signal screen_opened(payload: Dictionary)
@warning_ignore("unused_signal")
signal screen_closed(payload: Dictionary)

# M3 – smierc, Blizny, Drzewo Blizn, hooki efektow (API.md §3)
@warning_ignore("unused_signal")
signal perk_carved(payload: Dictionary)
@warning_ignore("unused_signal")
signal tree_reset(payload: Dictionary)
@warning_ignore("unused_signal")
signal scars_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal scar_found(payload: Dictionary)
@warning_ignore("unused_signal")
signal borrowed_minute_used(payload: Dictionary)
@warning_ignore("unused_signal")
signal effect_triggered(payload: Dictionary)

# M4 – krysztaly, Lada Demona, Zaplecze, Kaplica, zetony efektow (API.md §3)
@warning_ignore("unused_signal")
signal crystal_gained(payload: Dictionary)
@warning_ignore("unused_signal")
signal crystal_inserted(payload: Dictionary)
@warning_ignore("unused_signal")
signal crystal_destroyed(payload: Dictionary)
@warning_ignore("unused_signal")
signal counter_bought(payload: Dictionary)
@warning_ignore("unused_signal")
signal counter_restocked(payload: Dictionary)
@warning_ignore("unused_signal")
signal boost_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal boost_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal room_built(payload: Dictionary)
@warning_ignore("unused_signal")
signal room_opened(payload: Dictionary)
@warning_ignore("unused_signal")
signal room_produced(payload: Dictionary)
@warning_ignore("unused_signal")
signal key_gained(payload: Dictionary)
@warning_ignore("unused_signal")
signal key_used(payload: Dictionary)
@warning_ignore("unused_signal")
signal body_part_sacrificed(payload: Dictionary)
## D249: oddane wszystkie czesci poza Glowa (Rzeznia) – znacznik easter egga (Meta.totals.head_only).
@warning_ignore("unused_signal")
signal head_only_reached(payload: Dictionary)

# M5 – Stol kreslarski, oferta schematu, reguly szczegolne Maszyn (API.md §3)
@warning_ignore("unused_signal")
signal schematic_bought(payload: Dictionary)
@warning_ignore("unused_signal")
signal schematic_goal_met(payload: Dictionary)
@warning_ignore("unused_signal")
signal schematic_offer_shown(payload: Dictionary)
@warning_ignore("unused_signal")
signal schematic_offer_picked(payload: Dictionary)
@warning_ignore("unused_signal")
signal schematic_offer_declined(payload: Dictionary)
@warning_ignore("unused_signal")
signal schematic_offer_expired(payload: Dictionary)
@warning_ignore("unused_signal")
signal schematic_offer_skipped(payload: Dictionary)
## Schematy oznaczone jako obejrzane (akcja schematics_mark_seen): {ids: [oznaczone], new_count (zostalo nowych)}.
@warning_ignore("unused_signal")
signal schematics_seen(payload: Dictionary)
@warning_ignore("unused_signal")
signal crystal_spent(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_backfired(payload: Dictionary)
@warning_ignore("unused_signal")
signal perk_option_chosen(payload: Dictionary)

# M6 – Ocaleni, Chor, Alembik, pomocnicy (API.md §3)
@warning_ignore("unused_signal")
signal survivor_decided(payload: Dictionary)
@warning_ignore("unused_signal")
signal survivor_auto_routed(payload: Dictionary)
@warning_ignore("unused_signal")
signal survivor_to_threshold(payload: Dictionary)
@warning_ignore("unused_signal")
signal choir_joined(payload: Dictionary)
@warning_ignore("unused_signal")
signal choir_left(payload: Dictionary)
@warning_ignore("unused_signal")
signal choir_income(payload: Dictionary)
@warning_ignore("unused_signal")
signal choir_seat_bought(payload: Dictionary)
@warning_ignore("unused_signal")
signal alembic_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal alembic_ready(payload: Dictionary)
@warning_ignore("unused_signal")
signal alembic_collected(payload: Dictionary)
@warning_ignore("unused_signal")
signal cauldron_bought(payload: Dictionary)
## Alembik – 3 komory (17.12.2026, AlembicChambers): kazde wlozenie Ocalonego do komory (alembic_insert,
## survivor_alembic, trasa domyslna, automat) {chamber, kind "survivor", id (SurvivorInst), table (common|innocent|
## special), time_s, from card|threshold|reels, weight, rare_kind}. Obok – jak dotad – alembic_started.
@warning_ignore("unused_signal")
signal alembic_inserted(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_added(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_recruited(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_hired(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_assigned(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_unassigned(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_state_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_fetching(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_fetch_failed(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_upkeep(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_dismissed(payload: Dictionary)
@warning_ignore("unused_signal")
signal helper_carried(payload: Dictionary)

# M7 – Trofea, Haki, Piec, rzadcy, Naznaczeni, Lata (licznik), Tlum i Sito (API.md §3)
@warning_ignore("unused_signal")
signal trophy_added(payload: Dictionary)
@warning_ignore("unused_signal")
signal trophy_auto_burnt(payload: Dictionary)
@warning_ignore("unused_signal")
signal trophy_hung(payload: Dictionary)
@warning_ignore("unused_signal")
signal trophy_burnt(payload: Dictionary)
@warning_ignore("unused_signal")
signal hook_bought(payload: Dictionary)
@warning_ignore("unused_signal")
signal trophy_special_unseen(payload: Dictionary)
@warning_ignore("unused_signal")
signal rosary_offered(payload: Dictionary)
@warning_ignore("unused_signal")
signal rosary_used(payload: Dictionary)
@warning_ignore("unused_signal")
signal years_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal years_stream_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal years_stream_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal chute_upgraded(payload: Dictionary)
## Z24 (D225): Danina demona – zapowiedz, zadanie, zaplata, brak zaplaty.
@warning_ignore("unused_signal")
signal tribute_announced(payload: Dictionary)
@warning_ignore("unused_signal")
signal tribute_demanded(payload: Dictionary)
@warning_ignore("unused_signal")
signal tribute_paid(payload: Dictionary)
@warning_ignore("unused_signal")
signal tribute_missed(payload: Dictionary)
## D256: dlug na kolejne Daniny (Godzina na Kredyt, Dluga Noc) – {source, count, mult, debt, debt_left}.
@warning_ignore("unused_signal")
signal tribute_debt_added(payload: Dictionary)
## Z08 (D207): nowy pierscien wykuty w Ladzie (Tlum) – efekt wbicia w sciane z iskrami (Grafik/Animator).
@warning_ignore("unused_signal")
signal ring_forged(payload: Dictionary)
@warning_ignore("unused_signal")
signal marked_resolved(payload: Dictionary)

# M8 – Koperty, Karty Losu, Reka, Drobny Druk, demon (API.md §3)
@warning_ignore("unused_signal")
signal envelope_bought(payload: Dictionary)
@warning_ignore("unused_signal")
signal envelope_torn(payload: Dictionary)
@warning_ignore("unused_signal")
signal envelope_placed(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_revealed(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_picked(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_burned(payload: Dictionary)
@warning_ignore("unused_signal")
signal envelope_rerolled(payload: Dictionary)
@warning_ignore("unused_signal")
signal envelope_taken(payload: Dictionary)
@warning_ignore("unused_signal")
signal envelope_closed(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_applied(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_fallback(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_shielded(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_to_hand(payload: Dictionary)
@warning_ignore("unused_signal")
signal hand_full(payload: Dictionary)
@warning_ignore("unused_signal")
signal card_played(payload: Dictionary)
@warning_ignore("unused_signal")
signal fine_print_offered(payload: Dictionary)
@warning_ignore("unused_signal")
signal fine_print_signed(payload: Dictionary)
@warning_ignore("unused_signal")
signal fine_print_refused(payload: Dictionary)
@warning_ignore("unused_signal")
signal fine_print_expired(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_offer_shown(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_offer_expired(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_comment(payload: Dictionary)
@warning_ignore("unused_signal")
signal charge_used(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_stalled(payload: Dictionary)
@warning_ignore("unused_signal")
signal machine_doomed(payload: Dictionary)
@warning_ignore("unused_signal")
signal victim_summoned(payload: Dictionary)
@warning_ignore("unused_signal")
signal rings_shuffled(payload: Dictionary)

# M9 – Lata, Niepokoj, Kajdany, Scena Demona, koniec gry, Ostatnia Szansa (API.md §3)
@warning_ignore("unused_signal")
signal years_spent(payload: Dictionary)
@warning_ignore("unused_signal")
signal unrest_stage(payload: Dictionary)
@warning_ignore("unused_signal")
signal shackle_offer(payload: Dictionary)
@warning_ignore("unused_signal")
signal shackle_picked(payload: Dictionary)
@warning_ignore("unused_signal")
signal shackle_skipped(payload: Dictionary)
@warning_ignore("unused_signal")
signal stage_sealed(payload: Dictionary)
@warning_ignore("unused_signal")
signal seal_armed(payload: Dictionary)
@warning_ignore("unused_signal")
signal shackle_broken(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_scene_started(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_scene_step(payload: Dictionary)
@warning_ignore("unused_signal")
signal demon_scene_ended(payload: Dictionary)
@warning_ignore("unused_signal")
signal game_won(payload: Dictionary)
@warning_ignore("unused_signal")
signal bloody_hour(payload: Dictionary)
@warning_ignore("unused_signal")
signal last_chance_armed(payload: Dictionary)
@warning_ignore("unused_signal")
signal last_chance_used(payload: Dictionary)
@warning_ignore("unused_signal")
signal schematic_offer_rerolled(payload: Dictionary)
@warning_ignore("unused_signal")
signal circle_changed(payload: Dictionary)
# M10 – drzewko Maszyny (API.md §3.y)
@warning_ignore("unused_signal")
signal upgrade_installed(payload: Dictionary)
@warning_ignore("unused_signal")
signal upgrade_tree_reset(payload: Dictionary)
@warning_ignore("unused_signal")
signal cycle_doubled(payload: Dictionary)
## Feedback 14.11.2026: +1 miejsce posadzki z Lady {slots_total, source, bought, max, life_time_s}.
@warning_ignore("unused_signal")
signal floor_slot_added(payload: Dictionary)
## Feedback 14.11.2026: HARTOWANIE Maszyny {machine, def, family, level, speed, source}.
@warning_ignore("unused_signal")
signal machine_tempered(payload: Dictionary)
## Feedback 14.11.2026 (Z9): Dusze za smierc w Probie {machine, def, victim, souls, pct, value_souls}.
@warning_ignore("unused_signal")
signal trial_death_souls(payload: Dictionary)
@warning_ignore("unused_signal")
signal rings_changed(payload: Dictionary)

# M11 – postacie, wybor Paktu (API.md §3.z)
@warning_ignore("unused_signal")
signal character_unlocked(payload: Dictionary)
@warning_ignore("unused_signal")
signal character_selected(payload: Dictionary)
@warning_ignore("unused_signal")
signal pact_chosen(payload: Dictionary)

# M12 – samouczek, menu, zapis zycia w toku (API.md §3.m12)
@warning_ignore("unused_signal")
signal tutorial_hint(payload: Dictionary)
@warning_ignore("unused_signal")
signal tutorial_queued(payload: Dictionary)
@warning_ignore("unused_signal")
signal tutorial_dropped(payload: Dictionary)
@warning_ignore("unused_signal")
signal tutorial_reset(payload: Dictionary)
# D250 – okno samouczka (API.md §3.m12): krok okna i zamkniecie.
@warning_ignore("unused_signal")
signal tutorial_step(payload: Dictionary)
@warning_ignore("unused_signal")
signal tutorial_closed(payload: Dictionary)
@warning_ignore("unused_signal")
signal screen_changed(payload: Dictionary)
@warning_ignore("unused_signal")
signal menu_opened(payload: Dictionary)
@warning_ignore("unused_signal")
signal menu_closed(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_saved(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_loaded(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_cleared(payload: Dictionary)
@warning_ignore("unused_signal")
signal run_suspended(payload: Dictionary)
@warning_ignore("unused_signal")
signal circle_selected(payload: Dictionary)
@warning_ignore("unused_signal")
signal quit_requested(payload: Dictionary)

## Linie trzymane w pamieci przed zapisem na dysk (stala techniczna).
const BUFFER_LINES := 256

## true = Run emituje tick_1s (tylko z wlaczonym dziennikiem i --verbose).
var verbose: bool = false
## Licznik wszystkich emit() (tylko odczyt): klucz pamieci podrecznej odczytow bota (BotBase.cache_reads) –
## kazda decyzja i kazdy skutek emituje zdarzenie, wiec zmiana licznika = mozliwa zmiana stanu.
var emitted: int = 0

var _log_file: FileAccess = null
var _log_path: String = ""
var _buffer: PackedStringArray = PackedStringArray()
var _warned_unknown: Dictionary = {}
## M12: > 0 = emit() nic nie robi (odtwarzanie zapisu zycia – Save/GameAPI.resume_from_save; stan sie nie zmienia).
var _muted: int = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		disable_log()


## Emituje sygnal o nazwie `name` (brak sygnalu = jedno ostrzezenie, bez crasha) i dopisuje linie do dziennika.
func emit(name: StringName, payload: Dictionary = {}) -> void:
	if _muted > 0:
		return
	emitted += 1
	if has_signal(name):
		emit_signal(name, payload)
	elif not _warned_unknown.has(name):
		_warned_unknown[name] = true
		push_warning("EventBus: zdarzenie '%s' bez sygnalu – dopisz do event_bus.gd i API.md" % name)
	if _log_file != null:
		_log(name, payload)


## M12: wycisza emit() na czas odtwarzania stanu (licznik – pary mute/unmute).
func mute() -> void:
	_muted += 1


func unmute() -> void:
	_muted = maxi(0, _muted - 1)


func is_muted() -> bool:
	return _muted > 0


func is_logging() -> bool:
	return _log_file != null


func log_path() -> String:
	return _log_path


## Otwiera dziennik JSONL (nadpisuje plik). Sciezka absolutna albo user://.
func enable_log(path: String) -> bool:
	disable_log()
	var dir := path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	_log_file = FileAccess.open(path, FileAccess.WRITE)
	if _log_file == null:
		push_error("EventBus: nie moge otworzyc dziennika %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	_log_path = path
	return true


func disable_log() -> void:
	if _log_file == null:
		return
	flush()
	_log_file.close()
	_log_file = null
	_log_path = ""


func flush() -> void:
	if _log_file == null:
		return
	for line in _buffer:
		_log_file.store_line(line)
	_buffer.clear()
	_log_file.flush()


func _log(name: StringName, payload: Dictionary) -> void:
	var entry := {
		"t": Run.tick_count,
		"sand": Run.sand_ticks,
		"life": Run.life_index,
		"seed": Run.run_seed,
		"e": String(name),
		"p": payload,
	}
	_buffer.append(JSON.stringify(entry))
	if _buffer.size() >= BUFFER_LINES:
		flush()
