# Danina demona (Z24 – D214, D225, D227, D228; id w SLOWNIK §25: demon_tribute). Cykliczne zadanie Krwi albo Dusz.
# Zegar = zegar piasku: liczy tylko poza pauza Hourglass (system bez runs_in_pause) – gra nie stoi przy Daninie.
# Rytm (ticki czasu zycia): co tribute.every_s − tribute.every_step_s × floor(lata / tribute.every_step_years),
#   min tribute.every_min_s (90 / −5 co 10 lat / min 60 – ROBOCZE). Licznik od startu zycia i od rozstrzygniecia.
# Stany: idle -> announced (tribute.announce_s przed zadaniem: tribute_announced, dymek TRIBUTE IN 0:10)
#   -> demanded (tribute.decide_s na decyzje: tribute_demanded {blood, souls, deadline_s}, dymek z PAY)
#   -> zaplacona (akcja pay_tribute {currency}: tribute_paid, +tribute.paid_years lat, nastroj +1)
#      albo niezaplacona po czasie (tribute_missed: −miss_penalty_s() piasku – rosnie z numerem Daniny, x2 w serii,
#      nie ponizej tribute.miss_floor_s; nastroj −1) -> idle.
# Kwota: dochod z ostatnich tribute.income_window_s (Krew + Dusze / tribute.souls_ratio; okno krotsze na starcie =
#   czas, ktory minal) × tribute.income_s, zaokr. do 5; min tribute.min_blood. Dusze = souls_ratio × Krew (min
#   tribute.min_souls). Bez wzrostu za kolejna (D225).
# D256 (decyzja autora 15.11.2026): kwota × stat tribute_amount_mult × dlug (kolejka debt – efekty tribute_debt /
#   sand_on_credit: Godzina na Kredyt, Dluga Noc; pozycja zdejmowana przy kazdym zadaniu, takze niezaplaconym –
#   ROBOCZE). T3 Nadplata: pay(currency, overpay) – kwota × tribute.overpay_mult, zwykla splata + tribute.overpay_sand_s
#   piasku (Hourglass.add_sand, poza limitem zabojstw), najwyzej tribute.overpay_limit na zycie.
# Nastroj demona: licznik mood (+1 / −1) – w grze nie ma statu nastroju; pole mood_delta w zdarzeniach (ROBOCZE).
# Dymek: DemonSystem.say(KIND_TRIBUTE) – poza limitem speech_gap_s, wypiera dialogi, w pauzie stoi.
# Specyfikacja: docs/mechaniki/17_danina.md, API.md. Instancja: Run.tribute.
class_name TributeSystem
extends RefCounted

const IDLE: StringName = &"idle"
const ANNOUNCED: StringName = &"announced"
const DEMANDED: StringName = &"demanded"
const SOURCE: StringName = &"tribute"
const CURRENCIES: Array[StringName] = [&"blood", &"souls"]
const WHY_NO_TRIBUTE: StringName = &"no_tribute"
const WHY_NO_CURRENCY: StringName = &"no_currency"
## D256: limit Nadplat w zyciu (tribute.overpay_limit).
const WHY_LIMIT: StringName = &"limit"
## Zrodlo piasku z Nadplaty (sand_added.source).
const SOURCE_OVERPAY: StringName = &"tribute_overpay"
const KEY_SOON := "DEMON_TRIBUTE_SOON"
const KEY_DEMAND := "DEMON_TRIBUTE_DEMAND"
const KEY_PAID := "DEMON_TRIBUTE_PAID"
const KEY_MISSED := "DEMON_TRIBUTE_MISSED"
const SAVE_SKIP: Array[StringName] = [&"demon"]
## Seria braków, od której działa miss_streak_mult („druga z rzędu”, D248) – reguła, nie liczba balansu.
const STREAK_FROM: int = 2

