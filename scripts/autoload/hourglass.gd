# Klepsydra (M1): piasek w tickach, stos pauz, mnozniki tempa, Zatrzymana Klepsydra, +1 s za zabojstwo z limitem,
# alarm z histereza, sand_out przy 0. Bez Timer/delta/Time – tylko Run.tick() i GameAPI (wym. 1, 2).
# Stan piasku zyje w Run.sand_ticks (dziennik JSONL czyta go w kazdej linii); zmiany tylko metodami tego pliku.
# Pauza != zatrzymanie: pauza (push_pause) stoi wszystko; stop_for_ticks stoi tylko piasek
# – Maszyny, fale i efekty na czas plyna. Specyfikacja: docs/mechaniki/01_klepsydra_i_czas.md, API.md.
extends Node

## Powody pauzy (mechaniki/01 §2.2 + debug). Nieznany powod = ostrzezenie, ale pauza dziala.
## D237 (14.11.2026): czas leci zawsze – ekrany decyzji (build, counter)
## nie pauzuja; zostaja nakladka Kajdan, menu, automat, pozyczka i debug.
const PAUSE_REASONS: Array[StringName] = [
	&"shackles", &"menu", &"debug", &"credit", &"reels_survivor_anim", &"floor_sign", &"phase_offer",
	&"phase_reward", &"transition", &"side_deal", &"tutorial", &"boss_card", &"clock_start", &"wave_ready",
	&"phase_choice", &"boss_hold", &"encounter",
]
## Animacje automatu, ktore KOSZTUJA CZAS (decyzja autora 23.12.2026: licznik nie moze zdradzac wyniku, animacje
## nie zatrzymuja piasku). UI moze je dalej zglaszac przez push_pause / pop_pause, ale to tylko znacznik „animacja
## trwa” (anim_running) – bez pauzy i bez pause_changed. Czyta go ControllerVisit (oferta czeka na koniec pokazu).
const FLOWING_ANIMS: Array[StringName] = [&"reels_bonus_anim", &"controller_anim"]
## Petla pietra (PhaseSystem): wybor „zostaje / schodze”. floor_sign = sztandar pietra (scripts/ui/floor_sign.gd).
const PAUSE_PHASE_OFFER: StringName = &"phase_offer"
## Petla pietra: wybor perka po hordzie (PhaseReward).
const PAUSE_PHASE_REWARD: StringName = &"phase_reward"
## Petla pietra: oferta obcej korporacji (SideDealSystem).
const PAUSE_SIDE_DEAL: StringName = &"side_deal"
## Petla pietra: „Co dalej?” – wybor drzwi do nastepnej sali (RoomChoice).
const PAUSE_PHASE_CHOICE: StringName = &"phase_choice"
## Dawny ekran Dzialu umow: logika jej nie wklada. Trzyma ja jeszcze scripts/ui/credit_hour_screen.gd – usunac razem
## z tym ekranem (i z PAUSE_REASONS).
const PAUSE_CREDIT: StringName = &"credit"
## Petla pietra: spotkanie na trasie (EncounterSystem).
const PAUSE_ENCOUNTER: StringName = &"encounter"
## Walka z bossem czeka na decyzje gracza (boss_abilities/_ctx.gd hold): krecenie automatem albo akcja boss_pass.
const PAUSE_BOSS_HOLD: StringName = &"boss_hold"
## Przejscie na nizsze pietro (FloorMoves): zdejmuje ja sama logika po phase.transitions.floor.seconds.
const PAUSE_TRANSITION: StringName = &"transition"
## Karta bossa pietra (BossCard): zdejmuje ja sama logika po phase.boss_card.seconds albo boss_card_done.
const PAUSE_BOSS_CARD: StringName = &"boss_card"
## Start zegara pietra (FloorClock): od wejscia na pietro do konca animacji czasu; tylko z ekranem.
const PAUSE_CLOCK_START: StringName = &"clock_start"
## Przed kazda fala gra czeka na PLAY, a zegar stoi (PlayWait; bez tej pauzy, gdy phase.clock.runs_in_prep). Jedyna
## pauza, w ktorej gracz normalnie dziala (zakupy, budowa, automat) – patrz is_blocked().
const PAUSE_WAVE_READY: StringName = &"wave_ready"
## Samouczek (TutorialSystem): HR tlumaczy krok; wklada i zdejmuje ja tylko logika samouczka.
const PAUSE_TUTORIAL: StringName = &"tutorial"
## DECYZJA: druki losu Ocalonego z automatu sa na ekranie (scripts/ui/j4/reel_survivor_choice.gd). Wklada UI dopiero
## przy otwarciu drukow – po calym pokazie spinu – i zdejmuje po wyborze; nie trafia do zapisu zycia.
const PAUSE_REELS_SURVIVOR_ANIM: StringName = &"reels_survivor_anim"
## Znaczniki z FLOWING_ANIMS (nazwy PAUSE_* zostaja dla UI): maszyna bonusowa (scripts/ui/j4/reel_bonus.gd)
## i wizyta kontrolera (UI: od controller_visit do forms_due).
const PAUSE_REELS_BONUS_ANIM: StringName = &"reels_bonus_anim"
const PAUSE_CONTROLLER_ANIM: StringName = &"controller_anim"
## Zrodla odejmowania, ktore nie zabijaja (E2): piasek nie spada ponizej curse_floor_s.
const SOURCE_CURSE: StringName = &"curse"
## Zrodlo bazowego dodatku za zabojstwo (C3).
const SOURCE_KILL: StringName = &"kill"
const CURSE_SOURCES: Array[StringName] = [SOURCE_CURSE]
## M12 (zapis zycia, SaveCodec): piasek zyje w Run.sand_ticks.
const SAVE_SKIP: Array[StringName] = [&"sand_ticks", &"_anims"]

