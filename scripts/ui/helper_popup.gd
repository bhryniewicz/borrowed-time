# Dymek pomocnika (M6 §5 `helper_view` – klik → popup; wzór MachinePopup `.cl-tip`, 300 px): ikona i klasa,
# Maszyna (`NO MACHINE`), stan (`WORKING` / `FETCHING` / `WAITING` / `UNPAID`), utrzymanie (`−5 BLOOD / 30S`,
# `−0:03 SAND / 30S`), premie (`TRIAL +10` · `BLOOD +15%` – z wpisu `run.helpers.list[]`), przyciski: `ASSIGN ·
# <Maszyna>` (akcje `helper_assign` tego pomocnika – po jednej na zgodną Maszynę bez pomocnika), `UNASSIGN`,
# `DISMISS` (bez zwrotu). Zablokowane → powód `WHY_*`. Nic nie liczy. Esc / klik obok zamyka (Piwnica).
class_name HelperPopup
extends PanelContainer

signal closed

const WIDTH := 300

var helper: Dictionary = {}


func _ready() -> void:
	TutorialHint.tag(self, "helper_detail")  # samouczek modalny (D250)
	theme_type_variation = &"PanelTip"
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(h: Dictionary, acts: Array) -> void:
	helper = h
	UiBits.clear(self)
	var hid := int(h.get("id", -1))
	var cls := SurvivorBits.helper_class(h)
	var col := UiBits.vbox(6)
	var head := UiBits.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(SurvivorBits.class_icon(cls, 2))
	head.add_child(UiBits.label(SurvivorBits.class_name_text(cls), &"LabelTitle"))
	col.add_child(head)
	col.add_child(UiBits.label("%s · %s" % [SurvivorBits.machine_name(int(h.get("machine", -1))),
		SurvivorBits.state_text(h)], &"LabelLabel", Pal.BONE_SHADE))
	for t: String in [SurvivorBits.upkeep_text(h), SurvivorBits.bonus_text(h)]:
		if t != "":
			col.add_child(UiBits.label(t, &"LabelMuted"))
	for a: Dictionary in acts:
		if a.get("id") == &"helper_assign" and int((a.get("params", {}) as Dictionary).get("helper", -1)) == hid:
			var m := int(a["params"].get("machine", -1))
			col.add_child(_btn(tr("UI_ASSIGN_FMT").format({"m": SurvivorBits.machine_name(m)}), a, true))
	var un := SurvivorBits.find(acts, ["helper_unassign"], {"helper": hid})
	if not un.is_empty() and int(h.get("machine", -1)) >= 0:
		col.add_child(_btn(tr("UI_UNASSIGN"), un))
	var dis := SurvivorBits.find(acts, ["helper_dismiss"], {"helper": hid})
	if not dis.is_empty():
		col.add_child(_btn(tr("UI_DISMISS"), dis))
	add_child(col)


func _btn(text: String, a: Dictionary, primary := false) -> Button:
	var b := RoomBits.small_button(text, primary)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.disabled = not bool(a.get("enabled", false))
	if b.disabled:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void:
		SurvivorBits.decide(a)
		closed.emit())
	return b


## Obok pomocnika (prawa strona, gdy brak miejsca – lewa), w granicach pola.
func place_near(r: Rect2, bounds: Rect2) -> void:
	reset_size()
	var x := r.end.x + 16
	if x + size.x > bounds.end.x:
		x = r.position.x - 16 - size.x
	var y := clampf(r.position.y - 16, bounds.position.y, bounds.end.y - size.y)
	position = Vector2(roundf(x), roundf(y))
