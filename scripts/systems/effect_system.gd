# Efekty i staty. Instancja na zycie: Run.effects. Systemy czytaja staty przez Run.effects.stat(&"id").
# Typy efektow: data/effects_catalog.json (implemented: stat_mod, add_sand_instant – M1; M3: stop_sand_timed,
# add_blood/add_souls/add_scrap, flag_set, event_hook, extra_life_minute_once). Typ planned/nieznany = jedno
# ostrzezenie na typ, efekt pominiety. Zrodlo zawsze z prefiksem: perk:<id>, pact:<id> (cena Paktu), card:<id>…
# Start zycia (M3): apply_life_start() naklada perki z Meta.perks_owned (+ aktywne Pakty i ich ceny).
# Hooki (event_hook) lacza sie z EventBus przy nalozeniu i rozlaczaja w dispose() / remove_source().
# Czas efektow na czas liczony w Run.life_time_ticks – stoi w pauzie (E6), plynie przy Zatrzymanej Klepsydrze.
# Specyfikacja: docs/mechaniki/API.md §EffectSystem, docs/perki/00 §5.
class_name EffectSystem
extends RefCounted

## Ostrzezenia o typach planned/nieznanych – raz na typ w procesie.
static var _warned: Dictionary = {}

var layer: StatLayer
## Flagi z flag_set: id -> {value: bool, source}. Bez wpisu = baza z rejestru (kind flag, default 0/1).
var flags: Dictionary = {}
## Hooki event_hook: {event, effect, where, first_per, source, seen}. Posortowane po zrodle (perk:<id>) – stala
## kolejnosc wykonania przy jednym zdarzeniu (Q-077).
var hooks: Array[Dictionary] = []
## Jedno podlaczenie na zdarzenie: event -> Callable (_on_event.bind(event)). Godot 4.7 uznaje bind tej samej metody
## za ten sam callable, wiec drugi connect na tym samym sygnale sie nie udawal (Q-077).
var _handlers: Dictionary = {}
## Ratunki przy 0 piasku (extra_life_minute_once): {source, value_s, used}. LifeSystem.before_death() bierze pierwszy.
var rescues: Array[Dictionary] = []


func _init(registry: Variant = null) -> void:
	layer = StatLayer.new(registry if registry is Array else DB.stats)


## Baza statu bez modyfikatorow (np. gdy nie ma jeszcze zycia).
static func base_value(id: StringName) -> float:
	return StatLayer.new(DB.stats).value(id)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	hooks.clear()
	for event: StringName in _handlers.keys():
		_disconnect_event(event)


## Usuwa wygasle modyfikatory (until_tick <= zegar). Wolane z Run.tick() poza pauza.
func tick(_ticks: int = 1) -> void:
	var now := Run.life_time_ticks
	var i := layer.mods.size() - 1
	while i >= 0:
		var m: Dictionary = layer.mods[i]
		if int(m["until_tick"]) > 0 and int(m["until_tick"]) <= now:
			layer.mods.remove_at(i)
			_emit_removed(m, &"expired")
		i -= 1


func stat(id: StringName) -> float:
	if not layer.has_stat(id):
		_warn_once("stat:" + id, "EffectSystem.stat: nieznany stat '%s' (data/stats.json)" % id)
		return 0.0
	return layer.value(id)


func has_stat(id: StringName) -> bool:
	return layer.has_stat(id)


## Dodaje modyfikator. duration_ticks > 0 = na czas (zegar Run.life_time_ticks). To samo zrodlo + stat + op
## odswieza poprzedni wpis (E6: ta sama karta odswieza, rozne zrodla sumuja sie). false = zly stat/op.
func add_mod(stat_id: StringName, op: StringName, value: float, source: StringName, duration_ticks: int = 0) -> bool:
	if not layer.has_stat(stat_id):
		push_error("EffectSystem.add_mod: nieznany stat '%s'" % stat_id)
		return false
	if not StatLayer.OPS.has(op):
		push_error("EffectSystem.add_mod: nieznana operacja '%s' (add|mult|layer)" % op)
		return false
	for i in range(layer.mods.size() - 1, -1, -1):
		var old: Dictionary = layer.mods[i]
		if old["source"] == source and old["stat"] == stat_id and old["op"] == op:
			layer.mods.remove_at(i)
	var until := Run.life_time_ticks + duration_ticks if duration_ticks > 0 else 0
	var m := {"stat": stat_id, "op": op, "value": value, "source": source, "until_tick": until}
	layer.mods.append(m)
	EventBus.emit(&"effect_added", {
		"source": String(source), "stat": String(stat_id), "op": String(op), "value": value,
		"duration_s": DB.balance.ticks_to_s(duration_ticks), "stat_value": layer.value(stat_id),
	})
	return true


## Usuwa wszystkie modyfikatory, flagi, hooki i ratunki zrodla. Zwraca liczbe usunietych.
func remove_source(source: StringName) -> int:
	return _remove_where(func(m: Dictionary) -> bool: return m["source"] == source)


