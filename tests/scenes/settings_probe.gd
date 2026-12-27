# Sonda ekranu Ustawień (Grafik, 23.12.2026): menu główne + Ustawienia z małym routerem w tej scenie (grupa `main`),
# bez main.tscn; `--state=pause` – prawdziwa gra (main.tscn), pauza i Ustawienia nad nią.
# Użycie: HOME=<scratch>/home xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/settings_probe.tscn -- --out=<folder> [--state=shots|pause|slider] [--motion=reduced]
#   film: … --write-movie <out>.avi --fixed-fps 60 -- --state=tour
# slider – arkusz: oba uchwyty suwaka (kość / żelazo) we wszystkich stanach ×3 i 1:1.
# shots – zrzuty: menu, każda zakładka PL, najechanie, fokus klawiatury, EN, blokada rozmiaru okna.
extends Node

const MENU := preload("res://scenes/screens/menu/main_menu.tscn")
const SETTINGS := preload("res://scenes/screens/menu/settings.tscn")

var _state := "shots"
var _out := "user://"
var _screen: SettingsScreen = null
var _at := Vector2(1330, 440)


func _ready() -> void:
	add_to_group(&"main")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Settings.persist = false
	Settings.set_value(&"locale", "pl")
	Save.enabled = false
	Meta.reset()
	GameAPI.tutorial_ui = true  # jak w grze: wiersz POWTÓRZ SZKOLENIE w zakładce STEROWANIE
	MainMenuScreen.skip_intro = true
	if _state == "pause":
		remove_from_group(&"main")
		add_child((load("res://scenes/main/main.tscn") as PackedScene).instantiate())
		_pause.call_deferred()
		return
	if _state == "slider":
		_slider_sheet.call_deferred()
		return
	GameAPI.enter_main_menu()
	add_child(MENU.instantiate())
	if _state == "tour":
		_tour.call_deferred()
	else:
		_shots.call_deferred()


func show_screen(_id: StringName) -> void:
	_screen = SETTINGS.instantiate() as SettingsScreen
	add_child(_screen)


func close_screen() -> void:
	_screen.queue_free()


func _shots() -> void:
	await _wait(0.5)
	await _shot("menu_glowne_dla_porownania")
	show_screen(&"settings")
	await _wait(0.5)
	for it: Array in [["audio", "dzwiek"], ["video", "obraz"], ["controls", "sterowanie"], ["credits", "tworcy"]]:
		_node("Tab_" + it[0]).grab_focus()
		_move(Vector2(200, 600))
		await _wait(0.4)
		await _shot("po_" + it[1])
	_node("Tab_audio").grab_focus()
	await _wait(0.3)
	Settings.set_value(&"volume_music", 0.4)
	for i in 3:
		await _key(KEY_DOWN, 0.2)
	await _shot("po_fokus")
	for k: Key in [KEY_DOWN, KEY_DOWN, KEY_DOWN]:
		await _key(k, 0.2)
	await _shot("fokus_wroc")
	Settings.fullscreen = true
	_node("Tab_video").grab_focus()
	await _wait(0.2)
	_move(_node("Row_scale_mode").get_global_rect().get_center())
	await _wait(0.3)
	await _shot("obraz_pelny_ekran_podpowiedz")
	Settings.fullscreen = false
	Settings.set_value(&"locale", "en")
	await _wait(0.4)
	await _shot("po_en")
	get_tree().quit()


func _pause() -> void:
	await _wait(0.4)
	GameAPI.decide({"id": "next_life"})
	GameAPI.decide({"id": "begin_life", "params": {"seed": 7}})
	await _wait(1.6)
	GameAPI.decide({"id": "open_menu"})
	await _wait(0.6)
	get_tree().call_group(&"main", &"show_screen", &"settings")
	await _wait(0.6)
	await _shot("po_z_pauzy")
	get_tree().call_group(&"main", &"close_screen")
	await _wait(0.4)
	await _shot("pauza_po_powrocie")
	get_tree().quit()


