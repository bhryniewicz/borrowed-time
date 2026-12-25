# Zycie: piasek startowy ze statu start_sand, ratunek przy 0 (before_death), koniec przy 0 piasku (ostatni w
# Run.tick()), Blizny znalezione w zyciu (scar_found) i rozliczenie (settle) – M3.
# Kolejnosc przy zerze (mechaniki/01 §2.7, D25): before_death() – Borrowed Minute (extra_life_minute_once, M3),
# potem GameAPI.end_life(&"sand_out"). Zero w pauzie albo przy otwartej nakladce Kajdan czeka na jej koniec.
# Wygrana poziomu (21.12.2026): ChuteSystem.cleared → end_life(level_closed) przed sprawdzeniem piasku.
# Wzor Blizn (D6 – ROBOCZE, dobiera Analityk): floor(minuty × scars_per_minute)
# + premie first_bonuses (w tym za ukonczone zlecenie) + znalezione; naliczanie i progi kursu – ShareTrackSystem.
# Liczby: balance.json → life. Specyfikacja: mechaniki/00 §10, API.md.
class_name LifeSystem
extends RefCounted

## Pola summary porownywane przez first_bonuses.when: wartosc w [min, max] (null = bez granicy).
const RANGE_MIN := 0
const RANGE_MAX := 1
const SECONDS_PER_MINUTE := 60.0

var effects: EffectSystem
## Liczniki zycia do podsumowania i premii.
var trials_won: int = 0
var trials_total: int = 0
var wrong_currency: int = 0
var victims_processed: int = 0
## Blizny znalezione w zyciu (B4: bez licznika w HUD; suma w podsumowaniu jako Found in the cellar).
var scars_found: int = 0
## [{source, amount}] – kolejnosc znalezien.
var found_log: Array[Dictionary] = []
var _connections: Array[Dictionary] = []  # {signal, callable}
## Zrodla scar_sources: {entry, count}.
var _sources: Array[Dictionary] = []
## Zrodla per zdarzenie: jedno podlaczenie na sygnal (Godot 4.7: bind tej samej metody = ten sam callable, Q-077).
var _sources_by_event: Dictionary = {}


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system
	_listen(&"trial_resolved", _on_trial)
	_listen(&"victim_died", _on_processed)
	_listen(&"victim_spared", _on_processed)
	_listen(&"enemy_killed", _on_enemy_killed)
	var list: Variant = DB.balance.get_value("life.scar_sources", [])
	if list is Array:
		for e: Variant in list:
			if not e is Dictionary:
				continue
			var event := StringName(str((e as Dictionary).get("event", "")))
			if not EventBus.has_signal(event):
				push_error("LifeSystem: scar_sources '%s' – zdarzenie '%s' bez sygnalu" % [e.get("id"), event])
				continue
			var src := {"entry": (e as Dictionary).duplicate(true), "count": 0}
			_sources.append(src)
			if not _sources_by_event.has(event):
				_sources_by_event[event] = []
				_listen(event, _on_source_group.bind(event))
			(_sources_by_event[event] as Array).append(src)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


## Start zycia: piasek = start_sand (staty po efektach startu).
func on_life_start() -> void:
	Hourglass.start_life(DB.balance.s_to_ticks(effects.stat(&"start_sand")))


func tick(_ticks: int = 1) -> void:
	# 21.12.2026: wszystkie fale poziomu przeszly = wygrana (takze gdy piasek konczy sie w tym samym ticku).
	# 24.12.2026: w petli pietra – wygrana z PhaseSystem (boss ostatniego pietra).
	if Run.is_alive and ((Run.chute != null and Run.chute.cleared) or (PhaseSystem.on() and Run.phase.won)):
		GameAPI.end_life(LevelSystem.REASON_CLOSED)
		return
	# 25.12.2026: petla pietra – zepsute wszystkie Maszyny w fali albo hordzie.
	if Run.is_alive and PhaseSystem.on() and Run.phase.health.all_destroyed():
		GameAPI.end_life(MachineHealth.REASON_DESTROYED)
		return
	if not Run.is_alive or not Hourglass.is_out():
		return
	var ys := Run.years_sys
	if ys != null and ys.overlay() != &"":
		return
	if PhaseSystem.on() and Run.phase.holds_clock():
		return
	if before_death():
		return
	GameAPI.end_life(&"sand_out")


## Hak ratunku przy 0 piasku: true = cos uratowalo zycie (piasek dodany). M3: Borrowed Minute
## (extra_life_minute_once – raz na zrodlo na zycie) → sand_added {source: perk:…}, borrowed_minute_used, dymek.
func before_death() -> bool:
	var r := effects.take_rescue() if effects != null else {}
	if r.is_empty():
		return false
	var ticks := DB.balance.s_to_ticks(float(r["value_s"]))
	if not Hourglass.add_sand(ticks, r["source"]):
		return false
	EventBus.emit(&"borrowed_minute_used", {
		"source": String(r["source"]), "amount_s": DB.balance.ticks_to_s(ticks), "sand_s": Hourglass.sand_s(),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks), "left": effects.rescues_left(),
	})
	return true


## Blizna znaleziona w zyciu (zrodla z balance.json → life.scar_sources; Alembik – D6).
func add_found(amount: int, source: StringName, machine: int = -1) -> void:
	if amount <= 0 or not Run.is_alive:
		return
	scars_found += amount
	found_log.append({"source": String(source), "amount": amount})
	var p := {"amount": amount, "source": String(source), "total": scars_found}
	if machine >= 0:
		p["machine"] = machine
	EventBus.emit(&"scar_found", p)


