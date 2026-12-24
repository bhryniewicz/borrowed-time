# MachinePanelNav – rząd miniatur stojących Maszyn u dołu panelu Maszyny (autor 27.12.2026: przechodzenie „w trochę
# innej formie”): klik w miniaturę otwiera kartę tej sztuki, bieżąca ma ramkę `bone`. Kolejność jak w snapshocie.
# Stoi jedna Maszyna – rzędu nie ma. Więcej niż BIG_MAX sztuk – mniejsze miniatury, żeby zmieściły się w jednym rzędzie.
class_name MachinePanelNav
extends Control

## Miniatura o `delta` miejsc dalej (ujemne – w lewo).
signal chosen(delta: int)

const W := 804.0
const H := 92.0
const GAP := 6.0
const BIG := Vector2(84, 92)
const SMALL := Vector2(44, 56)
const BIG_MAX := 8
const SRC := Rect2(1, 1, 126, 126)  # siatka 42×42 ×3 w pliku 128 px
const STRIP_H := 4.0

var _ids: Array[int] = []
var _cur := -1
var _hot := -1
var _sig := ""


func _init() -> void:
	name = "Nav"
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `machines` – wpisy snapshotu, `current` – numer sztuki na karcie.
func setup(machines: Array, current: int) -> void:
	var sig := str([machines.map(func(m: Dictionary) -> int: return int(m["id"])), current])
	if sig == _sig:
		return
	_sig = sig
	_cur = current
	_ids.clear()
	_hot = -1
	UiBits.clear(self)
	visible = machines.size() > 1
	var cell := BIG if machines.size() <= BIG_MAX else SMALL
	var step := cell.x + GAP
	var x0 := roundf((W - step * machines.size() + GAP) * 0.5)
	for i in machines.size():
		var id := int(machines[i]["id"])
		var def := DB.machine(StringName(str(machines[i]["def"]))) as MachineDef
		_ids.append(id)
		var c := Control.new()
		c.name = "Thumb_%d" % id
		c.position = Vector2(x0 + step * i, H - cell.y)
		c.size = cell
		c.tooltip_text = tr(def.name_key)
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.mouse_default_cursor_shape = Control.CURSOR_ARROW if id == current else Control.CURSOR_POINTING_HAND
		c.draw.connect(_draw_thumb.bind(c, def, id))
		c.mouse_entered.connect(_point.bind(c, id, true))
		c.mouse_exited.connect(_point.bind(c, id, false))
		c.gui_input.connect(func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and id != _cur:
				AudioHub.play("ui_click")
				chosen.emit(_ids.find(id) - _ids.find(_cur)))
		add_child(c)


func count() -> int:
	return _ids.size()


func _point(c: Control, id: int, on: bool) -> void:
	_hot = id if on else (-1 if _hot == id else _hot)
	if on and id != _cur:
		AudioHub.play("ui_hover")
	c.queue_redraw()


func _draw_thumb(c: Control, def: MachineDef, id: int) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	var on := id == _cur
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-3), Pal.PANEL if on else Pal.VOID_2)
	var side := 84.0 if c.size == BIG else 42.0
	var at := Vector2(roundf((r.size.x - side) * 0.5), r.size.y - STRIP_H - 4.0 - side)
	c.draw_texture_rect_region(UiAssets.texture(def.icon_id), Rect2(at, Vector2(side, side)), SRC,
		Color.WHITE if on or id == _hot else LevelPaper.shade(0.35))
	c.draw_rect(Rect2(6, r.size.y - STRIP_H - 4.0, r.size.x - 12, STRIP_H), Pal.FAMILY_FRAME.get(def.family, Pal.PANEL))
	var edge := Pal.BONE if on else (Pal.FLESH if id == _hot else Pal.PANEL)
	c.draw_rect(r.grow(-1.5), edge, false, 3.0)
