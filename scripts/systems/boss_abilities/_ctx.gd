# Interfejs umiejetnosci bossa do gry (ctx) i stan, ktory zostawiaja na sali: tempo bossa, tarcza, mnoznik obrazen,
# zablokowane gniazda, zapowiedz. Umiejetnosc dostaje to jako slownik Callable (to_dict); opis: README.md.
# Wszystko, co zmienia gre, dziala tylko w trakcie walki (live); poza nia ostrzega i zwraca 0 / false.
# machine = id Maszyny (MachineInst.id), wejscie, gniazdo i komora = indeks z entrances(), nests i chambers().
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
const AbilityRng := preload("res://scripts/systems/boss_abilities/_rng.gd")
const Hold := preload("res://scripts/systems/boss_abilities/_hold.gd")
const Creatures := preload("res://scripts/systems/boss_abilities/_creatures.gd")
const SAVE_SKIP: Array[StringName] = [&"rng"]
## sand_removed.source, currency_changed.source i wpis w phase.time_sources.
const SOURCE: StringName = &"boss_ability"
const FIRED: StringName = &"boss_ability_fired"

var boss: String = ""
## Trwa walka z bossem.
var live: bool = false
var shield: bool = false
var speed_mult: float = 1.0
var speed_until: int = 0
var taken_mult: float = 1.0
var taken_until: int = 0
## Indeks gniazda -> tick Run.life_time_ticks, do ktorego jest zablokowane.
var nests: Dictionary = {}
## Tempo wszystkich stworow poza bossem.
var creatures_mult: float = 1.0
var creatures_until: int = 0
## Polisa: id stwora -> tick konca; pulapki zadaja mu × cover_mult, zaklecia pelne obrazenia.
var cover: Dictionary = {}
var cover_mult: float = 1.0
## Skutki na czas od tego bossa: id Maszyny -> {disable | slow: tick konca}. Po nich restore_machine poznaje swoje.
var put: Dictionary = {}
## Trwajace zapowiedzi od najstarszej: [{ability, text_key, args, until}]; jedna na umiejetnosc.
var told: Array = []
var rng: AbilityRng = AbilityRng.new()


## Slownik dla umiejetnosci: nazwa -> Callable; rng = obiekt.
func to_dict() -> Dictionary:
	return {
		"boss_hp": boss_hp, "boss_hp_max": boss_hp_max, "heal_boss": heal_boss, "boss_pos": boss_pos,
		"boss_entrance": boss_entrance, "set_boss_speed_mult": set_boss_speed_mult,
		"set_creatures_speed_mult": set_creatures_speed_mult, "teleport_boss_to_entrance": teleport_boss_to_entrance,
		"entrances": entrances, "machines": machines, "disable_machine": disable_machine,
		"slow_machine": slow_machine, "hold_machine": hold_machine, "release_machine": release_machine,
		"restore_machine": restore_machine, "block_nest": block_nest, "unblock_nest": unblock_nest,
		"free_nests": free_nests, "spawn_creatures": spawn_creatures, "spawn_creature": spawn_creature,
		"creature": Creatures.info, "remove_creature": remove_creature, "creatures_near": Creatures.near,
		"heal_creatures": heal_creatures, "insure_creatures": _insure, "steal_time": steal_time,
		"add_time": add_time,
		"time_left": Hourglass.sand_s, "souls": func() -> int: return Run.souls, "coins": func() -> int: return Run.blood,
		"take_souls": take_souls, "take_coins": take_coins, "drain_chamber": drain_chamber, "chambers": chambers,
		"set_boss_shield": set_boss_shield, "set_damage_taken_mult": set_damage_taken_mult, "rng": rng,
		"hold": func() -> bool: return _can("hold") and Hold.start(), "unhold": Hold.stop, "held": Hold.on,
		"spins_cost": Hold.spins_cost, "can_spin": Hold.can_spin,
		"emit": emit_event, "announce": announce, "cancel_announce": cancel_announce,
	}


