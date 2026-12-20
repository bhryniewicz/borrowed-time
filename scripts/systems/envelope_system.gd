# Koperty i Karty Losu (M8; E1–E7, D8a–k, D106–D111): zakup (cena z wzrostem i modyfikatorami), losowanie kart
# (kubelki Koperta × rzadkosc × dobra/zla, wykluczenie kart poprzedniej Koperty tego rodzaju – D107, bez duplikatow),
# sesja otwierania (ekran envelope, bez pauzy, D237):
# odslanianie, Popielata 1 z 3 z klauzulami, Czarna w ciemno (Wax Seal),
# REROLL (Free Reroll, D110 reroll_context), TAKE (instant / Reka / Laska; tarcza Lak – D109; fallback_card),
# pelna Reka – wybor do spalenia; Drobny Druk: oferta demona 5:00 i co 10:00 czasu zycia, 0:20, SIGN / REFUSE.
# Losowanie wylacznie strumieniem Rng envelopes. Zawartosc i szanse NIE trafiaja do snapshotu przed odslonieciem
# (E2, D106) – sa w dzienniku (envelope_torn) dla Analityka. Liczby: balance.json → envelopes, cards; definicje
# data/envelopes/, data/fate_cards/. Kolejnosc ticku: Counter -> Envelope -> Schematic (oferta schematu ma
# pierwszenstwo w tej samej chwili – DD czeka fine_print_conflict_delay_s).
# Specyfikacja: docs/mechaniki/10_koperty_i_karty.md, API.md §2–4. Instancja: Run.envelopes.
class_name EnvelopeSystem
extends RefCounted

const STREAM: StringName = &"envelopes"
## Ekran sesji Koperty (screen_opened/closed) – bez pauzy piasku (D237).
const SCREEN: StringName = &"envelope"
const FINE_PRINT: StringName = &"fine_print"
const BLACK: StringName = &"black"
const SOURCE_PREFIX := "card:"
## Stany sesji otwierania. closed = Koperta lezy zamknieta na stole (v3, 09.11.2026) – akcja tear_envelope -> reveal.
const ST_CLOSED: StringName = &"closed"
const ST_REVEAL: StringName = &"reveal"
const ST_PICK: StringName = &"pick"
const ST_READY: StringName = &"ready"
const ST_SIGN: StringName = &"sign"
const ST_HAND_FULL: StringName = &"hand_full"
const PICK_ALL: StringName = &"all"
const PICK_ONE: StringName = &"one_of"
const PICK_BLIND: StringName = &"blind"
const PICK_DD: StringName = &"all_or_nothing"
const WHY_DISABLED: StringName = &"disabled_by_shackle"
const WHY_SESSION: StringName = &"envelope_open"
const WHY_NO_CURRENCY: StringName = &"no_currency"
const WHY_NO_SAND: StringName = &"no_sand"
const WHY_NO_FREE: StringName = &"no_free"
const WHY_NOT_SHOP: StringName = &"not_shop"
const CTX_BEFORE: StringName = &"before_reveal"
const CTX_AFTER: StringName = &"after_reveal"
const REASON_TAKEN: StringName = &"taken"
const REASON_REFUSED: StringName = &"refused"
## Stale techniczne: pieczecie 1–3 (Drobny Druk), procenty, dwa przejscia puli (bez/z kartami poprzedniej Koperty).
const SEALS_MAX := 3
const SEALS_MID := 2
const PCT := 100.0
const HALF := 0.5
const POOL_PASSES := 2
## Typy efektow, ktore dostaja zeton karty (EffectChip), gdy w danych go nie ma.
const CHIP_TYPES: Array[StringName] = [&"stat_mod", &"timed_stat_mod", &"sand_rate_mult_timed", &"machine_speed_timed",
	&"verdict_speed_timed", &"next_n_loot_mult", &"next_n_verdict_kills_blood_mult", &"next_trial_points",
	&"streak_freeze_timed", &"machine_stall_timed", &"delayed", &"set", &"shield_bad_card"]

var effects: EffectSystem
var demon: DemonSystem
## Platne zakupy w zyciu: id Koperty -> liczba (wzrost ceny; darmowe sie nie licza – ROBOCZE).
var bought: Dictionary = {}
## Wszystkie otwarte (z darmowymi i Drobnym Drukiem): id -> liczba (metryki).
var opened: Dictionary = {}
var free_used: int = 0
## Ostatnio kupiona Koperta (platna albo z Talii) – odczyt panelu Piwnicy v3 (CellarPanel).
var last_bought: StringName = &""
## Laski wziete w zyciu: id karty -> sztuki (D8b).
var blessings_taken: Dictionary = {}
var reroll_used: int = 0
var black_opened: int = 0
## D107: karty poprzedniej Koperty tego rodzaju (wykluczane przy losowaniu): id Koperty -> [id kart].
var recent: Dictionary = {}
## Sesja otwierania ({} = brak): {n, envelope, free, price, cards: [wpis], state, safe, rerolled}.
## Wpis karty: {uid, card, rarity, bad, revealed, chosen, burnt, clause, seals}.
var session: Dictionary = {}
## Karty na Reke czekajace na miejsce (pelna Reka przy TAKE): [wpis].
var pending_hand: Array[Dictionary] = []
## Drobny Druk: nastepny termin (tick czasu zycia), numer slotu, biezaca oferta {cards, until_tick, n, seals}.
var fp_next_tick: int = 0
var fp_slot: int = 0
var fp_offer: Dictionary = {}
var fp_stats: Dictionary = {"offered": 0, "signed": 0, "refused": 0, "expired": 0}
var cards_applied: Dictionary = {}
var shielded: int = 0
var sessions: int = 0
var _uid: int = 1


