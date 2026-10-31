# Kronika (M4, KONCEPT §8) – prosty widok wylosowanych kart z Meta.chronicle, odswiezany na
# Events.chronicle_changed. Panel nad scena Piwnicy (lewa czesc 480 px, HUD zostaje widoczny), bez pauzy
# (to tylko podglad). M8: dostepna tylko z Kluczem do Archiwum (Rooms.ARCHIVE, docs/mechaniki/rooms.md). Karty spoza Kroniki – „???” w przerywanej ramce (jak „? UNDISCOVERED”).
class_name ChroniclePanel
extends CanvasLayer

const ROW := Vector2(220, 20)
## M8: szerokosc listy – przy > 20 kartach 3 kolumny (wiersz wezszy), zeby nie wychodzic poza panel.
const LIST_W := 444

var _row_size: Vector2 = ROW
const ROW_GAP := 2
const ROWS_PER_COL := 10

var _panel: Panel
var _count: Label
var _list: Control


func _init() -> void:
	layer = 15
	visible = false


func _ready() -> void:
	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.position = Vector2(8, 8)
	_panel.size = Vector2(464, 344)
	add_child(_panel)
	var title := Label.new()
	title.theme_type_variation = &"Heading"
	title.text = "CHRONICLE_TITLE"
	title.position = Vector2(10, 8)
	_panel.add_child(title)
	_count = UiUtil.caption("", Pal.SAND)
	_count.position = Vector2(10, 28)
	_panel.add_child(_count)
	_list = Control.new()
	_list.position = Vector2(10, 44)
	_list.size = Vector2(444, 260)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_list)
	var close := Button.new()
	close.name = "Close"
	close.text = "CHRONICLE_CLOSE"
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(364, 318)
	close.size = Vector2(90, 16)
	close.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 2, 2))
	close.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 2, 2))
	close.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 2, 2))
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		close.add_theme_color_override(st, Pal.BONE)
	close.pressed.connect(hide_panel)
	_panel.add_child(close)
	Events.chronicle_changed.connect(func(_id: StringName) -> void: refresh())
	Events.envelope_opened.connect(func(_id: StringName, _n: int) -> void: hide_panel())


## M8: Kronika lezy w Archiwum – bez Klucza do Archiwum panel sie nie otwiera (Rooms.is_unlocked).
func show_panel() -> void:
	if not Rooms.is_unlocked(Rooms.ARCHIVE):
		return
	visible = true
	refresh()


func hide_panel() -> void:
	visible = false


func toggle() -> void:
	if visible:
		hide_panel()
	else:
		show_panel()


## Wszystkie karty z danych, po typie i rzadkosci; odkryte = Meta.in_chronicle(id).
static func sorted_cards() -> Array[FateCardDef]:
	var out: Array[FateCardDef] = []
	for c in DB.all(&"cards"):
		if c is FateCardDef:
			out.append(c)
	out.sort_custom(func(a: FateCardDef, b: FateCardDef) -> bool:
		if a.type != b.type:
			return a.type < b.type
		if a.rarity != b.rarity:
			return a.rarity < b.rarity
		return String(a.id) < String(b.id))
	return out


func refresh() -> void:
	if _list == null:
		return
	var cards := sorted_cards()
	_count.text = tr("CHRONICLE_COUNT") % [Meta.chronicle.size(), cards.size()]
	if not visible:
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var cols := maxi(ceili(cards.size() / float(ROWS_PER_COL)), 2)
	_row_size = Vector2(floorf((LIST_W - (cols - 1) * 4) / float(cols)), ROW.y)
	for i in cards.size():
		var col := floori(i / float(ROWS_PER_COL))
		var row := i % ROWS_PER_COL
		var pos := Vector2(col * (_row_size.x + 4), row * (ROW.y + ROW_GAP))
		_list.add_child(_row(cards[i], Meta.in_chronicle(cards[i].id), pos))


func _row(def: FateCardDef, known: bool, pos: Vector2) -> Control:
	if not known:
		var empty := PatternRect.new().setup(PatternRect.Pattern.DASHED, Pal.VOID, Pal.FLESH_DARK)
		empty.position = pos
		empty.size = _row_size
		var q := UiUtil.caption(tr("CHRONICLE_UNKNOWN"), Pal.ASH_LIGHT)
		q.position = Vector2(24, 6)
		empty.add_child(q)
		return empty
	var p := Panel.new()
	p.position = pos
	p.size = _row_size
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.tooltip_text = tr(def.desc_key)
	p.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	var bar := ColorRect.new()
	bar.color = FateCardView.frame_color(def.rarity)
	bar.position = Vector2(1, 1)
	bar.size = Vector2(2, ROW.y - 2)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(bar)
	if def.icon != null:
		var icon := UiUtil.sprite(def.icon, 1)
		icon.position = Vector2(5, 2)
		p.add_child(icon)
	var name_l := UiUtil.caption(tr(def.name_key), FateCardView.title_color(def))
	name_l.position = Vector2(24, 1)
	name_l.size = Vector2(_row_size.x - 26, 8)
	name_l.clip_text = true
	p.add_child(name_l)
	var sub := UiUtil.caption("%s · %s" % [tr("FATE_TYPE_" + String(FateCardDef.Type.keys()[def.type])),
		tr("FATE_RARITY_%d" % clampi(def.rarity, 1, FateCardDef.RARITY_MAX))], FateCardView.label_color(def))
	sub.position = Vector2(24, 10)
	sub.size = Vector2(_row_size.x - 26, 8)
	sub.clip_text = true
	p.add_child(sub)
	return p
