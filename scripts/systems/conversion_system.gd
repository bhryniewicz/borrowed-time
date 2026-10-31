# Nawrocenie Ocalalych (autoload ConversionSystem, D-017). M3: pasek nawrocenia (rozmowa za piasek)
# i wybor klasy pomocnika (Kat / Spowiednik) -> Run.helpers. Bez dzialania pomocnikow, ucieczki i sabotazu (M6).
# Ocalalych dodaje ResolveSystem przez Run.add_survivor. Specyfikacja: docs/mechaniki/trap_trial.md.
extends Node


const PAUSE_CONVERT := &"convert"

## Ocalaly, dla ktorego otwarte jest okno wyboru klasy; &"" = zamkniete.
var choice_survivor: StringName = &""


func _ready() -> void:
	Events.life_ended.connect(_on_life_ended)


## Kroki nawrocenia dla ofiary (slownik z VictimSystem.make_victim / Run.survivors):
## conversion_steps + VictimDef.convert_extra_steps (min 1). Podglad "nawrocenie 0 / n" przed rzutem (Q-022).
func required_steps_for(victim: Dictionary) -> int:
	var extra := 0
	var vdef := VictimSystem.victim_def(victim)
	if vdef != null:
		extra = vdef.convert_extra_steps
	return maxi(int(Run.stat(&"conversion_steps")) + extra, 1)


## Kroki potrzebne do nawrocenia Ocalalego (required_steps_for). 0 = nieznany.
func required_steps(survivor_id: StringName) -> int:
	var i := Run.survivor_index(survivor_id)
	if i < 0:
		return 0
	return required_steps_for(Run.survivors[i])


## Postep paska (0..required).
func progress(survivor_id: StringName) -> int:
	var i := Run.survivor_index(survivor_id)
	return int(Run.survivors[i].get("progress", 0)) if i >= 0 else 0


## Koszt jednej rozmowy w s piasku.
func step_cost() -> float:
	return Run.stat(&"conversion_step_cost_s")


## Czy pasek jest pelny (mozna wybrac klase).
func is_ready(survivor_id: StringName) -> bool:
	var i := Run.survivor_index(survivor_id)
	return i >= 0 and progress(survivor_id) >= required_steps(survivor_id)


## Rozmowa mozliwa: Ocalaly istnieje, pasek niepelny, zycie trwa, piasek > koszt (nie konczy zycia).
func can_convert_step(survivor_id: StringName) -> bool:
	if Run.survivor_index(survivor_id) < 0 or Hourglass.is_life_over():
		return false
	if is_ready(survivor_id):
		return false
	return Hourglass.sand > step_cost()


## Intencja rozmowy: spend_sand(step_cost, &"conversion"), progress +1, conversion_progressed.
func convert_step(survivor_id: StringName) -> bool:
	if not can_convert_step(survivor_id):
		return false
	if not Hourglass.spend_sand(step_cost(), &"conversion"):
		return false
	var i := Run.survivor_index(survivor_id)
	Run.survivors[i]["progress"] = int(Run.survivors[i].get("progress", 0)) + 1
	Events.conversion_progressed.emit(survivor_id, progress(survivor_id), required_steps(survivor_id))
	return true


## Podpowiedz klasy z grzechu (SinDef.helper_class); &"" = brak grzechu.
func suggested_class(survivor_id: StringName) -> StringName:
	var i := Run.survivor_index(survivor_id)
	if i < 0:
		return &""
	var sdef := VictimSystem.sin_def(Run.survivors[i])
	return sdef.helper_class if sdef != null else &""


## Miejsca na pomocnikow (HELPERS x / n).
func helper_capacity() -> int:
	return int(Run.stat(&"helper_slots"))


func has_free_helper_slot() -> bool:
	return Run.helpers.size() < helper_capacity()


## Wybor klasy mozliwy: pelny pasek, klasa istnieje w data/helpers, wolne miejsce.
func can_choose_class(survivor_id: StringName, helper_id: StringName) -> bool:
	return is_ready(survivor_id) and DB.has_def(&"helpers", helper_id) and has_free_helper_slot() \
		and not Hourglass.is_life_over()


## Intencja wyboru klasy: Ocalaly -> Run.helpers {"id", "helper", "sin", "look"}, helper_joined.
func choose_class(survivor_id: StringName, helper_id: StringName) -> bool:
	if not can_choose_class(survivor_id, helper_id):
		return false
	var i := Run.survivor_index(survivor_id)
	var s: Dictionary = Run.survivors[i]
	Run.survivors.remove_at(i)
	Run.helpers.append({
		"id": survivor_id,
		"helper": helper_id,
		"sin": s.get("sin", &""),
		"look": s.get("look", 0),
	})
	Events.helper_joined.emit(survivor_id, helper_id)
	close_choice()
	return true


# --- Okno wyboru klasy (pauza decyzji, Q-022) ---

## Otwiera okno wyboru klasy: tylko przy pelnym pasku, zyciu w toku i bez innego otwartego okna wyboru.
## push_pause(&"convert") + class_choice_opened.
func open_choice(survivor_id: StringName) -> bool:
	if choice_survivor != &"" or not is_ready(survivor_id) or Hourglass.is_life_over():
		return false
	choice_survivor = survivor_id
	Hourglass.push_pause(PAUSE_CONVERT)
	Events.class_choice_opened.emit(survivor_id)
	return true


## Zamyka okno wyboru (pop_pause + class_choice_closed). Bez okna nic nie robi.
func close_choice() -> void:
	if choice_survivor == &"":
		return
	choice_survivor = &""
	Hourglass.pop_pause(PAUSE_CONVERT)
	Events.class_choice_closed.emit()


func is_choice_open() -> bool:
	return choice_survivor != &""


## Nowe zycie (LifeSystem): zamyka okno i zdejmuje wszystkie pauzy &"convert".
func reset() -> void:
	close_choice()
	while Hourglass.has_pause(PAUSE_CONVERT):
		Hourglass.pop_pause(PAUSE_CONVERT)


func _on_life_ended() -> void:
	close_choice()