func _init(effect_system: EffectSystem, demon_system: DemonSystem) -> void:
	effects = effect_system
	demon = demon_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func start_life() -> void:
	fp_slot = 0
	fp_next_tick = DB.balance.s_to_ticks(float(DB.balance.get_value("envelopes.fine_print_first_s", 0.0)))


func tick(_ticks: int = 1) -> void:
	var now := Run.life_time_ticks
	if not fp_offer.is_empty() and now >= int(fp_offer["until_tick"]):
		_fp_close(&"expired")
	if fp_next_tick <= 0 or now < fp_next_tick or not fp_offer.is_empty() or not session.is_empty():
		return
	if effects.has_flag(&"envelopes_disabled"):
		_fp_schedule_next()
		return
	if Run.schematics != null and Run.schematics.offer_busy_or_due(0):
		fp_next_tick = now + maxi(1, DB.balance.s_to_ticks(
			float(DB.balance.get_value("envelopes.fine_print_conflict_delay_s", 0.0))))
		return
	_fp_schedule_next()
	make_fine_print_offer()


# --- definicje ---------------------------------------------------------------------------------------------------

static func env_def(id: StringName) -> EnvelopeDef:
	return DB.get_def(&"envelopes", id) as EnvelopeDef


static func card_def(id: StringName) -> FateCardDef:
	return DB.get_def(&"fate_cards", id) as FateCardDef


## Koperty sklepu (source shop) w kolejnosci zakladki.
static func shop_defs() -> Array[EnvelopeDef]:
	var out: Array[EnvelopeDef] = []
	for r: Resource in DB.all(&"envelopes"):
		var e := r as EnvelopeDef
		if e != null and e.source == &"shop":
			out.append(e)
	out.sort_custom(func(a: EnvelopeDef, b: EnvelopeDef) -> bool:
		return a.order < b.order or (a.order == b.order and String(a.id) < String(b.id)))
	return out


# --- cena ---------------------------------------------------------------------------------------------------------

## Cena bazowa n-tego zakupu (bez modyfikatorow): poprzednia × wzrost, zaokr. do price_round (polowki do parzystej).
static func base_price(e: EnvelopeDef, n: int) -> float:
	var p := e.price_base
	for i in n:
		p = _round_even(p * e.price_growth_mult, e.price_round) + e.price_growth_add
	return p


## Koszt nastepnego zakupu jako slownik kosztu akcji: {blood|souls: n, sand_s: s} (piasek = czas w cenie + Czarna).
## Modyfikatory na walucie: price_mult_all × envelope_price_mult (Lichwa) × envelope_price_blood_mult (tylko Krew).
func price(id: StringName) -> Dictionary:
	var e := env_def(id)
	if e == null or e.price_currency == &"none":
		return {}
	var base := base_price(e, int(bought.get(id, 0)))
	var mult := effects.stat(&"price_mult_all") * effects.stat(&"envelope_price_mult")
	if e.price_currency == &"blood":
		mult *= effects.stat(&"envelope_price_blood_mult")
	var amount := base if is_equal_approx(mult, 1.0) else _round_up(base * mult, e.price_round)
	var out := {}
	match e.price_currency:
		&"sand":
			out["sand_s"] = amount + e.price_time_s
		_:
			out[String(e.price_currency)] = int(amount)
			if e.price_time_s > 0.0:
				out["sand_s"] = e.price_time_s
	return out


## {ok, why}: disabled_by_shackle, envelope_open, not_shop, no_free, no_currency, no_sand.
func can_buy(id: StringName, free: bool = false) -> Dictionary:
	var e := env_def(id)
	if e == null or e.source != &"shop":
		return _no(WHY_NOT_SHOP)
	if effects.has_flag(&"envelopes_disabled"):
		return _no(WHY_DISABLED)
	if busy():
		return _no(WHY_SESSION)
	if free:
		if Run.free_envelopes <= 0 or not free_choices().has(String(id)):
			return _no(WHY_NO_FREE)
		return _ok()
	var cost := price(id)
	for c: String in ["blood", "souls"]:
		if Run.currency_value(StringName(c)) < int(cost.get(c, 0)):
			return _no(WHY_NO_CURRENCY)
	var margin := float(DB.balance.get_value("envelopes.sand_margin_s", 0.0))
	if float(cost.get("sand_s", 0.0)) > 0.0 \
			and Run.sand_ticks <= DB.balance.s_to_ticks(float(cost["sand_s"]) + margin):
		return _no(WHY_NO_SAND)
	return _ok()


static func free_choices() -> Array:
	return DB.balance.get_value("envelopes.free_envelope_choices", [])


## Sesja otwierania albo karty czekajace na Reke.
func busy() -> bool:
	return not session.is_empty()


