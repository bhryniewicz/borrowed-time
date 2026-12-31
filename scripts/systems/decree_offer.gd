# Kary DecreeDef (data/decrees/; decyzja autora 25.12.2026) w ofercie kontrolera: roll() losuje pozycje oferty, build()
# zamienia definicje na konkret (ktory perk, ktora pulapka, ile monet) albo {} – kary nie da sie teraz wykonac, apply()
# wykonuje dokladnie to, co pokazal druk (miedzy nimi gra stoi). Stan trzyma YearsSystem (offer.decrees, blocks).
# Bez wlasnej logiki rozbiorki, zejscia i walut – istniejace sciezki systemow. Strumien Rng: decrees.
class_name DecreeOffer
extends RefCounted

const STREAM: StringName = &"decrees"
const SOURCE: StringName = &"decree"
## Tag druku w shackle_offer / shackle_picked (dawne Kajdany maja ShackleDef.TAGS).
const TAG: StringName = &"decree"
const FROM_STOCK := "stock"
const FROM_MACHINE := "machine"
const ICON_FMT_CRYSTAL := "icon_crystal_%s"


## Oferta n drukow: {id: konkret kary | {} dla dawnych Kajdan}. debuffs = Kajdany z YearsSystem.offer_shackles.
## Kazda pozycja: z szansa reels.visit.debuff_chance dawne Kajdany, inaczej kara wg wag; gdy jednych brakuje – drugie,
## na koncu waluty bez progu have_min. Najwyzej jedna kara z grupy (rodzaj albo waluta).
static func roll(n: int, debuffs: Array[StringName]) -> Dictionary:
	var out := {}
	var left := debuffs.duplicate()
	var used: Array[StringName] = []
	var chance := float(DB.balance.get_value("reels.visit.debuff_chance", 0.0))
	while out.size() < n:
		var o := {}
		if left.is_empty() or not Rng.roll(STREAM, chance):
			o = _draw(used, n == 1, false)
		if o.is_empty() and not left.is_empty():
			out[left.pop_front()] = {}
			continue
		if o.is_empty():
			o = _draw(used, n == 1, true)
		if o.is_empty():
			break
		out[StringName(str(o["id"]))] = o
	return out


## Czy da sie zlozyc choc jeden druk z kara: warunki build() bez losowania. `skip` – rodzaj, ktory sie nie liczy.
static func possible(skip: StringName = &"") -> bool:
	return DB.all(&"decrees").any(func(d: DecreeDef) -> bool: return d.kind != skip and _can_build(d))


static func _can_build(def: DecreeDef) -> bool:
	match def.kind:
		DecreeDef.BLOCK_PERK:
			return not _perks().is_empty()
		DecreeDef.TAKE_MACHINE:
			return not _machines().is_empty()
		DecreeDef.TAKE_CRYSTALS:
			return _stock().size() + _worn().size() >= maxi(1, def.crystals_min)
		DecreeDef.TAKE_CURRENCY:
			return not _currency(def, true).is_empty()
	return def.kind == DecreeDef.END_FLOOR and not _end_floor().is_empty()


## Wykonalna kara wg wag spoza grup `used` (dopisuje swoja) albo {}.
static func _draw(used: Array[StringName], solo: bool, relaxed: bool) -> Dictionary:
	var pool: Array = DB.all(&"decrees").filter(func(d: DecreeDef) -> bool:
		return not used.has(d.group()) and (not relaxed or d.kind == DecreeDef.TAKE_CURRENCY))
	while not pool.is_empty():
		var def: DecreeDef = Rng.pick_weighted(STREAM, pool, pool.map(func(d: DecreeDef) -> float:
			return d.weight * (d.solo_weight_mult if solo else 1.0)))
		if def == null:
			return {}
		var o := build(def, relaxed)
		if not o.is_empty():
			used.append(def.group())
			return o
		pool.erase(def)
	return {}


