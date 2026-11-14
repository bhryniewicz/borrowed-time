# Zrzuty kontrolne Z15–Z17 (Grafik): ekran startowy (bez zapisu / z zapisem), Ustawienia (4 zakładki), napisy końcowe
# (CreditsRoll), arkusz stanów tabliczki (PlaqueButton) – NA PRAWDZIWYM STANIE: gra (main.tscn) + akcje GameAPI.
# Zapis życia (menu_save) – tylko z osobnym HOME (user:// w scratchpadzie).
# Użycie: HOME=<scratch>/home godot --path . res://tests/scenes/z16_menu_probe.tscn --write-movie <out>.png \
#   --fixed-fps 5 --quit-after 16 -- --state=<stan> [--locale=pl] [--motion=reduced] [--blood=reduced]
# Stany: menu, menu_save, settings_audio|video|controls|credits, roll (napisy końcowe), plaque (arkusz stanów).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "menu"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			Settings.locale = a.get_slice("=", 1)
			TranslationServer.set_locale(Settings.locale)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a == "--blood=reduced":
			Settings.blood_mode = &"reduced"
	Settings.persist = false
	Settings.content_warning_seen = true
	Settings.intro_seen = true
	Save.enabled = _state == "menu_save"
	Save.clear_run(&"test")
	Meta.reset()
	Meta.tutorial_flags = {}
	if _state == "plaque":
		_plaques()
		return
	if _state == "roll":
		var bg := ColorRect.new()
		bg.color = Pal.VOID
		bg.size = Vector2(1920, 1080)
		add_child(bg)
		var r := CreditsRoll.new()
		r.set("_y", 240.0)  # zrzut w trakcie przewijania
		add_child(r)
		return
	add_child(MAIN.instantiate())
	_after.call_deferred()


func _after() -> void:
	await _wait(0.4)
	match _state:
		"menu_save":
			GameAPI.decide({"id": "next_life", "params": {"seed": 7}})
			await _wait(1.6)
			GameAPI.decide({"id": "open_menu"})
			await _wait(0.2)
			GameAPI.decide({"id": "main_menu"})
		"settings_audio", "settings_video", "settings_controls", "settings_credits":
			SettingsScreen.last_tab = StringName(_state.get_slice("_", 1))
			get_tree().call_group(&"main", &"show_screen", &"settings")


## Arkusz stanów: zwykły, najechany, wciśnięty, nieaktywny, wyróżniony, z drugą linią, zakładki, dźwignia, łańcuch.
func _plaques() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var col := VBoxContainer.new()
	col.position = Vector2(96, 72)
	col.add_theme_constant_override(&"separation", 40)
	add_child(col)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override(&"separation", 56)
	col.add_child(row1)
	for st: Array in [["NORMAL", &"", false, false], ["HOVER", &"hover", false, false],
			["PRESSED", &"pressed", false, false], ["DISABLED", &"", false, true]]:
		var b := PlaqueButton.make(str(st[0]), Vector2(380, 80), bool(st[2]), "", &"LabelPlaque")
		b.preview_state = st[1]
		b.disabled = bool(st[3])
		b.focus_mode = Control.FOCUS_NONE
		row1.add_child(b)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override(&"separation", 56)
	col.add_child(row2)
	var p := PlaqueButton.make("NEW LIFE", Vector2(468, 80), true, "", &"LabelPlaque")
	p.focus_mode = Control.FOCUS_NONE
	row2.add_child(p)
	var c := PlaqueButton.make("CONTINUE", Vector2(468, 112), true, "LIFE 7 · Watchmaker · 12:40 · 34 YEARS",
		&"LabelPlaque")
	c.preview_state = &"hover"
	c.focus_mode = Control.FOCUS_NONE
	row2.add_child(c)
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override(&"separation", 16)
	col.add_child(row3)
	for t: Array in [["AUDIO", true], ["VIDEO", false], ["CONTROLS", false], ["CREDITS", false]]:
		var tb := PlaqueButton.make(str(t[0]), Vector2(222, 64))
		tb.seal = false
		tb.toggle_mode = true
		tb.button_pressed = bool(t[1])
		tb.focus_mode = Control.FOCUS_NONE
		row3.add_child(tb)
	var row4 := HBoxContainer.new()
	row4.add_theme_constant_override(&"separation", 56)
	col.add_child(row4)
	for v: float in [0.3, 0.8]:
		var s := ChainSlider.new()
		s.max_value = 1.0
		s.step = 0.1
		s.value = v
		s.focus_mode = Control.FOCUS_NONE
		row4.add_child(s)
	for on: bool in [false, true]:
		var lv := LeverToggle.new()
		lv.set_pressed_no_signal(on)
		lv.focus_mode = Control.FOCUS_NONE
		row4.add_child(lv)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
