# Menu główne HD (M12; 03_ekrany §16 w HD, spec docs/grafika/ekrany/menu.md). v3 (09.11.2026, render
# Menu/screens/m12-menu.png): lewa kolumna – logo v3 144×144 + „BORROWED / TIME” (LabelTimer 64 w dwóch wierszach),
# kreska `blood` 468 px pod nagłówkiem, podtytuł, przyciski z akcji GameAPI (stan `menu`): CONTINUE
# (`continue_run`, podgląd zapisu pod spodem),
# BEGIN (`next_life`; przy zapisanym życiu – okno ABANDON, bo to porzucenie bez rozliczenia – ROBOCZE Q-224 b),
# SCAR TREE (`open_scar_tree`),
# SETTINGS / CREDITS (ekrany pomocnicze przez grupę `main`), QUIT (`quit`). Prawa część (x 960…1920): ilustracja
# v3 `menu_cellar` 1152×1080 (wyśrodkowana, przycięta), Zawoalowany `menu_demon_full` i klepsydra `menu_hourglass`
# – filtr liniowy. Krew jest w ilustracji (rynny, zacieki) – krew ograniczona: `menu_cellar_reduced` (G8).
# Animator: `menu_hourglass_idle` – taśma v3 klepsydry (A3, błysk szkła); `menu_bulb_flicker` odpięty (v3 nie ma
# żarówek w menu). Tło bez krwi: `menu_cellar_reduced` (G8).
# E7 (D177, 09.11.2026): wybór Kręgu zamiast zakładek – BEGIN przy > 1 odblokowanym Kręgu otwiera okno
# CHOOSE YOUR CIRCLE: 3 medaliony v3 (`icon_circle`, liniowo) z `menu.circles` [{circle, unlocked, chosen,
# threshold, stage_pcts, rule_key, rule_args}], zablokowane przygaszone z kłódką (`icon_lock_closed`), strzałki
# przy > 3 Kręgach; klik = `select_circle {circle}`, pod rzędem zasada wybranego Kręgu, Próg i kreski Kajdan
# (F9); DESCEND = start (`next_life` bez circle; przy zapisanym życiu najpierw ABANDON).
class_name MainMenuScreen
extends Control

const LEFT_X := 120
const TOP_Y := 120
const ART_X := 960
## v3 render m12-menu: rozmiary ilustracji na ekranie (px 1920×1080) i pozycje względem x 960.
const LOGO_PX := Vector2(144, 144)
const CELLAR_PX := Vector2(1152, 1080)
const DEMON_RECT := Rect2(290, 200, 500, 800)
const HOURGLASS_RECT := Rect2(655, 575, 180, 270)

## E7: wybór Kręgu – kafel medalionu (px ekranu), medalion, liczba widocznych Kręgów (D177).
const CIRCLE_TILE := Vector2(240, 300)
const CIRCLE_MEDAL_PX := Vector2(168, 168)
const CIRCLE_LOCK_PX := Vector2(56, 64)
const CIRCLES_SHOWN := 3
const CIRCLE_LOCKED_ALPHA := 0.35

var _left: VBoxContainer
var _confirm: Control = null
var _circles: Control = null
var _circles_col: VBoxContainer = null
var _circles_first := 0  # indeks pierwszego widocznego Kręgu w menu.circles


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.backdrop(self)
	_build_art()
	_left = UiBits.vbox(0)
	_left.position = Vector2(LEFT_X, TOP_Y)
	_left.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_left)
	_rebuild()
	for s: Signal in [EventBus.run_cleared, EventBus.circle_selected, EventBus.tutorial_reset, EventBus.run_saved]:
		s.connect(func(_p: Dictionary) -> void: _rebuild.call_deferred())
	EventBus.circle_selected.connect(func(_p: Dictionary) -> void: _fill_circles.call_deferred())
	EventBus.settings_changed.connect(_on_settings)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild.call_deferred()
		_fill_circles.call_deferred()


func _on_settings(p: Dictionary) -> void:
	if str(p.get("key", "")) in ["circle", "tutorial_skip"]:
		_rebuild.call_deferred()


# --- lewa kolumna ---------------------------------------------------------------------------------------------

