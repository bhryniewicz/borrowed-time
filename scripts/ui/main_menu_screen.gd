# Ekran startowy (Z16, D211; plan przeglądu §2, spec docs/grafika/ekrany/menu.md §3). Na ekranie tylko tytuł
# i przyciski-tabliczki (PlaqueButton, Z15) na środku, jeden pod drugim:
#   CONTINUE (`continue_run`; tylko gdy jest zapis – dwie linie: CONTINUE + `LIFE 7 · Watchmaker · 12:40 · 34 YEARS`
#            z nagłówka zapisu w `preview` akcji, bez portretu i bez słowa „sand”),
#   NEW LIFE (`next_life`; bez zapisu pierwszy i wyróżniony; przy zapisie – okno ABANDON, przy > 1 Kręgu – wybór
#            Kręgu, E7/D177 – bez zmian),
#   SCAR TREE (`open_scar_tree`; runda 2 – decyzja autora 14.11, menu ma 5 tabliczek), SETTINGS
#   (`show_screen settings`), QUIT (`quit`).
# Tytuł „BORROWED TIME” na łuku wypukłym do góry (pół elipsy, litery obrócone wzdłuż łuku), Silkscreen Bold 96
# (rodzina nagłówków systemu; blackletter – pytanie do autora Q51), „oddycha” jasnością ±5 % (BREATH_S);
# w środku łuku puste miejsce na logo (`LogoSlot`, Z23). Tło: MenuBackdrop (rozmyta Piwnica, fad `blood`,
# opadające klepsydry w 3 warstwach, poświata Dusz). Usunięte (D211): PEGI, numer buildu (jest na dole Ustawień),
# CREDITS (zakładka Ustawień + napisy końcowe), podtytuł, ilustracja z demonem.
# „Ogranicz ruch”: tytuł nie oddycha, tło stoi, tabliczki bez przesunięć.
class_name MainMenuScreen
extends Control

## Łuk tytułu (px ekranu 1920×1080): środek elipsy, promień pionowy, zapas promienia poziomego względem połowy
## szerokości napisu (> 1 – końce łuku nie stają pionowo).
const TITLE_TEXT := "BORROWED TIME"
const TITLE_FONT := preload("res://assets/fonts/Silkscreen-Bold.ttf")
const TITLE_SIZE := 96
const ARC_CENTER := Vector2(960, 372)
const ARC_RY := 250.0
const ARC_RX_K := 1.14
const TITLE_SHADOW := 6
const TITLE_OUTLINE := 4
const LOGO_SLOT := Vector2(176, 176)
const BREATH_S := 4.0
const BREATH_AMP := 0.05
## Kolumna tabliczek (środek ekranu, wzór _incoming/screeny/menu-z-zapisem.png): tabliczka 560×75 (+ cień 6 w
## kontrolce), CONTINUE duża 580×124, odstęp 14 px między tabliczkami (cień wchodzi w odstęp), kolumna wyśrodkowana
## w pionie na BTN_MID.
const BTN_W := 560
const BTN_H := 75
const BTN_GAP := 14
const BTN_TOP := 300
const BTN_MID := 561

## E7: wybór Kręgu – kafel medalionu (px ekranu), medalion, liczba widocznych Kręgów (D177).
const CIRCLE_TILE := Vector2(240, 300)
const CIRCLE_MEDAL_PX := Vector2(168, 168)
const CIRCLE_LOCK_PX := Vector2(56, 64)
const CIRCLES_SHOWN := 3
const CIRCLE_LOCKED_ALPHA := 0.35

var _title: Control
var _buttons: VBoxContainer
var _confirm: Control = null
var _circles: Control = null
var _circles_col: VBoxContainer = null
var _circles_first := 0  # indeks pierwszego widocznego Kręgu w menu.circles
var _breath_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bd := MenuBackdrop.new()
	bd.name = "Backdrop"
	add_child(bd)
	_build_title()
	_buttons = UiBits.vbox(BTN_GAP - PlaqueButton.SHADOW)
	_buttons.name = "Buttons"
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.position = Vector2(960 - BTN_W / 2.0 - 40, BTN_TOP)
	_buttons.size = Vector2(BTN_W + 80, (BTN_MID - BTN_TOP) * 2)
	add_child(_buttons)
	_rebuild()
	for s: Signal in [EventBus.run_cleared, EventBus.circle_selected, EventBus.tutorial_reset, EventBus.run_saved]:
		s.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	EventBus.circle_selected.connect(func(_p: Dictionary) -> void: _fill_circles.call_deferred())
	EventBus.settings_changed.connect(_on_settings)
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()
		_fill_circles.call_deferred()


