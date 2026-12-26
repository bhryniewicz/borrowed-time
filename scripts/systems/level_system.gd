# Trasa i wynik zlecenia. Jedna trasa (decyzja autora 25.12.2026: wybor Kregu i 3 poziomow usuniety) – Krag z danych
# (balance.json → run.circle; daje nazwy i zdjecia pieter oraz pola data/circles.json).
# Wygrana = boss ostatniego pietra (PhaseSystem.won → LifeSystem → end_life(REASON_CLOSED)).
# System bez wlasnego stanu i ticku (jak CharacterSystem).
class_name LevelSystem
extends RefCounted

## Powod konca zycia: zlecenie wykonane (boss ostatniego pietra).
const REASON_CLOSED: StringName = &"level_closed"
## Porzucenie zlecenia (akcja abandon_run).
const REASON_ABANDONED: StringName = &"abandoned"
## summary.outcome – wynik zlecenia dla raportu: ukonczone, przegrane do konca, zerwane.
const OUTCOME_COMPLETED := "completed"
const OUTCOME_FAILED := "failed"
const OUTCOME_ABANDONED := "abandoned"
const CIRCLE_PATH := "run.circle"


## Krag nastepnego zycia: wymuszony (runner --circle), inaczej staly z danych.
static func circle() -> int:
	return GameAPI.forced_circle if GameAPI.forced_circle > 0 else int(DB.balance.get_value(CIRCLE_PATH, 1))


## Wynik zlecenia z powodu konca zycia; tylko zerwane nie daje Udzialow (LifeSystem.settle).
static func outcome(reason: StringName) -> String:
	if reason == REASON_CLOSED:
		return OUTCOME_COMPLETED
	return OUTCOME_ABANDONED if reason == REASON_ABANDONED else OUTCOME_FAILED


## Rozliczenie zycia (GameAPI._settle): summary.waves, waves_total, won; wygrana liczy sie do Meta.wins.
static func settle(summary: Dictionary) -> void:
	var closed := Run.end_reason == REASON_CLOSED
	summary["waves"] = Run.chute.waves if Run.chute != null else 0
	summary["waves_total"] = Run.chute.waves_total() if Run.chute != null else 0
	summary["won"] = closed or bool(summary.get("won", false))
	if closed:
		Meta.wins += 1


## Bledy danych trasy (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var n := int(DB.balance.get_value(CIRCLE_PATH, 0))
	if n < 1 or n > DB.circle_count():
		out.append("balance.json %s: %d poza 1–%d" % [CIRCLE_PATH, n, DB.circle_count()])
	return out
