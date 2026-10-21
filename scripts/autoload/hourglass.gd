# Uplyw piasku i pauzy. Uplyw, mnozniki i alarm od M1.
extends Node

var sand: float = 0.0
var _pauses: Array[StringName] = []


func push_pause(reason: StringName) -> void:
	var was_paused := is_paused()
	_pauses.append(reason)
	if not was_paused:
		Events.pause_changed.emit(true)


func pop_pause(reason: StringName) -> void:
	var i := _pauses.find(reason)
	if i == -1:
		push_warning("Hourglass.pop_pause: brak pauzy '%s'" % reason)
		return
	_pauses.remove_at(i)
	if not is_paused():
		Events.pause_changed.emit(false)


func is_paused() -> bool:
	return not _pauses.is_empty()
