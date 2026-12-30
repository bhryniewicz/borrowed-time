# Zsyp: pierscienie sali i wpuszczanie stworow. Fale prowadzi PhaseSystem (spawn_batch, land_victim); tu nie ma
# wlasnego licznika fal ani strat – reszta fali czeka u PhaseSystem na wolny pierscien.
# Na poczatku ticku: postep zycia (VictimSystem.update_progress) -> przeliczenie wyceny -> victims_revalued.
# Tlum (crowd) 0–4 z data/chute_upgrades.json (DB.chute_level): pierscienie = stat rings_start + (rings Tlumu −
# chute.rings), wycena × value_mult Tlumu (VictimSystem). Zakup w Sklepie -> nowy pusty pierscien od razu,
# chute_upgraded.
# Instancja: Run.chute.
class_name ChuteSystem
extends RefCounted

const WavePaths := preload("res://scripts/systems/wave_paths.gd")
const Wanted := preload("res://scripts/systems/wanted_letter.gd")

## VictimSystem.VictimInst albo null (wolny pierscien).
var rings: Array = []
## Fale od startu zycia (zwieksza PhaseSystem).
var waves: int = 0
var victims: VictimSystem
var effects: EffectSystem
## M7: poziom Tlumu (0 = baza).
var crowd_level: int = 0
## Q-135: why_disabled przy ostatnim poziomie Tlumu.
const WHY_MAX: StringName = &"max"
## M8: kolejka przyzwan z kart (FIFO): [{weight, value_mult, source}] – nastepne ofiary z Zsypu.
var summons: Array[Dictionary] = []
## Atak stworow biezacej fali (PhaseSystem, data/floors.json).
var spawn_attack: float = 0.0
## Ile stworow biezacej fali ma jeszcze wyjsc z Ciezarem elite_weight (szablon elite, FloorGen).
var elite_left: int = 0
var elite_weight: StringName = &""
## Stwory biezacej fali, ktore jeszcze nie wyszly: [{weight, path_id}] (WavePaths); [] = losowanie przy wyjsciu.
## Wpis bossa (boss_abilities/_creatures.gd) ma tez id i hp, a wpis listu gonczego wanted: true (wanted_letter.gd):
## dokladnie ten stwor, bez podmiany przez karty.
var spawns: Array = []


func _init(victim_system: VictimSystem, effect_system: EffectSystem) -> void:
	victims = victim_system
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Start zycia: puste pierscienie wg rings_start.
func start_life() -> void:
	crowd_level = 0
	victims.crowd_level = 0
	rings.clear()
	rings.resize(rings_count())
	waves = 0
	summons.clear()
	elite_left = 0
	spawns.clear()


func tick(_ticks: int = 1) -> void:
	if victims.update_progress():
		_revalue_all()


## Fale do przejscia w calym biegu.
func waves_total() -> int:
	return Run.phase.waves_in_run()


## Pierscienie: stat rings_start + dodatek Tlumu (rings poziomu − chute.rings).
func rings_count() -> int:
	var add := 0
	var lv := DB.chute_level(&"crowd", crowd_level)
	if lv.has("rings"):
		add = int(lv["rings"]) - int(DB.balance.get_value("chute.rings", 0))
	return maxi(0, int(effects.stat(&"rings_start")) + add)


# --- Tlum (M7) --------------------------------------------------------------------------------------------------

func level_of(path: StringName) -> int:
	return crowd_level if path == &"crowd" else 0


## Nastepny poziom ({} = max) z chute_upgrades.json.
func next_level(path: StringName) -> Dictionary:
	return DB.chute_level(path, level_of(path) + 1)


## {ok, why}: max_level / no_blood / no_souls.
func can_upgrade(path: StringName) -> Dictionary:
	var nx := next_level(path)
	if nx.is_empty():
		return {"ok": false, "why": WHY_MAX}
	var cur := StringName(str(nx.get("currency", "blood")))
	if Run.currency_value(cur) < int(nx.get("cost", 0)):
		return {"ok": false, "why": StringName("no_%s" % cur)}
	return {"ok": true, "why": &""}


## Zakup poziomu z zaplata (testy, debug; sprawdz can_upgrade wczesniej). W grze – tylko Lada (Z08, D220): pozycja
## crowd (efekt chute_upgrade -> apply_level, cena price.mode chute_level).
func upgrade(path: StringName) -> Dictionary:
	var nx := next_level(path)
	var cur := StringName(str(nx.get("currency", "blood")))
	Run.spend(cur, int(nx.get("cost", 0)), StringName("chute:%s" % path))
	return apply_level(path, StringName("chute:%s" % path))


