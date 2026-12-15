# Wybór postaci v6 (ScreenCharacterSelect / ScreenCharacterSelectLocked, decyzja autora 14.11.2026; spec
# docs/grafika/ekrany/character_select.md; H1–H4, D13, D22b). Tło postaci na cały ekran z winietą (shader
# char_select_dim), tytuł 48 na ścianie, postać v4d 448×700 na (421, 196), gładkie chevrony `blood` (hover `alarm`),
# pasek miniatur głów 112×112 pod postacią, prawy panel 630×1080 przy prawej krawędzi: imię 56, opis, kafle
# BOON / BANE (ikona Maszyny 94 w polu 112) i STARTS WITH, przycisk `BEGIN LIFE <rzymska>` przy dole.
# Zablokowana: czarna sylwetka, `???`, zagadka (`locked_hint_key`), warunki z paskami, przycisk LOCKED.
# Sterowanie: klik w chevron / miniaturę; klawiatura (← → / Q E, Enter, Esc) działa, ale nie jest pokazana.
# Tła v6 (19.11.2026, D267): Condemned i Butcher mają własne tła (bg_char_*, podłoga y≈918) – postać w polu
# 418×654 na (416, 276) (stopy ~918), miękki cień-elipsa 310×26 pod stopami, miniatury od y = 940, chevrony
# 500–612; zmiana tła = przenikanie BG_FADE_S („Ogranicz ruch” – od razu). Odblokowanie dziedziczy układ.
# UI tylko czyta snapshot (`characters[]`, `meta`) i woła `begin_life {character}` (enabled z available_actions).
class_name CharacterSelectScreen
extends Control

const TITLE_POS := Vector2(56, 48)
const HERO := Rect2(416, 276, 418, 654)  # D267: stopy na linii posadzki teł v6 (y≈918; było 421, 196, 448×700)
const HERO_SHADOW := 10
const FLOOR_SHADOW := Rect2(-310 / 2.0, 912, 310, 26)  # elipsa pod stopami (x względem środka postaci), ink 75% → 0
const FLOOR_SHADOW_A := 0.75
const BG_FADE_S := 0.2
const CHEV_SIZE := Vector2(56, 112)
const CHEV_Y := 500  # D267: środek w pionie względem postaci (500–612; było 470)
const CHEV_X := [300, 934]
const CHEV_W := 14.0
const FIELD_W := 1290
const ROSTER_Y := 940  # D267: miniatury nie zasłaniają stóp (było 924)
const CAP_GAP := 4  # podpis pod miniaturą – kończy się przed 1080 (było 10)
const TILE := 112
const ROSTER_GAP := 22
const SIDE := Rect2(1290, 0, 630, 1080)
const SIDE_PAD := Vector2(48, 56)  # boki i dół 48, góra 56 (od wewnętrznej krawędzi lewej ramki 4 px)
const SIDE_W := 530  # 630 − 4 − 2×48
const BTN_H := 84
const ICON_CELL := 112
const ICON_ART := 94
const NAME_SIZES := [56, 48, 40, 32]
## Ikony kafli BOON / BANE (wygląd, makieta v6): plus/minus ceny budowy rodziny → idle Maszyny HD tej rodziny.
## Brak w tabeli – własne ikony z danych (`boon_icon` / `bane_icon`: Hazardzista, minus Zegarmistrza).
const MOD_ICONS := {
	"penitent": {"boon": &"icon_machine_glass_walk", "bane": &"icon_machine_sand_cage"},
	"butcher": {"boon": &"icon_machine_sand_cage", "bane": &"icon_machine_glass_walk"},
	"clockmaker": {"boon": &"icon_executioner"},  # plus = Kat na start (D22b); minus – ikona z danych
}
const DIM_SHADER := preload("res://shaders/char_select_dim.gdshader")

