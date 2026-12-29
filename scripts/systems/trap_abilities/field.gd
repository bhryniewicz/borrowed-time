# Plansza umiejetnosci pulapek: laduje je po id pulapki, prowadzi ladowanie i czas trwania oraz trzyma wspolne
# klocki – stany stworow, wzmocnienia pulapek, bariery i strefy, areszt. Instancja: Run.traps.field.
# Pliki: base.gd (co umiejetnosc moze), <id pulapki>.gd, data/trap_abilities/<id pulapki>.json (w DB.balance pod
# trap_abilities.<id> – dziala --override). Wylacznik i filtr: phase.traps.abilities, phase.traps.abilities_only.
# Takt pulsu (phase.traps.pulse_s): podpalenie, dps stref, kolce, naprawa.
# Najsilniejszy wpis wygrywa: to samo zrodlo i rozne zrodla tego samego stanu sie nie sumuja.
extends RefCounted

const Zone := preload("res://scripts/systems/trap_abilities/zone.gd")
const Ability := preload("res://scripts/systems/trap_abilities/base.gd")
const SAVE_SKIP: Array[StringName] = [&"_scripts"]
const STREAM: StringName = &"trap_abilities"
const DIR := "res://scripts/systems/trap_abilities/%s.gd"
const EFFECT_PREFIX := "ability:"
const BY_ABILITY := "ability"
## Stany stworow -> znaczenie power.
const STATUSES: Dictionary = {
	&"slow": "o ile wolniej idzie i bije (0–1)", &"stun": "", &"blind": "o ile slabiej bije (0–1)",
	&"burn": "obrazenia na sekunde", &"brittle": "o ile wiecej obrazen dostaje",
	&"hold": "", &"weak": "o ile wiecej obrazen dostaje (jak Dzwonnica)",
}
## Wzmocnienia pulapek -> znaczenie power.
const BUFFS: Dictionary = {
	&"haste": "o ile szybciej sie laduje", &"might": "premia do obrazen", &"armor": "czesc ciosu, ktora znika (0–1)",
	&"thorns": "czesc ciosu, ktora wraca do bijacego", &"regen": "zycie na sekunde",
	&"charged": "premia do najblizszych uderzen (charges)",
}
## Dzialanie bariery albo strefy: absorb – czesc ciosow w objete pulapki, ktora bierze na siebie; stop_walk 1 – stwory
## w drodze do objetych pulapek stoja; dps – obrazenia na sekunde stworom przy objetych pulapkach; reszta jak stany
## stworow i wzmocnienia pulapek.
const ZONE_PROPS: Array[StringName] = [&"absorb", &"stop_walk", &"dps", &"slow", &"blind", &"brittle", &"haste",
	&"might", &"armor", &"thorns", &"regen"]
const END_BROKEN: StringName = &"broken"
const END_GONE: StringName = &"gone"
const END_WAVE: StringName = &"wave_end"

## id Maszyny -> umiejetnosc (base.gd).
var abilities: Dictionary = {}
var zones: Array = []
## Stwory zabrane z pierscieni: [{victim: VictimInst, until: tick, machine}].
var jailed: Array[Dictionary] = []
var next_zone_id: int = 1
## Kolce czekajace na puls: id stwora -> {amount, machine}.
var _thorns: Dictionary = {}
var _returning: bool = false
var _scripts: Dictionary = {}  # id pulapki -> skrypt albo null


# --- przebieg (TrapSystem) ---------------------------------------------------------------------------------------

## Tick walki, przed ladowaniem pulapek.
func tick() -> void:
	_sync()
	if _is_pulse():
		_pulse()
	for z: Zone in zones.duplicate():
		if z.until > 0 and z.until <= Run.life_time_ticks:
			end_zone(z, Ability.END_EXPIRED)
	_release_due()
	for id: int in abilities.keys():
		var m := Run.machines.get_inst(id)
		if not abilities.has(id) or m == null:
			continue
		_run(abilities[id], m)


## Koniec fali: znika wszystko, co stoi na planszy; ladowanie zostaje.
func leave_battle() -> void:
	for a: Ability in abilities.values():
		end_ability(a, END_WAVE)
	for z: Zone in zones.duplicate():
		end_zone(z, END_WAVE)
	jailed.clear()
	_thorns.clear()


func has_jailed() -> bool:
	return not jailed.is_empty()