var _pauses: Dictionary = {}  # StringName -> int (licznik per powod)
var _anims: Dictionary = {}  # StringName -> true (trwajace animacje z FLOWING_ANIMS; piasek leci)
var _rate_mults: Dictionary = {}  # StringName -> float
var _stop_ticks: int = 0
var _acc: float = 0.0
## Zabojstwa z dodatkiem w oknie: [{t: life_time_ticks, s: float}]
var _kill_window: Array[Dictionary] = []
var _flow_ticks: int = 0
var _out_emitted: bool = false
var _last_rate: float = -1.0
var alarm: bool = false

## Piasek w tickach (= Run.sand_ticks).
var sand_ticks: int:
	get:
		return Run.sand_ticks


## Czysci stan (start zycia): pauzy, mnozniki, zatrzymanie, okno zabojstw, alarm. Pauza zdjeta -> pause_changed.
func reset() -> void:
	var was_paused := is_paused()
	_pauses.clear()
	_anims.clear()
	_rate_mults.clear()
	_stop_ticks = 0
	_acc = 0.0
	_kill_window.clear()
	_flow_ticks = 0
	_out_emitted = false
	_last_rate = -1.0
	alarm = false
	Run.sand_ticks = 0
	if was_paused:
		EventBus.emit(&"pause_changed", {"paused": false, "reason": "reset", "reasons": []})


## Ustawia piasek startowy bez zdarzen (GameAPI.start_life ogłasza stan przez announce()).
func start_life(start_ticks: int) -> void:
	Run.sand_ticks = maxi(0, start_ticks)
	_out_emitted = false
	alarm = false


## Ogłasza stan po starcie zycia: sand_changed, sand_rate_changed, ewentualny alarm.
func announce() -> void:
	_emit_sand(&"life_start")
	_check_rate()
	_check_alarm()
	_check_zero()


# --- pauza -------------------------------------------------------------------------------------------------

func push_pause(reason: StringName) -> void:
	if FLOWING_ANIMS.has(reason):
		_anims[reason] = true
		return
	if not PAUSE_REASONS.has(reason):
		push_warning("Hourglass.push_pause: powod '%s' spoza PAUSE_REASONS (mechaniki/01 §2.2)" % reason)
	var was := is_paused()
	_pauses[reason] = int(_pauses.get(reason, 0)) + 1
	if not was:
		_emit_pause(reason)


