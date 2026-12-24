# Destylacja dalej – hazard w Alembiku (decyzja autora 23–24.12.2026; liczby survivors.distill.*, ROBOCZE).
# Gotowe naczynie (SurvivorSystem.Cauldron, ready) = wybor: alembic_collect (zbieram) albo alembic_distill (gram dalej),
# po kazdym sukcesie znow ten sam. Stawka to zawsze cala zawartosc, prob bez limitu; porazka = naczynie puste.
# Sukces: krysztal losowany wg wag `weights` (wiersz = proba) sposrod nie gorszych niz ten w naczyniu (kolejnosc
# `rank`; decyzja autora 24.12.2026) zastepuje zawartosc; sztuk bez zmian (1), moze wypasc ten sam. Wynik nastepnego
# sukcesu (Cauldron.next_result) jest losowany z gory i zapisany, wiec wczytanie nie daje nowego rzutu; UI go nie
# pokazuje, beben bierze symbole z `pool`.
# Najlepszy krysztal (ostatni w `rank`, dzis Opal; decyzja autora 24.12.2026) nie ma dalszej destylacji: wylosowany
# w probie od razu trafia do zapasu (alembic_collected z auto = true) i naczynie jest puste; gotowy prosto z saczenia
# czeka na odslone i ma tylko alembic_collect.
# Strumien Rng &"distill" – nie przesuwa tabeli Alembiku. Stan w Cauldron, wiec zapis zycia obejmuje go sam.
# Logika natychmiastowa; pokaz i ewentualna pauza na czas decyzji – UI.
class_name AlembicDistill
extends RefCounted

const STREAM: StringName = &"distill"
const ACTION: StringName = &"alembic_distill"
## kind akcji – boty go pomijaja (BotBase.allow_distill), wiec domyslnie zbieraja.
const KIND: StringName = &"distill"
## W naczyniu jest najlepszy krysztal, nie ma krysztalu (wynik souls_x3 ze starego zapisu) albo brak danych.
const WHY_NO_DISTILL: StringName = &"no_distill"
const PCT := 0.01


static func _cfg(key: String, default: Variant) -> Variant:
	return DB.balance.get_value("survivors.distill." + key, default)


## Szansa proby po `level` udanych (0 = pierwsza): tabela chances, dalej ostatnia × chance_tail_mult za kazda kolejna.
## Zaokraglona do pelnych procentow – ta sama liczba na ekranie i w rzucie. Brak tabeli = 0.
static func chance(level: int) -> float:
	var list: Array = _cfg("chances", [])
	if list.is_empty():
		return 0.0
	var last := list.size() - 1
	if level <= last:
		return float(list[level])
	var p := float(list[last]) * pow(float(_cfg("chance_tail_mult", 1.0)), level - last)
	return maxf(float(_cfg("chance_min", 0.0)), snappedf(p, PCT))


## Wagi wszystkich krysztalow {krysztal: waga} dla proby po `level` udanych; po ostatnim wierszu – ostatni. Brak = {}.
static func weights(level: int) -> Dictionary:
	var rows: Array = _cfg("weights", [])
	return rows[mini(level, rows.size() - 1)] if not rows.is_empty() else {}


## Miejsce krysztalu w `rank` (0 = najgorszy); spoza listy = -1.
static func rank(crystal: StringName) -> int:
	var order: Array = _cfg("rank", [])
	return order.find(String(crystal))


## Najlepszy krysztal wg danych (ostatni w `rank`) – nie ma juz czego poprawiac.
static func is_top(crystal: StringName) -> bool:
	var order: Array = _cfg("rank", [])
	return not order.is_empty() and rank(crystal) == order.size() - 1


## Wagi wyniku nastepnej proby naczynia: weights(c.level) bez krysztalow gorszych niz c.result.
static func pool(c: SurvivorSystem.Cauldron) -> Dictionary:
	var out := {}
	var w := weights(c.level)
	var low := rank(c.result)
	for id: Variant in w:
		if rank(StringName(str(id))) >= low:
			out[id] = w[id]
	return out


## Wynik lezy w naczyniu z gory i nie jest gorszy od zawartosci (zapis sprzed reguly `rank` moze miec gorszy).
static func has_valid_next(c: SurvivorSystem.Cauldron) -> bool:
	return c.next_result != &"" and rank(c.next_result) >= rank(c.result)


## Wagi dla UI (symbole bebna): [{crystal, weight}] w kolejnosci danych.
static func pool_json(c: SurvivorSystem.Cauldron) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var w := pool(c)
	for id: Variant in w:
		out.append({"crystal": str(id), "weight": float(w[id])})
	return out


## Losuje wynik nastepnego sukcesu gotowego naczynia (wagi: pool); najlepszy krysztal nie ma nastepnego.
static func roll_next(c: SurvivorSystem.Cauldron) -> void:
	c.next_result = &""
	if DB.crystal(c.result) == null or is_top(c.result):
		return
	var w := pool(c)
	var v: Variant = Rng.pick_weighted(STREAM, w.keys(), w.values())
	if v != null:
		c.next_result = StringName(str(v))


