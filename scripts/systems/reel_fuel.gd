# Paliwo automatu przygotowawczego (27.12.2026, decyzja autora: przygotowawczym krecimy za monety, bojowym za Dusze –
# battle_fuel.gd) · ROBOCZE. Przelacznik reels.fuel: coins = krecenie za cost_coins monet (waluta blood); time = dawne
# cost_sand sekund zegara. start_coins: monety na start zycia, tylko przy coins (bez nich pierwszej wajchy nie ma za co
# pociagnac). Koszt ma ksztalt {blood: ile} albo {sand: sekundy} – jak pole cost w reels_spun.
# Snapshot reels.fuel: {mode, currency (blood | sand), have, cost, pulls_left (-1 = krecenie nic nie kosztuje)}.
extends RefCounted

const MODE_COINS := "coins"
const MODE_TIME := "time"
const MODES: Array[String] = [MODE_COINS, MODE_TIME]
const COINS := "blood"
const SAND := "sand"
const WHY_NO_COINS: StringName = &"no_blood"
const WHY_NO_SAND: StringName = &"no_sand"
const FREE := -1


static func mode() -> String:
	return str(DB.balance.get_value("reels.fuel", MODE_TIME))


## Cena zwyklego krecenia; free = krecenie za darmo (ten sam klucz, kwota 0).
static func cost(free: bool = false) -> Dictionary:
	if mode() == MODE_COINS:
		return {COINS: 0 if free else maxi(0, int(DB.balance.get_value("reels.cost_coins", 0)))}
	return {SAND: 0.0 if free else maxf(0.0, float(DB.balance.get_value("reels.cost_sand", 0.0)))}


## Cena w ksztalcie GameAPI (cost akcji): {blood} albo {sand_s}; {} = za darmo.
static func action_cost(price: Dictionary) -> Dictionary:
	if int(price.get(COINS, 0)) > 0:
		return {COINS: int(price[COINS])}
	return {"sand_s": float(price[SAND])} if float(price.get(SAND, 0.0)) > 0.0 else {}


## "" = stac. Krecenie za czas nie moze wyzerowac zegara.
static func block(price: Dictionary) -> StringName:
	if price.has(COINS):
		return &"" if Run.blood >= int(price[COINS]) else WHY_NO_COINS
	return &"" if Run.sand_ticks > DB.balance.s_to_ticks(float(price[SAND])) else WHY_NO_SAND


static func pay(price: Dictionary, source: StringName) -> void:
	if int(price.get(COINS, 0)) > 0:
		Run.spend(StringName(COINS), int(price[COINS]), source)
	elif float(price.get(SAND, 0.0)) > 0.0:
		Hourglass.remove_sand(DB.balance.s_to_ticks(float(price[SAND])), source)


static func refund(price: Dictionary, source: StringName) -> void:
	if int(price.get(COINS, 0)) > 0:
		Run.earn(StringName(COINS), int(price[COINS]), source)
	elif float(price.get(SAND, 0.0)) > 0.0:
		Hourglass.add_sand(DB.balance.s_to_ticks(float(price[SAND])), source)


static func start_coins() -> int:
	return maxi(0, int(DB.balance.get_value("reels.start_coins", 0))) if mode() == MODE_COINS else 0


static func to_json() -> Dictionary:
	var price := cost()
	var currency: String = price.keys()[0]
	var have := float(Run.blood) if currency == COINS else DB.balance.ticks_to_s(Run.sand_ticks)
	var one := float(price[currency])
	return {"mode": mode(), "currency": currency, "have": have, "cost": one,
		"pulls_left": floori(have / one) if one > 0.0 else FREE}


## Bledy reels.fuel* (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	if not MODES.has(mode()):
		out.append("balance.json reels.fuel: dozwolone %s" % ", ".join(MODES))
	if mode() == MODE_COINS and int(DB.balance.get_value("reels.cost_coins", 0)) < 1:
		out.append("balance.json reels.cost_coins: >= 1 przy fuel coins")
	return out