# --- boss ------------------------------------------------------------------------------------------------------

## Boss na sali albo czekajacy na pierscien (null = nie ma).
func victim() -> VictimSystem.VictimInst:
	var p := Run.phase
	if p.boss_out != null or p.boss_id < 0:
		return p.boss_out
	return Run.chute.victim_at_ring(p.boss_id)


func boss_hp() -> float:
	var v := victim()
	return v.hp if v != null else 0.0


func boss_hp_max() -> float:
	var v := victim()
	return float(v.hp_max) if v != null else 0.0


## Leczy o n punktow (najwyzej do pelna) -> boss_healed. Zwraca, ile przybylo. Nie wola on_hp_changed.
func heal_boss(n: float) -> float:
	var v := victim()
	if not _can("heal_boss") or v == null or v.hp <= 0.0:
		return 0.0
	var before := v.hp
	v.hp = minf(v.hp_max, v.hp + maxf(0.0, n))
	Run.phase.boss_hp = TrapSystem.points(v)
	if v.hp > before:
		EventBus.emit(&"boss_healed", {"victim": v.id, "kind": String(v.boss), "amount": v.hp - before,
			"hp": Run.phase.boss_hp, "hp_max": v.hp_max}.merged(RoomLayout.where(v)))
	return v.hp - before


## Stopy bossa w px swiata; Vector2.INF = nie ma go na drodze.
func boss_pos() -> Vector2:
	var v := victim()
	return RoomLayout.pos(v) if v != null and v.path_id != &"" else Vector2.INF


## Indeks wejscia bossa tej hordy, znany juz przed PLAY (po teleporcie nowe); -1 = nie ma go albo pietro bez drog.
func boss_entrance() -> int:
	var path := String(Run.phase.boss_path)
	if path == "":
		path = str(Run.phase.entry().get("boss_path", ""))
	for e: Dictionary in entrances():
		if e["path_id"] == path:
			return int(e["index"])
	return -1


## Tempo marszu × mult (0 = stoi) przez s sekund; kolejne wywolanie zastepuje poprzednie.
func set_boss_speed_mult(mult: float, s: float) -> bool:
	if not _can("set_boss_speed_mult"):
		return false
	speed_mult = maxf(0.0, mult)
	speed_until = _until(s)
	_apply_speed()
	return true


## Boss staje na progu wejscia i idzie nim od nowa -> boss_teleported.
func teleport_boss_to_entrance(index: int) -> bool:
	var v := victim()
	var list := entrances()
	if not _can("teleport_boss_to_entrance") or index < 0 or index >= list.size() or v == null or v.path_id == &"":
		return false
	var from := RoomLayout.where(v)
	v.path_id = StringName(str(list[index]["path_id"]))
	v.dist = 0.0
	Run.phase.boss_path = v.path_id
	EventBus.emit(&"boss_teleported", {"victim": v.id, "kind": String(v.boss), "entrance": index, "from": from}
		.merged(RoomLayout.where(v)))
	return true


## Niewrazliwosc na wszystko, az do set_boss_shield(false) albo konca walki -> boss_shield_changed.
func set_boss_shield(on: bool) -> bool:
	if not _can("set_boss_shield"):
		return false
	_shield(on)
	return true


## Boss dostaje × mult obrazen przez s sekund (0.5 = polowe, 2 = podwojne); zastepuje poprzednie.
func set_damage_taken_mult(mult: float, s: float) -> bool:
	if not _can("set_damage_taken_mult"):
		return false
	taken_mult = maxf(0.0, mult)
	taken_until = _until(s)
	return true


## TrapSystem.hurt: przez ile mnozyc obrazenia tego stwora; spell = nie z pulapki.
func damage_factor(v: VictimSystem.VictimInst, spell: bool = false) -> float:
	if not live:
		return 1.0
	if v.id != Run.phase.boss_id:
		return cover_mult if not spell and int(cover.get(v.id, 0)) > Run.life_time_ticks else 1.0
	return 0.0 if shield else taken_mult


