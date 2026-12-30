# Oferta Pasera: pionowy druk, który w całości jest przyciskiem. Od góry: co gracz oddaje i ile, strzałka, kryształ,
# zdanie Pasera o towarze (sam klimat, bez zasad: ENCOUNTER_FENCE_LORE_*) i miejsce na stempel. Najechanie / fokus:
# kartka unosi się i jaśnieje. Na wymianę nie stać (`disabled`) – kartka szara, ilość na czerwono. Bez dymków.
extends Button

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const StampField := preload("res://scripts/ui/paper_stamp_field.gd")
const PAPER := &"form_worker_card"
const BOX := Vector2(272, 620)
const PAD := 30.0
const HEAD := Rect2(34, 22, 212, 25)
const ICON := 96.0
const CUR_ICON := 80.0
const GIVE_Y := 108.0  # środki ikon
const GET_Y := 302.0
const COUNT_DY := 62.0  # od środka ikony do góry podpisu
const COUNT_H := 36.0
const COUNT_PX := 32
const ARROW_Y := 228.0
const LORES := 6  # ENCOUNTER_FENCE_LORE_1…6
const LORE := Rect2(PAD, 404, 212, 88)
const LORE_PX := 18
const FIELD := Rect2(46, 502, 180, 78)
const STAMP_GROW := 10.0  # odcisk wychodzi trochę poza ramkę
const LIFT := 6.0
const REST_DIM := 0.1
const OFF_DIM := 0.42

var _body: Control


func _init(o: Dictionary, at: Vector2, off: bool, lore: int) -> void:
	name = "Offer_%d" % o["index"]
	position = at
	size = BOX
	disabled = off
	flat = true
	for s: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_default_cursor_shape = CURSOR_ARROW if off else CURSOR_POINTING_HAND
	focus_mode = FOCUS_NONE if off else FOCUS_ALL
	_body = Bits.paper(PAPER, Rect2(Vector2.ZERO, BOX), true)
	add_child(_body)
	_fill(o, off)
	var said := Bits.Deal.typed(Bits.text("ENCOUNTER_FENCE_LORE_%d" % (posmod(lore, LORES) + 1)), LORE_PX, Pal.INK, LORE)
	said.name = "Lore"
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body.add_child(said)
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(_light)
	mouse_entered.connect(func() -> void:
		if not disabled:
			AudioHub.play("ui_hover"))
	_light()


func _fill(o: Dictionary, off: bool) -> void:
	_body.add_child(Bits.line(Bits.text("UI_FORM_COMPANY"), Bits.HEAD_PX, Pal.BONE, HEAD, true))
	_body.add_child(Bits.line(Bits.text("ENCOUNTER_CRYSTAL_CODE_FMT", {"n": int(o["index"]) + 1}), Bits.HEAD_PX,
		Pal.BONE, HEAD, true, HORIZONTAL_ALIGNMENT_RIGHT))
	var mid := BOX.x * 0.5
	var swap: bool = o["pay"] == Bits.CRYSTAL
	_body.add_child(Bits.icon(o["pay"], o["pay_crystal"], ICON if swap else CUR_ICON, Vector2(mid, GIVE_Y)))
	_body.add_child(Bits.icon(Bits.CRYSTAL, o["crystal"], ICON, Vector2(mid, GET_Y)))
	_count("Pay", int(o["amount"]), GIVE_Y, Pal.BLOOD if off else Pal.INK)
	_count("Get", 1, GET_Y, Pal.INK)
	var arrow := Control.new()
	arrow.position = Vector2(mid, ARROW_Y)
	arrow.mouse_filter = MOUSE_FILTER_IGNORE
	arrow.draw.connect(func() -> void:
		arrow.draw_rect(Rect2(-4, -20, 8, 24), Pal.SCAB_DEEP)
		arrow.draw_colored_polygon(PackedVector2Array([Vector2(-14, 4), Vector2(14, 4), Vector2(0, 20)]), Pal.SCAB_DEEP))
	_body.add_child(arrow)
	var field := StampField.new(FIELD, Rect2(), Bits.HEAD_PX, Rect2(), Bits.HEAD_PX, true)
	field.name = "StampField"
	field.focus_mode = FOCUS_NONE
	field.mouse_filter = MOUSE_FILTER_IGNORE
	_body.add_child(field)


func _count(what: String, n: int, icon_y: float, col: Color) -> void:
	var l := Bits.line("×%d" % n, COUNT_PX, col, Rect2(PAD, icon_y + COUNT_DY, BOX.x - PAD * 2.0, COUNT_H), true,
		HORIZONTAL_ALIGNMENT_CENTER)
	l.name = what
	_body.add_child(l)


func _light() -> void:
	var on := not disabled and (is_hovered() or has_focus())
	_body.position.y = -LIFT if on else 0.0
	_body.modulate = LevelPaper.shade(0.0 if on else (OFF_DIM if disabled else REST_DIM))


## Wymiana zrobiona: na wzięty druk spada stempel, pozostałe gasną; żadnego nie można już kliknąć.
func close(taken: bool, still: bool) -> void:
	disabled = true
	focus_mode = FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_ARROW
	_light()
	if taken:
		_body.modulate = Color.WHITE
		Bits.stamp(_body, &"undevil_stamp", FIELD.grow(STAMP_GROW), still)
