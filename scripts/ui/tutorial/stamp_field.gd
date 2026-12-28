# Pole odpowiedzi na druku K-1 (28.12.2026): pole na pieczątkę (paper_stamp_field.gd) z napisem u góry; pod nim puste
# miejsce na odcisk firmy (TAK) albo X (NIE).
extends "res://scripts/ui/paper_stamp_field.gd"

const WORD_ROW := Rect2(0, 12, 0, 40)
const STAMP_ROOM := Rect2(16, 60, 32, 78)  # lewy i górny margines odcisku, potem zapas w szerokości i wysokości
const CROSS := Rect2(114, 26, 252, 152)  # sam X z odcisku „odrzucone”, bez ramki


func _init(r: Rect2, text: String, px: int, yes: bool) -> void:
	super(r, WORD_ROW, px, Rect2(), 22, yes)
	word.uppercase = false
	word.text = text
	var room := stamp_room()
	set_imprint(LevelPaper.stamp(room, TILT) if yes else _cross(room))


func stamp_room() -> Rect2:
	return Rect2(STAMP_ROOM.position, size - STAMP_ROOM.size)


func close(chosen: bool) -> void:
	super(chosen)
	mouse_default_cursor_shape = Control.CURSOR_ARROW


static func _cross(room: Rect2) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = UiAssets.texture(&"stamp_denied")
	a.region = CROSS
	a.filter_clip = true
	var px := (CROSS.size * minf(room.size.x / CROSS.size.x, room.size.y / CROSS.size.y)).round()
	return LevelPaper.art(a, Rect2((room.get_center() - px * 0.5).round(), px))
