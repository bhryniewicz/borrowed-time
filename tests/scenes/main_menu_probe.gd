# Sonda menu głównego z logo „UNDEVIL INC.” (Grafik, 21.12.2026). Ekran stawiany wprost, bez main.tscn i bez zapisu
# (menu z CONTINUE: z16_menu_probe --state=menu_save).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/main_menu_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   [--still=1] [--hover=N] [--skip=<s>] [--hold=<s>] [--locale=pl] [--motion=reduced]
#   --still  – od razu stan po powrocie do menu (bez nabicia); --hover=N – fokus na N-tym przycisku (0…)
#   --audio=1 – z dźwiękiem (AudioHub + muzyka menu, do filmu); --snd=2 – drugi wariant sygnału startu i stempla
#   --mouse=0 – mysz na środku (bez paralaksy), --mouse=1 – mysz powoli krąży po ekranie
#   --clock=<s> – początek pętli ruchu tła (szew: 119)
#   --skip   – klik pomijający po tylu sekundach; --hold – koniec po tylu sekundach (domyślnie 3)
extends Node

const MENU := preload("res://scenes/screens/menu/main_menu.tscn")

var _hold := 3.0
var _skip := -1.0
var _hover := -1
var _mouse := -1
var _t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a == "--still=1":
			MainMenuScreen.skip_intro = true
		elif a == "--audio=1":
			add_child(AudioHub.new())
		elif a == "--snd=2":
			MainMenuScreen.sfx_start = "menu_start_2"
			MenuTitle.sfx_hit = "title_stamp_2"
		elif a.begins_with("--mouse="):
			_mouse = int(v)
		elif a.begins_with("--clock="):
			MenuBackdrop._clock = float(v)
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
	if AudioHub.instance != null:
		AudioHub.instance.music_for("main_menu")
	_run.call_deferred(m)


## Udawana mysz: od środka ekranu w łagodną pętlę.
func _process(delta: float) -> void:
	if _mouse < 0:
		return
	_t += delta
	var e := InputEventMouseMotion.new()
	var far := 0.8 * smoothstep(3.0, 6.0, _t) * _mouse
	e.position = Vector2(960, 540) * (Vector2.ONE + far * Vector2(sin(_t * 0.7), cos(_t * 0.45)))
	Input.parse_input_event(e)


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
