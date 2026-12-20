# Stol kreslarski (M5, mechaniki/09): drzewko schematow resetowane co zycie, cele (D5b), zakup (S4), oferta demona
# (S3, D4). Schemat tylko odblokowuje Maszyne – kazda sztuka platna kosztem budowy (D15).
# Stany wezla: bought / available / goal / locked / legendary_locked (liczone tutaj, UI tylko czyta).
# Liczniki celow: victim_died / victim_spared (rodzina Maszyny, kazda ofiara Serii osobno, takze „nic”),
# Trofeum/Ocalony z Maszyny rodziny (trophy_dropped / survivor_appeared). Oferta: czas zycia (stoi w pauzie),
# strumien Rng "offers". Liczby: balance.json → schematics, definicje data/schematics/*.tres. Instancja: Run.schematics.
class_name SchematicSystem
extends RefCounted

const STATE_BOUGHT: StringName = &"bought"
const STATE_AVAILABLE: StringName = &"available"
const STATE_GOAL: StringName = &"goal"
const STATE_LOCKED: StringName = &"locked"
const STATE_LEGENDARY: StringName = &"legendary_locked"
const STATE_UNKNOWN: StringName = &"unknown"
const WHY_UNKNOWN: StringName = &"unknown"
const WHY_LEGENDARY: StringName = &"legendary"
const WHY_BOUGHT: StringName = &"bought"
const WHY_LOCKED: StringName = &"locked"
const WHY_GOAL: StringName = &"goal"
const WHY_NO_SCRAP: StringName = &"no_scrap"
const WHY_NO_BLOOD: StringName = &"no_blood"
const WHY_NO_SOULS: StringName = &"no_souls"
const WHY_NO_CRYSTAL: StringName = &"no_crystal"
const WHY_NO_SAND: StringName = &"no_sand"
const WHY_BAD_CRYSTALS: StringName = &"bad_crystals"
const WHY_NO_OFFER: StringName = &"no_offer"
const WHY_NOT_OFFERED: StringName = &"not_offered"
const SOURCE_START: StringName = &"start"
const SOURCE_BUY: StringName = &"buy"
const SOURCE_OFFER: StringName = &"offer"
const SOURCE_PROGRESS: StringName = &"progress"
const SOURCE_DEBUG: StringName = &"debug"
## Akcja „obejrzane” (zakladka Maszyn: nowe schematy podswietlone, dopoki gracz ich nie obejrzy).
const ACTION_MARK_SEEN: StringName = &"schematics_mark_seen"
const WHY_NONE_NEW: StringName = &"none_new"
const OFFERS_STREAM: StringName = &"offers"
const FAMILIES: Array[StringName] = [&"verdict", &"penance", &"trial"]
## Proba placi po polowie Krwi i Dusz (mechaniki/09 §2.4) – stala techniczna podzialu.
const TRIAL_SPLIT := 0.5
## Tiery (stale techniczne ksztaltu drzewka – S1, D4).
const TIER_II := 2
const TIER_III := 3

var effects: EffectSystem
var demon: DemonSystem
var bought: Array[StringName] = []
## id -> life_time_ticks zakupu.
var bought_at: Dictionary = {}
## id -> zrodlo (start / buy / offer / debug).
var bought_source: Dictionary = {}
## Schematy zdobyte w zyciu (kazda droga poza Maszyna startowa), jeszcze nieobejrzane – kolejnosc zdobycia.
## Zapis zycia bez pola (stary) = pusta lista = wszystko obejrzane.
var new_ids: Array[StringName] = []
## rodzina -> {victims, loot}
var progress: Dictionary = {}
## id -> zrodlo pominiecia celu (offer, perk:<id>).
var goal_override: Dictionary = {}
## id -> true: schematic_goal_met juz wyemitowane w tym zyciu.
var goal_met_seen: Dictionary = {}
## Aktywna oferta: {ids: Array[String], until_tick: int} (pusta = brak).
var offer: Dictionary = {}
var next_offer_tick: int = 0
var offers_shown: int = 0
var offers_picked: int = 0
var picked: Array[String] = []
## M9: rerolle oferty w zyciu (cena w latach rosnie – schematics.reroll_years + reroll_growth × uzycia).
var rerolls: int = 0
var _connections: Array[Dictionary] = []


