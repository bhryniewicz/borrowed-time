# Efekty i staty. Instancja na zycie: Run.effects. Systemy czytaja staty przez Run.effects.stat(&"id").
# Typy efektow: data/effects_catalog.json (implemented: stat_mod, add_sand_instant – M1; M3: stop_sand_timed,
# add_blood/add_souls/add_scrap, flag_set, event_hook, extra_life_minute_once). Typ planned/nieznany = jedno
# ostrzezenie na typ, efekt pominiety. Zrodlo zawsze z prefiksem: perk:<id>, pact:<id> (cena Paktu), card:<id>…
# Start zycia (M3): apply_life_start() naklada perki z Meta.perks_owned (+ aktywne Pakty i ich ceny).
# Hooki (event_hook) lacza sie z EventBus przy nalozeniu i rozlaczaja w dispose() / remove_source().
# Czas efektow na czas liczony w Run.life_time_ticks – stoi w pauzie (E6), plynie przy Zatrzymanej Klepsydrze.
# M4: zetony EffectChip (mod z polem chip: Lada – Laska; Warsztat; kary Kaplicy) i boosty jednej Maszyny
# (machine_boost_timed – Szal) z boost_started/boost_ended; typy add_crystal(_start), room_prebuilt, room_open_start,
# timed_stat_mod, machine_boost_timed, ransom_step, counter_item_unlock. active_chips() -> HUD i boty.
# M6: hire_helper (Run.helpers.hire), start_with_helper (start_helpers -> HelperSystem.start_life).
# M7: add_years, years_stream (Run.years_sys), free_envelope (Run.free_envelopes), choir_to_helper_free (Rozaniec –
# Run.trophies.offer_rosary), souls_interest (Lichwiarz w Chorze: +value × Dusze w dol do round_to, max cap).
# M8 (Karty Losu): mody na ladunki (charges + on + where – zuzywa system-wlasciciel przez consume(on, ctx)), op set,
# stat_ctx (mody z where liczone w kontekscie lupu), zegary bez statu (timers: Goraca Passa, Pozyczka – delayed,
# zeton z licznikiem) i typy M8_TYPES (_apply_m8). Liczby w efekcie moga byc sciezka balance.json (cards.*) –
# resolve_numbers() przed wykonaniem (--override dziala).
# M9 (Kajdany, Lada za Lata): periodic (co every_s czasu zycia efekt – Zlodziej Lat, Zardzewiale Tryby), once_per_life
# (event_hook z limitem uses), seal_shackle / break_shackle / last_chance_arm (YearsSystem) – _apply_m9.
# M10 (drzewko Maszyny): upgrade_stat_mod (zrodlo node:<id>), cycle_double – _apply_m10; source_total(prefix, stat)
# = wklad zrodel w stat (TOTAL w panelu drzewka).
# Feedback 14.11.2026: add_floor_slot (Lada +1 SLOT – BackroomSystem.add_floor_slot), machine_temper (HARTOWANIE –
# MachineSystem.temper) – _apply_m4.
# Specyfikacja: docs/mechaniki/API.md §EffectSystem, docs/perki/00 §5, docs/mechaniki/10 §5.
class_name EffectSystem
extends RefCounted

## Typy M7 (Lata, Trofea, Szczegolni w Chorze) – _apply_m7.
const M7_TYPES: Array[StringName] = [&"add_years", &"years_stream", &"free_envelope", &"choir_to_helper_free",
	&"souls_interest"]

## Typy M8 (Karty Losu, D109) – _apply_m8.
const M8_TYPES: Array[StringName] = [&"sand_rate_mult_timed", &"machine_speed_timed", &"verdict_speed_timed",
	&"next_n_loot_mult", &"next_n_verdict_kills_blood_mult", &"next_trial_points", &"streak_freeze_timed",
	&"streak_reset", &"machine_stall_timed", &"summon_next_victim", &"shuffle_rings", &"delayed", &"set", &"add_key",
	&"choir_remove_random", &"dismantle_weakest", &"shield_bad_card"]
## Typy M9 (Lata, Kajdany) – _apply_m9.
const M9_TYPES: Array[StringName] = [&"periodic", &"once_per_life", &"seal_shackle", &"break_shackle",
	&"last_chance_arm"]
## Typy feedbacku 14.11.2026 (Lada +1 SLOT, HARTOWANIE) i D256 (dlug Daniny: tribute_debt, sand_on_credit) – _apply_fb.
const FB_TYPES: Array[StringName] = [&"add_floor_slot", &"machine_temper", &"tribute_debt", &"sand_on_credit"]
## Typy M10 (drzewko Maszyny) – _apply_m10.
const M10_TYPES: Array[StringName] = [&"upgrade_stat_mod", &"cycle_double"]
## Pola efektu, ktore moga byc sciezka balance.json (resolve_numbers).
const NUMERIC_KEYS: Array[String] = ["value", "duration_s", "n", "charges", "delay_s", "value_mult", "min_tier",
	"count", "every_s", "uses", "mult"]
