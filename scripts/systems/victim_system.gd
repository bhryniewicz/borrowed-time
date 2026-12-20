# Ofiary (M2): losowanie Ciezaru i wygladu (Rng strumien "victims"), wycena z postepem zycia (K4). Z09 (D206, D218):
# grzechow nie ma; Ciezar zostaje wewnetrznie (wycena Krew/Dusze, wyglad, Tlum/Sito, karty) – UI pokazuje tylko wycene.
# Wycena = round_currency(def × 1.25^floor(life_time_s / 300) × valuation_mult × [valuation_mult_masked dla mask/sack]).
# Plakietka pokazuje dokladnie to, co wyplaci Maszyna przed premiami (Passa, Haki, Kat…) – F9.
# M7: rzadcy (Niewinny + Szczegolni z data/victims) i przesuniecie Ciezarow wg Sita – share_table() (jeden pick_weighted
# strumienia victims, ta sama liczba losowan co w M2); Naznaczeni – osobny strumien "marked" (tylko zwykli; szansa
# marked_base_pct + marked_pity_pp × ofiary bez Naznaczonego + stat marked_pct_add, reset po trafieniu);
# wycena × value_mult Tlumu × value_mult Sita (warstwa – mnozniki sie mnoza, O2).
# Specyfikacja: docs/mechaniki/05_ofiary_i_zsyp.md §2.3–2.7, §11, 02_krew_i_dusze.md §2.1, §2.5. Instancja: Run.victims.
class_name VictimSystem
extends RefCounted

const STREAM: StringName = &"victims"
const MARKED_STREAM: StringName = &"marked"
const SOURCE_CHUTE: StringName = &"chute"
const RARE_SPECIAL: StringName = &"special"
const RARE_INNOCENT: StringName = &"innocent"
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
	var is_rare: bool = false
	var special_id: StringName = &""
	var marked: bool = false
	var work_time_mult: float = 1.0
	var trial_points_add: int = 0
	var arrived_tick: int = 0
	var source: StringName = &"chute"
	## M8: przyzwana karta (Wezwij Ciezkiego/Niewinnego) – plakietka alarm; value_mult – wycena ×1.5 (Ciezki).
	var summoned: bool = false
	var value_mult: float = 1.0

	## "special" / "innocent" / "" (UI: poswiata, ramka alarm, ikona zawodu – M7).
	func rare_kind() -> StringName:
		if special_id != &"":
			return &"special"
		return &"innocent" if is_rare else &""

	func to_json() -> Dictionary:
		var j := {
			"id": id, "weight": String(weight_id), "look": String(look),
			"blood": blood, "souls": souls, "only": String(only), "rare": is_rare,
			"special": String(special_id), "marked": marked, "source": String(source), "rare_kind": String(rare_kind()),
			"trial_points_add": trial_points_add, "work_time_mult": work_time_mult,
			"summoned": summoned, "value_mult": value_mult,
			"marked_years": {
				# Q-308: + biezacy stopien Passy × streak.marked_years_per_level (domyslnie 0 – bez zmian).
				"kill": StreakSystem.marked_years(float(DB.balance.get_value("victims.marked_kill_years", 0.0)),
					Run.streak.level if Run.streak != null else 0),
				"spare": _spare_years(),
				# M9 (P-062 A): Pokuta = raty jak ocalenie w Probie (victims.marked_penance_spare), inaczej 0.
				"penance": _spare_years() if bool(DB.balance.get_value("victims.marked_penance_spare", false)) else 0.0,
			} if marked else {},
		}
		# Q-325 (P-099 D2): przelacznik Lat w Chorze – raty 0 (wyzej), tu lata na wyplate i okres.
		if marked and SurvivorSystem.marked_choir_on():
			(j["marked_years"] as Dictionary)["choir"] = {"years": SurvivorSystem.marked_choir_amount(),
				"every_s": float(DB.balance.get_value("victims.marked_choir_years_every_s", 0.0))}
		return j

	## Suma rat lat z ocalenia Naznaczonego (marked_spare_years_each × marked_spare_count); 0 przy Latach w Chorze
	## (Q-325 – victims.marked_choir_years_every_s > 0).
	static func _spare_years() -> float:
		if SurvivorSystem.marked_choir_on():
			return 0.0
		return float(DB.balance.get_value("victims.marked_spare_years_each", 0.0)) \
			* int(DB.balance.get_value("victims.marked_spare_count", 0))