func _init(effect_system: EffectSystem, demon_system: DemonSystem) -> void:
	effects = effect_system
	demon = demon_system
	_listen(&"victim_died", _on_processed)
	_listen(&"victim_spared", _on_processed)
	_listen(&"trophy_dropped", _on_loot)
	_listen(&"survivor_appeared", _on_loot)
	_reset_progress()


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


## Start zycia (Run.start_floor, przed budowa Maszyny startowej): kupiona tylko Maszyna startowa postaci (S1;
## M11 §7 p. 3, Q-211: CharacterSystem.start_machine(Run.character), brak – machines.start_machine);
## Remembered Drawing (efekt schematic_goal_met) – cel tier II rodziny spelniony; Torn Corner (stat
## schematic_goal_tier2_progress_add) – licznik rodziny z Meta.last_life_top_family; pierwsza oferta za offer_first_s.
func start_life() -> void:
	bought = []
	bought_at = {}
	bought_source = {}
	new_ids = []
	goal_override = {}
	goal_met_seen = {}
	offer = {}
	offers_shown = 0
	offers_picked = 0
	picked = []
	rerolls = 0
	_reset_progress()
	var start_id := start_machine_id()
	if def_of(start_id) != null:
		_grant(start_id, SOURCE_START, {}, [])
	for g: Dictionary in effects.schematic_goals:
		var fam := StringName(str(g.get("family", "")))
		if not FAMILIES.has(fam):
			fam = perk_family_choice(StringName(String(g.get("source", "")).trim_prefix("perk:")))
		for d in all_defs():
			if d.family == fam and d.tier == int(g.get("tier", 0)) and not d.legendary:
				goal_override[d.id] = String(g.get("source", ""))
	var add := int(effects.stat(&"schematic_goal_tier2_progress_add"))
	if add > 0 and FAMILIES.has(Meta.last_life_top_family):
		(progress[Meta.last_life_top_family] as Dictionary)["victims"] = add
	for fam2 in FAMILIES:
		_check_goals(fam2)
	next_offer_tick = DB.balance.s_to_ticks(float(DB.balance.get_value("schematics.offer_first_s", 0.0)))


## Maszyna (i schemat) startowa biezacej postaci (Run.character; Q-211).
static func start_machine_id() -> StringName:
	return CharacterSystem.start_machine(Run.character)


## Rodzina wybrana dla perka z wyborem (Meta.perk_choices); brak wyboru = rodzina Maszyny startowej postaci
## (M5 §7 ROBOCZE; M11 Q-211).
static func perk_family_choice(perk: StringName) -> StringName:
	var c := StringName(str(Meta.perk_choices.get(String(perk), "")))
	if FAMILIES.has(c):
		return c
	var start := DB.machine(start_machine_id()) as MachineDef
	return start.family if start != null else FAMILIES[0]


func tick(_ticks: int = 1) -> void:
	var now := Run.life_time_ticks
	if not offer.is_empty() and now >= int(offer["until_tick"]):
		_close_offer(&"schematic_offer_expired")
	if next_offer_tick > 0 and now >= next_offer_tick:
		# M8: oferta Drobnego Druku trwa – schemat czeka na jej koniec (z pelnym ttl; kamien §2 ROBOCZE).
		if Run.envelopes != null and Run.envelopes.fine_print_active():
			return
		var every := DB.balance.s_to_ticks(float(DB.balance.get_value("schematics.offer_every_s", 0.0)))
		next_offer_tick = now + every if every > 0 else 0
		if offer.is_empty():
			make_offer()


