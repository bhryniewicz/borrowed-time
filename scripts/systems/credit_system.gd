# Godzina na kredyt (decyzja autora 22.12.2026): jedna oferta pozyczki piasku na cale zycie. Pojawia sie raz (piasek
# < credit.offer.sand_below_s, nie wczesniej niz po fali credit.offer.min_wave), wisi credit.offer.timer_s i znika.
# credit_open otwiera ekran credit_hour (pauza piasku &"credit" – timer oferty tez stoi), credit_take {term} spelnia od
# razu JEDEN z warunkow credit.terms i dodaje credit.sand_s, credit_close = rezygnacja. Kazde zamkniecie jest
# ostateczne.
# Aneks „Umorzenie kary” (26.12.2026): na otwartym ekranie, raz na oferte, credit_waiver_bet {term} – rzut moneta
# (coin_toss.gd, strumien credit, szansa credit.waiver.win_chance): demon = kara umorzona, kontroler = kara pobrana
# loss_mult razy. Zaklad
# tylko rozstrzyga; kare pobiera i ekran zamyka credit_take tego samego warunku (jedyna wtedy dostepna akcja kredytu).
# Zaklad jest dostepny zawsze. Gdy gracza nie stac na przegrana (zapas na loss_mult kar), lose_ends_run = true: po
# przegranej credit_take konczy zycie (end_life(credit_gamble), bez piasku i kary).
# waiver_state: none -> available -> won | lost | declined.
# Bez dlugu i bez wyboru kwoty. Stan: none -> offered -> open -> taken | gone. Liczby: balance.json -> credit (ROBOCZE).
# Zdarzenia: credit_offered, credit_taken, credit_expired, credit_declined, credit_waiver_offered,
# credit_waiver_resolved. Instancja: Run.credit, snapshot run.credit.
class_name CreditSystem
extends RefCounted

const Coin := preload("res://scripts/systems/coin_toss.gd")
const ST_NONE: StringName = &"none"
const ST_OFFERED: StringName = &"offered"
const ST_OPEN: StringName = &"open"
const ST_TAKEN: StringName = &"taken"
const ST_GONE: StringName = &"gone"
const KIND_BLOOD: StringName = &"blood"
const KIND_CRYSTAL: StringName = &"crystal"
const KIND_SHACKLE: StringName = &"shackle"
const KINDS: Array[StringName] = [KIND_BLOOD, KIND_CRYSTAL, KIND_SHACKLE]
## Rodzaj akcji GameAPI (boty ja widza, inaczej niz kind screen).
const KIND_ACTION: StringName = &"credit"
const SCREEN: StringName = &"credit_hour"
const SOURCE: StringName = &"credit"
const WHY_OFFER_GONE: StringName = &"offer_gone"
const WHY_ALREADY_TAKEN: StringName = &"already_taken"
const WHY_NO_CRYSTAL: StringName = &"no_crystal"
const LABEL_PREFIX := "UI_CREDIT_TERM_"
const STREAM: StringName = &"credit"
const ACTION_WAIVER: StringName = &"credit_waiver_bet"
const WV_NONE: StringName = &"none"
const WV_AVAILABLE: StringName = &"available"
const WV_WON: StringName = &"won"
const WV_LOST: StringName = &"lost"
const WV_DECLINED: StringName = &"declined"
const WHY_WAIVER_USED: StringName = &"waiver_used"
## Powod konca zycia: przegrany zaklad bez pokrycia kary (life_ended.reason, summary.reason; outcome failed).
const REASON_GAMBLE: StringName = &"credit_gamble"

var state: StringName = ST_NONE
var timer_ticks: int = 0
## Id spelnionego warunku ("" = pozyczki nie bylo).
var taken_term: String = ""
var waiver_state: StringName = WV_NONE
## Id warunku, o ktory zagrano ("" = bez zakladu).
var waiver_term: String = ""


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Poza pauza: czeka na warunki oferty albo odlicza timer.
func tick(_ticks: int = 1) -> void:
	if state == ST_NONE:
		if _should_offer():
			_offer()
	elif state == ST_OFFERED:
		timer_ticks -= 1
		if timer_ticks <= 0:
			timer_ticks = 0
			state = ST_GONE
			EventBus.emit(&"credit_expired", {"life_time_s": _life_s()})


