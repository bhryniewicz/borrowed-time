# StaySheet – druk decyzji po fali (StayScreen, układ A): ten sam arkusz co ChoiceSheet. „Zostaję”: zamiast zdjęcia
# zegarek z czasem, który został, łup następnej fali i ostrzeżenie o zejściu; „Schodzę”: zdjęcie następnego piętra,
# jego zasada, co idzie ze mną i ile czasu może tam być.
# Oferta: {doc, photo, tag, name, sub, head, cells: [{icon, text}], foot, foot_icon?, last?, left?, time?, enabled} –
# teksty gotowe, druk nic nie liczy. `left` – część czasu na zegarku (jest = zegarek w miejscu zdjęcia), `last` –
# ostatnia okazja: zamiast zdania na dole odcisk w ramce.
class_name StaySheet
extends ChoiceSheet

const TAG_AT := Vector2(24, 322)
const TAG_H := 46.0
const TAG_PX := 28
const TAG_MIN_PX := 18
const TAG_PAD := 16.0
const DASH := Vector2(0.3, 0.1)  # kreska metki – części wysokości pisma
const DASH_UP := 0.32
const DASH_GAP := 2.0
const TAG_W := 374.0  # najdłuższa metka
const PLACE_OFF := 0.62  # przyciemnienie miejsca za zegarkiem
const TIME_TAG := Rect2(24, 302, 126, 66)  # „zostało” i czas; zegarek stoi na prawo od metki
const TIME_HEAD_PX := 18
const TIME_PX := 38
const WATCH_DX := 56.0
const SUB := Rect2(X, 450, W, 28)
const SUB_PX := 23
const HEAD_ROW := Rect2(X, 482, W, 20)
const HEAD_PX := 18
## Bez wiersza z ikonami: zdanie i dół treści bliżej siebie; bez zdania: ikony wyżej.
const BARE_SUB := Rect2(X, 470, W, 36)
const BARE_SUB_PX := 26
const BARE_FOOT_DY := -50.0
const BARE_CELLS_DY := -14.0
const CELLS_Y := 501.0
const CELL_ICON := Vector2(44, 40)  # 22×20 kratek ikony waluty po 2 px
const CELL_TEXT_H := 36.0
const CELL_PX := 24
const FOOT := Rect2(X, 578, W, 28)
const FOOT_PX := 21
const FOOT_ICON := 26.0
const MARK := Rect2(X, 574, W, 34)
const MARK_PX := 22
const SMALL_MIN := 15
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER


func _fill_photo(to: Control) -> void:
	super(to)
	if opt.has("left"):
		(to.get_child(-1) as Control).modulate = LevelPaper.shade(PLACE_OFF)
		to.add_child(StayWatch.new(Rect2(PIC.position + Vector2(WATCH_DX, 0), PIC.size), float(opt["left"])))


func _fill_text() -> void:
	if opt.has("left"):
		_time_tag()
	else:
		_tag(TAG_AT)
	_say(str(opt.get("name", "")), TITLE, TITLE_PX, TITLE_MIN_PX, Pal.INK, true)
	var sub := str(opt.get("sub", ""))
	if (opt.get("cells", []) as Array).is_empty():
		_say(sub, BARE_SUB, BARE_SUB_PX, SMALL_MIN, Pal.SCAB_DEEP)
		var up := Vector2(0, BARE_FOOT_DY)
		_foot(Rect2(FOOT.position + up, FOOT.size), Rect2(MARK.position + up, MARK.size))
		return
	var dy := 0.0 if sub != "" else BARE_CELLS_DY
	_say(sub, SUB, SUB_PX, SMALL_MIN, Pal.SCAB_DEEP)
	_say(str(opt.get("head", "")), Rect2(HEAD_ROW.position + Vector2(0, dy), HEAD_ROW.size), HEAD_PX, SMALL_MIN,
		Pal.SCAB, true, true)
	_cells(CELLS_Y + dy, CELL_ICON, CELL_TEXT_H, CELL_PX)
	_foot(FOOT, MARK)


## Metka na dolnym rogu zdjęcia, długa na napis.
func _tag(at: Vector2) -> void:
	var s := str(opt.get("tag", "")).to_upper()
	var px := TAG_PX
	while px > TAG_MIN_PX and ChoiceChange.text_w(s, px) + TAG_PAD * 2.0 > TAG_W:
		px -= 1
	var r := Rect2(at, Vector2(ChoiceChange.text_w(s, px) + TAG_PAD * 2.0, TAG_H))
	_plate(r)
	_sheet.add_child(_dashed(s, r, px))


