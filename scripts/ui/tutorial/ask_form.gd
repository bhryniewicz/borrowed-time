# Druk pytania przed pierwszym zleceniem: „Uruchomić szkolenie wstępne?” – TAK / NIE (papier `form_credit_warning`,
# pola PaperChoice jak na innych drukach). Tylko pyta: `answered(yes)`; decyzję woła _hub.gd.
extends Control

signal answered(yes: bool)

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const PAPER := &"form_credit_warning"
const SIZE := Vector2(880, 420)
const HEAD := Rect2(36, 31, 814, 24)
const TITLE := Rect2(36, 70, 814, 66)
const NOTE := Rect2(36, 160, 814, 40)
const YES := Rect2(56, 236, 368, 116)
const NO := Rect2(456, 236, 368, 116)
const SHADOW := Vector2(8, 10)

var choices: Array[PaperChoice] = []
var _pick := 0


func _init() -> void:
	name = "AskForm"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var tex := UiAssets.texture(PAPER, Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, 0.6)
	add_child(shade)
	add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	for it: Array in [["UI_FORM_COMPANY", HORIZONTAL_ALIGNMENT_LEFT], ["UI_TUT_FORM_NO", HORIZONTAL_ALIGNMENT_RIGHT]]:
		var band := LevelPaper.ink(tr(it[0]), 16, Pal.BONE, HEAD, it[1])
		band.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(band)
	var q := tr("UI_TUT_ASK_TITLE")
	var title := ART.typed(q, ART.fit(DocFont.REGULAR, q, 44, TITLE.size.x), Pal.INK, TITLE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	add_child(ART.typed(tr("UI_TUT_ASK_BODY"), 26, Pal.VOID, NOTE))
	_choice(YES, "UI_TUT_ASK_YES", true)
	_choice(NO, "UI_TUT_ASK_NO", false)


func _choice(r: Rect2, key: String, yes: bool) -> void:
	var px := ART.fit(DocFont.BOLD, tr(key), 28, r.size.x - 40.0)
	var c := PaperChoice.new(r, Rect2(0, 0, 0, r.size.y), px, Rect2(), 22, yes)
	c.word.text = tr(key)
	c.pressed.connect(func() -> void: answered.emit(yes))
	add_child(c)
	choices.append(c)


# --- klawisze (_hub.gd) ---

func pick(dir: int) -> void:
	if get_viewport().gui_get_focus_owner() in choices:
		_pick = posmod(_pick + dir, choices.size())
	choices[_pick].grab_focus()


func accept() -> void:
	if get_viewport().gui_get_focus_owner() in choices:
		answered.emit(_pick == 0)
	else:
		pick(0)