## {id, kind, name_key, desc_key, icon, n?, name_arg? {perk|machine: klucz nazwy}} + pola rodzaju:
## block_perk {perk}; take_machine {machine, def, crystals: [id], crystals_returned};
## take_crystals {n, crystals: [{crystal, from stock|machine, machine}]}; take_currency {n, currency, have, left};
## end_floor {depth, next_depth}. relaxed = pozycja uzupelniajaca: bez progu have_min.
static func build(def: DecreeDef, relaxed: bool = false) -> Dictionary:
	var out := {}
	match def.kind:
		DecreeDef.BLOCK_PERK:
			out = _perk()
		DecreeDef.TAKE_MACHINE:
			out = _machine(def)
		DecreeDef.TAKE_CRYSTALS:
			out = _crystals(def)
		DecreeDef.TAKE_CURRENCY:
			out = _currency(def, relaxed)
		DecreeDef.END_FLOOR:
			out = _end_floor()
	if out.is_empty():
		return {}
	return {"id": String(def.id), "kind": String(def.kind), "name_key": def.name_key, "desc_key": def.desc_key,
		"icon": String(def.icon)}.merged(out, true)


## Druk dla UI – ksztalt ShackleDef.to_json (id, shackle, name_key, desc_key, desc_args, tag, icon) + pola konkretu.
static func to_json(o: Dictionary) -> Dictionary:
	var args := {}
	if o.has("n"):
		args["n"] = TextFmt.fmt(o["n"], "int")
	for k: String in o.get("name_arg", {}):
		args[k] = String(TranslationServer.translate(o["name_arg"][k]))
	return o.duplicate(true).merged({"shackle": o["id"], "tag": String(TAG), "is_final": false, "desc_args": args}, true)


## Wykonuje kare. Zwraca schowek PerkBlock (blokada perka) albo {} – kara jednorazowa.
static func apply(o: Dictionary) -> Dictionary:
	match StringName(str(o["kind"])):
		DecreeDef.BLOCK_PERK:
			return PerkBlock.block(StringName(str(o["perk"])))
		DecreeDef.TAKE_MACHINE:
			_take_machine(o)
		DecreeDef.TAKE_CRYSTALS:
			for c: Dictionary in o["crystals"]:
				_take_crystal(c)
		DecreeDef.TAKE_CURRENCY:
			Run.spend(StringName(str(o["currency"])), int(o["n"]), SOURCE)
		DecreeDef.END_FLOOR:
			# Plan pietra skonczony bez wyplaty i nagrody: zostaje samo zejscie (jak po ostatniej hordzie).
			Run.phase.wave_idx = Run.phase.plan.size() - 1
			Run.phase._open_offer()
	return {}


