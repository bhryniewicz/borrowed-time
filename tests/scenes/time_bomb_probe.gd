# Sonda Tykacza (time_bomb_tag.gd): piętro 2, trzy Tykacze w fali – ostatni ginie.
# godot --path . res://tests/scenes/time_bomb_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 14
extends Node

const MAIN := preload("res://scenes/main/main.tscn")


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.phase.depth = 2
	await _frames(2)
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		Run.chute.take(v.id)
	var ids: Array[int] = []
	for w: StringName in [&"timebomb", &"contrite", &"timebomb", &"timebomb"]:
		var v := Run.victims.make_victim(w, &"plain")
		if Run.chute.land_victim(v):
			ids.append(v.id)
	await _frames(5)
	var last := Run.chute.victim_at_ring(ids.back())
	Run.traps.hurt(last, last.hp_max * 2.0, null, &"probe")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
