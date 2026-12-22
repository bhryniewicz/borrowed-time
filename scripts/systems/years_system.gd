# Lata, Niepokoj Demona, Kajdany, Scena Demona i koniec gry (M9 – pelny; M7: licznik i strumienie Naznaczonych).
# Run.years (biezace) i Run.years_peak (najwyzsze w zyciu – progi i Scena liczone od peak; wydatki, karty −3,
# Zlodziej Lat i Scena obnizaja tylko years). Krag: DB.circle(Run.circle) – threshold, stage_pcts, stage_counts,
# scene_pct, shackle_choices, final_shackles, years_price_mult.
# Kolejnosc ticku: Hourglass -> effects -> years -> chute… YearsSystem tickuje TAKZE w pauzie (runs_in_pause), ale
# czas/strumienie/Krwawa Godzina tylko poza pauza; w pauzie otwiera tylko zaleglych nakladek (_maybe_open).
#  1. Lata z czasu (L2, D54): acc += years.time_rates(life_s) / 60 × TICK × stat years_time_mult, gdy
#     Hourglass.years_flowing() (nie pauza, nie Zatrzymana Klepsydra); acc >= 1 -> add_years(1, time).
#  2. Strumienie (M7: Naznaczony ocalony) – co every czasu zycia.
#  3. Krwawa Godzina (Z7): Passa na max nieprzerwanie blood_hour_hold_s -> +blood_hour_years, cooldown.
#  4. Kazda zmiana lat -> _check(): progi Niepokoju (raz na zycie, trwale, od peak; Pieczec), Scena (peak >= Prog,
#     pierwszy raz), wygrana (po Scenie years >= Prog).
#  5. Nakladki (pauza decyzyjna; GameAPI.available_actions = tylko ich akcje): shackle_pick (oferta 1 z 3, pauza
#     shackles), demon_scene (3 kroki continue_scene, pauza demon_scene), game_end (continue_end, pauza game_end).
#     Nie otwieraja sie w trakcie stolu Koperty (EnvelopeSystem.busy) – czekaja na jego koniec (mechaniki/11 §3).
# Ostatnia Szansa (Q-166 p. 3): zakup = uzbrojenie (last_chance_stock), dziala w LifeSystem.before_death.
# 21.12.2026 (decyzja autora): Lata WYLACZONE – years.enabled false w balance.json (enabled()): nic ich nie dodaje,
# nie odejmuje ani nie wyplaca, Scena, Ostatnie Kajdany i wygrana Progiem nie zachodza. Kajdany (etapy Niepokoju) ida
# wtedy od numeru fali: on_wave() z ChuteSystem, progi LevelSystem.shackle_waves(Krag, poziom).
# Specyfikacja: docs/mechaniki/11_lata_kajdany_final.md, API.md §3 (M9). Instancja: Run.years_sys.
class_name YearsSystem
extends RefCounted

const REASON_DONE: StringName = &"done"
const REASON_DEATH: StringName = &"death"
const EPS := 0.000001
const SECONDS_PER_MINUTE := 60.0
## years.time_rates: wiersz [od_s, lat/min] – indeks kolumny tempa.
const RATE_COL := 1
## Ekrany nakladek (Q-170: router UI – screen_opened / screen_closed {id}).
const SCREEN_PICK: StringName = &"shackle_pick"
const SCREEN_SCENE: StringName = &"demon_scene"
const SCREEN_END: StringName = &"game_end"
## Kwestie demona (Q-170): SHACKLE_SAY_<etap>, DEMON_SCENE_<krok>, DEMON_END_<n> – teksty Projektant.
const SCENE_STEPS := 3
const END_LINES := 2
## Etapy Niepokoju (SLOWNIK §6 demon_unrest; indeks = unrest_stage 0–6 – decyzja autora 14.11.2026 (feedback):
## 6 etapow, wczesniej 4; nowe tense, angry). Liczba etapow = dlugosc stage_pcts Kregu; etykieta – _label_of().
const STAGE_LABELS: Array[StringName] = [&"calm", &"watchful", &"uneasy", &"tense", &"angry", &"wrathful",
	&"furious"]
## Klucz tekstu etapu: UI_UNREST_<LABEL> (locale/strings.csv).
const LABEL_KEY_PREFIX := "UI_UNREST_"
const STREAM: StringName = &"shackles"
## Nakladki (GameAPI.overlay) = powody pauzy (Hourglass.PAUSE_REASONS).
const OVERLAY_PICK: StringName = &"shackles"
const OVERLAY_SCENE: StringName = &"demon_scene"
const OVERLAY_END: StringName = &"game_end"
const SOURCE_TIME: StringName = &"time"
const SOURCE_SCENE: StringName = &"demon_scene"
const SOURCE_BLOOD_HOUR: StringName = &"blood_hour"
const SOURCE_LAST_CHANCE: StringName = &"last_chance"
## Kroki Sceny: 1 kwestia, 2 -10% Progu, 3 Ostatnie Kajdany (continue_scene po kroku 3 konczy Scene).
const SCENE_STEP_CUT := 2
const SCENE_STEP_FINAL := 3
const SCENE_DUE := 1
const SCENE_ACTIVE := 2
const SCENE_DONE := 3
const WHY_SEALED_ALREADY: StringName = &"sealed_already"
const WHY_NO_STAGE: StringName = &"no_stage"
const WHY_IS_FINAL: StringName = &"is_final"
const WHY_NO_SHACKLE: StringName = &"no_shackle"
const WHY_ARMED: StringName = &"armed"
const WHY_SEAL_REQUIRED: StringName = &"seal_required"
const WHY_NO_SEAL: StringName = &"no_seal"

