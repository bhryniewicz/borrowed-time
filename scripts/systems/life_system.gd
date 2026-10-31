# Cykl zycia (autoload LifeSystem). M2: sekwencja nowego zycia + life_started (Q-006).
# M5: rozliczenie Blizn i Lat po life_ended, kupno perkow miedzy zyciami, perki nakladane na starcie zycia.
# Specyfikacja: docs/mechaniki/between_lives.md (+ trap_verdict.md regula 12).
extends Node

## Stan perka w drzewku (ekran 09).
## M8: KEY_OWNED = perk daje tylko klucze, ktore gracz juz ma (np. z karty) – niekupowalny, liczy sie jak posiadany
## dla kolejnego tieru (podwojne zrodlo kluczy, docs/mechaniki/rooms.md).
enum PerkState { OWNED, AVAILABLE, TOO_EXPENSIVE, LOCKED, COMING_SOON, KEY_OWNED }

const BONUS_FIRST_CONVERT := &"first_convert"
const BONUS_FLAWLESS := &"flawless"

## Ostatnie rozliczenie (puste przed pierwsza smiercia). Klucze: docs/mechaniki/API.md (LifeSystem).
var last_settlement: Dictionary = {}
## Liczniki biezacego zycia: kills, saved, converted, broken (do premii i podsumowania).
var life_counts: Dictionary = {}

## Miedzy zyciami (wolno kupowac perki). Ozywienie F1 zdejmuje flage.
var _settled: bool = false
## Biezace zycie juz rozliczone (Blizny/Lata/Meta.lives naliczone) – zeruje dopiero start_new_life.
var _paid: bool = false


func _ready() -> void:
	_reset_counts()
	Events.life_ended.connect(_on_life_ended)
	Events.victim_died.connect(func(_v: StringName, _n: int) -> void: life_counts.kills += 1)
	Events.victim_survived.connect(func(_v: StringName, _n: int) -> void: life_counts.saved += 1)
	Events.helper_joined.connect(func(_s: StringName, _h: StringName) -> void: life_counts.converted += 1)
	Events.trap_broken.connect(func(_n: int) -> void: life_counts.broken += 1)
	Events.sand_changed.connect(_on_sand_changed)
	# Start gry: pelna sekwencja odroczona – Save wczytal Meta przed DB, perki da sie nalozyc dopiero teraz,
	# a scena glowna zdazy podpiac sluchaczy life_started.
	# M9: z GameFlow zycie startuje dopiero z menu (NOWA GRA / KONTYNUUJ). Bez GameFlow (stary uklad) i w testach
	# – od razu, jak dotad.
	if get_node_or_null(^"/root/GameFlow") == null or Save.is_running_tests():
		start_new_life.call_deferred()


## Jedyna sekwencja nowego zycia: perki (Run.add_modifier, zrodla perk:<id>) -> Run.reset_life -> Hourglass.start_life
## -> TrapSystem.reset -> ResolveSystem.reset -> ConversionSystem.reset -> EnvelopeSystem.reset
## -> pomocnicy z Meta.kept_helpers -> HelperSystem.reset -> AutomationSystem.reset (M6) -> GambleSystem.reset (M7) -> VictimSystem.start_life
## -> Events.life_started.
func start_new_life() -> void:
	_settled = false
	_paid = false
	_reset_counts()
	apply_perks()
	Run.reset_life()
	Hourglass.start_life()
	TrapSystem.reset()
	ResolveSystem.reset()
	ConversionSystem.reset()
	_reset_envelopes()
	_restore_kept_helpers()
	_reset_autoload(^"/root/HelperSystem")
	_reset_autoload(^"/root/AutomationSystem")
	_reset_autoload(^"/root/GambleSystem")
	VictimSystem.start_life()
	Events.life_started.emit()


# --- Rozliczenie ---

## Miedzy zyciami: zycie rozliczone, nowe jeszcze sie nie zaczelo (wtedy wolno kupowac perki).
func is_settled() -> bool:
	return _settled and Hourglass.is_life_over()


