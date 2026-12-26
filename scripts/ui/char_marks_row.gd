# CharMarksRow – rząd znaków ukończeń postaci na dole karty pracownika (CharInfoBody, wybór postaci). Znak = mały
# pikselowy stempel (`char_mark_<id>_<stan>`, art/v3/gen_char_marks.py) w jednym z dwóch stanów: `off` – czarny odcisk,
# niezdobyty; `blood` – mistrzowski, w swojej barwie i oprawiony krwią.
# Bez dymków i reakcji na kursor – gracz sam odkrywa, co znaczą (decyzja autora 24.12.2026).
# Od 25.12.2026 NIEUŻYWANY w grze: kartę zajmuje jedna odznaka ukończenia (CharDoneBadge); rząd czeka na decyzję autora.
# Sama grafika: logiki zdobywania nie ma. Stan wchodzi tylko przez `set_marks([{id, state}])` – brak znaku = `off`.
class_name CharMarksRow
extends Control

const OFF := &"off"
const MASTER := &"blood"
const IDS: Array[StringName] = [&"horns", &"skull", &"crown", &"gate", &"dice", &"watch"]
const TEX_PREFIX := "char_mark_"
const CELL := Vector2(48, 52)  # 24×26 px w skali ×2; sam znak 36×36, reszta to miejsce na krew
const STEP := 76.0

## DANE POKAZOWE (do czasu logiki znaków): znaki mistrzowskie; każda postać inny układ, Skazaniec bez żadnego.
const DEMO := {
	&"butcher": [&"horns", &"skull"],
	&"penitent": IDS,
	&"gambler": [&"horns", &"skull", &"gate", &"dice"],
	&"clockmaker": [&"horns", &"crown", &"watch"],
}

var _state := {}  # id → stan


## Lista znaków pokazowych postaci `id` w kształcie `set_marks`.
static func demo(id: StringName) -> Array:
	return (DEMO.get(id, []) as Array).map(func(m: StringName) -> Dictionary: return {"id": m, "state": MASTER})


static func row_size() -> Vector2:
	return Vector2(STEP * (IDS.size() - 1) + CELL.x, CELL.y)


func _init() -> void:
	name = "Marks"
	size = row_size()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_marks([])


## Jedyne wejście: [{id, state}].
func set_marks(marks: Array) -> void:
	_state.clear()
	for m: Dictionary in marks:
		_state[StringName(str(m.get("id", "")))] = StringName(str(m.get("state", OFF)))
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for i in IDS.size():
		var tex_id := StringName("%s%s_%s" % [TEX_PREFIX, IDS[i], state_of(IDS[i])])
		var t := LevelPaper.art(UiAssets.texture(tex_id), Rect2(Vector2(STEP * i, 0), CELL))
		t.name = "Mark_%s" % IDS[i]
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)


func state_of(id: StringName) -> StringName:
	return MASTER if _state.get(id, OFF) == MASTER else OFF