## Zdarzenia zuzycia ladunkow (stat_mod charges + on) – kto woluje consume(): ResolveSystem (loot, trial),
## EnvelopeSystem (envelope_buy, bad_card), MachineSystem (crystal_insert).
const ON_LOOT: StringName = &"loot"
const ON_TRIAL: StringName = &"trial"
const ON_ENVELOPE_BUY: StringName = &"envelope_buy"
const ON_CRYSTAL_INSERT: StringName = &"crystal_insert"
const ON_BAD_CARD: StringName = &"bad_card"
const CHARGE_EVENTS: Array[StringName] = [&"loot", &"trial", &"envelope_buy", &"crystal_insert", &"bad_card"]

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
## M4: boosty jednej Maszyny na czas: {id, machine, value, source, until_tick, chip}. Ten sam id na tej samej
## Maszynie odswieza; MachineSystem.speed(m) = Π value aktywnych boostow Maszyny.
var machine_boosts: Array[Dictionary] = []
## M4: pomieszczenia na start z efektow room_prebuilt / room_open_start: room -> "built" | "open" (+ source).
var start_rooms: Dictionary = {}
## M4: pozycje Lady odblokowane efektem counter_item_unlock: item -> source.
var unlocked_items: Dictionary = {}
## M5: cele schematow spelnione na start (schematic_goal_met – Remembered Drawing): [{tier, family, source}];
## family "" = wybor gracza (Meta.perk_choices) albo rodzina Maszyny startowej. MARTWE od 21.12.2026 (cele schematow
## usuniete – nic nie czyta; typ zostaje dla perka remembered_drawing).
var schematic_goals: Array[Dictionary] = []
## M6: pomocnicy na start zycia (start_with_helper – Pact of the Flock; M11 Zegarmistrz): [{class, perk, source}];
## class "choice" = Meta.perk_choices[perk] albo wg rodziny Maszyny startowej. Czyta HelperSystem.start_life.
var start_helpers: Array[Dictionary] = []
## M8: zegary bez statu (zeton z licznikiem; opcjonalny efekt na koniec – delayed): {id, source, until_tick, chip,
## effect}. Ten sam id + zrodlo odswieza (E6). Koniec -> boost_ended {reason: expired} (+ efekt).
var timers: Array[Dictionary] = []
## M9: efekty cykliczne (periodic – Zlodziej Lat, Zardzewiale Tryby): {source, every, left, effect}. Czas zycia
## (stoi w pauzie); remove_source je zdejmuje.
var periodics: Array[Dictionary] = []


func _init(registry: Variant = null) -> void:
	layer = StatLayer.new(registry if registry is Array else DB.stats)


## Baza statu bez modyfikatorow (np. gdy nie ma jeszcze zycia).
static func base_value(id: StringName) -> float:
	return StatLayer.new(DB.stats).value(id)


func runs_in_pause() -> bool:
	return false


## M12 (zapis zycia): po odtworzeniu stanu (SaveCodec) podlacza hooki do EventBus – podlaczenia nie sa zapisywane.
func after_load() -> void:
	for h in hooks:
		var event := StringName(str(h["event"]))
		if not _handlers.has(event) and EventBus.has_signal(event):
			var c := _on_event.bind(event)
			_handlers[event] = c
			EventBus.connect(event, c)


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
	var j := machine_boosts.size() - 1
	while j >= 0:
		var b: Dictionary = machine_boosts[j]
		if int(b["until_tick"]) <= now:
			machine_boosts.remove_at(j)
			_emit_boost_ended(b, &"expired")
		j -= 1
	for pe: Dictionary in periodics.duplicate():
		if not periodics.has(pe) or not Run.is_alive:
			continue
		pe["left"] = int(pe["left"]) - 1
		if int(pe["left"]) > 0:
			continue
		pe["left"] = int(pe["every"])
		EventBus.emit(&"effect_triggered", {"source": String(pe["source"]), "event": "periodic",
			"type": str((pe["effect"] as Dictionary).get("type", ""))})
		apply_effect(pe["effect"], pe["source"])
	for t: Dictionary in timers.duplicate():
		if int(t["until_tick"]) > now or not timers.has(t):
			continue
		timers.erase(t)
		_emit_boost_ended({"id": t["id"], "machine": -1, "source": t["source"]}, &"expired")
		var eff: Dictionary = t["effect"]
		if not eff.is_empty() and Run.is_alive:
			EventBus.emit(&"effect_triggered", {
				"source": String(t["source"]), "event": "delayed", "type": str(eff.get("type", "")),
			})
			apply_effect(eff, t["source"])


