# Pomocnicy (autoload HelperSystem, M6): Kat odpala Wyroki, Spowiednik prowadzi ofiary do Prob i nawraca,
# utrzymanie (Kat – Krew, Spowiednik – piasek), nierownowaga klas (demon znudzony / rozzloszczony).
# Pomocnicy woluja TE SAME intencje co gracz (ResolveSystem.pull_lever, VictimSystem.admit,
# ConversionSystem.convert_step) – zadnej wlasnej sciezki nagrod. Proby nie rozstrzygaja (decyzja gracza).
# Skrypt nie odwoluje sie do autoloadow M6 po nazwie – dziala tez jako instancja w testach.
# Specyfikacja: docs/mechaniki/helpers.md.
extends Node

const EXECUTIONER := &"executioner"
const CONFESSOR := &"confessor"

const STATE_WORKING := &"working"
const STATE_IDLE := &"idle"

const ACT_PULL := &"pull"
const ACT_ADMIT := &"admit"
const ACT_LEAD := &"lead"
const ACT_CONVERT := &"convert"

const IMBALANCE_NONE := &""
const IMBALANCE_BORED := &"bored"
const IMBALANCE_ANGRY := &"angry"
## Zrodla modyfikatorow nierownowagi w Run (znikaja w reset_life; odtwarza je reset()).
const SRC_BORED := &"demon:bored"
const SRC_ANGRY := &"demon:angry"
## Jednostka platnosci utrzymania (1 Krew / 1 s piasku) – stala techniczna.

## Pomocnik (Run.helpers[i].id) -> s do nastepnej akcji (0 = gotowy).
var _timers: Dictionary = {}
## Klasa (helper_class) -> STATE_WORKING / STATE_IDLE.
var _states: Dictionary = {}
## Narastajace utrzymanie (ulamki jednostki) na klase.
var _debt: Dictionary = {}
var _imbalance: StringName = IMBALANCE_NONE


func _ready() -> void:
	Events.helper_joined.connect(_on_helper_joined)


func _process(delta: float) -> void:
	if Hourglass.is_paused() or Hourglass.is_life_over():
		return
	tick(delta)


## Jeden krok pomocnikow (czas gry, gdy piasek plynie): utrzymanie -> nierownowaga -> akcje w kolejnosci Run.helpers.
func tick(delta: float) -> void:
	if Hourglass.is_life_over():
		return
	_pay_upkeep(EXECUTIONER, delta)
	_pay_upkeep(CONFESSOR, delta)
	_update_imbalance()
	for h: Dictionary in Run.helpers.duplicate():
		var id: StringName = h.get("id", &"")
		var cls: StringName = h.get("helper", &"")
		if class_state(cls) != STATE_WORKING:
			continue
		var t := float(_timers.get(id, 0.0)) - delta
		if t > 0.0:
			_timers[id] = t
			continue
		_timers[id] = action_interval(cls) if _act(id, cls) else 0.0


# --- Odczyt ---

## Liczba pomocnikow danej klasy (HelperDef.id).
func count(helper_class: StringName) -> int:
	var n := 0
	for h in Run.helpers:
		if h.get("helper", &"") == helper_class:
			n += 1
	return n


## Stan klasy: STATE_WORKING albo STATE_IDLE (brak srodkow na utrzymanie, D-053). Wszyscy z klasy dziela stan.
func class_state(helper_class: StringName) -> StringName:
	return _states.get(helper_class, STATE_WORKING)


## Stan pomocnika (Run.helpers[i].id); &"" = nie ma takiego pomocnika.
func helper_state(helper_id: StringName) -> StringName:
	for h in Run.helpers:
		if h.get("id", &"") == helper_id:
			return class_state(h.get("helper", &""))
	return &""


## Odstep miedzy akcjami pomocnika klasy (s czasu gry).
func action_interval(helper_class: StringName) -> float:
	if helper_class == EXECUTIONER:
		return Run.stat(&"executioner_action_s")
	if helper_class == CONFESSOR:
		return Run.stat(&"confessor_action_s")
	return 0.0