func is_open() -> bool:
	return state == ST_OPEN


static func sand_s() -> float:
	return float(DB.balance.get_value("credit.sand_s", 0.0))


static func timer_total_s() -> float:
	return float(DB.balance.get_value("credit.offer.timer_s", 0.0))


static func terms() -> Array:
	return DB.balance.get_value("credit.terms", [])


static func waiver_chance() -> float:
	return float(DB.balance.get_value("credit.waiver.win_chance", 0.0))


## Ile razy pobierana jest kara po przegranym zakladzie.
static func waiver_loss_mult() -> int:
	return int(DB.balance.get_value("credit.waiver.loss_mult", 1))


func _should_offer() -> bool:
	if not PhaseSystem.time_allowed(SOURCE):
		return false  # petla pietra: czasu sie nie kupuje
	if terms().is_empty() or Run.chute == null or Run.chute.waves < int(DB.balance.get_value("credit.offer.min_wave", 0)):
		return false
	return Hourglass.sand_s() < float(DB.balance.get_value("credit.offer.sand_below_s", 0.0))


func _offer() -> void:
	state = ST_OFFERED
	timer_ticks = maxi(1, DB.balance.s_to_ticks(timer_total_s()))
	EventBus.emit(&"credit_offered", {"timer_s": timer_total_s(), "sand_s": Hourglass.sand_s(),
		"wave": Run.chute.waves, "life_time_s": _life_s()})


# --- warunki ------------------------------------------------------------------------------------------------------

func term(id: String) -> Dictionary:
	for t: Variant in terms():
		if str((t as Dictionary).get("id", "")) == id:
			return t
	return {}


## Krysztal do oddania: crystal_id z danych albo (puste) najtanszy w `stock` – najnizsza rzadkosc,
## remis – id. &"" = brak.
func _crystal_for(t: Dictionary, stock: Dictionary) -> StringName:
	var need := int(t.get("amount", 1))
	var fixed := StringName(str(t.get("crystal_id", "")))
	var best: CrystalDef = null
	for res: Resource in DB.all(&"crystals"):
		var d := res as CrystalDef
		if d == null or (fixed != &"" and d.id != fixed) or int(stock.get(d.id, 0)) < need:
			continue
		if best == null or d.rarity < best.rarity:
			best = d
	return best.id if best != null else &""


## Krysztaly oddawane przy karze pobranej `times` razy (kazda kara – najtanszy z tego, co zostalo); [] = nie starczy.
## Tylko zapas ogolny (krysztaly "tylko do Maszyn" nie sa waluta).
func _crystal_plan(t: Dictionary, times: int) -> Array[StringName]:
	var stock := Run.crystals.duplicate()
	var out: Array[StringName] = []
	for i in times:
		var c := _crystal_for(t, stock)
		if c == &"":
			return []
		stock[c] = int(stock[c]) - int(t.get("amount", 1))
		out.append(c)
	return out


## Powod, dla ktorego warunku nie da sie teraz spelnic `times` razy (&"" = da sie).
func term_why(t: Dictionary, times: int = 1) -> StringName:
	match StringName(str(t.get("kind", ""))):
		KIND_BLOOD:
			return &"" if Run.blood >= int(t.get("amount", 0)) * times else CounterSystem.WHY_NO_CURRENCY
		KIND_CRYSTAL:
			return &"" if not _crystal_plan(t, times).is_empty() else WHY_NO_CRYSTAL
		KIND_SHACKLE:
			var need := int(t.get("amount", 1)) * times
			return &"" if Run.years_sys.wearable().size() >= need else YearsSystem.WHY_NO_SHACKLE
	return CounterSystem.WHY_UNKNOWN


## Zaklad rozstrzygniety, kara jeszcze niepobrana albo juz pobrana.
func waiver_settled() -> bool:
	return waiver_state == WV_WON or waiver_state == WV_LOST


