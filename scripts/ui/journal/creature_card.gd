# Kartoteka stwora w Dzienniku: zdjęcie, nazwa, liczba zabitych. Niespotkany: czarna sylwetka, znak zapytania i „???”.
# Świeżo odkryty ma złotą ramkę zdjęcia i złoty romb. Tylko rysuje wpis z `Run.journal` (bestiary → entries).
extends Control

const SIZE := Vector2(140, 232)  # = gen_journal.py CARD
const PAPERS := 3
const PHOTO := Rect2(12, 12, 116, 124)
const PHOTO_PAD := 6.0
const NAME := Rect2(8, 142, 124, 42)
const NAME_PX := 17
const NAME_MIN_PX := 12
const LINE_H := 20.0
const KILLS_Y := 204.0  # środek wiersza zabitych
const KILLS_PX := 20
const KILL_ICON := Vector2(22, 24)
const UNKNOWN := "???"
const UNKNOWN_PX := 60.0
const DIM := 0.12
const DIM_UNKNOWN := 0.45
const SHADOW := Vector2(4, 5)

static var _used := {}  # id grafiki → prostokąt samej postaci

var entry := {}
var fresh := false
var _paper: StringName


func _init(p_entry: Dictionary, p_fresh: bool, place: int) -> void:
	entry = p_entry
	fresh = p_fresh
	name = "Card_%s_%s" % [entry["kind"], entry["id"]]
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_paper = StringName("journal_card_%d" % (place % PAPERS + 1))


func known() -> bool:
	return bool(entry["met"])


func title() -> String:
	return ScreenBanner.title_case(tr(str(entry["name_key"]))) if known() else UNKNOWN


func _draw() -> void:
	var tex := UiAssets.texture(_paper)
	draw_texture(tex, SHADOW, Color(Pal.VOID_DEEP, 0.6))
	draw_texture(tex, Vector2.ZERO, LevelPaper.shade(DIM if known() else DIM_UNKNOWN))
	draw_rect(PHOTO.grow(3.0), Pal.GOLD if fresh else Pal.INK)
	draw_rect(PHOTO.grow(1.0), Pal.INK)
	draw_rect(PHOTO, Pal.ASH_LIGHT if known() else Pal.PANEL)
	_figure()
	_name()
	if known():
		_kills()
	if fresh:
		var at := Vector2(PHOTO.end.x - 2.0, PHOTO.position.y + 2.0)
		MachinePermit.diamond(self, at, 11, Pal.INK)
		MachinePermit.diamond(self, at, 8, Pal.GOLD)


func _figure() -> void:
	var id := StringName(str(entry["art_id"]))
	if UiAssets.has(id):
		var tex := UiAssets.texture(id)
		var src := _figure_rect(id, tex)
		var room := PHOTO.grow(-PHOTO_PAD)
		var s := src.size * minf(room.size.x / src.size.x, room.size.y / src.size.y)
		var at := Vector2(room.get_center().x - s.x * 0.5, room.end.y - s.y)  # stoi na dole zdjęcia
		draw_texture_rect_region(tex, Rect2(at.round(), s.round()), src, Color.WHITE if known() else Pal.VOID)
	if not known():
		var box := Vector2.ONE * UNKNOWN_PX
		draw_texture_rect(UiAssets.texture(CharStoneRow.UNKNOWN_ID), Rect2((PHOTO.get_center() - box * 0.5).round(), box),
			false)


static func _figure_rect(id: StringName, tex: Texture2D) -> Rect2:
	if not _used.has(id):
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		_used[id] = Rect2(img.get_used_rect())
	return _used[id]


func _name() -> void:
	var words := title().split(" ")
	var px := NAME_PX
	while px > NAME_MIN_PX and Array(words).any(func(w: String) -> bool: return _width(w, px) > NAME.size.x):
		px -= 1
	var lines: Array[String] = []
	for w in words:
		if not lines.is_empty() and _width(lines[-1] + " " + w, px) <= NAME.size.x:
			lines[-1] += " " + w
		else:
			lines.append(w)
	var y := NAME.get_center().y - lines.size() * LINE_H * 0.5 + LINE_H * 0.5 + px * 0.35
	for l in lines:
		draw_string(DocFont.BOLD, Vector2(NAME.position.x, roundf(y)), l, HORIZONTAL_ALIGNMENT_CENTER, NAME.size.x, px,
			Pal.VOID_2)
		y += LINE_H


static func _width(text: String, px: int) -> float:
	return DocFont.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _kills() -> void:
	var text := UiBits.short_num(int(entry["kills"]))
	var w := KILL_ICON.x + 8.0 + _width(text, KILLS_PX)
	var x := roundf((SIZE.x - w) * 0.5)
	draw_texture_rect(UiAssets.texture(&"icon_kill"), Rect2(Vector2(x, KILLS_Y - KILL_ICON.y * 0.5), KILL_ICON), false)
	draw_string(DocFont.BOLD, Vector2(x + KILL_ICON.x + 8.0, KILLS_Y + KILLS_PX * 0.35), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, KILLS_PX, Pal.VOID_2)