## Zakup (sprawdz can_buy) -> pobranie, envelope_bought, sesja (pauza envelope), envelope_torn.
func buy(id: StringName, free: bool = false) -> Dictionary:
	var e := env_def(id)
	var cost := {} if free else price(id)
	if free:
		Run.free_envelopes -= 1
		free_used += 1
		if bool(DB.balance.get_value("envelopes.free_counts_for_growth", false)):
			bought[id] = int(bought.get(id, 0)) + 1
	else:
		for c: String in ["blood", "souls"]:
			if cost.has(c):
				Run.spend(StringName(c), int(cost[c]), StringName("envelope:%s" % id))
		if float(cost.get("sand_s", 0.0)) > 0.0:
			Hourglass.remove_sand(DB.balance.s_to_ticks(float(cost["sand_s"])), StringName("envelope:%s" % id))
		bought[id] = int(bought.get(id, 0)) + 1
		effects.consume(EffectSystem.ON_ENVELOPE_BUY, {"envelope": String(id)})
	opened[id] = int(opened.get(id, 0)) + 1
	last_bought = id
	var safe := false
	if e.id == BLACK:
		safe = black_opened == 0 and effects.has_flag(&"black_first_safe")
		black_opened += 1
	EventBus.emit(&"envelope_bought", {
		"envelope": String(id), "price": cost, "free": free, "n": int(opened[id]),
		"next_price": price(id), "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks), "wax_seal": safe,
	})
	_open_session(e, free, cost, _draw(e, safe), safe)
	return {"envelope": String(id), "price": cost, "free": free, "cards": session["cards"].size()}


# --- losowanie ----------------------------------------------------------------------------------------------------