## Ile razy credit_take pobierze kare: 0 po umorzeniu, loss_mult po przegranej, inaczej raz.
func _penalty_times() -> int:
	if waiver_state == WV_WON:
		return 0
	return waiver_loss_mult() if waiver_state == WV_LOST else 1


## Powod blokady credit_take na otwartym ekranie: po zakladzie zostaje tylko warunek z zakladu (zawsze do wziecia).
func _take_why(t: Dictionary) -> StringName:
	if waiver_settled():
		return &"" if str(t.get("id", "")) == waiver_term else WHY_WAIVER_USED
	return term_why(t)


## Powod blokady zakladu na otwartym ekranie: juz zagrano. Brak pokrycia nie blokuje (lose_ends_run).
func _waiver_why() -> StringName:
	return WHY_WAIVER_USED if waiver_settled() else &""


## Przegrana zakladu o ten warunek konczy zycie: gracza nie stac na kare × loss_mult.
func lose_ends_run(t: Dictionary) -> bool:
	return term_why(t, waiver_loss_mult()) != &""


## Zaklad przegrany bez pokrycia: jedyna akcja (credit_take tego warunku) konczy zycie.
func run_lost() -> bool:
	return waiver_state == WV_LOST and lose_ends_run(term(waiver_term))


# --- akcje --------------------------------------------------------------------------------------------------------

## credit_open, credit_take i credit_waiver_bet per warunek, credit_close – zawsze na liscie, z powodem blokady.
func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var why_open := _closed_why(ST_OFFERED, GameAPI.WHY_NO_OFFER)
	if state == ST_OPEN:
		why_open = GameAPI.WHY_SCREEN_OPEN
	out.append(GameAPI._action(&"credit_open", KIND_ACTION, {}, {}, why_open == &"", why_open, "ACTION_CREDIT_OPEN"))
	var why_in := _closed_why(ST_OPEN, GameAPI.WHY_NO_SCREEN)
	for t: Variant in terms():
		var d: Dictionary = t
		var why := why_in if why_in != &"" else _take_why(d)
		var ends := why == &"" and run_lost()
		var cost := {} if ends else {str(d.get("kind", "")): int(d.get("amount", 0)) * _penalty_times()}
		var take := GameAPI._action(&"credit_take", KIND_ACTION, {"term": str(d.get("id", ""))}, cost, why == &"", why,
			"ACTION_CREDIT_TAKE")
		take["preview"] = {"ends_run": ends}
		out.append(take)
		out.append(_waiver_action(d, why_in))
	var why_close := WHY_WAIVER_USED if why_in == &"" and waiver_settled() else why_in
	out.append(GameAPI._action(&"credit_close", KIND_ACTION, {}, {}, why_close == &"", why_close, "ACTION_CREDIT_CLOSE"))
	return out


## credit_waiver_bet {term}; preview: szansa, obie kary liczbami i lose_ends_run.
func _waiver_action(t: Dictionary, why_in: StringName) -> Dictionary:
	var why := why_in if why_in != &"" else _waiver_why()
	var a := GameAPI._action(ACTION_WAIVER, KIND_ACTION, {"term": str(t.get("id", ""))}, {}, why == &"", why,
		"ACTION_CREDIT_WAIVER_BET")
	a["preview"] = {"kind": str(t.get("kind", "")), "chance": waiver_chance(), "win_amount": 0,
		"loss_amount": int(t.get("amount", 0)) * waiver_loss_mult(), "lose_ends_run": lose_ends_run(t)}
	return a


## &"" gdy stan = wanted; inaczej already_taken / offer_gone / other.
func _closed_why(wanted: StringName, other: StringName) -> StringName:
	if state == wanted:
		return &""
	if state == ST_TAKEN:
		return WHY_ALREADY_TAKEN
	return WHY_OFFER_GONE if state == ST_GONE else other