## {crystal, amount} po udanej probie; {} = nie da sie destylowac.
static func next_json(c: SurvivorSystem.Cauldron) -> Dictionary:
	return _stake(c.next_result, c.amount) if c.next_result != &"" else {}


static func _stake(crystal: StringName, amount: int) -> Dictionary:
	return {"crystal": String(crystal), "amount": amount}


static func can_distill(sv: SurvivorSystem, index: int) -> Dictionary:
	var ready := sv.can_collect(index)
	if not bool(ready["ok"]):
		return ready
	var c := sv.cauldrons[index]
	if is_top(c.result) or c.next_result == &"" or chance(c.level) <= 0.0:
		return {"ok": false, "why": WHY_NO_DISTILL}
	return ready


## Jedna proba (sprawdz can_distill): alembic_distill_started, rzut, alembic_distilled. Zwraca payload wyniku.
## Najlepszy krysztal: auto = true i zaraz po alembic_distilled odbior (alembic_collected, auto = true).
static func distill(sv: SurvivorSystem, index: int) -> Dictionary:
	var c := sv.cauldrons[index]
	var p := chance(c.level)
	var from := _stake(c.result, c.amount)
	var base := {"cauldron": index, "survivor": c.survivor.id, "kind": String(c.table_kind()), "try": c.level + 1,
		"chance": p}
	EventBus.emit(&"alembic_distill_started", base.merged(from).merged({"next": next_json(c)}))
	var won := Rng.roll(STREAM, p)
	sv.distill_stats["tries"] += 1
	sv.distill_stats["wins" if won else "lost"] += 1
	var out := base.merged({"success": won, "from": from, "crystal": "", "amount": 0, "level": c.level, "next": {},
		"next_chance": 0.0, "auto": false})
	if won:
		var got := next_json(c)
		c.result = c.next_result
		c.level += 1
		roll_next(c)
		out.merge(got, true)
		out["level"] = c.level
		out["next"] = next_json(c)
		out["auto"] = is_top(c.result)
		out["next_chance"] = 0.0 if out["auto"] else chance(c.level)
	else:
		c.clear()
	EventBus.emit(&"alembic_distilled", out)
	if out["auto"]:
		sv.collect(index, true)
	return out


## Akcja alembic_distill {cauldron}, cost {}; preview (tylko gotowe naczynie) = to_json.
static func action(sv: SurvivorSystem, index: int) -> Dictionary:
	var check := can_distill(sv, index)
	var c := sv.cauldrons[index]
	return {"id": ACTION, "kind": KIND, "params": {"cauldron": index}, "cost": {}, "enabled": bool(check["ok"]),
		"why_disabled": check["why"], "label_key": "ACTION_ALEMBIC_DISTILL", "preview": to_json(c) if c.ready else {}}


## Snapshot alembic.chambers[].distill gotowego naczynia: {crystal, amount (co jest w naczyniu), level (udane proby),
## in_play (level > 0), try (numer nastepnej proby), chance (jej szansa 0..1), next {crystal, amount} | {}
## (wynik wylosowany z gory – nie pokazywac przed proba),
## pool [{crystal, weight}] (wagi tej proby, bez krysztalow gorszych niz w naczyniu),
## top (najlepszy krysztal: tylko odbior, chance 0, next {})}.
static func to_json(c: SurvivorSystem.Cauldron) -> Dictionary:
	return _stake(c.result, c.amount).merged({"level": c.level, "in_play": c.level > 0, "try": c.level + 1,
		"chance": 0.0 if is_top(c.result) else chance(c.level), "next": next_json(c), "pool": pool_json(c),
		"top": is_top(c.result)})


## Bledy danych (DB.validate): szanse w (0, 1] i nierosnace, kazdy wiersz wag = wszystkie krysztaly z waga > 0,
## rank = kazdy krysztal dokladnie raz.
static func validate() -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json survivors.distill"
	var prev := 1.0
	for v: Variant in _cfg("chances", []):
		if float(v) <= 0.0 or float(v) > prev:
			out.append("%s.chances: %s poza zakresem albo rosnie" % [where, v])
		prev = float(v)
	var order: Array = _cfg("rank", [])
	for res: Resource in DB.all(&"crystals"):
		if order.count(String(res.get(&"id"))) != 1:
			out.append("%s.rank: '%s' ma byc dokladnie raz" % [where, res.get(&"id")])
	for id: Variant in order:
		if DB.crystal(StringName(str(id))) == null:
			out.append("%s.rank: '%s' nie jest krysztalem" % [where, id])
	var rows: Array = _cfg("weights", [])
	if rows.is_empty():
		out.append("%s.weights: brak wag" % where)
	for i in rows.size():
		var row: Dictionary = rows[i]
		for res: Resource in DB.all(&"crystals"):
			if float(row.get(String(res.get(&"id")), 0.0)) <= 0.0:
				out.append("%s.weights[%d]: brak wagi > 0 dla '%s'" % [where, i, res.get(&"id")])
		for id: Variant in row:
			if DB.crystal(StringName(str(id))) == null:
				out.append("%s.weights[%d]: '%s' nie jest krysztalem" % [where, i, id])
	return out
