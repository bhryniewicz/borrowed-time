# Wybór postaci „Szereg skazańców” (ScreenCharacterSelect, makieta A zaakceptowana przez autora 18.12.2026;
# generator układu: art/previews/wybor_postaci/makiety.py). Pięć postaci w szeregu w piwnicy: wybrana pośrodku –
# wysunięta, większa, w snopie światła z góry; reszta w półmroku; zablokowane jako czarne sylwetki. Pod spodem jedna
# karta: imię, styl, motto, plus / minus liczbami, MOC KLASY (czaszka, nazwa, opis, gniazda ładunku), Maszyna
# startowa; na dole napis startu życia.
# Karuzela: strzałki na ekranie, ← → / A D / Q E, pad (ui_left / ui_right) – szereg przesuwa się płynnie (STEP_S,
# bez sprężynowania), snop gaśnie i zapala się na nowej postaci, karta podmienia treść z krótkim zanikiem; klik
# w postać z boku też ją wybiera. „Ogranicz ruch”: od razu, z samym zanikiem.
# Kolor snopu = rodzina Maszyny startowej postaci (verdict czerwony, penance zielony, trial biały – barwy promienia
# przywołania Maszyn, MachineSummonFx.colors_for); zablokowana – szary (`ash-light`). Czaszka mocy klasy i gniazda
# w kolorze klasy (PanelCrest.CLASS_COL). Tło po id BG_ID (jedna zmiana przy podmianie).
# UI tylko czyta snapshot (`characters[]`, z `class_power` {effect, max, chance, mult}) i woła `begin_life
# {character}` (enabled / why_disabled z available_actions).
class_name CharacterSelectScreen
extends Control

const BG_ID: StringName = &"bg_char_select"
const BG_DARK := 0.45  # przyciemnienie tła (ink) – makieta: jasność 0,55
const VIGNETTE := {"center": Vector2(0.5, 0.42), "radii": Vector2(0.62, 0.72), "vignette_start": 0.3,
	"vignette_alpha": 0.75, "top_alpha": 0.3, "top_end": 0.12, "bottom_start": 0.7, "bottom_alpha": 0.55}
const CENTER_X := 960.0
## Miejsca w szeregu wg |odległości od środka|: [x od środka, linia stóp, skala ilustracji, jasność].
const SLOTS := [[0.0, 690.0, 1.5, 1.0], [320.0, 640.0, 1.2, 0.42], [660.0, 600.0, 1.05, 0.30],
	[1000.0, 570.0, 0.95, 0.2]]
const FADE_FROM := 2.0  # od tej odległości postać znika (przejście przez brzeg karuzeli)
const SIDE_LOCKED_A := 0.7
const HERO_LOCKED_A := 0.95
const RIM := 0.7
const EDGE := 0.34
const SHADOW_A := [0.86, 0.67]  # cień pod stopami: wybrana / reszta
const STEP_S := 0.25
const UI_Z := 10  # tytuł, strzałki, karta i start nad postaciami (z_index 1 / 4) i snopem (2)
const CARD_OUT_S := 0.1
const CARD_IN_S := 0.15
const CARD := Rect2(380, 704, 1160, 262)
const CARD_BOTTOM := 976.0
const CARD_PAD := Vector2(32, 24)
const LEFT_W := 488
const DIV_X := 532
const RIGHT_X := 564
const RIGHT_W := 564
const NAME_SIZES := [48, 40, 32]
const SKULL_SCALE := 2
const SOCKET := Vector2(16, 24)
const SOCKET_GAP := 8
const BEGIN_Y := 992.0
const UNDERLINE_Y := 56.0
const ARROW_X := [64.0, 1856.0]
const ARROW_Y := 380.0
const ARROW_BOX := Vector2(96, 128)
const DIM_SHADER := preload("res://shaders/char_select_dim.gdshader")
const FIG_SHADER := preload("res://shaders/char_select_figure.gdshader")

var args: Dictionary = {}
var _chars: Array = []
var _sel := 0
var _snap: Dictionary = {}
var _pos := 0.0  # pozycja karuzeli (indeks postaci na środku; ułamek w trakcie przejścia)
var _target := 0.0
var _move: Tween
var _beam_tw: Tween
var _card_tw: Tween
var _row: Control
var _figs: Array = []  # _Fig na postać
var _light: CharSelectLight
var _ui: Control  # warstwa karty i startu (nad szeregiem – postacie mają z_index)
var _card: Control
var _card_bg: Control
var _left: VBoxContainer
var _right: VBoxContainer
var _div: ColorRect
var _begin_btn: Button
var _begin_l: Label
var _underline: ColorRect
var _tut: Label