## Zdejmuje jedno wystapienie `reason`. Brak takiej pauzy = ostrzezenie, bez zmian.
func pop_pause(reason: StringName) -> void:
	if FLOWING_ANIMS.has(reason):
		_anims.erase(reason)
		return
	if not _pauses.has(reason):
		push_warning("Hourglass.pop_pause: brak pauzy '%s' na stosie" % reason)
		return
	_pauses[reason] = int(_pauses[reason]) - 1
	if int(_pauses[reason]) <= 0:
		_pauses.erase(reason)
	if not is_paused():
		_emit_pause(reason)


## Zdejmuje pauzy spoza PAUSE_REASONS bez zdarzen (wczytanie starego zapisu zycia – D237).
func drop_unknown_pauses() -> void:
	for r: Variant in _pauses.keys():
		if not PAUSE_REASONS.has(StringName(str(r))):
			_pauses.erase(r)


func is_paused() -> bool:
	return not _pauses.is_empty()


## Pauza inna niz czekanie na PLAY: menu, decyzja, przejscie, samouczek.
func is_blocked() -> bool:
	return _pauses.size() > int(_pauses.has(PAUSE_WAVE_READY))


func is_paused_by(reason: StringName) -> bool:
	return _pauses.has(reason)


## Czy trwa animacja UI z FLOWING_ANIMS (piasek leci).
func anim_running(reason: StringName) -> bool:
	return _anims.has(reason)


## Powody pauzy w kolejnosci alfabetycznej (determinizm dziennika).
func pause_reasons() -> Array[StringName]:
	var out: Array[StringName] = []
	for r: StringName in _pauses:
		out.append(r)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


# --- tempo ---------------------------------------------------------------------------------------------------

## Tempo w s/s = stat sand_rate_mult × (1 − quiet_sand_pct) × Π mnozniki z push_rate_mult.
## Cichy Piasek (quiet_sand_pct, D8c) ma wlasny limit w rejestrze.
func rate() -> float:
	var r := _stat(&"sand_rate_mult") * (1.0 - _stat(&"quiet_sand_pct"))
	for id: StringName in _rate_mults:
		r *= float(_rate_mults[id])
	return maxf(r, 0.0)


## Mnoznik tempa z id (np. &"curse_haste", 2.0). Ten sam id zastepuje poprzedni.
func push_rate_mult(id: StringName, mult: float) -> void:
	_rate_mults[id] = mult
	_check_rate()


func pop_rate_mult(id: StringName) -> void:
	if _rate_mults.erase(id):
		_check_rate()


# --- Zatrzymana Klepsydra (to NIE pauza) ---------------------------------------------------------------------

## Piasek stoi przez n tickow (sumuje sie). Maszyny/fale/efekty plyna. Licznik stoi w prawdziwej pauzie.
func stop_for_ticks(n: int) -> void:
	if n <= 0:
		return
	var was := _stop_ticks > 0
	_stop_ticks += n
	EventBus.emit(&"sand_stopped", {"ticks": n, "remaining_s": DB.balance.ticks_to_s(_stop_ticks), "fresh": not was})


func stopped_ticks() -> int:
	return _stop_ticks


func is_stopped() -> bool:
	return _stop_ticks > 0


# --- piasek ----------------------------------------------------------------------------------------------------

func sand_s() -> float:
	return DB.balance.ticks_to_s(Run.sand_ticks)


## Jedyne wejscie dolewek czasu. W petli pietra przechodza tylko zrodla z phase.time_sources (PhaseSystem.
## time_allowed). false = nic nie dodano.
func add_sand(ticks: int, source: StringName) -> bool:
	if ticks <= 0 or not Run.is_alive or not PhaseSystem.time_allowed(source):
		return false
	Run.sand_ticks += ticks
	_out_emitted = false
	EventBus.emit(&"sand_added", {
		"ticks": ticks, "amount_s": DB.balance.ticks_to_s(ticks), "source": String(source), "sand_s": sand_s(),
	})
	_emit_sand(source)
	_check_alarm()
	return true


