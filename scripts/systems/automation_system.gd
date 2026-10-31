# Automatyzacja (autoload AutomationSystem, M6): etapy 1–7 (KONCEPT §7), naprawa (etap 4), Warsztat (5),
# Konstruktor (6), Kolejka (7) i zsyp demona (zrodlo czesci, D-023/D-052).
# Etapy woluja TE SAME intencje co gracz: TrapSystem.repair / request_build / dismantle, VictimSystem.admit,
# craft_part. Nie otwieraja okien, wiec nie pauzuja piasku (rutyna). Pomocnicy (etapy 2–3): HelperSystem.
# Skrypt nie odwoluje sie do autoloadow M6 po nazwie – dziala tez jako instancja w testach.
# Specyfikacja: docs/mechaniki/automation.md.
extends Node

const STAGE_MANUAL := 1
const STAGE_EXECUTIONER := 2
const STAGE_CONFESSOR := 3
const STAGE_REPAIR := 4
const STAGE_WORKSHOP := 5
const STAGE_BUILD := 6
const STAGE_QUEUE := 7
const STAGE_COUNT := 7
## Etapy odblokowywane statami Balance (perki za Blizny, D-050).
const STAGE_STATS := {
	STAGE_REPAIR: &"automation_repair",
	STAGE_BUILD: &"automation_build",
	STAGE_QUEUE: &"automation_queue",
}
## M8 (D-050): etap 5 Warsztat odblokowuje Klucz do Warsztatu (Meta.has_key), nie stat.
const WORKSHOP_KEY := &"workshop"
## Etapy 4..7 (sledzone przy starcie zycia dla automation_unlocked).
const LATE_STAGES: Array[int] = [STAGE_REPAIR, STAGE_WORKSHOP, STAGE_BUILD, STAGE_QUEUE]

## s czasu gry od ostatniego zrzutu zsypu / wyrobu Warsztatu.
var chute_timer: float = 0.0
var craft_timer: float = 0.0
## Etapy 4–7 odblokowane w poprzednim zyciu (do automation_unlocked); null = pierwszy start procesu.
var _known_stages: Variant = null


func _ready() -> void:
	Events.trap_built.connect(_on_trap_built)


func _process(delta: float) -> void:
	if Hourglass.is_paused() or Hourglass.is_life_over():
		return
	tick(delta)


## Jeden krok automatyzacji (czas gry, gdy piasek plynie). Stala kolejnosc:
## zsyp -> Warsztat (gdy wlaczony) -> naprawa -> Konstruktor -> Kolejka.
func tick(delta: float) -> void:
	if Hourglass.is_life_over():
		return
	_tick_chute(delta)
	if is_stage_unlocked(STAGE_WORKSHOP) and is_workshop_enabled():
		_tick_workshop(delta)
	if is_stage_unlocked(STAGE_REPAIR):
		_auto_repair()
	if is_stage_unlocked(STAGE_BUILD):
		_auto_build()
	if is_stage_unlocked(STAGE_QUEUE):
		_auto_queue()


# --- Etapy ---

## JEDYNE zrodlo odblokowania etapu (UI, systemy, testy). 1 zawsze; 2/3 – jest Kat/Spowiednik;
## 4, 6, 7 – stat Balance >= 1 (perk); 5 – Klucz do Warsztatu (M8, Meta.has_key(&"workshop")).
func is_stage_unlocked(stage: int) -> bool:
	if stage == STAGE_MANUAL:
		return true
	if stage == STAGE_EXECUTIONER:
		return _has_helper(&"executioner")
	if stage == STAGE_CONFESSOR:
		return _has_helper(&"confessor")
	if stage == STAGE_WORKSHOP:
		return Meta.has_key(WORKSHOP_KEY)
	if STAGE_STATS.has(stage):
		return Run.stat(STAGE_STATS[stage]) >= 1.0
	return false


## Odblokowane etapy 1..7 (rosnaco).
func unlocked_stages() -> Array[int]:
	var out: Array[int] = []
	for s in range(STAGE_MANUAL, STAGE_COUNT + 1):
		if is_stage_unlocked(s):
			out.append(s)
	return out


# --- Konstruktor: cel budowy (intencja gracza, zapis w Meta) ---

## Ustawia schemat, ktory Konstruktor buduje w gniezdzie (&"" czysci). false = zle gniazdo / schemat niedostepny.
func set_auto_build(nest_id: int, schematic_id: StringName) -> bool:
	if Run.nest(nest_id) == null:
		return false
	if schematic_id == &"":
		if not Meta.auto_build.has(nest_id):
			return false
		Meta.auto_build.erase(nest_id)
	else:
		if not TrapSystem.is_schematic_available(schematic_id):
			return false
		if Meta.auto_build.get(nest_id, &"") == schematic_id:
			return true
		Meta.auto_build[nest_id] = schematic_id
	Events.auto_build_changed.emit(nest_id, schematic_id)
	return true


## Cel Konstruktora dla gniazda (&"" = brak).
func auto_build_target(nest_id: int) -> StringName:
	return Meta.auto_build.get(nest_id, &"")


# --- Warsztat (etap 5): czesci z Krwi ---