func stat(id: StringName) -> float:
	if not layer.has_stat(id):
		_warn_once("stat:" + id, "EffectSystem.stat: nieznany stat '%s' (data/stats.json)" % id)
		return 0.0
	return layer.value(id)


## Wartosc statu w kontekscie (M8): mody z where {currency?, family?} licza sie tylko przy zgodnym ctx.
func stat_ctx(id: StringName, ctx: Dictionary) -> float:
	if not layer.has_stat(id):
		_warn_once("stat:" + id, "EffectSystem.stat_ctx: nieznany stat '%s' (data/stats.json)" % id)
		return 0.0
	return layer.value(id, ctx)


func has_stat(id: StringName) -> bool:
	return layer.has_stat(id)


## Dodaje modyfikator. duration_ticks > 0 = na czas (zegar Run.life_time_ticks). To samo zrodlo + stat + op
## odswieza poprzedni wpis (E6: ta sama karta odswieza, rozne zrodla sumuja sie). false = zly stat/op.
## chip (M4, opcjonalnie): {id, label_key, icon_id, kind: good|bad} – zeton EffectChip; przy duration_ticks > 0
## dodatkowo boost_started / boost_ended.
## M8: charges > 0 = mod na ladunki – dziala, dopoki ladunki > 0; zuzywa consume(on, ctx) (on z CHARGE_EVENTS);
## where {currency?, family?} – mod liczy sie tylko w zgodnym kontekscie (stat_ctx) i zuzywa tylko przy zgodnym ctx.
func add_mod(stat_id: StringName, op: StringName, value: float, source: StringName, duration_ticks: int = 0,
		chip: Dictionary = {}, charges: int = 0, on: StringName = &"", where: Dictionary = {}) -> bool:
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
	if not chip.is_empty():
		m["chip"] = chip.duplicate(true)
	if charges > 0:
		if not CHARGE_EVENTS.has(on):
			push_error("EffectSystem.add_mod: ladunki bez znanego 'on' (%s) – %s" % [on, CHARGE_EVENTS])
			return false
		m["charges"] = charges
		m["charges_total"] = charges
		m["on"] = on
	if not where.is_empty():
		m["where"] = where.duplicate(true)
	layer.mods.append(m)
	EventBus.emit(&"effect_added", {
		"source": String(source), "stat": String(stat_id), "op": String(op), "value": value,
		"duration_s": DB.balance.ticks_to_s(duration_ticks), "stat_value": layer.value(stat_id),
		"charges": charges, "on": String(on), "where": where.duplicate(true),
	})
	if not chip.is_empty() and (duration_ticks > 0 or charges > 0):
		EventBus.emit(&"boost_started", {
			"id": str(chip.get("id", "")), "source": String(source), "machine": -1, "stat": String(stat_id),
			"value": value, "duration_s": DB.balance.ticks_to_s(duration_ticks), "charges": charges,
		})
	return true


## M8: zuzywa ladunek kazdej grupy (zrodlo + on) z modem pasujacym do ctx (where ⊆ ctx). Grupa = wszystkie mody tego
## zrodla z tym samym on (Pelna Garsc: Krew i Dusze – jeden licznik). 0 ladunkow -> mod usuniety (effect_removed
## {reason: spent}). Zwraca liczbe zuzytych grup.
func consume(on: StringName, ctx: Dictionary = {}) -> int:
	var groups: Dictionary = {}
	for m in layer.mods:
		if int(m.get("charges", 0)) > 0 and m.get("on", &"") == on and StatLayer.where_ok(m, ctx):
			groups[m["source"]] = true
	if groups.is_empty():
		return 0
	for i in range(layer.mods.size() - 1, -1, -1):
		var m2: Dictionary = layer.mods[i]
		if not groups.has(m2["source"]) or m2.get("on", &"") != on or int(m2.get("charges", 0)) <= 0:
			continue
		m2["charges"] = int(m2["charges"]) - 1
		if int(m2["charges"]) <= 0:
			layer.mods.remove_at(i)
			_emit_removed(m2, &"spent")
	for src: Variant in groups:
		EventBus.emit(&"charge_used", {"source": String(src), "on": String(on), "left": charges_left(src, on),
			"ctx": ctx.duplicate(true)})
	return groups.size()


## Ladunki grupy (zrodlo + on) – 0, gdy brak.
func charges_left(source: StringName, on: StringName) -> int:
	var n := 0
	for m in layer.mods:
		if m["source"] == source and m.get("on", &"") == on:
			n = maxi(n, int(m.get("charges", 0)))
	return n


