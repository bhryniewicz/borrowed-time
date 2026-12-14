# Koryto (P-100 A, research style-krwawy-duszny §9.2) – silnik czasu krwawego, DOMYSLNIE WYLACZONY (trough.enabled).
# Napelnienie: zabojstwo z Krwia (ResolveSystem._kill -> on_kill), Krwawa Godzina (YearsSystem -> on_blood_hour);
# drenaz: kazde ocalenie (ResolveSystem._spare -> on_spare) × spare_drain. Pelne -> oferta 1 z 3 (akcja trough_pick)
# na offer_s czasu zycia, potem auto auto_option. Poziomy: akcja trough_deepen (Krew, deepen_prices).
# Gra nie stoi (D237): oferta nie pauzuje. Kolejnosc ticku: po streak, przed backroom (Run.systems).
# Wszystkie liczby: DB.balance trough.* (ROBOCZE). Specyfikacja: docs/mechaniki/02_krew_i_dusze.md §Koryto, API.md.
class_name TroughSystem
extends RefCounted

const OPT_TIME: StringName = &"time"
const OPT_FRENZY: StringName = &"frenzy"
const OPT_TROPHY: StringName = &"trophy"
const SOURCE: StringName = &"trough"
const WHY_DISABLED: StringName = &"trough_disabled"
const WHY_OFFER_OPEN: StringName = &"offer_open"
const WHY_MAX_LEVEL: StringName = &"max_level"
const WHY_NO_BLOOD: StringName = &"no_currency"
const WHY_NO_OFFER: StringName = &"no_offer"
const BY_SPARE: StringName = &"spare"
const BY_PICK: StringName = &"pick"
const REASON_KILL: StringName = &"kill"
const REASON_BLOOD_HOUR: StringName = &"blood_hour"
const EPS: float = 0.000001
## Akcje GameAPI (kind trough – widza je boty; API.md §2.8).
const KIND: StringName = &"trough"
const ACTION_PICK: StringName = &"trough_pick"
const ACTION_DEEPEN: StringName = &"trough_deepen"

## Napelnienie (float – drenaz ×0.5 daje ulamki).
var fill: float = 0.0
## Poziom 0..levels.size()-1 (0 = I).
var level: int = 0
## Oferta otwarta (pelne Koryto); left_ticks – czasu zycia do auto.
var offered: bool = false
var offer_left_ticks: int = 0
## Szal Koryta: do tego life_time_ticks (-1 = brak).
var frenzy_until_tick: int = -1
## Metryki zycia.
var fills_total: float = 0.0
var drained_total: float = 0.0
var offers: int = 0
var picks: Dictionary = {}
var auto_picks: int = 0
var time_stopped_s: float = 0.0
var effects: EffectSystem


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


static func enabled() -> bool:
	return bool(DB.balance.get_value("trough.enabled", false))


func tick(_ticks: int = 1) -> void:
	if not offered:
		return
	offer_left_ticks -= 1
	if offer_left_ticks <= 0:
		pick(StringName(str(DB.balance.get_value("trough.auto_option", OPT_TIME))), true)


## Pojemnosc biezacego poziomu (0 = brak danych).
func cap() -> float:
	var levels := _arr("trough.levels")
	if levels.is_empty():
		return 0.0
	return float(levels[clampi(level, 0, levels.size() - 1)])


func max_level() -> int:
	return maxi(0, mini(_arr("trough.levels").size() - 1, _arr("trough.deepen_prices").size()))


## Cena Krwi nastepnego poziomu (-1 = maks).
func deepen_price() -> int:
	var prices := _arr("trough.deepen_prices")
	if level >= max_level() or level >= prices.size():
		return -1
	return int(prices[level])


## {ok, why} – trough_deepen.
func can_deepen() -> Dictionary:
	if not enabled():
		return {"ok": false, "why": WHY_DISABLED}
	if offered:
		return {"ok": false, "why": WHY_OFFER_OPEN}
	var price := deepen_price()
	if price < 0:
		return {"ok": false, "why": WHY_MAX_LEVEL}
	if Run.blood < price:
		return {"ok": false, "why": WHY_NO_BLOOD}
	return {"ok": true, "why": &""}


