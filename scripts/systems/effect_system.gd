# Efekty i staty (zalazek M1). Instancja na zycie: Run.effects. Systemy czytaja staty przez Run.effects.stat(&"id").
# Typy efektow: data/effects_catalog.json (implemented: stat_mod, add_sand_instant). Typ planned/nieznany = jedno
# ostrzezenie na typ, efekt pominiety. Zrodlo zawsze z prefiksem: perk:<id>, card:<id>, shackle:<id>, character:<id>…
# Czas efektow na czas liczony w Run.life_time_ticks – stoi w pauzie (E6), plynie przy Zatrzymanej Klepsydrze.
# Specyfikacja: docs/mechaniki/API.md §EffectSystem, docs/perki/00 §5.
class_name EffectSystem
extends RefCounted

## Ostrzezenia o typach planned/nieznanych – raz na typ w procesie.
static var _warned: Dictionary = {}

var layer: StatLayer


func _init(registry: Variant = null) -> void:
	layer = StatLayer.new(registry if registry is Array else DB.stats)


## Baza statu bez modyfikatorow (np. gdy nie ma jeszcze zycia).
static func base_value(id: StringName) -> float:
	return StatLayer.new(DB.stats).value(id)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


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


## Usuwa wszystkie modyfikatory zrodla. Zwraca liczbe usunietych.
func remove_source(source: StringName) -> int:
	return _remove_where(func(m: Dictionary) -> bool: return m["source"] == source)


## Usuwa modyfikatory wszystkich zrodel z prefiksem (np. "card:").
func remove_all(source_prefix: String) -> int:
	return _remove_where(func(m: Dictionary) -> bool: return String(m["source"]).begins_with(source_prefix))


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
			if v > 0.0:
				Hourglass.add_sand(DB.balance.s_to_ticks(v), source)
			elif v < 0.0:
				Hourglass.remove_sand(DB.balance.s_to_ticks(-v), Hourglass.SOURCE_CURSE)
			return true
	return false


## Start zycia: perki, postac, Pakty, Kajdany (M3+). M1: nic.
func apply_life_start() -> void:
	pass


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
	return n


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
