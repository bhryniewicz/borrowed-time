# Pulapki w Gniazdach (autoload TrapSystem): budowa, zuzycie, rozbiorka, odnowienie, okno Budowy.
# Specyfikacja: docs/mechaniki/trap_verdict.md. Stan gniazd zyje w Run.nests (NestState).
# UI i automatyzacja wolaja te same metody-intencje.
extends Node

const PAUSE_BUILD := &"build"

## Powody blokady budowy (build_block_reason). Klucz tekstu: BUILD_BLOCK_<POWOD>.
const BUILD_OK := &""
const BLOCK_LOCKED := &"locked"
const BLOCK_OCCUPIED := &"occupied"
const BLOCK_UNKNOWN_SCHEMATIC := &"unknown_schematic"
const BLOCK_MISSING_PARTS := &"missing_parts"
const BLOCK_NO_SAND := &"no_sand"

## Gniazdo otwartego okna Budowy (-1 = zamkniete).
var build_nest: int = -1


func _ready() -> void:
	Events.life_ended.connect(_on_life_ended)


func _process(delta: float) -> void:
	if Hourglass.is_paused() or Hourglass.is_life_over():
		return
	tick(delta)


## Odlicza odnowienie (operate_time) pulapek. Wola _process, gdy piasek plynie; testy wolaja recznie.
func tick(delta: float) -> void:
	for n in Run.nests:
		if n.cooldown > 0.0:
			n.cooldown = maxf(n.cooldown - delta, 0.0)
			if n.cooldown <= 0.0:
				Events.nest_changed.emit(n.id)


# --- Odczyt ---

func nest(nest_id: int) -> NestState:
	return Run.nest(nest_id)


## Schematy dostepne w tym zyciu: starter albo odkryte (Meta.schematics), posortowane po id.
func available_schematics() -> Array[SchematicDef]:
	var out: Array[SchematicDef] = []
	for res in DB.all(&"schematics"):
		var s := res as SchematicDef
		if s != null and (s.starter or Meta.schematics.has(s.id)):
			out.append(s)
	return out


func is_schematic_available(schematic_id: StringName) -> bool:
	var s := DB.schematic(schematic_id)
	return s != null and (s.starter or Meta.schematics.has(s.id))


## Ile sztuk czesci brakuje do schematu (0 = wystarczy; -1 = nieznany schemat). Do „MISSING n PART”.
func missing_parts(schematic_id: StringName) -> int:
	var s := DB.schematic(schematic_id)
	if s == null:
		return -1
	return Run.missing_parts(s.parts)


## Koszt budowy w s piasku: sand_cost * Run.stat(build_cost_mult) (M5, perki). -1 = nieznany schemat.
func build_cost(schematic_id: StringName) -> float:
	var s := DB.schematic(schematic_id)
	return s.sand_cost * Run.stat(&"build_cost_mult") if s != null else -1.0


## Trwalosc pulapki po budowie: base_durability + durability_bonus + Run.stat(trap_durability_bonus).
func max_durability_for(schematic_id: StringName) -> int:
	var s := DB.schematic(schematic_id)
	if s == null:
		return 0
	return maxi(s.base_max_durability() + int(Run.stat(&"trap_durability_bonus")), 1)


## Pierwszy powod blokady budowy albo &"" (OK). Ta sama regula dla UI i request_build.
## Piasek: budowa wymaga sand > koszt (Q11 – budowa nie moze zakonczyc zycia).
func build_block_reason(nest_id: int, schematic_id: StringName) -> StringName:
	var n := Run.nest(nest_id)
	if n == null or not n.unlocked:
		return BLOCK_LOCKED
	if n.has_trap():
		return BLOCK_OCCUPIED
	if not is_schematic_available(schematic_id):
		return BLOCK_UNKNOWN_SCHEMATIC
	if missing_parts(schematic_id) > 0:
		return BLOCK_MISSING_PARTS
	if Hourglass.is_life_over() or Hourglass.sand <= build_cost(schematic_id):
		return BLOCK_NO_SAND
	return BUILD_OK


func can_build(nest_id: int, schematic_id: StringName) -> bool:
	return build_block_reason(nest_id, schematic_id) == BUILD_OK


# --- Intencje ---

## Buduje pulapke: zabiera czesci i piasek (sand_cost), ustawia trwalosc. false = nic sie nie zmienilo.
func request_build(nest_id: int, schematic_id: StringName) -> bool:
	if not can_build(nest_id, schematic_id):
		return false
	var s := DB.schematic(schematic_id)
	if not Hourglass.spend_sand(build_cost(schematic_id), PAUSE_BUILD):
		return false
	Run.take_parts(s.parts)
	var n := Run.nest(nest_id)
	n.schematic = s
	n.max_durability = max_durability_for(schematic_id)
	n.durability = n.max_durability
	n.broken = false
	n.cooldown = 0.0
	n.spent_parts = s.parts.duplicate()
	Events.trap_built.emit(nest_id, schematic_id)
	Events.nest_changed.emit(nest_id)
	return true