func deepen() -> Dictionary:
	var c := can_deepen()
	if not bool(c["ok"]):
		return {"ok": false, "why_disabled": String(c["why"])}
	var price := deepen_price()
	if not Run.spend(&"blood", price, SOURCE):
		return {"ok": false, "why_disabled": String(WHY_NO_BLOOD)}
	level += 1
	EventBus.emit(&"trough_deepened", {"level": level, "cap": cap(), "fill": fill, "price": price})
	_check_full()
	return {"ok": true, "level": level, "cap": cap()}


## Akcje dla GameAPI.available_actions() (ksztalt GameAPI._action): przy wylaczonym Korycie []. trough_deepen {}
## zawsze (enabled = can_deepen(), why trough_disabled | offer_open | max_level | no_currency; cost {blood: cena},
## przy maks. poziomie {}); przy otwartej ofercie trough_pick {option} per options() (bez kosztu).
func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not enabled():
		return out
	if offered:
		var preview := {
			"time_stop_s": time_stop_s(), "frenzy_s": float(DB.balance.get_value("trough.frenzy_s", 0.0)),
			"frenzy_speed": float(DB.balance.get_value("trough.frenzy_speed", 1.0)),
			"trophies": int(DB.balance.get_value("trough.trophy_count", 0)), "offer_left_s": offer_left_s(),
			"level": level,
		}
		for o in options():
			out.append(_action(ACTION_PICK, {"option": String(o)}, {}, true, &"", "ACTION_TROUGH_PICK", preview))
	var c := can_deepen()
	var price := deepen_price()
	out.append(_action(ACTION_DEEPEN, {}, {"blood": price} if price >= 0 else {}, bool(c["ok"]), c["why"],
		"ACTION_TROUGH_DEEPEN", {"level": level, "max_level": max_level(), "cap": cap(), "fill": fill}))
	return out


## GameAPI.decide (akcja juz sprawdzona na liscie).
func decide(id: StringName, params: Dictionary) -> Dictionary:
	if id == ACTION_PICK:
		return pick(StringName(str(params.get("option", ""))))
	return deepen()


static func _action(id: StringName, params: Dictionary, cost: Dictionary, on: bool, why: StringName, label: String,
		preview: Dictionary) -> Dictionary:
	return {"id": id, "kind": KIND, "params": params, "cost": cost, "enabled": on, "why_disabled": why,
		"label_key": label, "preview": preview.duplicate()}


## Zabojstwo z Krwia (wolac PO streak.on_kill – stopien po zabojstwie).
func on_kill() -> void:
	if not enabled():
		return
	var n := float(DB.balance.get_value("trough.fill_kill", 0.0))
	var sl := Run.streak.level if Run.streak != null else 0
	if sl >= int(DB.balance.get_value("trough.streak_min", 0)):
		n *= float(DB.balance.get_value("trough.streak_mult", 1.0))
	_add(n, REASON_KILL)


func on_blood_hour() -> void:
	if not enabled():
		return
	_add(float(DB.balance.get_value("trough.fill_blood_hour", 0.0)), REASON_BLOOD_HOUR)


## Ocalenie: napelnienie × spare_drain (oferta otwarta – bez drenazu, ROBOCZE).
func on_spare() -> void:
	if not enabled() or offered or fill <= 0.0:
		return
	var before := fill
	fill *= float(DB.balance.get_value("trough.spare_drain", 1.0))
	drained_total += before - fill
	EventBus.emit(&"trough_drained", {"by": String(BY_SPARE), "before": before, "fill": fill, "cap": cap(),
		"level": level})


func options() -> Array[StringName]:
	var out: Array[StringName] = []
	for o: Variant in _arr("trough.options"):
		out.append(StringName(str(o)))
	return out


