# Film kontrolny pętli stania ofiar (Animator, 20.12.2026): prawdziwa gra (main.tscn), na pierścieniach kolejno
# 3 zestawy po 4 ofiary (wszystkie 11 grafik + Skruszony jako alias Lekkiego), zmiana co SET_S sekund przez
# ChuteSystem.summon + shuffle_rings (jak victims_new_probe). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/victims_idle_probe.tscn --write-movie <out>.avi --fixed-fps 60
#   --quit-after 900
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SET_S := 5.0
const SETS: Array = [
	[&"light", &"medium", &"heavy", &"innocent"],
	[&"special_clockmaker", &"special_smith", &"special_usurer", &"special_gambler"],
	[&"special_priest", &"special_heretic", &"special_peddler", &"contrite"],
]

var _t := 0.0
var _set := -1


func _ready() -> void:
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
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
	Meta.tutorial_flags = {}


func _process(delta: float) -> void:
	if _set < 0:
		return
	_t += delta
	if _t >= SET_S:
		_t -= SET_S
		_next()
