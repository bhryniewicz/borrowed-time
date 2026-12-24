# ControllerForm – PROTOKÓŁ kontroli (wersja B wejścia kontrolera, tylko do porównania w sondzie; 24.12.2026): prawdziwy
# druk UNDEVIL INC. – papier, bordowy pasek, wydarte zdjęcie i pismo jak ChoiceSheet, duże pole na stempel „KONTROLA”.
# Arkusz `controller_form` (art/v3/gen_controller_visit.py – te same współrzędne). Nieruchomy, bez klikania.
class_name ControllerForm
extends Control

const SIZE := Vector2(1040, 800)
const FIELD := Rect2(170, 392, 700, 360)
const HEAD := Rect2(36, 31, 974, 24)
const TITLE := Rect2(320, 84, 680, 62)
const BODY := Rect2(320, 154, 680, 200)
const TITLE_PX := 52
const BODY_PX := 26
const ICON_PX := 6.0  # piksel kontrolera na zdjęciu
const ICON_SRC := 3.0


func _init() -> void:
	name = "ControllerForm"
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var paper := UiAssets.texture(&"controller_form", Vector2i(SIZE))
	var shadow := LevelPaper.art(paper, Rect2(ChoiceSheet.SHADOW, SIZE))
	shadow.modulate = Color(Pal.VOID, ChoiceSheet.SHADOW_A)
	add_child(shadow)
	var photo := ChoiceSheet.PHOTO
	add_child(LevelPaper.art(UiAssets.texture(ChoiceSheet.FOG, Vector2i(photo.size)), photo))
	var tex := UiAssets.texture(&"reel_sym_controller", Vector2i(84, 84))
	var sz := tex.get_size() * ICON_PX / ICON_SRC
	var face := LevelPaper.art(tex, Rect2((photo.get_center() - sz * 0.5).round(), sz))
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(face)
	add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	for h: Array in [[tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT],
			[tr("UI_CONTROLLER_DOC"), HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := LevelPaper.ink(h[0], 16, Pal.BONE, HEAD, h[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(l)
	var title := LevelPaper.ink(tr("UI_DECREE_TITLE"), TITLE_PX, Pal.INK, TITLE)
	DocFont.apply(title, TITLE_PX)
	add_child(title)
	var body := LevelPaper.body(tr("UI_DECREE_BODY"), Pal.SCAB_DEEP, BODY)
	DocFont.apply(body, BODY_PX)
	body.size = BODY.size
	add_child(body)