## Postać w szeregu: cień pod stopami (rysowany) + ilustracja z shaderem (półmrok, sylwetka, rim, kontur).
class _Fig:
	extends Control
	var art: TextureRect
	var mat: ShaderMaterial
	var feet := Vector2.ZERO
	var shadow_w := 0.0
	var shadow_a := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(1920, 1080)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		art = TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mat = ShaderMaterial.new()
		mat.shader = FIG_SHADER
		art.material = mat
		add_child(art)

	func _draw() -> void:
		if shadow_a > 0.0:
			SoftLight.disc(self, feet + Vector2(0, -4), shadow_w, Color(Pal.INK, shadow_a),
				Vector2(1.0, 14.0 / maxf(1.0, shadow_w)))


func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_snap = GameAPI.snapshot()
	_chars = CharBits.characters(_snap)
	var flow: Dictionary = _snap.get("start_flow", {})
	_sel = CharBits.find(_chars, str(args.get("selected", flow.get("selected", ""))))
	_pos = float(_sel)
	_target = _pos
	add_child(_rect(Rect2(0, 0, 1920, 1080), Pal.INK))
	var bg := TextureRect.new()
	bg.texture = UiAssets.texture(BG_ID, Vector2i(1920, 1080))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1920, 1080)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(bg, BG_ID)
	add_child(bg)
	add_child(_rect(Rect2(0, 0, 1920, 1080), Color(Pal.INK, BG_DARK)))
	var dim := _rect(Rect2(0, 0, 1920, 1080), Pal.INK)
	var mat := ShaderMaterial.new()
	mat.shader = DIM_SHADER
	mat.set_shader_parameter(&"ink", Pal.INK)
	for k: String in VIGNETTE:
		mat.set_shader_parameter(StringName(k), VIGNETTE[k])
	dim.material = mat
	add_child(dim)
	_build_row()
	var title := UiBits.label(tr("UI_CHOOSE_CHARACTER"), &"LabelPlaque", Pal.BONE_SHADE)
	title.uppercase = true
	title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	CharBits.text_shadow(title, Pal.INK, 3)
	title.position = Vector2(56, 44)
	title.z_index = UI_Z
	add_child(title)
	# kwestia samouczka FIRST_CHARACTER_SELECT (demona tu nie ma) – wiersz pod tytułem
	_tut = UiBits.label("", &"LabelBody", Pal.BONE_SHADE)
	CharBits.text_shadow(_tut, Pal.INK, 2)
	_tut.position = Vector2(56, 92)
	_tut.size = Vector2(1200, 30)
	_tut.clip_text = true
	_tut.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tut.z_index = UI_Z
	add_child(_tut)
	_ui = Control.new()
	_ui.name = "UI"
	_ui.size = Vector2(1920, 1080)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.z_index = UI_Z
	add_child(_ui)
	_build_card()
	_build_begin()
	for i in 2:
		var a := _arrow(i == 0)
		a.z_index = UI_Z
		add_child(a)
	EventBus.tutorial_shown.connect(_on_tutorial)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _layout_row())
	_apply_light(true)
	_layout_row()
	_fill_card()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _rect(r: Rect2, c: Color) -> ColorRect:
	var cr := ColorRect.new()
	cr.color = c
	cr.position = r.position
	cr.size = r.size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cr


# --- szereg ---

func _build_row() -> void:
	_row = Control.new()
	_row.name = "Row"
	_row.size = Vector2(1920, 1080)
	_row.mouse_filter = Control.MOUSE_FILTER_STOP
	_row.gui_input.connect(_on_row_input)
	add_child(_row)
	TutorialHint.tag(_row, "character_thumbs")  # samouczek modalny (D250)
	_light = CharSelectLight.new()
	_light.size = Vector2(1920, 1080)
	_light.cx = CENTER_X
	_light.feet = float(SLOTS[0][1])
	_light.z_index = 2
	_row.add_child(_light)
	TutorialHint.tag(_light, "character_portrait")
	for c: Dictionary in _chars:
		var f := _Fig.new()
		var unlocked := bool(c.get("unlocked", false))
		var id := StringName(str(c.get("portrait_id" if unlocked else "silhouette_id", "")))
		f.art.texture = UiAssets.texture(id, Vector2i(256, 400))
		UiAssets.apply_filter(f.art, id)
		f.mat.set_shader_parameter(&"ink", Pal.INK)
		f.mat.set_shader_parameter(&"silhouette", 0.0 if unlocked else 1.0)
		f.mat.set_shader_parameter(&"edge_col", Pal.ASH_LIGHT)
		_row.add_child(f)
		_figs.append(f)


