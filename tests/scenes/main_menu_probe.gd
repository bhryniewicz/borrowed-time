# Sonda menu głównego z logo „UNDEVIL INC.” (Grafik, 21.12.2026). Ekran stawiany wprost, bez main.tscn i bez zapisu
# (menu z CONTINUE: z16_menu_probe --state=menu_save).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/main_menu_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   [--logo=a|b|c] [--still=1] [--hover=N] [--skip=<s>] [--hold=<s>] [--locale=pl] [--motion=reduced]
#   --logo   – wariant logo (domyślnie MenuTitle.variant)
#   --still  – od razu stan po powrocie do menu (bez nabicia); --hover=N – fokus na N-tym przycisku (0…)
#   --skip   – klik pomijający po tylu sekundach; --hold – koniec po tylu sekundach (domyślnie 3)
extends Node

const MENU := preload("res://scenes/screens/menu/main_menu.tscn")

var _hold := 3.0
var _skip := -1.0
var _hover := -1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--logo="):
			MenuTitle.variant = v
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a == "--still=1":
			MainMenuScreen.skip_intro = true
		elif a.begins_with("--hover="):
			_hover = int(v)
		elif a.begins_with("--skip="):
			_skip = float(v)
		elif a.begins_with("--hold="):
			_hold = float(v)
	Settings.persist = false
	Save.enabled = false
	Meta.reset()
	GameAPI.enter_main_menu()
	var m := MENU.instantiate() as MainMenuScreen
	add_child(m)
	_run.call_deferred(m)


func _run(m: MainMenuScreen) -> void:
	if _skip >= 0.0:
		await get_tree().create_timer(_skip).timeout
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = Vector2(960, 700)
		Input.parse_input_event(e)
	if _hover >= 0:
		await get_tree().create_timer(0.1).timeout
		(m.get_node(^"Buttons").get_child(_hover) as Control).grab_focus()
	await get_tree().create_timer(_hold).timeout
	get_tree().quit()
