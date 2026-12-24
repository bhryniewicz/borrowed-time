# BannerCloth – malowana tkanina wszystkich sztandarów w grze (wybór autora 24.12.2026; three.js + pędzle:
# art/v3/three/banner/). `ui_screen_banner_cloth` = pas pod napis i postrzępiony koniec w jednym kawałku, kotwiczony
# czubkiem, więc bez szwu przy każdej długości. Sztandar wyśrodkowany ma z lewej osobny koniec
# `ui_screen_banner_cloth_left`, którego zakładka rozpływa się w pasie – bez lustrzanego odbicia fałd.
# Miara sztandarów: „px grafiki” (HEIGHT × TAIL …); na ekranie razy skala sztandaru, w pliku razy RES.
class_name BannerCloth
extends RefCounted

const TEX := &"ui_screen_banner_cloth"
const TEX_LEFT := &"ui_screen_banner_cloth_left"
const RES := 3.0  # px pliku na px grafiki
const HEIGHT := 57
const TAIL := 62  # postrzępiony koniec
const MID_MAX := 460  # najdłuższy pas pod napis
const STRIP := 4

static var _smooth: Font


## Krój napisów na sztandarach: `ScreenBanner.title_font` z wygładzonymi krawędziami.
static func font() -> Font:
	if _smooth == null:
		var fv := (ScreenBanner.title_font() as FontVariation).duplicate() as FontVariation
		var f := fv.base_font.duplicate() as FontFile
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
		fv.base_font = f
		_smooth = fv
	return _smooth


## Tkanina na `ci`, długa na `len_px` px grafiki, od kolumny `from`, w skali `sc`.
static func draw(ci: CanvasItem, len_px: float, sc: float, off: Vector2, col: Color, from := 0.0) -> void:
	var tex := UiAssets.texture(TEX)
	var w := len_px - from
	ci.draw_texture_rect_region(tex, Rect2(off + Vector2(from * sc, 0), Vector2(w, HEIGHT) * sc),
		Rect2(tex.get_width() - w * RES, 0, w * RES, tex.get_height()), col)


## Tkanina w ruchu (wjazd, zmiana napisu): `shift(gx)` – przesunięcie kolumny w px ekranu.
static func draw_shifted(ci: CanvasItem, len_px: float, sc: float, off: Vector2, col: Color, shift: Callable) -> void:
	var tex := UiAssets.texture(TEX)
	var tw := float(tex.get_width())
	var x0 := tw - len_px * RES
	var down := Vector2(0, HEIGHT * sc)
	var cols := PackedColorArray([col, col, col, col])
	var x := 0.0
	while x < len_px:
		var x1 := minf(x + STRIP, len_px)
		var a := Vector2(x * sc, 0) + off + (shift.call(x) as Vector2)
		var b := Vector2(x1 * sc, 0) + off + (shift.call(x1) as Vector2)
		var ua := (x0 + x * RES) / tw
		var ub := (x0 + x1 * RES) / tw
		ci.draw_primitive(PackedVector2Array([a, b, b + down, a + down]), cols,
			PackedVector2Array([Vector2(ua, 0), Vector2(ub, 0), Vector2(ub, 1), Vector2(ua, 1)]), tex)
		x = x1


## Lewy koniec sztandaru wyśrodkowanego; bez `lap` tylko same strzępy (cień – zakładka nie ciemnieje podwójnie).
static func draw_left(ci: CanvasItem, sc: float, off: Vector2, col: Color, lap := true) -> void:
	var tex := UiAssets.texture(TEX_LEFT)
	var w := tex.get_width() / RES if lap else float(TAIL)
	ci.draw_texture_rect_region(tex, Rect2(off, Vector2(w, HEIGHT) * sc), Rect2(0, 0, w * RES, tex.get_height()), col)
