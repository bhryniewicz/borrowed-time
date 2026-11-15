# Zaplecze v3 – panorama krypty (pakiet E3, D178; wzorzec `Screens/flow/11-backroom`, `Screens/backroom/backroom`,
# panorama `Scenes/backroom-panorama` 1880×900; spec docs/grafika/ekrany/backroom.md). Czas PŁYNIE (`open_backroom`
# bez pauzy). Rama pełnoekranowa RoomFrameV3 (górny pasek z zasobami, dolny pas Piwnicy J4 z demonem). Na panoramie
# tabliczki BackroomRoomSign (stan ze snapshotu `run.backroom.rooms`, taca `run.trophies`, Próg `run.survivors`)
# i niewidoczne pola kliknięcia nad pomieszczeniami. Klik tabliczki/pomieszczenia → wybór (obrys `blood`) + okno opisu
# (nazwa · ROOM, opis, miniatura obiektu mapy wg stanu: `map_choir_<n>` wg śpiewających, `map_hooks_<n>` wg Trofeów,
# kotły Alembiku) z przyciskiem: ENTER → `open_room`, zamknięte → okno Klucza (`use_key`), do zbudowania → `build_room`,
# Próg → okno Progu (ThresholdPanel). Drugi klik wybranej tabliczki = ten sam przycisk. Na dole żetony `KEYS n`
# (okno Klucza) i `HELPERS n / m`. Nic nie liczy: ceny, produkcja, stany – ze snapshotu i available_actions.
class_name BackroomScreen
extends Control

signal close_requested

const PANO_AT := Vector2(20, 90)  # panorama 1:1 jak na wzorcu (ekran)
const POPUP_AT := Vector2(600, 300)
const TOAST_S := 2.6
const WIN_W := 428
const THUMB := Vector2(96, 96)
const THR_TAGS: Array[Vector2] = [Vector2(230, 712), Vector2(342, 712)]  # ceny pod postaciami panoramy
## Samouczek modalny (D250): dodatkowe cele pomieszczeń mapy (poza `room_<id>`) – rejestr docs/grafika/hint_targets.md
const SPOT_HINTS := {"choir": ["choir"], "alembic": ["alembic"], "tray": ["trophy_tray"], "hooks": ["hooks"],
	"chapel": ["chapel"], "furnace": ["furnace"], "threshold": ["threshold_room"]}
## pomieszczenie → [środek X tabliczki, góra tabliczki, pole kliknięcia (ekran)]
const SPOTS := {
	"choir": [266, 152, Rect2(20, 90, 480, 330)],
	"alembic": [820, 132, Rect2(572, 120, 496, 584)],
	"tray": [1286, 188, Rect2(1170, 180, 230, 240)],
	"pawnshop": [1646, 152, Rect2(1420, 90, 480, 330)],  # D249: Lombard Ciała (od startu) na miejscu Kaplicy
	"threshold": [266, 472, Rect2(20, 440, 480, 260)],
	"hooks": [1262, 480, Rect2(1170, 440, 230, 260)],
	"furnace": [1520, 480, Rect2(1400, 440, 220, 260)],
	"scrapyard": [296, 778, Rect2(20, 720, 560, 255)],
	"workshop": [1398, 778, Rect2(1180, 720, 600, 255)],
}

