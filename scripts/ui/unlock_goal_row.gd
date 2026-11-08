# UnlockGoalRow (system: Postacie › UnlockGoal; bundle.css .bt-chgoal): jeden warunek odblokowania – rodzaj
# (`AFTER LIVES` / `REQUIREMENT`, 16 flesh), kwadrat 24 (spełniony: `bone`), opis z liczbami `current / target`
# (16 bone), pasek postępu `flesh` na `void-2` (znika po spełnieniu). Dane: CharBits.goal_view() – z systemu.
class_name UnlockGoalRow
extends PanelContainer

@export var kind_text := ""
@export var label_text := ""
@export var done := false
@export_range(0.0, 1.0) var progress := 0.0
@export var show_kind := true

var _fill: ColorRect
var _meter: PanelContainer


static func make(view: Dictionary, with_kind := true) -> UnlockGoalRow:
	var r := UnlockGoalRow.new()
	r.kind_text = str(view.get("kind_text", ""))
	r.label_text = str(view.get("label", ""))
	r.done = bool(view.get("done", false))
	r.progress = float(view.get("progress", 0.0))
	r.show_kind = with_kind
	return r


func _ready() -> void:
	theme_type_variation = &"PanelGoalRow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := UiBits.vbox(10)
	add_child(col)
	if show_kind and kind_text != "":
		col.add_child(UiBits.label(kind_text, &"LabelLabel", Pal.FLESH))
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var box := UiBits.panel(&"PanelBoxBone" if done else &"PanelSlotDark")
	box.custom_minimum_size = Vector2(24, 24)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if done:  # cień kwadratu (inset −6 bone-shade)
		var sh := ColorRect.new()
		sh.color = Pal.BONE_SHADE
		sh.custom_minimum_size = Vector2(6, 6)
		sh.size_flags_horizontal = Control.SIZE_SHRINK_END
		sh.size_flags_vertical = Control.SIZE_SHRINK_END
		box.add_child(sh)
	row.add_child(box)
	var l := UiBits.label(label_text, &"LabelLabel", Pal.BONE_SHADE if done else Pal.BONE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	row.add_child(l)
	col.add_child(row)
	if not done:
		_meter = UiBits.panel(&"PanelMeterBox")
		_meter.custom_minimum_size = Vector2(0, 14)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_meter.add_child(holder)
		_fill = ColorRect.new()
		_fill.color = Pal.FLESH
		_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(_fill)
		holder.resized.connect(_layout_fill.bind(holder))
		col.add_child(_meter)


func _layout_fill(holder: Control) -> void:
	_fill.position = Vector2.ZERO
	_fill.size = Vector2(roundf(holder.size.x * progress), holder.size.y)
