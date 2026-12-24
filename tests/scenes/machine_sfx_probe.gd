# Film kontrolny dźwięku (Grafik, 24.12.2026): Piwnica z Maszynami wszystkich rodzin – kolejne rozstrzygnięcia, potem
# zejście poniżej progu alarmu (czerwony timer + jedno tyknięcie) i cisza zegara. Bez zapisu. Chwile wypisuje na stdout.
# Użycie: godot --path . res://tests/scenes/machine_sfx_probe.tscn --write-movie <out>.avi --fixed-fps 60 \
#   --quit-after 1800 [-- --seed=5]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const BUILD: Array[StringName] = [&"sand_cage", &"glass_walk", &"clock_collar", &"needle_chair"]
const PLACE_EVERY_S := 1.2  # odstęp między włożeniami – rozstrzygnięcia nie zlewają się
const STOP_AT_S := 14.0  # potem bez nowych ofiar
const LOW_AT_S := 23.0  # piasek schodzi tuż nad próg
const OVER_S := 2.0

var _t := 0.0
var _next := 1.0
var _low := false


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	Settings.reset()
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	var seed_n := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_n = int(a.get_slice("=", 1))
	GameAPI.start_life({"seed": seed_n, "overrides": {"chute.start_count": 4, "chute.wave_interval_s": 2.5}})
	for def in BUILD:
		Run.machines.build(def, true)
	for ev: StringName in [&"trial_resolved", &"victim_died", &"victim_spared", &"alarm_started", &"alarm_ended"]:
		EventBus.connect(ev, _log.bind(ev))


func _log(p: Dictionary, ev: StringName) -> void:
	print("SONDA %.2f %s %s %s" % [_t, ev, p.get("def", ""), p.get("outcome", "")])


func _process(delta: float) -> void:
	_t += delta
	if _t >= _next and _t < STOP_AT_S:
		_next = _t + PLACE_EVERY_S
		_place()
	if _t >= LOW_AT_S and not _low:
		_low = true
		var limit := float(DB.balance.get_value("hourglass.alarm_threshold_s", 0.0))
		Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(limit + OVER_S), &"test")


func _place() -> void:
	for a in GameAPI.available_actions():
		if a["id"] == &"place_victim" and bool(a.get("enabled", true)):
			GameAPI.decide({"id": a["id"], "params": a["params"]})
			return
