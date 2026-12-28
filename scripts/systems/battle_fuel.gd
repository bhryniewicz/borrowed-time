# Paliwo automatu bitewnego (27.12.2026, prosba autora: gramy za Dusze = ektoplazme, ktora napedza maszyne) · ROBOCZE.
# Przelacznik battle_reels.fuel: souls = krecenie za cost_souls Dusz; currency = dawny slownik cost (Krew); both = jedno
# i drugie. Stawka mnozy kazda kwote tak samo. Dotyczy platnosci pay currency i both; pay charges paliwa nie bierze.
# Bieg moze zmienic paliwo efektem battle_fuel_set {fuel} (towar Sklepu coin_feed – kreci sie za monety, waluta blood);
# stan: EffectSystem.battle_fuels, liczy sie ostatni wpis, zmiana -> battle_fuel_changed {mode, prev, source}.
# Snapshot battle_reels.fuel (to samo pole fuel w battle_reels_spun, juz po zaplacie):
#   {mode, currency, have, cost, pulls_left, charge, full}: currency – waluta, ktorej starczy na najmniej krecen;
#   pulls_left przy wybranej stawce (-1 = krecenie nic nie kosztuje); charge 0..1 = have / full;
#   full = cost na stawce 1 × fuel_full_pulls, wiec zmiana stawki nie rusza slupa ektoplazmy.
extends RefCounted

const MODE_SOULS := "souls"
const MODE_CURRENCY := "currency"
const MODE_BOTH := "both"
const MODES: Array[String] = [MODE_SOULS, MODE_CURRENCY, MODE_BOTH]
const EFFECT: StringName = &"battle_fuel_set"
const SOULS := "souls"
const WHY_NO_SOULS: StringName = &"no_souls"
## pulls_left, gdy krecenie jest darmowe.
const FREE := -1


## Paliwo w tym biegu: ostatni efekt battle_fuel_set, bez niego dane.
static func mode() -> String:
	if Run.effects != null and not Run.effects.battle_fuels.is_empty():
		return str(Run.effects.battle_fuels[-1]["fuel"])
	return data_mode()


static func data_mode() -> String:
	return str(_cfg("fuel", MODE_CURRENCY))


## Zmienily sie efekty paliwa (EffectSystem); prev = paliwo sprzed zmiany.
static func announce(prev: String, source: StringName) -> void:
	if mode() != prev:
		EventBus.emit(&"battle_fuel_changed", {"mode": mode(), "prev": prev, "source": String(source)})


## Bledy jednego efektu battle_fuel_set.
static func validate_effect(effect: Dictionary) -> Array[String]:
	var fuel := str(effect.get("fuel", ""))
	if not MODES.has(fuel):
		return ["%s: fuel '%s' – dozwolone %s" % [EFFECT, fuel, ", ".join(MODES)]]
	if fuel != MODE_SOULS and (_cfg("cost", {}) as Dictionary).is_empty():
		return ["%s: fuel '%s' bez battle_reels.cost" % [EFFECT, fuel]]
	return []


## Cena krecenia bez stawki {waluta: ile}.
static func base_cost() -> Dictionary:
	var out: Dictionary = {}
	if mode() != MODE_SOULS:
		out = (_cfg("cost", {}) as Dictionary).duplicate()
	if mode() != MODE_CURRENCY:
		out[SOULS] = int(out.get(SOULS, 0)) + int(_cfg("cost_souls", 0))
	return out


## "" = stac; brak Dusz ma wlasny powod no_souls, reszta walut no_currency.
static func block(price: Dictionary) -> StringName:
	if Run.currency_value(&"souls") < int(price.get(SOULS, 0)):
		return WHY_NO_SOULS
	for k: String in price:
		if Run.currency_value(StringName(k)) < int(price[k]):
			return CounterSystem.WHY_NO_CURRENCY
	return &""


## price – koszt przy wybranej stawce, base – przy stawce 1.
static func to_json(price: Dictionary, base: Dictionary) -> Dictionary:
	var out := {"mode": mode(), "currency": "", "have": 0, "cost": 0, "pulls_left": FREE, "charge": 1.0, "full": 0}
	for k: String in price:
		var one := int(price[k])
		if one <= 0:
			continue
		var have := Run.currency_value(StringName(k))
		var left := floori(have / float(one))
		if int(out["pulls_left"]) != FREE and left >= int(out["pulls_left"]):
			continue
		var full := maxi(1, int(base[k]) * int(_cfg("fuel_full_pulls", 1)))
		out.merge({"currency": k, "have": have, "cost": one, "pulls_left": left, "full": full,
			"charge": clampf(have / float(full), 0.0, 1.0)}, true)
	return out


## Bledy battle_reels.fuel* (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	if not MODES.has(data_mode()):
		out.append("balance.json battle_reels.fuel: dozwolone %s" % ", ".join(MODES))
	if data_mode() != MODE_CURRENCY and int(_cfg("cost_souls", 0)) < 1:
		out.append("balance.json battle_reels.cost_souls: >= 1 przy fuel souls albo both")
	if int(_cfg("fuel_full_pulls", 0)) < 1:
		out.append("balance.json battle_reels.fuel_full_pulls: >= 1")
	return out


static func _cfg(key: String, default: Variant) -> Variant:
	return DB.balance.get_value("battle_reels.%s" % key, default)