# --- definicje i stan -----------------------------------------------------------------------------------------

static func all_defs() -> Array[SchematicDef]:
	var out: Array[SchematicDef] = []
	for r: Resource in DB.all(&"schematics"):
		if r is SchematicDef:
			out.append(r)
	return out


static func def_of(id: StringName) -> SchematicDef:
	return DB.get_def(&"schematics", id) as SchematicDef


func is_bought(id: StringName) -> bool:
	return bought.has(id)


func prereq_ok(d: SchematicDef) -> bool:
	if d.requires.is_empty():
		return true
	var n := 0
	for r in d.requires:
		if bought.has(r):
			n += 1
	return n >= (d.requires_any if d.requires_any > 0 else d.requires.size())


## {victims, victims_need, loot, loot_need, met, override}
func goal_info(d: SchematicDef) -> Dictionary:
	var p: Dictionary = progress.get(d.family, {"victims": 0, "loot": 0})
	var kind := d.goal_kind()
	var need_v := 0
	var need_l := 0
	if kind == &"family_victims" or kind == &"family_victims_plus_loot":
		need_v = int(DB.balance.resolve_num(d.goal.get("victims", 0)))
	if kind == &"family_victims_plus_loot":
		need_l = int(DB.balance.resolve_num(d.goal.get("loot", 0)))
	var met := false
	match kind:
		&"none":
			met = true
		&"family_victims", &"family_victims_plus_loot":
			met = int(p["victims"]) >= need_v and int(p["loot"]) >= need_l
	var ov := String(goal_override.get(d.id, ""))
	return {
		"kind": String(kind), "family": String(d.family), "victims": int(p["victims"]), "victims_need": need_v,
		"loot": int(p["loot"]), "loot_need": need_l, "met": met or (ov != "" and kind != &"not_in_mvp"),
		"override": ov,
	}


func goal_met(id: StringName) -> bool:
	var d := def_of(id)
	return d != null and bool(goal_info(d)["met"])


func state(id: StringName) -> StringName:
	var d := def_of(id)
	if d == null:
		return STATE_UNKNOWN
	if d.legendary:
		return STATE_LEGENDARY
	if bought.has(id):
		return STATE_BOUGHT
	if not prereq_ok(d):
		return STATE_LOCKED
	if d.tier == 1 or goal_met(id):
		return STATE_AVAILABLE
	return STATE_GOAL


## Cena odblokowania po statach: waluty × schematic_cost_currency_mult × build_cost_mult_<rodzina> (postac),
## zaokraglone do 5; piasek × schematic_sand_mult (Warsztat ×0.85 – P-036); Zlom i krysztaly bez zmian.
## {blood, souls, sand_s, scrap, crystals} – to samo pokazuje UI (koszt akcji buy_schematic, node_json.price).
func price(id: StringName) -> Dictionary:
	var d := def_of(id)
	var out := {"blood": 0, "souls": 0, "sand_s": 0.0, "scrap": 0, "crystals": 0}
	if d == null or d.legendary:
		return out
	var cur := DB.balance.resolve_num(d.cost.get("currency", 0))
	var other := DB.balance.resolve_num(d.cost.get("other_pct", 0))
	var mult := effects.stat(&"schematic_cost_currency_mult") \
		* effects.stat(StringName("build_cost_mult_%s" % d.family)) * effects.stat(&"price_mult_all")
	match d.family:
		&"verdict":
			out["blood"] = ResolveSystem.round_currency(cur * mult)
			out["souls"] = ResolveSystem.round_currency(cur * other * mult)
		&"penance":
			out["souls"] = ResolveSystem.round_currency(cur * mult)
			out["blood"] = ResolveSystem.round_currency(cur * other * mult)
		&"trial":
			out["blood"] = ResolveSystem.round_currency(cur * TRIAL_SPLIT * mult)
			out["souls"] = out["blood"]
	out["sand_s"] = DB.balance.resolve_num(d.cost.get("sand_s", 0)) * effects.stat(&"schematic_sand_mult")
	out["scrap"] = int(DB.balance.resolve_num(d.cost.get("scrap", 0)))
	out["crystals"] = int(DB.balance.resolve_num(d.cost.get("crystals", 0)))
	return out