## Rozlicza biezace zycie raz (kolejne wywolania zwracaja to samo): Blizny, Lata, Meta.lives, pomocnicy dalej.
## Emituje life_settled i zapisuje gre. Woła ja life_ended.
## Po ozywieniu F1 kolejna smierc emituje life_settled ponownie z tym samym podsumowaniem (bez nowego naliczenia).
func settle_life() -> Dictionary:
	if _paid:
		if not _settled and Hourglass.is_life_over():
			_settled = true
			Events.life_settled.emit(last_settlement)
		return last_settlement
	_settled = true
	_paid = true
	var b := scar_breakdown()
	var seconds: float = b.seconds
	var minutes: float = b.minutes
	var mult: float = b.scar_mult
	var from_time: int = b.scars_from_time
	var bonuses: Array[Dictionary] = b.bonuses
	var min_applied: bool = b.min_applied
	var before_last_chance: int = b.total
	var total: int = before_last_chance
	var lc_mult := float(Run.last_chance.get("scar_mult", 1.0))
	if not Run.last_chance.is_empty():
		total = maxi(floori(before_last_chance * lc_mult + 0.000001), 0)  # M7 Ostatnia Szansa: po minimum, w dol
	var years_gained := int(Run.stat(&"years_per_life")) + floori(minutes * Run.stat(&"years_per_minute"))

	var scars_before := Meta.scars
	var years_before := Meta.years
	Meta.scars = scars_before + total
	Meta.years = years_before + years_gained
	Meta.lives += 1
	Meta.stats["best_life_s"] = maxf(float(Meta.stats.get("best_life_s", 0.0)), seconds)
	Meta.stats["total_scars"] = int(Meta.stats.get("total_scars", 0)) + total
	_keep_helpers()

	last_settlement = {
		"life": Meta.lives,
		"seconds": seconds,
		"minutes": minutes,
		"scars_from_time": from_time,
		"scar_mult": mult,
		"bonuses": bonuses,
		"min_applied": min_applied,
		"scars_gained": total,
		"scars_before": scars_before,
		"scars_after": Meta.scars,
		"years_gained": years_gained,
		"years_before": years_before,
		"years_after": Meta.years,
		"years_goal": int(Run.stat(&"years_goal")),
		"kills": int(life_counts.kills),
		"saved": int(life_counts.saved),
		"converted": int(life_counts.converted),
		"helpers_kept": Meta.kept_helpers.size(),
		"last_chance_used": not Run.last_chance.is_empty(),
		"last_chance": Run.last_chance.duplicate(),
		"scars_before_last_chance": before_last_chance,
	}
	Events.life_settled.emit(last_settlement)
	Save.save_game()
	return last_settlement


## Rozbicie Blizn tego zycia, gdyby skonczylo sie teraz (bez Ostatniej Szansy): seconds, minutes, scar_mult,
## scars_from_time, bonuses, min_applied, total. Ta sama regula co settle_life.
func scar_breakdown() -> Dictionary:
	var seconds := Hourglass.life_time
	var minutes := seconds / 60.0
	var mult := Run.stat(&"scar_mult")
	var from_time := floori(minutes * Run.stat(&"scars_per_minute") * mult)
	var bonuses: Array[Dictionary] = []
	var first_convert := int(Run.stat(&"scar_bonus_first_convert"))
	if int(life_counts.converted) > 0 and first_convert > 0:
		bonuses.append({"id": BONUS_FIRST_CONVERT, "key": "LIFE_BONUS_FIRST_CONVERT", "scars": first_convert})
	var flawless := int(Run.stat(&"scar_bonus_flawless"))
	if int(life_counts.broken) == 0 and int(life_counts.kills) + int(life_counts.saved) > 0 and flawless > 0:
		bonuses.append({"id": BONUS_FLAWLESS, "key": "LIFE_BONUS_FLAWLESS", "scars": flawless})
	var total := from_time
	for bonus in bonuses:
		total += int(bonus.scars)
	var minimum := int(Run.stat(&"scars_min_per_life"))
	var min_applied := total < minimum
	total = maxi(total, minimum)
	return {
		"seconds": seconds, "minutes": minutes, "scar_mult": mult, "scars_from_time": from_time,
		"bonuses": bonuses, "min_applied": min_applied, "total": total,
	}


## M7: Blizny tego zycia, gdyby skonczylo sie teraz (stawka Ostatniej Szansy; bez jej mnoznika).
func preview_scars() -> int:
	return int(scar_breakdown().total)


# --- Perki ---

func perk_def(perk_id: StringName) -> PerkDef:
	return DB.perk(perk_id)


func perks_in_branch(branch: int) -> Array[PerkDef]:
	return DB.perks_in_branch(branch)


## M8: odnogi spoza siatki wymagajace perka parent_id (PerkDef.requires_perk) – UI pokazuje je pod rodzicem.
func perk_extras(parent_id: StringName) -> Array[PerkDef]:
	return DB.perk_extras(parent_id)


## Stan perka dla drzewka. Nieznany perk = LOCKED.
func perk_state(perk_id: StringName) -> PerkState:
	var p := DB.perk(perk_id)
	if p == null:
		return PerkState.LOCKED
	if Meta.owns_perk(perk_id):
		return PerkState.OWNED
	if p.coming_soon:
		return PerkState.COMING_SOON
	if _keys_already_owned(p):
		return PerkState.KEY_OWNED
	if not _previous_tier_owned(p):
		return PerkState.LOCKED
	if Meta.scars < p.cost_scars:
		return PerkState.TOO_EXPENSIVE
	return PerkState.AVAILABLE


## Kupno mozliwe, gdy nie trwa zycie: miedzy zyciami (is_settled) albo w menu (M9, przed startem / po porzuceniu)
## – i stan AVAILABLE. W trakcie zycia (takze po ozywieniu F1) false.
func can_buy_perk(perk_id: StringName) -> bool:
	return not is_life_active() and perk_state(perk_id) == PerkState.AVAILABLE