func _tour() -> void:
	await _wait(0.5)
	var menu := get_child(0) as MainMenuScreen
	await _click(menu.get_node(^"Buttons/Settings") as Control, Vector2(60, 0))
	await _wait(0.8)
	var music := _node("Row_volume_music") as SettingsRow
	var base := music.get_global_rect().position + Vector2(0, SettingsRow.MID_Y)
	await _glide(base + Vector2(music.track_x(1.0), 0), 0.4)
	_button(true)
	await _glide(base + Vector2(music.track_x(0.3), 0), 0.7)
	await _glide(base + Vector2(music.track_x(0.6), 0), 0.4)
	_button(false)
	await _wait(0.4)
	await _click(_node("Tab_video"))
	await _wait(0.5)
	await _click(_node("Row_screen_shake"), Vector2(300, -4))
	await _wait(0.5)
	await _click(_node("Tab_controls"))
	await _wait(0.4)
	await _click(_node("Row_locale"), Vector2(500, -4))
	await _wait(0.9)
	await _click(_node("Tab_credits"))
	await _wait(0.7)
	for k: Key in [KEY_LEFT, KEY_DOWN, KEY_RIGHT, KEY_DOWN]:
		await _key(k, 0.45)
	await _click(_node("Back"))
	await _wait(0.8)
	get_tree().quit()


func _node(n: String) -> Control:
	return _screen.find_child(n, true, false) as Control


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(n + ".png"))


func _key(k: Key, s: float) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		get_viewport().push_input(e)
	await _wait(s)


func _click(c: Control, off := Vector2.ZERO) -> void:
	await _glide(c.get_global_rect().get_center() + off, 0.4)
	await _wait(0.15)
	_button(true)
	await _wait(0.08)
	_button(false)


func _button(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.pressed = down
	e.position = _at
	e.global_position = _at
	get_viewport().push_input(e)


func _move(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.global_position = to
	_at = to
	get_viewport().push_input(e)


func _glide(to: Vector2, s: float) -> void:
	var from := _at
	var steps := int(s * 60.0)
	for i in steps:
		_move(from.lerp(to, smoothstep(0.0, 1.0, float(i + 1) / steps)))
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _slider_sheet() -> void:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	add_child(c)
	var kinds := [["Kościana płytka (w grze)", SettingsSlider.Knob.BONE], ["Żelazny ćwiek", SettingsSlider.Knob.IRON]]
	var states := [["zwykły", 0.0], ["najechany", 1.0], ["chwycony", 1.0], ["fokus: klawiatura / pad", 1.0]]
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(0, 0, 1920, 1080), Pal.VOID)
		for k in 2:
			var x := 70.0 + k * 960.0
			c.draw_set_transform(Vector2.ZERO)
			c.draw_string(ScreenBanner.title_font(), Vector2(x, 70), kinds[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Pal.BONE)
			for i in 4:
				var y := 205.0 + i * 195.0
				c.draw_set_transform(Vector2.ZERO)
				c.draw_string(DocFont.REGULAR, Vector2(x, y - 84), states[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Pal.BONE_SHADE)
				c.draw_set_transform(Vector2(x + 60, y), 0.0, Vector2.ONE * 3.0)
				SettingsSlider.draw_track(c, 0, 230, 0, 138, 10, states[i][1])
				SettingsSlider.draw_knob(c, Vector2(138, 0), i as SettingsSlider.State, kinds[k][1])
			c.draw_set_transform(Vector2.ZERO)
			c.draw_string(DocFont.REGULAR, Vector2(x, 975), "1:1", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Pal.BONE_SHADE)
			SettingsSlider.draw_track(c, x + 90, x + 430, 968, x + 294, 10, 0.0)
			SettingsSlider.draw_knob(c, Vector2(x + 294, 968), SettingsSlider.State.IDLE, kinds[k][1]))
	await _wait(0.3)
	await _shot("suwak_warianty_x3")
	get_tree().quit()