## Zuzywa 1 uzycie pulapki i ustawia odnowienie; przy 0 – zepsuta (trap_broken). Wola ResolveSystem.
func wear(nest_id: int) -> void:
	var n := Run.nest(nest_id)
	if n == null or not n.has_trap() or n.broken:
		return
	n.durability = maxi(n.durability - 1, 0)
	n.cooldown = n.trap().operate_time
	if n.durability == 0:
		n.broken = true
		n.cooldown = 0.0
		Events.trap_broken.emit(nest_id)
	Events.nest_changed.emit(nest_id)


# --- Naprawa (M6, docs/mechaniki/automation.md) ---

## Koszt naprawy zepsutej pulapki: {"parts": {part_id: floori(ilosc * repair_parts_ratio)} (bez zer; w dol, bo
## rozbiorka + budowa kosztuje netto ilosc - ceili(ilosc * refund_ratio) – naprawa nie moze byc drozsza w czesciach),
## "sand": build_cost * repair_sand_ratio}. Pusty slownik = gniazdo bez pulapki.
func repair_cost(nest_id: int) -> Dictionary:
	var n := Run.nest(nest_id)
	if n == null or not n.has_trap():
		return {}
	var parts := {}
	var ratio := Run.stat(&"repair_parts_ratio")
	for part_id: StringName in n.schematic.parts:
		var need := floori(int(n.schematic.parts[part_id]) * ratio)
		if need > 0:
			parts[part_id] = need
	return {"parts": parts, "sand": build_cost(n.schematic.id) * Run.stat(&"repair_sand_ratio")}


## Naprawa mozliwa: zepsuta pulapka, czesci sa, piasek > koszt (naprawa nie konczy zycia – jak Budowa).
func can_repair(nest_id: int) -> bool:
	var n := Run.nest(nest_id)
	if n == null or not n.has_trap() or not n.broken or Hourglass.is_life_over():
		return false
	var cost := repair_cost(nest_id)
	return Run.missing_parts(cost.parts) == 0 and Hourglass.sand > float(cost.sand)


## Intencja naprawy (gracz i etap 4 Mechanik): czesci + piasek (&"repair"), pelna trwalosc, bez pauzy.
func repair(nest_id: int) -> bool:
	if not can_repair(nest_id):
		return false
	var cost := repair_cost(nest_id)
	if not Hourglass.spend_sand(float(cost.sand), &"repair"):
		return false
	Run.take_parts(cost.parts)
	var n := Run.nest(nest_id)
	n.max_durability = max_durability_for(n.schematic.id)
	n.durability = n.max_durability
	n.broken = false
	n.cooldown = 0.0
	Events.trap_repaired.emit(nest_id)
	Events.nest_changed.emit(nest_id)
	return true


func can_dismantle(nest_id: int) -> bool:
	var n := Run.nest(nest_id)
	return n != null and n.has_trap() and not n.has_victim()


## Czesci, ktore zwroci rozbiorka: ceili(ilosc * refund_ratio) na czesc (bez zer; P-020 w gore).
func dismantle_refund(nest_id: int) -> Dictionary:
	var out := {}
	var n := Run.nest(nest_id)
	if n == null or not n.has_trap():
		return out
	var ratio := Run.stat(&"refund_ratio")
	for part_id: StringName in n.spent_parts:
		var back := ceili(int(n.spent_parts[part_id]) * ratio)
		if back > 0:
			out[part_id] = back
	return out


## Rozbiera pulapke (sprawna lub zepsuta, bez ofiary w srodku); zwraca czesci, gniazdo puste.
func dismantle(nest_id: int) -> bool:
	if not can_dismantle(nest_id):
		return false
	var refund := dismantle_refund(nest_id)
	for part_id: StringName in refund:
		Run.add_parts(part_id, int(refund[part_id]))
	Run.nest(nest_id).clear_trap()
	Events.trap_dismantled.emit(nest_id, refund)
	Events.nest_changed.emit(nest_id)
	return true


## Otwiera okno Budowy dla gniazda (pauza &"build"). false, gdy gniazdo zablokowane/zajete lub okno juz otwarte.
func open_build(nest_id: int) -> bool:
	if build_nest != -1:
		return false
	var n := Run.nest(nest_id)
	if n == null or not n.unlocked or n.has_trap():
		return false
	build_nest = nest_id
	Hourglass.push_pause(PAUSE_BUILD)
	Events.build_opened.emit(nest_id)
	return true


## Zamyka okno Budowy (zdejmuje pauze &"build").
func close_build() -> void:
	if build_nest == -1:
		return
	build_nest = -1
	Hourglass.pop_pause(PAUSE_BUILD)
	Events.build_closed.emit()


func is_build_open() -> bool:
	return build_nest != -1


## Pierwsze odblokowane puste gniazdo (do zakladki TRAPS) albo -1.
func first_empty_nest() -> int:
	for n in Run.nests:
		if n.unlocked and not n.has_trap():
			return n.id
	return -1


## Czysci stan systemu na nowe zycie: zamyka okno Budowy (build_closed, jesli bylo otwarte)
## i zdejmuje wszystkie pauzy &"build" ze stosu. Wola LifeSystem.start_new_life().
func reset() -> void:
	close_build()
	while Hourglass.has_pause(PAUSE_BUILD):
		Hourglass.pop_pause(PAUSE_BUILD)


## Koniec zycia w trakcie otwartej Budowy: okno sie zamyka (build_closed, pauza zdjeta).
func _on_life_ended() -> void:
	close_build()