## Usuwa efekty wszystkich zrodel z prefiksem (np. "card:", "perk:").
func remove_all(source_prefix: String) -> int:
	return _remove_where(func(m: Dictionary) -> bool: return String(m["source"]).begins_with(source_prefix))


## Flaga z flag_set (bez wpisu – baza z rejestru statow).
func has_flag(flag: StringName) -> bool:
	if flags.has(flag):
		return bool((flags[flag] as Dictionary)["value"])
	return layer.has_stat(flag) and layer.base(flag) > 0.0


## Ustawia flage (kind flag w stats.json). false = nieznana flaga.
func set_flag(flag: StringName, value: bool, source: StringName) -> bool:
	if not is_flag(flag):
		push_error("EffectSystem.set_flag: '%s' nie jest flaga (stats.json kind flag)" % flag)
		return false
	flags[flag] = {"value": value, "source": source}
	EventBus.emit(&"effect_added", {
		"source": String(source), "stat": String(flag), "op": "flag", "value": 1.0 if value else 0.0,
		"duration_s": 0.0, "stat_value": 1.0 if value else 0.0,
	})
	return true


func is_flag(id: StringName) -> bool:
	return layer.has_stat(id) and str((layer.defs[id] as Dictionary).get("kind", "")) == "flag"


## Rejestruje hook: przy zdarzeniu `event` (payload zgodny z `where`; przy `first_per` tylko pierwsze zdarzenie dla
## danej wartosci tego pola w zyciu) wykonuje `effect` ze zrodlem hooka. Zagniezdzony event_hook niedozwolony.
func add_hook(effect: Dictionary, source: StringName) -> bool:
	var event := StringName(str(effect.get("event", "")))
	var inner: Variant = effect.get("effect", {})
	if not EventBus.has_signal(event):
		push_error("EffectSystem.add_hook: zdarzenie '%s' bez sygnalu w EventBus (%s)" % [event, source])
		return false
	if not inner is Dictionary or str((inner as Dictionary).get("type", "")) in ["", "event_hook"]:
		push_error("EffectSystem.add_hook: efekt hooka pusty albo zagniezdzony event_hook (%s)" % source)
		return false
	var where: Variant = effect.get("where", {})
	var h := {
		"event": event, "effect": (inner as Dictionary).duplicate(true),
		"where": (where as Dictionary).duplicate(true) if where is Dictionary else {},
		"first_per": str(effect.get("first_per", "")), "source": source, "seen": {},
	}
	if not _handlers.has(event):
		var c := _on_event.bind(event)
		_handlers[event] = c
		EventBus.connect(event, c)
	# Wstawienie stabilne po zrodle: rowne zrodla w kolejnosci dodania.
	var at := hooks.size()
	for i in hooks.size():
		if String(hooks[i]["source"]) > String(source):
			at = i
			break
	hooks.insert(at, h)
	return true


## Pierwszy niezuzyty ratunek przy 0 piasku (oznacza zuzyty) albo {} – LifeSystem.before_death().
func take_rescue() -> Dictionary:
	for r in rescues:
		if not bool(r["used"]):
			r["used"] = true
			return r.duplicate()
	return {}


func rescues_left() -> int:
	return rescues.filter(func(r: Dictionary) -> bool: return not bool(r["used"])).size()


## Wykonuje efekt z danych zawartosci: {"type": "<id z effects_catalog.json>", …}. false = pominiety.
func apply_effect(effect: Dictionary, source: StringName) -> bool:
	var type := StringName(str(effect.get("type", "")))
	if not _is_implemented(type):
		_warn_once("type:" + type,
			"EffectSystem: typ efektu '%s' nie jest implemented (effects_catalog.json) – pominiety" % type)
		return false
	match type:
		&"stat_mod":
			var dur := DB.balance.s_to_ticks(float(effect.get("duration_s", 0.0)))
			return add_mod(StringName(str(effect.get("stat", ""))), StringName(str(effect.get("op", "add"))),
				float(effect.get("value", 0.0)), source, dur)
		&"add_sand_instant":
			var v := float(effect.get("value", 0.0))
			if v > 0.0 and bool(effect.get("kill_capped", false)):
				Hourglass.add_kill_sand(v, source)
			elif v > 0.0:
				Hourglass.add_sand(DB.balance.s_to_ticks(v), source)
			elif v < 0.0:
				Hourglass.remove_sand(DB.balance.s_to_ticks(-v), Hourglass.SOURCE_CURSE)
			return true
		&"stop_sand_timed":
			# Zatrzymana Klepsydra (D54) – nie pauza: Maszyny, fale i efekty na czas plyna.
			Hourglass.stop_for_ticks(DB.balance.s_to_ticks(float(effect.get("duration_s", 0.0))))
			return true
		&"add_blood", &"add_souls", &"add_scrap":
			Run.earn(StringName(String(type).trim_prefix("add_")), int(effect.get("value", 0)), source)
			return true
		&"flag_set":
			return set_flag(StringName(str(effect.get("flag", ""))), bool(effect.get("value", true)), source)
		&"event_hook":
			return add_hook(effect, source)
		&"extra_life_minute_once":
			rescues.append({"source": source, "value_s": float(effect.get("value", 0.0)), "used": false})
			return true
	return false


