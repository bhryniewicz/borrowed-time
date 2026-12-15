# Zakładka HELPERS prawego panelu (M6 §2, §5 `helpers_tab.tscn`; makieta ScreenCellar `tab==='helpers'`, `.cl-hrow`):
# wiersz na pomocnika ze snapshotu `run.helpers.list[]` – ikona klasy ×2, klasa, Maszyna, stan
# (`WAITING` / `UNPAID` / `FETCHING` / `WORKING` / `NO MACHINE`), utrzymanie (`−5 BLOOD / 30S`). Klik wiersza
# rozwija akcje: `ASSIGN · <Maszyna>` (akcje `helper_assign`), `UNASSIGN`, `DISMISS`. Pod listą `HIRE AT THE COUNTER >`
# (`open_counter`). Nagłówek `HELPERS n / max` ustawia prawy panel. Nic nie liczy.
class_name HelpersTab
extends VBoxContainer

var selected := -1
var _dirty := true
var _clock := 0.0
var _key := ""


func _ready() -> void:
	TutorialHint.tag(self, "helpers_list")  # samouczek modalny (D250)
	add_theme_constant_override(&"separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		selected = -1
		_dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""
		_dirty = true


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.5:
		_clock = 0.0
		_dirty = true
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


## `HELPERS n / max` do nagłówka listy (prawy panel).
static func header() -> String:
	var h := SurvivorBits.helpers()
	return TranslationServer.translate("UI_HELPERS_FMT").format({"n": SurvivorBits.helper_list().size(),
		"max": int(h.get("slots", 0))})


func refresh() -> void:
	var list := SurvivorBits.helper_list()
	var acts := SurvivorBits.actions()
	var key := "%s|%s|%d|%s" % [JSON.stringify(list), JSON.stringify(acts.filter(func(a: Dictionary) -> bool:
		return str(a.get("id", "")).begins_with("helper_") or a.get("id") == &"open_counter")), selected,
		TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	UiBits.clear(self)
	if list.is_empty():
		var l := UiBits.label(tr("UI_NO_HELPERS"), &"LabelBody", Pal.FLESH_DARK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		add_child(l)
	for h: Dictionary in list:
		add_child(_row(h, acts))
	var hire := SurvivorBits.find(acts, ["open_counter"])
	var b := RoomBits.panel_button(tr("UI_HIRE_AT_COUNTER"), true)
	b.disabled = not bool(hire.get("enabled", false))
	b.pressed.connect(func() -> void: SurvivorBits.decide(hire))
	add_child(b)


func _row(h: Dictionary, acts: Array) -> Control:
	var hid := int(h.get("id", -1))
	var cls := SurvivorBits.helper_class(h)
	var p := UiBits.panel(&"PanelMapLabel")
	var col := UiBits.vbox(6)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(SurvivorBits.class_icon(cls, 2))
	var names := UiBits.vbox(2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(UiBits.label(SurvivorBits.class_name_text(cls)))
	names.add_child(UiBits.label(SurvivorBits.machine_name(int(h.get("machine", -1))), &"LabelLabel", Pal.BONE_SHADE))
	row.add_child(names)
	var st := UiBits.vbox(2)
	var bad := str(h.get("reason", "")) == "unpaid" or str(h.get("state", "")) == "waiting" \
		or int(h.get("machine", -1)) < 0
	var stl := UiBits.label(SurvivorBits.state_text(h), &"LabelLabel", Pal.FLESH if bad else Pal.BONE_SHADE)
	stl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	st.add_child(stl)
	row.add_child(st)
	col.add_child(row)
	# rama panelu 19.11.2026 (lista 320 px): utrzymanie osobną linią pod wierszem, do prawej – nie poszerza listy
	var up := UiBits.label(SurvivorBits.upkeep_text(h), &"LabelLabel", Pal.FLESH_DARK)
	up.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(up)
	if selected == hid:
		var bonus := SurvivorBits.bonus_text(h)
		if bonus != "":
			col.add_child(UiBits.label(bonus, &"LabelMuted"))
		for a: Dictionary in acts:
			if a.get("id") == &"helper_assign" and int((a.get("params", {}) as Dictionary).get("helper", -1)) == hid:
				col.add_child(_btn(tr("UI_ASSIGN_FMT").format(
					{"m": SurvivorBits.machine_name(int(a["params"].get("machine", -1)))}), a, true))
		var un := SurvivorBits.find(acts, ["helper_unassign"], {"helper": hid})
		if not un.is_empty() and int(h.get("machine", -1)) >= 0:
			col.add_child(_btn(tr("UI_UNASSIGN"), un))
		var dis := SurvivorBits.find(acts, ["helper_dismiss"], {"helper": hid})
		if not dis.is_empty():
			col.add_child(_btn(tr("UI_DISMISS"), dis))
	p.add_child(col)
	RoomBits.clickable(p, func() -> void:
		selected = -1 if selected == hid else hid
		_dirty = true)
	return p


func _btn(text: String, a: Dictionary, primary := false) -> Button:
	var b := RoomBits.panel_button(text, primary)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.disabled = not bool(a.get("enabled", false))
	if b.disabled:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void: SurvivorBits.decide(a))
	return b