## Rozliczenie (GameAPI._settle po life_ended): uzupelnia `summary` o Blizny i liczniki, zmienia Meta
## (scars, lives_played, totals, best_life_s, machines_known). Zapis i life_settled robi GameAPI.
func settle(summary: Dictionary) -> Dictionary:
	var life_s := DB.balance.ticks_to_s(Run.life_time_ticks)
	var minutes := life_s / SECONDS_PER_MINUTE
	var per_min := float(DB.balance.get_value("life.scars_per_minute", 0.0))
	var s := summary
	s["time_s"] = life_s
	s["minutes"] = minutes
	s["trials_won"] = trials_won
	s["trials_total"] = trials_total
	s["wrong_currency"] = wrong_currency
	s["victims_processed"] = victims_processed
	s["finished"] = int(str(s.get("reason", "")) == String(LevelSystem.REASON_CLOSED))
	# Zlecenie zerwane (26.12.2026): statystyki zostaja, Udzialow brak – zadnych wierszy, premii ani oferty.
	var paid := str(s.get("outcome", "")) != LevelSystem.OUTCOME_ABANDONED
	var found := scars_found if paid else 0
	var scars_time := floori(minutes * per_min + ResolveSystem.EPS) if paid else 0
	var rows: Array = [] if not paid else [{
		"id": "minutes", "label_key": "SCARS_MINUTES_FMT", "args": {"m": floori(minutes), "k": per_min},
		"scars": scars_time,
	}]
	var bonus_total := 0
	var bonuses: Array = []
	var list: Variant = DB.balance.get_value("life.first_bonuses", [])
	if paid and list is Array:
		for b: Variant in list:
			if b is Dictionary and _matches((b as Dictionary).get("when", {}), s):
				var n := int(b.get("scars", 0))
				bonus_total += n
				var row := {"id": str(b.get("id", "")), "label_key": str(b.get("label_key", "")), "args": {},
					"scars": n}
				bonuses.append({"id": row["id"], "scars": n})
				rows.append(row)
	if found > 0:
		rows.append({"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": found})
	var total := maxi(0, scars_time + bonus_total + found)
	ShareGambleSystem.settle(s, total, s["finished"] == 1)  # Udzialy do kursu albo oferta „postaw premie”
	Meta.lives_played += 1
	for key: String in ["kills", "spared", "survivors", "trials_won"]:
		Meta.totals[key] = int(Meta.totals.get(key, 0)) + int(s.get(key, 0))
	Meta.totals["lives"] = int(Meta.totals.get("lives", 0)) + 1
	Meta.totals["time_s"] = int(Meta.totals.get("time_s", 0)) + floori(float(s.get("seconds", 0.0)))
	var new_best := life_s > Meta.best_life_s
	if new_best:
		Meta.best_life_s = life_s
	if Run.machines != null:
		for m in Run.machines.instances:
			if not Meta.machines_known.has(m.def_id):
				Meta.machines_known.append(m.def_id)
	s["first_bonuses"] = bonuses
	s["scar_rows"] = rows
	s["scars_time"] = scars_time
	s["scars_bonus"] = bonus_total
	s["scars_found"] = found
	s["scars_found_log"] = found_log.duplicate(true)
	s["scars_total"] = total
	s["best_life_s"] = Meta.best_life_s
	s["new_best"] = new_best
	s["demon_key"] = _death_line()
	return s


## Kwestia demona na podsumowaniu: DEMON_DEATH_n ze strumienia flavor (nie rusza strumieni gry).
func _death_line() -> String:
	var n := int(DB.balance.get_value("life.death_lines", 0))
	if n <= 0:
		return ""
	return "DEMON_DEATH_%d" % Rng.randi_range(&"flavor", 1, n)


## when = {pole: [min|null, max|null]} – wszystkie pola summary w zakresach.
static func _matches(when: Variant, s: Dictionary) -> bool:
	if not when is Dictionary:
		return false
	for k: Variant in when:
		var r: Variant = (when as Dictionary)[k]
		if not r is Array or (r as Array).size() <= RANGE_MAX:
			return false
		var v := float(s.get(k, 0))
		var lo: Variant = r[RANGE_MIN]
		var hi: Variant = r[RANGE_MAX]
		if lo != null and v < float(lo):
			return false
		if hi != null and v > float(hi):
			return false
	return true


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})


func _on_trial(p: Dictionary) -> void:
	if not Run.is_alive:
		return
	trials_total += 1
	if bool(p.get("survived", false)):
		trials_won += 1


func _on_enemy_killed(_p: Dictionary) -> void:
	if Run.is_alive:
		victims_processed += 1


func _on_processed(p: Dictionary) -> void:
	if not Run.is_alive:
		return
	victims_processed += 1
	if str(p.get("reason", "")) == String(ResolveSystem.REASON_WRONG_CURRENCY):
		wrong_currency += 1


## Zrodlo Blizny: {id, amount, event, where?: {pole: wartosc}, nth?: n (tylko n-te zdarzenie), chance?: 0–1
## (strumien scars)}.
func _on_source_group(p: Dictionary, event: StringName) -> void:
	for src: Dictionary in _sources_by_event.get(event, []):
		_on_source(p, src)


func _on_source(p: Dictionary, src: Dictionary) -> void:
	if not Run.is_alive:
		return
	var e: Dictionary = src["entry"]
	var where: Variant = e.get("where", {})
	if where is Dictionary:
		for k: Variant in where:
			if str(p.get(k, "")) != str((where as Dictionary)[k]):
				return
	src["count"] = int(src["count"]) + 1
	var nth := int(e.get("nth", 0))
	if nth > 0 and int(src["count"]) != nth:
		return
	var chance := float(e.get("chance", 1.0))
	if chance < 1.0 and not Rng.roll(&"scars", chance):
		return
	add_found(int(e.get("amount", 1)), StringName(str(e.get("id", "unknown"))), int(p.get("machine", -1)))