## M9: czy trwa zycie (piasek moze plynac). false w menu, miedzy zyciami i po porzuceniu.
func is_life_active() -> bool:
	return not Hourglass.is_life_over()


## M9 (P-057): wyjscie do menu w trakcie zycia – zycie przepada bez rozliczenia (bez Blizn, Lat i Meta.lives).
## Meta zostaje (zapisuje ja GameFlow). Emituje life_abandoned. Gdy zycie juz sie skonczylo – false, nic nie robi.
func abandon_life() -> bool:
	if not is_life_active():
		return false
	Hourglass.stop_life()
	_settled = false
	Events.life_abandoned.emit()
	return true


## Intencja kupna: Blizny -> perk na stale (dziala od nastepnego zycia), schematy z perka, perk_bought, zapis.
func buy_perk(perk_id: StringName) -> bool:
	if not can_buy_perk(perk_id):
		return false
	var p := DB.perk(perk_id)
	Meta.scars -= p.cost_scars
	Meta.add_perk(perk_id)
	for sid in p.grants_schematics:
		Meta.unlock_schematic(sid)
	for kid in p.grants_keys:
		Meta.add_key(kid)
	Events.perk_bought.emit(perk_id)
	Save.save_game()
	return true


## Naklada modyfikatory wszystkich kupionych perkow (stare zrodla perk:* usuwa). Woła start_new_life.
func apply_perks() -> void:
	Run.remove_sources_with_prefix(Run.PERK_SOURCE_PREFIX)
	for perk_id in Meta.perks:
		var p := DB.perk(perk_id)
		if p == null:
			push_warning("LifeSystem: kupiony perk '%s' nie istnieje w data/perks – pomijam" % perk_id)
			continue
		for stat_name: StringName in p.modifiers:
			Run.add_modifier(p.source(), stat_name, p.add_of(stat_name), p.mult_of(stat_name), 0.0)
		for kid in p.grants_keys:
			Meta.add_key(kid)  # M8: stare zapisy (perk kupiony, zanim dawal klucz) – idempotentne


# --- Wewnetrzne ---

func _previous_tier_owned(p: PerkDef) -> bool:
	if p.is_extra():
		return _owned_or_key_owned(p.requires_perk)
	if p.tier <= 1:
		return true
	for other in DB.perks_in_branch(p.branch):
		if other.tier == p.tier - 1 and _owned_or_key_owned(other.id):
			return true
	return false


## M8: perk kupiony albo jego klucze juz zdobyte inna droga (KEY_OWNED).
func _owned_or_key_owned(perk_id: StringName) -> bool:
	if Meta.owns_perk(perk_id):
		return true
	var p := DB.perk(perk_id)
	return p != null and _keys_already_owned(p)


## M8: perk daje wylacznie klucze (bez modyfikatorow i schematow) i wszystkie juz sa w Meta.keys.
func _keys_already_owned(p: PerkDef) -> bool:
	if p.grants_keys.is_empty() or not p.modifiers.is_empty() or not p.grants_schematics.is_empty():
		return false
	for kid in p.grants_keys:
		if not Meta.has_key(kid):
			return false
	return true


func _reset_counts() -> void:
	life_counts = {"kills": 0, "saved": 0, "converted": 0, "broken": 0}


func _keep_helpers() -> void:
	var n := int(Run.stat(&"helpers_kept"))
	var kept: Array[Dictionary] = []
	for h in Run.helpers:
		if kept.size() >= n:
			break
		kept.append({"helper": h.get("helper", &""), "sin": h.get("sin", &""), "look": int(h.get("look", 0))})
	Meta.kept_helpers = kept


func _restore_kept_helpers() -> void:
	var cap := int(Run.stat(&"helper_slots"))
	var i := 0
	for h in Meta.kept_helpers:
		if Run.helpers.size() >= cap:
			break
		i += 1
		Run.helpers.append({"id": StringName("kept_%d" % i), "helper": h.helper, "sin": h.sin, "look": h.look})


func _on_life_ended() -> void:
	settle_life()


## Debug F1 ozywia po koncu zycia (piasek > 0, zycie trwa) -> juz nie "miedzy zyciami".
func _on_sand_changed(sand: float) -> void:
	if _settled and sand > 0.0 and not Hourglass.is_life_over():
		_settled = false


# M4: EnvelopeSystem to autoload (Q5) – szukany po sciezce, zeby skrypt dzialal tez przed wpisem w project.godot.
# M6: HelperSystem / AutomationSystem szukane po sciezce (dzialaja tez przed wpisem w project.godot).
func _reset_autoload(path: NodePath) -> void:
	var n := get_node_or_null(path)
	if n != null:
		n.call(&"reset")


func _reset_envelopes() -> void:
	var es := get_node_or_null(^"/root/EnvelopeSystem")
	if es != null:
		es.call(&"reset")