var args: Dictionary = {}
var _chars: Array = []
var _sel := 0
var _snap: Dictionary = {}
var _bg: TextureRect
var _bg_prev: TextureRect  # D267: poprzednie tło przy przenikaniu
var _bg_tween: Tween
var _hero: Control
var _hero_art: TextureRect
var _hero_sh: TextureRect
var _roster: Control
var _side: Control
var _body: VBoxContainer
var _btn_box: Control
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
	add_child(_rect(Rect2(0, 0, 1920, 1080), Pal.INK))
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.size = Vector2(1920, 1080)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_bg_prev = TextureRect.new()
	_bg_prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_prev.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_prev.size = Vector2(1920, 1080)
	_bg_prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_prev.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg_prev.visible = false
	add_child(_bg_prev)
	var dim := _rect(Rect2(0, 0, 1920, 1080), Pal.INK)
	var mat := ShaderMaterial.new()
	mat.shader = DIM_SHADER
	mat.set_shader_parameter(&"ink", Pal.INK)
	dim.material = mat
	add_child(dim)
	_build_hero()
	var title := UiBits.label(tr("UI_CHOOSE_CHARACTER"), &"LabelPlaque", Pal.BONE)
	title.add_theme_font_size_override(&"font_size", 48)
	title.uppercase = true
	CharBits.text_shadow(title, Pal.INK, 5)
	title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	title.position = TITLE_POS
	add_child(title)
	# kwestia samouczka FIRST_CHARACTER_SELECT (demona tu nie ma) – wiersz pod tytułem, nad postacią
	_tut = UiBits.label("", &"LabelBody", Pal.BONE_SHADE)
	CharBits.text_shadow(_tut, Pal.INK, 2)
	_tut.position = Vector2(TITLE_POS.x, 120)
	_tut.size = Vector2(FIELD_W - 2 * TITLE_POS.x, 30)
	_tut.clip_text = true
	_tut.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_tut)
	for i in 2:
		add_child(_chevron(i == 0))
	_roster = Control.new()
	_roster.position = Vector2(0, ROSTER_Y)
	_roster.size = Vector2(FIELD_W, 1080 - ROSTER_Y)
	_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ScreenFit.mark(_roster, &"center", &"end")
	add_child(_roster)
	TutorialHint.tag(_roster, "character_thumbs")  # samouczek modalny (D250)
	_build_side()
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply())
	_apply()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _rect(r: Rect2, c: Color) -> ColorRect:
	var cr := ColorRect.new()
	cr.color = c
	cr.position = r.position
	cr.size = r.size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cr


func _build_hero() -> void:
	_hero = Control.new()
	_hero.position = HERO.position
	_hero.size = HERO.size
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hero)
	TutorialHint.tag(_hero, "character_portrait")  # samouczek modalny (D250)
	_hero_sh = _hero_rect()
	_hero_sh.position = Vector2(0, HERO_SHADOW)
	_hero.add_child(_hero_sh)
	_hero.add_child(_floor_shadow())
	_hero_art = _hero_rect()
	_hero.add_child(_hero_art)