## Odległość postaci `i` od środka karuzeli w zakresie [−n/2, n/2).
func _offset(i: int, pos: float) -> float:
	var n := float(_chars.size())
	return fposmod(float(i) - pos + n * 0.5, n) - n * 0.5


## [x, stopy, skala, jasność] dla odległości |o| (liniowo między SLOTS).
static func _slot(o: float) -> Array:
	var a := absf(o)
	var k := mini(int(floor(a)), SLOTS.size() - 2)
	var t := clampf(a - float(k), 0.0, 1.0)
	var s0: Array = SLOTS[k]
	var s1: Array = SLOTS[k + 1]
	return [signf(o) * lerpf(s0[0], s1[0], t), lerpf(s0[1], s1[1], t), lerpf(s0[2], s1[2], t),
		lerpf(s0[3], s1[3], t)]


func _layout_row() -> void:
	var col: Color = _light_colors(_cur())["outer"]
	for i in _figs.size():
		var f: _Fig = _figs[i]
		var c: Dictionary = _chars[i]
		var unlocked := bool(c.get("unlocked", false))
		var o := _offset(i, _pos)
		var s := _slot(o)
		var near := clampf(1.0 - absf(o) * 2.0, 0.0, 1.0)  # 1 na środku, 0 od pół kroku
		var vis := clampf((FADE_FROM + 0.5 - absf(o)) / 0.5, 0.0, 1.0)
		var tex := f.art.texture
		var sz := (Vector2(tex.get_size()) if tex != null else Vector2(256, 400)) * float(s[2])
		var cx := CENTER_X + float(s[0])
		f.art.size = sz
		f.art.position = Vector2(cx - sz.x * 0.5, float(s[1]) - sz.y)
		f.feet = Vector2(cx, float(s[1]))
		f.shadow_w = sz.x * lerpf(0.38, 0.4, near)
		f.shadow_a = lerpf(SHADOW_A[1], SHADOW_A[0], near) * vis
		f.z_index = 4 if absf(o) < 0.5 else 1
		f.visible = vis > 0.0
		var br := float(s[3])
		var alpha := vis * (1.0 if unlocked else lerpf(SIDE_LOCKED_A, HERO_LOCKED_A, near))
		f.mat.set_shader_parameter(&"shade", Color(br, br, br, alpha) if unlocked else Color(1, 1, 1, alpha))
		f.mat.set_shader_parameter(&"rim", RIM * near * _light.power if unlocked else 0.0)
		f.mat.set_shader_parameter(&"rim_col", col)
		f.mat.set_shader_parameter(&"edge", 0.0 if unlocked else EDGE * near)
		f.queue_redraw()


func _on_row_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var best := -1
	var best_o := 99.0
	for i in _figs.size():
		var f: _Fig = _figs[i]
		var o := absf(_offset(i, _pos))
		if f.visible and Rect2(f.art.position, f.art.size).has_point(mb.position) and o < best_o:
			best = i
			best_o = o
	if best >= 0 and best != _sel:
		_go(roundi(_offset(best, _target)))


# --- przejście ---

## Przesuwa karuzelę o `d` miejsc (ujemne – w lewo).
func _step(d: int) -> void:
	if _chars.is_empty():
		return
	_go(d)


func _go(d: int) -> void:
	if d == 0:
		return
	_target = roundf(_target) + float(d)
	_sel = posmod(int(_target), _chars.size())
	if _move != null:
		_move.kill()
	if Settings.reduce_motion:
		_pos = _target
		_layout_row()
		_apply_light(true)
		_swap_card()
		return
	var dur := STEP_S * (1.0 + 0.4 * float(absi(d) - 1))
	_move = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_method(func(v: float) -> void:
		_pos = v
		_layout_row(), _pos, _target, dur)
	_apply_light(false, dur)
	_swap_card()


## Kolory snopu dla postaci: rodzina Maszyny startowej (z danych) → barwy promienia przywołania; zablokowana – szary.
func _light_colors(c: Dictionary) -> Dictionary:
	if not bool(c.get("unlocked", false)):
		return {"outer": Pal.ASH_LIGHT, "core": Pal.ASH_LIGHT, "dust": Pal.ASH_LIGHT, "accent": Pal.ASH_LIGHT}
	var fx := MachineSummonFx.colors_for(light_family(c))
	return {"outer": fx["mantle"], "core": fx["light"], "dust": Pal.BONE, "accent": fx["edge"]}


