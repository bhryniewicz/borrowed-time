# Pokoj Ofiary w Kaplicy (M8, D-084, KONCEPT §10). Klasa statyczna (bez autoloadu): stan w Run.sacrificed,
# kary jako modyfikatory Run (zrodlo sacrifice:<id>, zdejmuje je Run.reset_life), piasek przez Hourglass.add_sand.
# Logika NIE czyta Settings.blood_full – wariant pelna / ograniczona wybiera UI (AC M8).
# Specyfikacja: docs/mechaniki/rooms.md.
class_name SacrificeSystem
extends RefCounted

## Powod pauzy okna Pokoju (Hourglass.push_pause) i powod zmiany piasku.
const PAUSE := &"sacrifice"
const SAND_REASON := &"sacrifice"
## Powody blokady (block_reason); tekst dla gracza: "SACRIFICE_BLOCK_" + WIELKIE(reason).
const BLOCK_OK := &""
const BLOCK_UNKNOWN := &"unknown"
const BLOCK_LOCKED := &"locked"
const BLOCK_TAKEN := &"taken"
const BLOCK_LIFE_OVER := &"life_over"
const BLOCK_BUSY := &"busy"
## Okna, w trakcie ktorych nie wolno oddawac czesci (hazard, w tym Ostatnia Szansa).
const BUSY_PAUSES: Array[StringName] = [&"gamble"]


## Czesci ciala z data/sacrifice/, po order, potem id.
static func parts() -> Array[SacrificeDef]:
	var out: Array[SacrificeDef] = []
	for d: SacrificeDef in DB.all(&"sacrifice"):
		out.append(d)
	out.sort_custom(func(a: SacrificeDef, b: SacrificeDef) -> bool: return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
	return out


static func part(part_id: StringName) -> SacrificeDef:
	return DB.sacrifice(part_id)


## Kaplica otwarta (Klucz do Kaplicy).
static func is_unlocked() -> bool:
	return Rooms.is_unlocked(Rooms.CHAPEL)


## Czesci oddane w tym zyciu (kolejnosc oddania).
static func taken() -> Array[StringName]:
	return Run.sacrificed.duplicate()


static func is_taken(part_id: StringName) -> bool:
	return Run.sacrificed.has(part_id)


## s piasku, ktore da oddanie teraz – TA SAMA liczba trafia do Hourglass (UI = kod).
## sand_ratio * start_sand * (sacrifice_sand_mult + sacrifice_sand_per_part * liczba juz oddanych), zaokraglone do 1 s.
static func sand_for(part_id: StringName) -> float:
	var d := part(part_id)
	if d == null:
		return 0.0
	var mult := Run.stat(&"sacrifice_sand_mult") + Run.stat(&"sacrifice_sand_per_part") * Run.sacrificed.size()
	return maxf(roundf(d.sand_ratio * Run.stat(&"start_sand") * mult), 0.0)


## Kara pokazywana przed decyzja: {stat, add, mult, before, after} – after = Run.stat po nalozeniu kary
## (dokladnie ta liczba, z przycieciem do zakresu). {} dla nieznanej czesci.
static func penalty_of(part_id: StringName) -> Dictionary:
	var d := part(part_id)
	if d == null or not Run.has_stat(d.penalty_stat):
		return {}
	var before := Run.stat(d.penalty_stat)
	var after := before
	if is_taken(part_id):
		after = before  # kara juz dziala – before zawiera ja
	else:
		var probe := StringName("%s:preview" % d.source())
		Run.add_modifier(probe, d.penalty_stat, d.penalty_add, d.penalty_mult)
		after = Run.stat(d.penalty_stat)
		Run.remove_source(probe)
	return {"stat": d.penalty_stat, "add": d.penalty_add, "mult": d.penalty_mult, "before": before, "after": after}


static func block_reason(part_id: StringName) -> StringName:
	if part(part_id) == null:
		return BLOCK_UNKNOWN
	if not is_unlocked():
		return BLOCK_LOCKED
	if Hourglass.is_life_over():
		return BLOCK_LIFE_OVER
	if is_taken(part_id):
		return BLOCK_TAKEN
	for r in BUSY_PAUSES:
		if Hourglass.has_pause(r):
			return BLOCK_BUSY
	return BLOCK_OK


static func can_sacrifice(part_id: StringName) -> bool:
	return block_reason(part_id) == BLOCK_OK


## Intencja: oddaj czesc. Piasek od razu (Hourglass.add_sand, powod &"sacrifice"), kara do konca zycia,
## part_sacrificed + sacrifice_changed. false = zablokowane (block_reason), nic sie nie zmienia.
static func sacrifice(part_id: StringName) -> bool:
	if not can_sacrifice(part_id):
		return false
	var d := part(part_id)
	var sand := sand_for(part_id)
	Run.sacrificed.append(part_id)
	Run.add_modifier(d.source(), d.penalty_stat, d.penalty_add, d.penalty_mult)
	Hourglass.add_sand(sand, SAND_REASON)
	Events.part_sacrificed.emit(part_id, sand)
	Events.sacrifice_changed.emit()
	return true


## Okno Pokoju: pauza &"sacrifice" (jedna na raz). false = Kaplica zamknieta albo zycie skonczone.
static func open_room() -> bool:
	if not is_unlocked() or Hourglass.is_life_over():
		return false
	if not Hourglass.has_pause(PAUSE):
		Hourglass.push_pause(PAUSE)
		Events.sacrifice_room_toggled.emit(true)
	return true


static func close_room() -> void:
	if Hourglass.has_pause(PAUSE):
		Hourglass.pop_pause(PAUSE)
		Events.sacrifice_room_toggled.emit(false)


static func is_room_open() -> bool:
	return Hourglass.has_pause(PAUSE)
