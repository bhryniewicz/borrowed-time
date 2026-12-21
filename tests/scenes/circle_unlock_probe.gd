# Sonda planszy odblokowania Kręgu (Grafik, 21.12.2026 – makieta, bez GameAPI).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/circle_unlock_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   [--circle=1..9] [--hold=<s>] [--locale=pl] [--motion=reduced]
extends Node

const SCREEN := preload("res://scenes/screens/level_select/circle_unlock.tscn")


func _ready() -> void:
	var circle := 1
	var hold := 3.4
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--circle="):
			circle = int(v)
		elif a.begins_with("--hold="):
			hold = float(v)
	Settings.persist = false
	Save.enabled = false
	var s := SCREEN.instantiate() as CircleUnlockScreen
	s.setup({"circle": circle})
	s.continue_pressed.connect(func() -> void: print("probe circle_unlock: continue"))
	add_child(s)
	await get_tree().create_timer(hold).timeout
	get_tree().quit()