## Krysztaly z zapasu ogolnego (nie machines_only – S4) liczone do ceny.
static func crystal_stock() -> int:
	var n := 0
	for c: Variant in Run.crystals:
		n += int(Run.crystals[c])
	return n


## {ok, why} – kolejnosc: unknown, legendary, bought, locked, goal, no_scrap, no_blood, no_souls, no_crystal, no_sand.
func can_buy(id: StringName) -> Dictionary:
	var st := state(id)
	var by_state := {STATE_UNKNOWN: WHY_UNKNOWN, STATE_LEGENDARY: WHY_LEGENDARY, STATE_BOUGHT: WHY_BOUGHT,
		STATE_LOCKED: WHY_LOCKED, STATE_GOAL: WHY_GOAL}
	if by_state.has(st):
		return {"ok": false, "why": by_state[st]}
	var p := price(id)
	var why: StringName = &""
	if Run.scrap < int(p["scrap"]):
		why = WHY_NO_SCRAP
	elif Run.blood < int(p["blood"]):
		why = WHY_NO_BLOOD
	elif Run.souls < int(p["souls"]):
		why = WHY_NO_SOULS
	elif crystal_stock() < int(p["crystals"]):
		why = WHY_NO_CRYSTAL
	elif Run.sand_ticks < DB.balance.s_to_ticks(float(p["sand_s"])):
		why = WHY_NO_SAND
	return {"ok": why == &"", "why": why}


## Krysztaly do zaplaty: wskazane (musza byc w zapasie ogolnym, liczba = cena) albo automatycznie wg
## schematics.crystal_auto_order. [] przy bledzie (gdy need > 0).
func choose_crystals(need: int, requested: Array = []) -> Array[StringName]:
	var out: Array[StringName] = []
	if need <= 0:
		return out
	var left := {}
	for c: Variant in Run.crystals:
		left[StringName(str(c))] = int(Run.crystals[c])
	if not requested.is_empty():
		if requested.size() != need:
			return []
		for r: Variant in requested:
			var id := StringName(str(r))
			if int(left.get(id, 0)) <= 0:
				return []
			left[id] = int(left[id]) - 1
			out.append(id)
		return out
	var order: Array = (DB.balance.get_value("schematics.crystal_auto_order", []) as Array).duplicate()
	var rest: Array = left.keys()
	rest.sort()
	for k: Variant in rest:
		if not order.has(String(k)):
			order.append(String(k))
	for c2: Variant in order:
		var cid := StringName(str(c2))
		while out.size() < need and int(left.get(cid, 0)) > 0:
			left[cid] = int(left[cid]) - 1
			out.append(cid)
	return out if out.size() == need else []


## Zakup ze Stolu (sprawdz can_buy wczesniej). crystals = wybor gracza (pusty = auto). Zwraca payload
## schematic_bought albo {} (zly wybor krysztalow).
func buy(id: StringName, crystals: Array = []) -> Dictionary:
	var p := price(id)
	var chosen := choose_crystals(int(p["crystals"]), crystals)
	if int(p["crystals"]) > 0 and chosen.is_empty():
		return {}
	Hourglass.remove_sand(DB.balance.s_to_ticks(float(p["sand_s"])), &"schematic")
	Run.spend(&"scrap", int(p["scrap"]), &"schematic")
	Run.spend(&"blood", int(p["blood"]), &"schematic")
	Run.spend(&"souls", int(p["souls"]), &"schematic")
	for c in chosen:
		Run.take_crystal_general(c)
	return _grant(id, SOURCE_BUY, p, chosen)


