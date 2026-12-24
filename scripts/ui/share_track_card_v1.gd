# WERSJA 1 (23.12.2026) – poprzedni koncept, zostaje do porównania na prośbę autora; nowy: share_track_card.gd.
# ShareTrackCardV1 – karta-druk PRZYDZIAŁ 7-nn wskazanego kamienia: ikona, rodzaj, nazwa i jedno zdanie, pod kreską próg
# i ile brakuje, a w polu pieczątki odcisk ZATWIERDZONO albo powód, czemu puste. Zakryty kamień nie zdradza treści.
class_name ShareTrackCardV1
extends Control

const SIZE := Vector2(600, 420)  # układ jak w gen_share_track.py: CARD
const ICON := Rect2(36, 72, 160, 160)
const STAMP := Rect2(330, 296, 240, 76)
const TEXT_X := 216.0
const TEXT_W := 356.0
const KIND_Y := 66.0
const NAME_Y := 94.0
const NAME_PX := 34
const NAME_MIN_PX := 24
const DESC_Y := 146.0
const DESC_PX := 23
const FOOT_X := 36.0
const ROW_W := 276.0
const ROWS: Array[float] = [272.0, 316.0]
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const ENTER_S := 0.12
const ENTER_DY := 14.0


## `missing` – ile udziałów brakuje (0 – osiągnięty).
static func make(index: int, item: Dictionary, state: ShareTrackNoteV1.State, missing: int) -> ShareTrackCardV1:
	var c := ShareTrackCardV1.new()
	c.name = "Card"
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c._fill(index, item, state == ShareTrackNoteV1.State.HIDDEN, missing)
	return c


func enter() -> void:
	if Settings.reduce_motion:
		return
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, ENTER_S)


func _fill(index: int, item: Dictionary, secret: bool, missing: int) -> void:
	var tex := UiAssets.texture(&"share_v1_card", Vector2i(SIZE))
	var sh := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	sh.modulate = Color(Pal.INK, SHADOW_A)
	add_child(sh)
	add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	StaffFileBits.band(self, SIZE.x, tr("UI_SHARES_CARD_NO_FMT").format({"n": "%02d" % (index + 1)}), 38.0)
	if secret:
		_text("???", 60, ICON, Pal.VOID, true, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		add_child(ShareTrackNoteV1.icon_in(StringName(str(item["icon"])), ICON))
	var kind := "UI_SHARES_SECRET_KIND" if secret else "UI_SHARES_KIND_" + str(item["kind"]).to_upper()
	_text(tr(kind), 20, Rect2(TEXT_X, KIND_Y, TEXT_W, 24), Pal.BLOOD, true)
	var title := tr("UI_SHARES_SECRET_NAME" if secret else str(item["name_key"]))
	if title.contains(" · "):
		title = title.get_slice(" · ", 1)
	var px := NAME_PX
	while px > NAME_MIN_PX and DocFont.BOLD.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > TEXT_W:
		px -= 1
	_text(title, px, Rect2(TEXT_X, NAME_Y, TEXT_W, 44), Pal.VOID, true)
	var d := StaffFileBits.typed(tr("UI_SHARES_SECRET_DESC" if secret else str(item["desc_key"])), DESC_PX, Pal.VOID)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # przed polem: inaczej Label rozpycha się do jednego wiersza
	StaffFileBits.put(self, d, Rect2(TEXT_X, DESC_Y, TEXT_W, 104))
	d.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_row(ROWS[0], "UI_SHARES_ROW_AT", ShareTrackNoteV1.num(int(item["at"])), Pal.VOID)
	if missing > 0:
		_row(ROWS[1], "UI_SHARES_ROW_MISSING", ShareTrackNoteV1.num(missing), Pal.BLOOD)
		_text(tr("UI_SHARES_WAITING"), 19, STAMP, Pal.FLESH_DARK, false, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		add_child(ShareTrackNoteV1.approved(STAMP.grow_individual(-6, -9, -6, -9), -3.0))


func _row(y: float, key: String, value: String, col: Color) -> void:
	_text(tr(key), DESC_PX, Rect2(FOOT_X, y, ROW_W, 34), Pal.VOID)
	_text(value, 30, Rect2(FOOT_X, y, ROW_W, 34), col, true, HORIZONTAL_ALIGNMENT_RIGHT)


func _text(text: String, px: int, r: Rect2, col: Color, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return StaffFileBits.put(self, StaffFileBits.typed(text, px, col, bold), r, align)
