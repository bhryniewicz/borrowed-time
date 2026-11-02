# Ofiary (M2): losowanie Ciezaru, grzechu i wygladu (Rng strumien "victims"), wycena z postepem zycia (K4).
# Wycena = round_currency(def × 1.25^floor(life_time_s / 300) × valuation_mult × [valuation_mult_masked dla mask/sack]).
# Plakietka pokazuje dokladnie to, co wyplaci Maszyna przed premiami (Passa, Grzech) – F9.
# Specyfikacja: docs/mechaniki/05_ofiary_i_zsyp.md §2.4, 02_krew_i_dusze.md §2.1, §2.5. Instancja: Run.victims.
class_name VictimSystem
extends RefCounted

const STREAM: StringName = &"victims"
const SOURCE_CHUTE: StringName = &"chute"


## Ofiara w zyciu (przy pierscieniu, w rynnie albo w Maszynie).
class VictimInst:
	extends RefCounted
	var id: int = 0
	var weight_id: StringName = &""
	var sin_id: StringName = &""
	## plain / mask / sack (O7)
	var look: StringName = &"plain"
	## Wycena biezaca (po postepie zycia i mnoznikach) – zaokraglona do wielokrotnosci 5.
	var blood: int = 0
	var souls: int = 0
	var only: StringName = &""
	var is_rare: bool = false
	var special_id: StringName = &""
	var marked: bool = false
	var work_time_mult: float = 1.0
	var trial_points_add: int = 0
	var arrived_tick: int = 0
	var source: StringName = &"chute"

	func to_json() -> Dictionary:
		return {
			"id": id, "weight": String(weight_id), "sin": String(sin_id), "look": String(look),
			"blood": blood, "souls": souls, "only": String(only), "rare": is_rare,
			"special": String(special_id), "marked": marked, "source": String(source),
		}


var next_id: int = 1
## Krok postepu zycia (floor(life_time_s / progress_every_s)).
var progress_step: int = 0
var effects: EffectSystem


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Nie tickuje sam – ChuteSystem woluje update_progress() na poczatku swojego ticku.
func tick(_ticks: int = 1) -> void:
	pass


## Nowa ofiara z fali: Ciezar wg weight_share, grzech wg wag, wyglad wg victims.look_weights (wszystko "victims").
func roll_victim(source: StringName = SOURCE_CHUTE) -> VictimInst:
	var defs := DB.all(&"victims")
	var weights: Array = []
	for d: Resource in defs:
		weights.append(float(d.get(&"weight_share")))
	var def: Resource = Rng.pick_weighted(STREAM, defs, weights)
	var sins := DB.all(&"sins")
	var sin_w: Array = []
	for s: Resource in sins:
		sin_w.append(float(s.get(&"weight")))
	var sin_def: Resource = Rng.pick_weighted(STREAM, sins, sin_w)
	var looks: Array = DB.balance.get_value("victims.looks", [])
	var look: Variant = Rng.pick_weighted(STREAM, looks, DB.balance.get_value("victims.look_weights", []))
	return make_victim(StringName(str(def.get(&"id"))) if def != null else &"",
		StringName(str(sin_def.get(&"id"))) if sin_def != null else &"",
		StringName(str(look)) if look != null else &"plain", source)


## Ofiara o zadanym Ciezarze (testy, przyzwania z kart – M8). Bez losowania.
func make_victim(
	weight_id: StringName, sin_id: StringName, look: StringName, source: StringName = SOURCE_CHUTE
) -> VictimInst:
	var v := VictimInst.new()
	v.id = next_id
	next_id += 1
	v.weight_id = weight_id
	v.sin_id = sin_id
	v.look = look
	v.source = source
	v.arrived_tick = Run.life_time_ticks
	var def := DB.get_def(&"victims", weight_id)
	if def != null:
		v.only = StringName(str(def.get(&"only")))
		v.is_rare = bool(def.get(&"is_rare"))
		v.special_id = StringName(str(def.get(&"special_id")))
		v.work_time_mult = float(def.get(&"work_time_mult"))
		v.trial_points_add = int(def.get(&"trial_points_add"))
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
	var mult := progress_mult() * effects.stat(&"valuation_mult")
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