func _rebuild() -> void:
	if not is_inside_tree():
		return
	UiBits.clear(_left)
	var menu: Dictionary = GameAPI.menu_json()
	var head := UiBits.hbox(32)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(MenuBits.art(&"logo_mark", LOGO_PX))
	var t := UiBits.label("BORROWED\nTIME", &"LabelTimer", Pal.BONE)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(t)
	_left.add_child(head)
	_gap(_left, 18)
	var bar := ColorRect.new()
	bar.color = Pal.BLOOD
	bar.custom_minimum_size = Vector2(MenuBits.BUTTON_W, 6)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(bar)
	_gap(_left, 22)
	var sub := UiBits.label(tr("UI_MENU_TAGLINE"), &"LabelBody", Pal.FLESH)
	_left.add_child(sub)
	_gap(_left, 28)
	var buttons := UiBits.vbox(12)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_left.add_child(buttons)
	var has_run := bool(menu.get("has_run", false))
	var cont := MenuBits.action_button(&"continue_run", "UI_MENU_CONTINUE",
		&"ButtonPrimary" if has_run else &"ButtonMenu")
	buttons.add_child(cont)
	if has_run:
		var info := UiBits.label(_run_line(menu.get("run", {})), &"LabelLabel", Pal.BONE_SHADE)
		info.uppercase = true
		buttons.add_child(info)
	var begin := MenuBits.button(tr("UI_MENU_BEGIN"), &"ButtonMenu" if has_run else &"ButtonPrimary")
	MenuBits.sync(begin, MenuBits.find(&"next_life"))
	begin.pressed.connect(_on_begin)
	buttons.add_child(begin)
	buttons.add_child(MenuBits.action_button(&"open_scar_tree", "UI_MENU_SCAR_TREE"))
	var st := MenuBits.button(tr("UI_MENU_SETTINGS"))
	st.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
		get_tree().call_group(&"main", &"show_screen", &"settings"))
	buttons.add_child(st)
	var cr := MenuBits.button(tr("UI_MENU_CREDITS"))
	cr.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
		get_tree().call_group(&"main", &"show_screen", &"credits"))
	buttons.add_child(cr)
	buttons.add_child(MenuBits.action_button(&"quit", "UI_MENU_QUIT"))
	_gap(_left, 56)
	var foot := UiBits.label(tr("UI_MENU_FOOTER"), &"LabelLabel", Pal.FLESH)
	foot.uppercase = true
	foot.name = "Footer"
	_left.add_child(foot)
	(cont if has_run else begin).grab_focus.call_deferred()


func _gap(box: Container, h: int) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(g)


## `LIFE 15 · THE CONDEMNED · CIRCLE II · 3:20` – z nagłówka zapisu (Save.run_info).
func _run_line(info: Dictionary) -> String:
	var parts: Array[String] = [tr("UI_LIFE_FMT").format({"n": int(info.get("life", 0))})]
	var cd := CharacterSystem.def_of(StringName(str(info.get("character", ""))))
	if cd != null:
		parts.append(tr(cd.name_key))
	parts.append(tr("UI_CIRCLE_FMT").format({"n": CharBits.roman(int(info.get("circle", 1)))}))
	parts.append(MenuBits.mmss(float(info.get("sand_s", 0.0))))
	return " · ".join(parts)


func _on_begin() -> void:
	AudioHub.play("ui_click")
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


## Okno potwierdzenia: BEGIN przy zapisanym życiu = porzucenie bez rozliczenia (ROBOCZE, Q-224 b).
func _show_confirm() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm)
	MenuBits.dim(_confirm)
	var col := MenuBits.window(_confirm, 760, 28, 824)
	MenuBits.window_frame(col, Pal.BLOOD)
	col.add_child(MenuBits.title(tr("UI_MENU_ABANDON_TITLE"), true))
	col.add_child(MenuBits.body(tr("UI_MENU_ABANDON_BODY").format(
		{"life": _run_line(GameAPI.menu_json().get("run", {}))})))
	var row := UiBits.hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var keep := MenuBits.button(tr("UI_MENU_ABANDON_KEEP"), &"ButtonPrimary", 220)
	keep.pressed.connect(_close_confirm)
	var go := MenuBits.button(tr("UI_MENU_ABANDON_GO"), &"ButtonWarn", 260)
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
	var back := MenuBits.button(tr("UI_BACK"), &"ButtonMenu", 260)
	back.pressed.connect(_close_circles)
	var go := MenuBits.button(tr("UI_MENU_CIRCLE_START"), &"ButtonPrimary", 360)
	MenuBits.sync(go, MenuBits.find(&"next_life"))
	go.pressed.connect(func() -> void:
		AudioHub.play("ui_click")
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
		AudioHub.play("ui_click")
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


# --- prawa część: ilustracja piwnicy v3 -------------------------------------------------------------------------

func _build_art() -> void:
	var art := Control.new()
	art.name = "Art"
	art.clip_contents = true
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.anchor_left = 0.0
	art.anchor_right = 1.0
	art.anchor_bottom = 1.0
	art.offset_left = ART_X
	add_child(art)
	var fill := ColorRect.new()
	fill.color = Pal.VOID
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(fill)
	var bg := MenuBits.art(UiAssets.blood_variant(&"menu_cellar"), CELLAR_PX)  # G8: `_reduced` bez krwi
	bg.name = "Cellar"
	bg.position = Vector2((1920 - ART_X - CELLAR_PX.x) / 2.0, 0)
	art.add_child(bg)
	var demon := MenuBits.art(&"menu_demon_full", DEMON_RECT.size)
	demon.name = "Demon"
	demon.position = DEMON_RECT.position
	art.add_child(demon)
	var hg := MenuBits.art(&"menu_hourglass", HOURGLASS_RECT.size)
	hg.name = "Hourglass"
	hg.position = HOURGLASS_RECT.position
	art.add_child(hg)
	# A3: taśma v3 `menu_hourglass_idle` (kadr 112×168 = statyka, klatka 0 = `menu_hourglass`); reduce_motion → kl. 0
	if UiAssets.sprite_frames(&"menu_hourglass_idle") != null:
		var hg_anim := UiAnim.new(hg)
		hg.add_child(hg_anim)
		UiAssets.show_in(hg, hg_anim, &"menu_hourglass_idle", HOURGLASS_RECT.size)
		hg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