## Pulapka uderzyla: licznik hits i zuzycie wzmocnienia charged.
func on_strike(m: MachineSystem.MachineInst) -> void:
	var c: Dictionary = m.buffs.get(&"charged", {})
	if not c.is_empty():
		c["charges"] = int(c["charges"]) - 1
		if int(c["charges"]) <= 0:
			m.buffs.erase(&"charged")
	for a: Ability in abilities.values():
		if a.machine_id == m.id or _hears(a, m):
			a.count("hits")


## Wyzwalacz hits ze scope near liczy tez uderzenia sasiadow (dla pulapek, ktore same nie bija); zepsuta nie liczy.
static func _hears(a: Ability, m: MachineSystem.MachineInst) -> bool:
	if a.trigger() != "hits" or str(a.cfg("trigger.scope", Ability.SCOPE_SELF)) == Ability.SCOPE_SELF:
		return false
	var own := a.machine()
	return own != null and not MachineHealth.is_broken(own) and TrapSystem.neighbors(own).has(m)


func on_landed(v: VictimSystem.VictimInst) -> void:
	if _returning or not Run.phase.is_fighting():
		return
	for a: Ability in abilities.values():
		a.count("arrivals")
		a.creature_landed(v)


func on_killed(v: VictimSystem.VictimInst, m: MachineSystem.MachineInst) -> void:
	_thorns.erase(v.id)
	for a: Ability in abilities.values():
		a.count("kills")
		a.enemy_killed(v, m)


# --- odczyt dla walki --------------------------------------------------------------------------------------------

## Najsilniejsze dzialanie `id` na stwora: jego stan albo strefa, w ktorej stoi.
func creature_mod(v: VictimSystem.VictimInst, id: StringName) -> float:
	var out := v.status_power(id)
	var at: MachineSystem.MachineInst = null
	for z: Zone in zones:
		if z.prop(id) <= out:
			continue
		if not z.everywhere and at == null:
			at = machine_of(v)
		if z.covers_machine(at) or z.everywhere:
			out = z.prop(id)
	return out


## Najsilniejsze wzmocnienie `id` pulapki: jej wlasne albo ze strefy.
func machine_mod(m: MachineSystem.MachineInst, id: StringName) -> float:
	var out := machine_buff(m, id)
	for z: Zone in zones:
		if z.covers_machine(m):
			out = maxf(out, z.prop(id))
	return out


## Pulapka, przy ktorej stwor stoi (null = zadnej).
func machine_of(v: VictimSystem.VictimInst) -> MachineSystem.MachineInst:
	for a in MachineHealth.assignments():
		if a["victim"] == v:
			return a["machine"]
	return null


## Tempo stwora 0–1 (base = tempo z aur sali); ogluszony i bijacy sie z kolegami (hall_brawl.gd) stoi.
func pace(v: VictimSystem.VictimInst, base: float) -> float:
	if v.has_status(&"stun") or Run.battle.brawl.holds(v):
		return 0.0
	return minf(base, 1.0 - _capped(creature_mod(v, &"slow")))


## Tempo dojscia do pulapki: takze 0 przed bariera ze stop_walk.
func walk_pace(v: VictimSystem.VictimInst, base: float) -> float:
	return 0.0 if creature_mod(v, &"stop_walk") > 0.0 else pace(v, base)


func attack_mult(v: VictimSystem.VictimInst) -> float:
	return 1.0 - _capped(creature_mod(v, &"blind"))


func armor(m: MachineSystem.MachineInst) -> float:
	return _capped(machine_mod(m, &"armor"))


## Cios w pulapke najpierw bierze bariera; zwraca, ile idzie dalej.
func absorb(m: MachineSystem.MachineInst, amount: float) -> float:
	for z: Zone in zones.duplicate():
		if amount <= 0.0:
			break
		if z.prop(&"absorb") <= 0.0 or not z.covers_machine(m):
			continue
		var part := amount * minf(1.0, z.prop(&"absorb"))
		if z.hp_max > 0.0:
			part = minf(part, z.hp)
			_hurt_zone(z, part)
		amount -= part
	return amount


## Kolce: czesc ciosu wraca do bijacego przy najblizszym pulsie.
func reflect(m: MachineSystem.MachineInst, victim: int, amount: float) -> void:
	var part := machine_mod(m, &"thorns")
	if part <= 0.0:
		return
	var row: Dictionary = _thorns.get_or_add(victim, {"amount": 0.0, "machine": m.id})
	row["amount"] = float(row["amount"]) + amount * part


