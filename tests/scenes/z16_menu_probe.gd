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


## Arkusz stanów tabliczki (15.11, wzór _incoming/screeny/przyciski-warianty.png): menu 560×75 zwykły / najechany /
## wciśnięty / nieaktywny, duża CONTINUE zwykła / najechana, okna 64 px (9-slice), bez lampki (zakładki, para
## wyboru – wybrana na stałe `_hover`), szeroka 75 px (Lada), dźwignia i łańcuch Ustawień.
func _plaques() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var left := VBoxContainer.new()
	left.position = Vector2(60, 60)
	left.add_theme_constant_override(&"separation", 22)
	add_child(left)
	for st: Array in [["NEW LIFE", &"", false], ["SCAR TREE", &"hover", false], ["SETTINGS", &"pressed", false],
			["QUIT", &"", true]]:
		var b := PlaqueButton.make(str(st[0]), Vector2(560, 75))
		b.preview_state = st[1]
		b.disabled = bool(st[2])
		b.focus_mode = Control.FOCUS_NONE
		left.add_child(b)
	for hv: StringName in [&"", &"hover"]:
		var c := PlaqueButton.make("CONTINUE", Vector2(560, 75), false, "LIFE 4 · THE BUTCHER · 5:14 · 9 YEARS")
		c.preview_state = hv
		c.focus_mode = Control.FOCUS_NONE
		left.add_child(c)
	var right := VBoxContainer.new()
	right.position = Vector2(760, 60)
	right.add_theme_constant_override(&"separation", 26)
	add_child(right)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override(&"separation", 32)
	right.add_child(r1)
	for st2: Array in [["BACK", &"", false, false], ["RESUME", &"hover", false, false], ["SAVE", &"", true, false],
			["PRIMARY", &"", false, true]]:
		var w := PlaqueButton.make(str(st2[0]), Vector2(250, 64), bool(st2[3]))
		w.preview_state = st2[1]
		w.disabled = bool(st2[2])
		w.focus_mode = Control.FOCUS_NONE
		r1.add_child(w)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override(&"separation", 16)
	right.add_child(r2)
	for t: Array in [["AUDIO", false, false], ["VIDEO", true, false], ["CONTROLS", false, false], ["GAME", false, true]]:
		var tb := PlaqueButton.make_plain(str(t[0]), Vector2(222, 64))
		tb.toggle_mode = true
		tb.button_pressed = bool(t[1])
		tb.disabled = bool(t[2])
		tb.focus_mode = Control.FOCUS_NONE
		r2.add_child(tb)
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override(&"separation", 16)
	right.add_child(r3)
	for f: Array in [["FULL", false], ["REDUCED", true]]:
		var fb := PlaqueButton.make_plain(str(f[0]), Vector2(290, 64))
		fb.toggle_mode = true
		fb.button_pressed = bool(f[1])
		fb.focus_mode = Control.FOCUS_NONE
		r3.add_child(fb)
	var small := PlaqueButton.make("OK", Vector2(0, 64))
	small.focus_mode = Control.FOCUS_NONE
	r3.add_child(small)
	var pay := PlaqueButton.make("PAY · 60 BLOOD", Vector2(820, 75))
	pay.focus_mode = Control.FOCUS_NONE
	pay.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(pay)
	var refuse := PlaqueButton.make("REFUSE", Vector2(380, 64))
	refuse.focus_mode = Control.FOCUS_NONE
	refuse.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(refuse)
	var warn := PlaqueButton.make("SELL · DIE", Vector2(0, 64))
	warn.warn = true
	warn.focus_mode = Control.FOCUS_NONE
	warn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.add_child(warn)
	var r4 := HBoxContainer.new()
	r4.add_theme_constant_override(&"separation", 56)
	right.add_child(r4)
	for v: float in [0.3, 0.8]:
		var s := ChainSlider.new()
		s.max_value = 1.0
		s.step = 0.1
		s.value = v
		s.focus_mode = Control.FOCUS_NONE
		r4.add_child(s)
	for on: bool in [false, true]:
		var lv := LeverToggle.new()
		lv.set_pressed_no_signal(on)
		lv.focus_mode = Control.FOCUS_NONE
		r4.add_child(lv)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
