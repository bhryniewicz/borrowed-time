# Zrzuty kontrolne Piwnicy v4 (Grafik, przegląd 13.11 – Z05, Z06, Z07-UI, Z09-UI, Z10, Z14, Z22): prawdziwa gra
# (main.tscn), stan przez GameAPI. Stany: `cellar` (start), `full` (fala na sali).
# Bez zapisu Meta i ustawień.
# Użycie: godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=z05 --state=full
#   --out=<plik>.png
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "cellar"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 485, &"probe")
	Run.earn(&"souls", 120, &"probe")
	Run.earn(&"scrap", 5, &"probe")
	if _state == "full":
		GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
		var guard := 0
		while Run.chute.waiting().is_empty() and guard < 40:
			GameAPI.advance(DB.balance.s_to_ticks(1.0))
			guard += 1
	await get_tree().process_frame
	await get_tree().process_frame
