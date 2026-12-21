# Próg – THE THRESHOLD (M6 §2; makiety ScreenChoir / ScreenAlembic – lewy dół, ScreenBackroom – drzwi; spec
# docs/grafika/ekrany/choir.md §Próg). Ocaleni, którzy czekają bez limitu na decyzję gracza (rzadcy po 30 s, zwykli,
# gdy Chór i kotły pełne): sekcja `PanelDark` z nagłówkiem `THE THRESHOLD · n WAITING · <dopisek>` i kartami
# (ofiara z opaską ×3, rodzaj 24, wycena w Duszach, skąd – Maszyna) z jednym przyciskiem `DECIDE` → druki losu
# (SurvivorPick – te same co przy karcie; opcje z akcji `survivor_*`).
# Karta rzadkiego – ramka `alarm` (bez pulsu: Próg nie odlicza). Nic nie liczy.
class_name ThresholdPanel
extends PanelContainer

const CARD_W := 312
const MAX_CARDS := 3

## dopisek nagłówka (klucz): Chór – `UI_THRESHOLD_SUB_CHOIR`, Alembik – `UI_THRESHOLD_SUB_ALEMBIC`
var sub_key := "UI_THRESHOLD_SUB_CHOIR"
var width := 1010.0
## ile kart naraz (reszta `+n MORE`) – Alembik ma obok panel kryształów, więc mniej
var max_cards := MAX_CARDS

var _head: Label
var _sub: Label
var _cards: HBoxContainer
var _pick: SurvivorPick = null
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
	return list.map(func(s: Dictionary) -> bool:
		return SurvivorOptions.any_enabled(SurvivorOptions.for_survivor(acts, int(s.get("id", -1)))))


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
	var b := RoomBits.small_button(tr("UI_DECIDE"))
	b.disabled = not SurvivorOptions.any_enabled(SurvivorOptions.for_survivor(acts, int(s.get("id", -1))))
	b.pressed.connect(_open_pick.bind(int(s.get("id", -1))))
	col.add_child(b)
	row.add_child(col)
	p.add_child(row)
	return p


func _open_pick(survivor_id: int) -> void:
	if _pick == null:
		_pick = SurvivorPick.attach(self)
	_pick.open(survivor_id)