var _frame: RoomFrameV3
var _ui: Control
var _signs: Dictionary = {}  # id → BackroomRoomSign
var _sel := ""
var _ring: Control
var _win: J4Box = null
var _win_key := ""
var _keys_chip: J4Box
var _helpers_chip: J4Box
var _thr_tags: Control
var _popup: KeyChoicePopup = null
var _thr_popup: PanelContainer = null
var _thr_panel: ThresholdPanel = null
var _toast: PanelContainer
var _toast_t := 0.0
var _dirty := true
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = RoomFrameV3.new()
	_frame.title_key = "UI_BR_THE_BACKROOM"
	_frame.hint_key = "UI_BR_HINT_MAP"
	_frame.back_pressed.connect(func() -> void: close_requested.emit())
	add_child(_frame)
	_ui = _frame.content
	var clip := Control.new()
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	clip.position = RoomFrameV3.FIELD.position + Vector2(5, 5)
	clip.size = RoomFrameV3.FIELD.size - Vector2(10, 10)
	var pano := UiAssets.sprite(&"backroom_panorama")
	pano.position = PANO_AT - clip.position
	clip.add_child(pano)
	_ui.add_child(clip)
	TutorialHint.tag(clip, "room_map")  # samouczek modalny (D250): pole mapy Zaplecza (bez ramy)
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_ui.add_child(_ring)
	for id: String in SPOTS:
		var hot := Control.new()
		var r: Rect2 = SPOTS[id][2]
		hot.position = r.position
		hot.size = r.size
		RoomBits.clickable(hot, _on_pick.bind(id))
		TutorialHint.tag(hot, "room_%s" % id)
		for h: String in SPOT_HINTS.get(id, []):
			TutorialHint.tag(hot, h)
		_ui.add_child(hot)
	_thr_tags = Control.new()
	_thr_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_thr_tags)
	for id: String in SPOTS:
		var s := BackroomRoomSign.new()
		s.pressed.connect(_on_pick.bind(id))
		_ui.add_child(s)
		_signs[id] = s
	_keys_chip = RoomFrameV3.chip_icon(&"icon_key", "")
	RoomBits.clickable(_keys_chip, func() -> void: open_key_popup(""))
	_keys_chip.tooltip_text = tr("ACTION_USE_KEY")
	_frame.bottom_left.add_child(_keys_chip)
	TutorialHint.tag(_keys_chip, "keys")
	_helpers_chip = RoomFrameV3.chip_icon(&"icon_executioner_32", "")
	_frame.bottom_left.add_child(_helpers_chip)
	TutorialHint.tag(_helpers_chip, "backroom_helpers")
	_toast = UiBits.panel(&"PanelMapLabel")
	_toast.visible = false
	_toast.add_child(UiBits.label(""))
	_ui.add_child(_toast)
	for s: Signal in [EventBus.room_built, EventBus.room_opened, EventBus.room_produced, EventBus.key_gained,
			EventBus.key_used, EventBus.currency_changed, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true
		_win_key = ""


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:  # licznik produkcji, kotły i WAITING – odczyt co 1/4 s (jak HUD)
		_clock = 0.0
		_dirty = true
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.visible = _toast_t > 0.0
	if _dirty:
		_dirty = false
		refresh()


func _rooms() -> Array:
	return (Run.snapshot().get("backroom", {}) as Dictionary).get("rooms", []) if Run.is_alive else []


func _room(id: String) -> Dictionary:
	for r: Dictionary in _rooms():
		if str(r["id"]) == id:
			return r
	return {}


func refresh() -> void:
	var acts := GameAPI.available_actions()
	for r: Dictionary in _rooms():
		var id := str(r["id"])
		if _signs.has(id):
			_sync_sign(id, tr(str(r.get("name_key", ""))), _status(r, acts))
	_sync_tray()
	_sync_threshold()
	RoomFrameV3.set_chip_text(_keys_chip, tr("UI_KEYS_FMT").format({"n": Run.keys}))
	var hs := SurvivorBits.helpers()
	RoomFrameV3.set_chip_text(_helpers_chip, tr("UI_BR_HELPERS_FMT").format({"n": int(hs.get("count", 0)),
		"max": int(hs.get("slots", 0))}))
	for id: String in _signs:
		(_signs[id] as BackroomRoomSign).set_selected(id == _sel)
	_ring.queue_redraw()
	_sync_window(acts)
	if _popup != null:
		_popup.refresh()
	if _thr_panel != null:
		_thr_panel.refresh()


func _sync_sign(id: String, title: String, line: Control, tag := "", corner := "") -> void:
	var s: BackroomRoomSign = _signs[id]
	s.set_state(title, line, tag, corner)
	s.position = Vector2(roundf(float(SPOTS[id][0]) - s.size.x * 0.5), float(SPOTS[id][1]))


func _sync_tray() -> void:
	var st := TrophyBits.state()
	var line: Label
	var corner := ""
	if st.is_empty():
		line = UiBits.label(tr("UI_NOT_YET"), &"LabelLabel", Pal.FLESH_DARK)
	else:
		line = UiBits.label(tr("UI_BR_TROPHIES_FMT").format({"n": (st.get("tray", []) as Array).size(),
			"max": int(st.get("tray_max", 0))}), &"LabelLabel", Pal.FLESH)
		corner = tr("UI_BR_SPECIAL") if int(st.get("unseen_special", 0)) > 0 else ""
	line.uppercase = true
	_sync_sign("tray", tr("UI_TRAY"), line, "", corner)


## Próg: tabliczka `THE THRESHOLD · n WAITING` + `DECIDE`, ceny w Duszach pod postaciami panoramy (do 2).
func _sync_threshold() -> void:
	var list := SurvivorBits.threshold()
	var line := tr("UI_WAITING_FMT").format({"n": list.size()}) if not list.is_empty() \
		else tr("UI_THRESHOLD_MAP_SUB")
	_sync_sign("threshold", tr("UI_THRESHOLD"), UiBits.label(line, &"LabelLabel",
		Pal.FLESH if not list.is_empty() else Pal.FLESH_DARK), tr("UI_BR_DECIDE") if not list.is_empty() else "")
	UiBits.clear(_thr_tags)
	for i in mini(list.size(), THR_TAGS.size()):
		var s: Dictionary = list[i]
		var tag := J4Box.make([[Pal.INK, 2], [Pal.BLOOD if SurvivorBits.is_rare(s) else Pal.PANEL, 2]], Pal.VOID, 0,
			Vector4(8, 2, 8, 2))
		var row := UiBits.hbox(6)
		row.add_child(UiBits.currency_icon("souls"))
		row.add_child(UiBits.label(str(SurvivorBits.souls_of(s))))
		tag.add_child(row)
		tag.tooltip_text = SurvivorBits.kind_text(s)
		tag.mouse_filter = Control.MOUSE_FILTER_PASS
		_thr_tags.add_child(tag)
		tag.reset_size()
		tag.position = Vector2(roundf(THR_TAGS[i].x - tag.size.x * 0.5), THR_TAGS[i].y)


## Linia stanu tabliczki: LOCKED · KEY / BUILD 60 15 / produkcja / stan Chóru, kotłów, Haków, Pieca.
func _status(r: Dictionary, acts: Array) -> Control:
	var state := str(r.get("state", ""))
	if state == "locked":
		var row := UiBits.hbox(6)
		row.add_child(UiAssets.boxed(&"icon_lock_closed", Vector2(14, 16)))
		row.add_child(J4Bits.label(tr("UI_LOCKED_KEY"), &"LabelLabel", Pal.FLESH_DARK))
		return row
	if state == "buildable":
		var row := UiBits.hbox(6)
		row.add_child(J4Bits.label(tr("UI_BUILD"), &"LabelLabel", Pal.FLESH))
		var why := str(_action(acts, &"build_room", "room", str(r["id"])).get("why_disabled", ""))
		var cost: Dictionary = r.get("cost", {})
		for cur: String in ["blood", "souls"]:
			if cost.has(cur):
				row.add_child(RoomBits.price_row(cur, int(cost[cur]), &"LabelLabel", why == "no_%s" % cur))
		return row
	var line := ""
	match str(r["id"]):
		"hooks":
			line = _hooks_line()
		"furnace":
			line = _furnace_line()
		"choir":
			line = _choir_line()
		"alembic":
			line = _alembic_line()
		"workshop":
			line = RoomBits.workshop_discount(true)
		"pawnshop":
			line = tr("UI_PAWNSHOP_MAP_LINE")
	if line == "":
		var prod: Dictionary = r.get("produce", {})
		if not prod.is_empty():
			var next_s := float(prod.get("next_s", -1.0))
			line = tr("UI_PRODUCE_FMT").format({"n": int(prod.get("amount", 0)),
				"t": RoomBits.mmss(next_s) if next_s >= 0.0 else "-"})
		else:
			line = tr("UI_OPEN")
	return J4Bits.label(line, &"LabelLabel", Pal.FLESH)


func _action(acts: Array, id: StringName, key: String, value: String) -> Dictionary:
	for a: Dictionary in acts:
		if a["id"] == id and str(a["params"].get(key, "")) == value:
			return a
	return {}


# --- wybór, okno opisu ------------------------------------------------------------------------------------------

func _on_pick(id: String) -> void:
	if id == _sel and _win != null:
		_act(id)
		return
	_sel = id
	_win_key = ""
	_dirty = true


func _draw_ring() -> void:
	if _sel == "" or not SPOTS.has(_sel):
		return
	var r: Rect2 = SPOTS[_sel][2]
	_ring.draw_rect(r.grow(2), Pal.INK, false, 3.0)
	_ring.draw_rect(r, Pal.BLOOD, false, 4.0)


func _sync_window(acts: Array) -> void:
	if _sel == "":
		if _win != null:
			_win.queue_free()
			_win = null
		return
	var r := _room(_sel)
	var key := "%s|%s|%s|%s|%s" % [_sel, JSON.stringify(r), JSON.stringify(_btn_action(_sel, r, acts)),
		_thumb(_sel, r), TranslationServer.get_locale()]
	var al := _sel == "alembic"
	if key == _win_key and not al:
		return
	if key == _win_key and al and _win != null:
		_fill_kettles(_win.find_child("Kettles", true, false) as HBoxContainer)
		return
	_win_key = key
	if _win != null:
		_win.queue_free()
	_win = J4Box.make([[Pal.INK, 4], [Pal.BLOOD, 3]], Pal.VOID_2, 6, Vector4(18, 14, 18, 16))
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_win.custom_minimum_size = Vector2(WIN_W, 0)
	var col := UiBits.vbox(12)
	var head := UiBits.hbox(10)
	var nm := J4Bits.label(_title(_sel, r), &"LabelTitle", Pal.BONE)
	head.add_child(nm)
	var sub := J4Bits.label("· " + tr("UI_BR_ROOM"), &"LabelLabel", Pal.FLESH_DARK)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sub)
	var b := _button(_sel, r, acts)
	if b != null:
		head.add_child(b)
	col.add_child(head)
	var body := UiBits.hbox(14)
	body.alignment = BoxContainer.ALIGNMENT_BEGIN
	var th := _thumb(_sel, r)
	if th != &"":
		var pic := UiAssets.boxed(UiAssets.blood_variant(th), THUMB)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		body.add_child(pic)
	var d := UiBits.label(_desc(_sel, r), &"LabelBody", Pal.BONE_SHADE)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(WIN_W - 50 - (THUMB.x + 14 if th != &"" else 0.0), 0)
	body.add_child(d)
	col.add_child(body)
	if al and str(r.get("state", "")) in ["open", "built"]:
		var k := UiBits.hbox(10)
		k.name = &"Kettles"
		_fill_kettles(k)
		col.add_child(k)
	_win.add_child(col)
	_ui.add_child(_win)
	_win.reset_size()
	var spot: Rect2 = SPOTS[_sel][2]
	var y := spot.end.y + 16 if spot.end.y < 720 else spot.position.y - _win.size.y - 16
	var x := clampf(spot.get_center().x - _win.size.x * 0.5, 30, 1890 - _win.size.x)
	_win.position = Vector2(roundf(x), roundf(clampf(y, 96, 966 - _win.size.y)))


