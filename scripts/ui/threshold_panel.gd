# Próg – THE THRESHOLD (M6 §2; makiety ScreenChoir / ScreenAlembic – lewy dół, ScreenBackroom – drzwi; spec
# docs/grafika/ekrany/choir.md §Próg). Ocaleni, którzy czekają bez limitu na decyzję gracza (rzadcy po 30 s, zwykli,
# gdy Chór i kotły pełne): sekcja `PanelDark` z nagłówkiem `THE THRESHOLD · n WAITING · <dopisek>` i kartami
# (ofiara z opaską ×3, rodzaj 24, wycena w Duszach, skąd – Maszyna) z trzema przyciskami-ikonami: Chór, Alembik,
# Rekrutuj (→ ClassChoice); akcje `survivor_*` (te same co na karcie; zablokowany → powód w tooltipie).
# Karta rzadkiego – ramka `alarm` (bez pulsu: Próg nie odlicza). Nic nie liczy.
class_name ThresholdPanel
extends PanelContainer

const CARD_W := 312
const ICON_BTN := Vector2(52, 48)
const MAX_CARDS := 3

## dopisek nagłówka (klucz): Chór – `UI_THRESHOLD_SUB_CHOIR`, Alembik – `UI_THRESHOLD_SUB_ALEMBIC`
var sub_key := "UI_THRESHOLD_SUB_CHOIR"
var width := 1010.0
## ile kart naraz (reszta `+n MORE`) – Alembik ma obok panel kryształów, więc mniej
var max_cards := MAX_CARDS

var _head: Label
var _sub: Label
var _cards: HBoxContainer
var _choice: ClassChoice = null
var _key := ""


func _ready() -> void:
	TutorialHint.tag(self, "threshold")
	theme_type_variation = &"PanelDark"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(width, 0)
	var col := UiBits.vbox(12)
	var top := UiBits.hbox(16)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	_head = UiBits.label(tr("UI_THRESHOLD"), &"LabelTitle")
	top.add_child(_head)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	_sub = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	top.add_child(_sub)
	col.add_child(top)
	_cards = UiBits.hbox(16)
	_cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_child(_cards)
	add_child(col)
	refresh()


func refresh() -> void:
	if _cards == null:
		return
	var list := SurvivorBits.threshold()
	# rzadcy (Niewinny, Szczególny) pierwsi – tylko kolejność pokazania, kolejność w danych bez zmian
	var rare := list.filter(func(s: Variant) -> bool: return SurvivorBits.is_rare(s as Dictionary))
	list = rare + list.filter(func(s: Variant) -> bool: return not SurvivorBits.is_rare(s as Dictionary))
	var acts := SurvivorBits.actions()
	_sub.text = tr(sub_key).format({"n": list.size()})
	var key := "%s|%s|%s" % [JSON.stringify(list), JSON.stringify(_enabled_map(acts, list)),
		TranslationServer.get_locale()]
	if key == _key:
		return
	_key = key
	UiBits.clear(_cards)
	if list.is_empty():
		_cards.add_child(UiBits.label(tr("UI_THRESHOLD_EMPTY"), &"LabelBody", Pal.FLESH_DARK))
		return
	for i in mini(list.size(), max_cards):
		_cards.add_child(_card(list[i], acts))
	if list.size() > max_cards:
		_cards.add_child(UiBits.label(tr("UI_MORE_FMT").format({"n": list.size() - max_cards}), &"LabelTitle",
			Pal.BONE_SHADE))


func _enabled_map(acts: Array, list: Array) -> Array:
	var out: Array = []
	for s: Dictionary in list:
		for w in ["choir", "alembic", "recruit"]:
			out.append(bool(SurvivorBits.survivor_action(acts, int(s.get("id", -1)), w).get("enabled", false)))
	return out


func _card(s: Dictionary, acts: Array) -> Control:
	var p := UiBits.panel(&"PanelSurvivorRare" if SurvivorBits.is_rare(s) else &"PanelSurvivor")
	p.custom_minimum_size = Vector2(CARD_W, 0)
	var row := UiBits.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(SurvivorBits.victim_view(s))
	var col := UiBits.vbox(6)
	col.add_child(UiBits.label(SurvivorBits.kind_text(s), &"LabelTitle"))
	var val := UiBits.hbox(6)
	val.alignment = BoxContainer.ALIGNMENT_BEGIN
	val.add_child(UiBits.currency_icon("souls"))
	val.add_child(UiBits.label(str(SurvivorBits.souls_of(s))))
	if int(s.get("machine", -1)) >= 0 or s.has("from"):
		var from := str(s.get("from", "")) if s.has("from") else SurvivorBits.machine_name(int(s["machine"]))
		val.add_child(UiBits.label("· %s" % tr("UI_FROM_FMT").format({"m": from}), &"LabelLabel", Pal.BONE_SHADE))
	col.add_child(val)
	var btns := UiBits.hbox(8)
	btns.alignment = BoxContainer.ALIGNMENT_BEGIN
	var sid := int(s.get("id", -1))
	btns.add_child(_icon_btn(&"icon_room_choir", tr("UI_NAV_CHOIR"),
		SurvivorBits.survivor_action(acts, sid, "choir"), func(a: Dictionary) -> void: SurvivorBits.decide(a)))
	btns.add_child(_icon_btn(&"icon_room_alembic", tr("UI_NAV_ALEMBIC"),
		SurvivorBits.survivor_action(acts, sid, "alembic"), func(a: Dictionary) -> void: SurvivorBits.decide(a)))
	var rec := _any_recruit(acts, sid)
	btns.add_child(_icon_btn(&"icon_executioner_32", tr("UI_RECRUIT_FMT").format({"t": SurvivorBits.sand_text(rec)}),
		rec, func(_a: Dictionary) -> void: _open_choice(sid, p)))
	col.add_child(btns)
	row.add_child(col)
	p.add_child(row)
	return p


func _any_recruit(acts: Array, sid: int) -> Dictionary:
	for cls: StringName in SurvivorBits.CLASSES:
		var a := SurvivorBits.survivor_action(acts, sid, "recruit", cls)
		if bool(a.get("enabled", false)):
			return a
	return SurvivorBits.survivor_action(acts, sid, "recruit", SurvivorBits.CLASSES[0])


func _icon_btn(icon: StringName, tip: String, a: Dictionary, cb: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = ICON_BTN
	var ok := bool(a.get("enabled", false))
	b.disabled = not ok
	b.tooltip_text = tip if ok else "%s · %s" % [tip, SurvivorBits.why(a)]
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(UiBits.icon(icon, 2))  # zablokowany = tło przycisku void-2 (Theme), ikona bez modulate
	b.add_child(cc)
	b.pressed.connect(func() -> void: cb.call(a))
	return b


func _open_choice(sid: int, anchor: Control) -> void:
	_close_choice()
	var acts := SurvivorBits.actions()
	var opts := {}
	for cls: StringName in SurvivorBits.CLASSES:
		opts[cls] = SurvivorBits.survivor_action(acts, sid, "recruit", cls)
	_choice = ClassChoice.new()
	_choice.setup(opts)
	_choice.picked.connect(func(a: Dictionary) -> void:
		SurvivorBits.decide(a)
		_close_choice())
	_choice.cancelled.connect(_close_choice)
	add_child(_choice)
	_choice.top_level = true
	_choice.reset_size()
	_choice.global_position = (anchor.global_position + Vector2(0, -_choice.size.y - 12)).round()


func _close_choice() -> void:
	if _choice != null:
		_choice.queue_free()
		_choice = null


func has_choice() -> bool:
	return _choice != null
