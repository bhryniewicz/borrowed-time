# Walka pulapek ze stworami w petli pietra (25.12.2026, decyzja autora: Maszyny = pulapki). Stworzenia stoja na
# pierscieniach (ChuteSystem.rings), pulapki to Maszyny z MachineDef.effect. Liczby: data/machines/*.tres,
# data/victims/*.tres (hp), balance.json phase.creature i phase.traps. Instancja: Run.traps.
# Kolejka: stwor laduje (arm: hp, dojscie walk_s), dochodzi do swojej pulapki (MachineHealth.assignments) i ja bije.
# Pulapka w fali i hordzie laduje sie co work_time_s (MachineInst.work_left_ticks); naladowana bez celu czeka.
# Aury (MachineDef.AURAS, work_time_s 0) dzialaja, dopoki pulapka stoi sprawna.
# Obrazenia = damage × krysztaly × (1 + premie sasiadow + Archiwum) × trap_damage_mult × stan stwora (taken_mult).
# Krysztaly (CrystalDef, rodziny MachineDef.FAMILIES): trap_rate_mult – czas miedzy uderzeniami (aura: sila / wartosc);
#   trap_power_pct – obrazenia, a bez nich sila efektu; trap_double_chance – drugie uderzenie od razu (aura: sila);
#   trap_reach_add – cele albo zasieg sasiedztwa (efekt na cala sale: sila, phase.traps.reach_power_pct).
# Zasieg (27.12.2026): efekt z phase.paths.range_px dziala do tylu px od gniazda – pulapki z celami na stwory, a
#   wspierajace (NEIGHBOR_EFFECTS) na Maszyny; reszta na cala sale. Pierwszy cel = najdluzsza przebyta droga. Zaklecia i
#   umiejetnosci zasiegu nie maja (umiejetnosc „w sasiedztwie” = Maszyny w zasiegu).
# Umiejetnosci specjalne pulapek, bariery i strefy, stany stworow i wzmocnienia pulapek: pole field
#   (scripts/systems/trap_abilities/field.gd).
# Zdarzenia: trap_hit, trap_effect, enemy_killed (boss dodatkowo boss_hit, boss_killed – PhaseSystem).
class_name TrapSystem
extends RefCounted