## Rodzina Maszyny startowej postaci (verdict / penance / trial); brak danych – trial (biały).
static func light_family(c: Dictionary) -> StringName:
	var m := DB.machine(StringName(str(c.get("start_machine", ""))))
	if m != null and m.get("family") != null:
		return StringName(str(m.get("family")))
	return &"trial"


func _apply_light(now: bool, dur := STEP_S) -> void:
	var col := _light_colors(_cur())
	if _beam_tw != null:
		_beam_tw.kill()
	if now:
		_light.set_colors(col["outer"], col["core"], col["dust"])
		_light.power = 1.0
		_layout_row()
		return
	_beam_tw = create_tween().set_trans(Tween.TRANS_SINE)
	_beam_tw.tween_property(_light, "power", 0.0, dur * 0.5).set_ease(Tween.EASE_IN)
	_beam_tw.tween_callback(func() -> void: _light.set_colors(col["outer"], col["core"], col["dust"]))
	_beam_tw.tween_property(_light, "power", 1.0, dur * 0.5).set_ease(Tween.EASE_OUT)
	_beam_tw.tween_callback(_layout_row)


func _swap_card() -> void:
	if _card_tw != null:
		_card_tw.kill()
	_card_tw = create_tween()
	_card_tw.tween_property(_card, "modulate:a", 0.0, CARD_OUT_S * _card.modulate.a)
	_card_tw.tween_callback(_fill_card)
	_card_tw.tween_property(_card, "modulate:a", 1.0, CARD_IN_S)


func _cur() -> Dictionary:
	return _chars[_sel] if _sel < _chars.size() else {}


func _on_tutorial(p: Dictionary) -> void:
	# D250: kwestia modalna idzie przez okno samouczka – bez dubla w wierszu pod tytułem
	if str(p.get("flag", "")) == "FIRST_CHARACTER_SELECT" and not bool(p.get("modal", false)):
		_tut.text = tr(str(p.get("key", "")))


# --- strzałki i start ---

## Strzałka karuzeli: Silkscreen 64 `flesh-dark` (najechanie `bone`) z cieniem 3 `ink`; pole klikania ARROW_BOX.
func _arrow(left: bool) -> Control:
	var b := Button.new()
	b.name = "ArrowLeft" if left else "ArrowRight"
	_flat(b)
	b.focus_mode = Control.FOCUS_NONE
	b.size = ARROW_BOX
	b.position = Vector2(ARROW_X[0 if left else 1] - ARROW_BOX.x * 0.5, ARROW_Y - 24.0)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var l := UiBits.label("<" if left else ">", &"LabelPlaque", Pal.FLESH_DARK)
	l.add_theme_font_size_override(&"font_size", 64)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = ARROW_BOX
	CharBits.text_shadow(l, Pal.INK, 3)
	b.add_child(l)
	b.mouse_entered.connect(func() -> void: l.add_theme_color_override(&"font_color", Pal.BONE))
	b.mouse_exited.connect(func() -> void: l.add_theme_color_override(&"font_color", Pal.FLESH_DARK))
	b.pressed.connect(func() -> void: _step(-1 if left else 1))
	TutorialHint.tag(b, "character_arrows")  # samouczek modalny (D250)
	TutorialHint.tag(b, "character_arrow_left" if left else "character_arrow_right")
	return b


static func _flat(b: Button) -> void:
	for s: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())


## Start życia: sam napis Silkscreen 48 na środku z podkreśleniem 5 px w kolorze snopu (zablokowana – `flesh-dark`,
## bez podkreślenia, z powodem).
func _build_begin() -> void:
	_begin_btn = Button.new()
	_begin_btn.name = "BeginLife"
	_flat(_begin_btn)
	_begin_btn.focus_mode = Control.FOCUS_NONE
	_begin_btn.pressed.connect(_begin)
	_ui.add_child(_begin_btn)
	TutorialHint.tag(_begin_btn, "character_begin")  # samouczek modalny (D250)
	_begin_l = UiBits.label("", &"LabelPlaque", Pal.BONE)
	_begin_l.add_theme_font_size_override(&"font_size", 48)
	_begin_l.uppercase = true
	_begin_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	CharBits.text_shadow(_begin_l, Pal.INK, 3)
	_begin_btn.add_child(_begin_l)
	_underline = _rect(Rect2(0, UNDERLINE_Y, 0, 5), Pal.BONE)
	_begin_btn.add_child(_underline)
	_begin_btn.mouse_entered.connect(func() -> void: _underline.size.y = 8.0)
	_begin_btn.mouse_exited.connect(func() -> void: _underline.size.y = 5.0)


