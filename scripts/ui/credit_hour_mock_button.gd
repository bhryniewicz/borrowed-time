# CreditHourMockButton – propozycja przycisku wejścia do „Godziny na kredyt” w Piwnicy (21.12.2026, MAKIETA): rzecz
# wisząca na tylnej ścianie zamiast kafla sklepu. a – weksel na gwoździu, b – żelazna skrzynka na wnioski, c – odważnik
# na łańcuchu. Stany: `idle` (oferta: +kwota), `hover` (poświata + dymek z ceną), `debt` (dług: ile i za ile).
class_name CreditHourMockButton
extends Control

signal pressed

const BOX := {"a": Vector2(154, 182), "b": Vector2(184, 199), "c": Vector2(176, 203)}
const ART := {"a": &"credit_mock_btn_a", "b": &"credit_mock_btn_b", "c": &"credit_mock_weight"}
const CHAIN_LEN := 260.0  # łańcuch wychodzi poza górny brzeg ekranu
const TIP_W := 380.0

var kind := "a"
var state := "idle"


static func make(p_kind: String, p_state: String) -> CreditHourMockButton:
	var b := CreditHourMockButton.new()
	b.kind = p_kind
	b.state = p_state
	return b


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size = BOX[kind]
	_build()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _build() -> void:
	if kind == "c":
		var ch := CreditHourMockBase.art(&"credit_mock_chain", Vector2(18, CHAIN_LEN),
			Vector2((size.x - 18) * 0.5, 24 - CHAIN_LEN), self)
		ch.stretch_mode = TextureRect.STRETCH_TILE
		ch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var id: StringName = ART[kind]
	var h := CreditHourMockBase.halo(id, size, self)
	h.modulate.a = CreditHourMockBase.HALO_A if state == "hover" else 0.0
	CreditHourMockBase.art(id, size, Vector2.ZERO, self)
	var t := CreditHourMockTerms.args()
	var debt := state == "debt"
	var paper := kind == "a"
	var main := ("−" + str(t["pay"])) if debt else ("+" + str(t["now"]))
	var sub := tr("UI_CREDITMOCK_IN_FMT").format({"t": t["after"]}) if debt else tr("UI_CREDITMOCK_ON_CREDIT")
	if debt and kind == "c":  # dług spłaca szybszy piasek, nie jednorazowy cios
		main = "+%d%%" % int(t["pct"])
		sub = "%s %s" % [tr("UI_CREDITMOCK_C_FOR"), str(t["for"])]
	var y: float = {"a": 62.0, "b": 98.0, "c": 110.0}[kind]
	var tone := Pal.SCAB if paper else Pal.ALARM
	var ink := Pal.VOID if paper else Pal.BONE
	CreditHourMockBase.put(CreditHourMockBase.silk(main, 32, tone if debt else ink, not paper),
		Rect2(0, y, size.x, 36), self, HORIZONTAL_ALIGNMENT_CENTER)
	CreditHourMockBase.put(CreditHourMockBase.silk(sub, 16, ink if paper else Pal.BONE_SHADE, not paper),
		Rect2(0, y + 34, size.x, 24), self, HORIZONTAL_ALIGNMENT_CENTER)
	if paper:
		var st := CreditHourMockBase.art(&"undevil_stamp", Vector2(84, 84), Vector2(34, 104), self)
		st.pivot_offset = st.size * 0.5
		st.rotation_degrees = -8.0
	if state == "hover":
		_tip(t)


func _tip(t: Dictionary) -> void:
	var box := CharBits.box(Color(Pal.VOID, 0.92), Pal.INK, 3, 16)
	var col := UiBits.vbox(8)
	col.add_child(CreditHourMockBase.silk(tr("COUNTER_CREDIT_HOUR_NAME"), 24, Pal.BONE, true))
	col.add_child(CreditHourMockBase.body(tr("UI_CREDITMOCK_TIP_" + kind.to_upper()).format(t), Pal.BONE_SHADE, TIP_W))
	box.add_child(col)
	add_child(box)
	box.position = Vector2(size.x + 24, 20)