## Karty Koperty: [wpis]. safe = Wax Seal (Czarna bez zlej).
func _draw(e: EnvelopeDef, safe: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var used: Dictionary = {}
	if e.pick == PICK_DD:
		var rg := _weighted(e.good_weights())
		var good := _pick_card(e, false, rg, used)
		if good != null:
			out.append(_entry(good, 0, rg))
		var seals := roll_seals()
		var rars: Array = e.seal_rarities.get(str(seals), e.seal_rarities.get(seals, []))
		var r := int(rars[Rng.randi_range(STREAM, 0, rars.size() - 1)]) if not rars.is_empty() else FateCardDef.RARITY_MIN
		var bad := _pick_card(e, true, r, used)
		if bad != null:
			out.append(_entry(bad, seals, r))
		return out
	if not e.outcomes.is_empty():
		for i in e.card_count:
			var oc := _outcome(e, safe)
			var ro := _weighted(EnvelopeDef.weights_of(oc["rarities"]))
			var c := _pick_card(e, bool(oc.get("bad", false)), ro, used)
			if c != null:
				out.append(_entry(c, 0, ro))
	else:
		var bad_left := e.max_bad
		for i in e.card_count:
			var is_bad := bad_left > 0 and not safe and e.bad_chance > 0.0 and Rng.roll(STREAM, e.bad_chance)
			if is_bad:
				bad_left -= 1
			var r2 := _weighted(e.bad_weights() if is_bad else e.good_weights())
			var c2 := _pick_card(e, is_bad, r2, used)
			if c2 != null:
				out.append(_entry(c2, 0, r2))
	# M9 hook: Kajdany Falszywe Koperty – +n zlych kart (Drobny Druk bez zmian).
	if not safe:
		for j in int(effects.stat(&"extra_bad_per_envelope")):
			var r3 := _weighted(e.bad_weights())
			var c3 := _pick_card(e, true, r3, used)
			if c3 != null:
				out.append(_entry(c3, 0, r3))
	if e.clause_chance > 0.0 and not e.clause_cards.is_empty():
		for w in out:
			var d := card_def(w["card"])
			if d.clause_ok and not bool(w["bad"]) and _clause_room(d) and Rng.roll(STREAM, e.clause_chance):
				w["clause"] = String(e.clause_cards[Rng.randi_range(STREAM, 0, e.clause_cards.size() - 1)])
	return out


## Wynik Czarnej (outcomes); Wax Seal – tylko wyniki bez zlej karty (wagi przeliczone).
func _outcome(e: EnvelopeDef, safe: bool) -> Dictionary:
	var items: Array = []
	var weights: Array = []
	for o in e.outcomes:
		if safe and bool(o.get("bad", false)):
			continue
		items.append(o)
		weights.append(float(o.get("weight", 0.0)))
	var picked: Variant = Rng.pick_weighted(STREAM, items, weights)
	return picked if picked is Dictionary else {"bad": false, "rarities": e.rarity_weights}


## Pieczecie zlej karty Drobnego Druku: p3 = seals3_base + seals3_unrest_pp/100 × etap Niepokoju (M9), reszta 1/2.
func roll_seals() -> int:
	var p3 := clampf(float(DB.balance.get_value("envelopes.seals3_base", 0.0))
		+ float(DB.balance.get_value("envelopes.seals3_unrest_pp", 0.0)) / PCT * unrest_stage(), 0.0, 1.0)
	var r := Rng.randf(STREAM)
	if r < p3:
		return SEALS_MAX
	return 1 if r < p3 + (1.0 - p3) * HALF else SEALS_MID


## Etap Niepokoju demona (M9: YearsSystem.unrest_stage 0–4).
func unrest_stage() -> int:
	return Run.years_sys.unrest_stage if Run.years_sys != null else 0


func _weighted(w: Dictionary) -> int:
	var keys: Array = w.keys()
	keys.sort()
	var weights: Array = []
	for k: Variant in keys:
		weights.append(w[k])
	var r: Variant = Rng.pick_weighted(STREAM, keys, weights)
	return int(r) if r != null else FateCardDef.RARITY_MIN


## Karta z kubelka (Koperta, rzadkosc r, dobra/zla); brak – najblizsza nizsza, potem wyzsza rzadkosc. Bez duplikatow
## w Kopercie; karty poprzedniej Koperty tego rodzaju tylko, gdy kubelek bez nich jest pusty (D107).
func _pick_card(e: EnvelopeDef, bad: bool, r: int, used: Dictionary) -> FateCardDef:
	var order: Array[int] = [r]
	for k in range(r - 1, FateCardDef.RARITY_MIN - 1, -1):
		order.append(k)
	for k2 in range(r + 1, FateCardDef.RARITY_MAX + 1):
		order.append(k2)
	var excl: Array = recent.get(e.id, []) if bool(DB.balance.get_value("envelopes.recent_exclusion", true)) else []
	var no_dup := bool(DB.balance.get_value("envelopes.no_duplicates_in_envelope", true))
	for pass_i in POOL_PASSES:
		for rr in order:
			var pool: Array[FateCardDef] = []
			for res: Resource in DB.all(&"fate_cards"):
				var c := res as FateCardDef
				if c == null or c.rarity != rr or c.is_bad != bad or not c.pool_tags.has(e.id):
					continue
				if (no_dup and used.has(c.id)) or not allowed(c):
					continue
				if pass_i == 0 and excl.has(String(c.id)):
					continue
				pool.append(c)
			if not pool.is_empty():
				var pick := pool[Rng.randi_range(STREAM, 0, pool.size() - 1)]
				used[pick.id] = true
				return pick
	push_warning("EnvelopeSystem: pusta pula %s (zla: %s, rz. %d) – brak karty" % [e.id, bad, r])
	return null


## Czy karta moze wypasc: limit w zyciu (Laski 2 – D8b) i wlasny limit statu (Cichy Piasek – D8c).
func allowed(c: FateCardDef) -> bool:
	var lim := c.life_limit()
	if lim > 0 and int(blessings_taken.get(c.id, 0)) >= lim:
		return false
	if c.cap_stat != &"" and effects.has_stat(c.cap_stat):
		var reg: Dictionary = effects.layer.defs.get(c.cap_stat, {})
		if reg.get("max", null) != null and effects.stat(c.cap_stat) >= float(reg["max"]) - ResolveSystem.EPS:
			return false
	return true


## Klauzula podwaja karte – tylko gdy zmiesci sie w limicie (Laska z 1 sztuka nie dostaje klauzuli – ROBOCZE).
func _clause_room(c: FateCardDef) -> bool:
	var lim := c.life_limit()
	return lim <= 0 or int(blessings_taken.get(c.id, 0)) + clause_mult() <= lim


static func clause_mult() -> int:
	return maxi(1, int(DB.balance.get_value("envelopes.clause_mult", 1)))


## rolled = wylosowana rzadkosc kubelka (przed zejsciem do sasiedniej, gdy kubelek pusty) – dziennik/metryki.
func _entry(c: FateCardDef, seals: int, rolled: int = 0) -> Dictionary:
	var uid := _uid
	_uid += 1
	return {"uid": uid, "card": c.id, "rarity": c.rarity, "bad": c.is_bad, "revealed": false, "chosen": false,
		"burnt": false, "clause": "", "seals": seals, "rolled": rolled if rolled > 0 else c.rarity}


# --- sesja ---------------------------------------------------------------------------------------------------------

func _open_session(e: EnvelopeDef, free: bool, cost: Dictionary, cards: Array[Dictionary], safe: bool) -> void:
	sessions += 1
	session = {"n": sessions, "envelope": e.id, "free": free, "price": cost, "cards": cards, "state": ST_REVEAL,
		"safe": safe, "rerolled": false, "pick": e.pick}
	if e.pick == PICK_DD:
		session["state"] = ST_SIGN
		if not cards.is_empty():
			(cards[0] as Dictionary)["revealed"] = true
	elif bool(DB.balance.get_value("envelopes.open_sealed", false)):
		# v3: zakupiona Koperta lezy zamknieta – karty juz wylosowane (ten sam moment co przed zmiana, Rng bez zmian),
		# rozerwanie = akcja tear_envelope (envelope_torn dopiero wtedy). Drobny Druk startuje bez tego (oferta).
		session["state"] = ST_CLOSED
	EventBus.emit(&"screen_opened", {"id": String(SCREEN), "machine": ""})
	if session["state"] == ST_CLOSED:
		EventBus.emit(&"envelope_placed", {"envelope": String(e.id), "pick": String(e.pick),
			"count": cards.size(), "free": free})
		return
	_emit_torn()
	if e.pick == PICK_DD and not cards.is_empty():
		_emit_revealed(0)


func _can_tear() -> bool:
	return session.get("state", &"") == ST_CLOSED


## CLICK TO TEAR IT OPEN: closed -> reveal, envelope_torn (karty bez zmian – wylosowane przy zakupie).
func tear() -> Dictionary:
	session["state"] = ST_REVEAL
	_emit_torn()
	return {"envelope": String(session["envelope"]), "count": (session["cards"] as Array).size()}


func _emit_torn() -> void:
	var e := env_def(session["envelope"])
	EventBus.emit(&"envelope_torn", {
		"envelope": String(e.id), "pick": String(e.pick), "count": (session["cards"] as Array).size(),
		"say_key": e.say_key, "wax_seal": bool(session["safe"]), "cards": _log_cards(),
	})


## Karty sesji z zawartoscia – tylko dziennik (Analityk), nie snapshot (E2).
func _log_cards() -> Array:
	var out: Array = []
	for w: Dictionary in session.get("cards", []):
		out.append({"uid": w["uid"], "card": String(w["card"]), "rarity": w["rarity"], "bad": w["bad"],
			"clause": w["clause"], "seals": w["seals"], "revealed": w["revealed"], "rolled": w["rolled"]})
	return out


func _card_at(index: int) -> Dictionary:
	var cards: Array = session.get("cards", [])
	return cards[index] if index >= 0 and index < cards.size() else {}


func can_reveal(index: int) -> bool:
	var w := _card_at(index)
	return not w.is_empty() and session["state"] == ST_REVEAL and not bool(w["revealed"])


func reveal(index: int) -> Dictionary:
	var w := _card_at(index)
	w["revealed"] = true
	_emit_revealed(index)
	_after_reveal()
	return _card_json(w)


func reveal_all() -> Array:
	var out: Array = []
	for i in (session["cards"] as Array).size():
		if can_reveal(i):
			var w := _card_at(i)
			w["revealed"] = true
			_emit_revealed(i)
			out.append(_card_json(w))
	_after_reveal()
	return out


func _emit_revealed(index: int) -> void:
	var w := _card_at(index)
	var d := card_def(w["card"])
	EventBus.emit(&"card_revealed", {
		"envelope": String(session["envelope"]), "index": index, "uid": w["uid"], "card": String(w["card"]),
		"rarity": w["rarity"], "is_bad": w["bad"], "kind": String(d.kind), "timing": String(d.timing),
		"clause": w["clause"], "seals": w["seals"],
	})


func _after_reveal() -> void:
	for w: Dictionary in session["cards"]:
		if not bool(w["revealed"]):
			return
	session["state"] = ST_PICK if session["pick"] == PICK_ONE else ST_READY


func can_pick(index: int) -> bool:
	return session.get("state", &"") == ST_PICK and not _card_at(index).is_empty()


## Popielata: wybrana karta zostaje, reszta plonie (card_burned {reason: not_picked}).
func pick(index: int) -> Dictionary:
	for i in (session["cards"] as Array).size():
		var w := _card_at(i)
		w["chosen"] = i == index
		if i != index:
			w["burnt"] = true
			_emit_burned(w, &"not_picked")
	var c := _card_at(index)
	EventBus.emit(&"card_picked", {"envelope": String(session["envelope"]), "index": index, "card": String(c["card"]),
		"rarity": c["rarity"], "clause": c["clause"],
		"options": (session["cards"] as Array).map(func(x: Dictionary) -> String: return String(x["card"]))})
	session["state"] = ST_READY
	return _card_json(c)


## REROLL (Free Reroll): ta sama Koperta losowana od nowa (karty znow zakryte), tylko przed wyborem w Popielatej
## i nie w Drobnym Druku. D110: reroll_context before_reveal / after_reveal.
func can_reroll() -> Dictionary:
	if session.is_empty() or session["pick"] == PICK_DD:
		return _no(&"no_session")
	if reroll_used >= int(effects.stat(&"envelope_reroll_uses")):
		return _no(&"no_reroll")
	if session["state"] == ST_CLOSED:
		return _no(&"closed")
	if not (session["state"] == ST_REVEAL or session["state"] == ST_PICK or session["state"] == ST_READY):
		return _no(&"taken")
	for w: Dictionary in session["cards"]:
		if bool(w["chosen"]):
			return _no(&"picked")
	return _ok()


func reroll() -> Dictionary:
	var revealed := 0
	for w: Dictionary in session["cards"]:
		if bool(w["revealed"]):
			revealed += 1
	var before := _log_cards()
	reroll_used += 1
	var e := env_def(session["envelope"])
	session["cards"] = _draw(e, bool(session["safe"]))
	session["state"] = ST_REVEAL
	session["rerolled"] = true
	var ctx := CTX_AFTER if revealed > 0 else CTX_BEFORE
	var p := {"envelope": String(e.id), "reroll_context": String(ctx), "revealed_before": revealed,
		"count": (session["cards"] as Array).size(), "uses_left": int(effects.stat(&"envelope_reroll_uses")) - reroll_used,
		"before": before, "after": _log_cards()}
	EventBus.emit(&"envelope_rerolled", p)
	return {"envelope": String(e.id), "reroll_context": String(ctx)}


## TAKE gotowy: wszystkie odsloniete (all/blind), wybrana (Popielata), podpisany (Drobny Druk).
func can_take() -> bool:
	return session.get("state", &"") == ST_READY


## TAKE: karty po kolei (Popielata – tylko wybrana): instant – efekty; hand – na Reke (pelna – czeka na wybor);
## life – Laska; klauzula – kara od razu; zla karta przy tarczy Lak – spalona (card_shielded).
func take() -> Dictionary:
	var e := env_def(session["envelope"])
	var taken: Array = []
	for w: Dictionary in session["cards"]:
		if bool(w["burnt"]) or (session["pick"] == PICK_ONE and not bool(w["chosen"])):
			continue
		taken.append(String(w["card"]))
		_take_card(w)
	EventBus.emit(&"envelope_taken", {"envelope": String(e.id), "cards": taken, "free": bool(session["free"]),
		"rerolled": bool(session["rerolled"]), "hand_pending": pending_hand.size()})
	if pending_hand.is_empty():
		_close(REASON_TAKEN)
	else:
		session["state"] = ST_HAND_FULL
		EventBus.emit(&"hand_full", {"pending": pending_hand.size(), "hand": Run.hand.cards.size(),
			"slots": Run.hand.slots()})
	return {"envelope": String(e.id), "cards": taken, "hand_pending": pending_hand.size()}


func _take_card(w: Dictionary) -> void:
	var d := card_def(w["card"])
	if d.is_bad and effects.stat(&"bad_card_shield") > 0.0:
		effects.consume(EffectSystem.ON_BAD_CARD, {})
		shielded += 1
		w["burnt"] = true
		EventBus.emit(&"card_shielded", {"card": String(d.id), "rarity": d.rarity, "uid": w["uid"]})
		return
	if d.is_hand():
		if not Run.hand.add(w):
			pending_hand.append(w)
		return
	var times := clause_mult() if str(w["clause"]) != "" else 1
	apply_card(d, times, &"take")
	if str(w["clause"]) != "":
		var cl := card_def(StringName(str(w["clause"])))
		if cl != null:
			apply_card(cl, 1, &"clause")


## Wykonuje efekty karty. times > 1 = klauzula (podwojny efekt – osobne zrodla, sumuja sie). Laski: zrodlo
## card:<id>#<n> (kazda sztuka osobno), reszta card:<id> (ta sama karta odswieza – E6). Zaden efekt nie zadzialal
## i jest fallback_card -> fallback (card_fallback). -> card_applied.
func apply_card(d: FateCardDef, times: int = 1, via: StringName = &"take") -> bool:
	var any := false
	for t in times:
		var src := StringName(SOURCE_PREFIX + String(d.id))
		if d.is_life():
			blessings_taken[d.id] = int(blessings_taken.get(d.id, 0)) + 1
			src = StringName("%s%s#%d" % [SOURCE_PREFIX, d.id, int(blessings_taken[d.id])])
		var chip_done := false
		for e: Dictionary in d.effects:
			var eff := e.duplicate(true)
			if not chip_done and not eff.has("chip") and CHIP_TYPES.has(StringName(str(eff.get("type", "")))):
				eff["chip"] = _chip(d)
				chip_done = true
			if effects.apply_effect(eff, src):
				any = true
	cards_applied[d.id] = int(cards_applied.get(d.id, 0)) + times
	EventBus.emit(&"card_applied", {"card": String(d.id), "kind": String(d.kind), "rarity": d.rarity,
		"timing": String(d.timing), "is_bad": d.is_bad, "times": times, "via": String(via), "ok": any,
		"count": int(blessings_taken.get(d.id, 0)) if d.is_life() else 0})
	if not any and d.fallback_card != &"":
		var fb := card_def(d.fallback_card)
		if fb != null and fb.fallback_card != d.id:
			EventBus.emit(&"card_fallback", {"card": String(d.id), "fallback": String(fb.id)})
			return apply_card(fb, 1, &"fallback")
	return any


func _chip(d: FateCardDef) -> Dictionary:
	return {"id": String(d.id), "label_key": d.name_key,
		"icon_id": String(d.chip_icon) if d.chip_icon != &"" else "chip_%s" % d.id,
		"kind": "bad" if d.is_bad else ("blessing" if d.is_life() else "good")}


## Pelna Reka: wybor karty do spalenia z rzedu [karty Reki…, nowe…]; index < rozmiar Reki = stara karta (nowa
## wchodzi na jej miejsce), inaczej nowa plonie. Bez zwrotu.
func discard_options() -> int:
	return Run.hand.cards.size() + pending_hand.size() if session.get("state", &"") == ST_HAND_FULL else 0


func discard_for_hand(index: int) -> Dictionary:
	var hand_n := Run.hand.cards.size()
	var burnt: Dictionary = {}
	if index < hand_n:
		burnt = Run.hand.remove_at(index)
		var w: Dictionary = pending_hand.pop_front()
		Run.hand.add(w)
	else:
		burnt = pending_hand[index - hand_n]
		pending_hand.remove_at(index - hand_n)
	_emit_burned(burnt, &"hand_full")
	if pending_hand.is_empty():
		_close(REASON_TAKEN)
	return {"burnt": String(burnt.get("card", "")), "pending": pending_hand.size()}


func _emit_burned(w: Dictionary, reason: StringName) -> void:
	EventBus.emit(&"card_burned", {"card": String(w.get("card", "")), "uid": int(w.get("uid", 0)),
		"rarity": int(w.get("rarity", 0)), "reason": String(reason)})


func _close(reason: StringName) -> void:
	var env: StringName = session["envelope"]
	var ids: Array = []
	for w: Dictionary in session["cards"]:
		ids.append(String(w["card"]))
	recent[env] = ids
	session = {}
	pending_hand.clear()
	EventBus.emit(&"screen_closed", {"id": String(SCREEN)})
	EventBus.emit(&"envelope_closed", {"envelope": String(env), "reason": String(reason)})


# --- Drobny Druk ---------------------------------------------------------------------------------------------------

func _fp_schedule_next() -> void:
	fp_slot += 1
	var every := DB.balance.s_to_ticks(float(DB.balance.get_value("envelopes.fine_print_every_s", 0.0)))
	var first := DB.balance.s_to_ticks(float(DB.balance.get_value("envelopes.fine_print_first_s", 0.0)))
	fp_next_tick = first + fp_slot * every if every > 0 else 0
	while every > 0 and fp_next_tick <= Run.life_time_ticks:
		fp_slot += 1
		fp_next_tick = first + fp_slot * every


## Oferta Drobnego Druku: karty wylosowane od razu (zla zakryta – widac pieczecie, D106), dymek-oferta demona
## z przyciskiem FINE PRINT (ttl fine_print_ttl_s czasu zycia) -> fine_print_offered.
func make_fine_print_offer() -> Dictionary:
	var e := env_def(FINE_PRINT)
	if e == null:
		return {}
	var cards := _draw(e, false)
	if cards.is_empty():
		return {}
	var ttl_s := float(DB.balance.get_value("envelopes.fine_print_ttl_s", 0.0))
	fp_stats["offered"] = int(fp_stats["offered"]) + 1
	var seals := int((cards.back() as Dictionary)["seals"])
	fp_offer = {"cards": cards, "until_tick": Run.life_time_ticks + DB.balance.s_to_ticks(ttl_s),
		"n": int(fp_stats["offered"]), "seals": seals}
	var lines := maxi(1, int(DB.balance.get_value("envelopes.fine_print_say_lines", 1)))
	var key := e.say_key if e.say_key != "" else "ENV_SAY_FINE_PRINT"
	if lines > 1:
		key = "%s_%d" % [key, 1 + (int(fp_stats["offered"]) - 1) % lines]
	if demon != null:
		demon.say(DemonSystem.KIND_OFFER, key, ttl_s, {}, {"id": "open_offer", "type": String(FINE_PRINT)})
	var p := {"n": fp_offer["n"], "seals": seals, "ttl_s": ttl_s, "say_key": key,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks), "cards": _log_list(cards)}
	EventBus.emit(&"fine_print_offered", p)
	return p


