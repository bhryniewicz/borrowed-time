# Zsyp (O1, D204 – Z07): ofiary spadaja falami prosto na wolne pierscienie (rings, od lewej). Fale sie NIE kumuluja:
# nadwyzka fali bez wolnego pierscienia przepada od razu (bez rynny i kolejki) – licznik straconych z ostatniej
# fali (lost_last_wave, snapshot chute.lost) + zdarzenie wave_lost {n, wave, total, rings}. Stracone ofiary nie sa
# losowane (strumien victims i kolejka przyzwan z kart stoja – przyzwanie czeka na ofiare, ktora spadnie).
# Fala: wave_size co wave_interval_s × wave_interval_mult (staty), licznik w Run.life_time_ticks (stoi w pauzie);
# licznik fali leci zawsze (pasek nie stoi przy pelnych pierscieniach – D204).
# Na poczatku ticku: postep zycia (VictimSystem.update_progress) -> przeliczenie wyceny -> victims_revalued.
# M7 – Tlum (crowd, Krew) 0–4 z data/chute_upgrades.json (DB.chute_level; Sito usuniete 21.12.2026): pierscienie
# = stat rings_start + (rings Tlumu − chute.rings), fala = stat wave_size + (wave Tlumu − chute.wave_size),
# interwal = (stat wave_interval_s + (interval_s Tlumu − baza)) × wave_interval_mult
# (ROBOCZE, kamien M7 §7.6; nowy interwal od nastepnej fali), wycena × value_mult Tlumu (VictimSystem). Zakup ->
# nowy (pusty do nastepnej fali – D204) pierscien od razu, przeliczenie wyceny czekajacych (plakietka = wyplata,
# F9), chute_upgraded.
# M10: DRAGNET – co n-ta fala (stat wave_size_every_nth) × chute.dragnet_wave_mult.
# 21.12.2026: poziom ma skonczona liczbe fal (waves_total – LevelSystem.waves; 0 = bez konca). Po ostatniej fali nic juz
# nie spada; gdy minie jej interwal, cleared = true i LifeSystem konczy zycie wygrana poziomu.
# 24.12.2026: w petli pietra (PhaseSystem.on) wlasny licznik fal stoi, nie ma ofiar startowych ani strat – ofiary
# wpuszcza PhaseSystem (spawn_batch, land_victim); DRAGNET, interwal i rozmiar fali nie dzialaja.
# Specyfikacja: docs/mechaniki/05_ofiary_i_zsyp.md §2.1–2.3, §11. Instancja: Run.chute.
class_name ChuteSystem
extends RefCounted

## VictimSystem.VictimInst albo null (wolny pierscien).
var rings: Array = []
var wave_left_ticks: int = 0
## D204: stracone (bez wolnego pierscienia) w ostatniej fali i w calym zyciu.
var lost_last_wave: int = 0
var lost_total: int = 0
## Fale od startu zycia (bez ofiar startowych).
var waves: int = 0
## Wszystkie fale poziomu przeszly (ostatnia odczekala swoj interwal).
var cleared: bool = false
var victims: VictimSystem
var effects: EffectSystem
## M7: poziom Tlumu (0 = baza).
var crowd_level: int = 0
## Q-135: why_disabled przy ostatnim poziomie Tlumu.
const WHY_MAX: StringName = &"max"
## Z5 (feedback 14.11.2026): strumien Rng szansy +1 skazanca w fali.
const STREAM_CHUTE: StringName = &"chute"
## M8: kolejka przyzwan z kart (FIFO): [{weight, value_mult, source}] – nastepne ofiary z Zsypu.
var summons: Array[Dictionary] = []
## Petla pietra: atak stworow biezacej fali (PhaseSystem, data/floors.json).
var spawn_attack: float = 0.0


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
	victims.crowd_level = 0
	rings.clear()
	rings.resize(rings_count())
	waves = 0
	cleared = false
	lost_last_wave = 0
	lost_total = 0
	summons.clear()
	if PhaseSystem.on():
		wave_left_ticks = 0
		return
	var n := int(DB.balance.get_value("chute.start_count", 0))
	_fall(n, true)
	wave_left_ticks = interval_ticks()


func tick(_ticks: int = 1) -> void:
	if victims.update_progress():
		_revalue_all()
	if cleared or PhaseSystem.on():
		return
	wave_left_ticks -= 1
	if wave_left_ticks > 0:
		return
	if is_last_wave():
		wave_left_ticks = 0
		cleared = true
	else:
		spawn_wave()


