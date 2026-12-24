# Destylacja dalej – hazard w Alembiku (decyzja autora 23–24.12.2026; liczby survivors.distill.*, ROBOCZE).
# Gotowe naczynie (SurvivorSystem.Cauldron, ready) = wybor: alembic_collect (zbieram) albo alembic_distill (gram dalej),
# po kazdym sukcesie znow ten sam. Stawka to zawsze cala zawartosc, prob bez limitu; porazka = naczynie puste.
# Sukces: krysztal zmienia sie wg tabeli przejsc `steps` (krysztaly nie sa drabina rzadkosci); przejscie w ten sam
# krysztal = +1 sztuka. Nastepny krysztal (Cauldron.next_result) jest losowany z gory, zeby gracz widzial, o co gra.
# Strumien Rng &"distill" – nie przesuwa tabeli Alembiku. Stan w Cauldron, wiec zapis zycia obejmuje go sam.
# Logika natychmiastowa; pokaz i ewentualna pauza na czas decyzji – UI.
class_name AlembicDistill
extends RefCounted

const STREAM: StringName = &"distill"
const ACTION: StringName = &"alembic_distill"
## kind akcji – boty go pomijaja (BotBase.allow_distill), wiec domyslnie zbieraja.
const KIND: StringName = &"distill"
## Krysztal bez przejscia (np. wynik souls_x3 ze starego zapisu).
const WHY_NO_STEP: StringName = &"no_distill"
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


## Mozliwe nastepne krysztaly {id: waga}; {} = nie da sie destylowac.
static func steps(crystal: StringName) -> Dictionary:
	var all: Variant = _cfg("steps", {})
	var d: Variant = (all as Dictionary).get(String(crystal), {}) if all is Dictionary else {}
	return d if d is Dictionary else {}


## Losuje nastepny krysztal gotowego naczynia.
static func roll_next(c: SurvivorSystem.Cauldron) -> void:
	var s := steps(c.result)
	var v: Variant = Rng.pick_weighted(STREAM, s.keys(), s.values())
	c.next_result = StringName(str(v)) if v != null else &""


## {crystal, amount} po udanej probie; {} = brak przejscia.
static func next_json(c: SurvivorSystem.Cauldron) -> Dictionary:
	if c.next_result == &"":
		return {}
	return _stake(c.next_result, c.amount + 1 if c.next_result == c.result else c.amount)


static func _stake(crystal: StringName, amount: int) -> Dictionary:
	return {"crystal": String(crystal), "amount": amount}


static func can_distill(sv: SurvivorSystem, index: int) -> Dictionary:
	var ready := sv.can_collect(index)
	if not bool(ready["ok"]):
		return ready
	var c := sv.cauldrons[index]
	if c.next_result == &"" or chance(c.level) <= 0.0:
		return {"ok": false, "why": WHY_NO_STEP}
	return ready


## Jedna proba (sprawdz can_distill): alembic_distill_started, rzut, alembic_distilled. Zwraca payload wyniku.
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
		"next_chance": 0.0})
	if won:
		var got := next_json(c)
		c.result = c.next_result
		c.amount = int(got["amount"])
		c.level += 1
		roll_next(c)
		out.merge(got, true)
		out["level"] = c.level
		out["next"] = next_json(c)
		out["next_chance"] = chance(c.level)
	else:
		c.clear()
	EventBus.emit(&"alembic_distilled", out)
	return out


## Akcja alembic_distill {cauldron}, cost {}; preview (tylko gotowe naczynie) = to_json.
static func action(sv: SurvivorSystem, index: int) -> Dictionary:
	var check := can_distill(sv, index)
	var c := sv.cauldrons[index]
	return {"id": ACTION, "kind": KIND, "params": {"cauldron": index}, "cost": {}, "enabled": bool(check["ok"]),
		"why_disabled": check["why"], "label_key": "ACTION_ALEMBIC_DISTILL", "preview": to_json(c) if c.ready else {}}


## Snapshot alembic.chambers[].distill gotowego naczynia: {crystal, amount (co jest w naczyniu), level (udane proby),
## in_play (level > 0), try (numer nastepnej proby), chance (jej szansa 0..1), next {crystal, amount} | {}}.
static func to_json(c: SurvivorSystem.Cauldron) -> Dictionary:
	return _stake(c.result, c.amount).merged({"level": c.level, "in_play": c.level > 0, "try": c.level + 1,
		"chance": chance(c.level), "next": next_json(c)})


## Bledy danych (DB.validate): szanse w (0, 1] i nierosnace, przejscie dla kazdego krysztalu, cele = krysztaly.
static func validate() -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json survivors.distill"
	var prev := 1.0
	for v: Variant in _cfg("chances", []):
		if float(v) <= 0.0 or float(v) > prev:
			out.append("%s.chances: %s poza zakresem albo rosnie" % [where, v])
		prev = float(v)
	for res: Resource in DB.all(&"crystals"):
		if steps(res.get(&"id")).is_empty():
			out.append("%s.steps: brak przejscia dla '%s'" % [where, res.get(&"id")])
	var all: Dictionary = _cfg("steps", {})
	for from: Variant in all:
		for to: Variant in all[from]:
			if DB.crystal(StringName(str(from))) == null or DB.crystal(StringName(str(to))) == null:
				out.append("%s.steps: '%s' -> '%s' nie jest krysztalem" % [where, from, to])
	return out