## Kotły Alembiku w oknie: `KETTLE 1 0:24` + pasek (`run.alembic.cauldrons`), pusty `KETTLE 2 · EMPTY`.
func _fill_kettles(k: HBoxContainer) -> void:
	if k == null:
		return
	UiBits.clear(k)
	var list: Array = SurvivorBits.alembic().get("cauldrons", [])
	for i in list.size():
		var c: Dictionary = list[i] if list[i] is Dictionary else {}
		var st := str(c.get("state", ""))
		var box := J4Box.make([[Pal.INK, 3], [Pal.GRACE_DARK if st != "" and st != "idle" else Pal.PANEL, 2]],
			Pal.VOID, 0, Vector4(10, 6, 10, 6))
		box.custom_minimum_size = Vector2(176, 0)
		var col := UiBits.vbox(4)
		var t := tr("UI_BR_KETTLE_FMT").format({"n": i + 1})
		match st:
			"working":
				col.add_child(J4Bits.label("%s %s" % [t, RoomBits.mmss(float(c.get("left_s", 0.0)))]))
				var bar := ProgressBar.new()
				bar.theme_type_variation = &"MeterThin"
				bar.show_percentage = false
				bar.max_value = 1.0
				bar.value = clampf(float(c.get("progress", 0.0)), 0.0, 1.0)
				bar.custom_minimum_size = Vector2(150, 10)
				bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				col.add_child(bar)
			"ready":
				col.add_child(J4Bits.label(t))
				col.add_child(J4Bits.label(tr("UI_READY"), &"LabelLabel", Pal.FLESH))
			_:
				col.add_child(J4Bits.label(t, &"LabelLabel", Pal.FLESH_DARK))
				col.add_child(J4Bits.label(tr("UI_EMPTY"), &"LabelLabel", Pal.FLESH_DARK))
		box.add_child(col)
		k.add_child(box)