func _on_settings(p: Dictionary) -> void:
	if str(p.get("key", "")) in ["circle", "tutorial_skip", "reduce_motion"]:
		_rebuild.call_deferred()


func _process(delta: float) -> void:
	if _title == null:
		return
	if Settings.reduce_motion:
		_title.modulate = Color.WHITE
		return
	_breath_t = fmod(_breath_t + delta, BREATH_S)
	var v := 1.0 + BREATH_AMP * sin(TAU * _breath_t / BREATH_S)
	_title.modulate = Color(v, v, v, 1.0)


# --- tytuł na łuku ----------------------------------------------------------------------------------------------

## Litery jako osobne Label na górnej połowie elipsy: pozycja x proporcjonalna do szerokości napisu, y z elipsy,
## obrót = nachylenie stycznej (napis „nad bramą”). Grubość: obrys w kolorze liter (TITLE_OUTLINE) + twardy cień
## `scab` z obrysem `ink`. Kolor liter `bone` (tytuł nie jest zagrożeniem).
func _build_title() -> void:
	_title = Control.new()
	_title.name = "Title"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size = Vector2(1920, 420)
	add_child(_title)
	var widths: Array[float] = []
	var total := 0.0
	for ch in TITLE_TEXT:
		var w := TITLE_FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
		widths.append(w)
		total += w
	var rx := total * 0.5 * ARC_RX_K
	var x := ARC_CENTER.x - total * 0.5
	var lh := TITLE_FONT.get_height(TITLE_SIZE)
	for i in TITLE_TEXT.length():
		var ch := TITLE_TEXT[i]
		var cx := x + widths[i] * 0.5
		x += widths[i]
		if ch == " ":
			continue
		var dx := cx - ARC_CENTER.x
		var q := clampf(dx / rx, -0.999, 0.999)
		var root := sqrt(1.0 - q * q)
		var y := ARC_CENTER.y - ARC_RY * root
		var slope := ARC_RY * q / (rx * root)  # dy/dx górnej połowy elipsy (y w dół ekranu)
		var l := Label.new()
		l.text = ch
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override(&"font", TITLE_FONT)
		l.add_theme_font_size_override(&"font_size", TITLE_SIZE)
		l.add_theme_color_override(&"font_color", Pal.BONE)
		l.add_theme_color_override(&"font_outline_color", Pal.BONE)
		l.add_theme_constant_override(&"outline_size", TITLE_OUTLINE)
		l.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
		l.add_theme_constant_override(&"shadow_offset_x", TITLE_SHADOW)
		l.add_theme_constant_override(&"shadow_offset_y", TITLE_SHADOW)
		l.add_theme_constant_override(&"shadow_outline_size", TITLE_OUTLINE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(widths[i] + TITLE_OUTLINE * 2, lh)
		l.pivot_offset = l.size * 0.5
		l.position = (Vector2(cx, y) - l.size * 0.5).round()
		l.rotation = atan(slope)
		_title.add_child(l)
	var slot := Control.new()
	slot.name = "LogoSlot"  # Z23: logo w środku łuku – na razie puste (Q42)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size = LOGO_SLOT
	slot.position = (Vector2(ARC_CENTER.x, ARC_CENTER.y - ARC_RY + lh * 0.5 + 24.0 + LOGO_SLOT.y * 0.5)
		- LOGO_SLOT * 0.5).round()
	_title.add_child(slot)


# --- tabliczki -----------------------------------------------------------------------------------------------------

func _rebuild() -> void:
	if not is_inside_tree():
		return
	UiBits.clear(_buttons)
	var cont_a := MenuBits.find(&"continue_run")
	var has_run := not cont_a.is_empty() and bool(cont_a.get("enabled", false))
	if has_run:
		var cont := PlaqueButton.make(tr("UI_MENU_CONTINUE"), Vector2(BTN_W, BTN_H), true,
			save_line(cont_a.get("preview", {})))
		cont.name = "Continue"
		cont.pressed.connect(func() -> void:
			var a := MenuBits.find(&"continue_run")
			if not a.is_empty() and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "continue_run", "params": a.get("params", {})}))
		_buttons.add_child(cont)
	var begin := PlaqueButton.make(tr("UI_MENU_NEW_LIFE"), Vector2(BTN_W, BTN_H), not has_run)
	begin.name = "NewLife"
	var nl := MenuBits.find(&"next_life")
	begin.disabled = nl.is_empty() or not bool(nl.get("enabled", false))
	begin.tooltip_text = MenuBits.why_text(nl)
	begin.pressed.connect(_on_begin)
	_buttons.add_child(begin)
	# runda 2 (decyzja autora 14.11, zmienia Z16/D211): wraca wejście na Drzewo Blizn – `open_scar_tree`; przy
	# zapisanym życiu Drzewo działa w podglądzie (`LIFE IN PROGRESS` w tooltipie), `< MENU` wraca tutaj.
	var tree_a := MenuBits.find(&"open_scar_tree")
	var tree_b := PlaqueButton.make(tr("UI_MENU_SCAR_TREE"), Vector2(BTN_W, BTN_H), false)
	tree_b.name = "ScarTree"
	tree_b.visible = not tree_a.is_empty()
	tree_b.disabled = tree_a.is_empty() or not bool(tree_a.get("enabled", false))
	tree_b.tooltip_text = MenuBits.why_text(tree_a)
	tree_b.pressed.connect(func() -> void:
		var a := MenuBits.find(&"open_scar_tree")
		if not a.is_empty() and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "open_scar_tree", "params": a.get("params", {})}))
	_buttons.add_child(tree_b)
	var st := PlaqueButton.make(tr("UI_MENU_SETTINGS"), Vector2(BTN_W, BTN_H), false)
	st.name = "Settings"
	st.pressed.connect(func() -> void: get_tree().call_group(&"main", &"show_screen", &"settings"))
	_buttons.add_child(st)
	var q := PlaqueButton.make(tr("UI_MENU_QUIT"), Vector2(BTN_W, BTN_H), false)
	q.name = "Quit"
	q.pressed.connect(func() -> void:
		var a := MenuBits.find(&"quit")
		if not a.is_empty() and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "quit", "params": a.get("params", {})}))
	_buttons.add_child(q)
	for c: Node in _buttons.get_children():
		(c as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(_buttons.get_child(0) as Control).grab_focus.call_deferred()


## Druga linia CONTINUE z nagłówka zapisu (Save.run_info przez `preview` akcji `continue_run`):
## `LIFE 7 · Watchmaker · 12:40 · 34 YEARS` – życie, postać, czas (m:ss, bez słowa „sand”), Lata. UI tylko formatuje.
static func save_line(info: Dictionary) -> String:
	if info.is_empty():
		return ""
	var parts: Array[String] = [TranslationServer.translate("UI_LIFE_FMT").format({"n": int(info.get("life", 0))})]
	var cd := CharacterSystem.def_of(StringName(str(info.get("character", ""))))
	if cd != null:
		parts.append(TranslationServer.translate(cd.name_key))
	parts.append(MenuBits.mmss(float(info.get("sand_s", 0.0))))
	var years: Variant = MenuBits.save_years(info)
	if years != null:
		parts.append(TranslationServer.translate("UI_MENU_SAVE_YEARS_FMT").format({"n": int(floorf(float(years)))}))
	return " · ".join(parts)


## Opis zapisanego życia w oknie ABANDON (ta sama linia co pod CONTINUE).
func _run_line() -> String:
	return save_line(MenuBits.find(&"continue_run").get("preview", {}))


func _on_begin() -> void:
	if int(GameAPI.menu_json().get("circles_unlocked", 1)) > 1:
		_show_circles()
		return
	_start()


## Start życia: przy zapisanym życiu najpierw ABANDON (porzucenie bez rozliczenia), inaczej od razu `next_life`.
func _start() -> void:
	if bool(GameAPI.menu_json().get("has_run", false)):
		_show_confirm()
		return
	_begin()


func _begin() -> void:
	var a := MenuBits.find(&"next_life")
	if not a.is_empty() and bool(a.get("enabled", false)):
		GameAPI.decide({"id": "next_life", "params": a.get("params", {})})


## Okno potwierdzenia: NEW LIFE przy zapisanym życiu = porzucenie bez rozliczenia (ROBOCZE, Q-224 b).
func _show_confirm() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm)
	MenuBits.dim(_confirm)
	var col := MenuBits.window(_confirm, 760, 28, 0)
	MenuBits.window_frame(col, Pal.BLOOD)
	col.add_child(MenuBits.title(tr("UI_MENU_ABANDON_TITLE"), true))
	col.add_child(MenuBits.body(tr("UI_MENU_ABANDON_BODY").format({"life": _run_line()})))
	var row := UiBits.hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var keep := PlaqueButton.make(tr("UI_MENU_ABANDON_KEEP"), Vector2(280, 64), true)
	keep.pressed.connect(_close_confirm)
	var go := PlaqueButton.make(tr("UI_MENU_ABANDON_GO"), Vector2(280, 64))
	go.pressed.connect(func() -> void:
		_close_confirm()
		_begin())
	row.add_child(keep)
	row.add_child(go)
	col.add_child(row)
	keep.grab_focus.call_deferred()