## Bledy reels.visit.* i data/decrees/ (DB.validate; pola definicji – DecreeDef._validate).
static func validate(keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var table: Variant = DB.balance.get_value("reels.visit.choices", null)
	if not table is Array or (table as Array).is_empty() \
			or (table as Array).any(func(n: Variant) -> bool: return int(n) < 1):
		out.append("balance.json reels.visit.choices: niepusta lista liczb >= 1")
	for k: String in ["extra_chance", "debuff_chance", "min_spins_between", "max_per_floor", "first_floor_min_spins"]:
		if float(DB.balance.get_value("reels.visit." + k, -1.0)) < 0.0:
			out.append("balance.json reels.visit.%s: brak albo < 0" % k)
	for d: DecreeDef in DB.all(&"decrees"):
		if DB.get_def(&"shackles", d.id) != null:
			out.append("decrees/%s: to samo id ma definicja w data/shackles" % d.id)
		for key: String in [d.name_key, d.desc_key]:
			if not keys.has(key):
				out.append("decrees/%s: klucz '%s' nie istnieje w strings.csv" % [d.id, key])
	return out


# --- konkrety --------------------------------------------------------------------------------------------------

static func _perks() -> Array:
	return Run.perks.filter(PerkBlock.can_block)


static func _perk() -> Dictionary:
	var list := _perks()
	if list.is_empty():
		return {}
	var id: StringName = list[Rng.randi_range(STREAM, 0, list.size() - 1)]
	var def := DB.perk(id) as PerkDef
	return {"perk": String(id), "icon": String(def.icon_id), "name_arg": {"perk": def.name_key}}


## Pulapki, ktore wolno rozebrac (can_dismantle: nie pracuje i nie jest ostatnia dzialajaca).
static func _machines() -> Array:
	return Run.machines.instances.filter(func(m: MachineSystem.MachineInst) -> bool:
		return Run.machines.instances.size() > 1 and bool(Run.machines.can_dismantle(m.id)["ok"]) \
			and DB.machine(m.def_id) != null)


static func _machine(def: DecreeDef) -> Dictionary:
	var list := _machines()
	if list.is_empty():
		return {}
	var m: MachineSystem.MachineInst = list[0]
	if def.pick == DecreeDef.PICK_PRICIEST:
		for x: MachineSystem.MachineInst in list:
			if _price(x) > _price(m):  # Array porownuje sie po kolei; remis = starsza
				m = x
	else:
		m = list[Rng.randi_range(STREAM, 0, list.size() - 1)]
	var md := DB.machine(m.def_id) as MachineDef
	return {"machine": m.id, "def": String(m.def_id), "icon": String(md.icon_id), "crystals_returned": def.return_crystals,
		"crystals": m.crystals().map(func(c: StringName) -> String: return String(c)),
		"name_arg": {"machine": md.name_key}}


static func _price(m: MachineSystem.MachineInst) -> Array:
	var d := DB.machine(m.def_id) as MachineDef
	return [d.cost_blood + d.cost_souls, d.cost_scrap, d.cost_sand_s]


static func _stock() -> Array:
	var stock: Array = []
	for d: Dictionary in [Run.crystals, Run.crystals_machines_only]:
		for id: Variant in d:
			for _i in int(d[id]):
				stock.append({"crystal": str(id), "from": FROM_STOCK, "machine": -1})
	return stock


static func _worn() -> Array:
	var worn: Array = []
	for m in Run.machines.instances:
		for id in m.crystals():
			worn.append({"crystal": String(id), "from": FROM_MACHINE, "machine": m.id})
	return worn


## Najpierw zapas, potem krysztaly w pulapkach (w kazdej grupie losowe).
static func _crystals(def: DecreeDef) -> Dictionary:
	var stock := _stock()
	var worn := _worn()
	if stock.size() + worn.size() < def.crystals_min:
		return {}
	Rng.shuffle(STREAM, stock)
	Rng.shuffle(STREAM, worn)
	var take := (stock + worn).slice(0, def.crystals)
	return {"n": take.size(), "crystals": take, "icon": ICON_FMT_CRYSTAL % take[0]["crystal"]}


static func _currency(def: DecreeDef, relaxed: bool) -> Dictionary:
	var have := Run.currency_value(def.currency)
	if have < (1 if relaxed else def.have_min):
		return {}
	var n := def.amount
	if def.pct > 0.0:
		n = roundi(have * def.pct)
		if def.currency != &"scrap":
			n = ResolveSystem.round_currency(have * def.pct)
	n = clampi(n, 1, have)
	return {"currency": String(def.currency), "n": n, "have": have, "left": have - n}


## Ostatniego pietra nie da sie zakonczyc (ominieciem bossa bylaby wygrana), walki tez nie.
static func _end_floor() -> Dictionary:
	var p := Run.phase
	if p.depth >= p.depths_total or p.is_fighting() or p.overlay() != &"":
		return {}
	return {"depth": p.depth, "next_depth": p.depth + 1}


# --- wykonanie -------------------------------------------------------------------------------------------------

## Rozbiorka bez zwrotu (MachineSystem.dismantle z powodem decree). Krysztaly do oddania wyjmowane przed nia, wiec nie
## ma dla nich crystal_destroyed.
static func _take_machine(o: Dictionary) -> void:
	var m := Run.machines.get_inst(int(o["machine"]))
	if bool(o["crystals_returned"]):
		var back := m.crystals()
		m.crystal = &""
		m.crystals_extra.clear()
		for id in back:
			Run.add_crystal(id, 1, SOURCE)
	Run.machines.dismantle(m.id, SOURCE)


static func _take_crystal(c: Dictionary) -> void:
	var id := StringName(str(c["crystal"]))
	if str(c["from"]) == FROM_STOCK:
		Run.take_crystal_for_machine(id)
		EventBus.emit(&"crystal_spent", {"crystal": String(id), "target": String(SOURCE), "stock": Run.crystal_count(id)})
		return
	var m := Run.machines.get_inst(int(c["machine"]))
	var left := m.crystals()
	left.erase(id)
	m.crystal = left.pop_front() if not left.is_empty() else &""
	m.crystals_extra = left
	EventBus.emit(&"crystal_destroyed", {"machine": m.id, "def": String(m.def_id), "family": String(m.family),
		"crystal": String(id), "cause": String(SOURCE)})
