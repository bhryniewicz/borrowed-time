# Wybór postaci (ScreenCharacterSelect, 03_ekrany §10; spec docs/grafika/ekrany/character_select.md; H1–H4, D13,
# D22b). E4 (v3 1:1, D180, 09.11.2026) wg wzorca `Screens/full/charselect` / `Characters/screens/m11-select`:
# tytuł 64 u góry z lewej + żeton `n OF 5 UNLOCKED · k LOCKED`; żetony LIFE / SCARS / YEARS `best / Próg` z prawej;
# okno 1232×762 (wycinek tła postaci, postać v3 na podeście, `CHARACTER n / 5`, `NEW`, strzałki Q / E); roster
# miniatur 112×110 z podpisami pod oknem + panel `ROSTER x / 5 UNLOCKED`; prawy panel 582×674: `CHARACTER`, nazwa 48,
# motto, tagi, BoonCard ×2 (pasek akcentu), `STARTS WITH` z ikoną Maszyny startowej (snapshot `start_machine`) i stylem;
# pod nim ramka `STARTS LIFE n` + `BEGIN`. Pas `FREE SPACE · TBD` z wzorca pominięty (D13 – Pakt osobno).
# Sterowanie: ← → / Q E w kółko, klik w miniaturę, Enter = BEGIN. UI tylko czyta snapshot i woła
# `begin_life {character}` (enabled / why_disabled z available_actions).
class_name CharacterSelectScreen
extends Control

const TITLE_POS := Vector2(36, 22)
const COUNT_POS := Vector2(34, 104)
const WIN := Rect2(34, 154, 1232, 762)
const SIDE := Rect2(1304, 154, 582, 674)
const BEGIN_BOX := Rect2(1304, 850, 582, 136)
const ROSTER_Y := 946
const THUMB := Vector2(112, 112)
const THUMB_STEP := 132
const ROSTER_PANEL := Rect2(724, 948, 542, 110)
## v3 (G3): postać 256×400 w kadrze 448×700 (×1,75, filtr liniowy).
const PORTRAIT_BOX := Vector2(448, 700)
const PLINTH_Y := 676  # w oknie
const BG_DIM := 0.78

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
var _begin_box: PanelContainer
var _thumbs: Control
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
	add_child(CharBits.dither(Rect2(0, 0, 1920, 1080), BG_DIM))
	_build_top()
	_build_window()
	_side = UiBits.panel(&"PanelCharSide")
	_side.position = SIDE.position
	_side.size = SIDE.size
	_side.custom_minimum_size = SIDE.size
	_side.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_side)
	TutorialHint.tag(_side, "character_info")  # samouczek modalny (D240)
	_begin_box = UiBits.panel(&"PanelScoreScab")
	_begin_box.position = BEGIN_BOX.position
	_begin_box.size = BEGIN_BOX.size
	_begin_box.custom_minimum_size = BEGIN_BOX.size
	add_child(_begin_box)
	TutorialHint.tag(_begin_box, "character_begin")  # samouczek modalny (D240)
	_build_dock()
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply())
	_apply()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _bg_rect() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # tło v3 1920×1080 (ilustracja)
	t.size = Vector2(1920, 1080)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _unlocked_count() -> int:
	var n := 0
	for c: Dictionary in _chars:
		if bool(c.get("unlocked", false)):
			n += 1
	return n


func _build_top() -> void:
	var title := UiBits.label(tr("UI_CHOOSE_CHARACTER"), &"LabelTimer", Pal.BONE)
	title.uppercase = true
	CharBits.text_shadow(title, Pal.INK, 4)
	title.position = TITLE_POS
	add_child(title)
	var n := _unlocked_count()
	var cnt := UiBits.panel(&"PanelChipPanel")
	cnt.custom_minimum_size = Vector2(0, 36)
	cnt.add_child(UiBits.label(tr("UI_UNLOCKED_LOCKED_FMT").format({"n": n, "max": _chars.size(),
		"l": _chars.size() - n}), &"LabelLabel", Pal.BONE_SHADE))
	cnt.position = COUNT_POS
	add_child(cnt)
	# kwestia samouczka FIRST_CHARACTER_SELECT (demona tu nie ma) – wiersz obok żetonu
	_tut = UiBits.label("", &"LabelBody", Pal.BONE_SHADE)
	_tut.position = Vector2(400, 104)
	_tut.size = Vector2(860, 36)
	_tut.clip_text = true
	_tut.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_tut)
	var meta: Dictionary = _snap.get("meta", {})
	var flow: Dictionary = _snap.get("start_flow", {})
	var row := UiBits.hbox(20)
	row.add_child(_chip(tr("UI_LIFE_FMT").format({"n": int(meta.get("lives_played", 0)) + 1}),
		&"ui_hourglass_small", false))
	row.add_child(_chip(str(int(meta.get("scars", 0))), &"icon_scar", true))
	var thr := int(DB.circle(int(flow.get("circle", 1))).get("threshold", 0))
	var best := int(floor(float(meta.get("best_years", 0))))
	row.add_child(_chip(tr("UI_YEARS_OF_FMT").format({"n": best, "max": thr}) if thr > 0
		else tr("UI_BEST_YEARS_FMT").format({"n": best}), &"icon_years", false))
	add_child(row)
	CharBits.pin(row, Vector2(1, 0), Vector2(-34, 26))


