# Zsyp (O1): ofiary spadaja falami do rynny (gutter) i stamtad na wolne pierscienie (rings). Pelne pierscienie =
# czekanie w rynnie bez kary, nic nie przepada; zwolnienie pierscienia -> ofiara z rynny spada od razu.
# Fala: wave_size co wave_interval_s × wave_interval_mult (staty), licznik w Run.life_time_ticks (stoi w pauzie).
# ROBOCZE (M2 §7, chute.wave_timer_stops_when_full): licznik fali stoi, gdy rynna niepusta.
# Na poczatku ticku: postep zycia (VictimSystem.update_progress) -> przeliczenie wyceny -> victims_revalued.
# M7 – Tlum (crowd, Krew) i Sito (sieve, Dusze) 0–4 z data/chute_upgrades.json (DB.chute_level): pierscienie
# = stat rings_start + (rings Tlumu − chute.rings), fala = stat wave_size + (wave Tlumu − chute.wave_size),
# interwal = (stat wave_interval_s + (interval_s Tlumu − baza) + (interval_s Sita − baza)) × wave_interval_mult
# (ROBOCZE, kamien M7 §7.6; nowy interwal od nastepnej fali), wycena × value_mult obu (VictimSystem). Zakup ->
# nowy pierscien od razu (drain), przeliczenie wyceny czekajacych (plakietka = wyplata, F9), chute_upgraded.
# M10 (drzewko Maszyny): RINGS (stat rings_start) od razu – sync_rings() po zakupie wezla; DRAGNET – co n-ta fala
# (stat wave_size_every_nth) × chute.dragnet_wave_mult.
# Specyfikacja: docs/mechaniki/05_ofiary_i_zsyp.md §2.1–2.3, §11. Instancja: Run.chute.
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
## M7: poziomy Tlumu i Sita (0 = baza).
var crowd_level: int = 0
var sieve_level: int = 0
## Q-135: why_disabled przy ostatnim poziomie Tlumu/Sita.
const WHY_MAX: StringName = &"max"
## M8: kolejka przyzwan z kart (FIFO): [{weight, value_mult, source}] – nastepne ofiary z Zsypu.
var summons: Array[Dictionary] = []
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
	crowd_level = 0
	sieve_level = 0
	victims.crowd_level = 0
	victims.sieve_level = 0
	rings.clear()
	rings.resize(rings_count())
	gutter.clear()
	waves = 0
	summons.clear()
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
	return maxi(1, DB.balance.s_to_ticks(interval_s()))


## Interwal fali w sekundach (przed zaokragleniem do tickow).
func interval_s() -> float:
	var base := float(DB.balance.get_value("chute.wave_interval_s", 0.0))
	var s := effects.stat(&"wave_interval_s")
	for pair: Array in [[&"crowd", crowd_level], [&"sieve", sieve_level]]:
		var lv := DB.chute_level(pair[0], pair[1])
		if lv.has("interval_s"):
			s += float(lv["interval_s"]) - base
	return maxf(0.0, s) * effects.stat(&"wave_interval_mult")


func wave_size() -> int:
	var add := 0
	var lv := DB.chute_level(&"crowd", crowd_level)
	if lv.has("wave"):
		add = int(lv["wave"]) - int(DB.balance.get_value("chute.wave_size", 0))
	return maxi(0, int(effects.stat(&"wave_size")) + add)


## Pierscienie: stat rings_start + dodatek Tlumu (rings poziomu − chute.rings).
func rings_count() -> int:
	var add := 0
	var lv := DB.chute_level(&"crowd", crowd_level)
	if lv.has("rings"):
		add = int(lv["rings"]) - int(DB.balance.get_value("chute.rings", 0))
	return maxi(0, int(effects.stat(&"rings_start")) + add)


# --- Tlum i Sito (M7) -------------------------------------------------------------------------------------------

func level_of(path: StringName) -> int:
	return crowd_level if path == &"crowd" else sieve_level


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


## Zakup poziomu (sprawdz can_upgrade wczesniej): zaplata, poziom +1, nowe pierscienie od razu, przeliczenie wyceny.
func upgrade(path: StringName) -> Dictionary:
	var nx := next_level(path)
	var cur := StringName(str(nx.get("currency", "blood")))
	var cost := int(nx.get("cost", 0))
	Run.spend(cur, cost, StringName("chute:%s" % path))
	if path == &"crowd":
		crowd_level += 1
	else:
		sieve_level += 1
	victims.crowd_level = crowd_level
	victims.sieve_level = sieve_level
	var want := rings_count()
	while rings.size() < want:
		rings.append(null)
	_revalue_all()
	var p := {
		"path": String(path), "level": level_of(path), "cost": cost, "currency": String(cur), "rings": rings.size(),
		"wave_size": wave_size(), "interval_s": DB.balance.ticks_to_s(interval_ticks()),
		"value_mult": victims.chute_value_mult(), "rare_pct": victims.rare_share() * VictimSystem.PCT,
		"light_pct": victims.light_pct(), "crowd_level": crowd_level, "sieve_level": sieve_level,
	}
	EventBus.emit(&"chute_upgraded", p)
	drain()
	return p


## Fala: wave_size ofiar do rynny (M10 DRAGNET: co n-ta fala × chute.dragnet_wave_mult), potem drain(). Licznik od nowa.
func spawn_wave() -> void:
	waves += 1
	_fall(wave_size_for(waves), false, is_dragnet_wave(waves))
	wave_left_ticks = interval_ticks()


## M10: rozmiar fali nr n (od 1): wave_size(), a gdy stat wave_size_every_nth = k > 0 i n % k == 0 –
## × chute.dragnet_wave_mult (DRAGNET: co 5. fala podwojna – ROBOCZE).
func wave_size_for(n: int) -> int:
	return roundi(wave_size() * (dragnet_mult() if is_dragnet_wave(n) else 1.0))