func _title(id: String, r: Dictionary) -> String:
	match id:
		"tray":
			return tr("UI_TRAY")
		"threshold":
			return tr("UI_THRESHOLD")
	return tr(str(r.get("name_key", "")))


func _desc(id: String, r: Dictionary) -> String:
	match id:
		"tray":
			return tr("UI_BR_TRAY_DESC")
		"threshold":
			return tr("UI_THRESHOLD_MAP_SUB").capitalize()
	return tr(str(r.get("desc_key", "")))


## Miniatura obiektu mapy wg stanu (tylko wybór tekstury): Chór wg śpiewających (0–5), Haki wg Trofeów (0–2),
## Alembik/Piec – praca, zamknięte – `art_locked`.
func _thumb(id: String, r: Dictionary) -> StringName:
	match id:
		"tray":
			return &"map_tray"
		"threshold":
			return &"map_door"
		"alembic", "furnace":  # taśmy pracy to obiekty animowane – w miniaturze obiekt statyczny
			var lk := str(r.get("state", "")) == "locked"
			return StringName("map_%s_locked" % id) if lk else StringName("map_%s" % id)
		"choir":
			if str(r.get("state", "")) != "locked":
				var n := int(SurvivorBits.choir().get("count", 0))
				return StringName("map_choir_%d" % clampi(n, 0, 5))
		"hooks":
			if str(r.get("state", "")) != "locked":
				var hung := (TrophyBits.state().get("hung", []) as Array).filter(func(x: Variant) -> bool:
					return x is Dictionary and not (x as Dictionary).is_empty()).size()
				return StringName("map_hooks_%d" % clampi(hung, 0, 2))
	var st := str(r.get("state", ""))
	var art := str(r.get("art_locked" if st == "locked" else ("art_work" if st in ["open", "built"] else "art_idle"),
		""))
	return StringName(art) if art != "" and UiAssets.has(StringName(art)) else &""


