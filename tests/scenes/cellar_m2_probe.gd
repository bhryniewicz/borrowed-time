# Zrzuty kontrolne Piwnicy M2 (Grafik): prawdziwa gra (main.tscn) w wybranym stanie, ustawionym wyłącznie przez
# GameAPI (start_life, decide, advance – build debug) i stan UI Piwnicy (zaznaczenie ofiary). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/cellar_m2_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- --state=start|select|work|full|stains [--origin=x,y]
# `select` – stwory na pierścieniach, jeden zaznaczony; `work` / `full` – fala, pułapki pracują; `stains` – stwory
# giną od pierwszego ciosu pułapki (KILL na stdout), bez plam (D270).
# `--origin` – nadpisanie floor.origin_px (propozycja układu siatki wg makiety, Q-048).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "start"
var _overrides := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--origin="):
			var xy := a.get_slice("=", 1).split(",")
			_overrides["floor.origin_px"] = [int(xy[0]), int(xy[1])]
	Save.enabled = false
	Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3, "overrides": _overrides})
	match _state:
		"select":
			Run.chute.spawn_batch(Run.chute.free_rings(), false)
			await _frames(2)
			_cellar().call(&"_select", _first_victim())
		"work":
			_build(&"salt_pump")
			await _wave(6.0)
		"full":
			_build(&"salt_pump")
			_build(&"fear_condenser")
			_build(&"resonance_cage")
			await _wave(8.0)
			await get_tree().create_timer(2.0).timeout  # stwory doszły na pierścienie
			_cellar().call(&"_select", _first_victim())
		"stains":
			_build(&"salt_pump")
			_build(&"fear_condenser")
			EventBus.enemy_killed.connect(func(p: Dictionary) -> void: print("KILL ", p.get("def", ""), " ", p["victim"]))
			await _wave(2.0)
			while Run.is_alive:
				for v: VictimSystem.VictimInst in Run.chute.waiting():
					TrapSystem.set_hp(v, 1.0)  # ginie od pierwszego ciosu
				await get_tree().process_frame


## Rusza falę akcją gracza i przewija `s` sekund walki.
func _wave(s: float) -> void:
	await _frames(2)  # Piwnica tworzy widoki Maszyn w _process
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	for i in ceili(s):
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _cellar() -> Node:
	return get_tree().root.find_child("Cellar", true, false)


func _first_victim() -> int:
	for r: Variant in Run.snapshot()["chute"]["rings"]:
		if r != null:
			return int(r["id"])
	return -1


func _build(def: StringName) -> void:
	GameAPI.decide({"id": "build_machine", "params": {"machine": String(def)}})
