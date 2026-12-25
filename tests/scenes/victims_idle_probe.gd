# Film kontrolny pętli stania stworów (Animator, 20.12.2026; demony od 25.12): prawdziwa gra (main.tscn), na
# pierścieniach dwa zestawy z 5 typów, zmiana co SET_S sekund przez ChuteSystem.summon + shuffle_rings. Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/victims_idle_probe.tscn --write-movie <out>.avi --fixed-fps 60
#   --quit-after 900
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SET_S := 5.0
const SETS: Array = [[&"contrite", &"light", &"medium", &"heavy"], [&"hardened", &"heavy", &"medium", &"light"]]

var _t := 0.0
var _set := -1


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	_next()


func _next() -> void:
	_set = (_set + 1) % SETS.size()
	for w: StringName in SETS[_set]:
		Run.chute.summon(w, 1.0, &"probe")
	Run.chute.shuffle_rings(&"probe")


func _process(delta: float) -> void:
	if _set < 0:
		return
	_t += delta
	if _t >= SET_S:
		_t -= SET_S
		_next()