const Field := preload("res://scripts/systems/trap_abilities/field.gd")
const TimeBomb := preload("res://scripts/systems/time_bomb.gd")
const Wanted := preload("res://scripts/systems/wanted_letter.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const Level := preload("res://scripts/systems/machine_level.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
const STREAM: StringName = &"traps"
const SOURCE_PREFIX := "trap:"
const CAUSE_TRAP: StringName = &"trap"
const CAUSE_EXECUTE: StringName = &"execute"
const CAUSE_SPELL: StringName = &"spell"
const NO_MACHINE := -1
## Zasieg z krysztalow dokłada pulapkom wspierajacym zasiegu, tym z lista celow – cele, reszcie – sile.
const NEIGHBOR_EFFECTS: Array[StringName] = [&"buff_neighbors", &"shield_neighbors", &"taunt", &"repair_neighbors",
	&"immune_neighbors", &"share_damage"]
const TARGET_EFFECTS: Array[StringName] = [&"single", &"splash", &"chain", &"beam", &"hold", &"execute"]

## Premia Archiwum Grzechow zebrana na tym pietrze (0.1 = +10% obrazen wszystkich pulapek).
var stack_bonus: float = 0.0
var field: Field = Field.new()


## Czekanie na PLAY: pulapki po fali przechodza w spoczynek (walki i tak nie ma).
func runs_in_pause() -> bool:
	return not Hourglass.is_blocked()


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	var fighting := Run.phase.is_fighting()
	for m: MachineSystem.MachineInst in Run.machines.instances.duplicate():
		if MachineHealth.is_broken(m):
			continue
		if m.doomed:
			Run.machines.dismantle(m.id, MachineSystem.CAUSE_CURSE)
		else:
			Run.machines.set_working(m, fighting)
	if not fighting:
		return
	var pace := 1.0 - slow()
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if not v.is_held():
			_walk(v, field.walk_pace(v, pace))
	field.tick()
	for m in active():
		_charge(m)


## Tick marszu: droga i czas, po ktorym stwor zaczyna bic (liczy sie dopiero od wejscia na sale).
static func _walk(v: VictimSystem.VictimInst, pace: float) -> void:
	if v.dist >= 0.0:
		v.walk_left = maxf(0.0, v.walk_left - pace)
	v.dist += v.speed * DB.balance.tick_seconds * pace


## PhaseSystem: nowe pietro.
func enter_floor() -> void:
	stack_bonus = 0.0
	field.leave_battle()


# --- odczyt ----------------------------------------------------------------------------------------------------

static func def_of(m: MachineSystem.MachineInst) -> MachineDef:
	return DB.machine(m.def_id) as MachineDef


## Pulapki, ktore teraz dzialaja: sprawne i niezaciete.
static func active() -> Array[MachineSystem.MachineInst]:
	return Run.machines.instances.filter(func(m: MachineSystem.MachineInst) -> bool:
		return not MachineHealth.is_broken(m) and not Run.machines.is_stalled(m))


static func active_with(effect: StringName) -> Array[MachineSystem.MachineInst]:
	return active().filter(func(m: MachineSystem.MachineInst) -> bool: return def_of(m).effect == effect)


## Sprawne Maszyny, na ktore dziala pulapka wspierajaca.
static func neighbors(m: MachineSystem.MachineInst) -> Array[MachineSystem.MachineInst]:
	return _covered(m, MachineHealth.working())


## Zepsute Maszyny w zasiegu pulapki.
static func broken_near(m: MachineSystem.MachineInst) -> Array[MachineSystem.MachineInst]:
	return _covered(m, Run.machines.instances.filter(MachineHealth.is_broken))


## Ktore z `from` stoja w zasiegu Maszyny (bez niej): gniazda – px (range_of; 0 = cala sala), dawna siatka – reach w
## polach.
static func _covered(m: MachineSystem.MachineInst, from: Array[MachineSystem.MachineInst]
		) -> Array[MachineSystem.MachineInst]:
	if not RoomLayout.on():
		var fields := def_of(m).reach + reach_add(m)
		return from.filter(func(o: MachineSystem.MachineInst) -> bool:
			return o != m and Run.floor_sys.distance(m.cells[0], o.cells[0]) <= fields)
	var far := range_of(m)
	return from.filter(func(o: MachineSystem.MachineInst) -> bool:
		return o != m and (far <= 0.0 or Run.floor_sys.nest_px(m.cells[0], o.cells[0]) <= far))


static func reach_add(m: MachineSystem.MachineInst) -> int:
	return roundi(m.crystal_value(&"trap_reach_add"))


## Zasieg w px od gniazda (0 = cala sala); wspierajacym krysztaly dodaja phase.paths.reach_add_px za punkt.
static func range_of(m: MachineSystem.MachineInst) -> float:
	var def := def_of(m)
	var out := def_range(def)
	return out + reach_add(m) * _num("paths.reach_add_px") if out > 0.0 and NEIGHBOR_EFFECTS.has(def.effect) else out


static func def_range(def: MachineDef) -> float:
	return _num("paths.range_px.%s" % def.effect) if RoomLayout.on() else 0.0


static func in_range(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> bool:
	var far := range_of(m)
	return far <= 0.0 or RoomLayout.pos(v).distance_to(RoomLayout.nest_pos(m.cells[0])) <= far


## Mnoznik krysztalow i poziomu Maszyny na obrazenia albo sile efektu (aura liczy tez tempo i druga szanse).
static func crystal_power(m: MachineSystem.MachineInst) -> float:
	var def := def_of(m)
	var out := 1.0 + m.crystal_value(&"trap_power_pct") + Level.power_add(m)
	if MachineDef.AURAS.has(def.effect):
		out *= (1.0 + m.crystal_value(&"trap_double_chance")) / m.crystal_value(&"trap_rate_mult", 1.0)
	if not NEIGHBOR_EFFECTS.has(def.effect) and not TARGET_EFFECTS.has(def.effect):
		out *= 1.0 + reach_add(m) * _num("traps.reach_power_pct")
	return out


## Sila efektu z krysztalami; ulamki (oslona, spowolnienie, prog zycia) nie przekrocza phase.traps.fraction_cap.
static func power(m: MachineSystem.MachineInst) -> float:
	var def := def_of(m)
	if def.effect == &"chain":
		return def.power
	var out := def.power * crystal_power(m)
	if MachineDef.AURAS.has(def.effect):  # spowolniona aura slabnie, bo nie ma czego ladowac
		out *= 1.0 - Reach.slow_pct(m)
	return minf(out, _num("traps.fraction_cap")) if MachineDef.FRACTION_EFFECTS.has(def.effect) else out


## Czas trwania efektu; gdy efekt nie ma sily, krysztaly go wydluzaja.
static func effect_ticks(m: MachineSystem.MachineInst) -> int:
	var def := def_of(m)
	return DB.balance.s_to_ticks(def.effect_s * (crystal_power(m) if def.power <= 0.0 else 1.0))


## Spowolnienie na sali (najsilniejszy Zegar Pokuty albo dym Czyszczenia ogolnego; 0 = brak).
static func slow() -> float:
	return maxf(_strongest(active_with(&"slow")), Run.battle.smoke.slow())


## Czesc ciosu, ktora zdejmuje oslona Maszyny (najsilniejszy Projektor w zasiegu).
static func shield(m: MachineSystem.MachineInst) -> float:
	return _strongest(active_with(&"shield_neighbors").filter(
		func(t: MachineSystem.MachineInst) -> bool: return neighbors(t).has(m)))


## Premia do obrazen: sasiednie Mlyny + Archiwum + wzmocnienie might.
func bonus(m: MachineSystem.MachineInst) -> float:
	var out := stack_bonus + field.machine_mod(m, &"might")
	for t in active_with(&"buff_neighbors"):
		if neighbors(t).has(m):
			out += power(t)
	return out


## Obrazenia jednego uderzenia (bez stanu stwora).
func hit_damage(m: MachineSystem.MachineInst) -> float:
	return def_of(m).damage * crystal_power(m) * (1.0 + bonus(m)) * Run.effects.stat(&"trap_damage_mult")


## Mnoznik obrazen umiejetnosci pulapki (premie bez krysztalow – te dzialaja na zwykle uderzenia).
func ability_power(m: MachineSystem.MachineInst) -> float:
	return (1.0 + bonus(m)) * Run.effects.stat(&"trap_damage_mult")


## Czas miedzy uderzeniami w tickach (0 = aura); boosty i pomocnik przyspieszaja uplyw (MachineSystem.speed).
static func interval_ticks(m: MachineSystem.MachineInst) -> int:
	var def := def_of(m)
	if def.work_time_s <= 0.0:
		return 0
	return maxi(1, DB.balance.s_to_ticks(def.work_time_s * Run.effects.stat(&"machine_cycle_mult")
		* Run.effects.stat(StringName("machine_cycle_mult_%s" % m.family)) * m.crystal_value(&"trap_rate_mult", 1.0)))


## Punkty zycia stwora do pokazania (0 tylko u martwego).
static func points(v: VictimSystem.VictimInst) -> int:
	return maxi(0, ceili(v.hp - ResolveSystem.EPS))


## Ile razy wiecej obrazen dostaje stwor w swoim stanie.
static func taken_mult(v: VictimSystem.VictimInst) -> float:
	var out := 1.0 + (v.weak_pct if v.is_weak() else 0.0)
	if v.is_held():
		out *= _num("traps.held_damage_mult")
	if v.is_marked():
		out *= v.mark_mult
	out *= 1.0 + Run.traps.field.creature_mod(v, &"brittle")
	if v.boss != &"":
		out *= Run.effects.stat(&"boss_damage_mult")
	return out


## Pola pulapki w snapshot run.machines[i] ({} = brak definicji).
func json(m: MachineSystem.MachineInst) -> Dictionary:
	var def := def_of(m)
	if def == null or not def.is_trap():
		return {}
	var every := DB.balance.ticks_to_s(interval_ticks(m))
	var live := active().has(m)
	var fx := _fx_victims(m)
	return {
		"role": String(def.role), "effect": String(def.effect), "interval_s": every, "damage": hit_damage(m),
		"dps": hit_damage(m) / every * Run.machines.speed(m) if every > 0.0 else 0.0, "power": power(m),
		"effect_s": DB.balance.ticks_to_s(effect_ticks(m)), "targets": def.targets + _extra_targets(m),
		"reach": def.reach + reach_add(m), "range_px": range_of(m), "bonus_pct": bonus(m), "stacks_pct": stack_bonus,
		"neighbors": neighbors(m).map(func(o: MachineSystem.MachineInst) -> int: return o.id),
		"working": live and Run.phase.is_fighting(), "shield_pct": shield(m), "shielded": shield(m) > 0.0,
		"immune": m.immune_until > Run.life_time_ticks,
		"immune_left_s": DB.balance.ticks_to_s(maxi(0, m.immune_until - Run.life_time_ticks)),
		"fx_victims": fx, "beam_target": fx[0] if def.effect == &"beam" and not fx.is_empty() else NO_MACHINE,
		"held_victim": fx[0] if def.effect == &"hold" and not fx.is_empty() else NO_MACHINE,
		"ability": field.ability_json(m), "buffs": field.buffs_json(m),
	}


## Liczby pulapki przed budowa (preview build_machine).
static func def_json(def: MachineDef) -> Dictionary:
	return {"role": String(def.role), "effect": String(def.effect), "interval_s": def.work_time_s, "damage": def.damage,
		"dps": def.damage / def.work_time_s if def.work_time_s > 0.0 else 0.0, "power": def.power,
		"effect_s": def.effect_s, "targets": def.targets, "reach": def.reach, "range_px": def_range(def),
		"hp_max": MachineHealth.max_hp(def)}


# --- stwory ----------------------------------------------------------------------------------------------------

## Stwor staje na pierscieniu: zycie wg rangi i pietra (boss ma juz swoje) i czas dojscia do pulapki.
static func arm(v: VictimSystem.VictimInst) -> void:
	if v.hp_max <= 0:
		set_hp(v, (DB.victim(v.weight_id) as VictimDef).hp * depth_mult() * hp_mult()
			* (Wanted.hp_mult() if v.wanted else 1.0))
	v.walk_left = DB.balance.s_to_ticks(_num("creature.walk_s"))


static func set_hp(v: VictimSystem.VictimInst, hp: float) -> void:
	v.hp_max = maxi(1, roundi(hp))
	v.hp = v.hp_max


## Mnoznik zycia stworow i bossow z poziomu trudnosci (zaklec nie zmienia).
static func hp_mult() -> float:
	return Run.effects.stat(&"creature_hp_mult")


## Mnoznik zycia stworow (i obrazen zaklec) na biezacym pietrze; nizej niz lista – ostatni wpis.
static func depth_mult() -> float:
	var list: Array = DB.balance.get_value("phase.creature.depth_hp_mult", [])
	return float(list[clampi(Run.phase.depth, 1, list.size()) - 1]) if not list.is_empty() else 1.0


## Obrazenia dla stwora (razy taken_mult). m = null – zaklecie: boss zostaje z 1 punktem, dobija go pulapka.
func hurt(v: VictimSystem.VictimInst, amount: float, m: MachineSystem.MachineInst, effect: StringName) -> void:
	if v.hp <= 0.0:
		return
	var before := points(v)
	v.hp = maxf(1.0 if m == null and v.boss != &"" else 0.0, v.hp - amount * taken_mult(v)
		* Run.phase.ability.ctx.damage_factor(v, m == null))
	_after_hit(v, before, m, effect, CAUSE_SPELL if m == null else CAUSE_TRAP)


## Zaklecie: obrazenia wszystkim stworom na sali, rosna z pietrem. false = pusta sala.
func hurt_all(amount: float, effect: StringName) -> bool:
	var list := Run.chute.waiting()
	for v: VictimSystem.VictimInst in list:
		hurt(v, amount * depth_mult(), null, effect)
	return not list.is_empty()


func _after_hit(v: VictimSystem.VictimInst, before: int, m: MachineSystem.MachineInst, effect: StringName,
		cause: StringName) -> void:
	var now := points(v)
	var who := {"machine": m.id if m != null else NO_MACHINE, "def": String(m.def_id) if m != null else ""}
	EventBus.emit(&"trap_hit", who.merged({"effect": String(effect), "victim": v.id, "ring": Run.chute.ring_of(v.id),
		"boss": String(v.boss), "damage": before - now, "hp": now, "hp_max": v.hp_max, "killed": now <= 0})
		.merged(RoomLayout.where(v)))
	if v.boss != &"":
		Run.phase.on_boss_hit(v, before - now, int(who["machine"]))
	if now <= 0:
		_die(v, who, cause)
	if cause != CAUSE_SPELL:
		Run.battle.blame.on_hit(v, before - now)


func _die(v: VictimSystem.VictimInst, who: Dictionary, cause: StringName) -> void:
	v.hp = 0.0
	var ring := Run.chute.ring_of(v.id)
	Run.chute.take(v.id)
	Run.kills += 1
	if cause != CAUSE_SPELL:
		for t in active_with(&"stacking_buff"):
			stack_bonus = maxf(stack_bonus, minf(stack_bonus + power(t), _num("traps.stack_cap")))
	var bounty := Run.battle.bounty.pay()
	EventBus.emit(&"enemy_killed", who.merged({"victim": v.id, "ring": ring, "weight": String(v.weight_id),
		"look": String(v.look), "boss": String(v.boss), "cause": String(cause), "stacks_pct": stack_bonus,
		"bounty": bounty, "wanted_pay": Wanted.pay(v)}).merged(RoomLayout.where(v)))
	if v.boss != &"":
		Run.phase.on_boss_killed(v, int(who["machine"]))
	TimeBomb.on_killed(v, ring, cause)
	field.on_killed(v, Run.machines.get_inst(int(who["machine"])))


# --- dzialanie pulapek -----------------------------------------------------------------------------------------

func _charge(m: MachineSystem.MachineInst) -> void:
	var total := interval_ticks(m)
	if total <= 0:
		return
	if m.work_total_ticks != total:  # nowa pulapka albo zmiana tempa – zostaje ten sam ulamek ladowania
		var part := float(m.work_left_ticks) / m.work_total_ticks if m.work_total_ticks > 0 else 1.0
		m.work_total_ticks = total
		m.work_left_ticks = ceili(total * part)
	m.work_acc += Run.machines.speed(m)
	var step := floori(m.work_acc + ResolveSystem.EPS)
	m.work_acc -= step
	m.work_left_ticks = maxi(0, m.work_left_ticks - step)
	if m.work_left_ticks > 0 or not act(m):
		return
	m.work_left_ticks = total
	m.cycles += 1
	var p := m.crystal_value(&"trap_double_chance")
	if p > 0.0 and Rng.roll(STREAM, p):
		act(m)


## Jedno dzialanie pulapki. false = nie ma celu (zostaje naladowana).
func act(m: MachineSystem.MachineInst) -> bool:
	var done := _do(m)
	if done:
		field.on_strike(m)
	return done


func _do(m: MachineSystem.MachineInst) -> bool:
	match def_of(m).effect:
		&"single", &"splash", &"chain", &"beam", &"burn_all":
			return _strike(m)
		&"weaken_all":
			return _weaken(m)
		&"hold":
			return _hold(m)
		&"execute":
			return _execute(m)
		&"repair_neighbors":
			return _repair(m)
		&"immune_neighbors":
			return _immune(m)
	return false


func _strike(m: MachineSystem.MachineInst) -> bool:
	var effect := def_of(m).effect
	var list := _strike_targets(m)
	if list.is_empty():
		return false
	var hit := ids(list)
	m.fx_victims.assign(hit)
	var amount := hit_damage(m) * (1.0 + field.machine_mod(m, &"charged"))
	_announce(m, amount, 0, hit, [])
	for v: VictimSystem.VictimInst in list:
		hurt(v, amount, m, effect)
		if effect == &"chain":
			amount *= power(m)
	return true


## Cele uderzenia: promien – najwiecej zycia; na drogach pierwszy w zasiegu, bez drog najpierw stwory przy tej
## pulapce, potem reszta sali.
func _strike_targets(m: MachineSystem.MachineInst) -> Array:
	var effect := def_of(m).effect
	var field := _reachable(m)
	if effect == &"burn_all":
		return field
	if effect == &"beam":
		return by_key(field, func(v: VictimSystem.VictimInst) -> float: return v.hp).slice(0, _targets(m))
	if RoomLayout.on():
		if effect == &"splash":
			return _splash(m, field)
		return _chain(field, _targets(m)) if effect == &"chain" else field.slice(0, _targets(m))
	if effect == &"splash":
		var group := group_of(m)
		if group.is_empty():
			for o in MachineHealth.working():  # przy tej pulapce nikogo – idzie tam, gdzie stoi najwiecej
				var g := group_of(o)
				if g.size() > group.size():
					group = g
		return group + _without(field, group).slice(0, _extra_targets(m))
	var mine := group_of(m)
	return (mine + _without(field, mine)).slice(0, _targets(m))


## Wybuch: pierwszy w zasiegu i wszyscy do splash_px od niego (takze poza zasiegiem) + cele z krysztalow.
func _splash(m: MachineSystem.MachineInst, field: Array) -> Array:
	if field.is_empty():
		return []
	var at := RoomLayout.pos(field[0])
	var group := _targetable().filter(func(v: VictimSystem.VictimInst) -> bool:
		return RoomLayout.pos(v).distance_to(at) <= _num("paths.splash_px"))
	return group + _without(field, group).slice(0, _extra_targets(m))


## Lancuch: pierwszy w zasiegu, potem za kazdym razem najblizszy nietrafiony do chain_px od poprzedniego.
func _chain(field: Array, count: int) -> Array:
	var out := field.slice(0, 1)
	while not out.is_empty() and out.size() < count:
		var at := RoomLayout.pos(out.back())
		var px := func(v: VictimSystem.VictimInst) -> float: return -RoomLayout.pos(v).distance_to(at)
		var next := by_key(_without(_targetable(), out), px).slice(0, 1)
		if next.is_empty() or -float(px.call(next[0])) > _num("paths.chain_px"):
			break
		out.append(next[0])
	return out


func _weaken(m: MachineSystem.MachineInst) -> bool:
	var field := _targetable()
	if field.is_empty():
		return false
	var until := Run.life_time_ticks + effect_ticks(m)
	for v: VictimSystem.VictimInst in field:
		v.weak_pct = maxf(power(m), v.weak_pct if v.is_weak() else 0.0)
		v.weak_until = maxi(v.weak_until, until)
	_announce(m, power(m), effect_ticks(m), ids(field), [])
	return true


## Trzyma najgrozniejszych (atak, potem zycie), ktorych nikt jeszcze nie trzyma; bossa krocej.
func _hold(m: MachineSystem.MachineInst) -> bool:
	var free := _reachable(m).filter(func(v: VictimSystem.VictimInst) -> bool: return not v.is_held())
	free = by_key(by_key(free, func(v: VictimSystem.VictimInst) -> float: return v.hp),
		func(v: VictimSystem.VictimInst) -> float: return v.attack).slice(0, _targets(m))
	if free.is_empty():
		return false
	for v: VictimSystem.VictimInst in free:
		var part := _num("traps.boss_hold_mult") if v.boss != &"" else 1.0
		v.held_until = Run.life_time_ticks + roundi(effect_ticks(m) * part)
	m.fx_victims.assign(ids(free))
	_announce(m, 0.0, effect_ticks(m), ids(free), [])
	return true


## Dobija stwory (nie bossow) z zyciem <= power × pelne zycie i daje za nie Dusze.
func _execute(m: MachineSystem.MachineInst) -> bool:
	var weak := _reachable(m).filter(func(v: VictimSystem.VictimInst) -> bool:
		return v.boss == &"" and v.hp <= v.hp_max * power(m))
	weak = weak.slice(0, _targets(m))
	if weak.is_empty():
		return false
	_announce(m, power(m), 0, ids(weak), [])
	for v: VictimSystem.VictimInst in weak:
		var before := points(v)
		v.hp = 0.0
		_after_hit(v, before, m, &"execute", CAUSE_EXECUTE)
		Run.phase.loot.add(&"souls", def_of(m).souls, StringName(SOURCE_PREFIX + String(m.def_id)), m.id)
	return true


func _repair(m: MachineSystem.MachineInst) -> bool:
	var hurt_ones := neighbors(m).filter(func(o: MachineSystem.MachineInst) -> bool: return o.hp < o.hp_max)
	for o: MachineSystem.MachineInst in hurt_ones:
		o.hp = minf(o.hp_max, o.hp + power(m))
	if hurt_ones.is_empty():
		return false
	_announce(m, power(m), 0, [], ids(hurt_ones))
	return true


func _immune(m: MachineSystem.MachineInst) -> bool:
	var near := neighbors(m)
	if near.is_empty() or Run.chute.waiting().is_empty():
		return false
	for o in near:
		o.immune_until = maxi(o.immune_until, Run.life_time_ticks + effect_ticks(m))
	_announce(m, 0.0, effect_ticks(m), [], ids(near))
	return true


# --- pomocnicze ------------------------------------------------------------------------------------------------

func _announce(m: MachineSystem.MachineInst, value: float, ticks: int, victims: Array, machines: Array) -> void:
	EventBus.emit(&"trap_effect", {"machine": m.id, "def": String(m.def_id), "effect": String(def_of(m).effect),
		"value": value, "duration_s": DB.balance.ticks_to_s(ticks), "victims": victims, "machines": machines})


static func _extra_targets(m: MachineSystem.MachineInst) -> int:
	return reach_add(m) if TARGET_EFFECTS.has(def_of(m).effect) else 0


static func _targets(m: MachineSystem.MachineInst) -> int:
	return def_of(m).targets + _extra_targets(m)


## Stwory na sali, w ktore pulapki celuja: bez tych, ktore jeszcze nie weszly. Na drogach najdluzsza przebyta droga
## pierwsza (remis: nizsze id), bez drog kolejnosc pierscieni.
static func _targetable() -> Array:
	var list := Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool:
		return v.dist >= 0.0)
	if RoomLayout.on():
		list.sort_custom(func(a: VictimSystem.VictimInst, b: VictimSystem.VictimInst) -> bool:
			return a.dist > b.dist if a.dist != b.dist else a.id < b.id)
	return list


## Cele w zasiegu tej pulapki.
static func _reachable(m: MachineSystem.MachineInst) -> Array:
	return _targetable().filter(func(v: VictimSystem.VictimInst) -> bool: return in_range(m, v))


## Stwory stojace przy Maszynie, w kolejnosci pierscieni.
static func group_of(m: MachineSystem.MachineInst) -> Array:
	var out: Array = []
	for a in MachineHealth.assignments():
		if a["machine"] == m:
			out.append(a["victim"])
	return out


## Stwory, na ktorych pulapka skupia sie teraz: promien – ostatni cel, klatka – trzymane.
static func _fx_victims(m: MachineSystem.MachineInst) -> Array:
	var hold := def_of(m).effect == &"hold"
	return m.fx_victims.filter(func(id: int) -> bool:
		var v := Run.chute.victim_at_ring(id)
		return v != null and (v.is_held() or not hold))


static func _strongest(list: Array) -> float:
	var out := 0.0
	for m: MachineSystem.MachineInst in list:
		out = maxf(out, power(m))
	return out


static func ids(list: Array) -> Array:
	return list.map(func(x: Variant) -> int: return int(x.id))


static func _without(list: Array, gone: Array) -> Array:
	return list.filter(func(x: Variant) -> bool: return not gone.has(x))


## Malejaco wg klucza; remis zostaje w kolejnosci wejsciowej.
static func by_key(list: Array, key: Callable) -> Array:
	var rows: Array = []
	for i in list.size():
		rows.append([float(key.call(list[i])), i])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return rows.map(func(r: Array) -> Variant: return list[r[1]])


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.%s" % key, 0.0))


## Bledy phase.creature i phase.traps (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var mults: Array = DB.balance.get_value("phase.creature.depth_hp_mult", [])
	if mults.is_empty() or mults.any(func(x: Variant) -> bool: return float(x) <= 0.0):
		out.append("balance.json phase.creature.depth_hp_mult: niepusta lista liczb > 0")
	if _num("creature.walk_s") < 0.0:
		out.append("balance.json phase.creature.walk_s musi byc >= 0")
	for k: String in ["fraction_cap", "boss_hold_mult"]:
		if _num("traps.%s" % k) <= 0.0 or _num("traps.%s" % k) > 1.0:
			out.append("balance.json phase.traps.%s: 0 < x <= 1" % k)
	if _num("traps.held_damage_mult") < 1.0 or _num("traps.stack_cap") <= 0.0 or _num("traps.reach_power_pct") < 0.0:
		out.append("balance.json phase.traps: held_damage_mult >= 1, stack_cap > 0, reach_power_pct >= 0")
	return out
