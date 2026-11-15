# Zakładka DEMON prawego panelu (M4; makieta ScreenDemonCounter `tab==='demon'`): skrót cen Lady (towary M4 ze
# snapshotu `run.counter.items`: nazwa + cena liczbą albo MAX / SOLD OUT), notka i przycisk `GO TO THE COUNTER`
# (`open_counter` – pauza w akcji) albo `BACK TO THE CELLAR` (`close_screen`) przy otwartej Ladzie. Nic nie liczy.
class_name DemonTab
extends VBoxContainer

## pozycje skrótu (kolejność makiety: czas, potem doładowania i kryształy)
const SHORT: Array[String] = ["discount", "ransom", "frenzy", "grace", "quartz", "garnet"]

var _dirty := true


func _ready() -> void:
	TutorialHint.tag(self, "demon_list")  # samouczek modalny (D250)
	add_theme_constant_override(&"separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s: Signal in [EventBus.life_started, EventBus.counter_bought, EventBus.counter_restocked,
			EventBus.currency_changed, EventBus.screen_opened, EventBus.screen_closed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(_delta: float) -> void:
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


func refresh() -> void:
	UiBits.clear(self)
	if not Run.is_alive:
		return
	var items := {}
	for it: Dictionary in (Run.snapshot().get("counter", {}) as Dictionary).get("items", []):
		items[str(it["id"])] = it
	for id in SHORT:
		if items.has(id):
			add_child(_row(items[id]))
	var note := UiBits.label(tr("UI_DEMON_NOTE"), &"LabelBody")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(note)
	var at_counter := Run.screen() == &"counter"
	var b := RoomBits.panel_button(tr("UI_BACK_TO_CELLAR") if at_counter else tr("UI_GO_TO_COUNTER"), true)
	var can := at_counter
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"open_counter":
			can = can or bool(a.get("enabled", false))
	b.disabled = not can
	b.pressed.connect(func() -> void:
		GameAPI.decide({"id": "close_screen" if at_counter else "open_counter"}))
	add_child(b)


func _row(it: Dictionary) -> Control:
	var p := UiBits.panel(&"PanelMapLabel")
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(RoomBits.currency_icon(str(it.get("currency", ""))))
	var l := UiBits.label(tr(str(it.get("name_key", ""))))
	l.uppercase = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var why := str(it.get("why", ""))
	if why in ["not_yet", "sold_out", "limit"]:
		row.add_child(UiBits.label(tr("WHY_%s" % why.to_upper()), &"LabelLabel", Pal.FLESH_DARK))
	else:
		row.add_child(RoomBits.price_row(str(it.get("currency", "")), int(it.get("price", 0)), &"LabelLabel",
			why == "no_currency"))
	p.add_child(row)
	return p
