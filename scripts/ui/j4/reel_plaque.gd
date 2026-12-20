# ReelPlaque – plakietka / baner automatu (UI, pixel art): wypełnienie `void-deep`, obrys 1 px `ink`, ramka `border`
# (grubość `thick`), opcjonalnie wewnętrzna linia `border2`; napisy Silkscreen jeden pod drugim, wyśrodkowane.
# Tylko tokeny Pal, bez zaokrągleń i gradientów. Pozycję (środek) i kolory ustawia ReelHud co klatkę. Mroczny krój
# (17.12.2026): ramki scab/blood, litery bone-shade/flesh (bone tylko jako błysk), twardy cień `scab` 2 px.
class_name ReelPlaque
extends Control

const PAD := Vector2(10, 4)
const LINE_GAP := -2
## styl napisu „DARK” (np. JACKPOT!): wnętrze z koloru linii (scab/blood), obrys 2 px `void`, światło 2 px `bone-shade`
## na lewej-górnej krawędzi (twardy cień przesunięty w górę-lewo) – Silkscreen, bez skalowania węzła
const DARK := &"dark"
const DARK_OUTLINE := 2
const DARK_RIM := -2

var border: Color = Pal.SCAB
var border2: Variant = null  # Color albo null
var thick := 2

var _box: VBoxContainer
var _labels: Array[Label] = []
var _key := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override(&"separation", LINE_GAP)
	add_child(_box)


## Napisy: [[tekst, rozmiar, kolor(, ReelPlaque.DARK)], …]; przebudowa tylko przy zmianie tekstu/rozmiaru/stylu.
func set_lines(lines: Array) -> void:
	var key := str(lines.map(func(l: Array) -> String: return "%s|%d|%s" % [l[0], l[1], _style(l)]))
	if key != _key:
		_key = key
		for l in _labels:
			_box.remove_child(l)  # od razu poza pudełkiem – inaczej minimalny rozmiar liczy stare napisy
			l.queue_free()
		_labels.clear()
		for l: Array in lines:
			var lab := UiBits.label(str(l[0]), &"LabelTitle")
			lab.add_theme_font_size_override(&"font_size", int(l[1]))
			if _style(l) == DARK:
				lab.add_theme_color_override(&"font_outline_color", Pal.VOID)
				lab.add_theme_constant_override(&"outline_size", DARK_OUTLINE)
				lab.add_theme_color_override(&"font_shadow_color", Pal.BONE_SHADE)
				lab.add_theme_constant_override(&"shadow_offset_x", DARK_RIM)
				lab.add_theme_constant_override(&"shadow_offset_y", DARK_RIM)
			else:
				lab.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
				lab.add_theme_constant_override(&"shadow_offset_x", 2)
				lab.add_theme_constant_override(&"shadow_offset_y", 2)
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_box.add_child(lab)
			_labels.append(lab)
		_box.size = Vector2.ZERO
		_box.reset_size()
		size = (_box.get_combined_minimum_size() + PAD * 2.0).round()
		_box.position = PAD
		_box.size = size - PAD * 2.0
	for i in mini(lines.size(), _labels.size()):
		_labels[i].add_theme_color_override(&"font_color", lines[i][2])
	queue_redraw()


static func _style(l: Array) -> StringName:
	return StringName(str(l[3])) if l.size() > 3 else &""


## Ustawia środek plakietki (zaokrąglony do piksela).
func place(center: Vector2) -> void:
	position = (center - size * 0.5).round()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r.grow(1.0), Pal.INK)
	draw_rect(r, Pal.VOID_DEEP)
	draw_rect(r.grow(-thick * 0.5), border, false, thick)
	if border2 is Color:
		draw_rect(r.grow(-thick - 1.5), border2 as Color, false, 1.0)
