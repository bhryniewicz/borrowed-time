# Sonda wejścia do poziomu (Grafik, 21.12.2026): klik druku → druk naprzód, stempel, czerń (LevelEnterStamp) → Piwnica.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/level_enter_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   [--level=1|2|3 (1 i 2 – już zaliczone, 3 – nowy)] [--locale=pl] [--motion=reduced]
extends Node

const SELECT := preload("res://scenes/screens/level_select/level_select.tscn")
const STAMP := preload("res://scenes/screens/level_select/level_enter_stamp.tscn")
const SAMPLE := preload("res://tests/fixtures/levels_sample.gd")
const CELLAR := "res://scenes/cellar/cellar.tscn"


func _ready() -> void:
	var level := 1
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--level="):
			level = clampi(int(v), 1, 3)
	Settings.persist = false
	Save.enabled = false
	_run.call_deferred(level)


func _run(level: int) -> void:
	var select := SELECT.instantiate() as Control
	select.call(&"setup", {"levels": SAMPLE.make(0, [1, 2]), "step": 2, "level": level})
	add_child(select)
	await get_tree().create_timer(0.4).timeout
	select.call(&"point_form", level)
	await get_tree().create_timer(0.6).timeout
	var form := select.call(&"form", level) as LevelOrderForm
	form.activate()
	var stamp := STAMP.instantiate() as LevelEnterStamp
	add_child(stamp)
	var t0 := Engine.get_process_frames()
	stamp.stamp_hit.connect(func() -> void: print("probe level_enter: hit +%d kl." % (Engine.get_process_frames() - t0)))
	stamp.play(form, select.call(&"forms"))
	await stamp.finished
	print("probe level_enter: czerń +%d kl." % (Engine.get_process_frames() - t0))
	select.queue_free()
	add_child((load(CELLAR) as PackedScene).instantiate())
	await get_tree().create_timer(0.15).timeout
	stamp.reveal()
	await stamp.revealed
	await get_tree().create_timer(0.7).timeout
	get_tree().quit()