## Żeton górnego paska wzorca: 52 px, ikona ~32 px, tekst Silkscreen 32; `scab` = ramka scab (Blizny).
func _chip(text: String, icon_id: StringName, scab: bool) -> PanelContainer:
	var p := UiBits.panel(&"PanelChipScab" if scab else &"PanelChipPanel")
	p.custom_minimum_size = Vector2(0, 52)
	var r := UiBits.hbox(14)
	r.add_child(UiAssets.boxed(icon_id, Vector2(30, 34)))
	r.add_child(UiBits.label(text, &"LabelPlaque", Pal.BONE))
	p.add_child(r)
	return p


func _build_window() -> void:
	var win := UiBits.panel(&"PanelCharWin")
	win.position = WIN.position
	win.size = WIN.size
	win.custom_minimum_size = WIN.size
	add_child(win)
	var scene := Control.new()
	scene.position = WIN.position + Vector2(4, 4)
	scene.size = WIN.size - Vector2(8, 8)
	scene.clip_contents = true
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scene)
	_win_bg = _bg_rect()
	_win_bg.position = Vector2(-(1920 - scene.size.x) / 2.0, -(1080 - scene.size.y) / 2.0).round()
	scene.add_child(_win_bg)
	_plinth = UiBits.panel(&"PanelPlinth")
	_plinth.size = Vector2(320, 22)
	_plinth.custom_minimum_size = _plinth.size
	_plinth.position = Vector2(roundf((scene.size.x - 320) / 2), PLINTH_Y)
	scene.add_child(_plinth)
	_portrait = CharBits.art(&"char_condemned", PORTRAIT_BOX, true)
	scene.add_child(_portrait)
	TutorialHint.tag(_portrait, "character_portrait")  # samouczek modalny (D240)
	var cnt := UiBits.panel(&"PanelCount")
	cnt.position = Vector2(24, 22)
	_count = UiBits.label("", &"LabelLabel", Pal.BONE)
	cnt.add_child(_count)
	scene.add_child(cnt)
	_new = UiBits.panel(&"PanelBadgeBone")
	_new.add_child(UiBits.label(tr("UI_NEW"), &"LabelDark"))
	scene.add_child(_new)
	scene.add_child(_arrow(true, Vector2(24, 300)))
	scene.add_child(_arrow(false, Vector2(scene.size.x - 24 - 80, 300)))


func _arrow(left: bool, pos: Vector2) -> Control:
	var a := UiBits.panel(&"PanelArrow")
	a.position = pos
	a.size = Vector2(80, 142)
	a.custom_minimum_size = a.size
	a.mouse_filter = Control.MOUSE_FILTER_STOP
	a.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	TutorialHint.tag(a, "character_arrows")  # samouczek modalny (D240)
	TutorialHint.tag(a, "character_arrow_left" if left else "character_arrow_right")
	var col := UiBits.vbox(14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := UiBits.icon(&"icon_select_arrow_left" if left else &"icon_select_arrow_right", 4)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ic)
	var kc := UiBits.panel(&"PanelKeycap")
	kc.custom_minimum_size = Vector2(28, 28)
	kc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var k := UiBits.label("Q" if left else "E", &"LabelLabel", Pal.BONE_SHADE)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kc.add_child(k)
	col.add_child(kc)
	a.add_child(col)
	a.mouse_entered.connect(func() -> void: a.theme_type_variation = &"PanelArrowHover")
	a.mouse_exited.connect(func() -> void: a.theme_type_variation = &"PanelArrow")
	a.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_step(-1 if left else 1))
	return a