## Darmowe odblokowanie (oferta tier II, Maszyna startowa, debug, testy).
func grant(id: StringName, source: StringName) -> Dictionary:
	if def_of(id) == null or bought.has(id):
		return {}
	return _grant(id, source, {}, [])


func _grant(id: StringName, source: StringName, cost: Dictionary, crystals: Array[StringName]) -> Dictionary:
	var d := def_of(id)
	bought.append(id)
	bought_at[id] = Run.life_time_ticks
	bought_source[id] = source
	if source != SOURCE_START and not new_ids.has(id):
		new_ids.append(id)
	if d.machine_id != &"" and not Meta.machines_known.has(d.machine_id):
		Meta.machines_known.append(d.machine_id)
	var cs: Array = []
	for c in crystals:
		cs.append(String(c))
	var payload := {
		"schematic": String(id), "machine": String(d.machine_id), "family": String(d.family), "tier": d.tier,
		"source": String(source), "free": cost.is_empty(), "cost": cost.duplicate(), "crystals": cs,
		"sand_saved_s": 0.0 if cost.is_empty() else \
			maxf(0.0, DB.balance.resolve_num(d.cost.get("sand_s", 0)) - float(cost.get("sand_s", 0.0))),
		"goal_override": String(goal_override.get(id, "")),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks), "bought_count": bought.size(),
		"new": new_ids.has(id), "new_count": new_ids.size(),
	}
	EventBus.emit(&"schematic_bought", payload)
	return payload


# --- oferta demona (S3, D4) --------------------------------------------------------------------------------

