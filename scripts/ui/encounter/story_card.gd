# Druk z historyjką (wspólny dla Daru i złych eventów): pasek firmy z kodem, historyjka, kreska, środek z ikoną i
# napisami (dokłada klasa pochodna) i na dole pole stempla (sheet_button.gd).
extends "res://scripts/ui/encounter/sheet_button.gd"

const BOX := Bits.SHEET_BOX
const PAD := Bits.SHEET_PAD
const W := Bits.SHEET_W
const MID := BOX.x * 0.5
const STORY := Rect2(PAD, 64, W, 162)
const STORY_PX := 23
const RULE_Y := 236.0
const HEAD := Rect2(PAD, 246, W, 28)
const HEAD_PX := 20
const ICON := 104.0
const ICON_Y := 330.0
const NAME := Rect2(PAD, 384, W, 46)
const NAME_PX := 36
const ABOUT := Rect2(PAD, 435, W, 62)
const ABOUT_PX := 20
const FIELD := Rect2(MID - 135.0, 503, 270, 84)


func _init(story: String, at: Vector2, code: String, field := FIELD) -> void:
	super(Rect2(at, BOX), code, field)
	var l := Bits.wrapped(story, STORY_PX, STORY)
	l.name = "Story"
	_body.add_child(l)
	_body.add_child(LevelPaper.rect(Rect2(PAD, RULE_Y, W, 2), Pal.SCAB))


func _put(s: String, px: int, col: Color, r: Rect2) -> Label:
	var l := Bits.line(s, px, col, r, true, HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(l)
	return l


func _icon(id: String, px: float, mid: Vector2) -> Control:
	var t := UiAssets.boxed(StringName(id), Vector2.ONE * px)
	t.position = (mid - t.size * 0.5).round()
	_body.add_child(t)
	return t


func _about(s: String, r := ABOUT) -> Label:
	var l := Bits.wrapped(s, ABOUT_PX, r)
	l.name = "About"
	_body.add_child(l)
	return l
