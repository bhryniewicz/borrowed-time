# FloorSignBanner – wygląd podpisu lokacji (FloorSign; wybór autora 24.12.2026): niski malowany sztandar gry
# (BannerCloth) pośrodku pola, jeden wiersz gotykiem „P-001 - Otchłań”, długość dopasowana do napisu. Zwinięty wałek
# wysuwa się zza górnej krawędzi i rozwija w dół; po chwili zwija się z powrotem i chowa za krawędź.
# Po `setup` węzeł ma `size` i leży w stanie spoczynku; `pose(into, out)` ustawia ruch (0…1 każde).
# Najdłuższy sztandar (MID_MAX) mieści się na środku pola między ścianą a kwitem oferty przy panelu (CreditHourOffer).
class_name FloorSignBanner
extends Control

const TOP := 24.0  # od górnej krawędzi pola gry
const IN_S := 0.6
const OUT_S := 0.45
const SOUND := "papyrus_unroll"
const SC := 1.8  # px ekranu na px grafiki tkaniny
const CLOTH := Vector2(5, 52)  # góra i dół malowanego płótna w pliku (px grafiki)
const MID_MAX := 400.0  # najdłuższy pas pod napis (px grafiki)
const PAD := 40.0  # px ekranu od napisu do strzępów
const PX := 52
const MIN_PX := 36
const SHADOW := Vector2(0, 7)
const ROLL_H := 20.0  # wałek zwiniętej tkaniny
const ROLL_SRC := 9.0  # tyle px grafiki tkaniny widać na wałku
const ROLL_SHADE: Array[float] = [0.28, 0.0, 0.18, 0.5]  # przyciemnienie wałka od góry do dołu
const DROP := 0.3  # część wejścia, w której sam wałek opada
const HIDE := 34.0  # za górną krawędzią
const LINING := &"lnum"  # cyfry wysokości wersalików – domyślne w gotyku czyta się jak „ooı”

static var _font: FontVariation

var line := ""
var line_px := PX

var _mid := 0.0
var _open := 1.0  # ile tkaniny rozwinięte
var _clip: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `floor_no` – numer piętra (1, 2…), `title` – nazwa lokacji.
func setup(floor_no: int, title: String) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	line = tr("UI_FLOOR_SIGN_FMT") % [floor_no, ScreenBanner.title_case(title)]
	while line_px > MIN_PX and line_w() > MID_MAX * SC - PAD * 2.0:
		line_px -= 2
	_mid = ceilf((line_w() + PAD * 2.0) / SC)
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
	open = _ease_back(open) if out <= 0.0 else open * open * (3.0 - 2.0 * open)
	_set_open(open, -HIDE * pow(1.0 - clampf(k / DROP, 0.0, 1.0), 3.0))


func _set_open(open: float, dy: float) -> void:
	_open = minf(open, 1.0)
	position.y = roundf(TOP + dy + 36.0 * maxf(0.0, open - 1.0))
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
	_draw_line(ci)


## Napis z ciemnym obrysem i twardym cieniem; środek wersalików w środku tkaniny.
func _draw_line(ci: Control) -> void:
	var f := line_font()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var at := Vector2(roundf((size.x - line_w()) * 0.5), ScreenBanner.baseline(size.y, line_px))
	var edge := roundi(line_px * 0.18)
	ci.draw_string_outline(f, at + Vector2(0, roundf(line_px * 0.07)), line, left, -1, line_px, edge, Pal.INK)
	ci.draw_string_outline(f, at, line, left, -1, line_px, edge, Pal.VOID_DEEP)
	ci.draw_string(f, at, line, left, -1, line_px, Pal.BONE)


func line_w() -> float:
	return line_font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, line_px).x


static func line_font() -> Font:
	if _font == null:
		_font = BannerCloth.font().duplicate() as FontVariation
		_font.opentype_features = {TextServerManager.get_primary_interface().name_to_tag(LINING): 1}
	return _font


## Dojście z lekkim przerzutem.
static func _ease_back(k: float) -> float:
	var u := k - 1.0
	return 1.0 + 2.4 * u * u * u + 1.4 * u * u


## Wałek: pasek tej samej tkaniny z następnych rzędów, ścieniowany w cztery płaskie tony; cieńszy, gdy mniej zwinięte.
func _draw_roll(ci: Control) -> void:
	if _open >= 1.0:
		return
	var tex := UiAssets.texture(BannerCloth.TEX)
	var h := roundf(ROLL_H * (1.0 - 0.6 * _open))
	var x := BannerCloth.TAIL * 0.35 * SC
	var w := size.x - x * 2.0
	var y := _edge() - h * 0.4
	ci.draw_rect(Rect2(x + 4, y + h, w - 8, 5), Color(Pal.INK, ScreenBanner.SHADOW_A))
	ci.draw_rect(Rect2(x - 2, y - 2, w + 4, h + 4), Pal.VOID_DEEP)
	var n := ROLL_SHADE.size()
	var src := Rect2(0, lerpf(20.0, 34.0, _open) * BannerCloth.RES,
		BannerCloth.MID_MAX * BannerCloth.RES, ROLL_SRC * BannerCloth.RES / n)
	src.size.x = minf(src.size.x, w / SC * BannerCloth.RES)
	for i in n:
		ci.draw_texture_rect_region(tex, Rect2(x, y + h * i / n, w, h / n), src, LevelPaper.shade(ROLL_SHADE[i]))
		src.position.y += src.size.y