## Intencja gracza: przelacznik Warsztatu (wylaczony = automat nie wyrabia, licznik stoi).
## Zapis w Meta (przezywa smierc). Dziala tez przy zablokowanym etapie (preferencja na pozniej).
## workshop_toggled tylko przy faktycznej zmianie. Reczny craft_part dziala niezaleznie (decyzja gracza).
func set_workshop_enabled(enabled: bool) -> void:
	if Meta.workshop_enabled == enabled:
		return
	Meta.workshop_enabled = enabled
	Events.workshop_toggled.emit(enabled)


func is_workshop_enabled() -> bool:
	return Meta.workshop_enabled


## Krew za 1 sztuke (PartDef.craft_blood); -1 = czesc nieznana albo nie do wyrobienia.
func craft_cost(part_id: StringName) -> int:
	var p := DB.part(part_id)
	if p == null or p.craft_blood <= 0:
		return -1
	return p.craft_blood


## Wyrob mozliwy: Warsztat odblokowany, czesc do wyrobienia, Krew >= koszt, zycie trwa.
func can_craft(part_id: StringName) -> bool:
	var c := craft_cost(part_id)
	return c > 0 and is_stage_unlocked(STAGE_WORKSHOP) and Run.blood >= c and not Hourglass.is_life_over()


## Intencja wyrobu (gracz z UI i automat Warsztatu): Krew -= craft_cost, +1 czesc, part_crafted.
func craft_part(part_id: StringName) -> bool:
	if not can_craft(part_id):
		return false
	if not Run.spend_blood(craft_cost(part_id), &"craft"):
		return false
	Run.add_parts(part_id, 1)
	Events.part_crafted.emit(part_id)
	return true


## s do nastepnego wyrobu (0 = Warsztat gotowy i czeka na Krew/potrzebe; -1 = etap zablokowany).
## Przy wylaczonym Warsztacie licznik stoi – zwraca zamrozona wartosc.
func time_to_craft() -> float:
	if not is_stage_unlocked(STAGE_WORKSHOP):
		return -1.0
	return maxf(Run.stat(&"workshop_craft_s") - craft_timer, 0.0)


## Czesc, ktora Warsztat wyrobi teraz (&"" = nic): najpierw brakujaca do celow Konstruktora / napraw
## (rosnaco po id), bez potrzeb – czesc do wyrobienia, ktorej gracz ma najmniej (remis: id), tylko sposrod
## known_schematic_parts(); zadna znana czesc -> &"".
func workshop_target() -> StringName:
	var need := _parts_needed()
	for p: PartDef in _craftable_parts():
		if int(need.get(p.id, 0)) > Run.part_count(p.id):
			return p.id
	# Decyzja autora 2026-10-27: bez potrzeb – tylko czesci uzywane przez znane schematy (startowe + Meta.schematics).
	var known := known_schematic_parts()
	var best: StringName = &""
	var best_count := -1
	for p: PartDef in _craftable_parts():
		if not known.has(p.id):
			continue
		var c := Run.part_count(p.id)
		if best_count < 0 or c < best_count:
			best = p.id
			best_count = c
	return best


## Czesci uzywane przez schematy dostepne w tym zyciu (TrapSystem.available_schematics: startowe + Meta.schematics).
func known_schematic_parts() -> Dictionary:
	var out := {}
	for s: SchematicDef in TrapSystem.available_schematics():
		for part_id: StringName in s.parts:
			out[part_id] = true
	return out


# --- Zsyp demona (od pierwszego zycia, nie jest etapem) ---

## s do nastepnego zrzutu zsypu.
func time_to_chute() -> float:
	return maxf(Run.stat(&"chute_interval_s") - chute_timer, 0.0)


## Wagi zsypu: czesci z PartDef.chute_weight > 0 (rosnaco po id) – do podgladu szans w UI.
func chute_parts() -> Array[PartDef]:
	var out: Array[PartDef] = []
	for res in DB.all(&"parts"):
		var p := res as PartDef
		if p != null and p.chute_weight > 0.0:
			out.append(p)
	return out


## Szansa na czesc w jednym zrzucie (0..1) – ta sama waga, ktora losuje Rng.
func chute_chance(part_id: StringName) -> float:
	var total := 0.0
	var mine := 0.0
	for p in chute_parts():
		total += p.chute_weight
		if p.id == part_id:
			mine = p.chute_weight
	return mine / total if total > 0.0 else 0.0


## Zrzut zsypu teraz: jedna czesc wg wag (Rng.pick_weighted) w ilosci chute_parts. &"" = nic nie spadlo.
func drop_chute() -> StringName:
	var parts := chute_parts()
	var amount := int(Run.stat(&"chute_parts"))
	if parts.is_empty() or amount <= 0:
		return &""
	var weights: Array[float] = []
	for p in parts:
		weights.append(p.chute_weight)
	var i := Rng.pick_weighted(weights)
	if i < 0:
		return &""
	var part_id := parts[i].id
	Run.add_parts(part_id, amount)
	Events.chute_dropped.emit(part_id, amount)
	return part_id


# --- Cykl zycia ---