## Utrzymanie jednego pomocnika klasy na minute: HelperDef.upkeep_per_min * helper_upkeep_mult.
func upkeep_per_min(helper_class: StringName) -> float:
	var d := _def(helper_class)
	return d.upkeep_per_min * Run.stat(&"helper_upkeep_mult") if d != null else 0.0


## Laczne utrzymanie na minute: {"blood": float, "sand": float} (do HUD).
func total_upkeep() -> Dictionary:
	var out := {"blood": 0.0, "sand": 0.0}
	for cls: StringName in [EXECUTIONER, CONFESSOR]:
		var d := _def(cls)
		if d == null:
			continue
		var key := "blood" if d.upkeep_type == HelperDef.Upkeep.BLOOD else "sand"
		out[key] = float(out[key]) + upkeep_per_min(cls) * count(cls)
	return out


## Nierownowaga: IMBALANCE_NONE, IMBALANCE_BORED (Katow > Spowiednikow + prog), IMBALANCE_ANGRY (odwrotnie).
func imbalance() -> StringName:
	return _imbalance


## Wyliczona nierownowaga dla obecnych pomocnikow (bez skutkow) – ta sama regula co imbalance().
func imbalance_for(executioners: int, confessors: int) -> StringName:
	var thr := int(Run.stat(&"imbalance_threshold"))
	if executioners - confessors > thr:
		return IMBALANCE_BORED
	if confessors - executioners > thr:
		return IMBALANCE_ANGRY
	return IMBALANCE_NONE


# --- Cykl zycia ---

## Nowe zycie (LifeSystem.start_new_life po pomocnikach z Meta): liczniki i dlugi od zera (D-054),
## wszyscy pracuja, nierownowaga liczona od nowa (modyfikatory demon:* zniknely w Run.reset_life).
func reset() -> void:
	_timers.clear()
	_debt.clear()
	for cls: StringName in _states.keys():
		_set_state(cls, STATE_WORKING)
	_states.clear()
	Run.remove_source(SRC_BORED)
	Run.remove_source(SRC_ANGRY)
	_imbalance = IMBALANCE_NONE
	_update_imbalance()


# --- Wewnetrzne ---

func _def(helper_class: StringName) -> HelperDef:
	return DB.get_def(&"helpers", helper_class) as HelperDef


# Utrzymanie klasy: dlug rosnie tylko, gdy klasa pracuje; pelna jednostka placona od razu.
# Kat (BLOOD): brak 1 Krwi -> idle do czasu, az Krew sie pojawi. Spowiednik (SAND): placi tylko powyzej
# alarm_threshold (utrzymanie nie konczy zycia), w alarmie milknie (zalozenie M6, docs/mechaniki/helpers.md).
func _pay_upkeep(helper_class: StringName, delta: float) -> void:
	var n := count(helper_class)
	var d := _def(helper_class)
	if n == 0 or d == null:
		_debt.erase(helper_class)
		_set_state(helper_class, STATE_WORKING)
		return
	var debt := float(_debt.get(helper_class, 0.0))
	if class_state(helper_class) == STATE_WORKING:
		debt += upkeep_per_min(helper_class) * n * delta / 60.0
	while debt >= _upkeep_unit():
		if not _try_pay(d):
			break
		debt -= _upkeep_unit()
	_debt[helper_class] = debt
	var can_work := debt < _upkeep_unit()
	if can_work and d.upkeep_type == HelperDef.Upkeep.SAND and Hourglass.sand < Run.stat(&"alarm_threshold"):
		can_work = false
	_set_state(helper_class, STATE_WORKING if can_work else STATE_IDLE)


func _try_pay(d: HelperDef) -> bool:
	if d.upkeep_type == HelperDef.Upkeep.BLOOD:
		if not Run.spend_blood(int(_upkeep_unit()), &"upkeep"):
			return false
		Events.upkeep_paid.emit(&"blood", _upkeep_unit())
		return true
	if Hourglass.sand - _upkeep_unit() < Run.stat(&"alarm_threshold"):
		return false
	if not Hourglass.spend_sand(_upkeep_unit(), &"upkeep"):
		return false
	Events.upkeep_paid.emit(&"sand", _upkeep_unit())
	return true