## Poziom +1 bez zaplaty (efekt chute_upgrade z Lady – CounterSystem placi): nowe pierscienie od razu (kazdy ->
## ring_forged {index, rings, source} – efekt wbicia w sciane, D207), przeliczenie
## wyceny czekajacych, chute_upgraded.
func apply_level(path: StringName, source: StringName) -> Dictionary:
	var nx := next_level(path)
	var cur := StringName(str(nx.get("currency", "blood")))
	var cost := int(nx.get("cost", 0))
	crowd_level += 1
	victims.crowd_level = crowd_level
	var want := rings_count()
	while rings.size() < want:
		rings.append(null)
		EventBus.emit(&"ring_forged", {"index": rings.size() - 1, "rings": rings.size(), "source": String(source)})
	_revalue_all()
	var p := {
		"path": String(path), "level": level_of(path), "cost": cost, "currency": String(cur), "rings": rings.size(),
		"value_mult": victims.chute_value_mult(),
		"crowd_level": crowd_level,
	}
	EventBus.emit(&"chute_upgraded", p)
	return p


## Do n ofiar na wolne pierscienie (reszta czeka u PhaseSystem). lead – pierwsza grupa fali
## (perki wave_lead_*). Zwraca, ile stanelo.
func spawn_batch(n: int, lead: bool) -> int:
	var fit := mini(n, free_rings())
	if fit > 0:
		_fall(fit, lead)
	return maxi(0, fit)


## Gotowa ofiara (boss, powrot z aresztu) na pierwszy wolny pierscien; path_id: wejscie, gdy jeszcze go nie ma.
## false = brak miejsca.
func land_victim(v: VictimSystem.VictimInst, path_id: StringName = &"") -> bool:
	var k := rings.find(null)
	if k < 0:
		return false
	_land(v, k, path_id)
	_emit_arrived([k])
	return true


## Z3: rodzaje pierwszych skazancow fali (staty wave_lead_hardened, wave_lead_contrite – najpierw Zatwardziali).
func wave_lead() -> Array[StringName]:
	var out: Array[StringName] = []
	for pair: Array in [[&"hardened", &"wave_lead_hardened"], [&"contrite", &"wave_lead_contrite"]]:
		for i in maxi(0, int(effects.stat(pair[1]))):
			out.append(pair[0])
	return out


## Zdejmuje ofiare z pierscienia (null = nie ma jej przy pierscieniu); pierscien wolny.
func take(victim_id: int) -> VictimSystem.VictimInst:
	var k := ring_of(victim_id)
	if k < 0:
		return null
	var v: VictimSystem.VictimInst = rings[k]
	rings[k] = null
	return v


func ring_of(victim_id: int) -> int:
	for k in rings.size():
		if rings[k] != null and (rings[k] as VictimSystem.VictimInst).id == victim_id:
			return k
	return -1


func victim_at_ring(victim_id: int) -> VictimSystem.VictimInst:
	var k := ring_of(victim_id)
	return rings[k] if k >= 0 else null


## Ofiary przy pierscieniach (kolejnosc pierscieni).
func waiting() -> Array:
	return rings.filter(func(v: Variant) -> bool: return v != null)


func free_rings() -> int:
	return rings.count(null)


## M8 Wezwij Ciezkiego: nastepna ofiara z Zsypu ma ten Ciezar (FIFO) -> victim_summoned.
func summon(weight_id: StringName, value_mult: float, source: StringName) -> bool:
	if DB.get_def(&"victims", weight_id) == null:
		push_error("ChuteSystem.summon: nieznany Ciezar '%s' (%s)" % [weight_id, source])
		return false
	summons.append({"weight": weight_id, "value_mult": value_mult, "source": source})
	EventBus.emit(&"victim_summoned", {"weight": String(weight_id), "value_mult": value_mult,
		"source": String(source), "queued": summons.size()})
	return true


## M8 Przetasuj Kolejke: stwory z pierscieni (poza bossem i listem gonczym) znikaja w Zsypie, od razu spadaja nowe w
## liczbie wolnych
## pierscieni (rodzaj z losu, wejscie z czynnych w tej fali; spawns bez zmian) -> rings_shuffled {returned, fell}.
func shuffle_rings(source: StringName) -> bool:
	var back: Array = []
	for k in rings.size():
		var here: VictimSystem.VictimInst = rings[k]
		if here != null and here.boss == &"" and not here.wanted:  # boss i stwor z listu zostaja na miejscu
			back.append(rings[k])
			rings[k] = null
	var landed: Array = []
	var ids: Array = []
	for k in rings.size():
		if rings[k] != null:
			continue
		var v := _next_victim()
		_land(v, k)
		landed.append(k)
		ids.append(v.id)
	EventBus.emit(&"wave_fell", {"n": ids.size(), "victims": ids, "rings_free": free_rings(), "wave": waves,
		"lead": 0})
	EventBus.emit(&"rings_shuffled", {"returned": back.map(func(x: VictimSystem.VictimInst) -> int: return x.id),
		"fell": ids, "source": String(source)})
	_emit_arrived(landed)
	return true