## Kandydaci: tier II–III, offerable, nie kupieni, z kupionym poprzednikiem; w rodzinie najpierw wezly z
## niespelnionym celem. Jedna karta na rodzine (strumien offers), najwyzej schematics.offer_count kart.
func make_offer() -> Dictionary:
	var cards := _offer_cards_draw()
	if cards.is_empty():
		EventBus.emit(&"schematic_offer_skipped", {"reason": "no_candidates",
			"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
		return {}
	var ttl_s := float(DB.balance.get_value("schematics.offer_ttl_s", 0.0))
	var ids: Array[String] = []
	for c in cards:
		ids.append(String(c))
	offer = {"ids": ids, "until_tick": Run.life_time_ticks + DB.balance.s_to_ticks(ttl_s), "ttl_s": ttl_s}
	offers_shown += 1
	var lines := maxi(1, int(DB.balance.get_value("schematics.offer_say_lines", 1)))
	var key := "OFFER_SAY_%d" % (1 + (offers_shown - 1) % lines)
	if demon != null:
		demon.say(DemonSystem.KIND_OFFER, key, ttl_s, {}, {"id": "open_offer"})
	var payload := {"ids": ids.duplicate(), "cards": offer_cards(), "ttl_s": ttl_s, "n": offers_shown,
		"say_key": key, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)}
	EventBus.emit(&"schematic_offer_shown", payload)
	return payload


## M9: cena rerolla w latach = (reroll_years + reroll_growth × rerolle w zyciu) × Krag years_price_mult (w gore).
func reroll_price() -> int:
	var base := float(DB.balance.get_value("schematics.reroll_years", 0)) \
		+ float(DB.balance.get_value("schematics.reroll_growth", 0)) * rerolls
	return ceili(base * float(Run.circle_def().get("years_price_mult", 1.0)) - ResolveSystem.EPS)


## {ok, why}: no_offer, no_currency (za malo lat).
func can_reroll() -> Dictionary:
	if not has_offer():
		return {"ok": false, "why": WHY_NO_OFFER}
	if Run.currency_value(&"years") < reroll_price():
		return {"ok": false, "why": CounterSystem.WHY_NO_CURRENCY}
	return {"ok": true, "why": &""}


## Reroll (sprawdz can_reroll): placi latami, nowe karty (strumien offers), ten sam czas oferty
## -> schematic_offer_rerolled {ids, prev, price, rerolls}.
func reroll_offer() -> Dictionary:
	var price := reroll_price()
	Run.spend(&"years", price, &"reroll_offer")
	rerolls += 1
	var prev: Array = (offer["ids"] as Array).duplicate()
	var cards := _offer_cards_draw()
	var ids: Array[String] = []
	for c in cards:
		ids.append(String(c))
	if not ids.is_empty():
		offer["ids"] = ids
	var payload := {"ids": (offer["ids"] as Array).duplicate(), "prev": prev, "price": price, "rerolls": rerolls,
		"cards": offer_cards(), "next_price": reroll_price()}
	EventBus.emit(&"schematic_offer_rerolled", payload)
	return payload


## Karty oferty: jedna na rodzine (najpierw z niespelnionym celem), najwyzej schematics.offer_count (strumien offers).
func _offer_cards_draw() -> Array[StringName]:
	var cards: Array[StringName] = []
	for fam in FAMILIES:
		var goal_c: Array[StringName] = []
		var avail_c: Array[StringName] = []
		for d in all_defs():
			if d.family != fam or not d.offerable or d.legendary or d.tier < TIER_II or bought.has(d.id) \
					or not prereq_ok(d):
				continue
			(avail_c if goal_met(d.id) else goal_c).append(d.id)
		var pool := goal_c if not goal_c.is_empty() else avail_c
		if not pool.is_empty():
			cards.append(pool[Rng.randi_range(OFFERS_STREAM, 0, pool.size() - 1)])
	var max_cards := int(DB.balance.get_value("schematics.offer_count", 0))
	if cards.size() > max_cards:
		Rng.shuffle(OFFERS_STREAM, cards)
		cards.resize(max_cards)
	return cards


func has_offer() -> bool:
	return not offer.is_empty()


func offer_left_s() -> float:
	return DB.balance.ticks_to_s(maxi(0, int(offer.get("until_tick", 0)) - Run.life_time_ticks)) if has_offer() else 0.0


## Karty oferty: {id, family, tier, free (tier II darmowy – D4), price (gdy platny), state}.
func offer_cards() -> Array:
	var out: Array = []
	for s: Variant in offer.get("ids", []):
		var id := StringName(str(s))
		var d := def_of(id)
		var free := d.tier == TIER_II and bool(DB.balance.get_value("schematics.offer_tier2_free", true))
		out.append({"id": String(id), "family": String(d.family), "tier": d.tier, "free": free,
			"price": {} if free else price(id), "state": String(state(id))})
	return out


func can_pick(id: StringName) -> Dictionary:
	if not has_offer():
		return {"ok": false, "why": WHY_NO_OFFER}
	if not (offer["ids"] as Array).has(String(id)):
		return {"ok": false, "why": WHY_NOT_OFFERED}
	return {"ok": true, "why": &""}


## Wybor z oferty: tier II – od razu kupiony za darmo (D4); tier III – cel pominiety (platny ze Stolu).
func pick_offer(id: StringName) -> Dictionary:
	var d := def_of(id)
	var free := d.tier == TIER_II and bool(DB.balance.get_value("schematics.offer_tier2_free", true))
	var options: Array = (offer["ids"] as Array).duplicate()
	var left := offer_left_s()
	goal_override[id] = String(SOURCE_OFFER)
	offers_picked += 1
	picked.append(String(id))
	var payload := {"id": String(id), "family": String(d.family), "tier": d.tier, "free": free,
		"options": options, "left_s": left, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)}
	EventBus.emit(&"schematic_offer_picked", payload)
	_check_goals(d.family)
	if free:
		_grant(id, SOURCE_OFFER, {}, [])
	_close_offer(&"")
	payload["state"] = String(state(id))
	return payload


func decline_offer() -> void:
	_close_offer(&"schematic_offer_declined")


func _close_offer(event: StringName) -> void:
	var ids: Array = (offer.get("ids", []) as Array).duplicate()
	offer = {}
	if demon != null:
		demon.withdraw_offers(DemonSystem.OFFER_SCHEMATIC)
	if event != &"":
		EventBus.emit(event, {"ids": ids, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})