# --- sala ------------------------------------------------------------------------------------------------------

## Wszystkie wejscia pietra: [{index, path_id, x, y, active (idzie nim ta horda)}]; bez drog [].
func entrances() -> Array:
	var out: Array = []
	if not RoomLayout.on():
		return out
	var used: Array = Run.phase.entry().get("paths", [])
	for id: StringName in RoomLayout.path_ids(Run.phase.depth):
		var at := RoomLayout.point_at(id, 0.0)
		out.append({"index": out.size(), "path_id": String(id), "x": at.x, "y": at.y, "active": used.has(String(id))})
	return out


## [{index (id Maszyny), nest, x, y, def, tier, cost (Krew + Dusze), hp, hp_max, alive, disabled}].
func machines() -> Array:
	return Run.machines.instances.map(func(m: MachineSystem.MachineInst) -> Dictionary:
		var def := DB.machine(m.def_id) as MachineDef
		var at := RoomLayout.nest_pos(m.cells[0]) if Run.floor_sys.nested else Run.floor_sys.cell_to_px(m.cells[0])
		return {"index": m.id, "nest": m.cells[0], "x": at.x, "y": at.y, "def": String(m.def_id), "tier": m.tier,
			"cost": def.cost_blood + def.cost_souls, "hp": m.hp, "hp_max": m.hp_max,
			"alive": not MachineHealth.is_broken(m), "disabled": Reach.is_disabled(m)})


## Maszyna stoi przez s sekund (jak cios disable). false = zepsuta, niewrazliwa albo nie ma jej.
func disable_machine(index: int, s: float) -> bool:
	return _can("disable_machine") and _disrupt(index, Reach.DISABLE, s, 0.0)


## Trzyma Maszyne do release_machine, awarii albo konca walki, bez machine_disrupted: slow 1 = stoi, mniej = pracuje
## o tyle wolniej. Mozna wolac co tick. false = zepsuta, niewrazliwa albo nie ma jej.
func hold_machine(index: int, slow: float = 1.0) -> bool:
	if not _can("hold_machine") or slow <= 0.0 or not _can_touch(index):
		return false
	Reach.hold(Run.machines.get_inst(index), minf(slow, 1.0))
	return true


## Koniec hold_machine; skutki na czas zostaja. false = nie byla trzymana.
func release_machine(index: int) -> bool:
	var m := Run.machines.get_inst(index)
	if not _can("release_machine") or m == null or not (m.held_off or m.held_slow > 0.0):
		return false
	Reach.hold(m, 0.0)
	return true


## Zdejmuje z Maszyny wszystko od tego bossa: hold, disable i slow (skutki stworow zostaja). false = nie ma jej.
func restore_machine(index: int) -> bool:
	if not _can("restore_machine") or Run.machines.get_inst(index) == null:
		return false
	_restore(index)
	return true


## Maszyna pracuje wolniej o pct (0–1) przez s sekund (jak cios slow).
func slow_machine(index: int, pct: float, s: float) -> bool:
	return _can("slow_machine") and _disrupt(index, Reach.SLOW, s, clampf(pct, 0.0, 1.0))


## Na gniezdzie nic nie stanie przez s sekund, a Maszyna, ktora na nim stoi, jest na ten czas wylaczona
## -> nest_blocked.
func block_nest(index: int, s: float) -> bool:
	if not _can("block_nest") or index < 0 or index >= Run.floor_sys.size() or s <= 0.0:
		return false
	nests[index] = maxi(_until(s), int(nests.get(index, 0)))
	var on := Run.floor_sys.cells[index]
	if on != FloorSystem.FREE:
		_disrupt(on, Reach.DISABLE, s, 0.0)
	EventBus.emit(&"nest_blocked", {"boss": boss, "nest": index, "duration_s": s, "machine": on})
	return true


