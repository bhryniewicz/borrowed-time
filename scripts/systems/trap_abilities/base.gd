# Baza umiejetnosci specjalnej pulapki. Umiejetnosc = plik scripts/systems/trap_abilities/<id pulapki>.gd
# (extends tego pliku, bez class_name) + liczby data/trap_abilities/<id pulapki>.json. Brak ktoregos = pulapka bez
# umiejetnosci. Odpala sie sama: wyzwalacz z danych (TRIGGERS) -> trap_ability_ready -> aim() (kto dostanie) ->
# trap_ability_cast -> apply() -> przez duration_s tick_active()/pulse_active() -> finish() -> trap_ability_ended.
# Nadpisujesz metody z sekcji „do nadpisania”; na sale dzialasz tylko metodami z sekcji „narzedzia”.
# Stan wlasny trzymaj w `memory` (typy proste) – trafia do zapisu zycia. Prowadzi ja field.gd.
extends RefCounted

## timer {every_s, first_s?} | hits {n, scope: self|near} – uderzenia tej pulapki (domyslnie) albo jej i sasiadow (dla
## pulapek, ktore same nie bija) | kills {n} – zabici na sali | arrivals {n} – stwory,
## ktore stanely na pierscieniu | crowd {n, scope: self|hall} – tylu naraz | hp_below {pct, scope: self|near} – zycie
## tej pulapki albo jej i sasiadow. Kazdy moze miec cooldown_s (od konca dzialania).
const TRIGGERS: Array[String] = ["timer", "hits", "kills", "arrivals", "crowd", "hp_below"]
const COUNTED: Array[String] = ["hits", "kills", "arrivals"]
const SCOPE_SELF := "self"
const END_EXPIRED: StringName = &"expired"
const END_ZONE_GONE: StringName = &"zone_gone"

var def_id: StringName = &""
var machine_id: int = -1
## Naliczone: ticki (timer) albo sztuki (hits, kills, arrivals).
var progress: float = 0.0
## Naladowana, czeka na cel.
var ready: bool = false
## Dziala do tego ticku czasu zycia (0 = nie dziala).
var active_until: int = 0
var cooldown_until: int = 0
var casts: int = 0
var memory: Dictionary = {}


# --- do nadpisania ---------------------------------------------------------------------------------------------

## Kogo obejmie: {victims: [VictimInst], machines: [MachineInst], cell?, ring?, extra?: {typy JSON}}. {} = nie ma
## po co – zostaje naladowana. Bez zmian stanu: wolane co tick, az cos zwroci.
func aim() -> Dictionary:
	return {}


## Dzialanie (zdarzenie trap_ability_cast juz poszlo). `target` = wynik aim().
func apply(_target: Dictionary) -> void:
	pass


## Co tick, dopoki trwa duration_s.
func tick_active() -> void:
	pass


## Co phase.traps.pulse_s sekund, dopoki trwa.
func pulse_active() -> void:
	pass


## Koniec dzialania: expired | zone_gone | broken (pulapka padla) | gone (rozebrana) | wave_end | wlasny powod.
func finish(_reason: StringName) -> void:
	pass


## Stwor stanal na pierscieniu (takze, gdy umiejetnosc nie trwa – sprawdz is_active()).
func creature_landed(_v: VictimSystem.VictimInst) -> void:
	pass


## Stwor zamkniety przez jail() tej umiejetnosci wrocil na pierscien.
func creature_released(_v: VictimSystem.VictimInst) -> void:
	pass


## Ktos zginal na sali; m = zabojca albo null (zaklecie).
func enemy_killed(_v: VictimSystem.VictimInst, _m: MachineSystem.MachineInst) -> void:
	pass


## Bariera albo strefa tej umiejetnosci zniknela (broken | expired). Domyslnie bez stref konczy dzialanie.
func zone_ended(_z: RefCounted, reason: StringName) -> void:
	if is_active() and my_zones().is_empty():
		stop(END_EXPIRED if reason == END_EXPIRED else END_ZONE_GONE)


# --- narzedzia: dane --------------------------------------------------------------------------------------------

## Pole pliku danych po sciezce, np. "trigger.every_s".
func cfg(path: String, default: Variant = null) -> Variant:
	return DB.balance.get_value("trap_abilities.%s.%s" % [def_id, path], default)


