# Sonda sprzątania ekranu głównego (Grafik, 19.12.2026): prawdziwa gra (main.tscn), kadry Piwnicy 1920×1080
# w stanach: pusta posadzka (start życia), Maszyny z ofiarami (place_victim), fala w drodze, Danina żądana.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/cellar_cleanup_probe.tscn -- --shots=<katalog> [--lang=pl]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _shots := ""
var _lang := "pl"


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--lang="):
			_lang = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	TranslationServer.set_locale(_lang)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _process(_d: float) -> void:
	for n in find_children("*", "Control", true, false):
		if n is TutorialHint:
			(n as CanvasItem).visible = false


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _act(id: StringName) -> bool:
	for a in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			GameAPI.decide({"id": String(id), "params": a.get("params", {})})
			return true
	return false


func _run() -> void:
	await _wait(0.3)
	GameAPI.start_life({"seed": 14, "character": "clockmaker"})
	_act(&"skip_tutorial")
	await _wait(1.5)
	_shot("1_pusta")
	for i in 4:
		_act(&"build_machine")
	for i in 3:
		_act(&"place_victim")
	await _wait(1.0)
	_shot("2_maszyny")
	# 19.12.2026: chute.wave_left_s usuniete ze snapshotu – zegar fali czytany wprost (probka, nie UI).
	await _wait(maxf(0.0, DB.balance.ticks_to_s(Run.chute.wave_left_ticks)) + 0.4)
	_shot("3_fala")
	Engine.time_scale = 8.0
	for i in 200:
		var t: Dictionary = Run.snapshot().get("tribute", {})
		if str(t.get("state", "")) == "demanded":
			break
		await _wait(0.25)
	Engine.time_scale = 1.0
	await _wait(0.6)
	_shot("4_danina")
	get_tree().quit()


func _shot(n: String) -> void:
	if _shots == "":
		return
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, n])
