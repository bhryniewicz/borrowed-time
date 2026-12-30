# Zaklad diabla (spotkanie `wager`): diabel wybiera jedna z walut, ktore gracz MA (monety, Dusze, Zlom, krysztaly
# z zapasu ogolnego), i czesc jej stanu od pct_min do pct_max, zaokraglona do calych, co najmniej 1. Gracz przyjmuje
# albo idzie dalej. Rzut moneta (CoinToss, strumien wager, win_chance): strona demon = +stawka, inaczej -stawka.
# data = {currency (blood|souls|scrap|crystal), amount, crystals {id: ile} (tylko crystal), have, pct (rzeczywisty
# udzial w %), chance (0–1)}; result = {won, side, chance, currency, amount, crystals}.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const CoinToss := preload("res://scripts/systems/coin_toss.gd")
const PATH := Route.ENCOUNTER_PATH + "wager."
const STREAM := Route.ENCOUNTER_STREAM
const TOSS_STREAM: StringName = &"wager"
const ACTION: StringName = &"wager_accept"
const SOURCE: StringName = &"wager"
const PLACE := "wager"
const CRYSTAL := "crystal"
const KNOWN: Array[String] = ["blood", "souls", "scrap", CRYSTAL]
const PCT := 100.0


static func _value(key: String, default: Variant = 0) -> Variant:
	return DB.balance.get_value(PATH + key, default)


## Waluty z listy, ktorych gracz ma cokolwiek.
static func currencies() -> Array:
	return (_value("currencies", []) as Array).filter(func(cur: String) -> bool: return _have(cur) > 0)


static func _have(currency: String) -> int:
	return _stock().size() if currency == CRYSTAL else Run.currency_value(StringName(currency))


## Kazda sztuka krysztalu z zapasu ogolnego osobno, w stalej kolejnosci.
static func _stock() -> Array:
	var ids: Array = Run.crystals.keys().map(func(id: Variant) -> String: return str(id))
	ids.sort()
	var out: Array = []
	for id: String in ids:
		for _i in int(Run.crystals[StringName(id)]):
			out.append(id)
	return out


static func draw() -> Dictionary:
	var pool := currencies()
	if pool.is_empty():
		return {}
	var currency := str(pool[Rng.randi_range(STREAM, 0, pool.size() - 1)])
	var have := _have(currency)
	var part := lerpf(float(_value("pct_min")), float(_value("pct_max")), Rng.randf(STREAM))
	var amount := clampi(roundi(have * part), 1, have)
	var crystals := {}
	if currency == CRYSTAL:
		var stock := _stock()
		Rng.shuffle(STREAM, stock)
		for id: String in stock.slice(0, amount):
			crystals[id] = int(crystals.get(id, 0)) + 1
	return {"currency": currency, "amount": amount, "crystals": crystals, "have": have,
		"pct": roundi(PCT * amount / have), "chance": float(_value("win_chance"))}


static func actions(data: Dictionary) -> Array[Dictionary]:
	var cost: Dictionary = {"crystals": data["crystals"].duplicate()} if data["currency"] == CRYSTAL \
		else {data["currency"]: data["amount"]}
	var a := PhaseSystem.Encounter.action(ACTION, {}, cost, &"")
	a["preview"] = data.duplicate(true)
	return [a]


static func decide(data: Dictionary, _params: Dictionary) -> Dictionary:
	var coin := CoinToss.toss(TOSS_STREAM, float(data["chance"]))
	var won: bool = coin["won"]
	var amount := int(data["amount"])
	if data["currency"] == CRYSTAL:
		_move_crystals(data["crystals"], won)
	elif won:
		Run.earn(StringName(str(data["currency"])), amount, SOURCE)
	else:
		Run.spend(StringName(str(data["currency"])), amount, SOURCE)
	CoinToss.announce(PLACE, coin)
	var out := coin.merged({"currency": data["currency"], "amount": amount, "crystals": data["crystals"].duplicate()})
	EventBus.emit(&"wager_resolved", out.merged({"depth": Run.phase.depth, "have": data["have"], "pct": data["pct"]}))
	return out


static func _move_crystals(list: Dictionary, won: bool) -> void:
	for id: String in list:
		if won:
			Run.add_crystal(StringName(id), int(list[id]), SOURCE)
			continue
		for _i in int(list[id]):
			Run.take_crystal_general(StringName(id), SOURCE)


static func validate(where: String, _keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var low := float(_value("pct_min"))
	var high := float(_value("pct_max"))
	if low <= 0.0 or high < low or high > 1.0:
		out.append(where + ": 0 < pct_min <= pct_max <= 1")
	if float(_value("win_chance")) <= 0.0 or float(_value("win_chance")) >= 1.0:
		out.append(where + ".win_chance: miedzy 0 a 1")
	var list: Array = _value("currencies", [])
	if list.is_empty() or list.any(func(c: Variant) -> bool: return not KNOWN.has(str(c))):
		out.append("%s.currencies: niepusta lista z %s" % [where, KNOWN])
	return out