## Liczba z `params`.
func num(name: String) -> float:
	var v: Variant = cfg("params." + name)
	if v == null:
		push_error("trap_abilities/%s.json: brak params.%s" % [def_id, name])
		return 0.0
	return float(v)


func key() -> StringName:
	return StringName(str(cfg("key", "")))


func duration_s() -> float:
	return float(cfg("duration_s", 0.0))


func is_active() -> bool:
	return active_until > 0


# --- narzedzia: sala --------------------------------------------------------------------------------------------

func machine() -> MachineSystem.MachineInst:
	return Run.machines.get_inst(machine_id)


## Dzialajace pulapki w zasiegu (MachineDef.reach + krysztaly), bez tej; broken = zepsute zamiast dzialajacych.
func neighbors(broken: bool = false) -> Array:
	return Run.traps.field.broken_near(machine()) if broken else TrapSystem.neighbors(machine())


## Ta pulapka i jej sasiedzi.
func near() -> Array:
	return [machine()] + neighbors()


## Wszystkie stwory na pierscieniach, w kolejnosci pierscieni.
func creatures() -> Array:
	return Run.chute.waiting()


## Stwory stojace przy ktorejkolwiek z pulapek (przy tej: creatures_near([machine()])).
func creatures_near(machines: Array) -> Array:
	var out: Array = []
	for a in MachineHealth.assignments():
		if machines.has(a["machine"]):
			out.append(a["victim"])
	return out


## Pierwszych n o najwiekszym zyciu (remis: kolejnosc pierscieni).
func strongest(list: Array, n: int = 1) -> Array:
	return TrapSystem.by_key(list, func(v: VictimSystem.VictimInst) -> float: return v.hp).slice(0, n)


## Losowanie tylko tedy (strumien trap_abilities).
func roll(p: float) -> bool:
	return Rng.roll(Run.traps.field.STREAM, p)


func pick(list: Array) -> Variant:
	return list[Rng.randi_range(Run.traps.field.STREAM, 0, list.size() - 1)] if not list.is_empty() else null


# --- narzedzia: dzialanie --------------------------------------------------------------------------------------

## Obrazenia od tej pulapki × premie (Mlyn, Archiwum, trap_damage_mult) × stan stwora; exact = dokladnie `amount`
## (np. czesc zycia). Zwraca, ile punktow ubylo.
func damage(v: VictimSystem.VictimInst, amount: float, exact: bool = false) -> int:
	var mult := 1.0 / TrapSystem.taken_mult(v) if exact else Run.traps.ability_power(machine())
	return Run.traps.field.damage(v, amount * mult, machine_id, key())


## Stan stwora na `seconds`; id i znaczenie `power`: field.gd STATUSES. Bossowi stun i hold trwaja krocej.
func status(v: VictimSystem.VictimInst, id: StringName, seconds: float, power: float = 0.0) -> void:
	Run.traps.field.add_status(v, id, seconds, power, machine_id)


## Wzmocnienie pulapki; id i `power`: field.gd BUFFS. charges > 0 (tylko charged) = tyle najblizszych uderzen.
func buff(m: MachineSystem.MachineInst, id: StringName, seconds: float, power: float, charges: int = 0) -> void:
	Run.traps.field.add_buff(m, id, seconds, power, machine_id, charges)


## Odrzut: stwor musi isc do pulapki od nowa jeszcze `seconds` (nie bije w tym czasie).
func push(v: VictimSystem.VictimInst, seconds: float) -> void:
	Run.traps.field.push(v, seconds, machine_id)


## Zabiera stwora z pierscienia (pierscien wolny) na `seconds`; potem wraca z tym samym zyciem -> creature_released.
## false = boss albo nie ma go na sali.
func jail(v: VictimSystem.VictimInst, seconds: float) -> bool:
	return Run.traps.field.jail(v, seconds, machine_id)


func heal(m: MachineSystem.MachineInst, hp: float) -> void:
	Run.traps.field.heal(m, hp)


## Zepsuta pulapka wraca do pracy z czescia zycia (0–1).
func revive(m: MachineSystem.MachineInst, part: float) -> void:
	Run.traps.field.revive(m, part)


