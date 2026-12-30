# Sonda Listu gończego (30.12.2026) w prawdziwej grze: znak czekających listów przy przycisku PLAY, potem fala
# z elitarnym stworem na sali. Listy dopisuje sonda (`--letters=N`), falę rusza `GameAPI.decide`.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/wanted_probe.tscn -- --shots=<kat> [--letters=1] [--lang=pl|en]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const FIGHT_SHOTS := 5
const FIGHT_STEP_S := 1.5

var _dir := ""
var _letters := 1


func _ready() -> void:
	var lang := "pl"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--shots="):
			_dir = v
		elif a.begins_with("--letters="):
			_letters = int(v)
		elif a.begins_with("--lang="):
			lang = v
	Save.enabled = false
	Settings.persist = false
	Meta.reset()
	TranslationServer.set_locale(lang)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.decide({"id": "begin_life", "params": {"seed": 11}})
	await _wait(1.0)
	var panel: SidePanelJ4 = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	Run.phase.wanted.add(_letters)
	while not panel.play_button().ready_to_press():
		await _wait(0.2)
	await _wait(1.0)
	await _shot("list_czeka")
	panel.play_button().press()
	for i in FIGHT_SHOTS:
		await _wait(FIGHT_STEP_S)
		await _shot("list_sala_%d" % i)
	get_tree().quit()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, n])