## Nowe zycie (LifeSystem.start_new_life): liczniki od zera; automation_unlocked dla etapow 4–7
## nowych wzgledem poprzedniego zycia (pierwszy start procesu tylko zapamietuje stan).
func reset() -> void:
	chute_timer = 0.0
	craft_timer = 0.0
	var now: Array[int] = []
	for s: int in LATE_STAGES:
		if is_stage_unlocked(s):
			now.append(s)
	if _known_stages is Array:
		for s in now:
			if not (_known_stages as Array).has(s):
				Events.automation_unlocked.emit(s)
	_known_stages = now


# --- Wewnetrzne ---

func _has_helper(helper_class: StringName) -> bool:
	for h in Run.helpers:
		if h.get("helper", &"") == helper_class:
			return true
	return false


func _tick_chute(delta: float) -> void:
	chute_timer += delta
	var interval := Run.stat(&"chute_interval_s")
	while chute_timer >= interval:
		chute_timer -= interval
		drop_chute()


func _tick_workshop(delta: float) -> void:
	var interval := Run.stat(&"workshop_craft_s")
	craft_timer = minf(craft_timer + delta, interval)
	if craft_timer < interval:
		return
	var part_id := workshop_target()
	if part_id != &"" and craft_part(part_id):
		craft_timer = 0.0


# Etap 4: kazda zepsuta pulapka bez ofiary, na ktora stac – TrapSystem.repair (rosnaco po id).
func _auto_repair() -> void:
	for n in Run.nests:
		if n.broken and not n.has_victim() and TrapSystem.can_repair(n.id):
			TrapSystem.repair(n.id)


# Etap 6: gniazdo z celem – puste -> request_build; zepsute (naprawa zablokowana albo jej nie stac)
# -> dismantle + request_build, o ile po zwrocie czesci budowa sie uda. Sprawnych pulapek nie rusza.
func _auto_build() -> void:
	for n in Run.nests:
		var target := auto_build_target(n.id)
		if target == &"" or not n.unlocked:
			continue
		if not n.has_trap():
			TrapSystem.request_build(n.id, target)
			continue
		if not n.broken or n.has_victim():
			continue
		if is_stage_unlocked(STAGE_REPAIR) and TrapSystem.can_repair(n.id):
			continue  # naprawi etap 4
		if _can_rebuild(n.id, target):
			TrapSystem.dismantle(n.id)
			TrapSystem.request_build(n.id, target)


func _can_rebuild(nest_id: int, schematic_id: StringName) -> bool:
	var s := DB.schematic(schematic_id)
	if s == null or not TrapSystem.is_schematic_available(schematic_id):
		return false
	var refund := TrapSystem.dismantle_refund(nest_id)
	for part_id: StringName in s.parts:
		if Run.part_count(part_id) + int(refund.get(part_id, 0)) < int(s.parts[part_id]):
			return false
	return Hourglass.sand > TrapSystem.build_cost(schematic_id)


# Etap 7: ofiary z kolejki (po kolei) do wolnych gniazd – najpierw z SIN MATCH, potem pierwsze wolne.
func _auto_queue() -> void:
	var guard := Run.queue.size()
	while not Run.queue.is_empty() and guard > 0:
		guard -= 1
		var free := VictimSystem.admittable_nests()
		if free.is_empty():
			return
		var victim: Dictionary = Run.queue[0]
		var target := free[0]
		for nest_id in free:
			if ResolveSystem.would_sin_match(nest_id, victim):
				target = nest_id
				break
		if not VictimSystem.admit(target, 0):
			return


# Potrzeby czesci: cele Konstruktora w pustych gniazdach (pelny schemat) i zepsute pulapki
# (koszt naprawy przy etapie 4, inaczej pelny schemat celu / obecnej pulapki).
func _parts_needed() -> Dictionary:
	var need := {}
	for n in Run.nests:
		if not n.unlocked:
			continue
		var req: Dictionary = {}
		var target := auto_build_target(n.id)
		if not n.has_trap():
			if target != &"" and is_stage_unlocked(STAGE_BUILD):
				var s := DB.schematic(target)
				if s != null:
					req = s.parts
		elif n.broken:
			if is_stage_unlocked(STAGE_REPAIR):
				req = TrapSystem.repair_cost(n.id).get("parts", {})
			elif target != &"" and is_stage_unlocked(STAGE_BUILD):
				var s2 := DB.schematic(target)
				if s2 != null:
					req = s2.parts
		for part_id: StringName in req:
			need[part_id] = int(need.get(part_id, 0)) + int(req[part_id])
	return need


func _craftable_parts() -> Array[PartDef]:
	var out: Array[PartDef] = []
	for res in DB.all(&"parts"):
		var p := res as PartDef
		if p != null and p.craft_blood > 0:
			out.append(p)
	return out


# Konstruktor: pierwsza budowa gracza w gniezdzie bez celu ustawia cel (bez dodatkowego klikniecia).
func _on_trap_built(nest_id: int, schematic_id: StringName) -> void:
	if is_stage_unlocked(STAGE_BUILD) and auto_build_target(nest_id) == &"":
		set_auto_build(nest_id, schematic_id)