## M8: zegar bez statu (zeton z licznikiem; effect – wykonany na koniec, np. splata Pozyczki). Ten sam id + zrodlo
## odswieza. duration_ticks <= 0 – nic.
func add_timer(id: StringName, source: StringName, duration_ticks: int, chip: Dictionary = {},
		effect: Dictionary = {}) -> bool:
	if duration_ticks <= 0:
		return false
	for i in range(timers.size() - 1, -1, -1):
		if timers[i]["id"] == id and timers[i]["source"] == source:
			timers.remove_at(i)
	timers.append({"id": id, "source": source, "until_tick": Run.life_time_ticks + duration_ticks,
		"chip": chip.duplicate(true), "effect": effect.duplicate(true)})
	EventBus.emit(&"boost_started", {
		"id": str(chip.get("id", id)), "source": String(source), "machine": -1, "stat": "", "value": 0.0,
		"duration_s": DB.balance.ticks_to_s(duration_ticks),
	})
	return true


## Liczby efektu (NUMERIC_KEYS) podane jako sciezka balance.json -> liczba (rekurencyjnie dla effect).
static func resolve_numbers(effect: Dictionary) -> Dictionary:
	var out := effect.duplicate(true)
	for k: String in NUMERIC_KEYS:
		if out.get(k, null) is String or out.get(k, null) is StringName:
			out[k] = DB.balance.resolve_num(str(out[k]), 0.0)
	if out.get("effect", null) is Dictionary:
		out["effect"] = resolve_numbers(out["effect"])
	return out


## M4: boost jednej Maszyny na czas (Szal). Ten sam id na tej samej Maszynie odswieza licznik (E6); rozne
## Maszyny – osobno. value = mnoznik tempa pracy (1.5 = 1,5× szybciej). false = zly czas/wartosc.
func add_machine_boost(id: StringName, machine: int, value: float, source: StringName, duration_ticks: int,
		chip: Dictionary = {}) -> bool:
	if duration_ticks <= 0 or value <= 0.0:
		push_error("EffectSystem.add_machine_boost: czas i wartosc musza byc > 0 (%s)" % source)
		return false
	for i in range(machine_boosts.size() - 1, -1, -1):
		var old: Dictionary = machine_boosts[i]
		if old["id"] == id and int(old["machine"]) == machine:
			machine_boosts.remove_at(i)
	var b := {
		"id": id, "machine": machine, "value": value, "source": source,
		"until_tick": Run.life_time_ticks + duration_ticks, "chip": chip.duplicate(true),
	}
	machine_boosts.append(b)
	EventBus.emit(&"boost_started", {
		"id": String(id), "source": String(source), "machine": machine, "stat": "", "value": value,
		"duration_s": DB.balance.ticks_to_s(duration_ticks),
	})
	return true


## Mnoznik tempa pracy Maszyny z aktywnych boostow (1.0 = bez boostu).
func machine_speed(machine: int) -> float:
	var v := 1.0
	for b in machine_boosts:
		if int(b["machine"]) == machine:
			v *= float(b["value"])
	return v


## Usuwa boosty Maszyny (rozbiorka) – boost_ended {reason: removed}.
func remove_machine_boosts(machine: int) -> void:
	for i in range(machine_boosts.size() - 1, -1, -1):
		var b: Dictionary = machine_boosts[i]
		if int(b["machine"]) == machine:
			machine_boosts.remove_at(i)
			_emit_boost_ended(b, &"removed")


## Zetony pod klepsydra (EffectChip) i plakietki kar (PenaltyBadge): modyfikatory z polem chip + boosty Maszyn.
## [{id, source, label_key, icon_id, kind (good/bad), stat, value, remaining_s (0 = do konca zycia), permanent,
## machine (-1 = globalny)}] – kolejnosc: najpierw na czas (rosnaco wg remaining_s), potem stale (kolejnosc dodania).
func active_chips() -> Array:
	var timed: Array = []
	var permanent: Array = []
	for m in layer.mods:
		if not m.has("chip"):
			continue
		var c := _chip_json(m["chip"], m["source"], int(m["until_tick"]), -1)
		c["stat"] = String(m["stat"])
		c["value"] = m["value"]
		c["charges"] = int(m.get("charges", 0))
		(permanent if bool(c["permanent"]) else timed).append(c)
	for t in timers:
		if (t["chip"] as Dictionary).is_empty():
			continue
		var ct := _chip_json(t["chip"], t["source"], int(t["until_tick"]), -1)
		ct["stat"] = ""
		ct["value"] = 0.0
		ct["charges"] = 0
		var te: Dictionary = t["effect"]
		if str(te.get("type", "")) == "add_sand_instant" and float(te.get("value", 0.0)) < 0.0:
			ct["debt_s"] = -float(te["value"])
		timed.append(ct)
	for b in machine_boosts:
		var c2 := _chip_json(b["chip"], b["source"], int(b["until_tick"]), int(b["machine"]))
		c2["id"] = str((b["chip"] as Dictionary).get("id", b["id"]))
		c2["stat"] = ""
		c2["value"] = b["value"]
		c2["charges"] = 0
		timed.append(c2)
	timed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["remaining_s"]) < float(b["remaining_s"]) or \
			(is_equal_approx(float(a["remaining_s"]), float(b["remaining_s"])) and int(a["machine"]) < int(b["machine"])))
	return timed + permanent