# --- liczniki celow ---------------------------------------------------------------------------------------

func _reset_progress() -> void:
	progress = {}
	for f in FAMILIES:
		progress[f] = {"victims": 0, "loot": 0}


func _on_processed(p: Dictionary) -> void:
	if not Run.is_alive:
		return
	var fam := StringName(str(p.get("family", "")))
	if not progress.has(fam):
		return
	(progress[fam] as Dictionary)["victims"] = int(progress[fam]["victims"]) + 1
	_check_goals(fam)


func _on_loot(p: Dictionary) -> void:
	if not Run.is_alive or Run.machines == null:
		return
	var m := Run.machines.get_inst(int(p.get("machine", -1)))
	if m == null or not progress.has(m.family):
		return
	(progress[m.family] as Dictionary)["loot"] = int(progress[m.family]["loot"]) + 1
	_check_goals(m.family)


func _check_goals(fam: StringName) -> void:
	for d in all_defs():
		if d.family != fam or d.tier < TIER_II or d.legendary or goal_met_seen.has(d.id):
			continue
		var g := goal_info(d)
		if not bool(g["met"]):
			continue
		goal_met_seen[d.id] = true
		var ov := String(g["override"])
		EventBus.emit(&"schematic_goal_met", {
			"schematic": String(d.id), "family": String(fam), "tier": d.tier, "victims": g["victims"],
			"loot": g["loot"], "source": ov if ov != "" else String(SOURCE_PROGRESS), "state": String(state(d.id)),
			"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
		})


# --- rozliczenie i odczyt --------------------------------------------------------------------------------

## Rodzina z najwieksza liczba ofiar w zyciu (remis – kolejnosc FAMILIES; 0 ofiar = "").
func top_family() -> StringName:
	var best: StringName = &""
	var n := 0
	for f in FAMILIES:
		if int(progress[f]["victims"]) > n:
			n = int(progress[f]["victims"])
			best = f
	return best


## Podsumowanie zycia (API.md §4.5) + Meta.last_life_top_family (Torn Corner).
func settle(summary: Dictionary) -> void:
	var list: Array = []
	var at := {}
	var first2 := -1.0
	var first3 := -1.0
	for id in bought:
		var d := def_of(id)
		var s := DB.balance.ticks_to_s(int(bought_at.get(id, 0)))
		if d == null or bought_source.get(id, &"") == SOURCE_START:
			continue
		list.append(String(id))
		at[String(id)] = s
		if d.tier == TIER_II and first2 < 0.0:
			first2 = s
		if d.tier == TIER_III and first3 < 0.0:
			first3 = s
	summary["schematics_bought"] = list
	summary["schematics_bought_at_s"] = at
	summary["tier2_first_at_s"] = first2
	summary["tier3_first_at_s"] = first3
	summary["goal_progress"] = _progress_json()
	summary["offers_shown"] = offers_shown
	summary["offer_rerolls"] = rerolls
	summary["offers_picked"] = picked.duplicate()
	Meta.last_life_top_family = top_family()
	summary["top_family"] = String(Meta.last_life_top_family)