var next_id: int = 1
## Krok postepu zycia (floor(life_time_s / progress_every_s)).
var progress_step: int = 0
var effects: EffectSystem
## M7: poziomy Zsypu (ustawia ChuteSystem.set_levels) – udzialy, wycena.
var crowd_level: int = 0
var sieve_level: int = 0
## M7: ofiary zwykle bez Naznaczonego od ostatniego (pity) i liczniki do metryk.
var marked_since: int = 0
var marked_total: int = 0
var rolled_total: int = 0
var rare_total: Dictionary = {}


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
## Naznaczenie jak zwykla (rzadki – bez rzutu).
func summon_victim(weight_id: StringName, value_mult: float) -> VictimInst:
	var looks: Array = DB.balance.get_value("victims.looks", [])
	var look: Variant = Rng.pick_weighted(STREAM, looks, DB.balance.get_value("victims.look_weights", []))
	var v := make_victim(weight_id, StringName(str(look)) if look != null else &"plain", SOURCE_CHUTE)
	v.summoned = true
	v.value_mult = value_mult
	revalue(v)
	rolled_total += 1
	if v.is_rare:
		rare_total[String(v.rare_kind())] = int(rare_total.get(String(v.rare_kind()), 0)) + 1
	roll_marked(v)
	return v


## Nowa ofiara z fali: Ciezar wg weight_share, wyglad wg victims.look_weights (oba "victims").
func roll_victim(source: StringName = SOURCE_CHUTE) -> VictimInst:
	var defs := DB.all(&"victims")
	var table := share_table()
	var weights: Array = []
	for d: Resource in defs:
		weights.append(float(table.get(StringName(str(d.get(&"id"))), 0.0)))
	var def: Resource = Rng.pick_weighted(STREAM, defs, weights)
	var looks: Array = DB.balance.get_value("victims.looks", [])
	var look: Variant = Rng.pick_weighted(STREAM, looks, DB.balance.get_value("victims.look_weights", []))
	var v := make_victim(StringName(str(def.get(&"id"))) if def != null else &"",
		StringName(str(look)) if look != null else &"plain", source)
	rolled_total += 1
	if v.is_rare:
		rare_total[String(v.rare_kind())] = int(rare_total.get(String(v.rare_kind()), 0)) + 1
	roll_marked(v)
	return v


## Z3 (feedback 14.11.2026): skazaniec fali z wymuszonym Ciezarem (wave_lead_*) – wyglad i Naznaczenie jak zwykly
## (strumien victims), bez summoned.
func roll_victim_as(weight_id: StringName, source: StringName = SOURCE_CHUTE) -> VictimInst:
	var looks: Array = DB.balance.get_value("victims.looks", [])
	var look: Variant = Rng.pick_weighted(STREAM, looks, DB.balance.get_value("victims.look_weights", []))
	var v := make_victim(weight_id, StringName(str(look)) if look != null else &"plain", source)
	rolled_total += 1
	if v.is_rare:
		rare_total[String(v.rare_kind())] = int(rare_total.get(String(v.rare_kind()), 0)) + 1
	roll_marked(v)
	return v


## Naznaczony (O6, L2): strumien marked, tylko zwykli (rzadcy – victims.marked_rare, ROBOCZE: nie); trafienie
## zeruje pity, pudlo +1. Rzadki nie rzuca i nie rusza pity.
func roll_marked(v: VictimInst) -> void:
	if v.is_rare and not bool(DB.balance.get_value("victims.marked_rare", false)):
		return
	# M9: Wyschniete Zrodlo – bez rzutu (pity stoi).
	if effects != null and effects.has_flag(&"marked_disabled"):
		return
	v.marked = Rng.roll(MARKED_STREAM, marked_chance())
	if v.marked:
		marked_since = 0
		marked_total += 1
	else:
		marked_since += 1


## Biezaca szansa Naznaczonego dla nastepnej zwyklej ofiary (0–1) – tooltip Zsypu MARKED n% (F9).
func marked_chance() -> float:
	var pts := float(DB.balance.get_value("victims.marked_base_pct", 0.0)) \
		+ float(DB.balance.get_value("victims.marked_pity_pp", 0.0)) * marked_since
	if effects != null:
		pts += effects.stat(&"marked_pct_add")
		if effects.has_flag(&"marked_disabled"):
			return 0.0
	# M9: Krag VI – Naznaczeni ×marked_mult (data/circles.json).
	return clampf(pts / PCT * float(Run.circle_def().get("marked_mult", 1.0)), 0.0, 1.0)


## Udzial rzadkich (0–1): rare_pct poziomu Sita (baza victims.rare_pct_base) + stat rare_pct_add.
func rare_share() -> float:
	var lv := DB.chute_level(&"sieve", sieve_level)
	var pct := float(lv.get("rare_pct", DB.balance.get_value("victims.rare_pct_base", 0.0)))
	if effects != null:
		pct += effects.stat(&"rare_pct_add")
	return clampf(pct / PCT, 0.0, 1.0)


