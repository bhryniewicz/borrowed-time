# CharMarksRow – rząd znaków ukończeń postaci na dole karty pracownika (CharInfoBody, wybór postaci). Znak = mały
# pikselowy stempel (`char_mark_<id>_<stan>`, art/v3/gen_char_marks.py) w jednym z trzech stanów: `off` – czarny
# odcisk, do zdobycia; `on` – zdobyty, w swojej barwie; `blood` – zdobyty w najtrudniejszej wersji, oprawiony krwią.
# Najechanie – karteczka (UiTip) z nazwą, warunkiem i stanem, pod znakiem, w szerokości karty.
# Sama grafika: logiki zdobywania jeszcze nie ma. Stan wchodzi tylko przez `set_marks([{id, state}])` – brak znaku na
# liście = `off`. Karta bierze listę z pola `marks` postaci; do czasu logiki ekran wyboru wstawia tam dane z DEMO.
class_name CharMarksRow
extends Control

const OFF := &"off"
const ON := &"on"
const BLOOD := &"blood"
const IDS: Array[StringName] = [&"horns", &"skull", &"eye", &"crown", &"gate", &"axe", &"dice", &"crystal",
	&"watch", &"seal"]
const TEX_PREFIX := "char_mark_"
const CELL := Vector2(48, 52)  # 24×26 px w skali ×2; sam znak 36×36, reszta to miejsce na krew
const STEP := 55.0
const TIP_W := 300.0
const TIP_GAP := 6.0
const TIP_Z := 20  # nad kamieniami postaci
const STATE_KEYS := {OFF: "UI_CS_MARK_STATE_OFF", ON: "UI_CS_MARK_STATE_ON", BLOOD: "UI_CS_MARK_STATE_BLOOD"}
## Znaki, których nazwa i warunek są ukryte („???”), dopóki nie zostaną zdobyte. HIDE_ALL ukrywa każdy niezdobyty.
const SECRET: Array[StringName] = [&"gate"]
const HIDE_ALL := false

## DANE POKAZOWE (do czasu logiki znaków): po jednym układzie na postać, żeby było widać każdy stan.
const DEMO_BLOOD_ALL := &"penitent"
const DEMO := {
	&"butcher": {&"horns": ON, &"skull": ON, &"eye": ON, &"axe": ON, &"crystal": ON},
	&"gambler": {&"horns": BLOOD, &"skull": BLOOD, &"eye": ON, &"crown": ON, &"gate": ON, &"dice": BLOOD,
		&"seal": ON},
	&"clockmaker": {&"horns": ON, &"skull": ON, &"watch": BLOOD},
}

static var hide_all := HIDE_ALL  # sonda i testy pokazują oba warianty dymku

var _state := {}  # id → stan
var _tip: PanelContainer


## Lista znaków pokazowych postaci `id` w kształcie `set_marks`.
static func demo(id: StringName) -> Array:
	var got: Dictionary = DEMO.get(id, {})
	return IDS.map(func(m: StringName) -> Dictionary:
		return {"id": m, "state": BLOOD if id == DEMO_BLOOD_ALL else got.get(m, OFF)})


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
	_hide_tip()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for i in IDS.size():
		var tex_id := StringName("%s%s_%s" % [TEX_PREFIX, IDS[i], state_of(IDS[i])])
		var t := LevelPaper.art(UiAssets.texture(tex_id), Rect2(Vector2(STEP * i, 0), CELL))
		t.name = "Mark_%s" % IDS[i]
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_STOP
		t.mouse_entered.connect(_show_tip.bind(i))
		t.mouse_exited.connect(_hide_tip)
		add_child(t)


func state_of(id: StringName) -> StringName:
	var s: StringName = _state.get(id, OFF)
	return s if STATE_KEYS.has(s) else OFF


func is_hidden(id: StringName) -> bool:
	return state_of(id) == OFF and (hide_all or SECRET.has(id))


func _hide_tip() -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null


func _show_tip(i: int) -> void:
	_hide_tip()
	var id := IDS[i]
	var key := "UI_CS_MARK_%s" % String(id).to_upper()
	if is_hidden(id):
		key = "UI_CS_MARK_HIDDEN"
	_tip = UiTip.panel()
	_tip.name = "MarkTip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.z_index = TIP_Z
	var col := UiBits.vbox(4)
	col.add_child(UiTip.head(tr(key)))
	col.add_child(UiTip.text(tr(key + "_DESC"), TIP_W))
	var st := UiTip.text(tr(STATE_KEYS[state_of(id)]), TIP_W)
	st.add_theme_color_override(&"font_color", Pal.SCAB)
	col.add_child(st)
	_tip.add_child(col)
	add_child(_tip)
	_place_tip(i)
	_place_tip.call_deferred(i)  # wysokość znana dopiero po zawinięciu tekstu


## Pod znakiem `i`, nie szerzej niż rząd (dalej w prawo stoją kamienie postaci).
func _place_tip(i: int) -> void:
	if _tip == null:
		return
	_tip.reset_size()
	var x := STEP * i + (CELL.x - _tip.size.x) * 0.5
	_tip.position = Vector2(clampf(x, 0.0, size.x - _tip.size.x), CELL.y + TIP_GAP).round()
