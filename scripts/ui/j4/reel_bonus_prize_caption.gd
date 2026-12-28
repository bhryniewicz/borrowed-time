# ReelBonusPrizeCaption – krótki podpis pod pokazem wygranej wielkiego bębna (autor 24.12.2026: „wystarczy ikonka
# i +40, bez dokładnych opisów”): płaska tabliczka z jednym wierszem – ikona zasobu i kwota (czas = zegarek), przy
# schemacie ikona i nazwa Maszyny, przy Ocalonym jego
# symbol i +1. Wszystko z payloadu `reels_bonus_spun` (res, amount, ids); UI nic nie liczy.
# Czas podaje ReelBonusPrize (`update`): wejście w kulminacji pokazu, zejście po wylocie żetonów. „Ogranicz ruch”:
# bez wjazdu, sama alfa. Tabliczka ma treść od pierwszej klatki (dawny biały błysk wyglądał jak pusta ramka).
class_name ReelBonusPrizeCaption
extends Control

const AMOUNT := "HUD_REEL_PRIZE_AMOUNT_FMT"
const WHAT_SCHEMATIC := "HUD_REEL_PRIZE_WHAT_SCHEMATIC_FMT"
const SCHEMATIC := "schematic"
const SURVIVOR_ICON := {"survivor": &"reel_sym_survivor"}
const BIG_PX := 64
const NAME_PX := 40  # nazwa Maszyny bywa długa
const PAD := Vector2(36, 18)
const GAP := 18.0
const EDGE := 4.0
const SHADOW := Vector2(6, 6)
const BAR_W := 8.0  # pas w barwie nagrody po bokach
const ICON_H := 64.0  # wysokość wiersza z ikoną (ikona bez pustych brzegów, wyższa – pomniejszona)
const RISE_S := 0.12
const RISE := 24.0

## środek górnej krawędzi tabliczki (px warstwy)
var at := Vector2.ZERO

var _what := ""
var _icon: Texture2D
var _crop := Rect2()  # zamalowana część ikony
var _px := BIG_PX
var _accent := CurrencySkin.color()
var _t := -1.0
var _exit := 0.0
var _still := false


func _init() -> void:
	name = "PrizeCaption"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


## Treść z payloadu `reels_bonus_spun`.
func set_prize(p: Dictionary, accent: Color) -> void:
	_what = what_text(p)
	_px = NAME_PX if str(p.get("res", "")) == SCHEMATIC else BIG_PX
	_accent = accent
	var res := str(p.get("res", ""))
	_icon = UiAssets.texture(ReelBonusPrize.SCHEMATIC_SHEET if res == SCHEMATIC
		else CurrencySkin.icon(ReelBonusDrum.TOKEN_SYM.merged(SURVIVOR_ICON).get(res, &"reel_sym_blood")))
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
	var iw := isz.x + GAP if _icon != null else 0.0
	var w1 := big.get_string_size(_what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	var h1 := maxf(ICON_H, float(_px))
	var sz := Vector2(iw + w1 + PAD.x * 2.0, h1 + PAD.y * 2.0).ceil()
	var rise := 0.0 if _still else RISE * pow(1.0 - clampf(_t / RISE_S, 0.0, 1.0), 2.0)
	var r := Rect2((at + Vector2(-sz.x * 0.5, rise)).round(), sz)
	draw_rect(Rect2(r.position + SHADOW, r.size), Pal.INK)
	draw_rect(r, Pal.INK)
	draw_rect(r.grow(-EDGE), Pal.VOID_DEEP)
	for x: float in [r.position.x + EDGE, r.end.x - EDGE - BAR_W]:
		draw_rect(Rect2(x, r.position.y + EDGE, BAR_W, r.size.y - EDGE * 2.0), _accent)
	var x0 := roundf(r.get_center().x - (iw + w1) * 0.5)
	var y0 := r.position.y + PAD.y
	if _icon != null:
		var ip := Vector2(x0, roundf(y0 + (h1 - isz.y) * 0.5))
		draw_texture_rect_region(_icon, Rect2(ip, isz), _crop)
	var base := y0 + (h1 - big.get_height(_px)) * 0.5 + big.get_ascent(_px)
	draw_string(big, Vector2(x0 + iw, roundf(base)), _what, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, Pal.BONE)
