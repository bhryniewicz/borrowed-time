# Co stwor robi Maszynie, przy ktorej stoi (autor 27.12.2026): zalezy od rodzaju – VictimDef.reach_effect, boss:
# phase.reach.boss_effect. Liczby: balance.json phase.reach.
#   break      – bije ja bez przerwy (attack punktow zycia na sekunde, MachineHealth), az sie zepsuje;
#   disable    – cios co every_s wylacza ja na duration_s (jak postoj: nie bije, nie laduje, aura gasnie);
#   slow       – cios co every_s spowalnia ja o pct na duration_s (ladowanie; aura slabnie o tyle samo);
#   steal_time – cios co every_s zabiera steal_s z zegara pietra.
# Pierwszy cios zaraz po dojsciu (creature.walk_s i phase.paths.near_px), potem przerwa every_s stwora, nie Maszyny.
# Ogluszony, trzymany i oslepiony bija jak przy zwyklym ataku (wolniej albo wcale). Obrona Maszyny: niewrazliwosc
# kasuje cios, bariera, oslona i pancerz skracaja go o swoja czesc. Nic sie nie sumuje: liczy sie najdluzszy.
# W falach bez ataku (attack 0) stwory sa grozne tylko z calm: true. phase.reach.enabled false = wszystkie break.
# Koniec fali i awaria czyszcza oba stany. Zdarzenia: machine_disrupted, time_stolen.
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const BREAK: StringName = &"break"
const DISABLE: StringName = &"disable"
const SLOW: StringName = &"slow"
const STEAL: StringName = VictimDef.STEAL_TIME
## sand_removed.source i sand_changed.reason.
const SOURCE: StringName = &"time_thief"


static func effect_of(v: VictimSystem.VictimInst) -> StringName:
	if not bool(DB.balance.get_value("phase.reach.enabled", false)):
		return BREAK
	if v.boss != &"":
		return StringName(str(DB.balance.get_value("phase.reach.boss_effect", BREAK)))
	return (DB.victim(v.weight_id) as VictimDef).reach_effect


## Czy stwor w ogole rusza Maszyny w tej fali.
static func is_hostile(v: VictimSystem.VictimInst) -> bool:
	return v.attack > 0.0 or bool(DB.balance.get_value("phase.reach.%s.calm" % effect_of(v), false))


## Uplyw przerw miedzy ciosami (raz na tick walki).
static func tick() -> void:
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		v.strike_left = maxf(0.0, v.strike_left - 1.0)


## Stwor stoi przy Maszynie: cios, jesli jest gotowy. `pace` = jego tempo 0–1 (spowolniony czeka dluzej).
static func strike(v: VictimSystem.VictimInst, m: MachineSystem.MachineInst, pace: float) -> void:
	if v.strike_left > 0.0:
		return
	var effect := effect_of(v)
	v.strike_left = DB.balance.s_to_ticks(_num(effect, "every_s")) / pace
	if m.immune_until > Run.life_time_ticks:
		return
	var part := _through(v, m, _num(effect, "every_s"))
	if part <= 0.0:
		return
	if effect == STEAL:
		_steal(v, m, _num(effect, "steal_s") * part)
	else:
		_disrupt(v, m, effect, DB.balance.s_to_ticks(_num(effect, "duration_s") * part))


static func is_disabled(m: MachineSystem.MachineInst) -> bool:
	return m.disabled_until > Run.life_time_ticks or (m.held_off and not _is_immune(m))


## O ile wolniej pracuje Maszyna (0 = zwykle tempo).
static func slow_pct(m: MachineSystem.MachineInst) -> float:
	return maxf(m.slow_pct if m.slowed_until > Run.life_time_ticks else 0.0, 0.0 if _is_immune(m) else m.held_slow)


## Boss trzyma Maszyne bez terminu, az ja pusci (boss_abilities/_ctx.gd hold_machine): slow 1 = stoi, mniej = pracuje
## o tyle wolniej, 0 = puszczona. Bez zdarzen.
static func hold(m: MachineSystem.MachineInst, slow: float) -> void:
	m.held_off = slow >= 1.0
	m.held_slow = 0.0 if m.held_off else slow


static func clear(m: MachineSystem.MachineInst) -> void:
	m.disabled_until = 0
	m.slowed_until = 0
	m.slow_pct = 0.0
	hold(m, 0.0)