func _close_confirm() -> void:
	AudioHub.play("ui_back")
	if _confirm != null:
		_confirm.queue_free()
		_confirm = null


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _confirm != null:
		_close_confirm()
		get_viewport().set_input_as_handled()
	elif _circles != null:
		_close_circles()
		get_viewport().set_input_as_handled()


# --- E7: wybór Kręgu (D177) -------------------------------------------------------------------------------------

## Okno CHOOSE YOUR CIRCLE: 3 medaliony (okno przewija się strzałkami, gdy Kręgów jest więcej), zasada wybranego
## Kręgu pod spodem, DESCEND = start życia. Wybrany Krąg na środku okna, gdy się da.
func _show_circles() -> void:
	_close_circles(false)
	_circles = Control.new()
	_circles.name = "Circles"
	_circles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_circles)
	MenuBits.dim(_circles)
	_circles_col = MenuBits.window(_circles, 1080, 28, 824)
	MenuBits.window_frame(_circles_col, Pal.PANEL)
	var list: Array = GameAPI.menu_json().get("circles", [])
	var chosen := 0
	for i in list.size():
		if bool((list[i] as Dictionary).get("chosen", false)):
			chosen = i
	_circles_first = clampi(chosen - 1, 0, maxi(0, list.size() - CIRCLES_SHOWN))
	_fill_circles()