## Napis metki z krótkimi kreskami: myślnik kroju dokumentów jest szeroki jak litera, więc rysujemy go sami.
static func _dashed(s: String, r: Rect2, px: int) -> Control:
	var c := ChoiceSheet._layer(r, "TagText")
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var parts := s.split("-")
	var dash := Vector2(roundf(px * DASH.x), roundf(px * DASH.y))
	var w := (dash.x + DASH_GAP * 2.0) * (parts.size() - 1)
	for p in parts:
		w += ChoiceChange.text_w(p, px)
	c.draw.connect(func() -> void:
		var x := roundf((c.size.x - w) * 0.5)
		var y := ChoiceChange._baseline(c.size.y, px)
		for i in parts.size():
			if i > 0:
				c.draw_rect(Rect2(Vector2(x + DASH_GAP, roundf(y - px * DASH_UP)), dash), Pal.BONE)
				x += dash.x + DASH_GAP * 2.0
			c.draw_string(DocFont.BOLD, Vector2(x, y), parts[i], LEFT, -1, px, Pal.BONE)
			x += ChoiceChange.text_w(parts[i], px))
	return c


func _time_tag() -> void:
	_plate(TIME_TAG)
	var head := Rect2(TIME_TAG.position + Vector2(0, 3), Vector2(TIME_TAG.size.x, 20))
	_say(tr("UI_STAY_LEFT_SHORT"), head, TIME_HEAD_PX, SMALL_MIN, Pal.BONE_SHADE, true, true, CENTER)
	_say(str(opt.get("time", "")), TIME_TAG.grow_side(SIDE_TOP, -26.0), TIME_PX, TAG_MIN_PX, Pal.BONE, true, true,
		CENTER)


func _plate(r: Rect2) -> void:
	_sheet.add_child(LevelPaper.rect(r.grow(3), Pal.VOID))
	_sheet.add_child(LevelPaper.rect(r, Pal.SCAB))


## Ikony z liczbami pod spodem, równo na szerokość tekstu.
func _cells(y: float, icon: Vector2, text_h: float, px: int) -> void:
	var cells: Array = opt.get("cells", [])
	for i in cells.size():
		var col := Rect2(X + W / cells.size() * i, y, W / cells.size(), icon.y)
		_sheet.add_child(money(StringName(str(cells[i]["icon"])), col, icon))
		_say(str(cells[i]["text"]), Rect2(col.position + Vector2(0, icon.y), Vector2(col.size.x, text_h)), px, SMALL_MIN,
			Pal.INK, true, true, CENTER)


## Dół treści: zdanie (z ikoną) albo odcisk ostatniej okazji.
func _foot(r: Rect2, mark: Rect2) -> void:
	if bool(opt.get("last", false)):
		_sheet.add_child(last_mark(mark, MARK_PX))
		return
	var id := StringName(str(opt.get("foot_icon", "")))
	if id != &"":
		_sheet.add_child(money(id, Rect2(r.position, Vector2(FOOT_ICON, r.size.y)), Vector2(FOOT_ICON, FOOT_ICON)))
		r = r.grow_side(SIDE_LEFT, -FOOT_ICON - 8.0)
	_say(str(opt.get("foot", "")), r, FOOT_PX, SMALL_MIN, Pal.SCAB_DEEP)


func _say(s: String, r: Rect2, px: int, min_px: int, col: Color, upper := false, bold := false, align := LEFT) -> void:
	_one_line(s.to_upper() if upper else s, r, px, min_px, bold, col)
	var l := _sheet.get_child(-1) as Label
	l.uppercase = upper
	l.horizontal_alignment = align


## Ikona wpisana w `px` na środku `box`: pikselowa bez rozmycia, ilustracja wygładzona (Lanczos).
static func money(id: StringName, box: Rect2, px: Vector2) -> TextureRect:
	var tex := UiAssets.texture(id, Vector2i(px))
	var src := tex.get_size()
	var to := (src * minf(px.x / src.x, px.y / src.y)).round()
	var pixel := str(UiAssets.entry(id).get("filter", "nearest")) != "linear"
	var t := LevelPaper.art(tex if pixel else LevelPaper.scaled(id, Vector2i(to)),
		Rect2((box.get_center() - to * 0.5).round(), to))
	if pixel:
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t


## Odcisk „OSTATNIA OKAZJA ZEJŚCIA” w podwójnej ramce, lekko krzywo.
static func last_mark(r: Rect2, px: int) -> Control:
	var c := ChoiceSheet._layer(r, "LastMark")
	c.pivot_offset = r.size * 0.5
	c.rotation_degrees = ChoiceChange.MARK_DEG
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var s := c.tr("UI_STAY_LAST").to_upper()
	while px > SMALL_MIN and ChoiceChange.text_w(s, px) > r.size.x - ChoiceChange.MARK_PAD * 2.0:
		px -= 1
	c.draw.connect(func() -> void:
		var box := Rect2(Vector2.ZERO, c.size)
		c.draw_rect(box, Pal.BLOOD)
		c.draw_rect(box.grow(-3.0), Pal.BONE, false, 1.0)
		c.draw_string(DocFont.BOLD, Vector2(0, ChoiceChange._baseline(c.size.y, px) + 1.0), s, CENTER, c.size.x, px,
			Pal.BONE))
	return c