## Koniec blokady przed czasem; Maszyna na tym gniezdzie wraca do pracy. false = nie bylo zablokowane.
func unblock_nest(index: int) -> bool:
	if not _can("unblock_nest") or not is_nest_blocked(index):
		return false
	var until := int(nests[index])
	nests.erase(index)
	var on := Run.floor_sys.cells[index]
	if on != FloorSystem.FREE and int((put.get(on, {}) as Dictionary).get(Reach.DISABLE, 0)) == until:
		_end_timed(Run.machines.get_inst(on), Reach.DISABLE)
	return true


func is_nest_blocked(index: int) -> bool:
	return int(nests.get(index, 0)) > Run.life_time_ticks


## Puste, niezablokowane gniazda: [{index, x, y}].
func free_nests() -> Array:
	var out: Array = []
	for i in Run.floor_sys.size():
		if Run.floor_sys.cells[i] == FloorSystem.FREE and not is_nest_blocked(i):
			var at := RoomLayout.nest_pos(i) if Run.floor_sys.nested else Run.floor_sys.cell_to_px(i)
			out.append({"index": i, "x": at.x, "y": at.y})
	return out


## Dodatkowe stwory przed reszta hordy: weight = id z data/victims ("" = losowy z pietra), entrance -1 = losowe
## z wejsc tej hordy. Staja na wolnych pierscieniach, reszta czeka w kolejce. Zwraca, ile doszlo.
func spawn_creatures(weight: String, count: int, entrance: int = -1) -> int:
	if not _can("spawn_creatures") or count <= 0:
		return 0
	if weight != "" and DB.victim(StringName(weight)) == null:
		push_warning("boss_abilities/%s: nieznany stwor '%s'" % [boss, weight])
		return 0
	var list := entrances()
	for _i in count:
		var path := ""
		if not list.is_empty():
			path = str(list[entrance]["path_id"]) if entrance >= 0 and entrance < list.size() \
				else str(rng.pick(Run.chute.WavePaths.used(Run.phase.entry())))
		var kind := weight if weight != "" else String(Run.victims.roll_weight())
		Run.chute.spawns.push_front({"weight": kind, "path_id": path})
	Run.phase.queue += count
	return count


## Jeden stwor przed reszta hordy, jak w spawn_creatures, ale znany z gory: hp = jego zycie (0 = zwykle). Zwraca jego id
## (juz teraz, choc moze jeszcze czekac na pierscien) albo -1. Dalej: creature(id), remove_creature(id).
func spawn_creature(weight: String, entrance: int = -1, hp: float = 0.0) -> int:
	if spawn_creatures(weight, 1, entrance) <= 0:
		return -1
	return Creatures.name_first(hp)


## Znika bez zabojstwa i lupu (z sali, aresztu albo kolejki). false = juz go nie ma.
func remove_creature(id: int) -> bool:
	return _can("remove_creature") and Creatures.remove(id)


## Kazdy ranny stwor (bez bossa) najwyzej px od `at` odzyskuje pct (0–1) pelnego zycia. Zwraca id uleczonych.
func heal_creatures(at: Vector2, px: float, pct: float) -> Array:
	return Creatures.heal(at, px, pct) if _can("heal_creatures") else []


## Tempo marszu wszystkich stworow poza bossem × mult przez s sekund, takze tych, ktore dopiero wejda; zastepuje
## poprzednie.
func set_creatures_speed_mult(mult: float, s: float) -> bool:
	if not _can("set_creatures_speed_mult"):
		return false
	creatures_mult = maxf(0.0, mult)
	creatures_until = _until(s)
	_apply_speed()
	return true


# --- zasoby gracza ---------------------------------------------------------------------------------------------

## Zabiera s sekund z zegara -> sand_removed (source boss_ability). Zwraca, ile naprawde ubylo.
func steal_time(s: float) -> float:
	return DB.balance.ticks_to_s(Hourglass.remove_sand(DB.balance.s_to_ticks(s), SOURCE)) if _can("steal_time") else 0.0


## Oddaje s sekund (np. gracz przerwal kradziez). false = zrodla nie ma w phase.time_sources.
func add_time(s: float) -> bool:
	return _can("add_time") and Hourglass.add_sand(DB.balance.s_to_ticks(s), SOURCE)