## Wyplata oferty. auto = wygasla po offer_s.
func pick(option: StringName, auto: bool = false) -> Dictionary:
	if not offered:
		return {"ok": false, "why_disabled": String(WHY_NO_OFFER)}
	if not options().has(option):
		push_error("TroughSystem.pick: nieznana opcja '%s'" % option)
		return {"ok": false, "why_disabled": "unknown_option"}
	var res := {"ok": true, "option": String(option), "auto": auto, "level": level}
	match option:
		OPT_TIME:
			var s := time_stop_s()
			Hourglass.stop_for_ticks(DB.balance.s_to_ticks(s))
			time_stopped_s += s
			res["time_stop_s"] = s
		OPT_FRENZY:
			var fs := float(DB.balance.get_value("trough.frenzy_s", 0.0))
			frenzy_until_tick = Run.life_time_ticks + DB.balance.s_to_ticks(fs)
			res["frenzy_s"] = fs
			res["frenzy_speed"] = float(DB.balance.get_value("trough.frenzy_speed", 1.0))
		OPT_TROPHY:
			var kind := StringName(str(DB.balance.get_value("trough.trophy_kind", TrophySystem.KIND_COMMON)))
			var n := int(DB.balance.get_value("trough.trophy_count", 0))
			for i in n:
				if Run.trophies != null:
					Run.trophies.add(kind)
			res["trophies"] = n
	offered = false
	offer_left_ticks = 0
	picks[String(option)] = int(picks.get(String(option), 0)) + 1
	if auto:
		auto_picks += 1
	var before := fill
	fill = 0.0
	EventBus.emit(&"trough_picked", res.duplicate())
	EventBus.emit(&"trough_drained", {"by": String(BY_PICK), "before": before, "fill": fill, "cap": cap(),
		"level": level})
	return res


## Sekundy Zatrzymanej Klepsydry dla opcji time na biezacym poziomie.
func time_stop_s() -> float:
	var arr := _arr("trough.time_stop_s")
	if arr.is_empty():
		return 0.0
	return float(arr[clampi(level, 0, arr.size() - 1)])


func frenzy_active() -> bool:
	return frenzy_until_tick >= 0 and Run.life_time_ticks < frenzy_until_tick


## Mnoznik tempa Maszyny danej rodziny z Szalu Koryta (1.0 = brak).
func speed_mult(family: StringName) -> float:
	if not frenzy_active():
		return 1.0
	if not _arr("trough.frenzy_families").has(String(family)):
		return 1.0
	return float(DB.balance.get_value("trough.frenzy_speed", 1.0))


func offer_left_s() -> float:
	return DB.balance.ticks_to_s(maxi(0, offer_left_ticks)) if offered else 0.0


func frenzy_left_s() -> float:
	return DB.balance.ticks_to_s(maxi(0, frenzy_until_tick - Run.life_time_ticks)) if frenzy_active() else 0.0


func to_json() -> Dictionary:
	return {
		"enabled": enabled(), "fill": fill, "cap": cap(), "level": level, "max_level": max_level(),
		"deepen_price": deepen_price(), "offered": offered, "offer_left_s": offer_left_s(),
		"options": options().map(func(o: StringName) -> String: return String(o)),
		"time_stop_s": time_stop_s(), "frenzy_active": frenzy_active(), "frenzy_left_s": frenzy_left_s(),
	}


## Podsumowanie zycia (life_settled.trough – tylko przy wlaczonym Korycie).
func summary() -> Dictionary:
	return {
		"level": level, "fills_total": fills_total, "drained_total": drained_total, "offers": offers,
		"picks": picks.duplicate(), "auto_picks": auto_picks, "time_stopped_s": time_stopped_s,
	}


func _add(n: float, reason: StringName) -> void:
	if n <= 0.0 or offered:
		return
	var c := cap()
	var before := fill
	fill = minf(fill + n, c)
	fills_total += fill - before
	EventBus.emit(&"trough_filled", {"fill": fill, "cap": c, "level": level, "added": fill - before,
		"reason": String(reason)})
	_check_full()


func _check_full() -> void:
	var c := cap()
	if offered or c <= 0.0 or fill + EPS < c:
		return
	fill = c
	offered = true
	offers += 1
	offer_left_ticks = maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("trough.offer_s", 0.0))))
	EventBus.emit(&"trough_offered", {"fill": fill, "cap": c, "level": level,
		"options": options().map(func(o: StringName) -> String: return String(o)),
		"offer_s": offer_left_s(), "time_stop_s": time_stop_s(),
		"frenzy_s": float(DB.balance.get_value("trough.frenzy_s", 0.0)),
		"auto": str(DB.balance.get_value("trough.auto_option", OPT_TIME))})


static func _arr(path: String) -> Array:
	var v: Variant = DB.balance.get_value(path, [])
	return v if v is Array else []
