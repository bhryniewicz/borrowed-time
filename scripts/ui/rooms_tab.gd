# Zakładka ROOMS prawego panelu (M4; makieta ScreenCellar/ScreenBackroom `tab==='rooms'`, `.cl-hrow`): wiersz na
# pomieszczenie ze snapshotu `run.backroom.rooms` (stan: LOCKED · KEY / BUILD 60 15 / +5 · 0:42 / −15% SAND /
# n / 4 GIVEN / NOT YET), wiersz `KEYS n`, przycisk `OPEN THE BACKROOM` (`open_backroom`, czas płynie) albo
# `BACK TO THE CELLAR` (`close_screen`), gdy Zaplecze otwarte. Nic nie liczy.
class_name RoomsTab
extends VBoxContainer

## pomieszczenie → ikona wiersza (assets.json)
const ICONS := {
	"choir": &"icon_room_choir", "alembic": &"icon_room_alembic", "hooks": &"icon_room_hooks",
	"furnace": &"icon_room_furnace", "scrapyard": &"icon_room_scrapyard", "workshop": &"icon_room_workshop",
	"chapel": &"icon_room_chapel",
}
const ORDER: Array[String] = ["scrapyard", "workshop", "chapel", "choir", "alembic", "hooks", "furnace"]

var _dirty := true
var _clock := 0.0


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s: Signal in [EventBus.life_started, EventBus.room_built, EventBus.room_opened, EventBus.key_gained,
			EventBus.key_used, EventBus.body_part_sacrificed, EventBus.screen_opened, EventBus.screen_closed,
			EventBus.currency_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.5:
		_clock = 0.0
		_dirty = true
	if _dirty and is_visible_in_tree():
		_dirty = false
		refresh()


func refresh() -> void:
	UiBits.clear(self)
	if not Run.is_alive:
		return
	var br: Dictionary = Run.snapshot().get("backroom", {})
	var rooms := {}
	for r: Dictionary in br.get("rooms", []):
		rooms[str(r["id"])] = r
	var given := 0
	for sp: Dictionary in br.get("sacrifices", []):
		if bool(sp.get("given", false)):
			given += 1
	var thr := SurvivorBits.threshold().size()  # M6: Próg na górze listy – czerwony `!` = czeka decyzja
	if thr > 0:
		add_child(_hrow(&"icon_victim_mask", tr("UI_AT_THRESHOLD_FMT").format({"n": thr}), tr("UI_DECIDE")))
	for id in ORDER:
		if rooms.has(id):
			add_child(_row(rooms[id], given, br.get("sacrifices", []).size()))
	add_child(_hrow(&"icon_key", tr("UI_KEYS_FMT").format({"n": Run.keys}), ""))
	var in_backroom := Run.screen() in [&"backroom", &"chapel", &"scrapyard", &"choir", &"alembic",
		&"hooks"]
	var b := RoomBits.small_button(tr("UI_BACK_TO_CELLAR") if in_backroom else tr("UI_OPEN_BACKROOM"), true)
	b.pressed.connect(func() -> void:
		if in_backroom:
			while Run.screen() != &"":
				if not bool(GameAPI.decide({"id": "close_screen"}).get("ok", false)):
					break
		else:
			GameAPI.decide({"id": "open_backroom"}))
	var open_ok := in_backroom or _enabled(&"open_backroom")
	b.disabled = not open_ok
	add_child(b)


func _enabled(id: StringName) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id:
			return bool(a.get("enabled", false))
	return false


func _row(r: Dictionary, given: int, parts: int) -> Control:
	var id := str(r["id"])
	var state := str(r.get("state", ""))
	var em := ""
	if state == "locked":
		em = tr("UI_LOCKED_KEY")
	elif state == "buildable":
		var cost: Dictionary = r.get("cost", {})
		em = "%s %d · %d" % [tr("UI_BUILD"), int(cost.get("blood", 0)), int(cost.get("souls", 0))]
	elif not (str(r.get("screen_milestone", "")) in ["M4", "M6", "M7"]) and str(r.get("kind", "")) == "start":
		em = tr("UI_NOT_YET")
	elif not (r.get("produce", {}) as Dictionary).is_empty():
		var prod: Dictionary = r["produce"]
		var next_s := float(prod.get("next_s", -1.0))
		em = tr("UI_PRODUCE_FMT").format({"n": int(prod.get("amount", 0)),
			"t": RoomBits.mmss(next_s) if next_s >= 0.0 else "-"})
	elif id == "choir":  # M6: głosy / miejsca · dochód (snapshot `run.choir`)
		var ch := SurvivorBits.choir()
		var n := int(ch.get("count", ch.get("choir_count", 0)))
		em = tr("UI_CHOIR_LINE_FMT").format({"n": n, "max": int(ch.get("seats", ch.get("choir_slots", 0))),
			"inc": int(ch.get("income", 0)), "s": int(float(ch.get("every_s", 0.0)))})
	elif id == "alembic":
		var busy := 0
		var list: Array = SurvivorBits.alembic().get("cauldrons", [])
		for c: Dictionary in list:
			busy += 1 if str(c.get("state", "")) == "working" else 0
		em = tr("UI_KETTLES_BUSY_FMT").format({"n": busy, "max": list.size()})
	elif id == "hooks":  # M7: `1 / 2 · +5%` (snapshot `run.trophies`, Q-135)
		var st := TrophyBits.state()
		var hung := (st.get("hung", []) as Array).filter(func(x: Variant) -> bool: return x is Dictionary).size()
		em = "%d / %d · %s" % [hung, int(st.get("hooks", 0)),
			tr("UI_PCT_FMT").format({"pct": TextFmt.fmt(st.get("bonus", 0.0), "pct")})]
	elif id == "furnace":  # M7: `TRAY 3 / 4 !` – taca przy Piecu; `!` = nieobejrzane specjalne Trofeum
		var st := TrophyBits.state()
		em = tr("UI_TRAY_FMT").format({"n": (st.get("tray", []) as Array).size(), "max": int(st.get("tray_max", 0))})
		if int(st.get("unseen_special", 0)) > 0:
			em += " " + tr("UI_TRAY_SPECIAL")
	elif id == "workshop":
		em = RoomBits.workshop_discount(true)
	elif id == "chapel":
		em = tr("UI_GIVEN_FMT").format({"n": given, "max": parts})
	return _hrow(ICONS.get(id, &"icon_key"), tr(str(r.get("name_key", ""))), em,
		state == "locked" or em == tr("UI_NOT_YET"))


## Wiersz `.cl-hrow`: ikona ×2, nazwa 16, dopisek po prawej `bone-shade` (wyszarzony `flesh-dark`).
func _hrow(icon: StringName, text: String, em: String, dim := false) -> Control:
	var p := UiBits.panel(&"PanelMapLabel")
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiBits.icon(icon, 2 if UiAssets.scale_of(icon) >= 2 else 1))
	var l := UiBits.label(text)
	l.uppercase = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if em != "":
		row.add_child(UiBits.label(em, &"LabelLabel", Pal.FLESH_DARK if dim else Pal.BONE_SHADE))
	p.add_child(row)
	return p
