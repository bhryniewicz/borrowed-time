# Wybór postaci (ScreenCharacterSelect, 03_ekrany §10, makieta ScreenCharacterSelect.html systemu; spec
# docs/grafika/ekrany/character_select.md; H1–H4, D13, D22b). Między życiami, bez demona i bez piasku.
# Tło pełnoekranowe = tło zaznaczonej postaci ×3 przyciemnione ditherem `void` (zablokowana: `bg_char_locked`);
# podmiana tekstury natychmiast (wszystkie tła wczytane przy otwarciu – bez mignięcia). Górny pasek
# `CHOOSE YOUR CHARACTER` (+ kwestia samouczka FIRST_CHARACTER_SELECT jako tekst – demona tu nie ma) i żetony
# LIFE / SCARS / BEST YEARS. Okno 1260×884: wycinek tła, postać ×3 na podeście (zablokowana – sylwetka),
# `CHARACTER n / 5`, `NEW`, strzałki Q / E. Prawy panel 520×884 (CharacterSidePanel): odblokowana – nazwa 40,
# motto, tagi (styl, Maszyna startowa), BoonCard ×2, `BEGIN`; zablokowana – `???`, podpowiedź, warunki
# (UnlockGoalRow, `UNLOCK · ANY ONE OF` przy mode any i ≥ 2 celach), nieaktywny `LOCKED`. Pas `FREE SPACE · TBD`
# z makiety usunięty (D13 – Pakt na osobnym ekranie). Pod oknem miniatury i podpowiedzi klawiszy.
# Sterowanie: ← → / Q E w kółko, klik w miniaturę, Enter = BEGIN. UI tylko czyta snapshot i woła
# `begin_life {character}` (enabled / why_disabled z available_actions).
class_name CharacterSelectScreen
extends Control

const BAR := Rect2(80, 24, 1816, 80)
const WIN := Rect2(80, 124, 1260, 884)
const SCENE := Rect2(8, 8, 1236, 860)  # w oknie
const SIDE := Rect2(1376, 124, 520, 884)
const DOCK_Y := 1024

var args: Dictionary = {}
var _chars: Array = []
var _sel := 0
var _snap: Dictionary = {}
var _bg: TextureRect
var _win_bg: TextureRect
var _portrait: TextureRect
var _plinth: PanelContainer
var _count: Label
var _new: PanelContainer
var _side: PanelContainer
var _thumbs: HBoxContainer
var _tut: Label


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	_chars = CharBits.characters(_snap)
	var flow: Dictionary = _snap.get("start_flow", {})
	_sel = CharBits.find(_chars, str(args.get("selected", flow.get("selected", ""))))
	var back := ColorRect.new()
	back.color = Pal.VOID
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_bg = _bg_rect()
	_bg.position = Vector2.ZERO
	add_child(_bg)
	add_child(CharBits.dither(Rect2(0, 0, 1920, 1080)))
	_build_bar()
	_build_window()
	_side = UiBits.panel(&"PanelCharSide")
	_side.position = SIDE.position
	_side.size = SIDE.size
	_side.custom_minimum_size = SIDE.size
	_side.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_side)
	_build_dock()
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply())
	_apply()


func _bg_rect() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = Vector2(1920, 1080)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _build_bar() -> void:
	var bar := UiBits.panel(&"PanelContainer")
	bar.position = BAR.position
	bar.size = BAR.size
	bar.custom_minimum_size = BAR.size
	add_child(bar)
	var row := UiBits.hbox(24)
	bar.add_child(row)
	row.add_child(UiBits.label(tr("UI_CHOOSE_CHARACTER"), &"LabelPlaque", Pal.BONE))
	_tut = UiBits.label("", &"LabelBody", Pal.BONE_SHADE)
	_tut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tut.clip_text = true
	_tut.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_tut)
	var meta: Dictionary = _snap.get("meta", {})
	row.add_child(CharBits.chip(tr("UI_LIFE_FMT").format({"n": int(meta.get("lives_played", 0)) + 1}),
		&"ui_hourglass_small", 3))
	row.add_child(CharBits.chip(str(int(meta.get("scars", 0))), &"icon_scar", 3))
	row.add_child(CharBits.chip(tr("UI_BEST_YEARS_FMT").format({"n": int(floor(float(meta.get("best_years", 0))))}),
		&"icon_years", 2))