func _chip_json(chip: Dictionary, source: StringName, until_tick: int, machine: int) -> Dictionary:
	return {
		"id": str(chip.get("id", "")), "source": String(source), "label_key": str(chip.get("label_key", "")),
		"icon_id": str(chip.get("icon_id", "")), "kind": str(chip.get("kind", "good")), "machine": machine,
		"permanent": until_tick <= 0,
		"remaining_s": DB.balance.ticks_to_s(maxi(0, until_tick - Run.life_time_ticks)) if until_tick > 0 else 0.0,
		"args": TextFmt.args(chip["label_args"]) if chip.get("label_args", null) is Dictionary else {},
	}


## Usuwa wszystkie modyfikatory, flagi, hooki i ratunki zrodla. Zwraca liczbe usunietych.
func remove_source(source: StringName) -> int:
	return _remove_where(func(m: Dictionary) -> bool: return m["source"] == source)


## Usuwa efekty wszystkich zrodel z prefiksem (np. "card:", "perk:").
func remove_all(source_prefix: String) -> int:
	return _remove_where(func(m: Dictionary) -> bool: return String(m["source"]).begins_with(source_prefix))


## M10: wklad zrodel z prefiksem w stat (TOTAL w drzewku Maszyny – UI nie liczy sam): Σ (value − 1) dla mult,
## Σ value dla add; set – ostatnia wartosc (zastepuje sume). Bez kontekstu where i bez clampu (surowy wklad).
func source_total(prefix: String, stat_id: StringName) -> float:
	var total := 0.0
	for m in layer.mods:
		if m["stat"] != stat_id or not String(m["source"]).begins_with(prefix):
			continue
		match m["op"]:
			&"mult", &"layer":
				total += float(m["value"]) - 1.0
			&"set":
				total = float(m["value"])
			_:
				total += float(m["value"])
	return total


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
		"uses": int(effect.get("uses", 0)),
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
func apply_effect(effect_in: Dictionary, source: StringName) -> bool:
	var type := StringName(str(effect_in.get("type", "")))
	if not is_implemented(type):
		_warn_once("type:" + type,
			"EffectSystem: typ efektu '%s' nie jest implemented (effects_catalog.json) – pominiety" % type)
		return false
	var effect := resolve_numbers(effect_in)
	match type:
		&"stat_mod":
			var dur := DB.balance.s_to_ticks(float(effect.get("duration_s", 0.0)))
			var chip0: Variant = effect.get("chip", {})
			var where0: Variant = effect.get("where", {})
			return add_mod(StringName(str(effect.get("stat", ""))), StringName(str(effect.get("op", "add"))),
				float(effect.get("value", 0.0)), source, dur, chip0 if chip0 is Dictionary else {},
				int(effect.get("charges", 0)), StringName(str(effect.get("on", ""))),
				where0 if where0 is Dictionary else {})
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
	# M4–M9: reszta typow (krysztaly, Zaplecze, Lada, pomocnicy, Lata, Trofea, Karty Losu, Kajdany).
	if M9_TYPES.has(type) or M10_TYPES.has(type) or FB_TYPES.has(type):
		return _apply_m9(type, effect, source)
	return _apply_m4(type, effect, source)


## Typy M10 (drzewko Maszyny): upgrade_stat_mod (wezel – zrodlo node:<id>, stat_mod bez czasu i ladunkow),
## cycle_double (+value do double_cycle_chance_pct).
func _apply_m10(type: StringName, effect: Dictionary, source: StringName) -> bool:
	if type == &"cycle_double":
		return add_mod(&"double_cycle_chance_pct", &"add", float(effect.get("value", 0.0)), source)
	return add_mod(StringName(str(effect.get("stat", ""))), StringName(str(effect.get("op", "add"))),
		float(effect.get("value", 0.0)), source)