## Zaklecie Burza mozgow (efekt trap_abilities_charge): kazda sprawna pulapka od razu dostaje `part` ladowania swojej
## umiejetnosci, a stygnaca – o tyle krotsza przerwe. Dzialajace i gotowe nic nie zyskuja. false = nie bylo komu.
func precharge(part: float, source: StringName) -> bool:
	_sync()
	var got: Array = []
	for id: int in abilities:
		if not MachineHealth.is_broken(Run.machines.get_inst(id)) and _boost(abilities[id], part):
			got.append(id)
	if not got.is_empty():
		EventBus.emit(&"trap_abilities_charged", {"machines": got, "part": part, "source": String(source)})
	return not got.is_empty()


## Dodatkowe ladowanie jednej umiejetnosci. false = nic do dodania.
static func _boost(a: Ability, part: float) -> bool:
	if a.ready or a.is_active():
		return false
	var wait := a.cooldown_until - Run.life_time_ticks
	if wait > 0:
		a.cooldown_until -= ceili(wait * part)
		return true
	var before := a.progress
	a.progress = minf(before + a.need() * part, a.need())
	return a.progress > before


# --- klocki (base.gd) --------------------------------------------------------------------------------------------

## Obrazenia; pulapki juz nie ma = obrazenia bez wlasciciela (jak zaklecie). Zwraca, ile punktow ubylo.
func damage(v: VictimSystem.VictimInst, amount: float, machine: int, ability: StringName) -> int:
	var before := TrapSystem.points(v)
	Run.traps.hurt(v, amount, Run.machines.get_inst(machine), StringName(EFFECT_PREFIX + String(ability)))
	return before - TrapSystem.points(v)


func add_status(v: VictimSystem.VictimInst, id: StringName, seconds: float, power: float, machine: int) -> void:
	if not STATUSES.has(id):
		push_error("trap_abilities: nieznany stan stwora '%s'" % id)
		return
	if v.hp <= 0.0 or seconds <= 0.0:
		return
	if id == &"stun" or id == &"hold":
		seconds *= _boss_part(v)
	var until := Run.life_time_ticks + DB.balance.s_to_ticks(seconds)
	match id:
		&"hold":
			v.held_until = maxi(v.held_until, until)
		&"weak":
			v.weak_pct = maxf(power, v.weak_pct if v.is_weak() else 0.0)
			v.weak_until = maxi(v.weak_until, until)
		_:
			v.statuses[id] = {"until": maxi(until, int(v.statuses.get(id, {}).get("until", 0))),
				"power": maxf(power, v.status_power(id)), "machine": machine}
	EventBus.emit(&"creature_status", {"victim": v.id, "ring": Run.chute.ring_of(v.id), "status": String(id),
		"power": power, "duration_s": seconds, "machine": machine})


func add_buff(m: MachineSystem.MachineInst, id: StringName, seconds: float, power: float, source: int,
		charges: int) -> void:
	if not BUFFS.has(id):
		push_error("trap_abilities: nieznane wzmocnienie pulapki '%s'" % id)
		return
	if MachineHealth.is_broken(m):
		return
	m.buffs[id] = {"until": Run.life_time_ticks + DB.balance.s_to_ticks(seconds),
		"power": maxf(power, machine_buff(m, id)), "source": source, "charges": charges}
	EventBus.emit(&"trap_buffed", {"machine": m.id, "buff": String(id), "power": power, "duration_s": seconds,
		"charges": charges, "source": source})


## Wlasne wzmocnienie pulapki, bez stref (0 = nie ma).
func machine_buff(m: MachineSystem.MachineInst, id: StringName) -> float:
	var b: Dictionary = m.buffs.get(id, {})
	return float(b["power"]) if not b.is_empty() and _lasts(b) else 0.0


func push(v: VictimSystem.VictimInst, seconds: float, machine: int) -> void:
	if v.hp <= 0.0:
		return
	var s := seconds * _boss_part(v)
	v.walk_left = maxf(v.walk_left, DB.balance.s_to_ticks(s))
	if v.dist > 0.0:  # cofa sie na drodze, najdalej do wejscia
		v.dist = maxf(0.0, v.dist - v.speed * s)
	EventBus.emit(&"creature_pushed", {"victim": v.id, "ring": Run.chute.ring_of(v.id), "machine": machine,
		"walk_s": s})


func jail(v: VictimSystem.VictimInst, seconds: float, machine: int) -> bool:
	var ring := Run.chute.ring_of(v.id)
	if ring < 0 or v.boss != &"":
		return false
	Run.chute.take(v.id)
	jailed.append({"victim": v, "until": Run.life_time_ticks + DB.balance.s_to_ticks(seconds), "machine": machine})
	EventBus.emit(&"creature_jailed", {"victim": v.id, "ring": ring, "machine": machine, "duration_s": seconds})
	return true


