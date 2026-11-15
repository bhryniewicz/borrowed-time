# Koniec gry (M9, D11, L1; E5 – v3 1:1, D189; spec docs/grafika/ekrany/game_end.md). Pełny ekran, czas stoi
# (pauza `game_end` z systemu). Dwie plansze:
#   1. THE CIRCLE IS CLOSED (render v3 `rendered/gameend`, `gameend-1/-2`): tło niszy z kotarą (`game_end_bg`, cover,
#      przygaszone), po prawej cała postać demona w fazie `run.demon_phase` (`demon_veiled_full_p3`, 600×960), po lewej
#      tytuł (hd-timer `alarm`, cień `scab`), zdanie, linia `YEARS 100 / 100 · CIRCLE I PAID`, rząd zablokowanych
#      Ostatnich Kajdan (`final_cards`, kafel v3 z kłódką w ramce `alarm` + nazwa), przycisk `CONTINUE` (decyzja autora)
#      (najpierw obowiązkowa plansza 2, z niej `continue_end`); na dole awatar demona + dymek z kwestiami
#      `DEMON_END_1..2`
#      (`1 / 2`, klik – dalej; pisanie +1 znak co 30 ms, usta `demon_avatar_angry_talk_p<n>`).
#   2. Plansza Kręgu (render v3 `gameend-3`, `circle`): plakietka `NEW CIRCLE UNLOCKED`, znak Kręgu, `CIRCLE II`,
#      `THRESHOLD 125 YEARS`, zasada Kręgu, 4 kafle progów Niepokoju następnego Kręgu (oko etapu, `20%`, liczba Kajdan,
#      nazwa etapu, zdanie), dymek demona i `CONTINUE · DESCEND` → napisy końcowe (CreditsRoll, Z17/D211) →
#      `continue_end`.
# Dane: `run.years_state.end` (API.md §4.7: payload `game_won` + `worn_cards`, `final_cards`, `stage_pcts_next`,
# `stage_counts_next`…); Piwnica podaje payload `game_won` w `setup()` (rezerwa), probe – `set_view(v)`. UI nic nie
# liczy: procenty i liczby tylko formatuje (TextFmt). reduce_motion – cały tekst, bez ruchu ust.
class_name GameEndScreen
extends Control

const BG_DIM := 0.55
const DEMON := Vector2(600, 960)
const DEMON_AT := Vector2(1180, 84)  # px ekranu 1920×1080 (kotwica w środku – aspect `expand`)
const LEFT := 160
const TILE := 112
const AVATAR := Vector2(112, 112)
const SPEECH_W := 820
const SPEECH_AT := Vector2(64, 900)
const CIRCLE_PX := 220
const STAGE_TILE := Vector2(224, 236)

var view: Dictionary = {}
var _line_i := 0
var _shown_line := -1
var _phase := 3
var _avatar: TextureRect
var _avatar_anim := UiAnim.new()
var _type_t := 0.0
var _typing := false
var _scene: Control
var _circle: Control
var _line: Label
var _step: Label
var _buttons: Control
var _roll: CreditsRoll = null


func setup(args: Dictionary) -> void:
	view = args.duplicate()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var live_end: Dictionary = ShackleBits.years_state().get("end", {})
	if not live_end.is_empty():
		var phase_v: Variant = view.get("phase", null)
		view.merge(live_end, true)
		if phase_v != null:
			view["phase"] = phase_v
	_phase = ShackleBits.demon_phase(view, 3)
	var base := ColorRect.new()
	base.color = Pal.INK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var bg_id := UiAssets.blood_variant(&"game_end_bg")  # G8: `_reduced` bez krwi
	var bs := UiAssets.texture(bg_id).get_size()
	var cover := maxf(1920.0 / bs.x, 1080.0 / bs.y)
	var bg := UiAssets.boxed(bg_id, (bs * cover).round())
	_place(bg, Vector2(960, 540) - bg.size * 0.5)
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(Pal.VOID, BG_DIM)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_scene = _layer()
	_circle = _layer()
	add_child(_avatar_anim)
	_build()
	ScreenFit.attach(self)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _build() -> void:
	UiBits.clear(_scene)
	UiBits.clear(_circle)
	_shown_line = -1
	_build_scene()
	_build_circle()
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_build()


