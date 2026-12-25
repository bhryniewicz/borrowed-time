# PerkScroll – papirus szczegółów perka nad paskiem perków Piwnicy (życzenie autora 17.12.2026: „szczegóły na
# papirusie jak u Ocalonego / MINĘŁO 10 LAT”). Jeden ReelScroll (taśmy `reel_scroll_*`) używany tylko przez API
# (setup / play / set_extra_lp / sygnał finished) – własna treść w jego warstwie `Clip/Content`:
# ikona w ramce taśmy, nazwa, rodzaj (PERK / KAJDANY), opis z liczbami (gotowy tekst
# z TextFmt od PerkStrip), poziom („LEVEL 2/3”) i ewentualna cena. Za długi tekst wydłuża papirus (set_extra_lp).
# Sam węzeł to przezroczysta „łapka” na cały ekran (top_level) – gdy papirus jest otwarty, klik obok go zwija
# (płytki paska leżą nad łapką, więc klik w inną płytkę przełącza papirus). Esc – PerkStrip.
# „Ogranicz ruch”: bez rozwijania/zwijania – papirus od razu w spoczynku i od razu znika.
class_name PerkScroll
extends Control

signal closed

const KIND_KEY := {"perk": "UI_PERK_STRIP_KIND_PERK", "shackle": "UI_PERK_STRIP_KIND_SHACKLE"}
const PHASE := 0.37
## treść na pergaminie (px płótna 296×512): ikona w ramce taśmy, nazwa, rodzaj, opis
const ICON_BOX := Rect2(64, 72, 168, 168)
const NAME_RECT := Rect2(44, 270, 208, 28)
const KIND_RECT := Rect2(44, 312, 208, 20)
const TEXT_RECT := Rect2(44, 338, 208, 58)
const TEXT_GAP := 6
const TEXT_SIZE := 16
const LINE_SPACING := -4
const EDGE := 8.0  # odstęp papirusu od brzegów pola gry

var _scroll: ReelScroll
var _closing: Array[ReelScroll] = []
var _id := ""


func _init() -> void:
	name = "PerkScroll"
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)


func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


func is_open() -> bool:
	return _scroll != null


## id wpisu na otwartym papirusie („” – zwinięty).
func item_id() -> String:
	return _id


func scroll() -> ReelScroll:
	return _scroll


## Rozwija papirus wpisu `it` (z PerkStrip) środkiem nad x, dołem nad `bottom` (px ekranu), w polu o szer. `field_w`.
func open(it: Dictionary, x: float, bottom: float, field_w: float) -> void:
	var s := _make(it)
	var x0 := clampf(roundf(x - s.size.x * 0.5), EDGE, maxf(EDGE, field_w - s.size.x - EDGE))
	s.position = Vector2(x0, roundf(bottom - s.size.y))
	_show(s)


## Układ boczny PerkStrip: papirus prawą krawędzią przy `right`, środkiem na wysokości `mid_y`, w ekranie o wys. `h`.
func open_beside(it: Dictionary, right: float, mid_y: float, h: float) -> void:
	var s := _make(it)
	var y0 := clampf(roundf(mid_y - s.size.y * 0.5), EDGE, maxf(EDGE, h - s.size.y - EDGE))
	s.position = Vector2(roundf(right - s.size.x), y0)
	_show(s)


func _make(it: Dictionary) -> ReelScroll:
	close()
	var s := ReelScroll.new()
	s.setup("perk_" + str(it.get("id", "")), true, "", PHASE)
	add_child(s)
	_fill(s, it)
	_scroll = s
	_id = str(it.get("id", ""))
	mouse_filter = Control.MOUSE_FILTER_STOP
	return s


func _show(s: ReelScroll) -> void:
	if not Settings.reduce_motion:
		s.play(&"scroll_in")
	AudioHub.play("card_flip")