func _close_circles(sound := true) -> void:
	if sound and _circles != null:
		AudioHub.play("ui_back")
	if _circles != null:
		_circles.queue_free()
	_circles = null
	_circles_col = null


func _fill_circles() -> void:
	if _circles_col == null or not is_instance_valid(_circles_col):
		return
	UiBits.clear(_circles_col)
	var list: Array = GameAPI.menu_json().get("circles", [])
	_circles_col.add_child(MenuBits.title(tr("UI_MENU_CIRCLE_TITLE")))
	var row := UiBits.hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var more := list.size() > CIRCLES_SHOWN
	row.add_child(_circle_arrow("<", -1, more and _circles_first > 0, more))
	var chosen: Dictionary = {}
	for i in range(_circles_first, mini(list.size(), _circles_first + CIRCLES_SHOWN)):
		var c: Dictionary = list[i]
		var tile := _circle_tile(c)
		row.add_child(tile)
		if bool(c.get("chosen", false)):
			chosen = c
	row.add_child(_circle_arrow(">", 1, more and _circles_first + CIRCLES_SHOWN < list.size(), more))
	_circles_col.add_child(row)
	if chosen.is_empty():
		for c2: Variant in list:
			if bool((c2 as Dictionary).get("chosen", false)):
				chosen = c2
	_circles_col.add_child(_circle_rule(chosen))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_circles_col.add_child(spacer)
	var btns := UiBits.hbox(24)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	var back := PlaqueButton.make(tr("UI_BACK"), Vector2(260, 64))
	back.pressed.connect(_close_circles)
	var go := PlaqueButton.make(tr("UI_MENU_CIRCLE_START"), Vector2(360, 64), true)
	var nl := MenuBits.find(&"next_life")
	go.disabled = nl.is_empty() or not bool(nl.get("enabled", false))
	go.tooltip_text = MenuBits.why_text(nl)
	go.pressed.connect(func() -> void:
		_close_circles(false)
		_start())
	btns.add_child(back)
	btns.add_child(go)
	_circles_col.add_child(btns)
	go.grab_focus.call_deferred()  # fokus na DESCEND – wybrany kafel zostaje w ramce `blood`


## Strzałka przewijania rzędu medalionów (tylko przy > 3 Kręgach; na brzegu – nieaktywna).
func _circle_arrow(text: String, step: int, enabled: bool, shown: bool) -> Button:
	var b := MenuBits.button(text, &"ButtonMenu", 56)
	b.custom_minimum_size = Vector2(56, MenuBits.BUTTON_H)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	b.modulate.a = 1.0 if shown else 0.0
	b.focus_mode = Control.FOCUS_ALL if shown else Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP if shown else Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(func() -> void:
		_circles_first += step
		_fill_circles())
	return b