## Akcja przycisku okna (do klucza zmiany): ENTER / BUILD / USE KEY / DECIDE.
func _btn_action(id: String, r: Dictionary, acts: Array) -> Dictionary:
	if id == "tray":
		return _action(acts, &"open_room", "room", "hooks")
	if id == "threshold":
		return {}
	match str(r.get("state", "")):
		"locked":
			return _action(acts, &"use_key", "target", id)
		"buildable":
			return _action(acts, &"build_room", "room", id)
	return _action(acts, &"open_room", "room", id)


func _button(id: String, r: Dictionary, acts: Array) -> Button:
	var state := str(r.get("state", ""))
	var text := tr("UI_BR_ENTER")
	if id == "threshold":
		text = tr("UI_BR_DECIDE")
	elif state == "locked":
		text = tr("ACTION_USE_KEY")
	elif state == "buildable":
		text = tr("UI_BUILD")
	elif id == "workshop":
		return null  # Warsztat nie ma ekranu (D14b) – działa od otwarcia
	var b := RoomBits.small_button(text + (" ›" if text == tr("UI_BR_ENTER") else ""), true)
	var a := _btn_action(id, r, acts)
	if id != "threshold" and state != "locked":
		b.disabled = not bool(a.get("enabled", false))
		if b.disabled:
			b.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "unknown")).to_upper())
	b.pressed.connect(_act.bind(id))
	return b


func _act(id: String) -> void:
	var r := _room(id)
	var acts := GameAPI.available_actions()
	if id == "threshold":
		open_threshold()
		return
	if id != "tray":
		match str(r.get("state", "")):
			"locked":
				open_key_popup(id)
				return
			"buildable":
				var bld := _action(acts, &"build_room", "room", id)
				if bool(bld.get("enabled", false)):
					GameAPI.decide({"id": "build_room", "params": bld["params"]})
				else:
					_show_toast(tr("WHY_%s" % str(bld.get("why_disabled", "unknown")).to_upper()))
				return
	var o := _btn_action(id, r, acts)
	if bool(o.get("enabled", false)):
		GameAPI.decide({"id": "open_room", "params": o["params"]})
	else:
		_show_toast(tr("WHY_%s" % str(o.get("why_disabled", "unknown")).to_upper()))