static func _log_list(cards: Array) -> Array:
	return cards.map(func(w: Dictionary) -> Dictionary:
		return {"card": String(w["card"]), "rarity": w["rarity"], "bad": w["bad"], "seals": w["seals"]})


func fine_print_active() -> bool:
	return not fp_offer.is_empty()


func fp_left_s() -> float:
	return DB.balance.ticks_to_s(maxi(0, int(fp_offer.get("until_tick", 0)) - Run.life_time_ticks)) \
		if fine_print_active() else 0.0


## Otwiera stol z oferta (pauza envelope): dobra odkryta, zla zakryta z pieczeciami.
func open_fine_print() -> Dictionary:
	var e := env_def(FINE_PRINT)
	var cards: Array[Dictionary] = []
	for w: Variant in fp_offer["cards"]:
		cards.append(w)
	var left := fp_left_s()
	fp_offer = {}
	if demon != null:
		demon.withdraw_offers(FINE_PRINT)
	opened[FINE_PRINT] = int(opened.get(FINE_PRINT, 0)) + 1
	_open_session(e, true, {}, cards, false)
	return {"envelope": String(FINE_PRINT), "left_s": left}


## SIGN: (otwiera stol, gdy trzeba) zla karta odslania sie, TAKE bierze obie.
func sign() -> Dictionary:
	if session.is_empty():
		open_fine_print()
	for i in (session["cards"] as Array).size():
		var w := _card_at(i)
		if not bool(w["revealed"]):
			w["revealed"] = true
			_emit_revealed(i)
	session["state"] = ST_READY
	fp_stats["signed"] = int(fp_stats["signed"]) + 1
	EventBus.emit(&"fine_print_signed", {"cards": _log_list(session["cards"]), "seals": _seals()})
	return {"signed": true}