## Udzial light_group w puli zwyklych (%) – light_pct poziomu Sita, baza victims.light_pct_base.
func light_pct() -> float:
	var lv := DB.chute_level(&"sieve", sieve_level)
	return float(lv.get("light_pct", DB.balance.get_value("victims.light_pct_base", 0.0)))


## Mnoznik wyceny Zsypu: value_mult Tlumu × value_mult Sita (O2 – warstwa, mnoza sie).
func chute_value_mult() -> float:
	return float(DB.chute_level(&"crowd", crowd_level).get("value_mult", 1.0)) \
		* float(DB.chute_level(&"sieve", sieve_level).get("value_mult", 1.0))


## Prawdopodobienstwo kazdego Ciezaru (id -> 0–1, suma 1) przy biezacym Sicie (mechaniki/05 §11):
## rzadcy = rare_share() – Niewinny innocent_share_of_rare × innocent_mult Sita, Szczegolni po rowno reszta;
## zwykli = weight_share / Σ zwyklych × (1 − rzadcy), przesuniete Sitem: light_group dostaje (light_pct −
## light_pct_base) pp puli zwyklych proporcjonalnie do udzialow, heavy_group oddaje po rowno (ROBOCZE, min 0).
func share_table() -> Dictionary:
	var out := {}
	var commons: Array = []
	var specials: Array = []
	var innocents: Array = []
	var common_sum := 0.0
	for d: Resource in DB.all(&"victims"):
		var id := StringName(str(d.get(&"id")))
		out[id] = 0.0
		if not bool(d.get(&"is_rare")):
			commons.append(d)
			common_sum += float(d.get(&"weight_share"))
		elif StringName(str(d.get(&"special_id"))) != &"":
			specials.append(id)
		else:
			innocents.append(id)
	var rare := rare_share() if not (specials.is_empty() and innocents.is_empty()) else 0.0
	var inn_w := float(DB.balance.get_value("victims.innocent_share_of_rare", 0.0)) if not innocents.is_empty() else 0.0
	inn_w *= float(DB.chute_level(&"sieve", sieve_level).get("innocent_mult", 1.0))
	var spec_w := (1.0 - float(DB.balance.get_value("victims.innocent_share_of_rare", 0.0))) \
		if not specials.is_empty() else 0.0
	var rare_w := inn_w + spec_w
	if rare_w > 0.0:
		for id2: StringName in innocents:
			out[id2] = rare * inn_w / rare_w / innocents.size()
		for id3: StringName in specials:
			out[id3] = rare * spec_w / rare_w / specials.size()
	else:
		rare = 0.0
	if common_sum <= 0.0:
		return out
	var pool := {}
	for d2: Resource in commons:
		pool[StringName(str(d2.get(&"id")))] = float(d2.get(&"weight_share")) / common_sum
	_shift_light(pool)
	_weight_mults(pool)
	for id4: StringName in pool:
		out[id4] = float(pool[id4]) * (1.0 - rare)
	return out


## Z4 (feedback 14.11.2026): staty victim_weight_mult_<id> (hardened, contrite) mnoza udzial Ciezaru w puli
## zwyklych, potem normalizacja do 1 (rzadcy bez zmian). Bez statu albo ×1 – pula bez zmian.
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


## Sito: light_group +delta proporcjonalnie, heavy_group −delta po rowno (min 0; reszta proporcjonalnie do
## pozostalych udzialow, zeby suma puli zostala 1 – test).
func _shift_light(pool: Dictionary) -> void:
	var delta := (light_pct() - float(DB.balance.get_value("victims.light_pct_base", 0.0))) / PCT
	if is_zero_approx(delta):
		return
	var light: Array = DB.balance.get_value("victims.light_group", [])
	var heavy: Array = DB.balance.get_value("victims.heavy_group", [])
	var light_sum := 0.0
	for id: Variant in light:
		light_sum += float(pool.get(StringName(str(id)), 0.0))
	var heavy_ids: Array = heavy.filter(func(x: Variant) -> bool: return pool.has(StringName(str(x))))
	if light_sum <= 0.0 or heavy_ids.is_empty():
		return
	var taken := 0.0
	for id2: Variant in heavy_ids:
		var k := StringName(str(id2))
		var cut := minf(float(pool[k]), delta / heavy_ids.size())
		pool[k] = float(pool[k]) - cut
		taken += cut
	for id3: Variant in light:
		var k2 := StringName(str(id3))
		if pool.has(k2):
			pool[k2] = float(pool[k2]) + taken * float(pool[k2]) / light_sum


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
