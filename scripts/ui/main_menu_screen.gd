# Ekran startowy (Z16, D211; plan przeglądu §2, spec docs/grafika/ekrany/menu.md §3). Na ekranie tylko tytuł
# i przyciski-tabliczki (PlaqueButton, Z15) na środku, jeden pod drugim:
#   CONTINUE (`continue_run`; tylko gdy jest zapis – dwie linie: CONTINUE + `LIFE 7 · Watchmaker · 12:40`
#            z nagłówka zapisu w `preview` akcji, bez portretu i bez słowa „sand”),
#   NEW LIFE (`next_life`; bez zapisu pierwszy i wyróżniony; przy zapisie – okno ABANDON; dalej zawsze wybór postaci
#            i teczki Kręgów – 21.12.2026, okno wyboru Kręgu usunięte),
#   STAFF FILE (`open_scar_tree`; runda 2 – decyzja autora 14.11, menu ma 5 tabliczek), SETTINGS
#   (`show_screen settings`), QUIT (`quit`).
# Wygląd: tło MenuBackdrop (biuro firmy), tytuł = ZNAK FIRMOWY „UNDEVIL INC.” (MenuTitle), czerwony tusz bez tła,
# NABITY na ekran. Przyciski (22.12.2026) – cztery warianty do wyboru autora (`btn_style`): 1 kamienna tabliczka jak
# kamienie klas (domyślny), 2 ta sama z gotykiem (MenuStoneButton), 3 sam napis (MenuTextButton), 4 kwitek UNDEVIL
# (MenuSlipButton). Żelazne tabliczki PlaqueButton zostają w oknie ABANDON i na innych ekranach.
# Odłożone, nieużywane: siedziba firmy (MenuBackdropHq).
# Start gry: LEAD_S ciemnego biura z sygnałem startu (`sfx_start`, 23.12.2026), potem znak spada i uderza (wstrząs
# kadru, dźwięk `MenuTitle.sfx_hit`) i kolejno wsuwają się przyciski – od lotu znaku INTRO_S ≤ 1,5 s; muzyka menu
# wchodzi dopiero po wejściu (AudioHub.hold_music). Klik,
# klawisz lub pad pomija (to wejście nie naciska przycisku). Tylko raz na uruchomienie gry: powrót do menu
# z życia / Drzewa / Ustawień – wszystko od razu na miejscu. „Ogranicz ruch” – jak powrót.
# Usunięte (D211): PEGI, numer buildu (dół Ustawień), CREDITS (zakładka Ustawień + napisy końcowe), podtytuł.
class_name MainMenuScreen
extends Control

## Znak: środek (px ekranu 1920×1080) – nad kolumną tabliczek.
const TITLE_AT := Vector2(960, 236)
## Kolumna przycisków: środek ekranu, wyśrodkowana w pionie na BTN_MID; rozmiar daje przycisk (`item_size`).
const BTN_COL_W := 640
const BTN_GAP := 14
const BTN_TOP := 404
const BTN_MID := 665
## Start gry: chwila pierwszego przycisku, odstęp kolejnych, czas i droga wsunięcia, całość (s / px).
const BTN_AT := 0.78
const BTN_STEP := 0.08
const BTN_IN := 0.22
const BTN_DROP := 26.0
const INTRO_S := 1.4
## Ciemny kadr przed lotem znaku (s) – tyle gra sygnał startu, zanim spadnie stempel (plik: stempel w LEAD_S + 0,30).
const LEAD_S := 1.9

## Wariant przycisków: 1 kamień, 2 kamień + gotyk, 3 sam napis, 4 kwitek.
static var btn_style := 3  # wybór autora 22.12.2026: sam napis + bordowa linia pod najechaną pozycją
## Sygnał startu gry (data/audio.json; warianty `menu_start`, `menu_start_2`).
static var sfx_start := "menu_start"
static var skip_intro := false  # logo nabite już w tym uruchomieniu gry