## Fale poziomu do przejscia (0 = bez konca).
func waves_total() -> int:
	if PhaseSystem.on():
		return Run.phase.waves_in_run()
	return LevelSystem.waves(Run.circle, Run.level)


## Ostatnia fala poziomu juz spadla.
func is_last_wave() -> bool:
	var total := waves_total()
	return total > 0 and waves >= total


func interval_ticks() -> int:
	return maxi(1, DB.balance.s_to_ticks(interval_s()))


## Interwal fali w sekundach (przed zaokragleniem do tickow).
func interval_s() -> float:
	var base := float(DB.balance.get_value("chute.wave_interval_s", 0.0))
	var s := effects.stat(&"wave_interval_s")
	var lv := DB.chute_level(&"crowd", crowd_level)
	if lv.has("interval_s"):
		s += float(lv["interval_s"]) - base
	return maxf(0.0, s) * effects.stat(&"wave_interval_mult")


## Fala: stat wave_size + dodatek Tlumu.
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


## Poziom +1 bez zaplaty (efekt chute_upgrade z Lady – CounterSystem placi): nowe pierscienie od razu (puste do
## nastepnej fali – D204; kazdy -> ring_forged {index, rings, source} – efekt wbicia w sciane, D207), przeliczenie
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
		"wave_size": wave_size(), "interval_s": DB.balance.ticks_to_s(interval_ticks()),
		"value_mult": victims.chute_value_mult(),
		"crowd_level": crowd_level,
	}
	EventBus.emit(&"chute_upgraded", p)
	return p


## Fala: wave_size ofiar na wolne pierscienie, reszta przepada (D204; M10 DRAGNET: co n-ta fala ×
## chute.dragnet_wave_mult). Licznik od nowa.
func spawn_wave() -> void:
	waves += 1
	var n := wave_size_for(waves)
	# Z5 (feedback 14.11.2026): szansa +1 skazanca w fali (strumien Rng chute; bez rzutu przy 0 – strumien stoi).
	var extra := 1 if wave_extra_pct() > 0.0 and Rng.roll(STREAM_CHUTE, wave_extra_pct()) else 0
	_fall(n + extra, false, is_dragnet_wave(waves), extra)
	wave_left_ticks = interval_ticks()
	if Run.years_sys != null:
		Run.years_sys.on_wave()


## Petla pietra: do n ofiar na wolne pierscienie (reszta czeka u PhaseSystem). lead – pierwsza grupa fali
## (perki wave_lead_*). Zwraca, ile stanelo.
func spawn_batch(n: int, lead: bool) -> int:
	var fit := mini(n, free_rings())
	if fit > 0:
		_fall(fit, false, false, 0, lead)
	return maxi(0, fit)


## Petla pietra: gotowa ofiara (boss) na pierwszy wolny pierscien. false = brak miejsca.
func land_victim(v: VictimSystem.VictimInst) -> bool:
	var k := rings.find(null)
	if k < 0:
		return false
	_land(v, k)
	_emit_arrived([k])
	return true


## Z5: szansa (0–1) na +1 skazanca w fali (stat wave_extra_chance_pct).
func wave_extra_pct() -> float:
	return clampf(effects.stat(&"wave_extra_chance_pct"), 0.0, 1.0)


## Z3: rodzaje pierwszych skazancow fali (staty wave_lead_hardened, wave_lead_contrite – najpierw Zatwardziali).
func wave_lead() -> Array[StringName]:
	var out: Array[StringName] = []
	for pair: Array in [[&"hardened", &"wave_lead_hardened"], [&"contrite", &"wave_lead_contrite"]]:
		for i in maxi(0, int(effects.stat(pair[1]))):
			out.append(pair[0])
	return out


## M10: rozmiar fali nr n (od 1): wave_size(), a gdy stat wave_size_every_nth = k > 0 i n % k == 0 –
## × chute.dragnet_wave_mult (DRAGNET: co 5. fala podwojna – ROBOCZE).
func wave_size_for(n: int) -> int:
	return roundi(wave_size() * (dragnet_mult() if is_dragnet_wave(n) else 1.0))


func is_dragnet_wave(n: int) -> bool:
	var every := int(effects.stat(&"wave_size_every_nth"))
	return every > 0 and n > 0 and n % every == 0


func dragnet_mult() -> float:
	return float(DB.balance.get_value("chute.dragnet_wave_mult", 1.0))


## Zdejmuje ofiare z pierscienia (null = nie ma jej przy pierscieniu); pierscien wolny do nastepnej fali (D204).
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


