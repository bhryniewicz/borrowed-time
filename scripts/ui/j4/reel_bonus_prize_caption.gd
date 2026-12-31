# ReelBonusPrizeCaption – krótki podpis pod pokazem wygranej wielkiego bębna (autor 24.12.2026: „wystarczy ikonka
# i +40, bez dokładnych opisów”; 30.12.2026: „najpierw +X, potem symbol”, bez tabliczki, pasów i tła – pole i tak jest
# przyciemnione): jeden wiersz – kwota i za nią ikona zasobu (czas = zegarek), przy schemacie nazwa Maszyny i ikona,
# przy złapanym demonie +1 i jego symbol, przy jackpocie samo „JACKPOT” (perk wybiera się zaraz potem).
# Wszystko z payloadu `reels_bonus_spun` (res, amount, ids); UI nic nie liczy.
# Czas podaje ReelBonusPrize (`update`): wejście w kulminacji pokazu, zejście na końcu pokazu. „Ogranicz ruch”:
# bez wjazdu, sama alfa.
class_name ReelBonusPrizeCaption
extends Control

const AMOUNT := "HUD_REEL_PRIZE_AMOUNT_FMT"
const WHAT_SCHEMATIC := "HUD_REEL_PRIZE_WHAT_SCHEMATIC_FMT"
const SCHEMATIC := "schematic"
const PERK := "perk"
const ICONS := {"survivor": &"reel_sym_survivor", SCHEMATIC: &"reel_drum_schematic"}
const BIG_PX := 64
const NAME_PX := 40  # nazwa Maszyny bywa długa
const GAP := 18.0
const OUTLINE := 8  # obrys liter (4 px z każdej strony)
const SHADOW := Vector2(4, 4)
const ICON_H := 64.0  # wysokość wiersza z ikoną (ikona bez pustych brzegów, wyższa – pomniejszona)
const RISE_S := 0.12
const RISE := 24.0

## środek górnej krawędzi wiersza (px warstwy)
var at := Vector2.ZERO

var _what := ""
var _icon: Texture2D
var _crop := Rect2()  # zamalowana część ikony
var _px := BIG_PX
var _t := -1.0
var _exit := 0.0
var _still := false


func _init() -> void:
	name = "PrizeCaption"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


## Treść z payloadu `reels_bonus_spun`.
func set_prize(p: Dictionary) -> void:
	_what = what_text(p)
	_px = NAME_PX if str(p.get("res", "")) == SCHEMATIC else BIG_PX
	var res := str(p.get("res", ""))
	if res == PERK:
		_icon = null
		_crop = Rect2()
		return
	_icon = UiAssets.texture(CurrencySkin.icon(ReelBonusDrum.RES_ICON.merged(ICONS).get(res, &"reel_sym_blood")))
	var im := _icon.get_image() if _icon != null else null
	_crop = Rect2(im.get_used_rect()) if im != null and not im.is_compressed() else Rect2(Vector2.ZERO, _icon.get_size())


## „+40”, „+0:45” albo „SCHEMAT: KLATKA WSTYDU” (zasób pokazuje ikona).
static func what_text(p: Dictionary) -> String:
	var res := str(p.get("res", ""))
	if res == SCHEMATIC:
		var names := PackedStringArray()
		for id: Variant in p.get("ids", []):
			var d := SchematicSystem.def_of(StringName(str(id)))
			var m := String(d.machine_id) if d != null and d.machine_id != &"" else str(id)
			names.append(TranslationServer.translate("MACHINE_%s_NAME" % m.to_upper()))
		return TranslationServer.translate(WHAT_SCHEMATIC).format({"name": ", ".join(names)})
	if res == PERK:
		return TranslationServer.translate("UI_JACKPOT_TITLE").to_upper()
	var n := float(p.get("amount", 0))
	return TranslationServer.translate(AMOUNT).format({"n": Hourglass.format_seconds(roundi(n)) if res == "sand"
		else UiBits.short_num(int(n))})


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
	var isz := (_crop.size * minf(1.0, ICON_H / maxf(1.0, _crop.size.y))).round()
	var w1 := big.get_string_size(_what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	var h1 := maxf(ICON_H, float(_px))
	var rise := 0.0 if _still else RISE * pow(1.0 - clampf(_t / RISE_S, 0.0, 1.0), 2.0)
	var tail := GAP + isz.x if _icon != null else 0.0
	var from := (at + Vector2(-(w1 + tail) * 0.5, rise)).round()
	var pen := from + Vector2(0, roundf((h1 - big.get_height(_px)) * 0.5 + big.get_ascent(_px)))
	draw_string_outline(big, pen + SHADOW, _what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, OUTLINE, Pal.INK)
	draw_string_outline(big, pen, _what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, OUTLINE, Pal.INK)
	draw_string(big, pen, _what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, Pal.BONE)
	if _icon == null:
		return
	var icon_at := from + Vector2(roundf(w1 + GAP), roundf((h1 - isz.y) * 0.5))
	draw_texture_rect_region(_icon, Rect2(icon_at, isz), _crop)