var demon: DemonSystem
var state: StringName = &"idle"
## Ticki do zadania (idle/announced) albo do konca okna decyzji (demanded).
var left_ticks: int = 0
var total_ticks: int = 0
## Biezace zadanie.
var blood: int = 0
var souls: int = 0
## Liczniki zycia.
var demanded: int = 0
var paid: int = 0
var missed: int = 0
var miss_streak: int = 0
var mood: int = 0
var paid_blood: int = 0
var paid_souls: int = 0
var sand_lost_ticks: int = 0
## D256: dlug – mnozniki kwoty nastepnych Danin (debt[0] = najblizsze zadanie); Nadplaty i piasek z nich w zyciu.
var debt: Array[float] = []
var overpaid: int = 0
var overpay_sand_ticks: int = 0
## Mnoznik dlugu biezacego zadania (1.0 = bez dlugu) – payload i snapshot.
var demand_debt_mult: float = 1.0
## Dochod: kubelki po 1 s (Krew, Dusze) – okno tribute.income_window_s; czas zycia na zegarze Daniny.
var blood_buckets: Array[int] = []
var souls_buckets: Array[int] = []
var bucket_pos: int = 0
var bucket_ticks: int = 0
var clock_ticks: int = 0


func _init(demon_system: DemonSystem) -> void:
	demon = demon_system
	EventBus.currency_changed.connect(_on_currency)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	if EventBus.currency_changed.is_connected(_on_currency):
		EventBus.currency_changed.disconnect(_on_currency)


## Start zycia: kubelki od nowa, pierwsza Danina po pelnym interwale.
func start_life() -> void:
	var n := maxi(1, roundi(float(DB.balance.get_value("tribute.income_window_s", 0.0))))
	blood_buckets.resize(n)
	blood_buckets.fill(0)
	souls_buckets.resize(n)
	souls_buckets.fill(0)
	bucket_pos = 0
	bucket_ticks = 0
	clock_ticks = 0
	debt = []
	overpaid = 0
	overpay_sand_ticks = 0
	demand_debt_mult = 1.0
	_schedule()


func enabled() -> bool:
	return bool(DB.balance.get_value("tribute.enabled", false))


func tick(_ticks: int = 1) -> void:
	if not Run.is_alive or not enabled():
		return
	clock_ticks += 1
	bucket_ticks += 1
	if bucket_ticks >= DB.balance.s_to_ticks(1.0):
		bucket_ticks = 0
		bucket_pos = (bucket_pos + 1) % blood_buckets.size()
		blood_buckets[bucket_pos] = 0
		souls_buckets[bucket_pos] = 0
	left_ticks -= 1
	match state:
		IDLE:
			if left_ticks <= _announce_ticks():
				_announce()
		ANNOUNCED:
			if left_ticks <= 0:
				_demand()
		DEMANDED:
			if left_ticks <= 0:
				_miss()


func _on_currency(p: Dictionary) -> void:
	var d := int(p.get("delta", 0))
	if d <= 0 or blood_buckets.is_empty():
		return
	match str(p.get("currency", "")):
		"blood":
			blood_buckets[bucket_pos] += d
		"souls":
			souls_buckets[bucket_pos] += d


# --- rytm i kwota -----------------------------------------------------------------------------------------------

## Odstep miedzy Daninami (s) przy latach (Run.years_peak – najwyzsze w zyciu, jak skalowanie fal):
## every_s − every_step_s × floor(lata / every_step_years), nie mniej niz every_min_s.
func interval_s() -> float:
	var b := DB.balance
	var per := float(b.get_value("tribute.every_step_years", 0.0))
	var steps := floori(Run.years_peak / per) if per > 0.0 else 0
	return maxf(float(b.get_value("tribute.every_min_s", 0.0)),
		float(b.get_value("tribute.every_s", 0.0)) - float(b.get_value("tribute.every_step_s", 0.0)) * steps)


## Dochod w Krwi na sekunde: (Krew + Dusze / souls_ratio) z okna (krotszego na starcie – czas, ktory minal).
func income_per_s() -> float:
	var ratio := float(DB.balance.get_value("tribute.souls_ratio", 1.0))
	var sb := 0
	var ss := 0
	for i in blood_buckets.size():
		sb += blood_buckets[i]
		ss += souls_buckets[i]
	var elapsed := DB.balance.ticks_to_s(clock_ticks)
	var window := clampf(elapsed, 1.0, float(blood_buckets.size()))
	return (sb + (ss / ratio if ratio > 0.0 else 0.0)) / window


