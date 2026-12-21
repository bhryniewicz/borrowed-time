# Sonda ekranu głównego (Grafik, 18.12.2026): prawdziwa gra (main.tscn), życie Zegarmistrza (8 gniazd ładunku),
# kilka spinów bez animacji, kadr całej Piwnicy 1920×1080 bez otwartych zakładek; potem czaszka w trzech stanach
# (set_state: pusta 0/8, częściowo 3/8, gotowa 8/8) – kadry pełnego ekranu do przycięcia.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/main_screen_probe.tscn -- --shots=<katalog> [--lang=pl] [--spins=6] [--light=a|b] [--hold=S]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _panel: SidePanelJ4
var _shots := ""
var _lang := "pl"
var _spins := 6
var _hold := 0.0  # --hold=S: tyle sekund kadru głównego przed czaszkami (film)


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--lang="):
			_lang = a.get_slice("=", 1)
		elif a.begins_with("--light="):  # 21.12.2026: wariant światła z panelu (a – spokojny, b – mocniejszy)
			PanelEdgeLight.variant = &"strong" if a.get_slice("=", 1) == "b" else &"calm"
		elif a.begins_with("--hold="):
			_hold = float(a.get_slice("=", 1))
		elif a.begins_with("--spins="):
			_spins = int(a.get_slice("=", 1))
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
	await get_tree().create_timer(s).timeout


func _run() -> void:
	await _wait(0.3)
	_panel = _find(get_tree().root)
	GameAPI.start_life({"seed": 2, "character": "clockmaker"})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})
	await _wait(0.5)
	for i in _spins:
		_fast_spin()
		await _wait(0.2)
	await _wait(2.5)
	_shot("ekran_glowny")
	if _hold > 0.0:
		await _wait(_hold)
	var c := _panel.crest()
	for st: Array in [["pusta", 0, false], ["czesciowo", 3, false], ["gotowa", 8, true]]:
		c.set_state(&"clockmaker", int(st[1]), 8, bool(st[2]))
		await _wait(0.6)
		_shot("czaszka_%s" % st[0])
	await _wait(0.2)
	get_tree().quit()


func _fast_spin() -> void:
	var rm := Settings.reduce_motion
	Settings.reduce_motion = true
	for a in GameAPI.available_actions():
		if a["id"] == &"pull_lever" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "pull_lever", "params": a.get("params", {})})
			break
	if Run.reels.survivor_pending > 0:
		for a in GameAPI.available_actions():
			if a["id"] == &"reels_survivor_pick" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "reels_survivor_pick", "params": a.get("params", {})})
				break
	_panel.reels().skip_play()
	Settings.reduce_motion = rm


func _shot(n: String) -> void:
	if _shots == "":
		return
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, n])


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for ch in n.get_children():
		var r := _find(ch)
		if r != null:
			return r
	return null
