# Koniec gry (M9, D11, L1; 03_ekrany §18 „w stylu Końca życia”; spec docs/grafika/ekrany/game_end.md).
# Dwie części na jednym ekranie (pełny ekran, czas stoi – stan `game_won`):
#   1. scenka: tło Końca życia (`game_end_bg` ×3 – robocze = `life_summary_bg`), demon zdenerwowany ×4
#      (`demon_counter_angry`, 296×320) na środku, duży dymek z kwestią `DEMON_END_1..2` (Projektant) i `1 / 2 ·
#      CLICK · NEXT`; po drugiej kwestii przycisk `A DEAL IS A DEAL`. Kwestie przełącza UI (prezentacja, bez reguł).
#   2. `NEW CIRCLE UNLOCKED` (Silkscreen 64 `alarm`, cień `scab`) na karcie 1424×880 (`PanelCardSummary`):
#      lewa kolumna – znak Kręgu ×4, `CIRCLE II` (hd-plaque), `THRESHOLD 125 YEARS` i zasada Kręgu
#      (`CIRCLE_<n>_RULE`); środek – 4 kafle statystyk (czas życia, lata, Kajdany, życie); prawa – napisy (prosta
#      lista); stopka `CONTINUE` → `GameAPI.decide(continue_end)` → podsumowanie życia (Blizny) → nowe życie.
# Dane: payload zdarzenia `game_won` (API.md §3 M9) – Piwnica podaje go w `setup()` przy `screen_opened {game_end}`;
# probe – `set_view(v)`. Nic nie liczy (zasada Kręgu: `rule_key` + `rule_args` przez TextFmt). Gdy Krąg nie był
# nowy (`unlocked: false`) – tytuł `CIRCLE n AWAITS`. Dymek pisze się (+1 znak co 30 ms), demon zdenerwowany mówi
# (`demon_counter_angry_talk`) tylko w czasie pisania; reduce_motion – cały tekst, bez ruchu ust.
class_name GameEndScreen
extends Control

const CARD := Vector2(1424, 880)
const DEMON_SCALE := 4
const BUBBLE_W := 1000
const DEMON_FRAME := Vector2i(74, 81)  # kadr taśmy `demon_counter` (angry_talk)

var view: Dictionary = {}
var _line_i := 0
var _shown_line := -1
var _demon: TextureRect
var _demon_anim := UiAnim.new()
var _type_t := 0.0
var _typing := false
var _scene: Control
var _circle: Control
var _line: Label
var _step: Label
var _deal: Button


func setup(args: Dictionary) -> void:
	view = args.duplicate()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var base := ColorRect.new()
	base.color = Pal.INK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var bg := UiAssets.sprite(&"game_end_bg", 3)
	_anchor_center(bg, -bg.size * 0.5)
	add_child(bg)
	_scene = Control.new()
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scene)
	_circle = Control.new()
	_circle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_circle)
	add_child(_demon_anim)
	_build_scene()
	_build_circle()
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiBits.clear(_scene)
		UiBits.clear(_circle)
		_shown_line = -1
		_build_scene()
		_build_circle()
		_apply()


func _process(delta: float) -> void:
	if not _typing:
		return
	_type_t += delta
	_typing = ShackleBits.type_step(_line, _type_t)
	if not _typing:
		_talk(false)


## Usta demona: `demon_counter_angry_talk` (74×81 ×4) w czasie pisania, potem statyczny `demon_counter_angry`.
func _talk(on: bool) -> void:
	if on and UiAssets.show_art(_demon, _demon_anim, &"demon_counter_angry_talk", DEMON_SCALE, DEMON_FRAME):
		return
	_demon_anim.stop()
	UiAssets.set_sprite(_demon, &"demon_counter_angry", DEMON_SCALE)