## Ofiara z Zsypu: najpierw przyzwanie z kolejki kart (M8), inaczej losowanie.
## lead – Z3: wymuszony Ciezar pierwszych skazancow fali (&"" = los). Przyzwani kartami maja pierwszenstwo.
func _next_victim(lead: StringName = &"") -> VictimSystem.VictimInst:
	var v := _roll_next(lead)
	v.attack = spawn_attack
	return v


## Stwor z listy spawns; wpis z id (boss) dostaje je razem ze swoim zyciem.
func _planned_victim(planned: Dictionary) -> VictimSystem.VictimInst:
	var weight := StringName(str(planned["weight"]))
	if bool(planned.get("wanted", false)):
		var elite := Wanted.make(weight)
		elite.attack = spawn_attack
		return elite
	if not planned.has("id"):
		return _next_victim(weight)
	var v := victims.roll_victim_as(weight)
	v.id = int(planned["id"])
	v.attack = spawn_attack
	if float(planned["hp"]) > 0.0:
		TrapSystem.set_hp(v, float(planned["hp"]))
	return v


func _roll_next(lead: StringName) -> VictimSystem.VictimInst:
	if not summons.is_empty():
		var s: Dictionary = summons.pop_front()
		return victims.summon_victim(s["weight"], float(s["value_mult"]))
	if lead != &"" and DB.victim(lead) != null:
		return victims.roll_victim_as(lead)
	if elite_left > 0 and DB.victim(elite_weight) != null:
		elite_left -= 1
		return victims.roll_victim_as(elite_weight)
	return victims.roll_victim()


func to_json() -> Dictionary:
	var r: Array = []
	for v: Variant in rings:
		r.append((v as VictimSystem.VictimInst).to_json() if v != null else null)
	var shares := {}
	var table := victims.share_table()
	for k: Variant in table:
		shares[String(k)] = float(table[k])
	return {
		"rings": r, "free_rings": free_rings(), "waves": waves, "waves_total": waves_total(),
		"progress_mult": victims.progress_mult(),
		"wave_lead": wave_lead().map(func(w: StringName) -> String: return String(w)),
		"crowd_level": crowd_level, "crowd_max": DB.chute_max_level(&"crowd"), "crowd_next": next_level(&"crowd"),
		"value_mult": victims.chute_value_mult(),
		"shares": shares,
		"summons": summons.map(func(x: Dictionary) -> Dictionary:
			return {"weight": String(x["weight"]), "value_mult": x["value_mult"]}),
	}


## n ofiar na wolne pierscienie od lewej (wywolujacy pilnuje miejsca) -> wave_fell, victim_arrived.
func _fall(n: int, with_lead: bool) -> void:
	var landed: Array = []
	var ids: Array = []
	var lead := wave_lead() if with_lead else ([] as Array[StringName])
	for i in n:
		var k := rings.find(null)
		if k < 0:
			break
		var path_id: StringName = &""
		var v: VictimSystem.VictimInst
		if spawns.is_empty():
			v = _next_victim(lead[i] if i < lead.size() else &"")
		else:
			var planned: Dictionary = spawns.pop_front()
			path_id = StringName(str(planned["path_id"]))
			v = _planned_victim(planned)
		_land(v, k, path_id)
		landed.append(k)
		ids.append(v.id)
	EventBus.emit(&"wave_fell", {"n": ids.size(), "victims": ids, "rings_free": free_rings(), "wave": waves,
		"lead": mini(lead.size(), n)})
	_emit_arrived(landed)
	for k: int in landed:
		var v: VictimSystem.VictimInst = rings[k]
		if v != null and v.wanted:
			EventBus.emit(&"wanted_arrived", {"victim": v.id, "weight": String(v.weight_id), "hp_max": v.hp_max,
				"path_id": String(v.path_id), "ring": k})


## Ofiara laduje na pierscieniu k (victim_arrived po wave_fell – _emit_arrived).
func _land(v: VictimSystem.VictimInst, k: int, path_id: StringName = &"") -> void:
	WavePaths.enter(v, path_id)
	TrapSystem.arm(v)
	rings[k] = v
	v.arrived_tick = Run.life_time_ticks


## victim_arrived dla pierscieni (kolejnosc ladowania) – po wave_fell.
func _emit_arrived(ring_ids: Array) -> void:
	for k: int in ring_ids:
		var v: VictimSystem.VictimInst = rings[k]
		if v == null:
			continue
		var d := v.to_json()
		d["victim"] = v.id
		d["ring"] = k
		EventBus.emit(&"victim_arrived", d)
		Run.traps.field.on_landed(v)


func _revalue_all() -> void:
	for v: Variant in rings:
		if v != null:
			victims.revalue(v)
	EventBus.emit(&"victims_revalued", {"progress_mult": victims.progress_mult(), "step": victims.progress_step})
