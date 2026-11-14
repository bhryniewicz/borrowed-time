# Zaplecze (M4, Z3–Z5, D1, D14b): pomieszczenia z data/rooms/*.tres, stany locked / open / buildable / built,
# BUILD Zlomowiska, produkcja (Zlomowisko: amount Zlomu co every_s czasu zycia bez pauz), Klucz z wyborem celu
# (pomieszczenie / +1 Gniazdo / +1 rok – M9), Rzeznia (D249, data/sacrifices.json – czesci ciala: kazda sztuka raz
# na zycie, piasek + kara do konca zycia sumowana per sztuka; Glowa zamyka reszte albo – jako ostatnia – konczy zycie
# powodem body_gone). Otwarcie pomieszczenia naklada on_open_effects (Warsztat: build_sand_mult ×0.85 – D14b) ze zrodlem
# room:<id>. Czas na Zapleczu plynie (bez pauzy). Specyfikacja: docs/mechaniki/08_trofea_haki_zaplecze_lada.md §2.2–2.4.
# Instancja: Run.backroom.
class_name BackroomSystem
extends RefCounted

const LOCKED: StringName = &"locked"
const OPEN: StringName = &"open"
const BUILDABLE: StringName = &"buildable"
const BUILT: StringName = &"built"
const KIND_START: StringName = &"start"
const KIND_BUILD: StringName = &"build"
const KIND_KEY: StringName = &"key"
## Cele Klucza poza pomieszczeniami (D1).
const TARGET_SLOT: StringName = &"slot"
const TARGET_YEAR: StringName = &"year"
## Perki otwierajace pomieszczenia od startu (flagi z rejestru statow, M3).
const START_FLAGS := {&"scrapyard": &"room_scrapyard_built_at_start"}
const WHY_UNKNOWN: StringName = &"unknown"
const WHY_NOT_BUILDABLE: StringName = &"not_buildable"
const WHY_BUILT: StringName = &"built"
const WHY_NO_BLOOD: StringName = &"no_blood"
const WHY_NO_SOULS: StringName = &"no_souls"
const WHY_NO_KEY: StringName = &"no_key"
const WHY_NOT_LOCKED: StringName = &"not_locked"
const WHY_FLOOR_FULL: StringName = &"floor_full"
const WHY_NOT_YET: StringName = &"not_yet"
## Wszystkie sztuki tej czesci juz oddane.
const WHY_ALREADY: StringName = &"already"
## Rzeznia zamknieta (tylko przy nadpisaniu danych – od D249 kind start).
const WHY_ROOM_CLOSED: StringName = &"room_closed"
## Glowa oddana – pozostale czesci zamkniete do konca zycia (D249).
const WHY_HEAD_GONE: StringName = &"head_gone"
const PAWNSHOP: StringName = &"pawnshop"
## Powod konca zycia po oddaniu Glowy jako ostatniej czesci (D249).
const DEATH_BODY_GONE: StringName = &"body_gone"
## Licznik trwaly w Meta.totals – zycia, w ktorych zostala sama Glowa (D249, nagroda poza MVP – P29).
const TOTAL_HEAD_ONLY := "head_only"

var effects: EffectSystem
var floor_sys: FloorSystem
## id pomieszczenia -> stan (LOCKED/OPEN/BUILDABLE/BUILT).
var rooms: Dictionary = {}
## id -> czas zycia (ticki) zbudowania/otwarcia; produkcja: id -> ticki do nastepnej dostawy.
var opened_at: Dictionary = {}
var produce_left: Dictionary = {}
## Oddane sztuki czesci ciala w kolejnosci: [{part, index, sand_s, before, after, stat, head}].
var sacrificed: Array[Dictionary] = []
## D249: Glowa oddana (reszta zamknieta) / zostala sama Glowa (wszystkie inne sztuki oddane) w tym zyciu.
var head_given: bool = false
var head_only: bool = false
## Uzyte klucze w zyciu: [target] (metryka key_target_share).
var keys_used: Array[String] = []
## Gniazda dodane Kluczem w zyciu (reset przy starcie – D1 p. 4).
var key_slots: int = 0
## Feedback 14.11.2026 (C): miejsca kupione na Ladzie (+1 SLOT) w zyciu.
var bought_slots: int = 0