func heal(m: MachineSystem.MachineInst, hp: float) -> void:
	if hp > 0.0 and not MachineHealth.is_broken(m):
		m.hp = minf(m.hp_max, m.hp + hp)


func revive(m: MachineSystem.MachineInst, part: float) -> void:
	if not MachineHealth.is_broken(m):
		return
	m.hp = clampf(m.hp_max * part, 1.0, m.hp_max)
	Run.machines.restore(m)
	EventBus.emit(&"machine_repaired", {"machine": m.id, "def": String(m.def_id), "by": BY_ABILITY,
		"restored": MachineHealth.points(m), "hp_max": m.hp_max, "was_broken": true,
		"cost": {}, "scrap": 0})


func add_zone(kind: StringName, machine: int, ability: StringName, spec: Dictionary) -> Zone:
	var z := Zone.new()
	z.id = next_zone_id
	next_zone_id += 1
	z.kind = kind
	z.machine = machine
	z.ability = ability
	z.everywhere = bool(spec.get("everywhere", false))
	for m: MachineSystem.MachineInst in spec.get("machines", []):
		z.cells.append(m.cells[0])
	var owner := Run.machines.get_inst(machine)
	z.cell = int(spec.get("cell", owner.cells[0] if owner != null else -1))
	z.hp_max = float(spec.get("hp", 0.0))
	z.hp = z.hp_max
	z.ticks = DB.balance.s_to_ticks(float(spec.get("duration_s", 0.0)))
	z.until = Run.life_time_ticks + z.ticks if z.ticks > 0 else 0
	for p: Variant in spec.get("props", {}):
		if ZONE_PROPS.has(StringName(str(p))):
			z.props[str(p)] = float(spec["props"][p])
		else:
			push_error("trap_abilities: nieznana wlasciwosc strefy '%s'" % p)
	zones.append(z)
	EventBus.emit(&"zone_spawned", _zone_event(z).merged({"duration_s": DB.balance.ticks_to_s(z.ticks),
		"props": z.props.duplicate()}))
	return z


func zones_of(machine: int) -> Array:
	return zones.filter(func(z: Zone) -> bool: return z.machine == machine)


func end_zone(z: Zone, reason: StringName) -> void:
	if not zones.has(z):
		return
	zones.erase(z)
	EventBus.emit(&"zone_ended", _zone_event(z).merged({"reason": String(reason)}))
	if abilities.has(z.machine) and reason != END_WAVE:
		(abilities[z.machine] as Ability).zone_ended(z, reason)


## Koniec dzialania umiejetnosci (strefy tej pulapki znikaja razem z nia).
func end_ability(a: Ability, reason: StringName) -> void:
	if not a.is_active():
		return
	a.active_until = 0
	a.start_cooldown()
	for z: Zone in zones_of(a.machine_id):
		end_zone(z, reason)
	a.finish(reason)
	EventBus.emit(&"trap_ability_ended", {"machine": a.machine_id, "trap": String(a.def_id),
		"ability": String(a.key()), "reason": String(reason)})


# --- snapshot ----------------------------------------------------------------------------------------------------

## Pole ability w run.machines[i] ({} = pulapka bez umiejetnosci). Przed pierwszym tickiem walki – ze swiezej.
func ability_json(m: MachineSystem.MachineInst) -> Dictionary:
	var a: Ability = abilities.get(m.id, null)
	if a == null:
		a = _make(m)
	return a.to_json() if a != null else {}


## Pole buffs w run.machines[i]: [{id, power, left_s, charges}].
func buffs_json(m: MachineSystem.MachineInst) -> Array:
	var out: Array = []
	for id: StringName in m.buffs:
		var b: Dictionary = m.buffs[id]
		if _lasts(b):
			out.append({"id": String(id), "power": b["power"], "charges": b["charges"],
				"left_s": DB.balance.ticks_to_s(int(b["until"]) - Run.life_time_ticks)})
	return out


func zones_json() -> Array:
	return zones.map(func(z: Zone) -> Dictionary: return z.to_json())


func jailed_json() -> Array:
	return jailed.map(func(j: Dictionary) -> Dictionary:
		return {"machine": j["machine"], "victim": (j["victim"] as VictimSystem.VictimInst).to_json(),
			"left_s": DB.balance.ticks_to_s(maxi(0, int(j["until"]) - Run.life_time_ticks))})