## REFUSE: zadna karta; oferta/stol zamkniete.
func refuse() -> Dictionary:
	var seals := _seals() if not session.is_empty() else int(fp_offer.get("seals", 0))
	fp_stats["refused"] = int(fp_stats["refused"]) + 1
	EventBus.emit(&"fine_print_refused", {"seals": seals})
	if session.is_empty():
		_fp_close(&"")
	else:
		_close(REASON_REFUSED)
	return {"refused": true}


func _seals() -> int:
	for w: Dictionary in session.get("cards", []):
		if bool(w["bad"]):
			return int(w["seals"])
	return 0


func _fp_close(reason: StringName) -> void:
	var seals := int(fp_offer.get("seals", 0))
	fp_offer = {}
	if demon != null:
		demon.withdraw_offers(FINE_PRINT)
	if reason == &"expired":
		fp_stats["expired"] = int(fp_stats["expired"]) + 1
		EventBus.emit(&"fine_print_expired", {"seals": seals})


## Drobny Druk w toku: oferta czeka albo stol Drobnego Druku otwarty i niepodpisany.
func _fine_print_pending() -> bool:
	return fine_print_active() or session.get("state", &"") == ST_SIGN


# --- odczyty ------------------------------------------------------------------------------------------------------

## Karta w snapshot/UI (Q-151): zakryta – TYLKO {revealed: false, seals} (E2/D106 – bez id, rzadkosci, rodzaju);
## odkryta – definicja (id, rarity, is_bad, kind, timing, name_key, desc_key, desc_args), klauzula {key, args},
## chosen/burnt.
func _card_json(w: Dictionary) -> Dictionary:
	if not bool(w["revealed"]):
		return {"revealed": false, "seals": w["seals"]}
	var out := card_def(w["card"]).to_json()
	out["id"] = String(w["card"])
	out["revealed"] = true
	out["seals"] = w["seals"]
	out["chosen"] = w["chosen"]
	out["burnt"] = w["burnt"]
	out["clause"] = {}
	if str(w["clause"]) != "":
		var cl := card_def(StringName(str(w["clause"])))
		if cl != null:
			out["clause"] = {"id": String(cl.id), "key": cl.name_key, "desc_key": cl.desc_key,
				"args": TextFmt.args(cl.desc_args, cl)}
	return out


