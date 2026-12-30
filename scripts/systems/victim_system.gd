# Ofiary (M2): losowanie Ciezaru i wygladu (Rng strumien "victims"), wycena z postepem zycia (K4). Ciezar jest
# wewnetrzny (wycena Krew/Dusze, wyglad, Tlum, karty) – UI pokazuje tylko wycene.
# Wycena = round_currency(def × 1.25^floor(life_time_s / 300) × valuation_mult × [valuation_mult_masked dla mask/sack]).
# Za stwora nikt nie placi (placi PhaseSystem za fale): wycena zostaje w danych i snapshocie.
# Wycena × value_mult Tlumu (warstwa, O2). Instancja: Run.victims.
class_name VictimSystem
extends RefCounted

const Pool := preload("res://scripts/systems/creature_pool.gd")
const TimeBomb := preload("res://scripts/systems/time_bomb.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
const STREAM: StringName = &"victims"
const SOURCE_CHUTE: StringName = &"chute"
const PCT := 100.0


## Ofiara w zyciu (przy pierscieniu, w rynnie albo w Maszynie).
class VictimInst:
	extends RefCounted
	var id: int = 0
	var weight_id: StringName = &""
	## plain / mask / sack (O7)
	var look: StringName = &"plain"
	## Wycena biezaca (po postepie zycia i mnoznikach) – zaokraglona do wielokrotnosci 5.
	var blood: int = 0
	var souls: int = 0
	var only: StringName = &""
	var arrived_tick: int = 0
	var source: StringName = &"chute"
	## M8: przyzwana karta (Wezwij Ciezkiego) – plakietka alarm; value_mult – wycena ×1.5 (Ciezki).
	var summoned: bool = false
	var value_mult: float = 1.0
	## Elitarny stwor z listu gonczego (wanted_letter.gd): wiecej zycia, osobny lup.
	var wanted: bool = false
	## Petla pietra: "mini" / "main" / "".
	var boss: StringName = &""
	## Petla pietra: obrazenia na sekunde zadawane pulapce (MachineHealth; 0 = nie atakuje).
	var attack: float = 0.0
	## Petla pietra (TrapSystem): zycie (hp_max 0 = poza walka) i dojscie do pulapki – ile tickow jeszcze idzie.
	var hp: float = 0.0
	var hp_max: int = 0
	var walk_left: float = 0.0
	## Droga (WavePaths.enter): wejscie, przebyte px (< 0 = jeszcze za wejsciem) i tempo px/s.
	var path_id: StringName = &""
	var dist: float = 0.0
	var speed: float = 0.0
	## Ticki do nastepnego ciosu w Maszyne (reach_effects.gd; break bije bez przerwy).
	var strike_left: float = 0.0
	## Stany do ticku Run.life_time_ticks: oslabienie (o weak_pct wiecej obrazen), przytrzymanie, Pietno (× mark_mult).
	var weak_until: int = 0
	var weak_pct: float = 0.0
	var held_until: int = 0
	var mark_until: int = 0
	var mark_mult: float = 1.0
	## Stany od umiejetnosci pulapek (trap_abilities/field.gd STATUSES): id -> {until, power, machine}.
	var statuses: Dictionary = {}

	func is_weak() -> bool:
		return weak_until > Run.life_time_ticks

	func is_held() -> bool:
		return held_until > Run.life_time_ticks

	func is_marked() -> bool:
		return mark_until > Run.life_time_ticks

	func has_status(status: StringName) -> bool:
		return int(statuses.get(status, {}).get("until", 0)) > Run.life_time_ticks

	## Sila stanu (0 = nie trwa).
	func status_power(status: StringName) -> float:
		return float(statuses[status]["power"]) if has_status(status) else 0.0

	func statuses_json() -> Array:
		return statuses.keys().filter(has_status).map(func(s: StringName) -> Dictionary:
			return {"id": String(s), "power": statuses[s]["power"],
				"left_s": DB.balance.ticks_to_s(int(statuses[s]["until"]) - Run.life_time_ticks)})

	func to_json() -> Dictionary:
		var j := {
			"id": id, "weight": String(weight_id), "look": String(look),
			"blood": blood, "souls": souls, "only": String(only), "source": String(source),
			"summoned": summoned, "value_mult": value_mult,
		}
		if boss != &"":
			j["boss"] = String(boss)
		if wanted:
			j["wanted"] = true
		if attack > 0.0:
			j["attack"] = attack
		if hp_max > 0:
			j.merge({"hp": TrapSystem.points(self), "hp_max": hp_max, "walking": walk_left > 0.0,
				"slowed": Run.traps.slow() > 0.0 or has_status(&"slow"), "weakened": is_weak(),
				"held": is_held(), "marked": is_marked(), "statuses": statuses_json()})
			j["reach_effect"] = String(Reach.effect_of(self))
			var bomb := TimeBomb.json(self)
			if not bomb.is_empty():
				j["bomb"] = bomb
			j.merge(RoomLayout.victim_json(self))
		return j


var next_id: int = 1
## Krok postepu zycia (floor(life_time_s / progress_every_s)).
var progress_step: int = 0
var effects: EffectSystem
## Poziomy Zsypu (ustawia ChuteSystem.set_levels) – udzialy, wycena.
var crowd_level: int = 0
## Wylosowane i przyzwane ofiary w zyciu (metryka).
var rolled_total: int = 0


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Nie tickuje sam – ChuteSystem woluje update_progress() na poczatku swojego ticku.
func tick(_ticks: int = 1) -> void:
	pass


## M8: ofiara przyzwana karta – Ciezar z karty, wyglad losowany (strumien victims), wycena × value_mult.
func summon_victim(weight_id: StringName, value_mult: float) -> VictimInst:
	var looks: Array = DB.balance.get_value("victims.looks", [])
	var look: Variant = Rng.pick_weighted(STREAM, looks, DB.balance.get_value("victims.look_weights", []))
	var v := make_victim(weight_id, StringName(str(look)) if look != null else &"plain", SOURCE_CHUTE)
	v.summoned = true
	v.value_mult = value_mult
	revalue(v)
	rolled_total += 1
	return v


## Nowa ofiara z fali: Ciezar z puli pietra (share_table), wyglad wg victims.look_weights (oba "victims").
## with_bombs = false (boss) – bez stworow z bomba.
func roll_victim(source: StringName = SOURCE_CHUTE, with_bombs: bool = true) -> VictimInst:
	var weight_id := roll_weight(with_bombs)
	var looks: Array = DB.balance.get_value("victims.looks", [])
	var look: Variant = Rng.pick_weighted(STREAM, looks, DB.balance.get_value("victims.look_weights", []))
	var v := make_victim(weight_id, StringName(str(look)) if look != null else &"plain", source)
	rolled_total += 1
	return v


## Sam Ciezar z puli pietra (strumien victims).
func roll_weight(with_bombs: bool = true) -> StringName:
	var defs := DB.all(&"victims")
	var table := share_table()
	var weights: Array = []
	for d: VictimDef in defs:
		weights.append(float(table[d.id]) if with_bombs or not d.steals_time() else 0.0)
	var def: VictimDef = Rng.pick_weighted(STREAM, defs, weights)
	return def.id if def != null else &""


## Z3 (feedback 14.11.2026): skazaniec fali z wymuszonym Ciezarem (wave_lead_*) – wyglad jak zwykly
## (strumien victims), bez summoned.
func roll_victim_as(weight_id: StringName, source: StringName = SOURCE_CHUTE) -> VictimInst:
	var looks: Array = DB.balance.get_value("victims.looks", [])
	var look: Variant = Rng.pick_weighted(STREAM, looks, DB.balance.get_value("victims.look_weights", []))
	var v := make_victim(weight_id, StringName(str(look)) if look != null else &"plain", source)
	rolled_total += 1
	return v


## Mnoznik wyceny Zsypu: value_mult poziomu Tlumu (O2 – warstwa).
func chute_value_mult() -> float:
	return float(DB.chute_level(&"crowd", crowd_level).get("value_mult", 1.0))


## Prawdopodobienstwo kazdego Ciezaru na biezacym pietrze (id -> 0–1, suma 1) = waga z puli (creature_pool.gd) / Σ,
## potem staty victim_weight_mult_*.
func share_table() -> Dictionary:
	var out := Pool.weights(Run.phase.depth if Run.phase != null else 1)
	var sum := 0.0
	for id: StringName in out:
		sum += float(out[id])
	if sum <= 0.0:
		return out
	for id2: StringName in out:
		out[id2] = float(out[id2]) / sum
	_weight_mults(out)
	return out


## Z4 (feedback 14.11.2026): staty victim_weight_mult_<id> (hardened, contrite) mnoza udzial Ciezaru w puli,
## potem normalizacja do 1. Bez statu albo ×1 – pula bez zmian.
func _weight_mults(pool: Dictionary) -> void:
	if effects == null:
		return
	var changed := false
	for id: Variant in pool.keys():
		var st := StringName("victim_weight_mult_%s" % id)
		if effects.has_stat(st):
			var m := effects.stat(st)
			if not is_equal_approx(m, 1.0):
				pool[id] = float(pool[id]) * m
				changed = true
	if not changed:
		return
	var sum := 0.0
	for id2: Variant in pool:
		sum += float(pool[id2])
	if sum <= 0.0:
		return
	for id3: Variant in pool.keys():
		pool[id3] = float(pool[id3]) / sum


## Ofiara o zadanym Ciezarze (testy, przyzwania z kart – M8). Bez losowania.
func make_victim(weight_id: StringName, look: StringName, source: StringName = SOURCE_CHUTE) -> VictimInst:
	var v := VictimInst.new()
	v.id = next_id
	next_id += 1
	v.weight_id = weight_id
	v.look = look
	v.source = source
	v.arrived_tick = Run.life_time_ticks
	var def := DB.get_def(&"victims", weight_id)
	if def != null:
		v.only = StringName(str(def.get(&"only")))
	else:
		push_error("VictimSystem: nieznany Ciezar '%s'" % weight_id)
	revalue(v)
	return v


## Mnoznik postepu zycia: progress_mult ^ floor(life_time_s / progress_every_s) (K4).
func progress_mult() -> float:
	return pow(float(DB.balance.get_value("victims.progress_mult", 1.0)), _step_now())


## Przelicza wycene ofiary wg biezacego postepu i statow.
func revalue(v: VictimInst) -> void:
	var def := DB.get_def(&"victims", v.weight_id)
	if def == null:
		return
	var mult := progress_mult() * effects.stat(&"valuation_mult") * chute_value_mult() * v.value_mult
	var masked: Array = DB.balance.get_value("victims.masked_looks", [])
	if masked.has(String(v.look)):
		mult *= effects.stat(&"valuation_mult_masked")
	v.blood = ResolveSystem.round_currency(float(def.get(&"blood")) * mult)
	v.souls = ResolveSystem.round_currency(float(def.get(&"souls")) * mult)


## true = zmienil sie krok postepu (wywolujacy przelicza ofiary i ogłasza victims_revalued).
func update_progress() -> bool:
	var s := _step_now()
	if s == progress_step:
		return false
	progress_step = s
	return true


func _step_now() -> int:
	var every := DB.balance.s_to_ticks(float(DB.balance.get_value("victims.progress_every_s", 0.0)))
	if every <= 0:
		return 0
	@warning_ignore("integer_division")
	return Run.life_time_ticks / every