## Ticki do konca wylaczenia; trzymana bez terminu = co najmniej 1 (dziala dalej, koniec nieznany).
static func disabled_left(m: MachineSystem.MachineInst) -> int:
	return maxi(m.disabled_until - Run.life_time_ticks, int(is_disabled(m)))


## Pola Maszyny w snapshocie. disabled_held / slowed_held: skutek trwa, dopoki boss nie pusci – sekundy nic wtedy nie
## znacza (sa tylko > 0), licznika nie pokazywac.
static func json(m: MachineSystem.MachineInst) -> Dictionary:
	var slowed := maxi(m.slowed_until - Run.life_time_ticks, int(slow_pct(m) > 0.0))
	return {"disabled_s": DB.balance.ticks_to_s(disabled_left(m)), "slowed_s": DB.balance.ticks_to_s(slowed),
		"slow_pct": slow_pct(m), "disabled_held": m.held_off and not _is_immune(m),
		"slowed_held": m.held_slow > 0.0 and not _is_immune(m)}


# --- wewnetrzne ------------------------------------------------------------------------------------------------

static func _is_immune(m: MachineSystem.MachineInst) -> bool:
	return m.immune_until > Run.life_time_ticks


## Czesc ciosu 0–1, ktora przechodzi przez bariere (zuzywa ja jak zwykly atak z calej przerwy), oslone i pancerz.
static func _through(v: VictimSystem.VictimInst, m: MachineSystem.MachineInst, every_s: float) -> float:
	var harm := v.attack * every_s
	Run.traps.field.reflect(m, v.id, harm)
	var left := Run.traps.field.absorb(m, harm) / harm if harm > 0.0 else 1.0
	return left * MachineHealth.exposure(m)


static func _disrupt(v: VictimSystem.VictimInst, m: MachineSystem.MachineInst, effect: StringName, ticks: int) -> void:
	if ticks <= 0:
		return
	var pct := 0.0 if effect == DISABLE else _num(effect, "pct")
	disrupt(m, effect, ticks, pct, {"victim": v.id, "weight": String(v.weight_id)}.merged(RoomLayout.where(v)))


## Wylacza (disable) albo spowalnia (slow o pct) Maszyne na `ticks`; `who` = sprawca w machine_disrupted.
static func disrupt(m: MachineSystem.MachineInst, effect: StringName, ticks: int, pct: float, who: Dictionary) -> void:
	var until := Run.life_time_ticks + ticks
	if effect == DISABLE:
		m.disabled_until = maxi(m.disabled_until, until)
	else:
		m.slow_pct = maxf(pct, slow_pct(m))
		m.slowed_until = maxi(m.slowed_until, until)
	EventBus.emit(&"machine_disrupted", {"machine": m.id, "def": String(m.def_id), "effect": String(effect),
		"duration_s": DB.balance.ticks_to_s(ticks), "pct": pct}.merged(who))


static func _steal(v: VictimSystem.VictimInst, m: MachineSystem.MachineInst, seconds: float) -> void:
	var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(seconds), SOURCE)
	if taken > 0:
		EventBus.emit(&"time_stolen", {"victim": v.id, "weight": String(v.weight_id), "machine": m.id,
			"lost_s": DB.balance.ticks_to_s(taken), "sand_s": Hourglass.sand_s(), "depth": Run.phase.depth}
			.merged(RoomLayout.where(v)))


static func _left_s(until: int) -> float:
	return DB.balance.ticks_to_s(maxi(0, until - Run.life_time_ticks))


static func _num(effect: StringName, key: String) -> float:
	return float(DB.balance.get_value("phase.reach.%s.%s" % [effect, key], 0.0))


## Bledy phase.reach (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json phase.reach"
	if not VictimDef.REACH_EFFECTS.has(StringName(str(DB.balance.get_value("phase.reach.boss_effect", "")))):
		out.append("%s.boss_effect: jedno z %s" % [where, VictimDef.REACH_EFFECTS])
	for row: Array in [[DISABLE, "every_s"], [DISABLE, "duration_s"], [SLOW, "every_s"], [SLOW, "duration_s"],
			[SLOW, "pct"], [STEAL, "every_s"], [STEAL, "steal_s"]]:
		if _num(row[0], row[1]) <= 0.0:
			out.append("%s.%s.%s musi byc > 0" % [where, row[0], row[1]])
	if _num(SLOW, "pct") >= 1.0:
		out.append("%s.slow.pct: 0 < pct < 1" % where)
	return out
