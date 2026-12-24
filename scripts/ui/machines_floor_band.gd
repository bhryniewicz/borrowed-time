# MachinesFloorBand – pas GNIAZDA PIWNICY z dawnego ekranu MASZYNY (stojące Maszyny, wolne i zamurowane gniazda w jednym
# rzędzie). NIEUŻYWANY od 26.12.2026: autor odchodzi od tej mechaniki na ekranie („możliwe, że to będzie za pomocą
# perków, na razie trzymaj gdzieś w pamięci”). Zostaje jako gotowy klocek; razem z nim MachineSlot i grafiki `slot_*`.
class_name MachinesFloorBand
extends Control

signal pointed(machine: StringName, inst: int)
signal pressed(machine: StringName, inst: int)

const X0 := 14.0
const COL_W := 1373.0  # 16 gniazd Piwnicy w jednym rzędzie
const LINTEL_H := 30.0
const CELLS_Y := 36.0


## `insts` – wpisy `machines` ze snapshotu.
func fill(insts: Array) -> void:
	UiBits.clear(self)
	var free := maxi(0, Run.slots_total - Run.slots_used)
	_lintel(tr("UI_MACHINES_FLOOR"), tr("UI_MACHINES_FREE_FMT").format({"n": free, "total": Run.slots_total}))
	_fill_floor(insts.duplicate(), free)


func _lintel(title: String, right: String) -> void:
	var bar := NinePatchRect.new()  # belka 780 px z nitowanymi końcami, środek powtarzany
	bar.texture = UiAssets.texture(&"slot_lintel", Vector2i(780, int(LINTEL_H)))
	bar.patch_margin_left = 24
	bar.patch_margin_right = 24
	bar.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	bar.position = Vector2(X0, 0)
	bar.size = Vector2(COL_W, LINTEL_H)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bar)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.position = Vector2(X0 + 34, 0)
	row.custom_minimum_size = Vector2(COL_W - 68, LINTEL_H)
	var t := UiBits.label(title, &"LabelTitle", Pal.BONE)
	t.uppercase = true
	row.add_child(t)
	row.add_child(TabBits.spacer())
	row.add_child(UiBits.label(right, &"LabelTitle", Pal.BONE_SHADE))
	add_child(row)


## Wszystkie gniazda Piwnicy w jednym rzędzie (gdy się nie mieszczą – w dwóch): Maszyny od największej (rząd zawsze
## się domyka), wolne, zamurowane.
func _fill_floor(insts: Array, free: int) -> void:
	insts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := (DB.machine(StringName(str(a["def"]))) as MachineDef).slot_size
		var sb := (DB.machine(StringName(str(b["def"]))) as MachineDef).slot_size
		return sa > sb if sa != sb else int(a["id"]) < int(b["id"]))
	var most := maxi(Run.slots_total, Run.floor_sys.max_slots())
	var step_x := MachineSlot.CELL.x + MachineSlot.CELL_GAP
	var in_row := most if step_x * most <= COL_W + 8.0 else ceili(most / 2.0)
	var at := 0
	for m: Dictionary in insts:
		var d := DB.machine(StringName(str(m["def"]))) as MachineDef
		var s := MachineSlot.new(d.slot_size)
		s.name = "Cell_%d" % int(m["id"])
		s.def = d
		s.state = &"used"
		s.crystal = StringName(str(m.get("crystal", "")))
		_wire(s, d.id, int(m["id"]))
		_place_cell(s, at, in_row, most)
		at += d.slot_size
	for i in free:
		var s := MachineSlot.new(1)
		s.name = "Free_%d" % i
		s.tooltip_text = tr("UI_MACHINES_SLOT_FREE")
		s.mouse_default_cursor_shape = Control.CURSOR_ARROW
		_place_cell(s, at, in_row, most)
		at += 1
	while at < most:
		var s := MachineSlot.new(1)
		s.name = "Sealed_%d" % at
		s.state = &"sealed"
		s.tooltip_text = tr("UI_MACHINES_SLOT_SEALED")
		s.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		_place_cell(s, at, in_row, most)
		at += 1


## Miejsce gniazda nr `at`; krótszy drugi rząd stoi na środku.
func _place_cell(s: MachineSlot, at: int, in_row: int, most: int) -> void:
	@warning_ignore("integer_division")
	var row := at / in_row
	var step := MachineSlot.CELL.x + MachineSlot.CELL_GAP
	var n := mini(in_row, most - row * in_row)
	var x := X0 + roundf((COL_W - (step * n - MachineSlot.CELL_GAP)) * 0.5)
	s.position = Vector2(x + step * (at % in_row), CELLS_Y + (MachineSlot.CELL.y + 8.0) * row)
	add_child(s)


func _wire(s: MachineSlot, id: StringName, inst: int) -> void:
	s.mouse_entered.connect(func() -> void:
		s.hot = true
		pointed.emit(id, inst))
	s.mouse_exited.connect(func() -> void:
		s.hot = false
		pointed.emit(&"", -1))
	s.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit(id, inst))
