# Sonda przejść 3D (SceneTransition3D, 23.12.2026): stary ekran → przejście → nowy ekran. Ekrany stawiane wprost
# (bez main.tscn i bez zapisu): domyślnie menu główne → wybór postaci; zamiast nich można podać zrzuty PNG.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/scene_transition_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   --kind=stamp|drawer|lift|gate [--from=<png>] [--to=<png>] [--wait=<s>] [--locale=pl] [--motion=reduced]
extends Node

const MENU := preload("res://scenes/screens/menu/main_menu.tscn")
const SELECT := preload("res://scenes/screens/character_select/character_select.tscn")
const TAIL_S := 0.6

var _to := ""
var _f0 := 0  # klatka startu przejścia (raport: uderzenie, zakrycie, koniec)
var _screen: Node


func _ready() -> void:
	var kind := "gate"
	var from := ""
	var wait := 0.8
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--kind="):
			kind = v
		elif a.begins_with("--from="):
			from = v
		elif a.begins_with("--to="):
			_to = v
		elif a.begins_with("--wait="):
			wait = float(v)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Settings.persist = false
	Save.enabled = false
	Meta.reset()
	GameAPI.enter_main_menu()
	MainMenuScreen.skip_intro = true
	_put(_picture(from) if from != "" else MENU.instantiate())
	var tr3 := SceneTransition3D.new()
	add_child(tr3)
	tr3.prepare(StringName(kind))
	await get_tree().create_timer(wait).timeout
	tr3.hit.connect(func(_k: StringName) -> void: print("probe: hit +%d" % (Engine.get_process_frames() - _f0)))
	tr3.covered.connect(func(_k: StringName) -> void: print("probe: covered +%d" % (Engine.get_process_frames() - _f0)))
	_f0 = Engine.get_process_frames()
	var started := tr3.play(StringName(kind), _swap)
	print("probe: kind=%s started=%s" % [kind, started])
	if started:
		await tr3.finished
		print("probe: finished +%d" % (Engine.get_process_frames() - _f0))
	await get_tree().create_timer(TAIL_S).timeout
	get_tree().quit()


func _swap() -> void:
	_put(_picture(_to) if _to != "" else SELECT.instantiate())


func _put(n: Node) -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = n
	add_child(n)
	move_child(n, 0)


func _picture(path: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = ImageTexture.create_from_image(Image.load_from_file(path))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r