func _build_window() -> void:
	var win := UiBits.panel(&"PanelCharWin")
	win.position = WIN.position
	win.size = WIN.size
	win.custom_minimum_size = WIN.size
	add_child(win)
	var scene := Control.new()
	scene.position = WIN.position + SCENE.position
	scene.size = SCENE.size
	scene.clip_contents = true
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scene)
	_win_bg = _bg_rect()
	_win_bg.position = Vector2(-346, -96)  # wycinek tła jak w makiecie
	scene.add_child(_win_bg)
	_plinth = UiBits.panel(&"PanelPlinth")
	_plinth.size = Vector2(300, 22)
	_plinth.custom_minimum_size = _plinth.size
	_plinth.position = Vector2(roundf((SCENE.size.x - 300) / 2), SCENE.size.y - 60 - 22)
	scene.add_child(_plinth)
	_portrait = UiAssets.sprite(&"char_condemned", 3)
	scene.add_child(_portrait)
	var cnt := UiBits.panel(&"PanelCount")
	cnt.position = Vector2(24, 22)
	_count = UiBits.label("", &"LabelLabel", Pal.FLESH)
	cnt.add_child(_count)
	scene.add_child(cnt)
	_new = UiBits.panel(&"PanelBadgeBone")
	_new.add_child(UiBits.label(tr("UI_NEW"), &"LabelDark"))
	scene.add_child(_new)
	scene.add_child(_arrow(true, Vector2(28, 360)))
	scene.add_child(_arrow(false, Vector2(SCENE.size.x - 28 - 84, 360)))


func _arrow(left: bool, pos: Vector2) -> Control:
	var a := UiBits.panel(&"PanelArrow")
	a.position = pos
	a.size = Vector2(84, 140)
	a.custom_minimum_size = a.size
	a.mouse_filter = Control.MOUSE_FILTER_STOP
	a.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var col := UiBits.vbox(10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := UiBits.icon(&"icon_select_arrow_left" if left else &"icon_select_arrow_right", 4)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ic)
	var k := UiBits.label("Q" if left else "E", &"LabelLabel", Pal.FLESH)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(k)
	a.add_child(col)
	a.mouse_entered.connect(func() -> void: a.theme_type_variation = &"PanelArrowHover")
	a.mouse_exited.connect(func() -> void: a.theme_type_variation = &"PanelArrow")
	a.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_step(-1 if left else 1))
	return a


func _build_dock() -> void:
	_thumbs = UiBits.hbox(10)
	_thumbs.position = Vector2(WIN.position.x, DOCK_Y)
	add_child(_thumbs)
	var keys := CharBits.key_hints([[["Q", "E"], tr("UI_KEY_CHOOSE")], [[tr("UI_KEY_ENTER")], tr("UI_KEY_BEGIN")]],
		Pal.BONE_SHADE, Pal.FLESH)
	add_child(keys)
	CharBits.pin(keys, Vector2(1, 0), Vector2(-24, DOCK_Y + 10))


func _on_tutorial(p: Dictionary) -> void:
	if str(p.get("flag", "")) == "FIRST_CHARACTER_SELECT":
		_tut.text = tr(str(p.get("key", "")))


func _step(d: int) -> void:
	if _chars.is_empty():
		return
	_sel = (_sel + d + _chars.size()) % _chars.size()
	_apply()


func _cur() -> Dictionary:
	return _chars[_sel] if _sel < _chars.size() else {}


func _apply() -> void:
	var c := _cur()
	var unlocked := bool(c.get("unlocked", false))
	var bg_id := UiAssets.blood_variant(StringName(str(c.get("background_id", "")))) if unlocked else &"bg_char_locked"
	var tex := UiAssets.texture(bg_id, Vector2i(640, 360))
	_bg.texture = tex
	_win_bg.texture = tex
	var pid := UiAssets.blood_variant(StringName(str(c.get("portrait_id", "")))) if unlocked \
		else StringName(str(c.get("silhouette_id", "")))
	UiAssets.set_sprite(_portrait, pid, 3)
	_portrait.position = Vector2(roundf((SCENE.size.x - _portrait.size.x) / 2),
		_plinth.position.y + 20 - _portrait.size.y)
	_count.text = tr("UI_CHARACTER_FMT").format({"n": _sel + 1, "max": _chars.size()})
	_new.visible = unlocked and bool(c.get("new", false))
	_new.reset_size()
	_new.position = Vector2(SCENE.size.x - 24 - _new.size.x, 22)
	_build_side(c)
	_build_thumbs()


