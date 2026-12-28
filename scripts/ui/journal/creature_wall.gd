# Stwory w Dzienniku: kartoteki ułożone grupami (`Run.journal` → bestiary.groups; nowa grupa w data/bestiary.json
# pojawia się tu sama). Grupa bierze tyle miejsca, ile ma kart; krótkie stoją obok siebie, długie łamią się na kilka
# rzędów, a gdy całość nie mieści się na ekranie, przewija ją kółko myszy.
extends ScrollContainer

const CARD := preload("res://scripts/ui/journal/creature_card.gd")
const CARD_GAP := Vector2(8, 14)
const GROUP_GAP := Vector2(44, 40)
const HEAD_H := 40.0
const HEAD_PX := 24

var _box := Control.new()
var _seen := []  # co ułożone


func _init() -> void:
	name = "Creatures"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.name = "Groups"
	_box.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_box)


func cards() -> Array[Node]:
	return _box.find_children("Card_*", "", true, false)


## `news` – klucze `rodzaj:id` stworów odkrytych od ostatniej wizyty.
func show_groups(groups: Array, news: Dictionary) -> void:
	var now := [groups, news.duplicate(), size.x, TranslationServer.get_locale()]
	if now == _seen:
		return
	_seen = now
	UiBits.clear(_box)
	var at := Vector2.ZERO
	var row_h := 0.0
	var n := 0
	for g: Dictionary in groups:
		var list: Array = g["entries"]
		if list.is_empty():
			continue
		var head := "%s  %d/%d" % [tr(str(g["name_key"])), g["met"], g["total"]]
		var step := CARD.SIZE + CARD_GAP
		var cols := mini(list.size(), maxi(1, int((size.x + CARD_GAP.x) / step.x)))
		@warning_ignore("integer_division")
		var lines := (list.size() + cols - 1) / cols
		var head_w := DocFont.BOLD.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, HEAD_PX).x
		var box := Vector2(maxf(cols * step.x - CARD_GAP.x, head_w), HEAD_H + lines * step.y - CARD_GAP.y)
		if at.x > 0.0 and at.x + box.x > size.x:
			at = Vector2(0.0, at.y + row_h + GROUP_GAP.y)
			row_h = 0.0
		_head(head, Rect2(at, Vector2(box.x, HEAD_H)))
		for i in list.size():
			var e: Dictionary = list[i]
			var c := CARD.new(e, news.has(key_of(e)), n)
			@warning_ignore("integer_division")
			c.position = at + Vector2((i % cols) * step.x, HEAD_H + (i / cols) * step.y)
			_box.add_child(c)
			n += 1
		at.x += box.x + GROUP_GAP.x
		row_h = maxf(row_h, box.y)
	_box.custom_minimum_size = Vector2(0.0, at.y + row_h + CARD.SHADOW.y)


static func key_of(e: Dictionary) -> String:
	return "%s:%s" % [e["kind"], e["id"]]


func _head(text: String, r: Rect2) -> void:
	var l := UiBits.label(text, &"LabelTitle", Pal.BONE_SHADE)
	DocFont.apply(l, HEAD_PX, true)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.uppercase = false
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 6)
	l.position = r.position
	l.size = r.size
	_box.add_child(l)
