# Stan Maszyny po ciosie stwora (27.12.2026, ROBOCZE; dziecko MachineView): płytka na bryle ze znakiem i liczbą.
# Wyłączona – znak zasilania i sekundy do końca (`disabled_s`), spowolniona – szewrony w dół i o ile wolniej
# (`slow_pct`). Dolna kreska płytki to pozostały czas. Oba naraz – dwie płytki. Zgaszenie bryły: MachineHealthView.
extends Control

const U := 3.0
const ROW_H := 38.0
const ICON := 28.0
const PAD := 7.0
const GAP := 5.0
const BOTTOM := 64.0  # dolny brzeg płytek w układzie MachineView: na bryle, nad głowami stworów przy cokole
const OFF := &"icon_state_off"
const SLOW := &"icon_state_slow"

var _rows: Array[Dictionary] = []  # {icon, text, left, edge}
var _top := {}  # znak → najdłuższy widziany czas (pełna kreska)


func _init() -> void:
	name = "StateTag"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1  # nad Maszyną z bliższego rzędu
	visible = false


func sync(m: Dictionary) -> void:
	_rows.clear()
	if not bool(m.get("broken", false)):
		var off := float(m.get("disabled_s", 0.0))
		var slowed := float(m.get("slowed_s", 0.0))
		_row(OFF, off, tr("UI_MACHINE_OFF_FMT").format({"n": ceili(off)}), Pal.ALARM)
		_row(SLOW, slowed, tr("UI_MACHINE_SLOW_FMT").format({"n": roundi(float(m.get("slow_pct", 0.0)) * 100.0)}),
			Pal.BONE_SHADE)
	visible = not _rows.is_empty()
	if visible:
		queue_redraw()


## Napisy widocznych płytek (testy).
func texts() -> Array:
	return _rows.map(func(r: Dictionary) -> String: return r["text"])


func _row(icon: StringName, left: float, text: String, edge: Color) -> void:
	if left <= 0.0:
		_top.erase(icon)
		return
	_top[icon] = maxf(left, float(_top.get(icon, 0.0)))
	_rows.append({"icon": icon, "text": text, "left": left / float(_top[icon]), "edge": edge})


func _draw() -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var y := BOTTOM - ROW_H * _rows.size()
	for r in _rows:
		var tw := f.get_string_size(r["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var w := snappedf(PAD * 2.0 + ICON + GAP + tw, 2.0)
		var box := Rect2(roundf((MachineView.SIZE.x - w) * 0.5), y, w, ROW_H - 2.0)
		draw_rect(Rect2(box.position + Vector2(U, U), box.size), Pal.INK)
		draw_rect(box, Pal.VOID)
		draw_rect(box.grow(-1.0), r["edge"])
		draw_rect(box.grow(-U), Pal.VOID_2)
		draw_texture_rect(UiAssets.texture(r["icon"]),
			Rect2(box.position + Vector2(PAD, 3.0), Vector2(ICON, ICON)), false)
		PhaseBossBar.say(self, f, px, r["text"],
			Vector2(box.position.x + PAD + ICON + GAP + tw * 0.5, box.position.y + 16.0), Pal.BONE)
		var bar := Rect2(box.position.x + U, box.end.y - U * 2.0, box.size.x - U * 2.0, U)
		draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * float(r["left"])), U)), r["edge"])
		y += ROW_H
