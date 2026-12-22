# Godzina na kredyt (decyzja autora 22.12.2026): jedna oferta pozyczki piasku na cale zycie. Pojawia sie raz (piasek
# < credit.offer.sand_below_s, nie wczesniej niz po fali credit.offer.min_wave), wisi credit.offer.timer_s i znika.
# credit_open otwiera ekran credit_hour (pauza piasku &"credit" – timer oferty tez stoi), credit_take {term} spelnia od
# razu JEDEN z warunkow credit.terms i dodaje credit.sand_s, credit_close = rezygnacja. Kazde zamkniecie jest
# ostateczne.
# Bez dlugu i bez wyboru kwoty. Stan: none -> offered -> open -> taken | gone. Liczby: balance.json -> credit (ROBOCZE).
# Zdarzenia: credit_offered, credit_taken, credit_expired, credit_declined. Instancja: Run.credit, snapshot run.credit.
class_name CreditSystem
extends RefCounted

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

var state: StringName = ST_NONE
var timer_ticks: int = 0
## Id spelnionego warunku ("" = pozyczki nie bylo).
var taken_term: String = ""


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


func _should_offer() -> bool:
	if terms().is_empty() or Run.chute == null or Run.chute.waves < int(DB.balance.get_value("credit.offer.min_wave", 0)):
		return false
	if Run.envelopes != null and Run.envelopes.busy():
		return false  # stol Koperty zaslania Piwnice – oferta poczeka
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


## Krysztal do oddania: crystal_id z danych albo (puste) najtanszy posiadany – najnizsza rzadkosc, remis – id. Tylko
## zapas ogolny (krysztaly "tylko do Maszyn" nie sa waluta). &"" = brak.
func _crystal_for(t: Dictionary) -> StringName:
	var need := int(t.get("amount", 1))
	var fixed := StringName(str(t.get("crystal_id", "")))
	var best: CrystalDef = null
	for res: Resource in DB.all(&"crystals"):
		var d := res as CrystalDef
		if d == null or (fixed != &"" and d.id != fixed) or int(Run.crystals.get(d.id, 0)) < need:
			continue
		if best == null or d.rarity < best.rarity:
			best = d
	return best.id if best != null else &""


## Powod, dla ktorego warunku nie da sie teraz spelnic (&"" = da sie).
func term_why(t: Dictionary) -> StringName:
	match StringName(str(t.get("kind", ""))):
		KIND_BLOOD:
			return &"" if Run.blood >= int(t.get("amount", 0)) else CounterSystem.WHY_NO_CURRENCY
		KIND_CRYSTAL:
			return &"" if _crystal_for(t) != &"" else WHY_NO_CRYSTAL
		KIND_SHACKLE:
			return &"" if Run.years_sys.wearable().size() >= int(t.get("amount", 1)) else YearsSystem.WHY_NO_SHACKLE
	return CounterSystem.WHY_UNKNOWN


# --- akcje --------------------------------------------------------------------------------------------------------

## credit_open, credit_take per warunek, credit_close – zawsze na liscie, z powodem blokady.
func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var why_open := _closed_why(ST_OFFERED, GameAPI.WHY_NO_OFFER)
	if state == ST_OPEN:
		why_open = GameAPI.WHY_SCREEN_OPEN
	out.append(GameAPI._action(&"credit_open", KIND_ACTION, {}, {}, why_open == &"", why_open, "ACTION_CREDIT_OPEN"))
	var why_in := _closed_why(ST_OPEN, GameAPI.WHY_NO_SCREEN)
	for t: Variant in terms():
		var d: Dictionary = t
		var why := why_in if why_in != &"" else term_why(d)
		out.append(GameAPI._action(&"credit_take", KIND_ACTION, {"term": str(d.get("id", ""))},
			{str(d.get("kind", "")): int(d.get("amount", 0))}, why == &"", why, "ACTION_CREDIT_TAKE"))
	out.append(GameAPI._action(&"credit_close", KIND_ACTION, {}, {}, why_in == &"", why_in, "ACTION_CREDIT_CLOSE"))
	return out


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
			return {"screen": String(SCREEN)}
		&"credit_take":
			return _take(term(str(params["term"])))
		&"credit_close":
			state = ST_GONE
			EventBus.emit(&"credit_declined", {"timer_s": DB.balance.ticks_to_s(timer_ticks), "life_time_s": _life_s()})
			_close_screen()
			return {"screen": String(SCREEN)}
	return {}


func _take(t: Dictionary) -> Dictionary:
	var kind := StringName(str(t.get("kind", "")))
	var amount := int(t.get("amount", 0))
	var out := {"term": str(t.get("id", "")), "kind": String(kind), "amount": amount, "crystal": "", "shackles": [],
		"sand_s": sand_s(), "life_time_s": _life_s()}
	state = ST_TAKEN
	taken_term = str(out["term"])
	match kind:
		KIND_BLOOD:
			Run.spend(&"blood", amount, SOURCE)
		KIND_CRYSTAL:
			var c := _crystal_for(t)
			out["crystal"] = String(c)
			for i in amount:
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

## snapshot.run.credit: terms[].ok / why = czy warunek da sie spelnic teraz (niezaleznie od stanu oferty).
func to_json() -> Dictionary:
	var list: Array = []
	for t: Variant in terms():
		var d: Dictionary = t
		var why := term_why(d)
		var kind := str(d.get("kind", ""))
		var amount := int(d.get("amount", 0))
		var row := {"id": str(d.get("id", "")), "kind": kind, "amount": amount,
			"label_key": LABEL_PREFIX + kind.to_upper(), "label_args": {"n": amount}, "ok": why == &"",
			"why": {"key": "WHY_" + String(why).to_upper(), "args": {}} if why != &"" else {"key": "", "args": {}}}
		if StringName(kind) == KIND_CRYSTAL:
			row["crystal"] = String(_crystal_for(d))
		list.append(row)
	return {"state": String(state), "timer_s": DB.balance.ticks_to_s(timer_ticks), "timer_total_s": timer_total_s(),
		"sand_s": sand_s(), "terms": list, "taken_term": taken_term}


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
	return out


func _life_s() -> float:
	return DB.balance.ticks_to_s(Run.life_time_ticks)