## Zwija papirus (taśma `scroll_reject`, potem usunięcie); „Ogranicz ruch” – od razu.
func close() -> void:
	if _scroll == null:
		return
	var s := _scroll
	_scroll = null
	_id = ""
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Settings.reduce_motion or ReelScroll.frames() == null:
		s.queue_free()
	else:
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_closing.append(s)
		s.finished.connect(func(a: StringName) -> void:
			if a == &"scroll_reject":
				_closing.erase(s)
				s.queue_free())
		s.play(&"scroll_reject")
	closed.emit()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and is_open():
		accept_event()
		close()


## Treść na pergaminie – układ px płótna (ICON_BOX / NAME_RECT / KIND_RECT / TEXT_RECT).
func _fill(s: ReelScroll, it: Dictionary) -> void:
	var content := s.get_node_or_null(^"Clip/Content") as Control
	if content == null:
		return
	for c in content.get_children():
		(c as CanvasItem).visible = false
	var box := ICON_BOX
	var art := StringName(str(it.get("icon_id", "")))
	var ico := UiAssets.boxed(art, box.size)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiAssets.texture_filter(art) == CanvasItem.TEXTURE_FILTER_PARENT_NODE:
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ico.position = box.position + ((box.size - ico.size) * 0.5).round()
	content.add_child(ico)
	var nm := CardBits.tr_or(str(it.get("name_key", "")), str(it.get("id", "")).replace("_", " "))
	var name_l := _label(nm, &"LabelLabel", Pal.VOID, NAME_RECT)
	name_l.uppercase = true
	content.add_child(name_l)
	var kind_l := _label(tr(str(KIND_KEY.get(str(it.get("kind", "perk")), KIND_KEY["perk"]))), &"LabelLabel",
		Pal.SCAB, KIND_RECT)
	kind_l.uppercase = true
	content.add_child(kind_l)
	var tr_rect := TEXT_RECT
	var col := UiBits.vbox(TEXT_GAP)
	col.name = "PerkText"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.position = tr_rect.position
	col.size = tr_rect.size
	content.add_child(col)
	var texts: Array = []
	if int(it.get("level", 0)) > 0 and PerkStrip.max_level(it) > 1:  # poziom perka: „LEVEL 2/3”
		texts.append([tr("UI_PERK_STRIP_LEVEL_FMT").format({"n": int(it["level"]),
			"max": PerkStrip.max_level(it)}), Pal.SCAB])
	if PerkStrip.is_blocked(it):  # kara kontrolera: powód blokady
		texts.append([str(it.get("blocked_text", "")), Pal.SCAB])
	texts.append([str(it.get("desc", "")), Pal.SCAB_DEEP])
	if str(it.get("price", "")) != "":
		texts.append([str(it["price"]), Pal.SCAB])
	var h := 0.0
	for p: Array in texts:
		if str(p[0]) == "":
			continue
		var l := _label(str(p[0]), &"LabelBody", p[1], Rect2())
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = tr_rect.size.x
		col.add_child(l)
		h += _text_h(l, tr_rect.size.x) + (float(TEXT_GAP) if h > 0.0 else 0.0)
	var lp := maxi(0, ceili((h + 2.0 - tr_rect.size.y) / ReelScroll.LP))
	s.set_extra_lp(lp)
	col.size = tr_rect.size + Vector2(0, float(lp) * ReelScroll.LP)


static func _text_h(l: Label, w: float) -> float:
	var font := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	var lines := 0
	for para in l.text.split("\n"):
		var buf := TextParagraph.new()
		buf.width = w
		buf.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		buf.add_string(para, font, fs)
		lines += maxi(1, buf.get_line_count())
	return float(lines) * font.get_height(fs) + float(maxi(0, lines - 1) * LINE_SPACING)


static func _label(text: String, variation: StringName, color: Color, r: Rect2) -> Label:
	var l := UiBits.label(text, variation, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override(&"font_size", TEXT_SIZE)
	l.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if r.size != Vector2.ZERO:
		l.position = r.position
		l.size = r.size
		l.clip_text = true
	return l