## Kwoty zadania teraz: {blood, souls} (zaokr. do 5, minima z balance.json) × tribute_amount_mult × dlug
## (debt_mult – domyslnie najblizsza pozycja kolejki debt; D256).
func quote(debt_mult: float = -1.0) -> Dictionary:
	var b := DB.balance
	var mult := (debt_mult if debt_mult >= 0.0 else next_debt_mult()) * amount_mult()
	var bl := maxi(int(b.get_value("tribute.min_blood", 0)),
		ResolveSystem.round_currency(income_per_s() * float(b.get_value("tribute.income_s", 0.0))))
	if not is_equal_approx(mult, 1.0):
		bl = ResolveSystem.round_currency(bl * mult)
	var so := maxi(int(b.get_value("tribute.min_souls", 0)),
		ResolveSystem.round_currency(bl * float(b.get_value("tribute.souls_ratio", 1.0))))
	return {"blood": bl, "souls": so}


# --- dlug (D256: Godzina na Kredyt, Dluga Noc) ------------------------------------------------------------------

## Stat tribute_amount_mult (perki, Kajdany; 1.0 bez efektow).
func amount_mult() -> float:
	return Run.effects.stat(&"tribute_amount_mult") if Run.effects != null else 1.0


## Mnoznik dlugu najblizszego zadania (1.0 = brak).
func next_debt_mult() -> float:
	return debt[0] if not debt.is_empty() else 1.0


func has_debt() -> bool:
	return not debt.is_empty()


## Efekt tribute_debt / sand_on_credit: nastepne `count` Danin × mult; dlugi na tych samych pozycjach sumuja
## odchylenia (+50% i +50% = ×2.0 – perki/00 §5.2). false = Danina wylaczona albo count <= 0.
func add_debt(count: int, mult: float, source: StringName) -> bool:
	if not enabled() or count <= 0:
		return false
	for i in count:
		if i < debt.size():
			debt[i] += mult - 1.0
		else:
			debt.append(mult)
	EventBus.emit(&"tribute_debt_added", {"source": String(source), "count": count, "mult": mult,
		"debt": debt.duplicate(), "debt_left": debt.size()})
	return true


func _announce_ticks() -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value("tribute.announce_s", 0.0)))


func _schedule() -> void:
	state = IDLE
	blood = 0
	souls = 0
	total_ticks = maxi(1, DB.balance.s_to_ticks(interval_s()))
	left_ticks = total_ticks


func _announce() -> void:
	state = ANNOUNCED
	var in_s := DB.balance.ticks_to_s(maxi(0, left_ticks))
	EventBus.emit(&"tribute_announced", {"n": demanded + 1, "in_s": in_s, "interval_s": DB.balance.ticks_to_s(total_ticks),
		"years": Run.years})
	if demon != null:
		# Feedback 14.11.2026: zapowiedz = zwykly czas kwestii (pisanie + ui.demon_hold_s), nie in_s – odliczanie
		# pokazuje plakietka Daniny w UI (run.tribute.next_s).
		var args := {"s": roundi(in_s)}
		var ttl := DemonSystem.type_s(KEY_SOON, args) + float(DB.balance.get_value("ui.demon_hold_s", 0.0))
		demon.say(DemonSystem.KIND_TRIBUTE, KEY_SOON, ttl, args, {"id": "pay_tribute"}, SOURCE)


func _demand() -> void:
	demand_debt_mult = 1.0
	if not debt.is_empty():
		demand_debt_mult = debt[0]
		debt.remove_at(0)
	var q := quote(demand_debt_mult)
	blood = int(q["blood"])
	souls = int(q["souls"])
	state = DEMANDED
	demanded += 1
	total_ticks = maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("tribute.decide_s", 0.0))))
	left_ticks = total_ticks
	var deadline := DB.balance.ticks_to_s(total_ticks)
	EventBus.emit(&"tribute_demanded", {"n": demanded, "blood": blood, "souls": souls, "deadline_s": deadline,
		"income_per_s": income_per_s(), "miss_streak": miss_streak, "can_blood": Run.blood >= blood,
		"can_souls": Run.souls >= souls, "debt_mult": demand_debt_mult, "debt_left": debt.size(),
		"amount_mult": amount_mult()})
	if demon != null:
		demon.withdraw_kind(DemonSystem.KIND_TRIBUTE)
		demon.say(DemonSystem.KIND_TRIBUTE, KEY_DEMAND, deadline, {"blood": blood, "souls": souls},
			{"id": "pay_tribute"}, SOURCE)