# --- wewnetrzne --------------------------------------------------------------------------------------------------

## Nowe pulapki dostaja umiejetnosc; rozebrane i zepsute koncza swoja.
func _sync() -> void:
	for id: int in abilities.keys():
		var m := Run.machines.get_inst(id)
		if m == null or MachineHealth.is_broken(m):
			end_ability(abilities[id], END_GONE if m == null else END_BROKEN)
			_discharge(abilities[id])
		if m == null:
			abilities.erase(id)
	for m: MachineSystem.MachineInst in Run.machines.instances:
		if not abilities.has(m.id):
			var a := _make(m)
			if a != null:
				abilities[m.id] = a


func _make(m: MachineSystem.MachineInst) -> Ability:
	if not is_enabled(m.def_id):
		return null
	if not _scripts.has(m.def_id):
		_scripts[m.def_id] = load_script(m.def_id)
	var s: GDScript = _scripts[m.def_id]
	if s == null:
		return null
	var a: Ability = s.new()
	a.setup(m)
	return a


func _run(a: Ability, m: MachineSystem.MachineInst) -> void:
	if a.is_active():
		if Run.life_time_ticks >= a.active_until:
			end_ability(a, Ability.END_EXPIRED)
		elif not Run.machines.is_stalled(m):
			a.tick_active()
			if a.is_active() and _is_pulse():
				a.pulse_active()
		return
	if MachineHealth.is_broken(m) or Run.machines.is_stalled(m):
		return
	if a.charge(Run.machines.speed(m)):
		EventBus.emit(&"trap_ability_ready", {"machine": m.id, "trap": String(m.def_id), "ability": String(a.key())})
	if a.ready:
		_cast(a, m)


func _cast(a: Ability, m: MachineSystem.MachineInst) -> void:
	var target := a.aim()
	if target.is_empty():
		return
	a.casts += 1
	var s := a.duration_s()
	if s > 0.0:
		a.active_until = Run.life_time_ticks + DB.balance.s_to_ticks(s)
	EventBus.emit(&"trap_ability_cast", {"machine": m.id, "trap": String(m.def_id), "ability": String(a.key()),
		"pos": {"cell": int(target.get("cell", m.cells[0])), "ring": int(target.get("ring", -1))},
		"targets": TrapSystem.ids(target.get("victims", [])), "machines": TrapSystem.ids(target.get("machines", [])),
		"duration": s, "extra": target.get("extra", {})})
	a.apply(target)
	_discharge(a)
	if s <= 0.0:
		a.start_cooldown()


static func _discharge(a: Ability) -> void:
	a.ready = false
	a.progress = 0.0


func _is_pulse() -> bool:
	var every := maxi(1, DB.balance.s_to_ticks(_num("pulse_s")))
	return Run.life_time_ticks % every == 0


func _pulse() -> void:
	var s := _num("pulse_s")
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		var row: Dictionary = v.statuses.get(&"burn", {})
		if v.has_status(&"burn"):
			damage(v, float(row["power"]) * s, int(row["machine"]), &"burn")
	for z: Zone in zones.duplicate():
		if z.prop(&"dps") > 0.0:
			for a in MachineHealth.assignments():
				if z.covers_machine(a["machine"]):
					damage(a["victim"], z.prop(&"dps") * s, z.machine, z.ability)
	var back := _thorns
	_thorns = {}
	for id: int in back:
		var v := Run.chute.victim_at_ring(id)
		if v != null:
			damage(v, float(back[id]["amount"]), int(back[id]["machine"]), &"thorns")
	for m in MachineHealth.working():
		heal(m, machine_mod(m, &"regen") * s)


## Areszt: po czasie wraca na wolny pierscien; pusta sala bez nastepnych – od razu.
func _release_due() -> void:
	var last := Run.phase.is_only_jailed_left()
	for j in jailed.duplicate():
		if int(j["until"]) > Run.life_time_ticks and not last:
			continue
		var v: VictimSystem.VictimInst = j["victim"]
		_returning = true
		var landed := Run.chute.land_victim(v)
		_returning = false
		if not landed:
			break
		jailed.erase(j)
		EventBus.emit(&"creature_released", {"victim": v.id, "ring": Run.chute.ring_of(v.id), "machine": j["machine"]})
		if abilities.has(j["machine"]):
			(abilities[j["machine"]] as Ability).creature_released(v)