func node_json(d: SchematicDef) -> Dictionary:
	var md := DB.machine(d.machine_id) as MachineDef
	var can := can_buy(d.id)
	var built := 0
	if Run.machines != null:
		for m in Run.machines.instances:
			if m.def_id == d.machine_id:
				built += 1
	return {
		"id": String(d.id), "machine": String(d.machine_id), "family": String(d.family), "tier": d.tier,
		"state": String(state(d.id)), "legendary": d.legendary,
		"known": d.machine_id != &"" and Meta.machines_known.has(d.machine_id),
		"offered": String(goal_override.get(d.id, "")) == String(SOURCE_OFFER),
		"start": String(bought_source.get(d.id, "")) == String(SOURCE_START), "new": new_ids.has(d.id),
		"goal": goal_info(d), "price": price(d.id), "can_buy": bool(can["ok"]), "why": String(can["why"]),
		"built": built, "requires": d.requires.map(func(r: StringName) -> String: return String(r)),
		"requires_any": d.requires_any, "pos": [d.pos.x, d.pos.y], "silhouette_id": String(d.silhouette_id),
		"name_key": md.name_key if md != null else "", "desc_key": md.desc_key if md != null else "",
		"rule_key": md.rule_key if md != null else "", "slot_size": md.slot_size if md != null else 0,
		"series_size": md.series_size if md != null else 0,
		"work_time_s": md.work_time_s if md != null else 0.0,
		"desc_args": TextFmt.args(md.desc_args, md) if md != null else {},
	}


func to_json() -> Dictionary:
	var nodes: Array = []
	for d in all_defs():
		nodes.append(node_json(d))
	return {
		"nodes": nodes, "progress": _progress_json(), "bought": bought.map(func(b: StringName) -> String:
			return String(b)),
		# v3 (oferta pelnoekranowa z paskiem czasu): ttl_s = czas calkowity oferty (pasek = left_s / ttl_s).
		"offer": {"ids": (offer["ids"] as Array).duplicate(), "left_s": offer_left_s(),
			"ttl_s": float(offer.get("ttl_s", DB.balance.get_value("schematics.offer_ttl_s", 0.0))),
			"cards": offer_cards()} if has_offer() else {},
		"next_offer_s": DB.balance.ticks_to_s(maxi(0, next_offer_tick - Run.life_time_ticks)) if next_offer_tick > 0
			else -1.0,
		"offers_shown": offers_shown, "offers_picked": offers_picked, "rerolls": rerolls, "reroll_price": reroll_price(),
		"new_count": new_ids.size(), "new_ids": new_ids.map(func(n: StringName) -> String: return String(n)),
	}


func _progress_json() -> Dictionary:
	var out := {}
	for f in FAMILIES:
		out[String(f)] = (progress[f] as Dictionary).duplicate()
	return out


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})


## M8: oferta schematu trwa albo przypada w ciagu window_ticks (Drobny Druk ustepuje – Koperty v2 §8).
func offer_busy_or_due(window_ticks: int) -> bool:
	if has_offer():
		return true
	return next_offer_tick > 0 and next_offer_tick - Run.life_time_ticks <= window_ticks


# --- nowe schematy (podswietlenie zakladki Maszyn) ----------------------------------------------------------

## Akcja schematics_mark_seen (pelny ksztalt GameAPI): params {} = wszystkie nowe; decide moze dodac
## {ids: [...]} (tylko te). enabled, gdy sa nowe; inaczej why none_new.
func mark_seen_action() -> Dictionary:
	var has := not new_ids.is_empty()
	return {
		"id": ACTION_MARK_SEEN, "kind": &"schematic", "params": {}, "cost": {}, "enabled": has,
		"why_disabled": &"" if has else WHY_NONE_NEW, "label_key": "ACTION_SCHEMATICS_MARK_SEEN",
		"preview": {"new_ids": new_ids.map(func(n: StringName) -> String: return String(n))},
	}


## Oznacza schematy jako obejrzane: ids (Array) – tylko te z listy nowych; null/pusty – wszystkie.
## Zmiana -> schematics_seen {ids, new_count}. Zwraca {ids (oznaczone), new_count}.
func mark_seen(ids: Variant = null) -> Dictionary:
	var done: Array = []
	for n in new_ids.duplicate():
		if ids is Array and not (ids as Array).is_empty() and not (ids as Array).has(String(n)) \
				and not (ids as Array).has(n):
			continue
		new_ids.erase(n)
		done.append(String(n))
	if not done.is_empty():
		EventBus.emit(&"schematics_seen", {"ids": done, "new_count": new_ids.size()})
	return {"ids": done, "new_count": new_ids.size()}
