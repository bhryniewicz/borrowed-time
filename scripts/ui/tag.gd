# Tag (system designu, Fundamenty): plakietka Silkscreen 16, krawędź 3 px. Warianty wg README komponentu:
# plain, sin, match, neutral, flow, bored, angry, grace. Kolory tylko z Pal.
class_name Tag
extends PanelContainer

## wariant → [tło, krawędź, tekst]
const VARIANTS := {
	&"plain": [Pal.PANEL, Pal.INK, Pal.BONE],
	&"sin": [Pal.BLOOD, Pal.ALARM, Pal.BONE],
	&"match": [Pal.VOID, Pal.BLOOD, Pal.ALARM],
	&"neutral": [Pal.VOID_2, Pal.ASH_LIGHT, Pal.BONE],
	&"flow": [Pal.VOID_2, Pal.FLESH, Pal.FLESH],
	&"bored": [Pal.VOID_2, Pal.FLESH, Pal.BONE_SHADE],
	&"angry": [Pal.SCAB, Pal.ALARM, Pal.ALARM],
	&"grace": [Pal.VOID_2, Pal.GRACE, Pal.BONE],
}

@export var variant: StringName = &"neutral":
	set(v):
		variant = v
		_apply()
@export var text_key: String = "":
	set(v):
		text_key = v
		_apply()


func _ready() -> void:
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_apply()


func _apply() -> void:
	if not is_inside_tree():
		return
	var c: Array = VARIANTS.get(variant, VARIANTS[&"neutral"])
	var sb := StyleBoxFlat.new()
	sb.bg_color = c[0]
	sb.border_color = c[1]
	sb.set_border_width_all(3)
	sb.set_content_margin_all(6)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.anti_aliasing = false
	add_theme_stylebox_override(&"panel", sb)
	var l := $Label as Label
	l.add_theme_color_override(&"font_color", c[2])
	if text_key != "":
		l.text = tr(text_key)