var _backdrop: MenuBackdrop
var _logo: MenuTitle
var _intro := false
var _title: Control
var _buttons: VBoxContainer
var _glow: Control  # poświaty pod całą kolumną
var _confirm: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bd := MenuBackdrop.new()
	bd.name = "Backdrop"
	add_child(bd)
	_backdrop = bd
	_build_title()
	_glow = Control.new()
	_glow.name = "Glow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_buttons = UiBits.vbox(BTN_GAP)
	_buttons.name = "Buttons"
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.position = Vector2(960 - BTN_COL_W / 2.0, BTN_TOP)
	_buttons.size = Vector2(BTN_COL_W, (BTN_MID - BTN_TOP) * 2)
	add_child(_buttons)
	_rebuild()
	for s: Signal in [EventBus.run_cleared, EventBus.run_saved]:
		s.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	EventBus.settings_changed.connect(_on_settings)
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()


func _on_settings(p: Dictionary) -> void:
	if str(p.get("key", "")) == "reduce_motion":
		_rebuild.call_deferred()


# --- tytuł ----------------------------------------------------------------------------------------------------------

func _build_title() -> void:
	_title = Control.new()
	_title.name = "Title"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size = Vector2(1920, 420)
	add_child(_title)
	_logo = MenuTitle.new()
	_logo.name = "MenuTitle"
	_logo.position = TITLE_AT
	_title.add_child(_logo)
	if skip_intro or Settings.reduce_motion:
		skip_intro = true
		return
	skip_intro = true
	_intro = true
	_logo.stamp(LEAD_S)
	AudioHub.play(sfx_start)
	AudioHub.hold_music(true)


## Start gry: wstrząs kadru z MenuTitle i kolejne wejścia przycisków (przezroczystość + zjazd BTN_DROP).
func _process(_delta: float) -> void:
	_glow.queue_redraw()
	if not _intro:
		return
	var t := _logo.time()
	if t >= INTRO_S or Settings.reduce_motion:
		_end_intro()
		return
	var hit := t - MenuTitle.HIT_AT
	_backdrop.kick(_logo.shake, 1.0 + ReelWinFxKit.punch(hit, 0.0, 0.03, 0.09))
	_logo.position = TITLE_AT + _logo.shake * 0.35
	_backdrop.modulate = Color.WHITE.lerp(Pal.VOID_DEEP, 0.55 * (1.0 - ReelWinFxKit.seg(hit, 0.0, 0.05)))
	_place_buttons(t)


func _place_buttons(t: float) -> void:
	var i := 0
	for c: Node in _buttons.get_children():
		if c.is_queued_for_deletion():
			continue
		var p := 1.0 if not _intro else ReelWinFxKit.out_cubic((t - BTN_AT - BTN_STEP * i) / BTN_IN)
		var b := c as Control
		b.modulate.a = p
		RenderingServer.canvas_item_set_transform(b.get_canvas_item(),
			b.get_transform().translated(Vector2(0, -BTN_DROP * (1.0 - p))))
		i += 1


## Koniec albo pominięcie startu: wszystko na miejscu.
func _end_intro() -> void:
	_intro = false
	AudioHub.hold_music(false)
	if _logo.time() < MenuTitle.HIT_AT:
		AudioHub.stop(sfx_start)  # pominięte przed uderzeniem: sygnał milknie, stempel gra od razu
	if _logo.playing():
		_logo.place()
	_backdrop.kick(Vector2.ZERO, 1.0)
	_backdrop.modulate = Color.WHITE
	_logo.position = TITLE_AT
	_place_buttons(INTRO_S)


func _input(event: InputEvent) -> void:
	if MenuItemButton.track_device(event, not _intro and _confirm == null):
		get_viewport().set_input_as_handled()
		return
	if not _intro or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		_end_intro()
		get_viewport().set_input_as_handled()


# --- przyciski -----------------------------------------------------------------------------------------------------

func _button(caption: String, is_primary := false, sub_line := "") -> MenuItemButton:
	var b: MenuItemButton
	match btn_style:
		3:
			b = MenuTextButton.new()
		4:
			b = MenuSlipButton.new()
		_:
			var st := MenuStoneButton.new()
			st.gothic = btn_style == 2
			b = st
	b.index = _buttons.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()
	b.text = caption
	b.sub = sub_line
	b.primary = is_primary
	return b