func _process(delta: float) -> void:
	if not _typing:
		return
	_type_t += delta
	_typing = ShackleBits.type_step(_line, _type_t)
	if not _typing:
		_talk(false)


## Usta demona w awatarze: taśma fazy (`demon_avatar_angry_talk[_p2|_p3]`) w czasie pisania, potem miniatura v3.
func _talk(on: bool) -> void:
	if _avatar == null:
		return
	if on and UiAssets.show_in(_avatar, _avatar_anim, ShackleBits.demon_anim("demon_avatar_angry_talk", _phase),
			AVATAR):
		return
	_avatar_anim.stop()
	UiAssets.fit(_avatar, UiAssets.blood_variant(ShackleBits.demon_art("demon_veiled_mini_angry", _phase)), AVATAR)


## Widok: lines [klucze], circle, next_circle, unlocked, threshold, threshold_next, years_peak, rule_key, rule_args,
## final_cards / worn_cards, stage_pcts_next, stage_counts_next, demon_phase; `phase` = `scene` / `circle`.
func set_view(v: Dictionary) -> void:
	view = v
	_line_i = 0
	if is_node_ready():
		_phase = ShackleBits.demon_phase(view, 3)
		_build()


func _apply() -> void:
	var lines: Array = view.get("lines", [])
	var circle_phase := str(view.get("phase", "scene")) == "circle"
	_scene.visible = not circle_phase
	_circle.visible = circle_phase
	_buttons.visible = lines.is_empty() or _line_i >= lines.size() - 1 or circle_phase
	if lines.is_empty():
		return
	_line_i = clampi(int(view.get("line", _line_i)), 0, lines.size() - 1)
	_line.text = CardBits.tr_or(str(lines[_line_i]), "")
	if _line_i != _shown_line and not circle_phase:
		_shown_line = _line_i
		_type_t = 0.0
		_typing = ShackleBits.type_step(_line, 0.0)
		_talk(_typing)
	_step.text = "%d / %d" % [_line_i + 1, lines.size()]
	_buttons.visible = _line_i >= lines.size() - 1


# --- plansza 1: THE CIRCLE IS CLOSED ---------------------------------------------------------------------------

func _build_scene() -> void:
	var demon := UiAssets.boxed(UiAssets.blood_variant(ShackleBits.demon_art("demon_veiled_full", _phase)), DEMON)
	_place(demon, DEMON_AT)
	_scene.add_child(demon)
	var col := UiBits.vbox(14)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(col, Vector2(LEFT, 250))
	_scene.add_child(col)
	var title := UiBits.label(tr("UI_END_CLOSED"), &"LabelTimer", Pal.ALARM)
	title.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	title.uppercase = true
	col.add_child(title)
	col.add_child(UiBits.label(tr("UI_END_CLOSED_SUB"), &"LabelBody", Pal.BONE_SHADE))
	var meta := UiBits.label(tr("UI_END_META_FMT").format({
		"n": TextFmt.fmt(floorf(float(view.get("years_peak", view.get("years", 0)))), "int"),
		"max": TextFmt.fmt(view.get("threshold", 0), "num"),
		"c": ShackleBits.roman(int(view.get("circle", 1)))}), &"LabelLabel", Pal.FLESH)
	meta.uppercase = true
	col.add_child(meta)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	var row := UiBits.hbox(28)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var cards: Array = view.get("final_cards", [])
	if cards.is_empty():
		cards = view.get("worn_cards", [])
	for s: Dictionary in cards:
		row.add_child(_final_tile(s))
	col.add_child(row)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 16)
	col.add_child(gap2)
	_buttons = UiBits.hbox(20)
	_buttons.alignment = BoxContainer.ALIGNMENT_BEGIN
	# E5b: plansza Kręgu obowiązkowa – `CONTINUE` najpierw pokazuje Krąg, `continue_end` dopiero z planszy
	# (bez następnego Kręgu – od razu `continue_end`).
	var to_tree := _button(tr("UI_END_CONTINUE"), &"ButtonPrimary", Vector2(420, 64))
	to_tree.pressed.connect(_to_circle if int(view.get("next_circle", 0)) > 0 else _continue)
	_buttons.add_child(to_tree)
	col.add_child(_buttons)
	_scene.add_child(_speech_row(true))