## M8 Przetasuj Kolejke (D204 – bez rynny; Q49 otwarte, minimalna zmiana): ofiary z pierscieni wracaja do Zsypu
## i NIE wracaja (wczesniej: koniec rynny), od razu spada nowa fala w liczbie pierscieni -> rings_shuffled
## {returned, fell}. Zwroconych nie liczymy do straconych (wave_lost – tylko nadwyzka fali).
func shuffle_rings(source: StringName) -> bool:
	var back: Array = []
	for k in rings.size():
		if rings[k] != null and (rings[k] as VictimSystem.VictimInst).boss == &"":  # boss zostaje na miejscu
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
	EventBus.emit(&"wave_fell", {"n": ids.size(), "victims": ids, "start": false, "rings_free": free_rings(),
		"dragnet": false, "wave": waves, "lost": 0})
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


func _roll_next(lead: StringName) -> VictimSystem.VictimInst:
	if not summons.is_empty():
		var s: Dictionary = summons.pop_front()
		return victims.summon_victim(s["weight"], float(s["value_mult"]))
	if lead != &"" and DB.victim(lead) != null:
		return victims.roll_victim_as(lead)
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
		"rings": r, "lost": lost_last_wave, "lost_total": lost_total, "free_rings": free_rings(),
		"wave_interval_s": DB.balance.ticks_to_s(interval_ticks()),
		"wave_size": wave_size(), "waves": waves,
		"waves_total": waves_total(), "last_wave": is_last_wave(), "cleared": cleared,
		"progress_mult": victims.progress_mult(),
		"dragnet_every": int(effects.stat(&"wave_size_every_nth")), "next_wave_size": wave_size_for(waves + 1),
		"wave_extra_pct": wave_extra_pct() * VictimSystem.PCT,
		"wave_lead": wave_lead().map(func(w: StringName) -> String: return String(w)),
		"crowd_level": crowd_level, "crowd_max": DB.chute_max_level(&"crowd"), "crowd_next": next_level(&"crowd"),
		"value_mult": victims.chute_value_mult(),
		"shares": shares,
		"summons": summons.map(func(x: Dictionary) -> Dictionary:
			return {"weight": String(x["weight"]), "value_mult": x["value_mult"]}),
	}


## Fala (D204): n ofiar na wolne pierscienie od lewej (victim_arrived), nadwyzka przepada bez losowania. Fala
## (nie start) ustawia lost_last_wave (takze 0 – licznik −N znika po fali bez strat) i przy stracie emituje
## wave_lost. dragnet (Q-196): fala powiekszona przez DRAGNET – pole w wave_fell.
func _fall(n: int, start: bool, dragnet: bool = false, extra: int = 0,
		with_lead: bool = true) -> void:
	var landed: Array = []
	var ids: Array = []
	var lost := 0
	var lead := wave_lead() if with_lead and not start else ([] as Array[StringName])
	for i in n:
		var k := rings.find(null)
		if k < 0:
			lost = n - i
			break
		var v := _next_victim(lead[i] if i < lead.size() else &"")
		_land(v, k)
		landed.append(k)
		ids.append(v.id)
	EventBus.emit(&"wave_fell", {"n": ids.size(), "victims": ids, "start": start, "rings_free": free_rings(),
		"dragnet": dragnet, "wave": waves, "lost": lost, "extra": extra, "lead": mini(lead.size(), n)})
	_emit_arrived(landed)
	if not start:
		lost_last_wave = lost
	if lost > 0:
		lost_total += lost
		EventBus.emit(&"wave_lost", {"n": lost, "wave": waves, "total": lost_total, "rings": rings.size(),
			"wave_size": n, "start": start})


## Ofiara laduje na pierscieniu k (victim_arrived po wave_fell – _emit_arrived).
func _land(v: VictimSystem.VictimInst, k: int) -> void:
	TrapSystem.arm(v)
	rings[k] = v
	v.arrived_tick = Run.life_time_ticks


## victim_arrived dla pierscieni (kolejnosc ladowania) – po wave_fell, jak dawniej po drain().
func _emit_arrived(ring_ids: Array) -> void:
	for k: int in ring_ids:
		var v: VictimSystem.VictimInst = rings[k]
		if v == null:
			continue
		var d := v.to_json()
		d["victim"] = v.id
		d["ring"] = k
		EventBus.emit(&"victim_arrived", d)


func _revalue_all() -> void:
	for v: Variant in rings:
		if v != null:
			victims.revalue(v)
	EventBus.emit(&"victims_revalued", {"progress_mult": victims.progress_mult(), "step": victims.progress_step})