func _fill_begin(c: Dictionary, unlocked: bool) -> void:
	var a := CharBits.action(&"begin_life", "character", str(c.get("id", "")))
	var on := unlocked and bool(a.get("enabled", false))
	var text := ""
	if on:
		var meta: Dictionary = _snap.get("meta", {})
		text = tr("UI_BEGIN_LIFE_FMT").format({"n": CharBits.to_roman(int(meta.get("lives_played", 0)) + 1)})
	else:
		var why := str(a.get("why_disabled", "locked"))
		var goal := _first_goal(c)
		text = tr("WHY_%s" % why.to_upper())
		if goal != "":
			text = tr("UI_CS_LOCKED_FMT").format({"why": text, "goal": goal})
	_begin_l.text = text
	_begin_l.add_theme_color_override(&"font_color", Pal.BONE if on else Pal.FLESH_DARK)
	var f := _begin_l.get_theme_font(&"font")
	var w := f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x if f != null else 600.0
	var box := Vector2(ceilf(w) + 6.0, UNDERLINE_Y + 8.0)
	_begin_btn.size = box
	_begin_btn.position = Vector2(roundf(CENTER_X - box.x * 0.5), BEGIN_Y)
	_begin_l.size = box
	_underline.size = Vector2(ceilf(w), 5.0)
	_underline.color = _light_colors(c)["accent"]
	_underline.visible = on
	_begin_btn.disabled = not on
	_begin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	_begin_btn.tooltip_text = "" if on else tr("WHY_%s" % str(a.get("why_disabled", "locked")).to_upper())


## Pierwszy niespełniony cel – krótko (`PLAY 2 LIVES`), do napisu zablokowanego startu.
func _first_goal(c: Dictionary) -> String:
	for g: Dictionary in c.get("goals", []):
		if bool(g.get("met", false)):
			continue
		var kind := str(g.get("kind", ""))
		var key: String = {"lives_played": "UI_GOAL_LIVES_SHORT", "recruited_total": "UI_GOAL_RECRUITED_SHORT",
			"best_life_s": "UI_GOAL_SURVIVE_SHORT", "best_years": "UI_GOAL_YEARS_SHORT"}.get(kind, "")
		if key != "":
			return tr(key).format({"target": CharBits.goal_value(kind, float(g.get("target", 0.0)))})
	return ""


func _begin() -> void:
	var c := _cur()
	var a := CharBits.action(&"begin_life", "character", str(c.get("id", "")))
	if bool(c.get("unlocked", false)) and bool(a.get("enabled", false)):
		GameAPI.decide({"id": "begin_life", "params": {"character": str(c.get("id", ""))}})


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo() or not event.is_pressed():
		return
	var k := event as InputEventKey
	if k != null:
		match k.keycode:
			KEY_LEFT, KEY_A, KEY_Q:
				_step(-1)
			KEY_RIGHT, KEY_D, KEY_E:
				_step(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_begin()
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		if event.is_action_pressed(&"ui_left"):
			_step(-1)
		elif event.is_action_pressed(&"ui_right"):
			_step(1)
		elif event.is_action_pressed(&"ui_accept"):
			_begin()
		else:
			return
		get_viewport().set_input_as_handled()


# --- karta ---

## Karta 1160 wys. ≥ 262: tło `void`, ramka 3 `ink`, wewnętrzna linia 2 `panel`, akcent 4 px u góry w kolorze
## snopu; lewa kolumna (postać) 488, kreska 2 `panel`, prawa (MOC KLASY) 564.
func _build_card() -> void:
	_card = Control.new()
	_card.name = "Card"
	_card.position = CARD.position
	_card.size = CARD.size
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_card)
	TutorialHint.tag(_card, "character_info")  # samouczek modalny (D250)
	_card_bg = Control.new()
	_card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_bg.draw.connect(_draw_card_bg)
	_card.add_child(_card_bg)
	_div = _rect(Rect2(DIV_X, CARD_PAD.y, 2, CARD.size.y - 2 * CARD_PAD.y), Pal.PANEL)
	_card.add_child(_div)
	_left = UiBits.vbox(0)
	_left.position = CARD_PAD
	_left.custom_minimum_size = Vector2(LEFT_W, 0)
	_card.add_child(_left)
	_right = UiBits.vbox(0)
	_right.position = Vector2(RIGHT_X, CARD_PAD.y)
	_right.custom_minimum_size = Vector2(RIGHT_W, 0)
	_card.add_child(_right)


