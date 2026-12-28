# Bledy danych petli pietra: data/floors.json i balance.json phase.* oraz walidatory czesci PhaseSystem (DB.validate).
extends RefCounted


static func validate() -> Array[String]:
	var out: Array[String] = []
	var kinds := [PhaseSystem.KIND_WAVE, PhaseSystem.KIND_HORDE]
	var bosses := [String(PhaseSystem.BOSS_MINI), String(PhaseSystem.BOSS_MAIN)]
	var plans: Variant = DB.floors.get("plans", null)
	if not plans is Array or (plans as Array).is_empty():
		return ["floors.json: brak planow pieter (plans)"]
	for i in (plans as Array).size():
		var rows: Variant = plans[i]
		var where := "floors.json pietro %d" % (i + 1)
		if not rows is Array or (rows as Array).is_empty():
			out.append("%s: pusty plan" % where)
			continue
		for e: Variant in rows:
			if not e is Dictionary or not kinds.has(str((e as Dictionary).get("kind", ""))):
				out.append("%s: wpis bez kind wave|horde" % where)
			elif float((e as Dictionary).get("time_drain_s", 0.0)) < 0.0:
				out.append("%s: time_drain_s musi byc >= 0" % where)
			elif float((e as Dictionary).get("attack", 0.0)) < 0.0 or float((e as Dictionary).get("boss_attack", 0.0)) < 0.0:
				out.append("%s: attack i boss_attack musza byc >= 0" % where)
			elif int((e as Dictionary).get("count", 0)) <= 0:
				out.append("%s: count musi byc > 0" % where)
			elif not bosses.has(str((e as Dictionary).get("boss", PhaseSystem.BOSS_MINI))):
				out.append("%s: boss = mini | main" % where)
		var last: Variant = (rows as Array).back()
		if last is Dictionary and str((last as Dictionary).get("kind", "")) != PhaseSystem.KIND_HORDE:
			out.append("%s: ostatni wpis musi byc horda" % where)
	if _num("floor_time_s.min") <= 0.0 or _num("floor_time_s.max") < _num("floor_time_s.min"):
		out.append("balance.json phase.floor_time_s: 0 < min <= max")
	if _num("break_seconds_min") < 1.0 or _num("break_seconds_max") < _num("break_seconds_min"):
		out.append("balance.json phase.break_seconds_min/max: 1 <= min <= max")
	out.append_array(PhaseReward.validate())
	out.append_array(MachineHealth.validate())
	out.append_array(PhaseSystem.Moves.validate())
	out.append_array(PhaseSystem.BossCard.validate())
	out.append_array(PhaseSystem.FloorClock.validate())
	out.append_array(PhaseSystem.PlayWait.validate())
	out.append_array(PhaseSystem.Route.validate())
	out.append_array(PhaseSystem.FloorGen.validate())
	out.append_array(TrapSystem.validate())
	out.append_array(PhaseSystem.Pool.validate())
	var pays: Dictionary = DB.balance.get_value("phase.wave_pay", {})
	for key: String in kinds + bosses:
		if not pays.get(key, null) is Dictionary:
			out.append("balance.json phase.wave_pay: brak '%s'" % key)
			continue
		for cur: String in pays[key]:
			if not BattleReelSystem.CURRENCIES.has(cur) or int(pays[key][cur]) < 0:
				out.append("balance.json phase.wave_pay.%s: '%s' – znana waluta i kwota >= 0" % [key, cur])
	var limits: Dictionary = DB.balance.get_value("phase.boss.limit_s", {})
	for k: String in limits:
		if k != String(PhaseSystem.BOSS_MAIN) or float(limits[k]) < 0.0:
			out.append("balance.json phase.boss.limit_s: tylko klucz main, wartosc >= 0 (jest '%s')" % k)
	for k: String in bosses:
		var bar: Array = DB.balance.get_value("phase.boss.bar_ticks_hp.%s" % k, [])
		if bar.size() != PhaseSystem.BAR_TICKS or float(bar.min()) <= 0.0:
			out.append("balance.json phase.boss.bar_ticks_hp.%s: [drobna, gruba], obie > 0" % k)
	out.append_array(PhaseSystem.Depth.validate())
	for k: String in ["boss.mini_hp", "boss.main_hp", "boss.deep_hp_mult", "spawn_batch"]:
		if _num(k) < 1.0:
			out.append("balance.json phase.%s musi byc >= 1" % k)
	return out


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.%s" % key, 0.0))