func _set_state(helper_class: StringName, state: StringName) -> void:
	if class_state(helper_class) == state:
		_states[helper_class] = state
		return
	_states[helper_class] = state
	for h in Run.helpers:
		if h.get("helper", &"") == helper_class:
			Events.helper_state_changed.emit(h.get("id", &""), state)


func _act(helper_id: StringName, helper_class: StringName) -> bool:
	if helper_class == EXECUTIONER:
		return _act_executioner(helper_id)
	if helper_class == CONFESSOR:
		return _act_confessor(helper_id)
	return false


# Kat: pierwsza gotowa dzwignia Wyroku (rosnaco po id gniazda) – ResolveSystem.pull_lever jak klik gracza.
func _act_executioner(helper_id: StringName) -> bool:
	for n in Run.nests:
		if ResolveSystem.can_pull(n.id) and ResolveSystem.pull_lever(n.id):
			Events.helper_acted.emit(helper_id, ACT_PULL, n.id)
			return true
	return false


# Spowiednik (kolejnosc ROBOCZA): 1) przejmuje Probe z ofiara bez prowadzacego (poza otwartym oknem gracza),
# 2) wprowadza ofiare z kolejki do wolnej Proby (najpierw SIN MATCH), 3) rozmowa z Ocalalym (convert_step).
func _act_confessor(helper_id: StringName) -> bool:
	for n in Run.nests:
		if n.led_by == &"" and n.has_victim() and not n.broken and ResolveSystem.is_trial_nest(n.id) \
				and ResolveSystem.trial_nest != n.id:
			n.led_by = helper_id
			Events.nest_changed.emit(n.id)
			Events.helper_acted.emit(helper_id, ACT_LEAD, n.id)
			return true
	if not Run.queue.is_empty():
		for n in Run.nests:
			if not ResolveSystem.is_trial_nest(n.id) or not VictimSystem.can_admit(n.id, 0):
				continue
			var idx := 0
			for i in Run.queue.size():
				if ResolveSystem.would_sin_match(n.id, Run.queue[i]):
					idx = i
					break
			if VictimSystem.admit(n.id, idx):
				n.led_by = helper_id
				Events.nest_changed.emit(n.id)
				Events.helper_acted.emit(helper_id, ACT_ADMIT, n.id)
				return true
	for s in Run.survivors:
		var sid: StringName = s.get("id", &"")
		if ConversionSystem.can_convert_step(sid) and ConversionSystem.convert_step(sid):
			Events.helper_acted.emit(helper_id, ACT_CONVERT, -1)
			return true
	return false


func _update_imbalance() -> void:
	var state := imbalance_for(count(EXECUTIONER), count(CONFESSOR))
	if state == _imbalance:
		return
	_imbalance = state
	Run.remove_source(SRC_BORED)
	Run.remove_source(SRC_ANGRY)
	if state == IMBALANCE_BORED:
		Run.add_modifier(SRC_BORED, &"soul_sand_value", 0.0, Run.stat(&"imbalance_bored_soul_mult"))
		DemonShop.say(DemonShop.SAY_BORED)
	elif state == IMBALANCE_ANGRY:
		Run.add_modifier(SRC_ANGRY, &"curse_weight_mult", 0.0, Run.stat(&"imbalance_angry_curse_mult"))
		DemonShop.say(DemonShop.SAY_ANGRY)
	Events.imbalance_changed.emit(state)


func _on_helper_joined(_survivor_id: StringName, _helper_id: StringName) -> void:
	_update_imbalance()


# Q-045: jednostka platnosci utrzymania (Krew albo s piasku) z Balance.upkeep_unit.
func _upkeep_unit() -> float:
	return Run.stat(&"upkeep_unit")
