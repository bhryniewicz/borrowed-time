# Zsyp (O1): ofiary spadaja falami do rynny (gutter) i stamtad na wolne pierscienie (rings). Pelne pierscienie =
# czekanie w rynnie bez kary, nic nie przepada; zwolnienie pierscienia -> ofiara z rynny spada od razu.
# Fala: wave_size co wave_interval_s × wave_interval_mult (staty), licznik w Run.life_time_ticks (stoi w pauzie).
# ROBOCZE (M2 §7, chute.wave_timer_stops_when_full): licznik fali stoi, gdy rynna niepusta.
# Na poczatku ticku: postep zycia (VictimSystem.update_progress) -> przeliczenie wyceny -> victims_revalued.
# Specyfikacja: docs/mechaniki/05_ofiary_i_zsyp.md §2.1. Instancja: Run.chute.
class_name ChuteSystem
extends RefCounted

## VictimSystem.VictimInst albo null (wolny pierscien).
var rings: Array = []
var gutter: Array = []
var wave_left_ticks: int = 0
## Fale od startu zycia (bez ofiar startowych).
var waves: int = 0
var victims: VictimSystem
var effects: EffectSystem
var _full: bool = false
var _full_since: int = 0


func _init(victim_system: VictimSystem, effect_system: EffectSystem) -> void:
	victims = victim_system
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Start zycia: pierscienie wg rings_start, start_count ofiar od razu (O1), licznik fali od pelnego interwalu.
func start_life() -> void:
	rings.clear()
	rings.resize(maxi(0, int(effects.stat(&"rings_start"))))
	gutter.clear()
	waves = 0
	_full = false
	var n := int(DB.balance.get_value("chute.start_count", 0))
	_fall(n, true)
	wave_left_ticks = interval_ticks()


func tick(_ticks: int = 1) -> void:
	if victims.update_progress():
		_revalue_all()
	if not gutter.is_empty() and bool(DB.balance.get_value("chute.wave_timer_stops_when_full", true)):
		return
	wave_left_ticks -= 1
	if wave_left_ticks <= 0:
		spawn_wave()


func interval_ticks() -> int:
	return maxi(1, DB.balance.s_to_ticks(effects.stat(&"wave_interval_s") * effects.stat(&"wave_interval_mult")))


func wave_size() -> int:
	return maxi(0, int(effects.stat(&"wave_size")))


## Fala: wave_size ofiar do rynny, potem drain(). Licznik od nowa.
func spawn_wave() -> void:
	waves += 1
	_fall(wave_size(), false)
	wave_left_ticks = interval_ticks()


## Zdejmuje ofiare z pierscienia (null = nie ma jej przy pierscieniu) i zsuwa nastepna z rynny.
func take(victim_id: int) -> VictimSystem.VictimInst:
	var k := ring_of(victim_id)
	if k < 0:
		return null
	var v: VictimSystem.VictimInst = rings[k]
	rings[k] = null
	drain()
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


func is_full() -> bool:
	return not gutter.is_empty()


func next_wave_s() -> float:
	return DB.balance.ticks_to_s(maxi(0, wave_left_ticks))


## Rynna -> wolne pierscienie (od lewej). Rynna niepusta po drain -> chute_full (raz na stan);
## oprozniona -> chute_drained.
func drain() -> void:
	while not gutter.is_empty() and rings.has(null):
		var k := rings.find(null)
		var v: VictimSystem.VictimInst = gutter.pop_front()
		rings[k] = v
		v.arrived_tick = Run.life_time_ticks
		var d := v.to_json()
		d["victim"] = v.id
		d["ring"] = k
		EventBus.emit(&"victim_arrived", d)
	if not gutter.is_empty() and not _full:
		_full = true
		_full_since = Run.life_time_ticks
		EventBus.emit(&"chute_full", {"gutter": gutter.size(), "rings": rings.size()})
	elif gutter.is_empty() and _full:
		_full = false
		EventBus.emit(&"chute_drained", {"waited_s": DB.balance.ticks_to_s(Run.life_time_ticks - _full_since)})


## Shuffle (M8): ofiary z pierscieni znikaja, od razu nowa fala w liczbie wolnych pierscieni.
func return_all_to_gutter() -> void:
	for k in rings.size():
		rings[k] = null
	_fall(free_rings(), false)


func to_json() -> Dictionary:
	var r: Array = []
	for v: Variant in rings:
		r.append((v as VictimSystem.VictimInst).to_json() if v != null else null)
	var g: Array = []
	for v: VictimSystem.VictimInst in gutter:
		g.append(v.to_json())
	return {
		"rings": r, "gutter": g, "gutter_count": gutter.size(), "full": is_full(),
		"wave_left_s": next_wave_s(), "wave_interval_s": DB.balance.ticks_to_s(interval_ticks()),
		"wave_size": wave_size(), "waves": waves, "progress_mult": victims.progress_mult(),
	}


func _fall(n: int, start: bool) -> void:
	var cap := int(DB.balance.get_value("chute.gutter_cap", 0))
	var ids: Array = []
	for i in n:
		if cap > 0 and gutter.size() >= cap:
			break
		var v := victims.roll_victim()
		gutter.append(v)
		ids.append(v.id)
	EventBus.emit(&"wave_fell", {"n": ids.size(), "victims": ids, "start": start, "rings_free": free_rings()})
	drain()


func _revalue_all() -> void:
	for v: Variant in rings:
		if v != null:
			victims.revalue(v)
	for v: VictimSystem.VictimInst in gutter:
		victims.revalue(v)
	EventBus.emit(&"victims_revalued", {"progress_mult": victims.progress_mult(), "step": victims.progress_step})