func _build_side(c: Dictionary) -> void:
	UiBits.clear(_side)
	var unlocked := bool(c.get("unlocked", false))
	var col := UiBits.vbox(0)
	_side.add_child(col)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override(&"margin_left", 18)
	m.add_theme_constant_override(&"margin_right", 18)
	m.add_theme_constant_override(&"margin_top", 18)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(m)
	var body := UiBits.vbox(16)
	m.add_child(body)
	if unlocked:
		body.add_child(UiBits.label(tr("UI_CHARACTER"), &"LabelLabel", Pal.FLESH))
		var nm := CharBits.big_label(tr(str(c.get("name_key", ""))), 40, Pal.BONE, 470.0, 32)
		CharBits.text_shadow(nm, Pal.SCAB, 4)
		body.add_child(nm)
		body.add_child(_wrap(tr(str(c.get("motto_key", ""))), Pal.BONE_SHADE))
		var tags := HFlowContainer.new()
		tags.add_theme_constant_override(&"h_separation", 8)
		tags.add_theme_constant_override(&"v_separation", 8)
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mdef := DB.machine(StringName(str(c.get("start_machine", ""))))
		var fam := StringName(str(mdef.get("family"))) if mdef != null else &"trial"
		tags.add_child(_tag(tr(str(c.get("style_key", ""))), CharBits.dot(Pal.FAMILY_FRAME.get(fam, Pal.FLESH))))
		if mdef != null:
			tags.add_child(_tag(tr(str(mdef.get("name_key")))))
		body.add_child(tags)
		body.add_child(BoonCard.make("boon", StringName(str(c.get("boon_icon", ""))),
			CharBits.tr_key(str(c.get("boon_key", "")), c.get("boon_args", {}))))
		body.add_child(BoonCard.make("bane", StringName(str(c.get("bane_icon", ""))),
			CharBits.tr_key(str(c.get("bane_key", "")), c.get("bane_args", {}))))
	else:
		body.add_child(UiBits.label(tr("UI_LOCKED_CHARACTER"), &"LabelLabel", Pal.FLESH))
		body.add_child(CharBits.big_label("???", 40, Pal.BONE))
		var hint := str(c.get("locked_hint_key", ""))
		body.add_child(_wrap(tr(hint) if hint != "" else tr("UI_LOCKED_DESC"), Pal.BONE_SHADE))
		var goals: Array = c.get("goals", [])
		var any := str(c.get("mode", "")) == "any" and goals.size() >= 2
		body.add_child(UiBits.label(tr("UI_ANY_ONE_OF") if any else tr("UI_UNLOCK"), &"LabelLabel", Pal.FLESH))
		for g: Dictionary in goals:
			body.add_child(UnlockGoalRow.make(CharBits.goal_view(g)))
	col.add_child(_foot(c, unlocked))


func _tag(text: String, lead: Control = null) -> PanelContainer:
	var p := UiBits.panel(&"PanelChipPanel")
	p.custom_minimum_size = Vector2(0, 34)
	var r := UiBits.hbox(8)
	if lead != null:
		r.add_child(lead)
	r.add_child(UiBits.label(text, &"LabelLabel", Pal.BONE))
	p.add_child(r)
	return p


func _wrap(t: String, c: Color) -> Label:
	var l := UiBits.label(t, &"LabelBody", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(440, 0)
	return l


## Stopka panelu: ink 4 u góry, tło void, podpis i przycisk BEGIN / LOCKED (stan z available_actions).
func _foot(c: Dictionary, unlocked: bool) -> Control:
	var wrap := UiBits.vbox(0)
	var edge := ColorRect.new()
	edge.color = Pal.INK
	edge.custom_minimum_size = Vector2(0, 4)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(edge)
	var bgp := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.VOID
	sb.anti_aliasing = false
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 22
	bgp.add_theme_stylebox_override(&"panel", sb)
	wrap.add_child(bgp)
	var col := UiBits.vbox(10)
	bgp.add_child(col)
	var meta: Dictionary = _snap.get("meta", {})
	var cap := UiBits.label(tr("UI_STARTS_LIFE_FMT").format({"n": int(meta.get("lives_played", 0)) + 1}) if unlocked
		else tr("UI_MEET_CONDITION"), &"LabelLabel", Pal.FLESH)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cap)
	var b := Button.new()
	b.theme_type_variation = &"ButtonPrimary" if unlocked else &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 72)
	b.text = tr("UI_BEGIN") if unlocked else tr("UI_LOCKED")
	var a := CharBits.action(&"begin_life", "character", str(c.get("id", "")))
	b.disabled = not bool(a.get("enabled", false))
	if b.disabled and a.has("why_disabled"):
		b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "")).to_upper())
	b.pressed.connect(_begin)
	col.add_child(b)
	return wrap


func _build_thumbs() -> void:
	UiBits.clear(_thumbs)
	for i in _chars.size():
		var c: Dictionary = _chars[i]
		var t := UiBits.panel(&"PanelThumbOn" if i == _sel else &"PanelSlotDark")
		t.custom_minimum_size = Vector2(48, 48)
		t.mouse_filter = Control.MOUSE_FILTER_STOP
		t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tid := str(c.get("thumb_id", ""))
		var art := UiBits.icon(StringName(tid if bool(c.get("unlocked", false)) else tid + "_locked"), 1)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.add_child(art)
		t.gui_input.connect(func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_sel = i
				_apply())
		_thumbs.add_child(t)


func _begin() -> void:
	var c := _cur()
	var a := CharBits.action(&"begin_life", "character", str(c.get("id", "")))
	if bool(a.get("enabled", false)):
		GameAPI.decide({"id": "begin_life", "params": {"character": str(c.get("id", ""))}})


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_LEFT, KEY_Q:
			_step(-1)
		KEY_RIGHT, KEY_E:
			_step(1)
		KEY_ENTER, KEY_KP_ENTER:
			_begin()
		KEY_ESCAPE:
			pass  # Esc = menu (M12); router nie zdejmuje ekranu bez akcji logiki
		_:
			return
	get_viewport().set_input_as_handled()