## {ok, why} dla akcji pay_tribute (overpay – D256 T3: limit Nadplat, cena × overpay_mult).
func can_pay(currency: StringName, overpay: bool = false) -> Dictionary:
	if state != DEMANDED or not CURRENCIES.has(currency):
		return {"ok": false, "why": WHY_NO_TRIBUTE}
	if overpay and overpaid >= overpay_limit():
		return {"ok": false, "why": WHY_LIMIT}
	if Run.currency_value(currency) < price(currency, overpay):
		return {"ok": false, "why": WHY_NO_CURRENCY}
	return {"ok": true, "why": &""}


func price(currency: StringName, overpay: bool = false) -> int:
	var base := blood if currency == &"blood" else (souls if currency == &"souls" else 0)
	if not overpay:
		return base
	return ResolveSystem.round_currency(base * float(DB.balance.get_value("tribute.overpay_mult", 1.0)))


## Params akcji pay_tribute: {currency} albo {currency, overpay: true} (D256).
static func action_params(currency: StringName, overpay: bool) -> Dictionary:
	return {"currency": String(currency), "overpay": true} if overpay else {"currency": String(currency)}


## Podglad akcji pay_tribute: lata, czas do konca okna, piasek Nadplaty, licznik i limit Nadplat.
func action_preview(overpay: bool) -> Dictionary:
	return {"years": float(DB.balance.get_value("tribute.paid_years", 0.0)),
		"deadline_s": DB.balance.ticks_to_s(maxi(0, left_ticks)), "sand_s": overpay_sand_s() if overpay else 0.0,
		"overpaid": overpaid, "overpay_limit": overpay_limit()}


func overpay_limit() -> int:
	return int(DB.balance.get_value("tribute.overpay_limit", 0))


func overpay_sand_s() -> float:
	return float(DB.balance.get_value("tribute.overpay_sand_s", 0.0))


## Zaplata (sprawdz can_pay): waluta, +paid_years lat (YearsSystem, zrodlo tribute), seria strat 0, nastroj +1.
## overpay (D256 T3): kwota × overpay_mult i +overpay_sand_s piasku (zrodlo tribute_overpay, poza limitem zabojstw).
func pay(currency: StringName, overpay: bool = false) -> Dictionary:
	var amount := price(currency, overpay)
	Run.spend(currency, amount, SOURCE)
	var sand_given := 0.0
	if overpay:
		overpaid += 1
		var before := Run.sand_ticks
		Hourglass.add_sand(DB.balance.s_to_ticks(overpay_sand_s()), SOURCE_OVERPAY)
		overpay_sand_ticks += Run.sand_ticks - before
		sand_given = DB.balance.ticks_to_s(Run.sand_ticks - before)
	paid += 1
	miss_streak = 0
	var delta := int(DB.balance.get_value("tribute.mood_paid", 0))
	mood += delta
	if currency == &"blood":
		paid_blood += amount
	else:
		paid_souls += amount
	var yrs := float(DB.balance.get_value("tribute.paid_years", 0.0))
	if Run.years_sys != null:
		Run.years_sys.add_years(yrs, SOURCE)
	var p := {"n": demanded, "currency": String(currency), "amount": amount, "years": yrs, "mood_delta": delta,
		"mood": mood, "left_s": DB.balance.ticks_to_s(maxi(0, left_ticks)), "paid": paid, "overpay": overpay,
		"sand_s": sand_given, "overpaid": overpaid, "debt_mult": demand_debt_mult}
	EventBus.emit(&"tribute_paid", p)
	_close(KEY_PAID)
	return p


## Kara za brak zaplaty biezacej Daniny (s): (miss_base_s + miss_step_s × (n − 1)) × miss_streak_mult od drugiej
## z rzedu, najwyzej miss_max_s (n = numer Daniny w zyciu; autor 14.11.2026). Seria liczona z biezacym brakiem.
func miss_penalty_s(streak: int = miss_streak) -> float:
	var b := DB.balance
	var s := float(b.get_value("tribute.miss_base_s", 0.0)) + float(b.get_value("tribute.miss_step_s", 0.0)) \
		* maxi(0, demanded - 1)
	if streak >= STREAK_FROM:
		s *= float(b.get_value("tribute.miss_streak_mult", 1.0))
	return minf(s, float(b.get_value("tribute.miss_max_s", s)))


