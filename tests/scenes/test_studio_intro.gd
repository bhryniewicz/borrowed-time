# Plansza studia przy starcie gry: scripts/ui/studio_intro.gd + scenes/main/studio_intro.tscn, wejście w boot.gd.
extends GutTest

const SCENE := preload("res://scenes/main/studio_intro.tscn")
const INTRO := preload("res://scripts/ui/studio_intro.gd")
const BOOT := preload("res://scripts/main/boot.gd")
const STEP := 0.05
const KEY := "ui.studio_intro"

var _rm := false
var _tp := false


func before_each() -> void:
	_rm = Settings.reduce_motion
	_tp = Settings.test_process
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = _rm
	Settings.test_process = _tp


func _open() -> INTRO:
	var s: INTRO = SCENE.instantiate()
	add_child_autofree(s)
	s.set_process(false)
	return s


func _run_to(s: INTRO, t: float) -> void:
	var left := t
	while left > 0.0:
		s._process(minf(STEP, left))
		left -= STEP


func test_stamp_fades_in_stands_and_fades_out_without_hit() -> void:
	var s := _open()
	var shade := s.get_node("Shade") as ColorRect
	var mark := s.get_node("Stage/Stamp") as TextureRect
	var at := mark.get_global_rect()
	assert_eq(shade.color.a, 1.0, "start w ciemności")
	assert_eq(mark.modulate.a, 0.0)
	assert_not_null(mark.texture)
	assert_not_null((s.get_node("Stage/Bg") as TextureRect).texture)
	assert_eq(s.get_node("Stage").get_child_count(), 2, "tylko tło i pieczątka")
	assert_eq(s.find_children("*", "AudioStreamPlayer").size(), 0, "bez dźwięku stempla")
	var last := 0.0
	while s._t < s.seconds * 0.5:
		s._process(STEP)
		assert_gte(mark.modulate.a, last, "płynnie w górę")
		assert_lt(mark.modulate.a - last, 0.3, "bez skoku")
		assert_eq(mark.get_global_rect(), at, "pieczątka stoi w miejscu")
		last = mark.modulate.a
	assert_eq(mark.modulate.a, 1.0)
	assert_eq(shade.color.a, 0.0)
	_run_to(s, s.seconds - s._t - 0.2)
	assert_between(shade.color.a, 0.05, 0.99, "płynnie gaśnie")
	assert_eq(mark.get_global_rect(), at)


func test_ends_by_itself_after_seconds() -> void:
	var s := _open()
	watch_signals(s)
	_run_to(s, s.seconds - STEP * 2.0)
	assert_signal_not_emitted(s, "finished")
	_run_to(s, STEP * 4.0)
	assert_signal_emit_count(s, "finished", 1)


func test_key_and_click_skip() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for e: InputEvent in [key, click]:
		var s := _open()
		watch_signals(s)
		s._input(InputEventMouseMotion.new())
		_run_to(s, STEP * 6.0)
		assert_signal_not_emitted(s, "finished", "ruch myszy nie pomija")
		s._input(e)
		_run_to(s, STEP * 4.0)
		assert_signal_emit_count(s, "finished", 1)


func test_reduce_motion_is_a_still_board() -> void:
	Settings.reduce_motion = true
	var s := _open()
	var mark := s.get_node("Stage/Stamp") as Control
	assert_eq((s.get_node("Shade") as ColorRect).color.a, 0.0)
	assert_eq(mark.modulate.a, 1.0, "od razu gotowa pieczątka")
	_run_to(s, s.seconds * 0.5)
	assert_eq(mark.modulate.a, 1.0)
	watch_signals(s)
	s.skip()
	assert_signal_emitted(s, "finished", "pominięcie od razu")


func test_boot_goes_straight_to_main_without_screen_or_when_off() -> void:
	assert_false(INTRO.wanted(), "testy i headless bez planszy")
	assert_eq(BOOT.first_scene(), BOOT.MAIN_SCENE)
	assert_true(bool(DB.balance.get_value(KEY + ".enabled", false)), "w grze włączona")
	assert_true(INTRO.allowed(true, false, "x11"))
	assert_false(INTRO.allowed(false, false, "x11"), "przełącznik")
	assert_false(INTRO.allowed(true, true, "x11"), "test albo --sim")
	assert_false(INTRO.allowed(true, false, "headless"))


## Wczytywanie w tle dłuższe niż plansza: gotowa plansza stoi, bez czerni; pominięcie też czeka.
func test_board_waits_for_the_game_to_load() -> void:
	var s := _open()
	watch_signals(s)
	s._start_loading()
	assert_eq(s._loads, INTRO.LOADS)
	var shade := s.get_node("Shade") as ColorRect
	s._t = s.seconds * 0.5
	s.skip()  # w pełnym przebiegu testów sceny są już w pamięci i pętla kończy się od razu
	for i in 2000:
		s._process(STEP)
		if s._loads.is_empty():
			break
		assert_eq(shade.color.a, 0.0)
		assert_eq((s.get_node("Stage/Stamp") as Control).modulate.a, 1.0)
		await wait_process_frames(1)
	assert_eq(s._loads, [] as Array[String], "wczytane")
	assert_signal_not_emitted(s, "finished")
	for path: String in INTRO.LOADS:
		assert_true(ResourceLoader.has_cached(path), path)
	_run_to(s, STEP * 4.0)
	assert_signal_emit_count(s, "finished", 1)


func test_engine_logo_is_off() -> void:
	assert_false(bool(ProjectSettings.get_setting("application/boot_splash/show_image", true)))
	assert_true((ProjectSettings.get_setting("application/boot_splash/bg_color") as Color).is_equal_approx(Pal.VOID))


func test_leads_to_main_menu() -> void:
	var s: INTRO = SCENE.instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	s.skip()
	await wait_until(func() -> bool:
		return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == INTRO.NEXT, 10.0)
	var main := get_tree().current_scene
	assert_not_null(main)
	assert_eq(main.scene_file_path, INTRO.NEXT)
	await wait_process_frames(2)
	assert_eq((main.get("router") as ScreenRouter).current(), &"main_menu")
	main.queue_free()
	await wait_process_frames(2)
