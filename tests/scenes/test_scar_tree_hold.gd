extends GutTest
## Z04 (D209): Drzewo Blizn – kupno perka przytrzymaniem. Krótki klik nic nie kupuje, przytrzymanie
## >= `ui.perk_hold_s` (0,6 s) woła `buy_perk`, przeciągnięcie / puszczenie anuluje, za mało Blizn – bez
## przytrzymania, licznik miga. Ekran sterowany zdarzeniami `_on_view_input` i `tick_ui` (bez prawdziwej myszy –
## headless nie ma okna).

const SCENE := preload("res://scenes/screens/scar_tree/scar_tree.tscn")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var screen: ScarTreeScreen
var rec: Recorder
var _flags: Dictionary
var _save_enabled := true
var _persist := true


func before_each() -> void:
	EventBus.disable_log()
	# Izolacja (także przy uruchomieniu samego pliku – gut_cmdln bez tests/run.gd): zapis gracza wyłączony, bo
	# zapisane życie w user:// (`Save.has_run()`) przełącza Drzewo w podgląd `run_in_progress` i blokuje buy_perk;
	# ustawienia domyślne bez zapisu pliku (np. reduce_motion z ustawień autora).
	_save_enabled = Save.enabled
	_persist = Settings.persist
	Save.enabled = false
	Settings.persist = false
	Settings.reset()
	GameAPI.end_life(&"test")
	Meta.reset()
	_flags = Meta.tutorial_flags.duplicate()
	Meta.tutorial_flags = {"FIRST_SCAR_TREE": true, "FIRST_PERK": true}
	Meta.scars = 100
	rec = Recorder.new(["perk_carved", "action"])
	screen = SCENE.instantiate() as ScarTreeScreen
	add_child_autofree(screen)
	await wait_process_frames(2)
	screen.set_process(false)  # czas przytrzymania podaje test (tick_ui)


func after_each() -> void:
	rec.stop()
	Meta.reset()
	Meta.tutorial_flags = _flags
	Save.enabled = _save_enabled
	Settings.persist = _persist


func _open_node() -> String:
	for id: String in screen._nodes:
		if id != "root" and screen._nodes[id]["state"] == &"open":
			return id
	return ""


func _pos(id: String) -> Vector2:
	return (screen._nodes[id]["pos"] as Vector2) * ScarTreeScreen.K + screen._pan


func _button(at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	screen._on_view_input(e)


## Ruch myszy jak w grze: przy wciśniętym LPM `button_mask` ma lewy przycisk (strażnik: ruch bez LPM = koniec gestu).
func _motion(at: Vector2, held := true) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	screen._on_view_input(e)


func _buys() -> int:
	var n := 0
	for p: Dictionary in rec.of("action"):
		if str(p.get("id", "")) == "buy_perk":
			n += 1
	return n


func test_hold_time_is_0_6_s() -> void:
	assert_almost_eq(screen.hold_seconds(), 0.6, 0.001, "D209: 0,6 s (ui.perk_hold_s / ROBOCZE)")


func test_short_click_buys_nothing() -> void:
	var id := _open_node()
	assert_ne(id, "", "jest otwarty węzeł")
	_button(_pos(id), true)
	screen.tick_ui(0.2)
	assert_gt(screen.hold_progress(), 0.0, "ramka zaczęła się wypełniać")
	_button(_pos(id), false)
	screen.tick_ui(1.0)
	assert_eq(screen.hold_progress(), 0.0, "puszczenie anuluje")
	assert_false(Meta.perks_owned.has(StringName(id)), "krótki klik nie kupuje")
	assert_eq(_buys(), 0)
	assert_eq(rec.count("perk_carved"), 0)


func test_hold_buys_perk() -> void:
	var id := _open_node()
	_button(_pos(id), true)
	screen.tick_ui(0.3)
	assert_eq(_buys(), 0, "przed 0,6 s nic")
	screen.tick_ui(0.31)
	assert_eq(_buys(), 1, "przytrzymanie >= 0,6 s woła buy_perk")
	assert_true(Meta.perks_owned.has(StringName(id)))
	assert_eq(rec.count("perk_carved"), 1)
	_button(_pos(id), false)
	assert_eq(_buys(), 1, "puszczenie po zakupie nie kupuje drugi raz")


func test_drag_cancels_hold() -> void:
	var id := _open_node()
	var at := _pos(id)
	_button(at, true)
	_motion(at + Vector2(40, 0))
	screen.tick_ui(1.0)
	_button(at + Vector2(40, 0), false)
	assert_eq(_buys(), 0, "przeciąganie mapy nie kupuje")


func test_small_jitter_keeps_hold() -> void:
	var id := _open_node()
	var at := _pos(id)
	_button(at, true)
	_motion(at + Vector2(4, 3))  # drgnięcie ręki < DRAG_PX
	screen.tick_ui(0.61)
	assert_eq(_buys(), 1, "drobne drgnięcie myszy nie anuluje przytrzymania")


func test_motion_without_button_ends_drag() -> void:
	var id := _open_node()
	var at := _pos(id)
	_button(at, true)
	_motion(at + Vector2(40, 0), false)  # zwolnienie LPM nie dotarło do pola
	var pan: Vector2 = screen._pan
	_motion(at + Vector2(120, 0), false)
	assert_eq(screen._pan, pan, "bez wciśniętego LPM mapa nie jedzie za kursorem")
	screen.tick_ui(1.0)
	assert_eq(_buys(), 0, "ruch bez LPM kończy też przytrzymanie")


func test_too_few_scars_shakes_and_blinks() -> void:
	Meta.scars = 0
	screen.refresh()
	var id := ""
	for k: String in screen._nodes:
		if screen._nodes[k]["state"] == &"poor":
			id = k
			break
	assert_ne(id, "", "jest węzeł za drogi")
	_button(_pos(id), true)
	assert_eq(screen.hold_progress(), 0.0, "ramka się nie wypełnia")
	assert_gt(screen._blink_t, 0.0, "licznik Blizn miga")
	assert_eq(screen._shake.is_empty(), Settings.reduce_motion, "trzęsienie (bez przy Ogranicz ruch)")
	screen.tick_ui(1.0)
	_button(_pos(id), false)
	assert_eq(_buys(), 0)
