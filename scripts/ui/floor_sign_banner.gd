# FloorSignBanner – podpis lokacji, wariant B: malowany sztandar gry (BannerCloth) pośrodku pola. Zwinięty wałek
# wysuwa się zza górnej krawędzi i rozwija w dół, odsłaniając numer piętra i nazwę krojem sztandarów; po chwili
# zwija się z powrotem i chowa za krawędź.
class_name FloorSignBanner
extends FloorSignLook

const SC := 3.4  # px ekranu na px grafiki tkaniny
const CLOTH := Vector2(5, 52)  # góra i dół malowanego płótna w pliku (px grafiki)
const MIN_MID := 116.0  # najkrótszy pas pod napisy (px grafiki)
const PAD := 26.0  # px ekranu od napisu do strzępów
const LINE_PX := 34
const NAME_PX := 84
const NAME_MIN_PX := 54
const LINE_Y := 0.25  # środek wersalików wiersza i nazwy (część wysokości tkaniny)
const NAME_Y := 0.66
const SHADOW := Vector2(0, 12)
const ROLL_H := 30.0  # wałek zwiniętej tkaniny
const ROLL_SRC := 9.0  # tyle px grafiki tkaniny widać na wałku
const ROLL_SHADE: Array[float] = [0.28, 0.0, 0.18, 0.5]  # przyciemnienie wałka od góry do dołu
const DROP := 0.3  # część wejścia, w której sam wałek opada
const HIDE := 46.0  # za górną krawędzią

var _mid := 0.0
var _open := 1.0  # ile tkaniny rozwinięte
var _clip: Control
var _no := ""
var _title := ""
var _name_px := NAME_PX


func setup(no: String, title: String) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_no = ScreenBanner.title_case(tr("UI_FLOOR_NO_FMT").format({"n": no}))
	_title = ScreenBanner.title_case(title)
	var room := (BannerCloth.MID_MAX - BannerCloth.TAIL) * SC - PAD * 2.0
	_name_px = fit_px(BannerCloth.font(), _title, NAME_PX, NAME_MIN_PX, room)
	_mid = maxf(MIN_MID, ceilf((_w(_title, _name_px) + PAD * 2.0) / SC))
	size = Vector2(_mid + BannerCloth.TAIL * 2.0, BannerCloth.HEIGHT) * SC
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	var cloth := Control.new()
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cloth.size = size
	cloth.draw.connect(_draw_cloth.bind(cloth))
	_clip.add_child(cloth)
	var roll := Control.new()
	roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roll.draw.connect(_draw_roll.bind(roll))
	add_child(roll)
	_set_open(1.0, 0.0)


func pose(into: float, out: float) -> void:
	var k := into if out <= 0.0 else 1.0 - out
	var open := clampf((k - DROP) / (1.0 - DROP), 0.0, 1.0)
	open = ease_back(open) if out <= 0.0 else open * open * (3.0 - 2.0 * open)
	_set_open(open, -HIDE * (1.0 - ease_out(clampf(k / DROP, 0.0, 1.0))))


func _set_open(open: float, dy: float) -> void:
	_open = minf(open, 1.0)
	position.y = roundf(top() + dy + 60.0 * maxf(0.0, open - 1.0))
	_clip.size = Vector2(size.x, _edge() if _open < 1.0 else size.y + SHADOW.y)
	(get_child(1) as Control).queue_redraw()


## Dolny brzeg rozwiniętej części.
func _edge() -> float:
	return lerpf(CLOTH.x, CLOTH.y, _open) * SC


func _draw_cloth(ci: Control) -> void:
	var len_px := _mid + BannerCloth.TAIL * 2.0
	for shade: bool in [true, false]:
		var off := SHADOW if shade else Vector2.ZERO
		var col := Color(Pal.INK, ScreenBanner.SHADOW_A) if shade else Color.WHITE
		BannerCloth.draw(ci, len_px, SC, off, col, BannerCloth.TAIL)
		BannerCloth.draw_left(ci, SC, off, col, not shade)
	_text(ci, _no, LINE_PX, LINE_Y, Pal.BONE_SHADE)
	_text(ci, _title, _name_px, NAME_Y, Pal.BONE)


func _text(ci: Control, s: String, px: int, mid: float, col: Color) -> void:
	var f := BannerCloth.font()
	var at := Vector2(roundf((size.x - _w(s, px)) * 0.5), roundf(size.y * mid + ScreenBanner.CAP_MID * px))
	var edge := roundi(px * 0.16)
	ci.draw_string_outline(f, at + Vector2(0, roundf(px * 0.07)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, Pal.INK)
	ci.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, Pal.VOID_DEEP)
	ci.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


static func _w(s: String, px: int) -> float:
	return BannerCloth.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## Wałek: pasek tej samej tkaniny z następnych rzędów, ścieniowany w cztery płaskie tony; cieńszy, gdy mniej zwinięte.
func _draw_roll(ci: Control) -> void:
	if _open >= 1.0:
		return
	var tex := UiAssets.texture(BannerCloth.TEX)
	var h := roundf(ROLL_H * (1.0 - 0.6 * _open))
	var x := BannerCloth.TAIL * 0.35 * SC
	var w := size.x - x * 2.0
	var y := _edge() - h * 0.4
	ci.draw_rect(Rect2(x + 6, y + h, w - 12, 8), Color(Pal.INK, ScreenBanner.SHADOW_A))
	ci.draw_rect(Rect2(x - 2, y - 2, w + 4, h + 4), Pal.VOID_DEEP)
	var n := ROLL_SHADE.size()
	var src := Rect2(0, lerpf(20.0, 34.0, _open) * BannerCloth.RES,
		BannerCloth.MID_MAX * BannerCloth.RES, ROLL_SRC * BannerCloth.RES / n)
	src.size.x = minf(src.size.x, w / SC * BannerCloth.RES)
	for i in n:
		ci.draw_texture_rect_region(tex, Rect2(x, y + h * i / n, w, h / n), src, LevelPaper.shade(ROLL_SHADE[i]))
		src.position.y += src.size.y


func top() -> float:
	return 6.0


func in_s() -> float:
	return 0.6


func out_s() -> float:
	return 0.45


func sound() -> String:
	return "papyrus_unroll"
