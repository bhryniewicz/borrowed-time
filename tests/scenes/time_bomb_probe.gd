# Sonda Tykacza (time_bomb_tag.gd): piętro 2, dwa Tykacze w fali – jeden przepuszczony klikiem, trzeci wybucha.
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
	for tag: Node in find_children("BombTag", "", true, false):
		if int(tag.get(&"_id")) == ids[2]:
			var box := tag as Control
			for down: bool in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = box.get_global_transform_with_canvas() * (box.size * 0.5)
				e.global_position = e.position
				get_viewport().push_input(e, true)
	print("SPARED ", Run.chute.victim_at_ring(ids[2]).spared)
	await _frames(2)
	var last := Run.chute.victim_at_ring(ids.back())
	Run.traps.hurt(last, last.hp_max * 2.0, null, &"probe")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
