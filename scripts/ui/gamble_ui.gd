# Wspolne pomocniki UI hazardu (M7, docs/grafika/ekrany/gamble.md): formatowanie szans, mnoznikow i kwot piasku,
# style przyciskow. UI NIE liczy szans ani wyplat – formatuje liczby z *_odds() / GambleMath.sand_delta().
# Tylko kolory z Pal; bez antyaliasingu.
class_name GambleUi
extends RefCounted

const BIG_FONT_SIZE := 16
const SILK_TIGHT := preload("res://assets/fonts/silkscreen_tight.tres")
const HOURGLASS := preload("res://assets/sprites/board/hourglass.png")
const HOURGLASS_ALARM := preload("res://assets/sprites/board/hourglassAlarm.png")
const DIE := preload("res://assets/sprites/ui/ui_icon_die_d6.png")
const DIE_FACE := 16


## Szansa 0..1 -> "83%" (zaokraglenie jak w Probie); > 0 i < 0,5% -> "<1%".
static func pct(p: float) -> String:
	if p > 0.0 and p < 0.005:
		return "<1%"
	return "%d%%" % roundi(clampf(p, 0.0, 1.0) * 100.0)


## Mnoznik z kodu (juz floor2) -> "×1.14". Zawsze 2 miejsca po kropce – ta sama liczba co w rozliczeniu.
static func mult(m: float) -> String:
	return ("×%.2f" % m).replace(".", TranslationServer.translate("DECIMAL_SEP"))


## Zmiana piasku (GambleMath.sand_delta) -> "+2,8 S" / "-20 S" (ulamek: 1 miejsce po przecinku).
static func sand(delta: float) -> String:
	var sign := "+" if delta >= 0.0 else "-"
	var a := absf(delta)
	if absf(a - roundf(a)) < 0.05:
		return "%s%d S" % [sign, roundi(a)]
	return ("%s%.1f S" % [sign, snappedf(a, 0.1)]).replace(".", TranslationServer.translate("DECIMAL_SEP"))


## Tekst blokady z systemu (&"" -> ""): tr("GAMBLE_BLOCK_" + REASON).
static func block_text(reason: StringName) -> String:
	if reason == &"":
		return ""
	return TranslationServer.translate("GAMBLE_BLOCK_" + String(reason).to_upper())


## Kolor szansy: smierc / przegrana > 50% -> ALARM (smiertelne szanse, STYL §2), inaczej BONE.
static func risk_color(loss_chance: float) -> Color:
	return Pal.ALARM if loss_chance > 0.5 else Pal.BONE


## Przycisk neutralny (ASH, tekst BONE) – jak HELP / ODKRYJ WSZYSTKIE.
static func style_plain(b: Button, margin: int = 2) -> void:
	b.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 2, margin))
	b.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 2, margin))
	b.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 2, margin))
	b.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID_2, Pal.VOID, 2, margin))
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		b.add_theme_color_override(st, Pal.BONE)
	b.add_theme_color_override(&"font_disabled_color", Pal.FLESH_DARK)


## Wyszarzenie domyslnego przycisku kosztu / DangerButton (VOID-2, tekst FLESH-DARK – jak HELP/HINDER).
static func style_disabled(b: Button) -> void:
	b.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID_2, Pal.VOID, 2, 2))
	b.add_theme_color_override(&"font_disabled_color", Pal.FLESH_DARK)


static func button(text: String, variation: StringName = &"") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if variation != &"":
		b.theme_type_variation = variation
	style_disabled(b)
	return b


## Label Silkscreen 16 (duze liczby: kurs, wynik).
static func big(text: String, color: Color = Pal.BONE) -> Label:
	var l := UiUtil.caption(text, color)
	l.theme_type_variation = &"Heading"
	l.add_theme_color_override(&"font_color", color)
	return l


## Klatka Kosci k6 (sciana 1..6) z paska ui_icon_die_d6 (6 klatek 16×16).
static func die_face(face: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = DIE
	at.region = Rect2((clampi(face, 1, 6) - 1) * DIE_FACE, 0, DIE_FACE, DIE_FACE)
	return at


## Pigulka „CZAS STOI · 02:15” (DemonBubble + klepsydra) – jak na ekranach 07/08.
static func time_pill() -> PanelContainer:
	var pill := PanelContainer.new()
	pill.name = "Pill"
	pill.theme_type_variation = &"DemonBubble"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.name = "Box"
	hb.add_theme_constant_override(&"separation", 4)
	pill.add_child(hb)
	var ic := TextureRect.new()
	ic.texture = HOURGLASS
	ic.custom_minimum_size = Vector2(7, 11)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ic)
	var l := UiUtil.caption("", Pal.VOID)
	l.name = "Time"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(l)
	return pill


static func pill_text(pill: PanelContainer) -> void:
	var l := pill.get_node_or_null(^"Box/Time") as Label
	if l != null:
		var total := int(ceil(maxf(Hourglass.sand, 0.0)))
		l.text = TranslationServer.translate("BUILD_TIME_PAUSED") % ("%02d:%02d" % [floori(total / 60.0), total % 60])


## Nazwa pola do tabeli (kurs w osobnej kolumnie): pola Kola nazwane mnoznikiem (×1, ×2, ×5) -> „POLE ×1”.
static func outcome_label(label_key: String) -> String:
	var label := TranslationServer.translate(label_key)
	if label.begins_with("×"):
		return TranslationServer.translate("GAMBLE_OUT_FIELD") % label
	return label