## Wykonuje akcje (GameAPI.decide sprawdzil enabled).
func decide(id: StringName, params: Dictionary) -> Dictionary:
	match id:
		&"credit_open":
			state = ST_OPEN
			Run.screens.append(SCREEN)
			Hourglass.push_pause(Hourglass.PAUSE_CREDIT)
			EventBus.emit(&"screen_opened", {"id": String(SCREEN), "machine": ""})
			waiver_state = WV_AVAILABLE
			EventBus.emit(&"credit_waiver_offered", {"chance": waiver_chance(), "loss_mult": waiver_loss_mult(),
				"life_time_s": _life_s()})
			return {"screen": String(SCREEN)}
		ACTION_WAIVER:
			return _bet_waiver(term(str(params["term"])))
		&"credit_take":
			return _take(term(str(params["term"])))
		&"credit_close":
			state = ST_GONE
			waiver_state = WV_DECLINED
			EventBus.emit(&"credit_declined", {"timer_s": DB.balance.ticks_to_s(timer_ticks), "life_time_s": _life_s()})
			_close_screen()
			return {"screen": String(SCREEN)}
	return {}


## Rzut o umorzenie kary `t` -> credit_waiver_resolved. Kara i piasek dopiero w credit_take.
func _bet_waiver(t: Dictionary) -> Dictionary:
	var coin := Coin.toss(STREAM, waiver_chance())
	var won: bool = coin["won"]
	waiver_state = WV_WON if won else WV_LOST
	waiver_term = str(t.get("id", ""))
	var out := {"term": waiver_term, "kind": str(t.get("kind", "")), "accepted": true, "won": won,
		"side": coin["side"],
		"state": String(waiver_state), "chance": waiver_chance(), "amount": int(t.get("amount", 0)),
		"penalty": int(t.get("amount", 0)) * _penalty_times(), "ends_run": run_lost(),
		"life_time_s": _life_s()}
	Coin.announce(Coin.PLACE_TERM, coin)
	EventBus.emit(&"credit_waiver_resolved", out.duplicate(true))
	return out


## Przegrana bez pokrycia: koniec zycia tym samym torem co brak piasku, tylko bez ratunku before_death. Pauze ekranu
## zdejmuje end_life; bez screen_closed, jak przy kazdym koncu zycia na otwartym ekranie.
func _lose_run() -> Dictionary:
	state = ST_GONE
	var out := {"term": waiver_term, "ends_run": true, "reason": String(REASON_GAMBLE)}
	GameAPI.end_life(REASON_GAMBLE)
	return out


func _take(t: Dictionary) -> Dictionary:
	if run_lost():
		return _lose_run()
	var kind := StringName(str(t.get("kind", "")))
	if not waiver_settled():
		waiver_state = WV_DECLINED
	var times := _penalty_times()
	var amount := int(t.get("amount", 0)) * times
	var out := {"term": str(t.get("id", "")), "kind": String(kind), "amount": amount, "crystal": "", "crystals": [],
		"shackles": [], "waiver": String(waiver_state), "sand_s": sand_s(), "life_time_s": _life_s()}
	state = ST_TAKEN
	taken_term = str(out["term"])
	match kind:
		KIND_BLOOD:
			Run.spend(&"blood", amount, SOURCE)
		KIND_CRYSTAL:
			for c in _crystal_plan(t, times):
				if out["crystal"] == "":
					out["crystal"] = String(c)
				for i in int(t.get("amount", 0)):
					(out["crystals"] as Array).append(String(c))
					Run.take_crystal_general(c, SOURCE)
		KIND_SHACKLE:
			for i in amount:
				(out["shackles"] as Array).append(String(Run.years_sys.wear_random(SOURCE)))
	Hourglass.add_sand(DB.balance.s_to_ticks(sand_s()), SOURCE)
	EventBus.emit(&"credit_taken", out.duplicate(true))
	_close_screen()
	return out


func _close_screen() -> void:
	Run.screens.erase(SCREEN)
	release()
	EventBus.emit(&"screen_closed", {"id": String(SCREEN)})