## Sesja stolu (Q-151): mode = pick Koperty, state = closed|reveal|pick|ready|sign|hand_full (szczegolowy stan
## logiki), phase = closed|torn|hand_full (closed – Koperta zamknieta, akcja tear_envelope; v3 09.11.2026),
## picked = indeks wybranej (−1).
func _session_json() -> Dictionary:
	if session.is_empty():
		return {}
	var cards: Array = []
	var picked := -1
	for i in (session["cards"] as Array).size():
		var w: Dictionary = session["cards"][i]
		var cj := _card_json(w)
		cj["index"] = i
		cards.append(cj)
		if bool(w["chosen"]):
			picked = i
	var pend: Array = []
	var in_hand: Array[Dictionary] = []
	if session["state"] == ST_HAND_FULL:
		in_hand = Run.hand.cards
	for w2 in in_hand:
		var hj := _card_json(_revealed_copy(w2))
		hj["new"] = false
		pend.append(hj)
	for w3 in pending_hand:
		var pj := _card_json(_revealed_copy(w3))
		pj["new"] = true
		pend.append(pj)
	var e := env_def(session["envelope"])
	return {"envelope": String(session["envelope"]), "mode": String(session["pick"]), "pick": String(session["pick"]),
		"state": String(session["state"]), "phase": _phase(),
		"free": session["free"], "price": session["price"], "cards": cards, "picked": picked,
		"reroll_left": maxi(0, int(effects.stat(&"envelope_reroll_uses")) - reroll_used),
		"say_key": e.say_key if e != null else "", "hand_pending": {"cards": pend},
		"rerolled": session["rerolled"], "can_reroll": bool(can_reroll()["ok"])}


