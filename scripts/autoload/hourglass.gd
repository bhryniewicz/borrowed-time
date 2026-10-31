# Klepsydra – STUB M0: stos pauz bez piasku. Pelna logika (upływ, mnozniki, alarm, koniec zycia) – M1,
# docs/mechaniki/01_klepsydra_i_czas.md. Kazda pauza piasku tylko przez push_pause/pop_pause (powody z 01 §2.2).
extends Node

var _pauses: Array[StringName] = []


## Czysci stos pauz (start zycia).
func reset() -> void:
	_pauses.clear()


func push_pause(reason: StringName) -> void:
	_pauses.append(reason)


## Zdejmuje ostatnie wystapienie `reason`. Brak takiej pauzy = ostrzezenie, bez zmian.
func pop_pause(reason: StringName) -> void:
	var i := _pauses.rfind(reason)
	if i < 0:
		push_warning("Hourglass.pop_pause: brak pauzy '%s' na stosie" % reason)
		return
	_pauses.remove_at(i)


func is_paused() -> bool:
	return not _pauses.is_empty()


func pause_reasons() -> Array[StringName]:
	return _pauses.duplicate()


## M0: nic. M1: upływ piasku w tickach.
func tick() -> void:
	pass


## M0: zawsze 0 (piasek wchodzi w M1).
func sand_s() -> float:
	return 0.0