func _build_dock() -> void:
	_thumbs = Control.new()
	_thumbs.position = Vector2(WIN.position.x, ROSTER_Y)
	_thumbs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_thumbs)
	TutorialHint.tag(_thumbs, "character_thumbs")  # samouczek modalny (D240)
	var rp := UiBits.panel(&"PanelCharSide")
	rp.position = ROSTER_PANEL.position
	rp.size = ROSTER_PANEL.size
	rp.custom_minimum_size = ROSTER_PANEL.size
	add_child(rp)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 16)
	m.add_theme_constant_override(&"margin_top", 6)
	rp.add_child(m)
	var col := UiBits.vbox(2)
	m.add_child(col)
	var head := UiBits.hbox(0)
	var t := UiBits.label(tr("UI_ROSTER"), &"LabelTitle", Pal.BONE)
	t.uppercase = true
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UiBits.label(tr("UI_ROSTER_UNLOCKED_FMT").format({"n": _unlocked_count(),
		"max": _chars.size()}), &"LabelLabel", Pal.FLESH))
	col.add_child(head)
	var hint := UiBits.label(tr("UI_ROSTER_HINT"), &"LabelBody", Pal.BONE_SHADE)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint.custom_minimum_size = Vector2(ROSTER_PANEL.size.x - 40, 0)
	hint.add_theme_constant_override(&"line_spacing", -6)
	col.add_child(hint)
	var keys := CharBits.key_hints([[["<", ">"], tr("UI_KEY_CHOOSE")], [[tr("UI_KEY_ENTER")], tr("UI_KEY_BEGIN")]],
		Pal.BONE_SHADE, Pal.BONE_SHADE)
	add_child(keys)
	CharBits.pin(keys, Vector2(1, 0), Vector2(-34, 1018))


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
	var tex := UiAssets.texture(bg_id, Vector2i(1920, 1080))
	_bg.texture = tex
	_win_bg.texture = tex
	# v3 1920×1080 – liniowo; stary `_reduced` 640×360 (×3) – Nearest
	var f := CanvasItem.TEXTURE_FILTER_LINEAR if tex.get_width() >= 1920 else CanvasItem.TEXTURE_FILTER_NEAREST
	_bg.texture_filter = f
	_win_bg.texture_filter = f
	var pid := UiAssets.blood_variant(StringName(str(c.get("portrait_id", "")))) if unlocked \
		else StringName(str(c.get("silhouette_id", "")))
	CharBits.set_art(_portrait, pid, PORTRAIT_BOX, true)
	_portrait.position = Vector2(roundf((_win_bg.get_parent() as Control).size.x / 2 - _portrait.size.x / 2),
		_plinth.position.y + 20 - _portrait.size.y)
	_count.text = tr("UI_CHARACTER_FMT").format({"n": _sel + 1, "max": _chars.size()})
	_new.visible = unlocked and bool(c.get("new", false))
	_new.reset_size()
	_new.position = Vector2((_win_bg.get_parent() as Control).size.x - 24 - _new.size.x, 22)
	_build_side(c)
	_build_begin(c, unlocked)
	_build_thumbs()


func _build_side(c: Dictionary) -> void:
	UiBits.clear(_side)
	var unlocked := bool(c.get("unlocked", false))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 20)
	m.add_theme_constant_override(&"margin_top", 22)
	_side.add_child(m)
	var body := UiBits.vbox(14)
	m.add_child(body)
	if unlocked:
		body.add_child(UiBits.label(tr("UI_CHARACTER"), &"LabelLabel", Pal.FLESH))
		var nm := CharBits.big_label(tr(str(c.get("name_key", ""))), 48, Pal.BONE, 530.0, 32)
		CharBits.text_shadow(nm, Pal.SCAB, 4)
		body.add_child(nm)
		body.add_child(_wrap(tr(str(c.get("motto_key", ""))), Pal.BONE_SHADE))
		var tags := HFlowContainer.new()
		tags.add_theme_constant_override(&"h_separation", 10)
		tags.add_theme_constant_override(&"v_separation", 8)
		tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mdef := DB.machine(StringName(str(c.get("start_machine", ""))))
		var fam := StringName(str(mdef.get("family"))) if mdef != null else &"trial"
		tags.add_child(_tag(tr(str(c.get("style_key", ""))), CharBits.dot(Pal.FAMILY_FRAME.get(fam, Pal.FLESH), 10)))
		if mdef != null:
			tags.add_child(_tag(tr(str(mdef.get("name_key"))), CharBits.machine_icon(mdef, Vector2(22, 22))))
		body.add_child(tags)
		body.add_child(BoonCard.make("boon", StringName(str(c.get("boon_icon", ""))),
			CharBits.tr_key(str(c.get("boon_key", "")), c.get("boon_args", {})), true))
		body.add_child(BoonCard.make("bane", StringName(str(c.get("bane_icon", ""))),
			CharBits.tr_key(str(c.get("bane_key", "")), c.get("bane_args", {})), true))
		body.add_child(CharBits.section(tr("UI_STARTS_WITH")))
		body.add_child(_start_machine(mdef, fam, tr(str(c.get("style_key", "")))))
	else:
		body.add_child(UiBits.label(tr("UI_LOCKED_CHARACTER"), &"LabelLabel", Pal.FLESH))
		body.add_child(CharBits.big_label("???", 48, Pal.BONE))
		var hint := str(c.get("locked_hint_key", ""))
		body.add_child(_wrap(tr(hint) if hint != "" else tr("UI_LOCKED_DESC"), Pal.BONE_SHADE))
		var goals: Array = c.get("goals", [])
		var any := str(c.get("mode", "")) == "any" and goals.size() >= 2
		body.add_child(CharBits.section(tr("UI_ANY_ONE_OF") if any else tr("UI_UNLOCK")))
		for g: Dictionary in goals:
			body.add_child(UnlockGoalRow.make(CharBits.goal_view(g)))