func _draw_card_bg() -> void:
	var r := Rect2(Vector2.ZERO, _card.size)
	var ci := _card_bg
	ci.draw_rect(r, Pal.VOID)
	ci.draw_rect(r.grow(-1.5), Pal.INK, false, 3.0)
	ci.draw_rect(r.grow(-6), Pal.PANEL, false, 2.0)
	ci.draw_rect(Rect2(3, 3, r.size.x - 6, 4), _light_colors(_cur())["accent"])


func _fill_card() -> void:
	var c := _cur()
	var unlocked := bool(c.get("unlocked", false))
	UiBits.clear(_left)
	UiBits.clear(_right)
	if unlocked:
		_fill_left(c)
	else:
		_fill_left_locked(c)
	_fill_power(c, unlocked)
	_fill_begin(c, unlocked)
	_fit_card.call_deferred()


## Wysokość karty z treści (≥ 262), dół najwyżej na CARD_BOTTOM.
func _fit_card() -> void:
	if not is_inside_tree():
		return
	var h := maxf(_left.get_combined_minimum_size().y, _right.get_combined_minimum_size().y) + 2.0 * CARD_PAD.y
	h = maxf(CARD.size.y, ceilf(h))
	_card.size = Vector2(CARD.size.x, h)
	_card.position.y = minf(CARD.position.y, CARD_BOTTOM - h)
	_card_bg.size = _card.size
	_div.size.y = h - 2.0 * CARD_PAD.y
	_card_bg.queue_redraw()


