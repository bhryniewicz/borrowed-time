# PhaseCalls – krótkie napisy walki pod licznikiem fal (PhaseHud, 24.12.2026): nazwa rzuconego zaklęcia (`spell_cast`,
# dopiero gdy bębny staną – z „Ogranicz ruch” od razu; „×2” za dwie linie; przygaszona, gdy zaklęcie nie miało na czym
# zadziałać) i karteczka „+N Krwi za zapas czasu” (`boss_clock_set` z nadwyżką). Znikają od razu, bez
# przezroczystości.
class_name PhaseCalls
extends VBoxContainer

const SPELL_S := 1.6
const SLIP_S := 3.0
const PLATE_PAD := Vector4(10, 6, 10, 2)  # górny margines mieści kreski nad Ś i Ó
const GAP := 6
const ICON: StringName = &"icon_blood"

var _items: Array[Dictionary] = []  # {node, delay, left}


func _init() -> void:
	name = "PhaseCalls"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override(&"separation", GAP)


func _ready() -> void:
	EventBus.spell_cast.connect(_on_spell)
	EventBus.boss_clock_set.connect(_on_clock)


func clear() -> void:
	for it in _items:
		(it["node"] as Node).queue_free()
	_items.clear()


## Napisy widoczne teraz (testy).
func texts() -> Array[String]:
	var out: Array[String] = []
	for it in _items:
		if (it["node"] as Control).visible:
			out.append((it["label"] as Label).text)
	return out


func _on_spell(p: Dictionary) -> void:
	var text := tr("UI_SPELL_%s_NAME" % str(p["id"]).to_upper())
	if int(p.get("count", 1)) > 1:
		text += " ×%d" % int(p["count"])
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE if bool(p.get("applied", true)) else Pal.ASH_LIGHT)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := SchemBits.box(Pal.VOID, 3, PLATE_PAD, Pal.PANEL)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(l)
	_push(box, l, PhaseSpellHold.reel_s(), SPELL_S)


func _on_clock(p: Dictionary) -> void:
	if float(p.get("surplus_s", 0.0)) <= 0.0 or int(p.get("bonus", 0)) <= 0:
		return
	var pnl := UiBits.panel(&"PanelPull")
	pnl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := UiBits.hbox(8)
	row.add_child(UiAssets.sprite(CurrencySkin.icon(ICON), 2))
	var l := UiBits.label(tr("UI_PHASE_SURPLUS_FMT").format({"n": int(p["bonus"])}), &"LabelDark")
	row.add_child(l)
	pnl.add_child(row)
	_push(pnl, l, 0.0, SLIP_S)


func _push(node: Control, label: Label, delay: float, left: float) -> void:
	node.visible = delay <= 0.0
	add_child(node)
	_items.append({"node": node, "label": label, "delay": delay, "left": left})


func _process(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		var it := _items[i]
		if float(it["delay"]) > 0.0:
			it["delay"] = float(it["delay"]) - delta
			(it["node"] as Control).visible = float(it["delay"]) <= 0.0
			continue
		it["left"] = float(it["left"]) - delta
		if float(it["left"]) <= 0.0:
			(it["node"] as Node).queue_free()
			_items.remove_at(i)