## Typy M8 (Karty Losu). false = efekt nie zadzialal (brak celu) – EnvelopeSystem/HandSystem stosuje wtedy
## FateCardDef.fallback_card (Zgaszona Swieca → Sypki Piasek, Rozbiorka → Glod Demona).
func _apply_m8(type: StringName, effect: Dictionary, source: StringName) -> bool:
	var chip_v: Variant = effect.get("chip", {})
	var chip: Dictionary = chip_v if chip_v is Dictionary else {}
	var dur := DB.balance.s_to_ticks(float(effect.get("duration_s", 0.0)))
	var v := float(effect.get("value", 0.0))
	match type:
		&"sand_rate_mult_timed":
			return add_mod(&"sand_rate_mult", &"mult", v, source, dur, chip)
		&"machine_speed_timed":
			return add_mod(&"machine_cycle_mult", &"mult", v, source, dur, chip)
		&"verdict_speed_timed":
			return add_mod(StringName("machine_cycle_mult_%s" % str(effect.get("family", "verdict"))), &"mult", v,
				source, dur, chip)
		&"next_n_loot_mult", &"next_n_verdict_kills_blood_mult":
			var where := {}
			if type == &"next_n_verdict_kills_blood_mult":
				where = {"currency": "blood", "family": "verdict"}
			for k: String in ["currency", "family"]:
				if str(effect.get(k, "")) != "":
					where[k] = str(effect[k])
			return add_mod(&"card_loot_mult", &"mult", v, source, 0, chip, maxi(1, int(effect.get("n", 1))), ON_LOOT,
				where)
		&"next_trial_points":
			return add_mod(&"trial_survive_add", &"add", v, source, 0, chip, maxi(1, int(effect.get("n", 1))), ON_TRIAL)
		&"set":
			var charges := int(effect.get("charges", 0))
			var on := StringName(str(effect.get("on", "")))
			if charges > 0 and on == &"":
				on = ON_TRIAL
			return add_mod(StringName(str(effect.get("stat", ""))), &"set", v, source, dur, chip, charges, on)
		&"shield_bad_card":
			return add_mod(&"bad_card_shield", &"add", 1.0, source, 0, chip, maxi(1, int(effect.get("charges", 1))),
				ON_BAD_CARD)
	return _apply_m8_actions(type, effect, source, chip, dur)


## Typy M8 – akcje systemow (Passa, Maszyny, Zsyp, Chor, Klucz, zegary).
func _apply_m8_actions(type: StringName, effect: Dictionary, source: StringName, chip: Dictionary, dur: int) -> bool:
	match type:
		&"streak_freeze_timed":
			if Run.streak != null:
				Run.streak.freeze_until_tick = maxi(Run.streak.freeze_until_tick, Run.life_time_ticks + dur)
				add_timer(&"streak_freeze", source, dur, chip)
			return Run.streak != null
		&"streak_reset":
			if Run.streak != null:
				Run.streak.reset()
			return Run.streak != null
		&"machine_stall_timed":
			return Run.machines != null and Run.machines.stall(StringName(str(effect.get("target", "random_active"))),
				dur, source, chip, StringName(str(effect.get("stream", MachineSystem.ENVELOPES_STREAM))))
		&"summon_next_victim":
			return Run.chute != null and Run.chute.summon(StringName(str(effect.get("weight", ""))),
				float(effect.get("value_mult", 1.0)), source)
		&"shuffle_rings":
			return Run.chute != null and Run.chute.shuffle_rings(source)
		&"delayed":
			var inner: Variant = effect.get("effect", {})
			var ok := inner is Dictionary and not (inner as Dictionary).is_empty()
			if not ok:
				push_error("EffectSystem: delayed bez effect (%s)" % source)
			return ok and add_timer(&"delayed", source, DB.balance.s_to_ticks(float(effect.get("delay_s", 0.0))),
				chip, inner)
		&"add_key":
			var n := int(effect.get("value", 0))
			Run.add_keys(n, source)
			return n > 0
		&"choir_remove_random":
			return Run.survivors != null and Run.survivors.choir_remove_random(source)
		&"dismantle_weakest":
			return Run.machines != null and Run.machines.dismantle_weakest(int(effect.get("min_tier",
				DB.balance.get_value("cards.torn_down_min_tier", 0))), source)
	return false


## Typy M9 (Lata, Kajdany): periodic, once_per_life, seal_shackle, break_shackle {shackle}, last_chance_arm.
func _apply_m9(type: StringName, effect: Dictionary, source: StringName) -> bool:
	if M10_TYPES.has(type):
		return _apply_m10(type, effect, source)
	if FB_TYPES.has(type):
		return _apply_fb(type, effect, source)
	match type:
		&"periodic":
			var inner: Variant = effect.get("effect", {})
			var every := DB.balance.s_to_ticks(float(effect.get("every_s", 0.0)))
			if not inner is Dictionary or (inner as Dictionary).is_empty() or every <= 0:
				push_error("EffectSystem: periodic bez effect albo every_s <= 0 (%s)" % source)
				return false
			periodics.append({"source": source, "every": every, "left": every, "effect": (inner as Dictionary).duplicate(true)})
			return true
		&"once_per_life":
			var e := effect.duplicate(true)
			e["uses"] = maxi(1, int(effect.get("uses", 1)))
			return add_hook(e, source)
		&"seal_shackle":
			return Run.years_sys != null and Run.years_sys.arm_seal(source)
		&"break_shackle":
			return Run.years_sys != null and Run.years_sys.break_shackle(StringName(str(effect.get("shackle", ""))), source)
		&"last_chance_arm":
			return Run.years_sys != null and Run.years_sys.arm_last_chance(source)
	return false