## Start zycia (M3): perki z Meta.perks_owned (zrodlo perk:<id>), aktywne Pakty (ScarTreeSystem.active_pacts)
## + ich ceny (zrodlo pact:<id>). Perk nieznany – jedno ostrzezenie, pominiety; placeholder – pominiety.
## M9 Kajdany, M11 postac. Zwraca id nalozonych perkow.
func apply_life_start() -> Array[StringName]:
	var applied: Array[StringName] = []
	var active := ScarTreeSystem.active_pacts(Run.circle)
	for id: StringName in Meta.perks_owned:
		var def := DB.get_def(&"perks", id) as PerkDef
		if def == null:
			_warn_once("perk:" + id, "EffectSystem: wyryty perk '%s' bez definicji w data/perks/ – pominiety" % id)
			continue
		if def.status == &"placeholder" or (def.is_pact() and not active.has(id)):
			continue
		for e in def.effects:
			apply_effect(e, StringName("perk:%s" % id))
		for e in def.price_effects:
			apply_effect(e, StringName("pact:%s" % id))
		applied.append(id)
	return applied


## Aktywne modyfikatory w typach JSON (UI: EffectChip – M8; boty).
func mods_json() -> Array:
	var out: Array = []
	for m in layer.mods:
		out.append({
			"stat": String(m["stat"]), "op": String(m["op"]), "value": m["value"], "source": String(m["source"]),
			"remaining_s": DB.balance.ticks_to_s(maxi(0, int(m["until_tick"]) - Run.life_time_ticks))
				if int(m["until_tick"]) > 0 else 0.0,
		})
	return out


func _remove_where(pred: Callable) -> int:
	var n := 0
	for i in range(layer.mods.size() - 1, -1, -1):
		var m: Dictionary = layer.mods[i]
		if pred.call(m):
			layer.mods.remove_at(i)
			_emit_removed(m, &"removed")
			n += 1
	for flag: StringName in flags.keys():
		var f: Dictionary = flags[flag]
		if pred.call(f):
			flags.erase(flag)
			EventBus.emit(&"effect_removed", {
				"source": String(f["source"]), "stat": String(flag), "op": "flag", "reason": "removed",
				"stat_value": 1.0 if has_flag(flag) else 0.0,
			})
			n += 1
	for i in range(hooks.size() - 1, -1, -1):
		if pred.call(hooks[i]):
			var event: StringName = hooks[i]["event"]
			hooks.remove_at(i)
			if not hooks.any(func(x: Dictionary) -> bool: return x["event"] == event):
				_disconnect_event(event)
			n += 1
	for i in range(rescues.size() - 1, -1, -1):
		if pred.call(rescues[i]):
			rescues.remove_at(i)
			n += 1
	return n


## Jedyny odbiorca sygnalu `event`: wykonuje wszystkie hooki tego zdarzenia w kolejnosci `hooks` (po zrodle).
func _on_event(payload: Dictionary, event: StringName) -> void:
	for h: Dictionary in hooks.duplicate():
		if not Run.is_alive:
			return
		if h["event"] == event and hooks.has(h):
			_run_hook(payload, h)


func _run_hook(payload: Dictionary, h: Dictionary) -> void:
	var where: Dictionary = h["where"]
	for k: Variant in where:
		if str(payload.get(k, "")) != str(where[k]):
			return
	var per := String(h["first_per"])
	if per != "":
		var key := str(payload.get(per, ""))
		var seen: Dictionary = h["seen"]
		if seen.has(key):
			return
		seen[key] = true
	var inner: Dictionary = h["effect"]
	# P-026: piasek z hooka na zdarzeniu zabojstwa (hourglass.kill_capped_events) liczy sie do limitu C3,
	# chyba ze efekt jawnie ma kill_capped: false.
	if str(inner.get("type", "")) == "add_sand_instant" and not inner.has("kill_capped") \
			and (DB.balance.get_value("hourglass.kill_capped_events", []) as Array).has(String(h["event"])):
		inner = inner.duplicate()
		inner["kill_capped"] = true
	EventBus.emit(&"effect_triggered", {
		"source": String(h["source"]), "event": String(h["event"]), "type": str(inner.get("type", "")),
	})
	apply_effect(inner, h["source"])


func _disconnect_event(event: StringName) -> void:
	if not _handlers.has(event):
		return
	var c: Callable = _handlers[event]
	_handlers.erase(event)
	if EventBus.is_connected(event, c):
		EventBus.disconnect(event, c)


func _emit_removed(m: Dictionary, reason: StringName) -> void:
	EventBus.emit(&"effect_removed", {
		"source": String(m["source"]), "stat": String(m["stat"]), "op": String(m["op"]),
		"reason": String(reason), "stat_value": layer.value(m["stat"]),
	})


static func _is_implemented(type: StringName) -> bool:
	for e: Variant in DB.effects:
		if e is Dictionary and StringName(str(e.get("id", ""))) == type:
			return str(e.get("status", "")) == "implemented"
	return false


static func _warn_once(key: String, msg: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(msg)