## `STARTS WITH`: pole 96×96 z ikoną Maszyny startowej, nazwa 24 i `STYLE · ■ <styl>`.
func _start_machine(mdef: Resource, fam: StringName, style: String) -> Control:
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var cell := UiBits.panel(&"PanelSlotDark")
	cell.custom_minimum_size = Vector2(96, 96)
	var ic := CharBits.machine_icon(mdef, Vector2(84, 84))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_child(ic)
	row.add_child(cell)
	var col := UiBits.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	if mdef != null:
		var n := UiBits.label(tr(str(mdef.get("name_key"))), &"LabelTitle", Pal.BONE)
		n.uppercase = true
		col.add_child(n)
	var st := UiBits.hbox(8)
	st.alignment = BoxContainer.ALIGNMENT_BEGIN
	st.add_child(UiBits.label(tr("UI_STYLE") + " ·", &"LabelLabel", Pal.FLESH_DARK))
	st.add_child(CharBits.dot(Pal.FAMILY_FRAME.get(fam, Pal.FLESH), 10))
	var sl := UiBits.label(style, &"LabelLabel", Pal.FLESH)
	sl.uppercase = true
	st.add_child(sl)
	col.add_child(st)
	row.add_child(col)
	return row


func _tag(text: String, lead: Control = null) -> PanelContainer:
	var p := UiBits.panel(&"PanelChipPanel")
	p.custom_minimum_size = Vector2(0, 36)
	var r := UiBits.hbox(8)
	if lead != null:
		r.add_child(lead)
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE)
	l.uppercase = true
	r.add_child(l)
	p.add_child(r)
	return p


func _wrap(t: String, c: Color) -> Label:
	var l := UiBits.label(t, &"LabelBody", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(530, 0)
	return l


## Ramka `scab` pod panelem: `STARTS LIFE n` / krótka nazwa i przycisk BEGIN / LOCKED (stan z available_actions).
func _build_begin(c: Dictionary, unlocked: bool) -> void:
	UiBits.clear(_begin_box)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + k, 8)
	_begin_box.add_child(m)
	var col := UiBits.vbox(12)
	m.add_child(col)
	var head := UiBits.hbox(0)
	var meta: Dictionary = _snap.get("meta", {})
	var cap := UiBits.label(tr("UI_STARTS_LIFE_FMT").format({"n": int(meta.get("lives_played", 0)) + 1}) if unlocked
		else tr("UI_MEET_CONDITION"), &"LabelLabel", Pal.BONE_SHADE)
	cap.uppercase = true
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(cap)
	var who := UiBits.label(CharBits.short_name(c) if unlocked else "???", &"LabelLabel", Pal.FLESH)
	who.uppercase = true
	head.add_child(who)
	col.add_child(head)
	var b := Button.new()
	b.theme_type_variation = &"ButtonPrimary" if unlocked else &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 68)
	b.text = tr("UI_BEGIN") if unlocked else tr("UI_LOCKED")
	var a := CharBits.action(&"begin_life", "character", str(c.get("id", "")))
	b.disabled = not bool(a.get("enabled", false))
	if b.disabled and a.has("why_disabled"):
		b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "")).to_upper())
	b.pressed.connect(_begin)
	col.add_child(b)


func _build_thumbs() -> void:
	UiBits.clear(_thumbs)
	for i in _chars.size():
		var idx := i
		var t := CharBits.roster_thumb(_chars[i], THUMB, i == _sel, func() -> void:
			_sel = idx
			_apply())
		t.position = Vector2(i * THUMB_STEP, 0)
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