## Strumienie: {id, source, amount, every, left, remaining, total, victim}.
var streams: Array[Dictionary] = []
## Lata wg zrodla (metryka years_sources_share) – source -> suma (wydatki/kary ujemne pod swoim zrodlem).
var by_source: Dictionary = {}
## Lata utracone przy smierci (niewyplacone reszty strumieni).
var lost: float = 0.0
## Ulamek lat z czasu.
var acc: float = 0.0
## Krag (DB.circle) – pola scalone.
var circle: Dictionary = {}
var threshold: float = 0.0
var stages_done: Array[bool] = []
## Etap zablokowany Pieczecia (auto przy 1 Kajdanach albo seal_pick przy 2).
var stages_sealed: Array[bool] = []
var unrest_stage: int = 0
## Kolejka wyborow: {stage, n, of, seal (Pieczec do wyboru na tym etapie)}.
var pending: Array[Dictionary] = []
## Otwarta oferta: {cards: Array[String], stage, n, of, seal, seal_required} albo {}.
var offer: Dictionary = {}
var offers_shown: int = 0
## Noszone Kajdany (zwykle) i Ostatnie (finals) – id; log wyborow do metryk.
var shackles: Array[StringName] = []
var finals: Array[StringName] = []
var picks: Array[Dictionary] = []
var broken: Array[StringName] = []
var seal_armed: bool = false
var seals_used: int = 0
## Scena: 0 brak / 1 nalezna / 2 trwa / 3 po Scenie; scene = {step, cut, years_before, die_after}.
var scene_state: int = 0
var scene: Dictionary = {}
var won: bool = false
## v3: stan konca gry dla UI (= payload game_won; {} przed wygrana) – years_state.end.
var end_info: Dictionary = {}
var last_chance_stock: int = 0
var last_chance_used: int = 0
var blood_hour_hold: int = 0
var blood_hour_cd: int = 0
var blood_hours: int = 0
var _next_stream: int = 1
## Ekran nakladki ogloszony przez screen_opened (Q-170).
var _screen: StringName = &""
var _connections: Array[Dictionary] = []


func _init() -> void:
	_listen(&"life_ended", _on_life_ended)
	circle = DB.circle(Run.circle)
	threshold = float(circle.get("threshold", 0.0))
	for i in stage_pcts().size():
		stages_done.append(false)
		stages_sealed.append(false)


## Czy Lata sa w grze (years.enabled; 21.12.2026 – false).
static func enabled() -> bool:
	return bool(DB.balance.get_value("years.enabled", false))


## Tickuje takze w pauzie (otwiera zalegle nakladki); czas, strumienie i Krwawa Godzina – tylko poza pauza.
func runs_in_pause() -> bool:
	return true


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


func tick(_ticks: int = 1) -> void:
	if not Run.is_alive:
		return
	if enabled() and not Hourglass.is_paused():
		_tick_time()
		_tick_streams()
		_tick_blood_hour()
	_maybe_open()


func _tick_time() -> void:
	if not Hourglass.years_flowing():
		return
	var mult := Run.effects.stat(&"years_time_mult") if Run.effects != null else 1.0
	acc += time_rate(DB.balance.ticks_to_s(Run.life_time_ticks)) / SECONDS_PER_MINUTE * DB.balance.tick_seconds * mult
	while acc + EPS >= 1.0 and Run.is_alive:
		acc -= 1.0
		add_years(1.0, SOURCE_TIME)


func _tick_streams() -> void:
	var i := 0
	while i < streams.size():
		var st: Dictionary = streams[i]
		st["left"] = int(st["left"]) - 1
		if int(st["left"]) <= 0:
			st["remaining"] = int(st["remaining"]) - 1
			st["left"] = int(st["every"])
			add_years(float(st["amount"]), StringName(str(st["source"])))
			if int(st["remaining"]) <= 0:
				streams.remove_at(i)
				EventBus.emit(&"years_stream_ended", {
					"stream": int(st["id"]), "source": str(st["source"]), "reason": String(REASON_DONE), "lost": 0.0,
					"victim": int(st["victim"]),
				})
				continue
		i += 1