## Kafel Ostatnich Kajdan: ilustracja v3 z kłódką w ramce `alarm` + nazwa pod spodem; podpowiedź `CANNOT BE BROKEN`.
func _final_tile(s: Dictionary) -> Control:
	var c := UiBits.vbox(8)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := SchemBits.box(Pal.VOID_2, 3, Vector4(4, 4, 4, 4), Pal.ALARM if bool(s.get("is_final", true)) else Pal.BLOOD)
	box.add_child(UiAssets.boxed(ShackleBits.icon_id(s), Vector2(TILE, TILE)))
	box.tooltip_text = ShackleBits.tooltip(s, 0)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(box)
	var n := UiBits.label(ShackleBits.shackle_name(s), &"LabelLabel", Pal.BONE_SHADE)
	n.uppercase = true
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD
	n.custom_minimum_size = Vector2(TILE + 32, 0)
	c.add_child(n)
	return c


## Awatar demona (ramka `PanelAvatar`) + dymek: na planszy 1 kwestie `lines` (klikalny, `1 / 2`), na planszy Kręgu
## jedno zdanie `UI_CIRCLE_SAY`.
func _speech_row(main: bool) -> Control:
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_place(row, SPEECH_AT)
	var av := UiBits.panel(&"PanelAvatar")
	var pic := UiAssets.boxed(UiAssets.blood_variant(ShackleBits.demon_art("demon_veiled_mini_angry", _phase)), AVATAR)
	av.add_child(pic)
	row.add_child(av)
	var sp := UiBits.panel(&"PanelSpeech")
	sp.custom_minimum_size = Vector2(SPEECH_W if main else 640, 0)
	sp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var col := UiBits.vbox(8)
	var who := UiBits.hbox(8)
	var w := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(w)
	col.add_child(who)
	var l := UiBits.label("" if main else tr("UI_CIRCLE_SAY"), &"LabelSpeech")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2((SPEECH_W if main else 640) - 48, 0)
	col.add_child(l)
	sp.add_child(col)
	row.add_child(sp)
	if main:
		_avatar = pic
		_avatar_anim.target = pic
		_step = UiBits.label("", &"LabelSpeechWho")
		who.add_child(_step)
		_line = l
		RoomBits.clickable(sp, _next_line)
	return row


# --- plansza 2: Krąg ---------------------------------------------------------------------------------------------

func _build_circle() -> void:
	var n := int(view.get("next_circle", 0))
	var col := UiBits.vbox(12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size = Vector2(1200, 0)
	_place(col, Vector2(360, 150))
	_circle.add_child(col)
	var tag := SchemBits.box(Pal.SCAB, 3, Vector4(12, 4, 12, 4))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tl := UiBits.label(tr("UI_NEW_CIRCLE_UNLOCKED") if bool(view.get("unlocked", true)) else \
		tr("UI_CIRCLE_AWAITS_FMT").format({"n": ShackleBits.roman(n)}), &"LabelLabel", Pal.BONE)
	tl.uppercase = true
	tag.add_child(tl)
	col.add_child(tag)
	var em := UiAssets.boxed(&"icon_circle", Vector2(CIRCLE_PX, CIRCLE_PX))
	em.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(em)
	var name_l := UiBits.label(tr("UI_CIRCLE_FMT").format({"n": ShackleBits.roman(n)}), &"LabelTimer", Pal.BONE)
	name_l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_l)
	var th := UiBits.hbox(10)
	th.alignment = BoxContainer.ALIGNMENT_CENTER
	th.add_child(UiAssets.boxed(&"icon_years", Vector2(16, 24)))
	var thl := UiBits.label(tr("UI_CIRCLE_THRESHOLD_FMT").format({"n": TextFmt.fmt(view.get("threshold_next", 0),
		"num")}), &"LabelLabel", Pal.BONE_SHADE)
	thl.uppercase = true
	th.add_child(thl)
	col.add_child(th)
	var rule := UiBits.label(CardBits.tr_or(str(view.get("rule_key", "CIRCLE_%d_RULE" % n)), "",
		ShackleBits.fmt_args(view.get("rule_args", {}))), &"LabelBody", Pal.BONE_SHADE)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	col.add_child(gap)
	var pcts: Array = view.get("stage_pcts_next", [])
	var tiles := UiBits.hbox(36 if pcts.size() <= 4 else 16)  # D244: 6 kafli (6 × 224 + 5 × 16) mieści się w 1920
	tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	var counts: Array = view.get("stage_counts_next", [])
	for i in pcts.size():
		tiles.add_child(_stage_tile(i + 1, pcts[i], int(counts[i]) if i < counts.size() else 0, i == pcts.size() - 1))
	col.add_child(tiles)
	_circle.add_child(_speech_row(false))
	var go := _button(tr("UI_END_DESCEND"), &"ButtonPrimary", Vector2(420, 64))
	go.pressed.connect(_continue)
	_place(go, Vector2(1436, 924))
	_circle.add_child(go)