## Zdejmuje pauze ekranu (zamkniecie, koniec zycia przy otwartym ekranie – GameAPI.end_life).
func release() -> void:
	if Hourglass.is_paused_by(Hourglass.PAUSE_CREDIT):
		Hourglass.pop_pause(Hourglass.PAUSE_CREDIT)


# --- odczyt -------------------------------------------------------------------------------------------------------

## snapshot.run.credit: terms[].ok / why = czy warunek da sie spelnic teraz (niezaleznie od stanu oferty);
## terms[].waiver = zaklad o ten warunek: ok / why, kara po przegranej (label_key + label_args) i lose_ends_run
## (nie stac na nia – przegrana konczy zycie). waiver.ends_run = zaklad juz przegrany bez pokrycia.
func to_json() -> Dictionary:
	var list: Array = []
	for t: Variant in terms():
		var d: Dictionary = t
		var why := term_why(d)
		var kind := str(d.get("kind", ""))
		var amount := int(d.get("amount", 0))
		var row := {"id": str(d.get("id", "")), "kind": kind, "amount": amount,
			"label_key": LABEL_PREFIX + kind.to_upper(), "label_args": {"n": amount}, "ok": why == &"", "why": _why_json(why),
			"waiver": _term_waiver_json(d, kind, amount)}
		if StringName(kind) == KIND_CRYSTAL:
			row["crystal"] = String(_crystal_for(d, Run.crystals))
		list.append(row)
	return {"state": String(state), "timer_s": DB.balance.ticks_to_s(timer_ticks), "timer_total_s": timer_total_s(),
		"sand_s": sand_s(), "terms": list, "taken_term": taken_term, "waiver": {"state": String(waiver_state),
			"term": waiver_term, "chance": waiver_chance(), "loss_mult": waiver_loss_mult(), "ends_run": run_lost(),
			"side": Coin.side_of(waiver_state == WV_WON) if waiver_settled() else Coin.SIDE_NONE}}


static func _why_json(why: StringName) -> Dictionary:
	return {"key": "WHY_" + String(why).to_upper() if why != &"" else "", "args": {}}


func _term_waiver_json(t: Dictionary, kind: String, amount: int) -> Dictionary:
	var why := _waiver_why()
	return {"ok": why == &"", "why": _why_json(why), "loss_amount": amount * waiver_loss_mult(),
		"label_key": LABEL_PREFIX + kind.to_upper(), "label_args": {"n": amount * waiver_loss_mult()},
		"lose_ends_run": lose_ends_run(t)}


## Bledy sekcji credit (DB.validate).
static func validate(keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for t: Variant in terms():
		if not t is Dictionary:
			out.append("balance.json credit.terms: wpis nie jest obiektem")
			continue
		var d: Dictionary = t
		var id := str(d.get("id", ""))
		var kind := str(d.get("kind", ""))
		if id == "" or seen.has(id):
			out.append("balance.json credit.terms: puste albo zdublowane id '%s'" % id)
		seen[id] = true
		if not KINDS.has(StringName(kind)):
			out.append("balance.json credit.terms '%s': nieznany kind '%s'" % [id, kind])
		elif not keys.has(LABEL_PREFIX + kind.to_upper()):
			out.append("balance.json credit.terms '%s': brak klucza %s w strings.csv" % [id, LABEL_PREFIX + kind.to_upper()])
		if int(d.get("amount", 0)) <= 0:
			out.append("balance.json credit.terms '%s': amount musi byc > 0" % id)
		var cid := str(d.get("crystal_id", ""))
		if cid != "" and DB.crystal(StringName(cid)) == null:
			out.append("balance.json credit.terms '%s': brak krysztalu '%s'" % [id, cid])
	if sand_s() <= 0.0 or timer_total_s() <= 0.0:
		out.append("balance.json credit: sand_s i offer.timer_s musza byc > 0")
	if waiver_chance() <= 0.0 or waiver_chance() >= 1.0 or waiver_loss_mult() <= 1:
		out.append("balance.json credit.waiver: win_chance w (0, 1), loss_mult > 1")
	return out


func _life_s() -> float:
	return DB.balance.ticks_to_s(Run.life_time_ticks)
