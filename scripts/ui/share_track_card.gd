# ShareTrackCard – opis rzeczy pod wskazaną karteczką (najechanie, klawisze, pad): ikona, rodzaj, nazwa i jedno zdanie,
# a pod kreską który to próg kursu i co przychodzi razem z nią. W polu pieczątki odcisk UNDEVIL INC. albo „czeka na
# zgodę”; przed odblokowaniem ikona jest rysunkiem piórem, jak na karteczce.
class_name ShareTrackCard
extends Control

const SIZE := Vector2(560, 350)  # układ jak w gen_share_track.py: CARD
const ICON := Rect2(30, 72, 150, 150)
const ICON_PAD := 11.0
const STAMP := Rect2(366, 248, 166, 80)
const TEXT_X := 198.0
const TEXT_W := 336.0
const KIND_Y := 66.0
const NAME_Y := 92.0
const NAME_PX := 34
const NAME_MIN_PX := 24
const DESC_Y := 140.0
const DESC_PX := 22
const STEP := Rect2(30, 244, 310, 34)
const WITH := Rect2(30, 280, 320, 46)
const WITH_PX := 18
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const ENTER_S := 0.12
const ENTER_DY := 14.0


## `step` – który próg z ilu (`4 / 16`), `with` – nazwy rzeczy odblokowanych tym samym progiem.
static func make(index: int, item: Dictionary, done: bool, step: String, with: PackedStringArray) -> ShareTrackCard:
	var c := ShareTrackCard.new()
	c.name = "Card"
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c._fill(index, item, done, step, with)
	return c


func enter() -> void:
	if Settings.reduce_motion:
		return
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, ENTER_S)


func _fill(index: int, item: Dictionary, done: bool, step: String, with: PackedStringArray) -> void:
	var tex := UiAssets.texture(&"share_card", Vector2i(SIZE))
	var sh := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	sh.modulate = Color(Pal.INK, SHADOW_A)
	add_child(sh)
	add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	StaffFileBits.band(self, SIZE.x, tr("UI_SHARES_CARD_NO_FMT").format({"n": "%02d" % (index + 1)}), 38.0)
	var icon := ShareTrackNote.icon_in(StringName(str(item["icon"])), ICON.grow(-ICON_PAD))
	if not done:
		ShareTrackNote.sketch(icon).set_shader_parameter(&"ink", Pal.SCAB)
	add_child(icon)
	_text(tr("UI_SHARES_KIND_" + str(item["kind"]).to_upper()), 20, Rect2(TEXT_X, KIND_Y, TEXT_W, 24), Pal.BLOOD, true)
	var title := ShareTrackNote.short_name(item)
	var px := NAME_PX
	while px > NAME_MIN_PX and DocFont.BOLD.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > TEXT_W:
		px -= 1
	_text(title, px, Rect2(TEXT_X, NAME_Y, TEXT_W, 44), Pal.VOID, true)
	var d := StaffFileBits.typed(tr(str(item["desc_key"])), DESC_PX, Pal.VOID)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # przed polem: inaczej Label rozpycha się do jednego wiersza
	StaffFileBits.put(self, d, Rect2(TEXT_X, DESC_Y, TEXT_W, 90))
	d.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text(tr("UI_SHARES_ROW_LEVEL"), DESC_PX, STEP, Pal.VOID)
	_text(step, 28, STEP, Pal.VOID, true, HORIZONTAL_ALIGNMENT_RIGHT)
	if not with.is_empty():
		var t := StaffFileBits.typed(tr("UI_SHARES_ROW_WITH").format({"list": ", ".join(with)}), WITH_PX, Pal.SCAB)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		StaffFileBits.put(self, t, WITH)
	if done:
		add_child(LevelPaper.stamp(STAMP.grow(-1.0), -4.0))
	else:
		_text(tr("UI_SHARES_WAITING"), 18, STAMP, Pal.FLESH_DARK, false, HORIZONTAL_ALIGNMENT_CENTER)


func _text(text: String, px: int, r: Rect2, col: Color, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	return StaffFileBits.put(self, StaffFileBits.typed(text, px, col, bold), r, align)