func _draw_glow() -> void:
	for c: Node in _buttons.get_children():
		var b := c as MenuItemButton
		if b != null and b.visible and not b.is_queued_for_deletion():
			b.paint_glow(_glow, _buttons.position + b.position, b.modulate.a)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	UiBits.clear(_buttons)
	var cont_a := MenuBits.find(&"continue_run")
	var has_run := not cont_a.is_empty() and bool(cont_a.get("enabled", false))
	if has_run:
		var cont := _button(tr("UI_MENU_CONTINUE"), true, save_line(cont_a.get("preview", {})))
		cont.name = "Continue"
		cont.pressed.connect(func() -> void:
			var a := MenuBits.find(&"continue_run")
			if not a.is_empty() and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "continue_run", "params": a.get("params", {})}))
		_buttons.add_child(cont)
	var begin := _button(tr("UI_MENU_NEW_LIFE"), not has_run)
	begin.name = "NewLife"
	var nl := MenuBits.find(&"next_life")
	begin.disabled = nl.is_empty() or not bool(nl.get("enabled", false))
	begin.tooltip_text = MenuBits.why_text(nl)
	begin.pressed.connect(_on_begin)
	_buttons.add_child(begin)
	# runda 2 (decyzja autora 14.11, zmienia Z16/D211): wraca wejście na Drzewo Blizn – `open_scar_tree`; przy
	# zapisanym życiu Drzewo działa w podglądzie (`LIFE IN PROGRESS` w tooltipie), `< MENU` wraca tutaj.
	var tree_a := MenuBits.find(&"open_scar_tree")
	var tree_b := _button(tr("UI_MENU_SCAR_TREE"))
	tree_b.name = "ScarTree"
	tree_b.visible = not tree_a.is_empty()
	tree_b.disabled = tree_a.is_empty() or not bool(tree_a.get("enabled", false))
	tree_b.tooltip_text = MenuBits.why_text(tree_a)
	tree_b.pressed.connect(func() -> void:
		var a := MenuBits.find(&"open_scar_tree")
		if not a.is_empty() and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "open_scar_tree", "params": a.get("params", {})}))
	_buttons.add_child(tree_b)
	var st := _button(tr("UI_MENU_SETTINGS"))
	st.name = "Settings"
	st.pressed.connect(func() -> void: get_tree().call_group(&"main", &"show_screen", &"settings"))
	_buttons.add_child(st)
	var q := _button(tr("UI_MENU_QUIT"))
	q.name = "Quit"
	q.pressed.connect(func() -> void:
		var a := MenuBits.find(&"quit")
		if not a.is_empty() and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "quit", "params": a.get("params", {})}))
	_buttons.add_child(q)
	for c: Node in _buttons.get_children():
		(c as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if _intro:
		_place_buttons(_logo.time())
	(_buttons.get_child(0) as Control).grab_focus.call_deferred()


## Druga linia CONTINUE z nagłówka zapisu (Save.run_info przez `preview` akcji `continue_run`):
## `LIFE 7 · Watchmaker · 12:40` – życie, postać, czas (m:ss, bez słowa „sand”). UI tylko formatuje.
static func save_line(info: Dictionary) -> String:
	if info.is_empty():
		return ""
	var parts: Array[String] = [TranslationServer.translate("UI_LIFE_FMT").format({"n": int(info.get("life", 0))})]
	var cd := CharacterSystem.def_of(StringName(str(info.get("character", ""))))
	if cd != null:
		parts.append(TranslationServer.translate(cd.name_key))
	parts.append(MenuBits.mmss(float(info.get("sand_s", 0.0))))
	return " · ".join(parts)


## Opis zapisanego życia w oknie ABANDON (ta sama linia co pod CONTINUE).
func _run_line() -> String:
	return save_line(MenuBits.find(&"continue_run").get("preview", {}))


## Start: przy zapisanym życiu najpierw ABANDON (porzucenie bez rozliczenia), inaczej od razu `next_life`.
func _on_begin() -> void:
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
