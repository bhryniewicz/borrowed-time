# Stan Maszyny po ciosie stwora (27.12.2026, ROBOCZE; dziecko MachineView): płytka na czubku bryły ze znakiem i
# liczbą. Stwory stoją przy cokole, więc u góry jej nie zasłaniają ani ona ich (28.12.2026).
# Wyłączona – znak zasilania i sekundy do końca (`disabled_s`), spowolniona – szewrony w dół i o ile wolniej
# (`slow_pct`). Dolna kreska płytki to pozostały czas. Oba naraz – dwie płytki obok siebie. Zgaszenie bryły:
# MachineHealthView. Trzyma ją boss i końca nie widać (`disabled_held`, `slowed_held`): zamiast sekund i kreski kłódka.
extends Control

const U := 3.0
const BOX_H := 34.0
const ICON := 28.0  # znak 14×14 ×2
const PAD := 5.0
const GAP := 4.0
const NEXT := 4.0  # między płytkami
const DROP := 11.0  # pod paskiem życia i wskaźnikiem umiejętności
const OFF := &"icon_state_off"
const SLOW := &"icon_state_slow"
const HELD := &"mbuild_permit_lock"  # „dopóki trzyma”
const HELD_H := 18.0

var _rows: Array[Dictionary] = []  # {icon, text, left, edge, held}
var _y := 0.0
var _top := {}  # znak → najdłuższy widziany czas (pełna kreska)


func _init() -> void:
	name = "StateTag"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


## `bar` – pasek życia w układzie MachineView (stoi tuż nad bryłą).
func sync(m: Dictionary, bar: Rect2) -> void:
	_y = bar.end.y + DROP
	_rows.clear()
	if not bool(m.get("broken", false)):
		var off := float(m.get("disabled_s", 0.0))
		var slowed := float(m.get("slowed_s", 0.0))
		_row(OFF, off, tr("UI_MACHINE_OFF_FMT").format({"n": ceili(off)}), Pal.ALARM,
			bool(m.get("disabled_held", false)))
		_row(SLOW, slowed, tr("UI_MACHINE_SLOW_FMT").format({"n": roundi(float(m.get("slow_pct", 0.0)) * 100.0)}),
			Pal.BONE_SHADE, bool(m.get("slowed_held", false)))
	visible = not _rows.is_empty()
	if visible:
		queue_redraw()


## Napisy widocznych płytek (testy).
func texts() -> Array:
	return _rows.map(func(r: Dictionary) -> String: return r["text"])


func _row(icon: StringName, left: float, text: String, edge: Color, held: bool) -> void:
	if left <= 0.0 and not held:
		_top.erase(icon)
		return
	if held:  # sekundy nic nie znaczą; o ile wolniej – znaczy
		_top.erase(icon)
		_rows.append({"icon": icon, "text": "" if icon == OFF else text, "left": 0.0, "edge": edge, "held": true})
		return
	_top[icon] = maxf(left, float(_top.get(icon, 0.0)))
	_rows.append({"icon": icon, "text": text, "left": left / float(_top[icon]), "edge": edge, "held": false})


func _draw() -> void:
	var f := get_theme_font(&"font", &"LabelLabel")
	var px := get_theme_font_size(&"font_size", &"LabelLabel")
	var texts_w := _rows.map(func(r: Dictionary) -> float:
		return f.get_string_size(r["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var x := MachineView.SIZE.x + NEXT
	for i in _rows.size():
		x -= _box_w(texts_w[i], _rows[i]["held"]) + NEXT
	x = roundf(x * 0.5)
	for i in _rows.size():
		var r := _rows[i]
		var tw: float = texts_w[i]
		var box := Rect2(x, _y, _box_w(tw, r["held"]), BOX_H)
		draw_rect(Rect2(box.position + Vector2(U, U), box.size), Pal.INK)
		draw_rect(box, Pal.VOID)
		draw_rect(box.grow(-1.0), r["edge"])
		draw_rect(box.grow(-U), Pal.VOID_2)
		draw_texture_rect(UiAssets.texture(r["icon"]),
			Rect2(box.position + Vector2(PAD, 1.0), Vector2(ICON, ICON)), false)
		PhaseBossBar.say(self, f, px, r["text"],
			Vector2(box.position.x + PAD + ICON + GAP + tw * 0.5, box.position.y + 15.0), Pal.BONE)
		x += box.size.x + NEXT
		if r["held"]:
			var lock := _lock_px()
			var at := Vector2(box.end.x - PAD - lock.x, box.get_center().y - lock.y * 0.5)
			draw_texture_rect(UiAssets.texture(HELD), Rect2(at.round(), lock), false)
			continue
		var bar := Rect2(box.position.x + U, box.end.y - U * 2.0, box.size.x - U * 2.0, U)
		draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * float(r["left"])), U)), r["edge"])


func _box_w(text_w: float, held: bool) -> float:
	var lock := 0.0 if not held else _lock_px().x + (GAP if text_w > 0.0 else 0.0)
	return snappedf(PAD * 2.0 + ICON + GAP + text_w + lock, 2.0)


func _lock_px() -> Vector2:
	var px := UiAssets.texture(HELD).get_size()
	return (px * HELD_H / px.y).round()