## Kafel Kręgu: medalion v3, `CIRCLE n`, Próg w latach. Wybrany – ramka `blood` 4 px; odblokowany – `panel`
## (hover `ash-light`); zablokowany – przygaszony medalion z kłódką, ramka `void-2`, napis `LOCKED`.
func _circle_tile(c: Dictionary) -> Button:
	var n := int(c.get("circle", 0))
	var unlocked := bool(c.get("unlocked", false))
	var chosen := bool(c.get("chosen", false))
	var b := Button.new()
	b.name = "Circle%d" % n
	b.custom_minimum_size = CIRCLE_TILE
	b.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
	var edge := Pal.BLOOD if chosen else (Pal.PANEL if unlocked else Pal.VOID_2)
	for st: StringName in [&"normal", &"pressed", &"disabled"]:
		b.add_theme_stylebox_override(st, _tile_box(Pal.VOID_2 if unlocked else Pal.VOID, edge))
	b.add_theme_stylebox_override(&"hover", _tile_box(Pal.VOID_2, Pal.BLOOD if chosen else Pal.ASH_LIGHT))
	b.add_theme_stylebox_override(&"hover_pressed", _tile_box(Pal.VOID_2, edge))
	b.add_theme_stylebox_override(&"focus", _tile_box(Color(0, 0, 0, 0), Pal.BONE, 3))
	b.tooltip_text = tr("UI_MENU_CIRCLE_LOCKED") if not unlocked else ""
	var col := UiBits.vbox(10)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_top = 20
	col.offset_bottom = -16
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var medal := Control.new()
	medal.custom_minimum_size = CIRCLE_MEDAL_PX
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := MenuBits.art(&"icon_circle", CIRCLE_MEDAL_PX)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		art.modulate = Color(1, 1, 1, CIRCLE_LOCKED_ALPHA)
	medal.add_child(art)
	if not unlocked:
		var lock := MenuBits.art(&"icon_lock_closed", CIRCLE_LOCK_PX)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.position = ((CIRCLE_MEDAL_PX - CIRCLE_LOCK_PX) / 2.0).round()
		medal.add_child(lock)
	col.add_child(medal)
	var name_l := UiBits.label(tr("UI_CIRCLE_FMT").format({"n": CharBits.roman(n)}), &"LabelTitle",
		Pal.BONE if unlocked else Pal.FLESH_DARK)
	name_l.uppercase = true
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_l)
	var sub := tr("UI_MENU_CIRCLE_LOCKED") if not unlocked else \
		tr("UI_CIRCLE_THRESHOLD_FMT").format({"n": _num(c.get("threshold", 0))})
	var sub_l := UiBits.label(sub, &"LabelLabel", Pal.BONE_SHADE if unlocked else Pal.FLESH_DARK)
	sub_l.uppercase = true
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub_l)
	if unlocked:
		b.pressed.connect(func() -> void:
			AudioHub.play("ui_click")
			if chosen:
				return
			var a := MenuBits.find(&"select_circle", {"circle": n})
			if not a.is_empty() and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "select_circle", "params": {"circle": n}}))
	else:
		b.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	return b


func _tile_box(bg: Color, edge: Color, w := 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(w)
	sb.border_color = edge
	return sb


## Zasada wybranego Kręgu (F9): `CIRCLE II · THRESHOLD 120 YEARS`, tekst zasady (rule_key + rule_args), kreski
## Kajdan w % Progu (stage_pcts – ułamki z danych, UI tylko formatuje).
func _circle_rule(c: Dictionary) -> VBoxContainer:
	var box := UiBits.vbox(8)
	if c.is_empty():
		return box
	var head := "%s · %s" % [tr("UI_CIRCLE_FMT").format({"n": CharBits.roman(int(c.get("circle", 1)))}),
		tr("UI_CIRCLE_THRESHOLD_FMT").format({"n": _num(c.get("threshold", 0))})]
	var h := UiBits.label(head, &"LabelTitle", Pal.BONE)
	h.uppercase = true
	box.add_child(h)
	box.add_child(MenuBits.body(CharBits.tr_key(str(c.get("rule_key", "")), c.get("rule_args", {}))))
	var pcts: Array[String] = []
	for p: Variant in c.get("stage_pcts", []):
		pcts.append(_num(float(p) * 100.0))
	if not pcts.is_empty():
		var st := UiBits.label(tr("UI_MENU_CIRCLE_STAGES_FMT").format({"pcts": " · ".join(pcts)}), &"LabelLabel",
			Pal.FLESH)
		st.uppercase = true
		box.add_child(st)
	return box


## Liczba z danych bez „.0” (całkowite jako int).
static func _num(v: Variant) -> String:
	var f := float(v)
	return str(int(roundf(f))) if is_equal_approx(f, roundf(f)) else str(snappedf(f, 0.1))
