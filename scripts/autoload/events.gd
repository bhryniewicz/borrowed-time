# Globalne sygnaly. Systemy emituja, UI slucha.
extends Node

@warning_ignore_start("unused_signal")
signal sand_changed(sand: float)
signal pause_changed(paused: bool)
signal alarm_started
signal alarm_ended
signal victim_died(victim_id: StringName)
signal victim_survived(victim_id: StringName)
signal life_ended
signal card_drawn(card_id: StringName)
@warning_ignore_restore("unused_signal")