func is_dragnet_wave(n: int) -> bool:
	var every := int(effects.stat(&"wave_size_every_nth"))
	return every > 0 and n > 0 and n % every == 0


func dragnet_mult() -> float:
	return float(DB.balance.get_value("chute.dragnet_wave_mult", 1.0))


## M10: pierscienie wg biezacych statow (drzewko RINGS – od razu, kamien §14): dokłada wolne pierscienie i zsuwa
## ofiary z rynny. Mniej pierscieni niz jest – nic (ofiar nie zdejmujemy).
func sync_rings() -> void:
	var want := rings_count()
	if rings.size() >= want:
		return
	while rings.size() < want:
		rings.append(null)
	EventBus.emit(&"rings_changed", {"rings": rings.size(), "source": "stat"})
	drain()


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


## M8 Wezwij Ciezkiego/Niewinnego: nastepna ofiara z Zsypu ma ten Ciezar (FIFO) -> victim_summoned.
func summon(weight_id: StringName, value_mult: float, source: StringName) -> bool:
	if DB.get_def(&"victims", weight_id) == null:
		push_error("ChuteSystem.summon: nieznany Ciezar '%s' (%s)" % [weight_id, source])
		return false
	summons.append({"weight": weight_id, "value_mult": value_mult, "source": source})
	EventBus.emit(&"victim_summoned", {"weight": String(weight_id), "value_mult": value_mult,
		"source": String(source), "queued": summons.size()})
	return true


## M8 Przetasuj Kolejke: ofiary z pierscieni wracaja na KONIEC rynny (ROBOCZE), od razu spada nowa fala w liczbie
## pierscieni i wchodzi na pierscienie pierwsza -> rings_shuffled {returned, fell}.
func shuffle_rings(source: StringName) -> bool:
	var back: Array = []
	for k in rings.size():
		if rings[k] != null:
			back.append(rings[k])
			rings[k] = null
	var old_gutter := gutter.duplicate()
	gutter.clear()
	var fresh: Array = []
	for i in rings.size():
		fresh.append(_next_victim())
	gutter.append_array(fresh)
	gutter.append_array(old_gutter)
	gutter.append_array(back)
	var ids: Array = []
	for v: VictimSystem.VictimInst in fresh:
		ids.append(v.id)
	EventBus.emit(&"wave_fell", {"n": ids.size(), "victims": ids, "start": false, "rings_free": free_rings(),
		"dragnet": false, "wave": waves})
	EventBus.emit(&"rings_shuffled", {"returned": back.map(func(x: VictimSystem.VictimInst) -> int: return x.id),
		"fell": ids, "source": String(source)})
	drain()
	return true


## Ofiara z Zsypu: najpierw przyzwanie z kolejki kart (M8), inaczej losowanie.
func _next_victim() -> VictimSystem.VictimInst:
	if not summons.is_empty():
		var s: Dictionary = summons.pop_front()
		return victims.summon_victim(s["weight"], float(s["value_mult"]))
	return victims.roll_victim()


func to_json() -> Dictionary:
	var r: Array = []
	for v: Variant in rings:
		r.append((v as VictimSystem.VictimInst).to_json() if v != null else null)
	var g: Array = []
	for v: VictimSystem.VictimInst in gutter:
		g.append(v.to_json())
	var shares := {}
	var table := victims.share_table()
	for k: Variant in table:
		shares[String(k)] = float(table[k])
	return {
		"rings": r, "gutter": g, "gutter_count": gutter.size(), "full": is_full(),
		"wave_left_s": next_wave_s(), "wave_interval_s": DB.balance.ticks_to_s(interval_ticks()),
		"wave_size": wave_size(), "waves": waves, "progress_mult": victims.progress_mult(),
		"dragnet_every": int(effects.stat(&"wave_size_every_nth")), "next_wave_size": wave_size_for(waves + 1),
		"crowd_level": crowd_level, "sieve_level": sieve_level, "crowd_max": DB.chute_max_level(&"crowd"),
		"sieve_max": DB.chute_max_level(&"sieve"), "crowd_next": next_level(&"crowd"),
		"sieve_next": next_level(&"sieve"), "value_mult": victims.chute_value_mult(),
		"rare_pct": victims.rare_share() * VictimSystem.PCT, "light_pct": victims.light_pct(),
		"marked_pct": victims.marked_chance() * VictimSystem.PCT, "marked_since": victims.marked_since,
		"shares": shares,
		"summons": summons.map(func(x: Dictionary) -> Dictionary:
			return {"weight": String(x["weight"]), "value_mult": x["value_mult"]}),
	}


## dragnet (Q-196): fala powiekszona przez DRAGNET (co n-ta fala × chute.dragnet_wave_mult) – pole w wave_fell.
func _fall(n: int, start: bool, dragnet: bool = false) -> void:
	var cap := int(DB.balance.get_value("chute.gutter_cap", 0))
	var ids: Array = []
	for i in n:
		if cap > 0 and gutter.size() >= cap:
			break
		var v := _next_victim()
		gutter.append(v)
		ids.append(v.id)
	EventBus.emit(&"wave_fell", {"n": ids.size(), "victims": ids, "start": start, "rings_free": free_rings(),
		"dragnet": dragnet, "wave": waves})
	drain()


func _revalue_all() -> void:
	for v: Variant in rings:
		if v != null:
			victims.revalue(v)
	for v: VictimSystem.VictimInst in gutter:
		victims.revalue(v)
	EventBus.emit(&"victims_revalued", {"progress_mult": victims.progress_mult(), "step": victims.progress_step})