## Typy M7 (Lata, Trofea, Szczegolni w Chorze).
func _apply_m7(type: StringName, effect: Dictionary, source: StringName) -> bool:
	match type:
		&"add_years":
			if Run.years_sys == null:
				return false
			var yv := float(effect.get("value", 0.0))
			if yv < 0.0:
				Run.years_sys.remove_years(-yv, source)
			else:
				Run.years_sys.add_years(yv, source)
			return true
		&"years_stream":
			return Run.years_sys != null and Run.years_sys.add_stream(float(effect.get("value", 0.0)),
				float(effect.get("every_s", 0.0)), int(effect.get("count", 0)), source) >= 0
		&"free_envelope":
			var n := int(effect.get("value", 0))
			if n <= 0:
				return false
			Run.free_envelopes += n
			return true
		&"choir_to_helper_free":
			if Run.trophies == null:
				return false
			Run.trophies.offer_rosary(int(effect.get("value", 1)), float(effect.get("fallback_sand_s", 0.0)), source)
			return true
		&"souls_interest":
			var raw := float(Run.souls) * float(effect.get("value", 0.0))
			var step := float(DB.balance.get_value("resolve.round_to", 1))
			var amount := int(floorf(raw / step + ResolveSystem.EPS) * step) if step > 0.0 else floori(raw)
			var cap := float(effect.get("cap", 0.0))
			if cap > 0.0:
				amount = mini(amount, int(cap))
			if amount > 0:
				Run.earn(&"souls", amount, source)
			return true
	return false


## Typy M4 (krysztaly, Zaplecze, Lada, zetony), M5 (schematic_goal_met) i M6 (pomocnicy) – wydzielone z apply_effect.
func _apply_m4(type: StringName, effect: Dictionary, source: StringName) -> bool:
	if type == &"hire_helper" or type == &"start_with_helper" or type == &"chute_upgrade" or M7_TYPES.has(type) \
			or M8_TYPES.has(type):
		return _apply_m6(type, effect, source)
	match type:
		&"add_crystal", &"add_crystal_start":
			var cid := StringName(str(effect.get("crystal", "")))
			if DB.crystal(cid) == null:
				push_error("EffectSystem: nieznany krysztal '%s' (%s)" % [cid, source])
				return false
			Run.add_crystal(cid, int(effect.get("count", 1)), source, bool(effect.get("machines_only", false)))
			return true
		&"room_prebuilt", &"room_open_start":
			start_rooms[StringName(str(effect.get("room", "")))] = {
				"state": "built" if type == &"room_prebuilt" else "open", "source": source,
			}
			return true
		&"timed_stat_mod":
			var chip: Variant = effect.get("chip", {})
			return add_mod(StringName(str(effect.get("stat", ""))), StringName(str(effect.get("op", "add"))),
				float(effect.get("value", 0.0)), source, DB.balance.s_to_ticks(float(effect.get("duration_s", 0.0))),
				chip if chip is Dictionary else {})
		&"machine_boost_timed":
			var chip2: Variant = effect.get("chip", {})
			return add_machine_boost(StringName(str(effect.get("boost", ""))), int(effect.get("machine", -1)),
				float(effect.get("value", 1.0)), source, DB.balance.s_to_ticks(float(effect.get("duration_s", 0.0))),
				chip2 if chip2 is Dictionary else {})
		&"ransom_step":
			return Run.counter != null and Run.counter.add_ransom_level(source)
		&"counter_item_unlock":
			unlocked_items[StringName(str(effect.get("item", "")))] = source
			return true

		&"schematic_goal_met":
			# M5: Remembered Drawing – martwe od 21.12.2026 (nic nie czyta schematic_goals).
			schematic_goals.append({"tier": int(effect.get("tier", 0)), "family": str(effect.get("family", "")),
				"source": String(source)})
			return true
	return false


## Feedback 14.11.2026: add_floor_slot (Lada „+1 SLOT” – limit wspolny z Kluczem), machine_temper (HARTOWANIE –
## params.machine z Lady).
func _apply_fb(type: StringName, effect: Dictionary, source: StringName) -> bool:
	if type == &"tribute_debt" or type == &"sand_on_credit":
		return _apply_credit(type, effect, source)
	if type == &"add_floor_slot":
		return Run.backroom != null and Run.backroom.add_floor_slot(source)
	return Run.machines != null and Run.machines.temper(int(effect.get("machine", -1)), source)