## Widok: lines [klucze kwestii], circle (wygrany), next_circle, threshold_next, rule_key, time_s, years_peak,
## shackles (liczba), life; `phase` = `scene` / `circle` (start – scenka; probe może wejść od razu w `circle`).
func set_view(v: Dictionary) -> void:
	view = v
	_line_i = 0
	_shown_line = -1
	if is_node_ready():
		UiBits.clear(_scene)
		UiBits.clear(_circle)
		_build_scene()
		_build_circle()
		_apply()


func _apply() -> void:
	var lines: Array = view.get("lines", [])
	var circle_phase := str(view.get("phase", "scene")) == "circle"
	_scene.visible = not circle_phase
	_circle.visible = circle_phase
	if lines.is_empty():
		return
	_line_i = clampi(int(view.get("line", _line_i)), 0, lines.size() - 1)
	_line.text = CardBits.tr_or(str(lines[_line_i]), "")
	if _line_i != _shown_line and not circle_phase:
		_shown_line = _line_i
		_type_t = 0.0
		_typing = ShackleBits.type_step(_line, 0.0)
		_talk(_typing)
	_step.text = tr("UI_SCENE_STEP_FMT").format({"i": _line_i + 1, "count": lines.size()})
	_deal.visible = _line_i >= lines.size() - 1


func _build_scene() -> void:
	var demon := UiBits.icon(&"demon_counter_angry", DEMON_SCALE)
	_anchor_center(demon, Vector2(-floorf(demon.size.x * 0.5), -420))
	_scene.add_child(demon)
	_demon = demon
	_demon_anim.target = demon
	var title := UiBits.label(tr("UI_END_TITLE"), &"LabelTimer", Pal.BONE)  # na tle `blood` – `bone`, cień `scab`
	title.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.offset_top = 48
	_scene.add_child(title)
	var bubble := UiBits.panel(&"PanelSpeech")
	bubble.custom_minimum_size = Vector2(BUBBLE_W, 0)
	_anchor_center(bubble, Vector2(-BUBBLE_W / 2, -60))
	var col := UiBits.vbox(12)
	var who := UiBits.hbox(8)
	var w := UiBits.label(tr("HUD_SPEECH_WHO"), &"LabelSpeechWho")
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(w)
	_step = UiBits.label("", &"LabelSpeechWho")
	who.add_child(_step)
	col.add_child(who)
	_line = UiBits.label("", &"LabelSpeech")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD
	_line.custom_minimum_size = Vector2(BUBBLE_W - 48, 84)
	col.add_child(_line)
	bubble.add_child(col)
	RoomBits.clickable(bubble, _next_line)
	_scene.add_child(bubble)
	_deal = Button.new()
	_deal.theme_type_variation = &"ButtonLg"
	_deal.focus_mode = Control.FOCUS_NONE
	_deal.text = tr("UI_A_DEAL")
	_deal.custom_minimum_size = Vector2(520, 88)
	_deal.pressed.connect(_to_circle)
	_anchor_center(_deal, Vector2(-260, 140))
	_scene.add_child(_deal)


func _build_circle() -> void:
	var card := UiBits.panel(&"PanelCardSummary")
	card.custom_minimum_size = CARD
	card.size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	_anchor_center(card, Vector2(-716, -444))
	_circle.add_child(card)
	var col := UiBits.vbox(28)
	card.add_child(col)
	var n_next := int(view.get("next_circle", 0))
	var title := UiBits.label(tr("UI_NEW_CIRCLE_UNLOCKED") if bool(view.get("unlocked", true)) else \
		tr("UI_CIRCLE_AWAITS_FMT").format({"n": ShackleBits.roman(n_next)}), &"LabelTimer", Pal.ALARM)
	title.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 40)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_circle_col())
	body.add_child(_stats_col())
	body.add_child(_credits_col())
	col.add_child(body)
	var foot := UiBits.hbox(24)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var go := Button.new()
	go.theme_type_variation = &"ButtonLg"
	go.focus_mode = Control.FOCUS_NONE
	go.text = tr("UI_CONTINUE_CAPS")
	go.custom_minimum_size = Vector2(420, 88)
	go.pressed.connect(_continue)
	foot.add_child(go)
	col.add_child(foot)