## Zabiera do n Dusz; zwraca, ile zabral.
func take_souls(n: int) -> int:
	return _take(&"souls", n) if _can("take_souls") else 0


## Zabiera do n Monet (waluta blood); zwraca, ile zabral.
func take_coins(n: int) -> int:
	return _take(&"blood", n) if _can("take_coins") else 0


## Komory automatu bojowego: [{index, id (zaklecie), have, need, ready}].
func chambers() -> Array:
	var list := Run.battle.meters_json()
	return range(list.size()).map(func(i: int) -> Dictionary: return {"index": i}.merged(list[i]))


## Oproznia komore, takze gotowa -> battle_chamber_drained. Zwraca, ile symboli przepadlo.
func drain_chamber(index: int) -> int:
	var list := chambers()
	if not _can("drain_chamber") or index < 0 or index >= list.size():
		return 0
	var c: Dictionary = list[index]
	Run.battle.meters.erase(c["id"])
	Run.battle.trigger.ready.erase(c["id"])
	EventBus.emit(&"battle_chamber_drained", {"boss": boss, "index": index, "spell": c["id"], "lost": c["have"],
		"was_ready": c["ready"], "meters": Run.battle.meters_json()})
	return int(c["have"])


# --- zdarzenia -------------------------------------------------------------------------------------------------

## event = nazwa sygnalu EventBus (leci on, z dopisanym boss) albo nazwa umiejetnosci -> boss_ability_fired
## {boss, ability: event, ...data}.
func emit_event(event: StringName, data: Dictionary = {}) -> void:
	if EventBus.has_signal(event):
		EventBus.emit(event, {"boss": boss, "ability": boss}.merged(data, true))
	else:
		EventBus.emit(FIRED, {"boss": boss, "ability": String(event)}.merged(data, true))


## Zapowiedz w walce na s sekund przed skutkiem (skutek odpala sama umiejetnosc) -> boss_ability_announced.
## args.ability = nazwa umiejetnosci, domyslnie text_key; ta sama zastepuje swoja poprzednia zapowiedz.
func announce(text_key: String, args: Dictionary = {}, s: float = 0.0) -> void:
	if not _can("announce"):
		return
	var ability := str(args.get("ability", text_key))
	cancel_announce(ability)
	told.append({"ability": ability, "text_key": text_key, "args": args.duplicate(true), "until": _until(s)})
	EventBus.emit(&"boss_ability_announced", {"boss": boss, "ability": ability, "text_key": text_key,
		"args": args.duplicate(true), "lead_s": s})


## Skutek odwolany (np. gracz go przerwal): zapowiedz znika od razu.
func cancel_announce(ability: String) -> void:
	told = told.filter(func(a: Dictionary) -> bool: return a["ability"] != ability)


# --- hub -------------------------------------------------------------------------------------------------------

func tick() -> void:
	var now := Run.life_time_ticks
	if speed_until <= now:
		speed_mult = 1.0
	if taken_until <= now:
		taken_mult = 1.0
	if creatures_until <= now:
		creatures_mult = 1.0
	told = told.filter(func(a: Dictionary) -> bool: return int(a["until"]) > now)
	for i: int in nests.keys():
		if not is_nest_blocked(i):
			nests.erase(i)
	for id: int in cover.keys():
		if int(cover[id]) <= now:
			cover.erase(id)
	_apply_speed()


## Koniec walki: znika wszystko, co zostawila umiejetnosc.
func clear() -> void:
	Hold.stop()
	_shield(false)
	live = false
	speed_mult = 1.0
	speed_until = 0
	taken_mult = 1.0
	taken_until = 0
	creatures_mult = 1.0
	creatures_until = 0
	cover = {}
	cover_mult = 1.0
	nests = {}
	told = []
	if Run.machines != null:
		for m: MachineSystem.MachineInst in Run.machines.instances:
			_restore(m.id)
	put = {}
	if Run.phase != null:
		_apply_speed()


