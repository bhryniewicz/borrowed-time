# Krysztalarz (spotkanie `crystal`): wymiany „oddajesz X, dostajesz krysztal Y”; gracz bierze najwyzej jedna.
# Kazda wymiana chce czego innego (monety, Dusze, Zlom albo `swap.count` takich samych krysztalow za jeden rzadszy)
# i daje inny krysztal. Wymiana krysztalow trafia sie tylko temu, kto ma czym zaplacic; na reszte moze go nie stac.
# data = {offers: [{index, pay (blood|souls|scrap|crystal), amount, pay_crystal ("" albo id), crystal}]}.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const PATH := Route.ENCOUNTER_PATH + "crystal."
const STREAM := Route.ENCOUNTER_STREAM
const ACTION: StringName = &"crystal_trade_take"
const SOURCE: StringName = &"crystal_trade"
const PAY_CRYSTAL := "crystal"
const CURRENCIES: Array[String] = ["blood", "souls", "scrap"]
const WHY_NO_CURRENCY: StringName = &"no_currency"
const WHY_NO_CRYSTAL: StringName = &"no_crystal"


static func _value(key: String, default: Variant = 0) -> Variant:
	return DB.balance.get_value(PATH + key, default)


static func draw() -> Dictionary:
	var pays: Array = CURRENCIES.duplicate()
	var swaps := _swappable()
	if not swaps.is_empty():
		pays.append(PAY_CRYSTAL)
	var goods: Array = DB.all(&"crystals").map(func(c: CrystalDef) -> String: return String(c.id))
	var offers: Array = []
	for i in mini(int(_value("offers")), mini(pays.size(), goods.size())):
		var pay := str(_pick(pays, "pay_weights."))
		pays.erase(pay)
		var from := ""
		var pool := goods
		if pay == PAY_CRYSTAL:
			from = str(swaps[Rng.randi_range(STREAM, 0, swaps.size() - 1)])
			var fresh := _rarer(from).filter(func(id: String) -> bool: return goods.has(id))
			pool = fresh if not fresh.is_empty() else _rarer(from)
		var got := str(_pick(pool, "crystal_weights."))
		goods.erase(got)
		offers.append({"index": i, "pay": pay, "pay_crystal": from, "crystal": got,
			"amount": int(_value("swap_count" if pay == PAY_CRYSTAL else "prices.%s.%s" % [got, pay]))})
	return {"offers": offers}


static func _pick(ids: Array, weights: String) -> Variant:
	return Rng.pick_weighted(STREAM, ids, ids.map(func(id: String) -> float: return float(_value(weights + id))))


## Krysztaly, ktorych gracz ma dosc na wymiane i od ktorych jest cos rzadszego.
static func _swappable() -> Array:
	var ids: Array = Run.crystals.keys().map(func(id: Variant) -> String: return str(id))
	ids.sort()
	return ids.filter(func(id: String) -> bool:
		return int(Run.crystals[StringName(id)]) >= int(_value("swap_count")) and not _rarer(id).is_empty())


static func _rarer(than: String) -> Array:
	var from := (DB.crystal(StringName(than)) as CrystalDef).rarity
	return DB.all(&"crystals").filter(func(c: CrystalDef) -> bool: return c.rarity > from) \
		.map(func(c: CrystalDef) -> String: return String(c.id))


static func actions(data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Dictionary in data["offers"]:
		var swap: bool = o["pay"] == PAY_CRYSTAL
		var cost := {"crystal": o["pay_crystal"], "count": o["amount"]} if swap else {o["pay"]: o["amount"]}
		var a := PhaseSystem.Encounter.action(ACTION, {"index": o["index"]}, cost, _why(o))
		a["preview"] = o.duplicate()
		out.append(a)
	return out


static func _why(o: Dictionary) -> StringName:
	if o["pay"] == PAY_CRYSTAL:
		return &"" if int(Run.crystals.get(StringName(str(o["pay_crystal"])), 0)) >= int(o["amount"]) else WHY_NO_CRYSTAL
	return &"" if Run.currency_value(StringName(str(o["pay"]))) >= int(o["amount"]) else WHY_NO_CURRENCY


static func decide(data: Dictionary, params: Dictionary) -> Dictionary:
	var o: Dictionary = data["offers"][int(params["index"])]
	if o["pay"] == PAY_CRYSTAL:
		for _i in int(o["amount"]):
			Run.take_crystal_general(StringName(str(o["pay_crystal"])), SOURCE)
	else:
		Run.spend(StringName(str(o["pay"])), int(o["amount"]), SOURCE)
	Run.add_crystal(StringName(str(o["crystal"])), 1, SOURCE)
	EventBus.emit(&"crystal_traded", o.merged({"depth": Run.phase.depth}))
	return o.duplicate()


static func validate(where: String, _keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if int(_value("offers")) < 1 or int(_value("swap_count")) < 1:
		out.append(where + ": offers i swap_count >= 1")
	for pay: String in CURRENCIES + [PAY_CRYSTAL]:
		if float(_value("pay_weights." + pay)) <= 0.0:
			out.append("%s.pay_weights.%s musi byc > 0" % [where, pay])
	for c: CrystalDef in DB.all(&"crystals"):
		if float(_value("crystal_weights.%s" % c.id)) <= 0.0:
			out.append("%s.crystal_weights.%s musi byc > 0" % [where, c.id])
		for cur in CURRENCIES:
			if int(_value("prices.%s.%s" % [c.id, cur])) <= 0:
				out.append("%s.prices.%s.%s musi byc > 0" % [where, c.id, cur])
	return out