## D267: miękki cień pod stopami – elipsa `ink` 75% → 0% (element ilustracji, jak winieta char_select_dim).
func _floor_shadow() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(Pal.INK, FLOOR_SHADOW_A))
	g.set_color(1, Color(Pal.INK, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = int(FLOOR_SHADOW.size.x)
	gt.height = int(FLOOR_SHADOW.size.y)
	var t := TextureRect.new()
	t.texture = gt
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = Vector2(HERO.size.x * 0.5 + FLOOR_SHADOW.position.x, FLOOR_SHADOW.position.y - HERO.position.y)
	t.size = FLOOR_SHADOW.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return t


func _hero_rect() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = HERO.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Gładki chevron 56×112 (Line2D z antyaliasem, linia 14, narożnik ostry, końce kwadratowe) z twardym cieniem 5 px.
func _chevron(left: bool) -> Control:
	var c := Control.new()
	c.position = Vector2(CHEV_X[0 if left else 1], CHEV_Y)
	c.size = CHEV_SIZE
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	TutorialHint.tag(c, "character_arrows")  # samouczek modalny (D250)
	TutorialHint.tag(c, "character_arrow_left" if left else "character_arrow_right")
	var pts := PackedVector2Array([Vector2(44, 10), Vector2(14, 56), Vector2(44, 102)]) if left \
		else PackedVector2Array([Vector2(12, 10), Vector2(42, 56), Vector2(12, 102)])
	var lines: Array[Line2D] = []
	for sh: bool in [true, false]:
		var l := Line2D.new()
		l.points = pts
		l.width = CHEV_W
		l.joint_mode = Line2D.LINE_JOINT_SHARP
		l.begin_cap_mode = Line2D.LINE_CAP_BOX
		l.end_cap_mode = Line2D.LINE_CAP_BOX
		l.antialiased = true
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		l.default_color = Pal.INK if sh else Pal.BLOOD
		l.position = Vector2(5, 5) if sh else Vector2.ZERO
		c.add_child(l)
		lines.append(l)
	var main_line := lines[1]
	c.mouse_entered.connect(func() -> void: main_line.default_color = Pal.ALARM)
	c.mouse_exited.connect(func() -> void: main_line.default_color = Pal.BLOOD)
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_step(-1 if left else 1))
	return c


func _build_side() -> void:
	_side = Control.new()
	_side.position = SIDE.position
	_side.size = SIDE.size
	_side.mouse_filter = Control.MOUSE_FILTER_STOP
	ScreenFit.mark(_side, &"end", &"stretch")
	add_child(_side)
	TutorialHint.tag(_side, "character_info")  # samouczek modalny (D250)
	var shadow := _rect(Rect2(-8, 0, 8, SIDE.size.y), Color(Pal.INK, 0.35))
	var bg := _rect(Rect2(Vector2.ZERO, SIDE.size), Color(Pal.VOID_2, 0.97))
	var edge := _rect(Rect2(0, 0, 4, SIDE.size.y), Pal.INK)
	var line := _rect(Rect2(4, 0, 3, SIDE.size.y), Pal.PANEL)
	for r: ColorRect in [shadow, bg, edge, line]:
		_side.add_child(r)
		r.anchor_bottom = 1.0
		r.offset_bottom = 0
	bg.anchor_right = 1.0
	bg.offset_right = 0
	_body = UiBits.vbox(0)
	_body.alignment = BoxContainer.ALIGNMENT_BEGIN
	_body.position = Vector2(4 + SIDE_PAD.x, SIDE_PAD.y)
	_body.custom_minimum_size = Vector2(SIDE_W, 0)
	_body.size = Vector2(SIDE_W, 0)
	_side.add_child(_body)
	_btn_box = Control.new()
	_btn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_box.anchor_top = 1.0
	_btn_box.anchor_bottom = 1.0
	_btn_box.offset_left = 4 + SIDE_PAD.x
	_btn_box.offset_right = 4 + SIDE_PAD.x + SIDE_W
	_btn_box.offset_top = -SIDE_PAD.x - BTN_H
	_btn_box.offset_bottom = -SIDE_PAD.x
	_side.add_child(_btn_box)
	TutorialHint.tag(_btn_box, "character_begin")  # samouczek modalny (D250)


func _on_tutorial(p: Dictionary) -> void:
	# D250: kwestia modalna idzie przez okno samouczka – bez dubla w wierszu pod tytułem
	if str(p.get("flag", "")) == "FIRST_CHARACTER_SELECT" and not bool(p.get("modal", false)):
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
	var bg_id := StringName(str(c.get("background_id", ""))) if unlocked else &"bg_char_locked"
	var bg_tex := UiAssets.texture(bg_id, Vector2i(1920, 1080))
	if _bg.texture != null and _bg.texture != bg_tex and not Settings.reduce_motion:  # D267: przenikanie teł
		if _bg_tween != null:
			_bg_tween.kill()
		_bg_prev.texture = _bg.texture
		_bg_prev.modulate.a = 1.0
		_bg_prev.visible = true
		_bg_tween = create_tween()
		_bg_tween.tween_property(_bg_prev, "modulate:a", 0.0, BG_FADE_S)
		_bg_tween.tween_callback(func() -> void: _bg_prev.visible = false)
	elif Settings.reduce_motion:
		_bg_prev.visible = false
	_bg.texture = bg_tex
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var pid := StringName(str(c.get("portrait_id", ""))) if unlocked \
		else StringName(str(c.get("silhouette_id", "")))
	var tex := UiAssets.texture(pid, Vector2i(256, 400))
	for t: TextureRect in [_hero_sh, _hero_art]:
		t.texture = tex
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# cień `drop-shadow(0 10px 0 rgba(0,0,0,.6))`; zablokowana – czarna sylwetka (jasność 0), krycie 0,94
	_hero_sh.modulate = Color(Pal.INK, 0.6)
	_hero_art.modulate = Color.WHITE if unlocked else Pal.INK
	_hero.modulate = Color.WHITE if unlocked else Color(Color.WHITE, 0.94)
	_build_roster()
	_build_body(c, unlocked)
	_build_button(c, unlocked)


# --- pasek miniatur ---

func _build_roster() -> void:
	UiBits.clear(_roster)
	var n := _chars.size()
	var x0 := roundf((FIELD_W - (n * TILE + (n - 1) * ROSTER_GAP)) / 2.0)
	for i in n:
		var idx := i
		var item := _roster_item(_chars[i], i == _sel, func() -> void:
			_sel = idx
			_apply())
		item.position = Vector2(x0 + i * (TILE + ROSTER_GAP), 0)
		_roster.add_child(item)


## Kafel 112×112: tło `void` (zablokowana `panel`), ramka 2 `panel` (wybrana `alarm`), cień 4 `ink`, głowa 108×108;
## zablokowana – czarna sylwetka głowy + kłódka 22×22; podpis 16 pod kaflem (odstęp 10).
func _roster_item(c: Dictionary, sel: bool, on_click: Callable) -> Control:
	var unlocked := bool(c.get("unlocked", false))
	var root := Control.new()
	root.size = Vector2(TILE, TILE)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.add_child(_rect(Rect2(4, 4, TILE, TILE), Pal.INK))
	root.add_child(_rect(Rect2(0, 0, TILE, TILE), Pal.ALARM if sel else Pal.PANEL))
	root.add_child(_rect(Rect2(2, 2, TILE - 4, TILE - 4), Pal.VOID if unlocked else Pal.PANEL))
	var head := "head_%s" % str(c.get("portrait_id", ""))
	var hid := StringName(head) if unlocked else StringName(head + "_locked")
	var pic := TextureRect.new()
	pic.texture = UiAssets.texture(hid, Vector2i(108, 108))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.position = Vector2(2, 2)
	pic.size = Vector2(TILE - 4, TILE - 4)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		pic.modulate = Pal.INK  # jasność 0 (sylwetka czarna niezależnie od pliku)
	root.add_child(pic)
	if not unlocked and UiAssets.has(&"icon_lock_closed"):
		var lk := UiAssets.boxed(&"icon_lock_closed", Vector2(22, 22))
		lk.position = Vector2(TILE - 2 - 4 - 22, 2 + 4)
		root.add_child(lk)
	var cap_col := Pal.BONE if sel else (Pal.BONE_SHADE if unlocked else Pal.FLESH_DARK)
	var cap := UiBits.label(CharBits.short_name(c) if unlocked else "???", &"LabelLabel", cap_col)
	cap.uppercase = true
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	cap.position = Vector2(-30, TILE + CAP_GAP)
	cap.size = Vector2(TILE + 60, 20)
	root.add_child(cap)
	root.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	return root


# --- prawy panel ---

func _build_body(c: Dictionary, unlocked: bool) -> void:
	UiBits.clear(_body)
	_body.add_child(_name(tr(str(c.get("name_key", ""))) if unlocked else "???"))
	_body.add_child(_gap(22))
	if unlocked:
		_body.add_child(_wrap(_desc(c), Pal.BONE_SHADE))
		_body.add_child(_gap(34))
		var cid := str(c.get("id", ""))
		var icons: Dictionary = MOD_ICONS.get(cid, {})
		for kind: String in ["boon", "bane"]:
			var kargs: Dictionary = c.get(kind + "_args", {})
			var text := CharBits.tr_key(str(c.get(kind + "_key", "")), kargs)
			var title_key := "CHAR_%s_%s_TITLE" % [cid.to_upper(), kind.to_upper()]
			var desc_key := "CHAR_%s_%s_DESC" % [cid.to_upper(), kind.to_upper()]
			var title := CharBits.tr_key(title_key, kargs) if _has_key(title_key) else ""
			if _has_key(desc_key):
				text = tr(desc_key)
			var icon: StringName = icons.get(kind, StringName(str(c.get(kind + "_icon", ""))))
			_body.add_child(_mod_tile(kind, icon, title, text))
			if kind == "boon":
				_body.add_child(_gap(18))
		_body.add_child(_gap(22))
		_body.add_child(_section(tr("UI_STARTS_WITH")))
		_body.add_child(_start_tile(DB.machine(StringName(str(c.get("start_machine", ""))))))
	else:
		var hint := str(c.get("locked_hint_key", ""))
		_body.add_child(_wrap(tr(hint) if hint != "" else tr("UI_LOCKED_DESC"), Pal.BONE_SHADE))
		_body.add_child(_gap(28))
		var goals: Array = c.get("goals", [])
		var head := "UI_UNLOCK"
		if goals.size() >= 2:
			head = "UI_ANY_ONE_OF" if str(c.get("mode", "")) == "any" else "UI_ALL_OF"
		_body.add_child(_section(tr(head)))
		for i in goals.size():
			if i > 0:
				_body.add_child(_gap(12))
			_body.add_child(_goal_tile(goals[i]))


func _has_key(key: String) -> bool:
	return TranslationServer.translate(key) != key


## Dłuższy opis `CHAR_<ID>_DESC` (2–3 zdania); brak klucza → motto.
func _desc(c: Dictionary) -> String:
	var key := "CHAR_%s_DESC" % str(c.get("id", "")).to_upper()
	return tr(key) if _has_key(key) else tr(str(c.get("motto_key", "")))


func _gap(h: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


## Imię Silkscreen 56 (dłuższe – mniejszy rozmiar, by zmieściło się w 530), podwójny cień: 5 `scab` + 9 `ink`.
func _name(text: String) -> Control:
	var probe := UiBits.label(text, &"LabelPlaque", Pal.BONE)
	add_child(probe)
	var f := probe.get_theme_font(&"font")
	var size: int = NAME_SIZES[-1]
	for s: int in NAME_SIZES:
		if f == null or f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x <= SIDE_W - 9:
			size = s
			break
	probe.queue_free()
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(SIDE_W, size)  # CSS line-height 1; cienie wystają pod spód
	for layer: Array in [[Pal.INK, 9], [Pal.SCAB, 5], [Pal.BONE, 0]]:
		var l := UiBits.label(text, &"LabelPlaque", layer[0])
		l.add_theme_font_size_override(&"font_size", size)
		l.uppercase = true
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.position = Vector2(layer[1], layer[1])
		box.add_child(l)
	return box


func _wrap(t: String, c: Color, w := SIDE_W) -> Label:
	var l := UiBits.label(t, &"LabelBody", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.add_theme_constant_override(&"line_spacing", 2)  # Pixelify 22 / linia 30
	l.custom_minimum_size = Vector2(w, 0)
	return l


## Kafel `.tile`: tło `void`, ramka 3 `ink`, wewnętrzna linia 2 `panel`; `stripe` – pasek 4 px z lewej (plus/minus).
func _tile(stripe: Variant = null) -> PanelContainer:
	var outer := PanelContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var so := StyleBoxFlat.new()
	so.anti_aliasing = false
	so.bg_color = Pal.PANEL
	so.border_color = Pal.INK
	so.set_border_width_all(3)
	so.set_content_margin_all(5)
	var inner := PanelContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var si := StyleBoxFlat.new()
	si.anti_aliasing = false
	si.bg_color = Pal.VOID
	si.content_margin_top = 12
	si.content_margin_bottom = 12
	si.content_margin_left = 14
	si.content_margin_right = 14
	if stripe is Color:
		so.content_margin_left = 3
		si.border_color = stripe
		si.border_width_left = 4
		si.content_margin_left = 16
	outer.add_theme_stylebox_override(&"panel", so)
	inner.add_theme_stylebox_override(&"panel", si)
	outer.add_child(inner)
	return outer


func _tile_inner(t: PanelContainer) -> PanelContainer:
	return t.get_child(0) as PanelContainer


## Pole ikony 112: tło `void-2`, ramka 3 `ink`, obrys 2 `panel`, ilustracja 94 (inset 6); znaczek ± 32×32 w rogu.
func _icon_cell(icon: StringName, sign: String = "") -> Control:
	var cell := Control.new()
	cell.custom_minimum_size = Vector2(ICON_CELL, ICON_CELL)
	cell.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(_rect(Rect2(0, 0, ICON_CELL, ICON_CELL), Pal.INK))
	cell.add_child(_rect(Rect2(3, 3, ICON_CELL - 6, ICON_CELL - 6), Pal.PANEL))
	cell.add_child(_rect(Rect2(5, 5, ICON_CELL - 10, ICON_CELL - 10), Pal.VOID_2))
	if icon != &"" and UiAssets.has(icon):
		var art := TextureRect.new()
		var id := icon
		art.texture = UiAssets.texture(id, Vector2i(ICON_ART, ICON_ART))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = UiAssets.texture_filter(id) if UiAssets.is_art(id) else CanvasItem.TEXTURE_FILTER_NEAREST
		art.position = Vector2(9, 9)
		art.size = Vector2(ICON_ART, ICON_ART)
		if UiAssets.is_pixel(id):  # Maszyny v5/v6: skala całkowita
			UiAssets.fit(art, id, Vector2(ICON_ART, ICON_ART))
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(art)
	if sign != "":
		var boon := sign == "+"
		var p := Vector2(ICON_CELL - 3 + 12 - 32, ICON_CELL - 3 + 12 - 32)
		cell.add_child(_rect(Rect2(p + Vector2(3, 3), Vector2(32, 32)), Pal.INK))
		cell.add_child(_rect(Rect2(p, Vector2(32, 32)), Pal.INK))
		cell.add_child(_rect(Rect2(p + Vector2(3, 3), Vector2(26, 26)), Pal.BONE if boon else Pal.BLOOD))
		var l := UiBits.label(sign, &"LabelTitle", Pal.VOID if boon else Pal.BONE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = p
		l.size = Vector2(32, 32)
		cell.add_child(l)
	return cell


## Kafel plusa / minusa: pasek `grace` / `alarm`, ikona 112 ze znaczkiem, `BOON`/`BANE` 16, tytuł 24, zdanie 22.
## Bez efektu (Skazaniec): `NONE` w `flesh-dark`, bez ikony.
func _mod_tile(kind: String, icon: StringName, title: String, text: String) -> Control:
	var boon := kind == "boon"
	var t := _tile(Pal.GRACE if boon else Pal.ALARM)
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_tile_inner(t).add_child(row)
	var none := text == "" and title == ""
	if not none:
		row.add_child(_icon_cell(icon, "+" if boon else "-"))
	var col := UiBits.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(col)
	col.add_child(UiBits.label(tr("UI_BOON" if boon else "UI_BANE"), &"LabelLabel", Pal.FLESH_DARK))
	if none:
		col.add_child(_gap(8))
		var nl := UiBits.label(tr("UI_NONE"), &"LabelTitle", Pal.FLESH_DARK)
		nl.uppercase = true
		col.add_child(nl)
		return t
	_text_col(col, title, text)
	return t


func _text_col(col: VBoxContainer, title: String, text: String) -> void:
	var w := SIDE_W - 3 - 16 - 14 - 5 - ICON_CELL - 18
	if title != "":
		col.add_child(_gap(8))
		var tl := UiBits.label(title, &"LabelTitle", Pal.BONE)
		tl.uppercase = true
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(w, 0)
		col.add_child(tl)
	if text != "":
		col.add_child(_gap(8))
		var bl := _wrap(text, Pal.BONE_SHADE, w)
		bl.add_theme_constant_override(&"line_spacing", 0)
		col.add_child(bl)


## `■ STARTS WITH ────` – kwadracik `blood` 10 (obrys `ink` 2), etykieta 16 `bone-shade`, linia 3 `panel`.
func _section(text: String) -> Control:
	var col := UiBits.vbox(0)
	col.add_child(_gap(12))
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(CharBits.dot(Pal.BLOOD, 10))
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE_SHADE)
	l.uppercase = true
	row.add_child(l)
	var line := ColorRect.new()
	line.color = Pal.PANEL
	line.custom_minimum_size = Vector2(0, 3)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	col.add_child(row)
	col.add_child(_gap(12))
	return col


## `STARTS WITH`: kafel bez paska i znaczka – ikona Maszyny startowej, nazwa 24, zdanie z rodziną Maszyny.
func _start_tile(mdef: Resource) -> Control:
	var t := _tile()
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_tile_inner(t).add_child(row)
	var icon := &""
	if mdef != null:
		icon = StringName("icon_machine_%s" % str(mdef.get("id")))
		if not UiAssets.has(icon):
			icon = StringName(str(mdef.get("art_id")))
	row.add_child(_icon_cell(icon))
	var col := UiBits.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	if mdef != null:
		var fam := tr("UI_FAMILY_%s" % str(mdef.get("family")).to_upper()).capitalize()
		_text_col(col, tr(str(mdef.get("name_key"))), tr("UI_STARTS_WITH_DESC_FMT").format({"family": fam}))
	return t


## Warunek odblokowania: nazwa 24 + postęp po prawej (`flesh`), pasek 12 (wypełnienie `flesh`, tło `ink`, obrys
## `panel`). Liczby z systemu (current / target, met) – UI nic nie liczy poza proporcją paska.
func _goal_tile(g: Dictionary) -> Control:
	var t := _tile()
	var col := UiBits.vbox(0)
	_tile_inner(t).add_child(col)
	var kind := str(g.get("kind", ""))
	var cur := float(g.get("current", 0.0))
	var target := float(g.get("target", 0.0))
	var row := UiBits.hbox(12)
	var key: String = {"lives_played": "UI_GOAL_LIVES_NAME", "recruited_total": "UI_GOAL_RECRUITED_NAME",
		"best_life_s": "UI_GOAL_SURVIVE_NAME", "best_years": "UI_GOAL_YEARS_NAME"}.get(kind, "")
	var name_l := UiBits.label(tr(key).format({"target": CharBits.goal_value(kind, target)}) if key != ""
		else kind.to_upper(), &"LabelTitle", Pal.BONE)
	name_l.uppercase = true
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(name_l)
	var shown := minf(cur, target) if target > 0.0 else cur
	var val := CharBits.goal_value(kind, shown) if kind == "best_life_s" \
		else "%s / %s" % [CharBits.goal_value(kind, shown), CharBits.goal_value(kind, target)]
	var vl := UiBits.label(val, &"LabelTitle", Pal.FLESH)
	vl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(vl)
	col.add_child(row)
	col.add_child(_gap(12))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 16)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)
	var prog := 1.0 if bool(g.get("met", false)) else (clampf(cur / target, 0.0, 1.0) if target > 0.0 else 0.0)
	var outline := _rect(Rect2(), Pal.PANEL)
	var inside := _rect(Rect2(), Pal.INK)
	var fill := _rect(Rect2(), Pal.FLESH)
	for r: ColorRect in [outline, inside, fill]:
		bar.add_child(r)
	bar.resized.connect(func() -> void:
		outline.size = bar.size
		inside.position = Vector2(2, 2)
		inside.size = bar.size - Vector2(4, 4)
		fill.position = Vector2(4, 4)
		fill.size = Vector2(roundf((bar.size.x - 8) * prog), bar.size.y - 8))
	return t


## Przycisk przy dole panelu: tabliczka 75 px (PlaqueButton, 15.11) `BEGIN LIFE <rzymska>` – wyróżniona (lampka
## świeci) – albo `LOCKED` (nieaktywna, napis `flesh-dark`); szerokość panelu (SIDE_W), wysokość pola BTN_H.
func _build_button(c: Dictionary, unlocked: bool) -> void:
	UiBits.clear(_btn_box)
	var a := CharBits.action(&"begin_life", "character", str(c.get("id", "")))
	var on := unlocked and bool(a.get("enabled", false))
	var meta: Dictionary = _snap.get("meta", {})
	var text := tr("UI_BEGIN_LIFE_FMT").format({"n": CharBits.to_roman(int(meta.get("lives_played", 0)) + 1)}) \
		if unlocked else tr("UI_LOCKED")
	var b := PlaqueButton.make(text, Vector2(SIDE_W, BTN_H), on)
	b.name = "BeginLife"
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2.ZERO
	b.size = b.custom_minimum_size
	b.disabled = not on
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	if not on and a.has("why_disabled"):
		b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "")).to_upper())
	b.pressed.connect(_begin)
	_btn_box.add_child(b)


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