func _miss() -> void:
	missed += 1
	miss_streak += 1
	var s := miss_penalty_s()
	var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(s), SOURCE,
		DB.balance.s_to_ticks(float(DB.balance.get_value("tribute.miss_floor_s", 0.0))))
	sand_lost_ticks += taken
	var delta := int(DB.balance.get_value("tribute.mood_missed", 0))
	mood += delta
	EventBus.emit(&"tribute_missed", {"n": demanded, "blood": blood, "souls": souls,
		"sand_lost": DB.balance.ticks_to_s(taken), "sand_requested_s": s, "streak": miss_streak, "mood_delta": delta,
		"mood": mood, "missed": missed})
	_close(KEY_MISSED)


func _close(key: String) -> void:
	if demon != null:
		demon.withdraw_kind(DemonSystem.KIND_TRIBUTE)
		demon.say(DemonSystem.KIND_EVENT, key, -1.0, {}, {}, SOURCE)
	_schedule()


# --- stan ------------------------------------------------------------------------------------------------------

## Snapshot run.tribute (API.md §4.12).
## Feedback 14.11.2026 (pkt E): stale pola licznika dla UI – next_in_s (do nastepnego zadania; 0 w trakcie
## zadania), cycle_s (odstep biezacego cyklu), progress (0–1 cyklu do zadania), announce_s, announced, demanded.
func to_json() -> Dictionary:
	var left := DB.balance.ticks_to_s(maxi(0, left_ticks))
	var cycle := DB.balance.ticks_to_s(total_ticks) if state != DEMANDED else interval_s()
	var next_in := left if state != DEMANDED else 0.0
	return {
		"next_in_s": next_in, "cycle_s": cycle,
		"progress": clampf(1.0 - next_in / cycle, 0.0, 1.0) if cycle > 0.0 else 0.0,
		"announce_s": float(DB.balance.get_value("tribute.announce_s", 0.0)),
		"announced": state == ANNOUNCED, "demanded": state == DEMANDED,
		"enabled": enabled(), "state": String(state), "left_s": left, "total_s": DB.balance.ticks_to_s(total_ticks),
		"next_s": left if state != DEMANDED else 0.0, "deadline_s": left if state == DEMANDED else 0.0,
		"blood": blood, "souls": souls, "quote": quote(), "income_per_s": income_per_s(),
		"interval_s": interval_s(), "n": demanded, "paid": paid, "missed": missed, "miss_streak": miss_streak,
		"mood": mood, "miss_s": miss_penalty_s(miss_streak + 1), "can_blood": bool(can_pay(&"blood")["ok"]),
		"can_souls": bool(can_pay(&"souls")["ok"]),
		# D256: dlug (pasek w HUD: „nastepne N Danin +X%”) i Nadplata (przycisk PAY ×2).
		"debt": debt.duplicate(), "debt_left": debt.size(), "debt_next_mult": next_debt_mult(),
		"debt_mult": demand_debt_mult if state == DEMANDED else next_debt_mult(),
		"amount_mult": amount_mult(),
		"overpay_mult": float(DB.balance.get_value("tribute.overpay_mult", 1.0)), "overpay_sand_s": overpay_sand_s(),
		"overpaid": overpaid, "overpay_limit": overpay_limit(),
		"overpay_blood": price(&"blood", true), "overpay_souls": price(&"souls", true),
		"can_overpay_blood": bool(can_pay(&"blood", true)["ok"]),
		"can_overpay_souls": bool(can_pay(&"souls", true)["ok"]),
	}


func settle(summary: Dictionary) -> void:
	summary["tribute_demanded"] = demanded
	summary["tribute_paid"] = paid
	summary["tribute_missed"] = missed
	summary["tribute_paid_blood"] = paid_blood
	summary["tribute_paid_souls"] = paid_souls
	summary["tribute_sand_lost_s"] = DB.balance.ticks_to_s(sand_lost_ticks)
	summary["tribute_overpaid"] = overpaid
	summary["tribute_overpay_sand_s"] = DB.balance.ticks_to_s(overpay_sand_ticks)