func _hurt_zone(z: Zone, amount: float) -> void:
	var before := z.points()
	z.hp = maxf(0.0, z.hp - amount)
	if z.points() < before:
		EventBus.emit(&"zone_hit", {"zone": z.id, "kind": String(z.kind), "machine": z.machine,
			"damage": before - z.points(), "hp": z.points(), "hp_max": ceili(z.hp_max)})
	if z.points() <= 0:
		z.hp = 0.0
		end_zone(z, END_BROKEN)


static func _zone_event(z: Zone) -> Dictionary:
	return {"zone": z.id, "kind": String(z.kind), "machine": z.machine, "ability": String(z.ability), "cell": z.cell,
		"cells": z.cells.duplicate(), "everywhere": z.everywhere, "hp": z.points(), "hp_max": ceili(z.hp_max)}


static func _lasts(row: Dictionary) -> bool:
	return int(row["until"]) > Run.life_time_ticks


static func _boss_part(v: VictimSystem.VictimInst) -> float:
	return _num("boss_hold_mult") if v.boss != &"" else 1.0


static func _capped(part: float) -> float:
	return minf(part, _num("fraction_cap"))


static func _num(name: String) -> float:
	return float(DB.balance.get_value("phase.traps.%s" % name, 0.0))


# --- ladowanie i dane --------------------------------------------------------------------------------------------

## Czy pulapka uzywa umiejetnosci: wlacznik, filtr i plik danych.
static func is_enabled(trap: StringName) -> bool:
	var only: Array = DB.balance.get_value("phase.traps.abilities_only", [])
	return bool(DB.balance.get_value("phase.traps.abilities", false)) and not DB.trap_ability(trap).is_empty() \
		and (only.is_empty() or only.has(String(trap)))


## Skrypt umiejetnosci po id pulapki (null = nie ma albo sie nie kompiluje).
static func load_script(trap: StringName) -> GDScript:
	var path := DIR % trap
	if not ResourceLoader.exists(path):
		return null
	var s := load(path) as GDScript
	return s if s != null and s.can_instantiate() else null


## Bledy data/trap_abilities/*.json (DB.validate).
static func validate(strings: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	var all: Dictionary = DB.balance.get_value("trap_abilities", {})
	for id: String in all:
		var d: Dictionary = all[id]
		var where := "trap_abilities/%s.json" % id
		if DB.machine(StringName(id)) == null:
			out.append("%s: nie ma pulapki o tym id" % where)
		var k := str(d.get("key", ""))
		if k == "" or seen.has(k):
			out.append("%s: key pusty albo powtorzony ('%s')" % [where, k])
		seen[k] = true
		for f: String in ["name_key", "desc_key"]:
			if not strings.has(str(d.get(f, ""))):
				out.append("%s: brak klucza %s '%s' w strings.csv" % [where, f, d.get(f, "")])
		if not d.get("params", null) is Dictionary or float(d.get("duration_s", 0.0)) < 0.0:
			out.append("%s: params = obiekt, duration_s >= 0" % where)
		out.append_array(_trigger_errors(d.get("trigger", null), where))
		for msg in TextFmt.spec_errors(d.get("desc_args", {}), d):
			out.append("%s: %s" % [where, msg])
	if _num("pulse_s") <= 0.0:
		out.append("balance.json phase.traps.pulse_s musi byc > 0")
	return out


static func _trigger_errors(t: Variant, where: String) -> Array[String]:
	if not t is Dictionary or not Ability.TRIGGERS.has(str((t as Dictionary).get("type", ""))):
		return ["%s: trigger.type spoza %s" % [where, Ability.TRIGGERS]]
	var d: Dictionary = t
	var type := str(d["type"])
	var out: Array[String] = []
	if type == "timer" and float(d.get("every_s", 0.0)) <= 0.0:
		out.append("%s: timer wymaga every_s > 0" % where)
	elif type == "hp_below" and (float(d.get("pct", 0.0)) <= 0.0 or float(d.get("cooldown_s", 0.0)) <= 0.0):
		out.append("%s: hp_below wymaga pct > 0 i cooldown_s > 0" % where)
	elif type == "crowd" and (int(d.get("n", 0)) < 1 or float(d.get("cooldown_s", 0.0)) <= 0.0):
		out.append("%s: crowd wymaga n >= 1 i cooldown_s > 0" % where)
	elif Ability.COUNTED.has(type) and int(d.get("n", 0)) < 1:
		out.append("%s: %s wymaga n >= 1" % [where, type])
	return out