func _phase() -> String:
	match session.get("state", &""):
		ST_HAND_FULL:
			return "hand_full"
		ST_CLOSED:
			return "closed"
	return "torn"


static func _revealed_copy(w: Dictionary) -> Dictionary:
	var c := w.duplicate()
	c["revealed"] = true
	return c


func to_json() -> Dictionary:
	var shop: Array = []
	for e in shop_defs():
		var cb := can_buy(e.id)
		shop.append({"envelope": String(e.id), "name_key": e.name_key, "icon_id": String(e.icon_id),
			"mode": String(e.pick), "cards": e.card_count,
			"art_id": String(e.art_id), "price": price(e.id), "bought": int(bought.get(e.id, 0)),
			"enabled": bool(cb["ok"]), "why": String(cb["why"]), "free_ok": free_choices().has(String(e.id))})
	var fp := {}
	if fine_print_active():
		var g: Dictionary = (fp_offer["cards"] as Array)[0]
		fp = {"left_s": fp_left_s(), "ttl_s": float(DB.balance.get_value("envelopes.fine_print_ttl_s", 0.0)),
			"seals": int(fp_offer["seals"]), "n": int(fp_offer["n"]), "good": card_def(g["card"]).to_json()}
	return {
		"shop": shop, "free": Run.free_envelopes, "reroll_left": maxi(0, int(effects.stat(&"envelope_reroll_uses"))
			- reroll_used), "session": _session_json(), "fine_print": fp,
		"fine_print_next_s": DB.balance.ticks_to_s(maxi(0, fp_next_tick - Run.life_time_ticks)) if fp_next_tick > 0
			else -1.0,
		"disabled": effects.has_flag(&"envelopes_disabled"), "blessings": _str_keys(blessings_taken),
		"shield": int(effects.stat(&"bad_card_shield")),
	}


func settle(summary: Dictionary) -> void:
	summary["envelopes_bought"] = _str_keys(bought)
	summary["envelopes_opened"] = _str_keys(opened)
	summary["free_envelopes_used"] = free_used
	summary["rerolls_used"] = reroll_used
	summary["cards_applied"] = _str_keys(cards_applied)
	summary["blessings"] = _str_keys(blessings_taken)
	summary["fine_print"] = fp_stats.duplicate()
	summary["cards_shielded"] = shielded


static func _str_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in d:
		out[String(k)] = d[k]
	return out


static func _round_even(v: float, step: int) -> float:
	if step <= 0:
		return v
	var q := v / step
	var f := floorf(q + ResolveSystem.EPS)
	var frac := q - f
	if absf(frac - HALF) < ResolveSystem.EPS:
		return (f if is_zero_approx(fmod(f, POOL_PASSES)) else f + 1.0) * step
	return roundf(q) * step


static func _round_up(v: float, step: int) -> float:
	if step <= 0:
		return v
	return floorf(v / step + 0.5 + ResolveSystem.EPS) * step


static func _ok() -> Dictionary:
	return {"ok": true, "why": &""}


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