## Kafel progu Niepokoju następnego Kręgu: oko etapu, procent Progu (TextFmt `pct`), liczba Kajdan, nazwa etapu
## (plakietka), zdanie demona. Ostatni etap – ramka `alarm` (zagrożenie: Ostatnie Kajdany blisko).
func _stage_tile(stage: int, pct: Variant, count: int, last: bool) -> Control:
	var box := SchemBits.box(Pal.VOID_2, 3, Vector4(12, 14, 12, 14), Pal.ALARM if last else Pal.PANEL)
	box.custom_minimum_size = STAGE_TILE
	var c := UiBits.vbox(8)
	var eye := UiAssets.boxed(ShackleBits.unrest_icon(stage), Vector2(40, 40))
	eye.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(eye)
	var p := UiBits.label("%s%%" % TextFmt.fmt(pct, "pct"), &"LabelPlaque", Pal.BONE)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(p)
	var k := UiBits.label(tr("UI_CIRCLE_STAGE_SHACKLES_FMT" if count != 1 else "UI_CIRCLE_STAGE_SHACKLE_FMT").format(
		{"n": count}), &"LabelLabel", Pal.FLESH)
	k.uppercase = true
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(k)
	var tag := SchemBits.box(Pal.VOID, 3, Vector4(8, 2, 8, 2), Pal.PANEL)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.add_child(UiBits.label(ShackleBits.unrest_name(stage), &"LabelLabel", Pal.BONE_SHADE))
	c.add_child(tag)
	var fl := UiBits.label(tr("UI_UNREST_LINE_%d" % stage), &"LabelBody", Pal.BONE_SHADE)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fl.autowrap_mode = TextServer.AUTOWRAP_WORD
	c.add_child(fl)
	box.add_child(c)
	return box


func _button(text: String, variation: StringName, sz: Vector2) -> Button:
	var b := Button.new()
	b.theme_type_variation = variation
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.custom_minimum_size = sz
	return b


func _next_line() -> void:
	if _typing:  # klik w pisany dymek – cały tekst
		_typing = false
		_line.visible_characters = -1
		_talk(false)
		return
	var lines: Array = view.get("lines", [])
	if _line_i < lines.size() - 1:
		view["line"] = _line_i + 1
		_apply()


func _to_circle() -> void:
	_typing = false
	_talk(false)
	view["phase"] = "circle"
	_apply()


## Z17 (D211): CONTINUE · DESCEND po planszy Kręgu najpierw puszcza napisy końcowe (CreditsRoll); ich koniec albo
## CONTINUE = `continue_end`.
func _continue() -> void:
	if _roll != null:
		return
	_roll = CreditsRoll.new()
	_roll.name = "CreditsRoll"
	_roll.finished.connect(func() -> void: GameAPI.decide({"id": "continue_end"}))
	add_child(_roll)


## Pozycja w px ekranu 1920×1080 względem środka (aspect `expand` – treść zostaje na środku przy innych proporcjach).
static func _place(c: Control, at: Vector2) -> void:
	var sz := c.size if c.size != Vector2.ZERO else c.custom_minimum_size
	var off := at - Vector2(960, 540)
	c.anchor_left = 0.5
	c.anchor_top = 0.5
	c.anchor_right = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y