## Stawia bariere albo strefe. spec: {machines: [MachineInst] (kogo obejmuje) | everywhere: true, hp (0 =
## niezniszczalna), duration_s (domyslnie z pliku), cell (domyslnie ta pulapka), props: {ZONE_PROPS}}.
func spawn_zone(kind: StringName, spec: Dictionary) -> RefCounted:
	return Run.traps.field.add_zone(kind, machine_id, key(), {"duration_s": duration_s()}.merged(spec, true))


func my_zones() -> Array:
	return Run.traps.field.zones_of(machine_id)


## Konczy dzialanie przed czasem.
func stop(reason: StringName) -> void:
	Run.traps.field.end_ability(self, reason)


# --- wyzwalacz (field.gd) --------------------------------------------------------------------------------------

func trigger() -> String:
	return str(cfg("trigger.type", ""))


## Ile trzeba naliczyc (ticki albo sztuki; 0 = wyzwalacz bez licznika).
func need() -> float:
	var t := trigger()
	if t == "timer":
		return DB.balance.s_to_ticks(float(cfg("trigger.every_s", 0.0)))
	return float(cfg("trigger.n", 0)) if COUNTED.has(t) else 0.0


## Nowa pulapka: pierwszy timer krotszy, gdy podano first_s.
func setup(m: MachineSystem.MachineInst) -> void:
	def_id = m.def_id
	machine_id = m.id
	if trigger() == "timer":
		var first := DB.balance.s_to_ticks(float(cfg("trigger.first_s", cfg("trigger.every_s", 0.0))))
		progress = maxf(0.0, need() - first)


## Zdarzenie licznika (hits | kills | arrivals).
func count(what: String) -> void:
	if trigger() == what and not is_active() and not _on_cooldown():
		progress = minf(progress + 1.0, need())


func _on_cooldown() -> bool:
	return cooldown_until > Run.life_time_ticks


## Jeden tick ladowania. true = wlasnie sie naladowala.
func charge(speed: float) -> bool:
	if ready or _on_cooldown():
		return false
	if trigger() == "timer":
		progress = minf(progress + speed, need())
	ready = _condition()
	return ready


func _condition() -> bool:
	match trigger():
		"crowd":
			var here := str(cfg("trigger.scope", "hall")) == SCOPE_SELF
			return (creatures_near([machine()]) if here else creatures()).size() >= int(cfg("trigger.n", 1))
		"hp_below":
			var alone := str(cfg("trigger.scope", SCOPE_SELF)) == SCOPE_SELF
			var limit := float(cfg("trigger.pct", 0.0))
			return ([machine()] if alone else near()).any(
				func(m: MachineSystem.MachineInst) -> bool: return m.hp < m.hp_max * limit)
	return progress >= need() - ResolveSystem.EPS


func start_cooldown() -> void:
	cooldown_until = Run.life_time_ticks + DB.balance.s_to_ticks(float(cfg("trigger.cooldown_s", 0.0)))


## Sekundy do gotowosci (0 = gotowa, -1 = czeka na zdarzenie, nie na czas).
func ready_in_s() -> float:
	if ready:
		return 0.0
	var wait := maxi(0, cooldown_until - Run.life_time_ticks)
	if trigger() == "timer":
		return DB.balance.ticks_to_s(maxi(wait, ceili(need() - progress)))
	return DB.balance.ticks_to_s(wait) if wait > 0 else -1.0


func to_json() -> Dictionary:
	var goal := need()
	return {
		"key": String(key()), "name_key": str(cfg("name_key", "")), "desc_key": str(cfg("desc_key", "")),
		"desc_args": TextFmt.args(cfg("desc_args", {}), DB.trap_ability(def_id)), "trigger": trigger(),
		"ready": ready, "ready_in_s": ready_in_s(), "charge": 1.0 if ready else progress / goal if goal > 0.0 else 0.0,
		"count": floori(progress) if COUNTED.has(trigger()) else -1, "need": int(goal) if COUNTED.has(trigger()) else -1,
		"active": is_active(), "active_left_s": DB.balance.ticks_to_s(maxi(0, active_until - Run.life_time_ticks)),
		"duration_s": duration_s(), "casts": casts,
	}