# --- okna Klucza i Progu (jak dotąd) ------------------------------------------------------------------------------

## Okno Klucza (D1) – `preselect` = pomieszczenie z kłódki albo "" (klik `KEYS n`).
func open_key_popup(preselect: String) -> void:
	close_key_popup()
	_popup = KeyChoicePopup.new()
	_popup.preselect = preselect
	_popup.position = POPUP_AT
	_popup.closed.connect(close_key_popup)
	_ui.add_child(_popup)


func close_key_popup() -> void:
	if _popup != null:
		_popup.queue_free()
		_popup = null


func has_popup() -> bool:
	return _popup != null or _thr_popup != null


## Esc w Piwnicy: najpierw okno Klucza / Progu.
func close_popup() -> void:
	close_key_popup()
	close_threshold()


## Okno Progu: ThresholdPanel (karty z decyzjami) + `BACK`; czas płynie.
func open_threshold() -> void:
	close_threshold()
	_thr_popup = UiBits.panel(&"PanelOffer")
	_thr_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	var col := UiBits.vbox(12)
	_thr_panel = ThresholdPanel.new()
	col.add_child(_thr_panel)
	var b := RoomBits.small_button(tr("UI_BACK"))
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(close_threshold)
	col.add_child(b)
	_thr_popup.add_child(col)
	_ui.add_child(_thr_popup)
	_thr_popup.reset_size()
	_thr_popup.position = Vector2(roundf((RoomFrameV3.SCREEN.x - _thr_popup.size.x) * 0.5), 300)


func close_threshold() -> void:
	if _thr_popup != null:
		_thr_popup.queue_free()
		_thr_popup = null
		_thr_panel = null


func _show_toast(text: String) -> void:
	(_toast.get_child(0) as Label).text = text
	_toast.reset_size()
	_toast.position = Vector2(roundf((RoomFrameV3.SCREEN.x - _toast.size.x) * 0.5), 900)
	_toast.visible = true
	_toast_t = TOAST_S


# --- linie stanu (snapshot) ---------------------------------------------------------------------------------------

## `1 / 2 · +5%` – powieszone / kupione Haki i suma premii (snapshot `run.trophies`).
func _hooks_line() -> String:
	var st := TrophyBits.state()
	var hung := (st.get("hung", []) as Array).filter(func(x: Variant) -> bool: return x is Dictionary).size()
	return "%d / %d · %s" % [hung, int(st.get("hooks", 0)),
		tr("UI_PCT_FMT").format({"pct": TextFmt.fmt(st.get("bonus", 0.0), "pct")})]


## `2 / 3 · +10 / 20S` – głosy / miejsca i dochód Chóru.
func _choir_line() -> String:
	var ch := SurvivorBits.choir()
	var n := int(ch.get("count", ch.get("choir_count", 0)))
	return tr("UI_CHOIR_LINE_FMT").format({"n": n, "max": int(ch.get("seats", ch.get("choir_slots", 0))),
		"inc": int(ch.get("income", 0)), "s": int(float(ch.get("every_s", 0.0)))})


## `1 / 2 KETTLES BUSY` (+ `· READY`, gdy coś czeka na zebranie).
func _alembic_line() -> String:
	var list: Array = SurvivorBits.alembic().get("cauldrons", [])
	var busy := 0
	var ready := 0
	for c: Dictionary in list:
		busy += 1 if str(c.get("state", "")) == "working" else 0
		ready += 1 if str(c.get("state", "")) == "ready" else 0
	var t := tr("UI_KETTLES_BUSY_FMT").format({"n": busy, "max": list.size()})
	return "%s · %s" % [t, tr("UI_READY")] if ready > 0 else t


## Piec: `BURNS +0:15` (krótsza niż wzorcowe `BURNS TROPHIES` – liczba zostaje, F9): piasek pierwszego Trofeum
## po limicie zabójstw (P-050 A).
func _furnace_line() -> String:
	var pv := TrophyBits.first_preview(TrophyBits.state())
	if TrophyBits.has_sand(pv):
		return tr("UI_BR_FURNACE_SIGN_FMT").format({"t": TrophyBits.sand_text(pv).trim_prefix("+")})
	return TextFmt.desc("UI_BR_FURNACE_SIGN_FMT", {"t": ["trophies.burn_sand_s", "mmss"]})
