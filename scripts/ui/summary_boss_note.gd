# Druga kartka raportu po pierwszym bossie głównym daną postacią (decyzja autora 27.12.2026): wpis o bossie
# (`lore_key`), co się tej postaci otworzyło („Odblokowano: piętra 6–8” z imieniem) i pieczątka pokonanego bossa.
# Kładzie się na lewo od raportu, gdy raport jest gotowy: zjeżdża z góry, potem spada pieczątka. „Ogranicz ruch” –
# od razu gotowa. Dane: summary.unlocked_floors {from, to, lore_key, character}; papier – gen_summary_gamble.py `boss`.
extends Control

const PAPER := &"summary_boss_note"
const STAMP := &"stamp_boss_down"
const SIZE := Vector2(640, 600)
const HEAD := Rect2(36, 23, 574, 24)
const LORE := Rect2(36, 72, 574, 296)
const LORE_PX := 30
const LORE_MIN_PX := 20
const LEAD := 8
const RULE_Y := 378.0  # gen_summary_gamble.py: NOTE_RULE_Y
const FIELD := Rect2(330, 398, 288, 158)  # gen_summary_gamble.py: NOTE_FIELD
const OPENED := Rect2(36, 400, 284, 100)
const OPENED_PX := 34
const WHO := Rect2(36, 506, 284, 44)
const WHO_PX := 30
const STAMP_PAD := 10.0
const TILT := -5.0
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const SLIDE_S := 0.4
const STAMP_WAIT_S := 0.12

var _body: Control
var _stamp: TextureRect


func _init(floors: Dictionary) -> void:
	name = "BossNote"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = Control.new()
	_body.name = "Body"
	_body.size = SIZE
	_body.visible = false
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	var tex := UiAssets.texture(PAPER, Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_body.add_child(shade)
	_body.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	_band(tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_band(tr("UI_BOSS_NOTE_NO_FMT").format({"n": int(floors["from"]) - 1}), HORIZONTAL_ALIGNMENT_RIGHT)
	var lore := _typed(tr(str(floors["lore_key"])), LORE_PX, false, Pal.INK, LORE)
	lore.name = "Lore"
	_shrink(lore, LORE_PX)
	_typed(tr("UI_SUMMARY_UNLOCKED_FMT").format({"from": int(floors["from"]), "to": int(floors["to"])}), OPENED_PX, true,
		Pal.SCAB, OPENED).name = "Unlocked"
	_typed(tr("CHAR_%s_NAME" % str(floors["character"]).to_upper()), WHO_PX, false, Pal.INK, WHO).name = "Who"
	_stamp = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), TILT, STAMP)
	_stamp.name = "Stamp"
	_stamp.visible = false
	_body.add_child(_stamp)


func _band(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, HEAD, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(l)


func _typed(s: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.body(s, col, r)
	l.add_theme_constant_override(&"line_spacing", LEAD)
	DocFont.apply(l, px, bold)
	_body.add_child(l)
	return l


## Dłuższy wpis schodzi po 1 px, aż wejdzie nad kreskę.
func _shrink(l: Label, px: int) -> void:
	var f := l.get_theme_font(&"font")
	while px > LORE_MIN_PX and _height(f, l.text, px) > LORE.size.y:
		px -= 1
	DocFont.apply(l, px)


static func _height(f: Font, s: String, px: int) -> float:
	var h := f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, LORE.size.x, px).y
	return h + (h / f.get_height(px)) * LEAD


func play() -> void:
	if _body.visible:
		return
	_body.visible = true
	if Settings.reduce_motion:
		_stamp.visible = true
		return
	_body.position.y = -(position.y + SIZE.y + SHADOW.y)
	AudioHub.play("papyrus_unroll")
	var tw := create_tween()
	tw.tween_property(_body, "position:y", 0.0, SLIDE_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(STAMP_WAIT_S)
	tw.tween_callback(func() -> void: SummaryGambleField.fall(_stamp, _jolt))


func stamped() -> bool:
	return _stamp.visible


func _jolt() -> void:
	if not ScreenFX.enabled():
		return
	var tw := create_tween()
	for d: Vector2 in SummarySheet.SHEET_SHAKE + [Vector2.ZERO]:
		tw.tween_callback(func() -> void: _body.position = d)
		tw.tween_interval(SummarySheet.SHAKE_STEP_S)