## Ustawia piasek na nowo w trakcie zycia (wejscie na pietro – PhaseSystem) -> sand_changed {reason: source}.
func set_sand(ticks: int, source: StringName) -> void:
	Run.sand_ticks = maxi(0, ticks)
	_out_emitted = false
	_emit_sand(source)
	_check_alarm()
	_check_zero()


## Odejmuje piasek (floor 0). Zrodlo z CURSE_SOURCES nie zbija ponizej curse_floor_s (E2) – a gdy piasku jest juz
## mniej, nic nie zabiera. floor_ticks > 0 = wlasny prog. Zwraca faktycznie zabrane ticki.
func remove_sand(ticks: int, source: StringName, floor_ticks: int = 0) -> int:
	if ticks <= 0 or not Run.is_alive:
		return 0
	var floor_t := floor_ticks
	if CURSE_SOURCES.has(source):
		floor_t = maxi(floor_t, DB.balance.s_to_ticks(_stat(&"curse_floor_s")))
	var old := Run.sand_ticks
	var new_value := maxi(old - ticks, mini(old, floor_t))
	Run.sand_ticks = maxi(0, new_value)
	var taken := old - Run.sand_ticks
	EventBus.emit(&"sand_removed", {
		"ticks": taken, "amount_s": DB.balance.ticks_to_s(taken), "requested_s": DB.balance.ticks_to_s(ticks),
		"source": String(source), "sand_s": sand_s(),
	})
	if taken > 0:
		_emit_sand(source)
	_check_alarm()
	_check_zero()
	return taken


## Piasek „za zabojstwo” z dowolnego zrodla (blood_to_sand_s, perki na zabojstwie – P-026): wspolny limit
## kill_bonus_cap_s_per_min w oknie kroczacym. Dodaje min(amount_s, reszta limitu) ze zrodlem `source`.
## Zwraca dodane sekundy (0 = limit wyczerpany -> kill_bonus_capped {given_s, cap_s, source, requested_s}).
func add_kill_sand(amount_s: float, source: StringName) -> float:
	if amount_s <= 0.0 or not Run.is_alive or not PhaseSystem.time_allowed(source):
		return 0.0
	var now := Run.life_time_ticks
	var window := DB.balance.s_to_ticks(float(DB.balance.get_value("hourglass.kill_bonus_window_s", 0.0)))
	while not _kill_window.is_empty() and now - int(_kill_window[0]["t"]) >= window:
		_kill_window.pop_front()
	var given := kill_bonus_given_s()
	var cap := _stat(&"kill_bonus_cap_s_per_min")
	var allowed := minf(amount_s, cap - given)
	if allowed <= 0.0:
		EventBus.emit(&"kill_bonus_capped", {
			"given_s": given, "cap_s": cap, "source": String(source), "requested_s": amount_s,
		})
		return 0.0
	_kill_window.append({"t": now, "s": allowed, "source": String(source)})
	add_sand(DB.balance.s_to_ticks(allowed), source)
	return allowed


## Suma dodatkow z zabojstw w biezacym oknie (HUD: pasek KILLS / „+0 · CAP”). Bez mutacji: wpisy starsze niz
## okno (kill_bonus_window_s) pomijane, nawet gdy add_kill_sand jeszcze ich nie usunal.
func kill_bonus_given_s() -> float:
	var now := Run.life_time_ticks
	var window := DB.balance.s_to_ticks(float(DB.balance.get_value("hourglass.kill_bonus_window_s", 0.0)))
	var given := 0.0
	for k in _kill_window:
		if now - int(k["t"]) < window:
			given += float(k["s"])
	return given


## Limit C3 (stat kill_bonus_cap_s_per_min) – sekundy na okno.
func kill_cap_s() -> float:
	return _stat(&"kill_bonus_cap_s_per_min")


## Ile zostalo w limicie C3 w biezacym oknie (>= 0).
func kill_cap_left_s() -> float:
	return maxf(0.0, kill_cap_s() - kill_bonus_given_s())