## Lewa kolumna: znak Kręgu ×4, `CIRCLE II`, Próg nowego Kręgu i zasada (liczby z danych Kręgu).
func _circle_col() -> Control:
	var box := SchemBits.box(Pal.VOID, 4, Vector4(24, 24, 24, 24), Pal.SCAB)
	box.custom_minimum_size = Vector2(420, 0)
	var c := UiBits.vbox(16)
	var em := UiBits.icon(&"icon_circle", 4)
	em.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.add_child(em)
	var n := int(view.get("next_circle", 0))
	var name_l := UiBits.label(tr("UI_CIRCLE_FMT").format({"n": ShackleBits.roman(n)}), &"LabelPlaque", Pal.BONE)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(name_l)
	var th := UiBits.label(tr("UI_CIRCLE_THRESHOLD_FMT").format({"n": TextFmt.fmt(view.get("threshold_next", 0),
		"num")}), &"LabelLabel", Pal.FLESH)
	th.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(th)
	var rule := UiBits.label(CardBits.tr_or(str(view.get("rule_key", "CIRCLE_%d_RULE" % n)), "",
		ShackleBits.fmt_args(view.get("rule_args", {}))), &"LabelBody", Pal.BONE_SHADE)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule.custom_minimum_size = Vector2(370, 0)
	c.add_child(rule)
	box.add_child(c)
	return box


## Środek: 4 kafle – czas tego życia, zebrane lata (szczyt), noszone Kajdany, numer życia.
func _stats_col() -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override(&"h_separation", 16)
	g.add_theme_constant_override(&"v_separation", 16)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tiles := [
		["UI_END_STAT_TIME", Hourglass.format_seconds(int(view.get("time_s", 0))), Pal.FLESH, &"ui_hourglass_small"],
		["UI_END_STAT_YEARS", str(int(floor(float(view.get("years_peak", 0))))), Pal.SCAB, &"icon_years"],
		["UI_END_STAT_SHACKLES", str(int(view.get("shackles", 0))), Pal.BLOOD, &"icon_shackle_heavy_sand"],
		["UI_END_STAT_LIFE", str(int(view.get("life", 0))), Pal.ASH_LIGHT, &"icon_scar"],
	]
	for t: Array in tiles:
		var tile := SchemBits.box(Pal.VOID_2, 4, Vector4(16, 14, 16, 14), t[2])
		tile.custom_minimum_size = Vector2(240, 150)
		var c := UiBits.vbox(10)
		var ic := UiBits.icon(t[3], 2)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		c.add_child(ic)
		c.add_child(UiBits.label(t[1], &"LabelPlaque", Pal.BONE))
		c.add_child(UiBits.label(tr(t[0]), &"LabelLabel", Pal.BONE_SHADE))
		tile.add_child(c)
		g.add_child(tile)
	return g


## Prawa kolumna: napisy – prosta lista (D11: robocze; zakończenia narracyjne po MVP).
func _credits_col() -> Control:
	var c := UiBits.vbox(14)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(UiBits.label(tr("UI_END_CREDITS"), &"LabelTitle", Pal.BONE))
	for ln in tr("UI_END_CREDITS_LINES").replace("\\n", "\n").split("\n"):
		var l := UiBits.label(ln, &"LabelBody", Pal.FLESH)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(380, 0)
		c.add_child(l)
	return c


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


func _continue() -> void:
	GameAPI.decide({"id": "continue_end"})


## Kotwica w środku ekranu (aspect `expand` – przy innych proporcjach treść zostaje na środku).
static func _anchor_center(c: Control, off: Vector2) -> void:
	var sz := c.size if c.size != Vector2.ZERO else c.custom_minimum_size
	c.anchor_left = 0.5
	c.anchor_top = 0.5
	c.anchor_right = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = off.x
	c.offset_top = off.y
	c.offset_right = off.x + sz.x
	c.offset_bottom = off.y + sz.y
