# ReelBonusPrizeCaption – podpis pod pokazem wygranej wielkiego bębna (autor 24.12.2026: „pod animacją napisać, CO
# dostaliśmy, i DLACZEGO, bo z animacji nie wiadomo”). Dwie linie na płaskiej tabliczce: (1) ikona + kwota z nazwą
# zasobu albo nazwa Maszyny ze schematu, (2) krótkie zdanie, skąd ta wygrana – wszystko z payloadu `reels_bonus_spun`
# (res, amount, ids, fields/field); UI nic nie liczy. Czas podaje ReelBonusPrize (`update`): wejście w kulminacji
# pokazu, zejście po wylocie żetonów. „Ogranicz ruch”: bez błysku i wjazdu, sama alfa.
class_name ReelBonusPrizeCaption
extends Control

const WHY_KEY := "HUD_REEL_PRIZE_WHY_%s"
const WHY_FALLBACK := "HUD_REEL_PRIZE_WHY_FALLBACK"
const WHAT_SCHEMATIC := "HUD_REEL_PRIZE_WHAT_SCHEMATIC_FMT"
const WHAT_SAND := "HUD_REEL_PRIZE_WHAT_SAND_FMT"
const SCHEMATIC := "schematic"
const BIG_PX := 64
const NAME_PX := 40  # nazwa Maszyny bywa długa
const WHY_PX := 28
const PAD := Vector2(36, 18)
const GAP := 18.0
const LINE_GAP := 8.0
const EDGE := 4.0
const SHADOW := Vector2(6, 6)
const BAR_W := 8.0  # pas w barwie nagrody po bokach
const ICON := Vector2(72, 64)
const FLASH_S := 0.05
const RISE_S := 0.12
const RISE := 24.0
const WHY_AT := 0.14

## środek górnej krawędzi tabliczki (px warstwy)
var at := Vector2.ZERO

var _what := ""
var _why := ""
var _icon: Texture2D
var _px := BIG_PX
var _accent := Pal.BLOOD
var _t := -1.0
var _exit := 0.0
var _still := false


func _init() -> void:
	name = "PrizeCaption"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


## Teksty z payloadu `reels_bonus_spun`; `sym` – pokazywana nagroda (ReelBonusPrize.pick).
func set_prize(p: Dictionary, sym: String, accent: Color) -> void:
	_what = what_text(p)
	_why = why_text(p, sym)
	_px = NAME_PX if str(p.get("res", "")) == SCHEMATIC else BIG_PX
	_accent = accent
	var res := str(p.get("res", ""))
	_icon = UiAssets.texture(StringName(ReelBonusDrum.ICON_ID % SCHEMATIC) if res == SCHEMATIC
		else ReelBonusDrum.TOKEN_SYM.get(res, &"reel_sym_blood"))


## CO: „+40 KRWI”, „+0:45 CZASU”, „SCHEMAT: KLATKA WSTYDU”.
static func what_text(p: Dictionary) -> String:
	var amount := float(p.get("amount", 0))
	match str(p.get("res", "")):
		"souls":
			var n := int(amount)
			return TranslationServer.translate(TextFmt.plural_key("HUD_REEL_WIN_SOULS", n, true)).format(
				{"n": UiBits.short_num(n)})
		"sand":
			return TranslationServer.translate(WHAT_SAND).format({"t": Hourglass.format_seconds(roundi(amount))})
		SCHEMATIC:
			var names := PackedStringArray()
			for id: Variant in p.get("ids", []):
				var d := SchematicSystem.def_of(StringName(str(id)))
				var m := String(d.machine_id) if d != null and d.machine_id != &"" else str(id)
				names.append(TranslationServer.translate("MACHINE_%s_NAME" % m.to_upper()))
			return TranslationServer.translate(WHAT_SCHEMATIC).format({"name": ", ".join(names)})
	return TranslationServer.translate("HUD_REEL_WIN_BLOOD_FMT").format({"n": UiBits.short_num(int(amount))})


## DLACZEGO: pole, na którym stanął bęben; nagroda zastępcza schematu mówi, że schematu już nie było. {k} z {n} –
## ile pól bębna ma tę nagrodę (z payloadu).
static func why_text(p: Dictionary, sym: String) -> String:
	var fields: Array = p.get("fields", [])
	var k := 0
	for f: Dictionary in fields:
		k += 1 if str(f.get("sym", "")) == str(p.get("sym", "")) else 0
	var key := WHY_FALLBACK if ReelBonusPrize.is_fallback(p) else WHY_KEY % sym.to_upper()
	return TranslationServer.translate(key).format({"k": k, "n": fields.size()})


## `t` – s od wejścia podpisu (< 0 – schowany), `exit_u` 0…1 – zejście, `alpha` – krycie („Ogranicz ruch”).
func update(t: float, exit_u: float, alpha := 1.0) -> void:
	_t = t
	_exit = clampf(exit_u, 0.0, 1.0)
	_still = Settings.reduce_motion
	visible = (t >= 0.0 or _still) and _exit < 1.0 and _what != ""
	modulate.a = alpha * (1.0 - _exit)
	if visible:
		queue_redraw()


func _draw() -> void:
	var big: Font = ReelWinFxKit.font()
	var body: Font = get_theme_font(&"font", &"LabelBody")
	var iw := ICON.x + GAP if _icon != null else 0.0
	var w1 := big.get_string_size(_what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	var w2 := body.get_string_size(_why, HORIZONTAL_ALIGNMENT_LEFT, -1, WHY_PX).x
	var h2 := body.get_height(WHY_PX)
	var h1 := maxf(ICON.y, float(_px))
	var sz := Vector2(maxf(iw + w1, w2) + PAD.x * 2.0, h1 + LINE_GAP + h2 + PAD.y * 2.0).ceil()
	var rise := 0.0 if _still else RISE * pow(1.0 - clampf(_t / RISE_S, 0.0, 1.0), 2.0)
	var r := Rect2((at + Vector2(-sz.x * 0.5, rise)).round(), sz)
	draw_rect(Rect2(r.position + SHADOW, r.size), Pal.INK)
	draw_rect(r, Pal.INK)
	if not _still and _t < FLASH_S:
		draw_rect(r.grow(-EDGE), Pal.BONE)
		return
	draw_rect(r.grow(-EDGE), Pal.VOID_DEEP)
	for x: float in [r.position.x + EDGE, r.end.x - EDGE - BAR_W]:
		draw_rect(Rect2(x, r.position.y + EDGE, BAR_W, r.size.y - EDGE * 2.0), _accent)
	var x0 := roundf(r.get_center().x - (iw + w1) * 0.5)
	var y0 := r.position.y + PAD.y
	if _icon != null:
		var k := minf(ICON.x / _icon.get_width(), ICON.y / _icon.get_height())
		var isz := (_icon.get_size() * k).round()
		draw_texture_rect(_icon, Rect2((Vector2(x0, y0) + (Vector2(ICON.x, h1) - isz) * 0.5).round(), isz), false)
	var base := y0 + (h1 - big.get_height(_px)) * 0.5 + big.get_ascent(_px)
	draw_string(big, Vector2(x0 + iw, roundf(base)), _what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, Pal.BONE)
	if _still or _t >= WHY_AT:
		draw_string(body, Vector2(roundf(r.get_center().x - w2 * 0.5), roundf(y0 + h1 + LINE_GAP
			+ body.get_ascent(WHY_PX))), _why, HORIZONTAL_ALIGNMENT_LEFT, -1, WHY_PX, Pal.BONE_SHADE)