func _init(effect_system: EffectSystem, floor_system: FloorSystem) -> void:
	effects = effect_system
	floor_sys = floor_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Start zycia (Run.start_floor, po perkach): start -> open; build -> buildable albo built (Master's Workshop:
## flaga room_scrapyard_built_at_start / efekt room_prebuilt); key -> locked albo open (efekt room_open_start).
func start_life() -> void:
	rooms = {}
	opened_at = {}
	produce_left = {}
	sacrificed = []
	head_given = false
	head_only = false
	keys_used = []
	key_slots = 0
	bought_slots = 0
	for res: Resource in DB.all(&"rooms"):
		var def := res as RoomDef
		if def == null:
			continue
		match def.kind:
			KIND_START:
				rooms[def.id] = OPEN
			KIND_BUILD:
				rooms[def.id] = BUILDABLE
				if _perk_start(def.id, BUILT):
					_set_built(def, &"perk", {})
			KIND_KEY:
				rooms[def.id] = LOCKED
				if _perk_start(def.id, OPEN):
					_open(def, &"perk")


func tick(_ticks: int = 1) -> void:
	for id: StringName in produce_left.keys():
		produce_left[id] = int(produce_left[id]) - 1
		if int(produce_left[id]) > 0:
			continue
		var def := DB.room(id) as RoomDef
		produce_left[id] = _every_ticks(def)
		var part := StringName(str(def.produce.get("part", "")))
		var amount := roundi(DB.balance.resolve_num(def.produce.get("amount", 0)))
		Run.earn(part, amount, StringName("room:%s" % id))
		EventBus.emit(&"room_produced", {
			"room": String(id), "part": String(part), "amount": amount, "total": Run.currency_value(part),
		})


func state(id: StringName) -> StringName:
	return rooms.get(id, &"")


func is_open(id: StringName) -> bool:
	var s := state(id)
	return s == OPEN or s == BUILT


## Koszt BUILD: build_cost × backroom_upgrade_price_mult (Master's Workshop ×0.7), waluty do 5.
func build_cost(def: RoomDef) -> Dictionary:
	var out := {}
	var mult := effects.stat(&"backroom_upgrade_price_mult")
	for c: Variant in def.build_cost:
		out[str(c)] = ResolveSystem.round_currency(DB.balance.resolve_num(def.build_cost[c]) * mult)
	return out


## {ok, why}: unknown, built, not_buildable, no_blood, no_souls.
func can_build(id: StringName) -> Dictionary:
	var def := DB.room(id) as RoomDef
	if def == null:
		return _no(WHY_UNKNOWN)
	if state(id) == BUILT:
		return _no(WHY_BUILT)
	if def.kind != KIND_BUILD:
		return _no(WHY_NOT_BUILDABLE)
	var cost := build_cost(def)
	if Run.blood < int(cost.get("blood", 0)):
		return _no(WHY_NO_BLOOD)
	if Run.souls < int(cost.get("souls", 0)):
		return _no(WHY_NO_SOULS)
	return {"ok": true, "why": &""}


## BUILD (sprawdz can_build wczesniej): zaplata -> room_built {source: player}.
func build(id: StringName) -> Dictionary:
	var def := DB.room(id) as RoomDef
	var cost := build_cost(def)
	for c: String in cost:
		Run.spend(StringName(c), int(cost[c]), StringName("room:%s" % id))
	_set_built(def, &"player", cost)
	return {"room": String(id), "cost": cost}


## Cele Klucza widoczne w oknie wyboru (D1): zamkniete pomieszczenia kind key, slot, year.
func key_targets() -> Array[StringName]:
	var out: Array[StringName] = []
	for res: Resource in DB.all(&"rooms"):
		var def := res as RoomDef
		if def != null and def.kind == KIND_KEY and state(def.id) == LOCKED:
			out.append(def.id)
	out.append(TARGET_SLOT)
	out.append(TARGET_YEAR)
	return out


## Wszystkie pomieszczenia za kluczem otwarte (UI: w oknie Klucza zostaja +1 SLOT i +1 YEAR).
func all_open() -> bool:
	for res: Resource in DB.all(&"rooms"):
		var def := res as RoomDef
		if def != null and def.kind == KIND_KEY and state(def.id) == LOCKED:
			return false
	return true


## Kamien, od ktorego Klucz daje +1 YEAR (balance.json → backroom.key_year_milestone, M9).
static func key_year_milestone() -> String:
	return str(DB.balance.get_value("backroom.key_year_milestone", "M9"))


## {ok, why}: no_key, unknown, not_locked (pomieszczenie), floor_full (slot – D1), not_yet (year do M9).
func can_use_key(target: StringName) -> Dictionary:
	if Run.keys <= 0:
		return _no(WHY_NO_KEY)
	match target:
		TARGET_SLOT:
			if Run.slots_total >= _max_spots():
				return _no(WHY_FLOOR_FULL)
			return {"ok": true, "why": &""}
		TARGET_YEAR:
			# M7: add_years implemented (licznik Lat), ale Klucz → +1 YEAR dopiero z Progiem (M9 – mechaniki/08 §2.6).
			if not EffectSystem.is_implemented(&"add_years") or not DB.milestone_ready(key_year_milestone()):
				return _no(WHY_NOT_YET)
			return {"ok": true, "why": &""}
	var def := DB.room(target) as RoomDef
	if def == null or def.kind != KIND_KEY:
		return _no(WHY_UNKNOWN)
	if state(target) != LOCKED:
		return _no(WHY_NOT_LOCKED)
	return {"ok": true, "why": &""}


## Zuzywa klucz na cel (sprawdz can_use_key wczesniej) -> key_used {target, keys}; pomieszczenie -> room_opened.
func use_key(target: StringName) -> Dictionary:
	Run.keys -= 1
	keys_used.append(String(target))
	var result := {"target": String(target), "keys": Run.keys}
	match target:
		TARGET_SLOT:
			Run.slots_total += 1
			key_slots += 1
			result["slots_total"] = Run.slots_total
		TARGET_YEAR:
			effects.apply_effect({"type": "add_years", "value": 1}, &"key")
		_:
			_open(DB.room(target) as RoomDef, &"key")
	EventBus.emit(&"key_used", {
		"target": String(target), "keys": Run.keys, "slots_total": Run.slots_total,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})
	return result


# --- Rzeznia (D249) --------------------------------------------------------------------------------------------

## {ok, why}: unknown, room_closed, head_gone (Glowa oddana – reszta zamknieta), already (wszystkie sztuki oddane).
func can_sacrifice(part: StringName) -> Dictionary:
	if DB.sacrifice(part).is_empty():
		return _no(WHY_UNKNOWN)
	if not is_open(PAWNSHOP):
		return _no(WHY_ROOM_CLOSED)
	if head_given:
		return _no(WHY_HEAD_GONE)
	if parts_left(part) <= 0:
		return _no(WHY_ALREADY)
	return {"ok": true, "why": &""}


## Oddana co najmniej jedna sztuka.
func is_sacrificed(part: StringName) -> bool:
	return given_count(part) > 0


## Sztuk czesci na zycie (sacrifices.json count – sciezka balance.json, --override dziala).
static func part_count(part: StringName) -> int:
	var sp := DB.sacrifice(part)
	if sp.is_empty():
		return 0
	return maxi(0, roundi(DB.balance.resolve_num(sp.get("count", 1))))


func given_count(part: StringName) -> int:
	var n := 0
	for s: Dictionary in sacrificed:
		if s["part"] == String(part):
			n += 1
	return n


func parts_left(part: StringName) -> int:
	return maxi(0, part_count(part) - given_count(part))


static func is_head(part: StringName) -> bool:
	return bool(DB.sacrifice(part).get("head", false))


## Sztuki pozostale poza Glowa (0 = zostala sama Glowa albo cialo oddane).
func others_left() -> int:
	var n := 0
	for sp: Variant in DB.sacrifices:
		var p := StringName(str((sp as Dictionary).get("part", "")))
		if not is_head(p):
			n += parts_left(p)
	return n


## Glowa jako ostatnia czesc = smierc body_gone (bez piasku).
func is_fatal(part: StringName) -> bool:
	return is_head(part) and others_left() == 0


## Piasek za nastepna sztuke (s): sand_s × sacrifice_first_sand_mult przy pierwszej czesci w zyciu; 0 przy smierci.
func sand_for(part: StringName) -> float:
	if is_fatal(part):
		return 0.0
	var base := DB.balance.resolve_num(DB.sacrifice(part).get("sand_s", 0))
	if sacrificed.is_empty():
		base *= effects.stat(&"sacrifice_first_sand_mult")
	return base


## Oddaje jedna sztuke (sprawdz can_sacrifice wczesniej): piasek teraz (zrodlo sacrifice – nie zabojstwo, poza
## limitem C3), kara do konca zycia (zrodlo sacrifice:<part>:<n>, kary sumuja sie; zeton kind bad), bez Lat (D249)
## -> body_part_sacrificed {part, index, left, count, head, fatal, first, sand_s, stat, op, value, before, after}.
## Ostatnia sztuka poza Glowa -> head_only_reached + Meta.totals.head_only. Glowa jako ostatnia -> kwestia demona
## DEMON_BODY_GONE i GameAPI.end_life(body_gone).
func sacrifice(part: StringName) -> Dictionary:
	var sp := DB.sacrifice(part)
	var head := is_head(part)
	var fatal := is_fatal(part)
	var first := sacrificed.is_empty()
	var sand_s := sand_for(part)
	var index := given_count(part) + 1
	var effect := _sacrifice_effect(sp)
	if sp.has("chip") and not effect.is_empty():
		effect["chip"] = (sp["chip"] as Dictionary).duplicate(true)
	var stat_id := StringName(str(effect.get("stat", "")))
	var has_stat := stat_id != &"" and effects.layer.has_stat(stat_id)
	var before := effects.stat(stat_id) if has_stat else 0.0
	if sand_s > 0.0:
		Hourglass.add_sand(DB.balance.s_to_ticks(sand_s), &"sacrifice")
	if effect.has("type"):
		effects.apply_effect(effect, StringName("sacrifice:%s:%d" % [part, index]))
	var after := effects.stat(stat_id) if has_stat else 0.0
	sacrificed.append({"part": String(part), "index": index, "sand_s": sand_s, "stat": String(stat_id),
		"before": before, "after": after, "head": head})
	if head:
		head_given = true
	if Run.counter != null:
		Run.counter.refresh_ransom()
	var payload := {
		"part": String(part), "index": index, "left": parts_left(part), "count": part_count(part), "head": head,
		"fatal": fatal, "first": first, "sand_s": sand_s, "stat": String(stat_id), "op": str(effect.get("op", "")),
		"value": float(effect.get("value", 0.0)), "before": before, "after": after,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	}
	EventBus.emit(&"body_part_sacrificed", payload)
	if not head and not head_only and others_left() == 0 and parts_left(_head_part()) > 0:
		head_only = true
		Meta.totals[TOTAL_HEAD_ONLY] = int(Meta.totals.get(TOTAL_HEAD_ONLY, 0)) + 1
		EventBus.emit(&"head_only_reached", {
			"parts_given": sacrificed.size(), "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
			"total": int(Meta.totals[TOTAL_HEAD_ONLY]),
		})
		if Run.demon != null:
			Run.demon.say(DemonSystem.KIND_DIALOG, "DEMON_HEAD_ONLY")
	if fatal:
		if Run.demon != null:
			Run.demon.say(DemonSystem.KIND_DIALOG, "DEMON_BODY_GONE")
		GameAPI.end_life(DEATH_BODY_GONE)
	return payload


## Laczny piasek z czesci ciala w zyciu (s) – podsumowanie.
func sacrifice_sand_s() -> float:
	var total := 0.0
	for s: Dictionary in sacrificed:
		total += float(s["sand_s"])
	return total


func _head_part() -> StringName:
	for sp: Variant in DB.sacrifices:
		var p := StringName(str((sp as Dictionary).get("part", "")))
		if is_head(p):
			return p
	return &""


## Efekt kary z rozwiazana liczba: effect.value moze byc sciezka w balance.json
## (backroom.sacrifice.<part>.value, --override dziala – Q-090). Glowa: {} (bez kary).
func _sacrifice_effect(sp: Dictionary) -> Dictionary:
	var effect: Dictionary = (sp.get("effect", {}) as Dictionary).duplicate(true)
	if effect.has("value"):
		effect["value"] = DB.balance.resolve_num(effect["value"])
	return effect


# --- stan ------------------------------------------------------------------------------------------------------

## Mapa Zaplecza dla UI i botow (API.md §4.1 backroom).
func to_json() -> Dictionary:
	var list: Array = []
	for res: Resource in DB.all(&"rooms"):
		var def := res as RoomDef
		if def == null:
			continue
		var row := {
			"id": String(def.id), "kind": String(def.kind), "state": String(state(def.id)),
			"screen": String(def.screen_id), "screen_milestone": def.screen_milestone,
			"map_pos": [def.map_pos.x, def.map_pos.y], "art_idle": String(def.art_idle),
			"art_locked": String(def.art_locked), "art_work": String(def.art_work),
			"name_key": def.name_key, "desc_key": def.desc_key,
		}
		if def.kind == KIND_BUILD:
			row["cost"] = build_cost(def)
		if not def.produce.is_empty():
			row["produce"] = {
				"part": str(def.produce.get("part", "")),
				"amount": roundi(DB.balance.resolve_num(def.produce.get("amount", 0))),
				"every_s": DB.balance.ticks_to_s(_every_ticks(def)),
				"next_s": DB.balance.ticks_to_s(int(produce_left.get(def.id, 0))) if produce_left.has(def.id) else -1.0,
			}
		list.append(row)
	var parts: Array = []
	for sp: Variant in DB.sacrifices:
		var part := StringName(str((sp as Dictionary).get("part", "")))
		var eff := _sacrifice_effect(sp)
		var st := StringName(str(eff.get("stat", "")))
		var has_stat := st != &"" and effects.layer.has_stat(st)
		var cs := can_sacrifice(part)
		parts.append({
			"part": String(part), "count": part_count(part), "given": given_count(part), "left": parts_left(part),
			"head": is_head(part), "fatal": is_fatal(part), "sand_s": sand_for(part),
			"sand_base_s": DB.balance.resolve_num(sp.get("sand_s", 0)), "stat": String(st),
			"op": str(eff.get("op", "")), "value": eff.get("value", 0), "now": effects.stat(st) if has_stat else 0.0,
			"preview": _preview_after(eff), "locked_why": "" if bool(cs["ok"]) else String(cs["why"]),
			"name_key": str(sp.get("name_key", "")), "penalty_key": str(sp.get("penalty_key", "")),
			"penalty_args": TextFmt.args(sp.get("desc_args", {}), sp) if sp.get("desc_args", null) is Dictionary else {},
			"icon_id": str((sp.get("chip", {}) as Dictionary).get("icon_id", "")),
		})
	return {
		"rooms": list, "keys": Run.keys, "all_open": all_open(), "key_targets": key_targets().map(
			func(t: StringName) -> String: return String(t)), "key_slots": key_slots, "keys_used": keys_used.duplicate(),
		"bought_slots": bought_slots, "sacrifices": parts, "sacrificed": sacrificed.duplicate(true), "slot_max": _max_spots(),
		"head_given": head_given, "head_only": head_only, "first_sand_mult": effects.stat(&"sacrifice_first_sand_mult"),
	}


## Wartosc statu po oddaniu nastepnej sztuki (karta Rzezni „przed → po” – F9): przelicza na kopii warstwy.
func _preview_after(eff: Dictionary) -> float:
	var st := StringName(str(eff.get("stat", "")))
	if not effects.layer.has_stat(st):
		return 0.0
	var copy := StatLayer.new([])
	copy.defs = effects.layer.defs
	copy.base_overrides = effects.layer.base_overrides
	copy.mods = effects.layer.mods.duplicate()
	copy.mods.append({"stat": st, "op": StringName(str(eff.get("op", "add"))), "value": float(eff.get("value", 0.0)),
		"source": &"preview", "until_tick": 0})
	return copy.value(st)


func _perk_start(id: StringName, wanted: StringName) -> bool:
	var flag: StringName = START_FLAGS.get(id, &"")
	if flag != &"" and effects.has_flag(flag):
		return true
	var s: Dictionary = effects.start_rooms.get(id, {})
	return StringName(str(s.get("state", ""))) == wanted


func _set_built(def: RoomDef, source: StringName, cost: Dictionary) -> void:
	rooms[def.id] = BUILT
	opened_at[def.id] = Run.life_time_ticks
	if not def.produce.is_empty():
		produce_left[def.id] = _every_ticks(def)
	_apply_open_effects(def)
	EventBus.emit(&"room_built", {
		"room": String(def.id), "source": String(source), "cost": cost,
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})


func _open(def: RoomDef, by: StringName) -> void:
	rooms[def.id] = OPEN
	opened_at[def.id] = Run.life_time_ticks
	_apply_open_effects(def)
	EventBus.emit(&"room_opened", {
		"room": String(def.id), "by": String(by), "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	})


## on_open_effects z liczbami rozwiazanymi z balance.json, zrodlo room:<id> (do konca zycia).
func _apply_open_effects(def: RoomDef) -> void:
	for e in def.on_open_effects:
		var eff := e.duplicate(true)
		for k in CounterSystem.NUMERIC_FIELDS:
			if eff.has(k):
				eff[k] = DB.balance.resolve_num(eff[k])
		effects.apply_effect(eff, StringName("room:%s" % def.id))


func _every_ticks(def: RoomDef) -> int:
	return maxi(1, DB.balance.s_to_ticks(DB.balance.resolve_num(def.produce.get("every_s", 0))))


## +1 SLOT do liczby miejsc posadzki (D1): min(backroom.key_slot_max_spots, miejsca siatki).
func _max_spots() -> int:
	return mini(int(DB.balance.get_value("backroom.key_slot_max_spots", 0)), floor_sys.size())


## Limit miejsc posadzki (Klucz + Lada „+1 SLOT” lacznie – feedback 14.11.2026).
func max_spots() -> int:
	return _max_spots()


## Feedback 14.11.2026 (C): +1 miejsce na Maszyne z Lady (efekt add_floor_slot) – ten sam limit co Klucz.
## false = posadzka pelna -> nic. floor_slot_added {slots_total, source, bought}.
func add_floor_slot(source: StringName) -> bool:
	if Run.slots_total >= _max_spots():
		return false
	Run.slots_total += 1
	bought_slots += 1
	EventBus.emit(&"floor_slot_added", {"slots_total": Run.slots_total, "source": String(source),
		"bought": bought_slots, "max": _max_spots(), "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)})
	return true


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
