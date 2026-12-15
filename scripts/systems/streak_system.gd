# Passa (K2, tylko Krew): zabojstwo w oknie streak_window_s od poprzedniego -> +1 stopien (max streak.max_level);
# okno bez zabojstwa -> 0. Premia = stopien × streak.step. Zegar: Run.life_time_ticks (stoi w pauzie).
# ROBOCZE (M2 §7): premia liczona PRZED podniesieniem stopnia (pierwsze zabojstwo serii bez premii).
# Specyfikacja: docs/mechaniki/02_krew_i_dusze.md §2.4. Instancja: Run.streak.
class_name StreakSystem
extends RefCounted

var level: int = 0
## life_time_ticks ostatniego zabojstwa (-1 = jeszcze nie bylo).
var last_kill_tick: int = -1
## Najwyzszy stopien w zyciu (metryka streak_max).
var max_reached: int = 0
## Gorąca Passa (M8): do tego ticku Passa nie wygasa.
var freeze_until_tick: int = -1
var effects: EffectSystem


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	if level <= 0:
		return
	var now := Run.life_time_ticks
	if freeze_until_tick >= now:
		return
	if now - last_kill_tick > window_ticks():
		_set_level(0, &"expired")


func window_ticks() -> int:
	return DB.balance.s_to_ticks(effects.stat(&"streak_window_s"))


## Premia procentowa Passy (0.05 × stopien).
func bonus() -> float:
	return float(level) * float(DB.balance.get_value("streak.step", 0.0))


## Mnoznik na HUD (1 + premia), np. 1.10.
func mult() -> float:
	return 1.0 + bonus()


## Zabojstwo z Krwia (zla waluta NIE wola – decyzja autora 2026-11-02, mechaniki/02 §2.4). Wolac PO policzeniu lupu.
func on_kill() -> void:
	var now := Run.life_time_ticks
	if last_kill_tick >= 0 and now - last_kill_tick <= window_ticks():
		_set_level(mini(level + 1, int(DB.balance.get_value("streak.max_level", 0))), &"kill")
	last_kill_tick = now


## Krzepniecie (M8): natychmiast 0.
func reset() -> void:
	if level > 0:
		_set_level(0, &"reset")


## Ocalenie (Pokuta / przezyta Proba – Q-308, P-099): przy streak.break_on_spare true -> stopien 0 i okno
## wygaszone (nastepne zabojstwo zaczyna serie od nowa); przy false (kanon) nic. Zwraca true, gdy przelacznik dziala.
## Q-322 (P-102): source = SOURCE_PENANCE / SOURCE_TRIAL; dziala tylko, gdy zrodlo jest w
## streak.break_on_spare_sources (domyslnie oba; brak klucza / nie-tablica = oba).
const SOURCE_PENANCE: StringName = &"penance"
const SOURCE_TRIAL: StringName = &"trial"


func on_spare(source: StringName = SOURCE_PENANCE) -> bool:
	if not bool(DB.balance.get_value("streak.break_on_spare", false)):
		return false
	var sources: Variant = DB.balance.get_value("streak.break_on_spare_sources", null)
	if sources is Array and not (sources as Array).has(String(source)):
		return false
	last_kill_tick = -1
	_set_level(0, &"spare")
	return true


## Lata za zabitego Naznaczonego: base + stopien Passy w chwili zabojstwa × streak.marked_years_per_level (Q-308).
static func marked_years(base: float, at_level: int) -> float:
	return base + float(at_level) * float(DB.balance.get_value("streak.marked_years_per_level", 0.0))


## Sekundy do wygasniecia (HUD); 0 gdy brak Passy.
func left_s() -> float:
	if level <= 0:
		return 0.0
	return DB.balance.ticks_to_s(maxi(0, last_kill_tick + window_ticks() - Run.life_time_ticks))


func to_json() -> Dictionary:
	return {"level": level, "mult": mult(), "bonus": bonus(), "left_s": left_s(), "max": max_reached}


func _set_level(value: int, reason: StringName) -> void:
	if value == level:
		return
	var prev := level
	level = value
	max_reached = maxi(max_reached, level)
	EventBus.emit(&"streak_changed", {"level": level, "prev": prev, "mult": mult(), "reason": String(reason)})