func _gap(h: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _hgap(w: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(w, 0)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _silk(text: String, size: int, col: Color, shadow := false) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", size)
	l.uppercase = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if shadow:
		CharBits.text_shadow(l, Pal.INK, 3)
	return l


func _body(text: String, col: Color, w: int) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)
	return l


## Imię 48 (dłuższe – 40 / 32, by zmieściło się obok stylu) + `· STYL` 16 `flesh`.
func _name_row(name_text: String, style: String) -> Control:
	var row := UiBits.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var st := _silk(style, 16, Pal.FLESH)
	var f := _begin_l.get_theme_font(&"font")  # Silkscreen (etykieta w drzewie)
	var sw := f.get_string_size(style.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if f != null else 0.0
	var size: int = NAME_SIZES[-1]
	for s: int in NAME_SIZES:
		if f == null or f.get_string_size(name_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x \
				<= LEFT_W - sw - 24:
			size = s
			break
	var nl := _silk(name_text, size, Pal.BONE, true)
	row.add_child(nl)
	if style != "":
		st.size_flags_vertical = Control.SIZE_SHRINK_END
		var box := UiBits.vbox(0)
		box.add_child(st)
		box.add_child(_gap(maxi(0, int(size * 0.18))))
		box.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(box)
	return row


func _fill_left(c: Dictionary) -> void:
	var style := str(c.get("style_key", ""))
	var name_text := tr(str(c.get("name_key", "")))
	_left.add_child(_name_row(name_text, "· " + tr(style) if style != "" else ""))
	_left.add_child(_gap(12))
	_left.add_child(_body(tr(str(c.get("motto_key", ""))), Pal.BONE_SHADE, LEFT_W))
	_left.add_child(_gap(14))
	var cid := str(c.get("id", "")).to_upper()
	var any := false
	for kind: String in ["boon", "bane"]:
		var kargs: Dictionary = c.get(kind + "_args", {})
		var pre := "UI_CS_%s_%s" % [cid, kind.to_upper()]
		if (c.get(kind, []) as Array).is_empty():
			continue
		any = true
		if _has_key(pre + "_VAL"):
			_left.add_child(_mod_row(kind == "boon", CharBits.tr_key(pre + "_VAL", kargs),
				CharBits.tr_key(pre + "_LBL", kargs), CharBits.tr_key(pre + "_SUB", kargs) if _has_key(pre + "_SUB")
				else ""))
		else:  # brak skrótu – pełne zdanie z danych postaci
			var t := _body(CharBits.tr_key(str(c.get(kind + "_key", "")), kargs), Pal.BONE_SHADE, LEFT_W - 20)
			_left.add_child(_mod_wrap(kind == "boon", t))
		_left.add_child(_gap(10))
	if not any:
		_left.add_child(_silk(tr("UI_CS_NO_MODS"), 16, Pal.FLESH))


func _has_key(key: String) -> bool:
	return TranslationServer.translate(key) != key


## Wiersz plusa / minusa: pasek 5×32 (`bone-shade` / `scab`), liczba 32 `bone`, nazwa 16 i dopisek Pixelify `flesh`.
func _mod_row(boon: bool, val: String, lbl: String, sub: String) -> Control:
	var row := UiBits.hbox(0)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var stripe := _rect(Rect2(), Pal.BONE_SHADE if boon else Pal.SCAB)
	stripe.custom_minimum_size = Vector2(5, 32)
	stripe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(stripe)
	row.add_child(_hgap(15))
	var v := _silk(val, 32, Pal.BONE, true)
	v.custom_minimum_size = Vector2(120, 0)
	row.add_child(v)
	row.add_child(_hgap(20))
	var col := UiBits.vbox(0)
	col.add_child(_silk(lbl, 16, Pal.BONE_SHADE))
	if sub != "":
		var s := UiBits.label(sub, &"LabelBody", Pal.FLESH)
		s.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		col.add_child(s)
	row.add_child(col)
	return row


func _mod_wrap(boon: bool, t: Label) -> Control:
	var row := UiBits.hbox(15)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var stripe := _rect(Rect2(), Pal.BONE_SHADE if boon else Pal.SCAB)
	stripe.custom_minimum_size = Vector2(5, 28)
	stripe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(stripe)
	row.add_child(t)
	return row


## Zablokowana: `???`, zagadka, `UNLOCK · ANY ONE OF` i cele z paskiem postępu (liczby z systemu).
func _fill_left_locked(c: Dictionary) -> void:
	_left.add_child(_silk("???", 48, Pal.BONE, true))
	_left.add_child(_gap(12))
	var hint := str(c.get("locked_hint_key", ""))
	_left.add_child(_body(tr(hint) if hint != "" else tr("UI_LOCKED_DESC"), Pal.BONE_SHADE, LEFT_W))
	var goals: Array = c.get("goals", [])
	if goals.is_empty():
		return
	_left.add_child(_gap(14))
	var head := "UI_UNLOCK"
	if goals.size() >= 2:
		head = "UI_ANY_ONE_OF" if str(c.get("mode", "")) == "any" else "UI_ALL_OF"
	_left.add_child(_silk(tr(head), 16, Pal.FLESH))
	for g: Dictionary in goals:
		_left.add_child(_gap(10))
		_left.add_child(_meter(g))


## Cel: nazwa 16 `bone-shade` + wartość 16 `bone` po prawej, pasek 14 (`void-deep`, obrys 2 `ink`, wypełnienie
## `flesh` z odstępem 3). UI liczy tylko proporcję paska z current / target.
func _meter(g: Dictionary) -> Control:
	var kind := str(g.get("kind", ""))
	var cur := float(g.get("current", 0.0))
	var target := float(g.get("target", 0.0))
	var key: String = {"lives_played": "UI_GOAL_LIVES_SHORT", "recruited_total": "UI_GOAL_RECRUITED_SHORT",
		"best_life_s": "UI_GOAL_SURVIVE_SHORT", "best_years": "UI_GOAL_YEARS_SHORT"}.get(kind, "")
	var col := UiBits.vbox(4)
	var row := UiBits.hbox(12)
	var nl := _silk(tr(key).format({"target": CharBits.goal_value(kind, target)}) if key != "" else kind,
		16, Pal.BONE_SHADE)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(nl)
	var shown := minf(cur, target) if target > 0.0 else cur
	row.add_child(_silk("%s / %s" % [CharBits.goal_value(kind, shown), CharBits.goal_value(kind, target)], 16,
		Pal.BONE))
	col.add_child(row)
	var prog := 1.0 if bool(g.get("met", false)) else (clampf(cur / target, 0.0, 1.0) if target > 0.0 else 0.0)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(LEFT_W - 18, 14)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, bar.size)
		bar.draw_rect(r, Pal.VOID_DEEP)
		bar.draw_rect(r.grow(-1), Pal.INK, false, 2.0)
		bar.draw_rect(Rect2(3, 3, roundf((r.size.x - 6) * prog), r.size.y - 6), Pal.FLESH))
	col.add_child(bar)
	return col


## MOC KLASY: czaszka (emblemat klasy ×2, oczy w kolorze klasy), nazwa 32, opis, gniazda ładunku; zablokowana –
## ciemna czaszka, `???`, „ujawni się po odblokowaniu”, szare gniazda. Pod spodem Maszyna startowa.
func _fill_power(c: Dictionary, unlocked: bool) -> void:
	var cid := str(c.get("id", ""))
	var cp: Dictionary = c.get("class_power", {})
	var ccol: Color = PanelCrest.CLASS_COL.get(StringName(cid), Pal.BONE)
	_right.add_child(_silk(tr("UI_CS_CLASS_POWER"), 16, Pal.FLESH))
	_right.add_child(_gap(10))
	var row := UiBits.hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(_skull(cid, unlocked, ccol))
	var col := UiBits.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tw := RIGHT_W - 52 * SKULL_SCALE - 24
	var n := int(cp.get("max", 0))
	if unlocked and not cp.is_empty():
		var k := "UI_CREST_%s" % cid.to_upper()
		col.add_child(_silk(tr(k + "_NAME"), 32, Pal.BONE, true))
		col.add_child(_gap(8))
		var desc := tr(k + "_DESC").format({"p": roundi(float(cp.get("chance", 0.0)) * 100.0),
			"mult": DB.whole_num(float(cp.get("mult", 2.0)))})
		col.add_child(_body(desc, Pal.BONE_SHADE, tw))
		col.add_child(_gap(10))
		col.add_child(_sockets(n, ccol, tr("UI_CS_CHARGES_FMT").format({"n": n})))
	else:
		col.add_child(_silk("???", 32, Pal.BONE_SHADE, true))
		col.add_child(_gap(8))
		col.add_child(_body(tr("UI_CS_POWER_HIDDEN"), Pal.FLESH, tw))
		col.add_child(_gap(10))
		col.add_child(_sockets(n, Pal.ASH_LIGHT, ""))
	row.add_child(col)
	_right.add_child(row)
	if not unlocked:
		return
	var mdef := DB.machine(StringName(str(c.get("start_machine", ""))))
	if mdef == null:
		return
	_right.add_child(_gap(14))
	var srow := UiBits.hbox(12)
	srow.alignment = BoxContainer.ALIGNMENT_BEGIN
	srow.add_child(CharBits.machine_icon(mdef, Vector2(36, 36)))
	srow.add_child(_silk(tr("UI_CS_STARTS_WITH_FMT").format({"machine": tr(str(mdef.get("name_key")))}), 16,
		Pal.FLESH))
	_right.add_child(srow)


## Emblemat klasy (`panel_crest_<id>_lit`, pixel art ×2) z poświatą oczu w kolorze klasy; zablokowana – sylwetka
## `void-2` (shader postaci, bez poświaty).
func _skull(cid: String, unlocked: bool, ccol: Color) -> Control:
	var id := StringName("panel_crest_%s_lit" % cid)
	var sz := Vector2(52, 60) * SKULL_SCALE
	var box := Control.new()
	box.custom_minimum_size = sz
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unlocked:
		var glow := Control.new()
		glow.size = sz
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = add
		glow.draw.connect(func() -> void:
			SoftLight.disc(glow, Vector2(sz.x * 0.5, sz.y * 0.55), sz.x * 0.46, Color(ccol, 0.5),
				Vector2(1.0, 0.42)))
		box.add_child(glow)
	var t := TextureRect.new()
	t.texture = UiAssets.texture(id, Vector2i(52, 60))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = sz
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not unlocked:
		var m := ShaderMaterial.new()
		m.shader = FIG_SHADER
		m.set_shader_parameter(&"silhouette", 1.0)
		m.set_shader_parameter(&"ink", Pal.VOID_2)
		t.material = m
	box.add_child(t)
	return box


## Gniazda ładunku: `n` × 16×24 (`void-deep`, obrys 2 `ink`, wewnętrzna ramka 2 w kolorze), podpis 16 obok.
func _sockets(n: int, col: Color, caption: String) -> Control:
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var w := maxf(0.0, n * (SOCKET.x + SOCKET_GAP) - SOCKET_GAP)
	var s := Control.new()
	s.custom_minimum_size = Vector2(w, SOCKET.y)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void:
		for i in n:
			var r := Rect2(Vector2(i * (SOCKET.x + SOCKET_GAP), 0), SOCKET)
			s.draw_rect(r, Pal.VOID_DEEP)
			s.draw_rect(r.grow(-1), Pal.INK, false, 2.0)
			s.draw_rect(r.grow(-4), col, false, 2.0))
	row.add_child(s)
	if caption != "":
		var l := _silk(caption, 16, Pal.BONE_SHADE)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	return row
