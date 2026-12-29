# Pozycja STAN na KARCIE MASZYNY, nad miejscem: życie liczbami, sprawna albo zniszczona (30.12.2026), a gdy ubyło
# życia – przycisk NAPRAW z ceną w Zaworach (`machine_sheet_repair_field.gd`). Nie wolno albo nie stać: przycisk
# gaśnie, cena zostaje, powód stoi pod życiem. `asked` – klik. Po naprawie przycisk po prostu znika.
# Dane (wpis snapshotu i akcja `repair_machine`) dostaje gotowe – nic nie liczy.
extends Control

signal asked

const FIELD_NODE := preload("res://scripts/ui/machine_sheet_repair_field.gd")
const ROW := Vector2(474, 52)
const FIELD := Rect2(288, 6, 186, 42)
const HEAD := Rect2(0, 6, 280, 24)
const LINE := Rect2(0, 28, 280, 20)

var field: FIELD_NODE
var _inst: Dictionary = {}
var _act: Dictionary = {}
var _head: Label
var _line: Label


func _init() -> void:
	name = "Repair"
	size = ROW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(LevelPaper.rect(MachineSheetDismantle.RULE, Color(Pal.SCAB, MachineSheetDismantle.RULE_A)))
	_head = _label(HEAD)
	_line = _label(LINE)
	field = FIELD_NODE.new(FIELD)
	field.name = "Field"
	field.pressed.connect(asked.emit)
	add_child(field)


func _label(r: Rect2) -> Label:
	var l := LevelPaper.ink("", MachineSheetDismantle.LINE_PX, Pal.INK, r)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	return l


## `inst` – wpis `machines` snapshotu, `act` – akcja `repair_machine` tej sztuki ({} – naprawy nie ma).
func setup(inst: Dictionary, act: Dictionary) -> void:
	_inst = inst
	_act = act
	visible = int(inst.get("hp_max", 0)) > 0
	if not visible:
		return
	var broken := bool(inst.get("broken", false))
	var hurt := bool(inst.get("damaged", false))
	_say(_head, tr("UI_REPAIR_LIFE_FMT").format({"hp": int(inst["hp"]), "max": int(inst["hp_max"])}),
		MachineSheetDismantle.HEAD_PX, true, Pal.BLOOD if broken else Pal.INK)
	var text := tr("UI_REPAIR_BROKEN" if broken else "UI_REPAIR_WORKS")
	if hurt and not enabled() and not act.is_empty():
		text += " · " + tr("WHY_%s" % str(act.get("why_disabled", "")).to_upper())
	_say(_line, text, MachineSheetDismantle.LINE_PX, false, Pal.BLOOD if broken else Pal.SCAB_DEEP)
	if hurt:
		field.offer(int((act.get("cost", {}) as Dictionary).get("scrap", 0)), enabled())
	field.visible = not act.is_empty() and hurt


func enabled() -> bool:
	return bool(_act.get("enabled", false))


func params() -> Dictionary:
	return _act.get("params", {})


func retire() -> void:
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _say(l: Label, s: String, px: int, bold: bool, col: Color) -> void:
	while px > MachineSheetDismantle.FIELD_MIN_PX and MachineSheetDismantle._width(s, px, bold) > HEAD.size.x:
		px -= 1
	l.text = s
	DocFont.apply(l, px, bold)
	l.add_theme_color_override(&"font_color", col)
