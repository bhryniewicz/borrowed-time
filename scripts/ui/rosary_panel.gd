# RosaryPanel – wybór Różańca (M7, `08` §2.7; brak makiety – okno jak `PanelContainer` systemu, minimalne):
# spalony Różaniec daje darmowego pomocnika – gracz wybiera członka Chóru i klasę (Kat / Spowiednik). Panel stoi
# na polu gry (nad nakładkami), widoczny tylko, gdy available_actions ma `rosary_pick` (czeka wybór – zdarzenie
# `rosary_offered`). Wiersz: ofiara ×2 z opaską, rodzaj Ocalonego, dwa przyciski klasy (ikona + nazwa) – akcja
# `rosary_pick {member, class}`; zablokowane → tooltip `why_disabled` (`helpers_full`). Wybór czeka do końca życia
# (bez zamykania). Nic nie liczy.
class_name RosaryPanel
extends PanelContainer

const AT := Vector2(420, 220)  # px pola gry – nad ścianą i Maszynami, poniżej plakietki demona
const W := 700
const EVERY_S := 0.25
const VICTIM_SCALE := 2
const MAX_ROWS := 4  # dalsi członkowie – przewijanie zbędne: Chór ma najwyżej kilka miejsc

var _col: VBoxContainer
var _t := 0.0
var _key := ""


func _ready() -> void:
	theme_type_variation = &"PanelContainer"
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = AT
	custom_minimum_size = Vector2(W, 0)
	z_index = 20
	_col = UiBits.vbox(10)
	add_child(_col)
	visible = false
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = EVERY_S
		refresh()


func refresh() -> void:
	var picks: Array = []
	for a: Dictionary in SurvivorBits.actions():
		if a.get("id") == &"rosary_pick":
			picks.append(a)
	var key := "%s|%s" % [JSON.stringify(picks), TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	visible = not picks.is_empty()
	UiBits.clear(_col)
	if picks.is_empty():
		return
	var head := UiBits.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(UiAssets.sprite(&"trophy_rosary", 3))
	head.add_child(UiBits.label(tr("UI_ROSARY_TITLE"), &"LabelTitle"))
	_col.add_child(head)
	var help := UiBits.label(tr("UI_ROSARY_HELP"), &"LabelBody", Pal.BONE_SHADE)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	help.custom_minimum_size = Vector2(W - 40, 0)
	_col.add_child(help)
	var members: Array[int] = []
	for a: Dictionary in picks:
		var m := int((a.get("params", {}) as Dictionary).get("member", -1))
		if not members.has(m):
			members.append(m)
	for m in members.slice(0, MAX_ROWS):
		_col.add_child(_row(picks, m))


func _row(picks: Array, member: int) -> Control:
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var first := SurvivorBits.find(picks, ["rosary_pick"], {"member": member})
	var s: Dictionary = (first.get("preview", {}) as Dictionary).get("survivor", {})
	row.add_child(SurvivorBits.victim_view(s, VICTIM_SCALE))
	var name := UiBits.label(SurvivorBits.kind_text(s))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	for cls in SurvivorBits.CLASSES:
		row.add_child(_class_button(SurvivorBits.find(picks, ["rosary_pick"], {"member": member, "class": cls})))
	return row


## Przycisk klasy: ikona ×2 + nazwa (Kat / Spowiednik) → `rosary_pick`; zablokowany – void-2 i powód w tooltipie.
func _class_button(a: Dictionary) -> Button:
	var b := RoomBits.small_button("")
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	var cls := StringName(str((a.get("params", {}) as Dictionary).get("class", "")))
	var row := UiBits.hbox(6)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(SurvivorBits.class_icon(cls, 1))
	row.add_child(UiBits.label(SurvivorBits.class_name_text(cls), &"LabelLabel", null if ok else Pal.FLESH_DARK))
	b.add_child(row)
	var fit := func() -> void: b.custom_minimum_size = row.get_combined_minimum_size() + Vector2(24, 16)
	row.minimum_size_changed.connect(fit)
	fit.call()
	if not ok:
		b.tooltip_text = SurvivorBits.why(a)
	b.pressed.connect(func() -> void:
		SurvivorBits.decide(a)
		_key = ""
		refresh())
	return b