## Pola obok id, preview i state w run.phase.boss.ability.
func to_json() -> Dictionary:
	var all := told.map(func(a: Dictionary) -> Dictionary:
		return {"ability": a["ability"], "text_key": a["text_key"], "args": (a["args"] as Dictionary).duplicate(true),
			"left_s": _left_s(int(a["until"]))})
	return {"active": live, "held": Hold.on(), "announced": all.back() if not all.is_empty() else {}, "announced_all": all,
		"shield": shield, "speed_mult": speed_mult, "creatures_speed_mult": creatures_mult,
		"damage_taken_mult": taken_mult, "blocked_nests": nests.keys().filter(is_nest_blocked).map(
			func(i: int) -> Dictionary: return {"index": i, "left_s": _left_s(int(nests[i]))})}


# --- wewnetrzne ------------------------------------------------------------------------------------------------

func _can(what: String) -> bool:
	if not live:
		push_warning("boss_abilities/%s: %s poza walka – pominiete" % [boss, what])
	return live


## insure_creatures: te stwory dostaja od pulapek × mult obrazen przez s sekund (zaklecia bija pelna sila); zastepuje
## poprzednia polise.
func _insure(ids: Array, mult: float, s: float) -> bool:
	if not _can("insure_creatures"):
		return false
	cover = {}
	cover_mult = maxf(0.0, mult)
	for id: int in ids:
		cover[id] = _until(s)
	return true


func _shield(on: bool) -> void:
	if shield != on:
		shield = on
		EventBus.emit(&"boss_shield_changed", {"boss": boss, "on": on, "victim": Run.phase.boss_id})


func _apply_speed() -> void:
	var v := victim()
	if v != null and v.path_id != &"":
		v.speed = RoomLayout.speed_of(v) * speed_mult
	for c: VictimSystem.VictimInst in Creatures.on_floor():
		if c.path_id != &"":
			c.speed = RoomLayout.speed_of(c) * creatures_mult


func _disrupt(id: int, effect: StringName, s: float, pct: float) -> bool:
	if s <= 0.0 or not _can_touch(id):
		return false
	var m := Run.machines.get_inst(id)
	Reach.disrupt(m, effect, DB.balance.s_to_ticks(s), pct, {"victim": Run.phase.boss_id, "weight": "", "boss": boss})
	var mine: Dictionary = put.get_or_add(id, {})
	mine[effect] = maxi(_until(s), int(mine.get(effect, 0)))
	return true


## Maszyna jest, dziala i nie jest niewrazliwa.
static func _can_touch(id: int) -> bool:
	var m := Run.machines.get_inst(id)
	return m != null and not MachineHealth.is_broken(m) and m.immune_until <= Run.life_time_ticks


func _restore(id: int) -> void:
	var m := Run.machines.get_inst(id)
	Reach.hold(m, 0.0)
	_end_timed(m, Reach.DISABLE)
	_end_timed(m, Reach.SLOW)


## Konczy skutek na czas, jesli jego koniec wyznaczyl ten boss (dluzszy cios stwora zostaje).
func _end_timed(m: MachineSystem.MachineInst, effect: StringName) -> void:
	var mine: Dictionary = put.get(m.id, {})
	if not mine.has(effect):
		return
	var until := int(mine[effect])
	mine.erase(effect)
	if effect == Reach.DISABLE and m.disabled_until == until:
		m.disabled_until = 0
	elif effect == Reach.SLOW and m.slowed_until == until:
		m.slowed_until = 0
		m.slow_pct = 0.0


static func _take(currency: StringName, n: int) -> int:
	var taken := clampi(n, 0, Run.currency_value(currency))
	Run.spend(currency, taken, SOURCE)
	return taken


static func _until(s: float) -> int:
	return Run.life_time_ticks + DB.balance.s_to_ticks(s)


static func _left_s(until: int) -> float:
	return DB.balance.ticks_to_s(maxi(0, until - Run.life_time_ticks))