## D256 (decyzja autora 15.11.2026): tribute_debt {count, mult} – dlug na nastepne Daniny (TributeSystem.add_debt);
## sand_on_credit {value, count, mult} – +value s piasku teraz (Hourglass.add_sand, poza limitem zabojstw) i ten sam
## dlug (Godzina na Kredyt, Dluga Noc). false (nic nie dodane) przy wylaczonej Daninie albo count <= 0.
func _apply_credit(type: StringName, effect: Dictionary, source: StringName) -> bool:
	if Run.tribute == null or not Run.tribute.enabled() or int(effect.get("count", 0)) <= 0:
		return false
	if not Run.tribute.add_debt(int(effect.get("count", 0)), float(effect.get("mult", 1.0)), source):
		return false
	if type == &"sand_on_credit":
		Hourglass.add_sand(DB.balance.s_to_ticks(float(effect.get("value", 0.0))), source)
	return true


## Z08 (D207, D220): Tlum / Sito / kucie pierscieni tylko z Lady – CounterSystem juz zaplacil. false = max.
func _chute_upgrade(effect: Dictionary, source: StringName) -> bool:
	var path := StringName(str(effect.get("path", "")))
	if Run.chute == null or Run.chute.next_level(path).is_empty():
		return false
	Run.chute.apply_level(path, source)
	return true


## Typy M6 (pomocnicy): hire_helper – najem z Lady (CounterSystem dopisuje price/currency/machine do efektu),
## start_with_helper – pomocnik na start (HelperSystem.start_life czyta start_helpers).
func _apply_m6(type: StringName, effect: Dictionary, source: StringName) -> bool:
	if M7_TYPES.has(type):
		return _apply_m7(type, effect, source)
	if M8_TYPES.has(type):
		return _apply_m8(type, effect, source)
	if type == &"chute_upgrade":
		return _chute_upgrade(effect, source)
	if type == &"hire_helper":
		return Run.helpers != null and Run.helpers.hire(StringName(str(effect.get("class", ""))),
			int(effect.get("price", 0)), StringName(str(effect.get("currency", ""))), int(effect.get("machine", -1)))
	var perk := String(source).trim_prefix("perk:") if String(source).begins_with("perk:") else ""
	start_helpers.append({"class": str(effect.get("class", "")), "perk": perk, "source": String(source)})
	return true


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
			"charges": int(m.get("charges", 0)), "on": String(m.get("on", &"")),
			"where": (m.get("where", {}) as Dictionary).duplicate(true),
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
	for i in range(schematic_goals.size() - 1, -1, -1):
		if pred.call(schematic_goals[i]):
			schematic_goals.remove_at(i)
			n += 1
	for i in range(start_helpers.size() - 1, -1, -1):
		if pred.call(start_helpers[i]):
			start_helpers.remove_at(i)
			n += 1
	for i in range(rescues.size() - 1, -1, -1):
		if pred.call(rescues[i]):
			rescues.remove_at(i)
			n += 1
	for i in range(machine_boosts.size() - 1, -1, -1):
		var b: Dictionary = machine_boosts[i]
		if pred.call(b):
			machine_boosts.remove_at(i)
			_emit_boost_ended(b, &"removed")
			n += 1
	for i in range(periodics.size() - 1, -1, -1):
		if pred.call(periodics[i]):
			periodics.remove_at(i)
			n += 1
	for i in range(timers.size() - 1, -1, -1):
		var t: Dictionary = timers[i]
		if pred.call(t):
			timers.remove_at(i)
			_emit_boost_ended({"id": t["id"], "machine": -1, "source": t["source"]}, &"removed")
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
	# M9: once_per_life – hook z limitem wykonan (uses > 0); po ostatnim znika.
	if int(h.get("uses", 0)) > 0:
		h["uses"] = int(h["uses"]) - 1
		if int(h["uses"]) <= 0:
			var ev: StringName = h["event"]
			hooks.erase(h)
			if not hooks.any(func(x: Dictionary) -> bool: return x["event"] == ev):
				_disconnect_event(ev)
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
	if m.has("chip") and (int(m["until_tick"]) > 0 or m.has("on")):
		_emit_boost_ended({"id": (m["chip"] as Dictionary).get("id", ""), "machine": -1, "source": m["source"]}, reason)


func _emit_boost_ended(b: Dictionary, reason: StringName) -> void:
	EventBus.emit(&"boost_ended", {
		"id": str(b["id"]), "source": String(b["source"]), "machine": int(b["machine"]), "reason": String(reason),
	})


## Typ efektu ma status implemented w effects_catalog.json (Lada: pozycja z typem planned = NOT YET).
static func is_implemented(type: StringName) -> bool:
	for e: Variant in DB.effects:
		if e is Dictionary and StringName(str(e.get("id", ""))) == type:
			return str(e.get("status", "")) == "implemented"
	return false


static func _warn_once(key: String, msg: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(msg)