func _tick_blood_hour() -> void:
	if blood_hour_cd > 0:
		blood_hour_cd -= 1
	var max_level := int(DB.balance.get_value("streak.max_level", 0))
	if Run.streak == null or max_level <= 0 or Run.streak.level < max_level:
		blood_hour_hold = 0
		return
	blood_hour_hold += 1
	if blood_hour_hold < DB.balance.s_to_ticks(float(DB.balance.get_value("years.blood_hour_hold_s", 0.0))) \
			or blood_hour_cd > 0:
		return
	blood_hour_hold = 0
	blood_hour_cd = DB.balance.s_to_ticks(float(DB.balance.get_value("years.blood_hour_cooldown_s", 0.0)))
	blood_hours += 1
	var n := float(DB.balance.get_value("years.blood_hour_years", 0.0))
	EventBus.emit(&"bloody_hour", {"years": n, "streak_level": Run.streak.level, "count": blood_hours,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
	add_years(n, SOURCE_BLOOD_HOUR)


## Lata na minute wg czasu zycia (years.time_rates [[od_s, lat/min]] – ostatni prog <= life_s).
static func time_rate(life_s: float) -> float:
	var rate := 0.0
	var rows: Variant = DB.balance.get_value("years.time_rates", [])
	if rows is Array:
		for r: Variant in rows:
			if r is Array and (r as Array).size() > RATE_COL and life_s + EPS >= float(r[0]):
				rate = float(r[RATE_COL])
	return rate


# --- lata ------------------------------------------------------------------------------------------------------

## +n lat (n > 0) -> years_changed {years, delta, source, peak, threshold, over_cap}; peak; progi/Scena/wygrana.
func add_years(n: float, source: StringName) -> float:
	if n <= 0.0 or not Run.is_alive or won or not enabled():
		return Run.years
	Run.years += n
	Run.years_peak = maxf(Run.years_peak, Run.years)
	by_source[String(source)] = float(by_source.get(String(source), 0.0)) + n
	_emit_changed(n, source)
	_check()
	return Run.years


## −n lat (Utracony Rok, Zlodziej Lat, Scena) – nie ponizej 0, peak bez zmian -> years_changed {delta < 0}.
func remove_years(n: float, source: StringName) -> float:
	if n <= 0.0 or not Run.is_alive or not enabled():
		return Run.years
	var taken := minf(n, Run.years)
	Run.years -= taken
	by_source[String(source)] = float(by_source.get(String(source), 0.0)) - taken
	_emit_changed(-taken, source)
	_check()
	return Run.years


## Wydatek latami (Lada, reroll oferty) – false = za malo -> years_spent {n, what, years}.
func spend_years(n: float, what: StringName) -> bool:
	if n <= 0.0:
		return true
	if Run.years + EPS < n:
		return false
	Run.years -= n
	by_source["spent"] = float(by_source.get("spent", 0.0)) - n
	_emit_changed(-n, what)
	EventBus.emit(&"years_spent", {"n": n, "what": String(what), "years": Run.years, "peak": Run.years_peak,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
	return true


## Cale lata (waluta Lady).
func whole_years() -> int:
	return floori(Run.years + EPS)


func _emit_changed(delta: float, source: StringName) -> void:
	var cap := float(DB.balance.get_value("years.source_cap_pct", 0.0)) * threshold
	EventBus.emit(&"years_changed", {
		"years": Run.years, "delta": delta, "source": String(source), "peak": Run.years_peak, "threshold": threshold,
		"over_cap": source != SOURCE_TIME and cap > 0.0 and delta > cap + EPS,
	})


# --- strumienie (M7) -------------------------------------------------------------------------------------------

## Strumien lat: +amount co every_s czasu zycia, count razy (pierwsza wyplata po every_s). Zwraca id strumienia.
func add_stream(amount: float, every_s: float, count: int, source: StringName, victim: int = -1) -> int:
	if amount <= 0.0 or count <= 0 or not enabled():
		return -1
	var every := maxi(1, DB.balance.s_to_ticks(every_s))
	var st := {
		"id": _next_stream, "source": String(source), "amount": amount, "every": every, "left": every,
		"remaining": count, "total": count, "victim": victim,
	}
	_next_stream += 1
	streams.append(st)
	EventBus.emit(&"years_stream_started", {
		"stream": int(st["id"]), "source": String(source), "amount": amount, "every_s": DB.balance.ticks_to_s(every),
		"count": count, "victim": victim,
	})
	return int(st["id"])


## Lata jeszcze do wyplaty ze strumieni.
func pending_streams() -> float:
	var n := 0.0
	for st in streams:
		n += float(st["amount"]) * int(st["remaining"])
	return n


# --- Krag, progi -----------------------------------------------------------------------------------------------

## Etykieta etapu 0..n (ostatni etap zawsze furious – Krag z mniejsza liczba etapow pomija srodkowe nazwy od konca:
## etap i z n -> STAGE_LABELS[i] gdy n = 6; przy innej liczbie etapow – proporcjonalnie, koniec = furious).
func _label_of(stage: int) -> StringName:
	var n := stage_pcts().size()
	var last := STAGE_LABELS.size() - 1
	if stage <= 0 or n <= 0:
		return STAGE_LABELS[0]
	if n == last:
		return STAGE_LABELS[mini(stage, last)]
	return STAGE_LABELS[clampi(roundi(float(stage) * last / n), 1, last)]


func label_key(stage: int) -> String:
	return LABEL_KEY_PREFIX + String(_label_of(stage)).to_upper()


func stage_pcts() -> Array:
	var v: Variant = circle.get("stage_pcts", [])
	return v if v is Array else []


func stage_counts() -> Array:
	var v: Variant = circle.get("stage_counts", [])
	return v if v is Array else []


func stage_years(i: int) -> float:
	return float(stage_pcts()[i]) * threshold


## Progi etapow w falach (Lata wylaczone) – LevelSystem.shackle_waves; [] przy Latach albo poziomie bez konca.
func stage_waves() -> Array[int]:
	return ([] as Array[int]) if enabled() else LevelSystem.shackle_waves(Run.circle, Run.level)


## Etap i osiagniety: Lata (peak >= prog) albo – przy wylaczonych Latach – numer fali.
func _stage_due(i: int, wave_marks: Array[int]) -> bool:
	if enabled():
		return Run.years_peak + EPS >= stage_years(i)
	return i < wave_marks.size() and Run.chute != null and Run.chute.waves >= wave_marks[i]


## ChuteSystem po kazdej fali: Kajdany od numeru fali (Lata wylaczone).
func on_wave() -> void:
	if not enabled() and Run.is_alive:
		_check()


func _scene_cut() -> int:
	return floori(float(circle.get("scene_pct", 0.0)) * threshold + EPS)


## Progi Niepokoju (od peak, raz na zycie), Scena (peak >= Prog), wygrana (po Scenie years >= Prog).
func _check() -> void:
	var counts := stage_counts()
	var wave_marks := stage_waves()
	for i in stage_pcts().size():
		if stages_done[i] or not _stage_due(i, wave_marks):
			continue
		stages_done[i] = true
		unrest_stage = i + 1
		var count := int(counts[i]) if i < counts.size() else 0
		var seal_choice := false
		if seal_armed and count > 0:
			seal_armed = false
			seals_used += 1
			if count <= 1:
				stages_sealed[i] = true
				count = 0
				EventBus.emit(&"stage_sealed", {"stage": unrest_stage, "mode": "auto", "shackle": "", "cards": []})
			else:
				seal_choice = true
		EventBus.emit(&"unrest_stage", {
			"stage": unrest_stage, "label": String(_label_of(unrest_stage)), "label_key": label_key(unrest_stage),
			"stages": stage_pcts().size(), "years": Run.years, "peak": Run.years_peak, "threshold": threshold, "shackles": count,
			"wave": Run.chute.waves if Run.chute != null else 0,
			"sealed": stages_sealed[i], "seal_choice": seal_choice,
			"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
		})
		for n in count:
			pending.append({"stage": unrest_stage, "n": n + 1, "of": count, "seal": seal_choice})
	if enabled() and scene_state == 0 and threshold > 0.0 and Run.years_peak + EPS >= threshold:
		scene_state = SCENE_DUE
	_maybe_open()


## Nakladka teraz: shackles / demon_scene / game_end / "".
func overlay() -> StringName:
	if not offer.is_empty():
		return OVERLAY_PICK
	if scene_state == SCENE_ACTIVE:
		return OVERLAY_SCENE
	if won:
		return OVERLAY_END
	return &""


## Scena nalezna, ale jeszcze nie otwarta (LifeSystem przy 0 piasku – D25).
func _scene_due() -> bool:
	return scene_state == SCENE_DUE


## LifeSystem przy 0 piasku (po ratunkach, D25): Scena teraz, potem smierc. false = nie da sie (stol Koperty).
func start_due_scene() -> bool:
	if scene_state != SCENE_DUE or overlay() != &"" or (Run.envelopes != null and Run.envelopes.busy()):
		return false
	_start_scene(true)
	_sync_screen()
	return true


## Otwiera kolejna nakladke (oferta Kajdan > Scena > wygrana), gdy zadna nie trwa i nie ma stolu Koperty.
func _maybe_open() -> void:
	_open_next()
	_sync_screen()


## Q-170: ekran UI odpowiadajacy nakladce – zmiana -> screen_closed (stary) / screen_opened (nowy).
func _sync_screen() -> void:
	var now: StringName = {OVERLAY_PICK: SCREEN_PICK, OVERLAY_SCENE: SCREEN_SCENE, OVERLAY_END: SCREEN_END}.get(
		overlay(), &"") if Run.is_alive else &""
	if now == _screen:
		return
	if _screen != &"":
		EventBus.emit(&"screen_closed", {"id": String(_screen)})
	_screen = now
	if now != &"":
		EventBus.emit(&"screen_opened", {"id": String(now), "machine": ""})


func _open_next() -> void:
	if not Run.is_alive or overlay() != &"":
		return
	if Run.envelopes != null and Run.envelopes.busy():
		return
	while not pending.is_empty():
		if _open_offer():
			return
	# D25: przy 0 piasku Scene otwiera LifeSystem (najpierw Borrowed Minute i Ostatnia Szansa – start_due_scene).
	if scene_state == SCENE_DUE and not Hourglass.is_out():
		_start_scene(false)
		return
	if enabled() and scene_state == SCENE_DONE and not won and threshold > 0.0 and Run.years + EPS >= threshold:
		_win()


# --- Kajdany ---------------------------------------------------------------------------------------------------

static func all_shackles() -> Array[ShackleDef]:
	var out: Array[ShackleDef] = []
	for r: Resource in DB.all(&"shackles"):
		if r is ShackleDef:
			out.append(r as ShackleDef)
	return out


static func shackle(id: StringName) -> ShackleDef:
	return DB.get_def(&"shackles", id) as ShackleDef


func _is_worn(id: StringName) -> bool:
	return shackles.has(id) or finals.has(id)


## Style (tagi stylu >= style_min_share) od najwiekszego udzialu; remis – kolejnosc TAGS.
func styles() -> Array[StringName]:
	var out: Array[StringName] = []
	if Run.profile == null:
		return out
	var min_share := float(DB.balance.get_value("years.style_min_share", 0.0))
	for t: Variant in DB.balance.get_value("years.style_tags", []):
		if Run.profile.share(StringName(str(t))) + EPS >= min_share and Run.profile.total() > 0.0:
			out.append(StringName(str(t)))
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var sa := Run.profile.share(a)
		var sb := Run.profile.share(b)
		return sa > sb + EPS or (absf(sa - sb) <= EPS and RunProfile.TAGS.find(a) < RunProfile.TAGS.find(b)))
	return out


## Oferta Kajdan (L4, Q-166 p. 6): choices − 1 kart ze stylow (najwyzej style_cards_max najwiekszych; jeden styl –
## wszystkie z niego), 1 karta ogolna (general_tags). Brak karty w tagu -> inne style -> pula ogolna -> reszta.
## Bez noszonych i bez powtorek w ofercie. Strumien shackles.
func offer_shackles(choices: int) -> Array[StringName]:
	var pool: Array[ShackleDef] = []
	for d in all_shackles():
		if not d.is_final and not _is_worn(d.id) and not EffectSystem.any_dead(d.effects):
			pool.append(d)
	var general: Array[StringName] = []
	for t: Variant in DB.balance.get_value("years.general_tags", []):
		general.append(StringName(str(t)))
	var st := styles()
	st = st.slice(0, maxi(1, int(DB.balance.get_value("years.style_cards_max", 1))))
	var out: Array[StringName] = []
	for i in maxi(0, choices - 1):
		var tag: StringName = st[i] if i < st.size() else (st[0] if not st.is_empty() else &"")
		var cand := _cands(pool, out, func(d: ShackleDef) -> bool: return d.tag == tag)
		if cand.is_empty():
			cand = _cands(pool, out, func(d: ShackleDef) -> bool: return st.has(d.tag))
		if cand.is_empty():
			cand = _cands(pool, out, func(d: ShackleDef) -> bool: return general.has(d.tag))
		if cand.is_empty():
			cand = _cands(pool, out, func(_d: ShackleDef) -> bool: return true)
		if cand.is_empty():
			break
		out.append(cand[Rng.randi_range(STREAM, 0, cand.size() - 1)])
	if choices > 0:
		var g := _cands(pool, out, func(d: ShackleDef) -> bool: return general.has(d.tag))
		if g.is_empty():
			g = _cands(pool, out, func(_d: ShackleDef) -> bool: return true)
		if not g.is_empty():
			out.append(g[Rng.randi_range(STREAM, 0, g.size() - 1)])
	return out


static func _cands(pool: Array[ShackleDef], taken: Array[StringName], pred: Callable) -> Array[StringName]:
	var out: Array[StringName] = []
	for d in pool:
		if not taken.has(d.id) and bool(pred.call(d)):
			out.append(d.id)
	return out


## Otwiera oferte dla pierwszego wyboru z kolejki. false = pula pusta (wybor pominiety – shackle_skipped).
func _open_offer() -> bool:
	var p: Dictionary = pending[0]
	var cards := offer_shackles(int(circle.get("shackle_choices", 0)))
	if cards.is_empty():
		pending.remove_at(0)
		EventBus.emit(&"shackle_skipped", {"stage": int(p["stage"]), "n": int(p["n"]), "reason": "pool_empty"})
		return false
	var ids: Array[String] = []
	for c in cards:
		ids.append(String(c))
	var last := int(p["n"]) >= int(p["of"])
	offer = {"cards": ids, "stage": int(p["stage"]), "n": int(p["n"]), "of": int(p["of"]), "seal": bool(p["seal"]),
		"seal_required": bool(p["seal"]) and last}
	offers_shown += 1
	Hourglass.push_pause(OVERLAY_PICK)
	EventBus.emit(&"shackle_offer", {
		"cards": ids.duplicate(), "tags": cards.map(func(c: StringName) -> String: return String(shackle(c).tag)),
		"stage": int(p["stage"]), "n": int(p["n"]), "of": int(p["of"]), "seal": bool(p["seal"]),
		"seal_required": bool(offer["seal_required"]), "profile": Run.profile.shares_json() if Run.profile != null else {},
		"styles": styles().map(func(t: StringName) -> String: return String(t)), "years": Run.years,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})
	return true


## {ok, why}: karta z otwartej oferty; przy seal_required tylko seal_pick.
func can_pick(id: StringName) -> Dictionary:
	if offer.is_empty() or not (offer["cards"] as Array).has(String(id)):
		return {"ok": false, "why": WHY_NO_SHACKLE}
	if bool(offer["seal_required"]):
		return {"ok": false, "why": WHY_SEAL_REQUIRED}
	return {"ok": true, "why": &""}


func can_seal_pick(id: StringName) -> Dictionary:
	if offer.is_empty() or not (offer["cards"] as Array).has(String(id)):
		return {"ok": false, "why": WHY_NO_SHACKLE}
	if not bool(offer["seal"]):
		return {"ok": false, "why": WHY_NO_SEAL}
	return {"ok": true, "why": &""}


## Wybor karty (sprawdz can_pick): efekt (zrodlo shackle:<id>) -> shackle_picked; kolejny wybor albo koniec pauzy.
func pick_shackle(id: StringName) -> Dictionary:
	var d := shackle(id)
	var o := offer.duplicate(true)
	_wear(d)
	var top := Run.profile.top_tag() if Run.profile != null else &""
	var row := {
		"shackle": String(id), "tag": String(d.tag), "stage": int(o["stage"]), "n": int(o["n"]), "of": int(o["of"]),
		"cards": (o["cards"] as Array).duplicate(), "top_tag": String(top),
		"top_share": Run.profile.share(top) if Run.profile != null and top != &"" else 0.0,
		"in_style": styles().has(d.tag), "years": Run.years, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	}
	picks.append(row)
	EventBus.emit(&"shackle_picked", row.duplicate(true))
	_next_after_offer()
	return row


## Pieczec na tej trojce (D24): nic z niej nie bierzesz; pozostale wybory etapu bez Pieczeci -> stage_sealed.
func seal_pick(id: StringName) -> Dictionary:
	var o := offer.duplicate(true)
	var st := int(o["stage"])
	stages_sealed[st - 1] = true
	for p in pending:
		if int(p["stage"]) == st:
			p["seal"] = false
	var row := {"stage": st, "mode": "pick", "shackle": String(id), "cards": (o["cards"] as Array).duplicate(),
		"n": int(o["n"]), "of": int(o["of"])}
	EventBus.emit(&"stage_sealed", row.duplicate(true))
	_next_after_offer()
	return row


func _next_after_offer() -> void:
	pending.remove_at(0)
	offer = {}
	# Nastepna nakladka przed zdjeciem pauzy (bez migniecia pause_changed).
	_maybe_open()
	Hourglass.pop_pause(OVERLAY_PICK)
	_sync_screen()


func _wear(d: ShackleDef) -> void:
	if d.is_final:
		finals.append(d.id)
	else:
		shackles.append(d.id)
	for e in d.effects:
		Run.effects.apply_effect(e, d.source())


## Pieczec (efekt seal_shackle): {ok, why} – jedna aktywna, jest jeszcze niezaliczony etap.
func can_seal() -> Dictionary:
	if seal_armed:
		return {"ok": false, "why": WHY_SEALED_ALREADY}
	if not stages_done.has(false):
		return {"ok": false, "why": WHY_NO_STAGE}
	return {"ok": true, "why": &""}


func arm_seal(source: StringName) -> bool:
	if not bool(can_seal()["ok"]):
		return false
	seal_armed = true
	var next := stages_done.find(false)
	EventBus.emit(&"seal_armed", {"source": String(source), "stage": next + 1,
		"stage_years": stage_years(next) if next >= 0 else 0.0})
	return true


## Zerwanie (efekt break_shackle): {ok, why} – noszone, nie Ostatnie.
func can_break(id: StringName) -> Dictionary:
	if finals.has(id):
		return {"ok": false, "why": WHY_IS_FINAL}
	if not shackles.has(id):
		return {"ok": false, "why": WHY_NO_SHACKLE}
	return {"ok": true, "why": &""}


func break_shackle(id: StringName, source: StringName) -> bool:
	if not bool(can_break(id)["ok"]):
		return false
	var d := shackle(id)
	shackles.erase(id)
	broken.append(id)
	var n := Run.effects.remove_source(d.source()) if d != null else 0
	EventBus.emit(&"shackle_broken", {"shackle": String(id), "tag": String(d.tag) if d != null else "",
		"source": String(source), "removed": n, "years": Run.years})
	return true


# --- Scena Demona i koniec gry -------------------------------------------------------------------------------

func _start_scene(die_after: bool) -> void:
	scene_state = SCENE_ACTIVE
	scene = {"step": 1, "cut": _scene_cut(), "years_before": Run.years, "die_after": die_after, "finals": []}
	Hourglass.push_pause(OVERLAY_SCENE)
	EventBus.emit(&"demon_scene_started", {
		"years": Run.years, "peak": Run.years_peak, "threshold": threshold, "circle": Run.circle,
		"cut": int(scene["cut"]), "die_after": die_after, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})


## Kolejny krok Sceny: 1 -> 2 (lata −cut), 2 -> 3 (Ostatnie Kajdany), 3 -> koniec (gra dalej).
func continue_scene() -> Dictionary:
	var step := int(scene["step"])
	if step == 1:
		scene["step"] = SCENE_STEP_CUT
		var before := Run.years
		remove_years(float(scene["cut"]), SOURCE_SCENE)
		var p := {"step": SCENE_STEP_CUT, "years_before": before, "years_after": Run.years, "cut": int(scene["cut"])}
		EventBus.emit(&"demon_scene_step", p)
		return p
	if step == SCENE_STEP_CUT:
		scene["step"] = SCENE_STEP_FINAL
		# Q-180: final_shackles 0 = Scena bez Ostatnich Kajdan (dzwignia A/B – nadpisanie; Kregi w danych maja >= 1).
		var ids := pick_finals(maxi(0, int(circle.get("final_shackles", 1))))
		for id in ids:
			_wear(shackle(id))
		scene["finals"] = ids.map(func(c: StringName) -> String: return String(c))
		var p2 := {"step": SCENE_STEP_FINAL, "finals": (scene["finals"] as Array).duplicate(),
			"top_tags": _top_tags().map(func(t: StringName) -> String: return String(t))}
		EventBus.emit(&"demon_scene_step", p2)
		return p2
	scene_state = SCENE_DONE
	var end := {"finals": (scene.get("finals", []) as Array).duplicate(), "years": Run.years, "peak": Run.years_peak,
		"die_after": bool(scene["die_after"]), "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)}
	scene = {}
	EventBus.emit(&"demon_scene_ended", end)
	_maybe_open()
	Hourglass.pop_pause(OVERLAY_SCENE)
	_sync_screen()
	return end


## Tagi profilu >= style_min_share od najwiekszego udzialu (wszystkie 6 – Q-166 p. 10).
func _top_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	if Run.profile == null or Run.profile.total() <= 0.0:
		return out
	var min_share := float(DB.balance.get_value("years.style_min_share", 0.0))
	for t in RunProfile.TAGS:
		if Run.profile.share(t) + EPS >= min_share:
			out.append(t)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var sa := Run.profile.share(a)
		var sb := Run.profile.share(b)
		return sa > sb + EPS or (absf(sa - sb) <= EPS and RunProfile.TAGS.find(a) < RunProfile.TAGS.find(b)))
	return out


## Ostatnie Kajdany: n roznych – kolejno wg _top_tags (targets_profile == tag), brak -> years.final_default.
func pick_finals(n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var finals_defs: Array[ShackleDef] = []
	for d in all_shackles():
		if d.is_final and not _is_worn(d.id):
			finals_defs.append(d)
	for t in _top_tags():
		if out.size() >= n:
			break
		for d in finals_defs:
			if d.targets_profile == t and not out.has(d.id):
				out.append(d.id)
				break
	var fallback := StringName(str(DB.balance.get_value("years.final_default", "")))
	if out.size() < n and shackle(fallback) != null and not out.has(fallback) and not _is_worn(fallback):
		out.append(fallback)
	return out


func _win() -> void:
	won = true
	var max_circle := DB.circle_count()
	var next := mini(Run.circle + 1, max_circle)
	var before := Meta.circle_unlocked
	if next > before:
		Meta.circle_unlocked = next
	Meta.wins += 1
	Hourglass.push_pause(OVERLAY_END)
	var nc := DB.circle(next)
	var lines: Array = []
	for i in END_LINES:
		lines.append("DEMON_END_%d" % (i + 1))
	var next_pcts: Array = []
	for p: Variant in nc.get("stage_pcts", []):
		next_pcts.append(float(p))
	end_info = {
		"circle": Run.circle, "next_circle": next, "unlocked": Meta.circle_unlocked > before,
		"time_s": DB.balance.ticks_to_s(Run.life_time_ticks), "life": Run.life_index, "years": Run.years,
		"peak": Run.years_peak, "years_peak": Run.years_peak, "wins": Meta.wins, "threshold": threshold,
		"threshold_next": float(nc.get("threshold", 0.0)), "rule_key": str(nc.get("rule_key", "")),
		"rule_args": DB.circle_rule_args(next), "lines": lines,
		"shackles": shackles.size() + finals.size(),
		# v3 (THE CIRCLE IS CLOSED + plansza Kregu): odczyty dla UI – bez nowych zasad.
		"stage_reached": unrest_stage,
		"stage_label": String(_label_of(unrest_stage)),
		"stage_pcts_next": next_pcts, "stage_counts_next": (nc.get("stage_counts", []) as Array).duplicate(),
		"worn": shackles.map(func(x: StringName) -> String: return String(x)),
		"finals": finals.map(func(x: StringName) -> String: return String(x)),
		"circles_total": max_circle,
	}
	EventBus.emit(&"game_won", end_info.duplicate(true))


## continue_end: zdejmuje pauze konca gry (GameAPI konczy zycie powodem game_won).
func close_end() -> void:
	if Hourglass.is_paused_by(OVERLAY_END):
		Hourglass.pop_pause(OVERLAY_END)
	if _screen != &"":
		EventBus.emit(&"screen_closed", {"id": String(_screen)})
		_screen = &""


# --- Ostatnia Szansa -----------------------------------------------------------------------------------------

## Efekt last_chance_arm: zapas +1 (ARMED) -> last_chance_armed.
func arm_last_chance(source: StringName) -> bool:
	if last_chance_stock > 0:
		return false
	last_chance_stock += 1
	EventBus.emit(&"last_chance_armed", {"source": String(source), "stock": last_chance_stock,
		"used": last_chance_used, "sand_s": Run.effects.stat(&"last_chance_sand_s") if Run.effects != null else 0.0})
	return true


## LifeSystem.before_death: zapas > 0 -> +stat last_chance_sand_s -> last_chance_used. true = uratowalo.
func fire_last_chance() -> bool:
	if last_chance_stock <= 0:
		return false
	var ticks := DB.balance.s_to_ticks(Run.effects.stat(&"last_chance_sand_s"))
	if ticks <= 0:
		return false
	last_chance_stock -= 1
	last_chance_used += 1
	Hourglass.add_sand(ticks, SOURCE_LAST_CHANCE)
	EventBus.emit(&"last_chance_used", {"sand_s": DB.balance.ticks_to_s(ticks), "years": Run.years,
		"used": last_chance_used, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
	return true


# --- zycie -----------------------------------------------------------------------------------------------------

func _on_life_ended(_p: Dictionary) -> void:
	for st in streams:
		var rest := float(st["amount"]) * int(st["remaining"])
		lost += rest
		EventBus.emit(&"years_stream_ended", {
			"stream": int(st["id"]), "source": str(st["source"]), "reason": String(REASON_DEATH), "lost": rest,
			"victim": int(st["victim"]),
		})
	streams.clear()


func settle(summary: Dictionary) -> void:
	summary["years_collected"] = Run.years
	summary["years_peak"] = Run.years_peak
	summary["years_by_source"] = by_source.duplicate()
	summary["years_lost_streams"] = lost
	summary["threshold"] = threshold
	summary["stage_reached"] = unrest_stage
	summary["shackles"] = shackles.map(func(s: StringName) -> String: return String(s))
	summary["final_shackles"] = finals.map(func(s: StringName) -> String: return String(s))
	summary["shackles_picked"] = picks.duplicate(true)
	summary["shackles_broken"] = broken.map(func(s: StringName) -> String: return String(s))
	summary["seals_used"] = seals_used
	summary["scene_reached"] = scene_state >= SCENE_ACTIVE
	summary["won"] = won
	summary["last_chance_used"] = last_chance_used
	summary["blood_hours"] = blood_hours
	summary["profile_shares"] = Run.profile.shares_json() if Run.profile != null else {}


func streams_json() -> Array:
	var out: Array = []
	for st in streams:
		out.append({
			"id": int(st["id"]), "source": str(st["source"]), "amount": float(st["amount"]),
			"every_s": DB.balance.ticks_to_s(int(st["every"])), "next_s": DB.balance.ticks_to_s(maxi(0, int(st["left"]))),
			"remaining": int(st["remaining"]), "total": int(st["total"]), "victim": int(st["victim"]),
		})
	return out


## Stan Lat dla UI i botow (API.md §4.1 years_state; ksztalt Q-170 – docs/grafika/ekrany/shackles.md §Dane).
func to_json() -> Dictionary:
	var stages: Array = []
	var counts := stage_counts()
	var pcts: Array = []
	var yrs: Array = []
	var cnts: Array = []
	for i in stage_pcts().size():
		var c := int(counts[i]) if i < counts.size() else 0
		pcts.append(float(stage_pcts()[i]))
		yrs.append(stage_years(i))
		cnts.append(c)
		stages.append({"stage": i + 1, "label": String(_label_of(i + 1)), "label_key": label_key(i + 1),
			"pct": float(stage_pcts()[i]), "years": stage_years(i), "count": c, "done": stages_done[i],
			"sealed": stages_sealed[i]})
	var worn: Array = []
	for id in shackles:
		worn.append(_worn_json(id))
	var worn_final: Array = []
	for id2 in finals:
		worn_final.append(_worn_json(id2))
	var cards: Array = []
	var st := styles()
	for c2: Variant in offer.get("cards", []):
		var cd := shackle(StringName(str(c2)))
		if cd != null:
			var cj := cd.to_json()
			cj["style"] = st.has(cd.tag)
			cards.append(cj)
	var next := stages_done.find(false)
	var wave_marks := stage_waves()
	return {
		"enabled": enabled(), "stage_waves": wave_marks,
		"next_stage_wave": wave_marks[next] if next >= 0 and next < wave_marks.size() else -1,
		"years": Run.years, "whole": whole_years(), "peak": Run.years_peak, "years_peak": Run.years_peak,
		"threshold": threshold, "circle": Run.circle, "stage": unrest_stage,
		"label": String(_label_of(unrest_stage)), "label_key": label_key(unrest_stage),
		"stage_count": stage_pcts().size(),
		"stage_pcts": pcts, "stage_years": yrs, "stage_counts": cnts, "stages_done": stages_done.duplicate(),
		"stages": stages, "next_stage_years": stage_years(next) if next >= 0 else -1.0,
		"seal_armed": seal_armed, "sealed_next": seal_armed,
		"seal_price": -1,
		"break_price": -1,
		"shackles": worn, "final_shackles": worn_final, "overlay": String(overlay()), "screen": String(_screen),
		"pending_picks": pending.size(),
		"offer": {"cards": cards, "stage": int(offer["stage"]), "n": int(offer["n"]), "of": int(offer["of"]),
			"pick_index": int(offer["n"]), "pick_count": int(offer["of"]), "seal": bool(offer["seal"]),
			"seal_pick": bool(offer["seal"]), "seal_required": bool(offer["seal_required"]), "sealed": ""}
			if not offer.is_empty() else {},
		"say_key": "SHACKLE_SAY_%d" % int(offer["stage"]) if not offer.is_empty() else "",
		"scene": _scene_json(),
		"scene_done": scene_state == SCENE_DONE, "scene_cut": _scene_cut(), "won": won,
		"end": _end_json(),
		"time_rate": time_rate(DB.balance.ticks_to_s(Run.life_time_ticks)), "flowing": Hourglass.years_flowing(),
		"last_chance": {"stock": last_chance_stock, "used": last_chance_used, "armed": last_chance_stock > 0,
			"sand_s": Run.effects.stat(&"last_chance_sand_s") if Run.effects != null else 0.0,
			"limit": int(Run.effects.stat(&"last_chance_uses")) if Run.effects != null else 0,
			"per_life": int(Run.effects.stat(&"last_chance_uses")) if Run.effects != null else 0,
			"price": -1},
		"blood_hour": {"hold_s": DB.balance.ticks_to_s(blood_hour_hold),
			"need_s": float(DB.balance.get_value("years.blood_hour_hold_s", 0.0)),
			"cooldown_s": DB.balance.ticks_to_s(blood_hour_cd), "count": blood_hours},
		"by_source": by_source.duplicate(), "years_price_mult": float(circle.get("years_price_mult", 1.0)),
		"rule_key": str(circle.get("rule_key", "")), "rule_args": DB.circle_rule_args(Run.circle),
	}


## Koniec gry (v3 THE CIRCLE IS CLOSED): payload game_won + karty noszonych Kajdan (worn_cards) i Ostatnich
## (final_cards, locked: true – Ostatnich nie da sie zerwac). {} przed wygrana.
func _end_json() -> Dictionary:
	if end_info.is_empty():
		return {}
	var out := end_info.duplicate(true)
	var wc: Array = []
	for id: Variant in end_info.get("worn", []):
		wc.append(_worn_json(StringName(str(id))))
	var fc: Array = []
	for id2: Variant in end_info.get("finals", []):
		var j := _worn_json(StringName(str(id2)))
		j["locked"] = true
		fc.append(j)
	out["worn_cards"] = wc
	out["final_cards"] = fc
	return out


func _worn_json(id: StringName) -> Dictionary:
	var d := shackle(id)
	if d == null:
		return {"id": String(id), "shackle": String(id)}
	var j := d.to_json()
	j["breakable"] = bool(can_break(id)["ok"])
	return j


## Scena dla UI: {step, steps, line_key (DEMON_SCENE_<krok>), line_args {threshold, cut, pct}, years_from,
## years_to, cut, finals, die_after} albo {}.
func _scene_json() -> Dictionary:
	if scene.is_empty():
		return {}
	var step := int(scene["step"])
	var cut := int(scene["cut"])
	return {"step": step, "steps": SCENE_STEPS, "line_key": "DEMON_SCENE_%d" % step,
		"line_args": _scene_line_args(cut),
		"years_from": float(scene["years_before"]), "years_to": maxf(0.0, float(scene["years_before"]) - cut),
		"cut": cut, "years_before": float(scene["years_before"]), "finals": (scene["finals"] as Array).duplicate(),
		"die_after": bool(scene["die_after"])}


## Q-176: argumenty kwestii Sceny = rule_args Kregu (liczby int) + cut i pct (scene_pct w %, int).
func _scene_line_args(cut: int) -> Dictionary:
	var a := DB.circle_rule_args(Run.circle)
	a["threshold"] = DB.whole_num(threshold)
	a["cut"] = cut
	a["pct"] = a["scene_pct"]
	return a


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})