## Podglad add_kill_sand bez skutkow (F9: podglad = wykonanie w tym samym ticku): ile sekund faktycznie wejdzie.
func kill_sand_preview(amount_s: float) -> float:
	if amount_s <= 0.0 or not Run.is_alive or not PhaseSystem.time_allowed(SOURCE_KILL):
		return 0.0
	return minf(amount_s, kill_cap_left_s())


## m:ss, sekundy zaokraglane w gore (0:00 dopiero przy zerze).
func format_mmss(ticks: int) -> String:
	var tps := DB.balance.ticks_per_second()
	@warning_ignore("integer_division")
	var secs: int = (maxi(0, ticks) + tps - 1) / tps
	return format_seconds(secs)


static func format_seconds(secs: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [secs / 60, secs % 60]


# --- tick ------------------------------------------------------------------------------------------------------

## Jeden krok (pierwszy w Run.tick()). Pauza: nic. Zatrzymanie: odlicza, czas zycia plynie, piasek stoi.
func tick() -> void:
	if not Run.is_alive or is_paused():
		return
	Run.life_time_ticks += 1
	if _stop_ticks > 0:
		_stop_ticks -= 1
		if _stop_ticks == 0:
			EventBus.emit(&"sand_resumed", {"sand_s": sand_s()})
		return
	_check_rate()
	_acc += _last_rate
	var whole := floori(_acc)
	_acc -= whole
	Run.sand_ticks = maxi(0, Run.sand_ticks - whole)
	_flow_ticks += 1
	if _flow_ticks % _display_interval() == 0 or Run.sand_ticks == 0:
		_emit_sand(&"flow")
	_check_alarm()
	_check_zero()


func is_out() -> bool:
	return Run.sand_ticks <= 0


func snapshot() -> Dictionary:
	var reasons: Array = []
	for r in pause_reasons():
		reasons.append(String(r))
	return {
		"sand_s": sand_s(),
		"rate": rate(),
		"alarm": alarm,
		"paused": is_paused(),
		"pause_reasons": reasons,
		"stopped_s": DB.balance.ticks_to_s(_stop_ticks),
		"kill_bonus_given_s": kill_bonus_given_s(),
		"kill_cap_s": kill_cap_s(),
		"kill_cap_left_s": kill_cap_left_s(),
	}


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _stat(id: StringName) -> float:
	return Run.effects.stat(id) if Run.effects != null else EffectSystem.base_value(id)


func _display_interval() -> int:
	var hz := float(DB.balance.get_value("hourglass.tick_display_hz", 1.0))
	return maxi(1, DB.balance.s_to_ticks(1.0 / maxf(hz, 0.001)))


func _emit_sand(reason: StringName) -> void:
	EventBus.emit(&"sand_changed", {"sand_s": sand_s(), "sand_ticks": Run.sand_ticks, "reason": String(reason)})


func _emit_pause(reason: StringName) -> void:
	var reasons: Array = []
	for r in pause_reasons():
		reasons.append(String(r))
	EventBus.emit(&"pause_changed", {"paused": is_paused(), "reason": String(reason), "reasons": reasons})


func _check_rate() -> void:
	var r := rate()
	if not is_equal_approx(r, _last_rate):
		_last_rate = r
		EventBus.emit(&"sand_rate_changed", {"rate": r})


## Alarm: wejscie przy sand < prog, wyjscie przy sand > prog + histereza (mechaniki/01 §2.6).
func _check_alarm() -> void:
	var threshold := _stat(&"alarm_threshold_s")
	var s := sand_s()
	if not alarm and s < threshold:
		alarm = true
		EventBus.emit(&"alarm_started", {"sand_s": s, "threshold_s": threshold})
	elif alarm and s > threshold + float(DB.balance.get_value("hourglass.alarm_hysteresis_s", 0.0)):
		alarm = false
		EventBus.emit(&"alarm_ended", {"sand_s": s, "threshold_s": threshold})


func _check_zero() -> void:
	if Run.sand_ticks <= 0 and not _out_emitted and Run.is_alive:
		_out_emitted = true
		EventBus.emit(&"sand_out", {"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
