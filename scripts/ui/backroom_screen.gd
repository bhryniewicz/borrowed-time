# Zaplecze – mapa pomieszczeń (M4 §8; makieta ScreenBackroom, system designu v138 – D56; spec
# docs/grafika/ekrany/backroom.md). Nakładka na pole gry 1416×960, czas PŁYNIE (`open_backroom` bez pauzy):
# posadzka `map_floor`, obiekty 48×48 ×3 w `map_pos` × 3 (snapshot `run.backroom.rooms`) z plakietką stanu,
# kłódka na zamkniętych, `KEYS n` (klik → KeyChoicePopup), taca Trofeów (M7 – tylko obraz), `THE SAND STILL FALLS ·
# n WAITING`, pasek przejść na dole, Esc. Klik: zamknięte → okno Klucza; Złomowisko do zbudowania → `build_room`;
# otwarte z ekranem (Kaplica, Złomowisko) → `open_room`; Chór/Alembik/Hakownia/Piec → plakietka `NOT YET` (M6/M7).
# Grafiki wg stanu: locked → `art_locked` + kłódka, buildable → `art_idle`, open/built → `art_work` (taśma albo
# sprite); otwarcie kluczem → taśma `map_<room>_unlock` raz (hit 2), „Ogranicz ruch” → od razu stan końcowy.
# Nic nie liczy: ceny, produkcja, stany – ze snapshotu i available_actions.
class_name BackroomScreen
extends Control

signal close_requested

const SCALE := 3
const OBJ := Vector2i(48, 48)
const LABEL_GAP := 6
const KEYS_AT := Vector2(1160, 176)  # makieta: .rm-keys left 1160, top 176
const TRAY_AT := Vector2(789, 207)  # taca: map_pos (263, 69) × 3
const POPUP_AT := Vector2(348, 300)  # 720×360 na środku pola
const TOAST_S := 2.6
## Pomieszczenia z ekranem w kolejnych kamieniach – na mapie bez akcji (plakietka `NOT YET`).
const NAV := [
	[&"backroom", "UI_NAV_BACKROOM"], [&"choir", "UI_NAV_CHOIR"], [&"alembic", "UI_NAV_ALEMBIC"],
	[&"hooks", "UI_NAV_HOOKS"], [&"chapel", "UI_NAV_CHAPEL"],
]

var _objs: Control
var _labels: Control
var _badge: PanelContainer
var _keys: PanelContainer
var _keys_label: Label
var _popup: KeyChoicePopup = null
var _toast: PanelContainer
var _toast_t := 0.0
var _views: Dictionary = {}  # room id → {rect, anim, art}
var _unlocking: Dictionary = {}  # room id → true (taśma unlock w toku)
var _dirty := true
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(RoomBits.backdrop(&"map_floor"))
	var tray := UiAssets.sprite(&"map_tray", SCALE)
	tray.position = TRAY_AT
	add_child(tray)
	_objs = Control.new()
	_objs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_objs)
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_labels)
	_keys = UiBits.panel(&"PanelMapLabel")
	var kr := UiBits.hbox(8)
	kr.add_child(UiBits.icon(&"icon_key", 3))
	_keys_label = UiBits.label("", &"LabelTitle")
	kr.add_child(_keys_label)
	_keys.add_child(kr)
	_keys.position = KEYS_AT
	add_child(_keys)
	RoomBits.clickable(_keys, func() -> void: open_key_popup(""))
	_keys.tooltip_text = tr("ACTION_USE_KEY")
	_badge = RoomBits.badge_run()
	add_child(_badge)
	var nav := _nav()
	add_child(nav)
	nav.reset_size()
	nav.position = Vector2(roundf((RoomBits.FIELD.x - nav.size.x) * 0.5),
		RoomBits.FIELD.y - RoomBits.NAV_BOTTOM - nav.size.y)
	_toast = UiBits.panel(&"PanelMapLabel")
	_toast.visible = false
	_toast.add_child(UiBits.label(""))
	add_child(_toast)
	for s: Signal in [EventBus.room_built, EventBus.room_opened, EventBus.room_produced, EventBus.key_gained,
			EventBus.key_used, EventBus.currency_changed, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: _dirty = true)
	EventBus.room_opened.connect(_on_room_opened)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_dirty = true


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:  # licznik produkcji i WAITING – odczyt co 1/4 s (jak HUD)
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


func refresh() -> void:
	UiBits.clear(_labels)
	var tray_l := RoomBits.map_label(tr("UI_TRAY"), UiBits.label(tr("UI_NOT_YET"), &"LabelLabel", Pal.FLESH_DARK))
	_labels.add_child(tray_l)
	tray_l.reset_size()
	tray_l.position = Vector2(roundf(TRAY_AT.x + 72 - tray_l.size.x * 0.5), TRAY_AT.y + 144 + LABEL_GAP)
	var acts := GameAPI.available_actions()
	for r: Dictionary in _rooms():
		_sync_room(r, acts)
	_keys_label.text = tr("UI_KEYS_FMT").format({"n": Run.keys})
	RoomBits.set_badge_run(_badge)
	if _popup != null:
		_popup.refresh()


func _pos(r: Dictionary) -> Vector2:
	var mp: Array = r.get("map_pos", [0, 0])
	return Vector2(float(mp[0]), float(mp[1])) * SCALE


func _sync_room(r: Dictionary, acts: Array) -> void:
	var id := StringName(str(r["id"]))
	var v: Dictionary = _views.get(id, {})
	if v.is_empty():
		var rect := TextureRect.new()
		var anim := UiAnim.new()
		anim.target = rect
		rect.add_child(anim)
		_objs.add_child(rect)
		var lock := UiAssets.sprite(&"icon_lock_closed", SCALE)
		lock.position = Vector2(72 - lock.size.x * 0.5, 72 - lock.size.y * 0.5)
		rect.add_child(lock)
		RoomBits.clickable(rect, _on_room.bind(id))
		v = {"rect": rect, "anim": anim, "art": &"", "lock": lock}
		anim.finished.connect(func() -> void:
			_unlocking.erase(id)
			_views[id]["art"] = &""
			_dirty = true)
		_views[id] = v
	var rect: TextureRect = v["rect"]
	rect.position = _pos(r)
	rect.tooltip_text = tr(str(r.get("desc_key", "")))
	var state := str(r.get("state", ""))
	(v["lock"] as Control).visible = state == "locked"
	if not _unlocking.has(id):
		var art := _art(r)
		if art != v["art"]:
			v["art"] = art
			UiAssets.show_art(rect, v["anim"], art, SCALE, OBJ)
	var lbl := RoomBits.map_label(tr(str(r.get("name_key", ""))), _status(r, acts))
	_labels.add_child(lbl)
	lbl.reset_size()
	lbl.position = Vector2(roundf(rect.position.x + 72 - lbl.size.x * 0.5), rect.position.y + 144 + LABEL_GAP)


## Grafika wg stanu: locked → art_locked, buildable → art_idle, open/built (pomieszczenia M4) → art_work;
## pomieszczenia z ekranem w kolejnych kamieniach (NOT YET) → art_idle (bez pracy).
func _art(r: Dictionary) -> StringName:
	match str(r.get("state", "")):
		"locked":
			return StringName(str(r.get("art_locked", "")))
		"open", "built":
			if str(r.get("screen_milestone", "")) == "M4" and UiAssets.has(StringName(str(r.get("art_work", "")))):
				return StringName(str(r["art_work"]))
	return StringName(str(r.get("art_idle", "")))


## Linia stanu plakietki: LOCKED · KEY / BUILD 60 15 / +5 · 0:42 / BUILD −15% SAND / SACRIFICE ROOM / NOT YET.
func _status(r: Dictionary, acts: Array) -> Control:
	var state := str(r.get("state", ""))
	var dim := Pal.FLESH_DARK
	if state == "locked":
		return UiBits.label(tr("UI_LOCKED_KEY"), &"LabelLabel", dim)
	if state == "buildable":
		var row := UiBits.hbox(6)
		row.add_child(UiBits.label(tr("UI_BUILD"), &"LabelLabel", Pal.FLESH))
		var build := _action(acts, &"build_room", "room", str(r["id"]))
		var why := str(build.get("why_disabled", ""))
		var cost: Dictionary = r.get("cost", {})
		for cur: String in ["blood", "souls"]:
			if cost.has(cur):
				row.add_child(RoomBits.price_row(cur, int(cost[cur]), &"LabelLabel", why == "no_%s" % cur))
		return row
	if str(r.get("screen_milestone", "")) != "M4" and str(r.get("kind", "")) == "start":
		return UiBits.label(tr("UI_NOT_YET"), &"LabelLabel", dim)
	var prod: Dictionary = r.get("produce", {})
	if not prod.is_empty():
		var pr := UiBits.hbox(6)
		pr.add_child(UiBits.icon(&"icon_scrap", 1))
		var next_s := float(prod.get("next_s", -1.0))
		pr.add_child(UiBits.label(tr("UI_PRODUCE_FMT").format({"n": int(prod.get("amount", 0)),
			"t": RoomBits.mmss(next_s) if next_s >= 0.0 else "-"}), &"LabelLabel", Pal.FLESH))
		return pr
	match str(r["id"]):
		"workshop":
			return UiBits.label(RoomBits.workshop_discount(true), &"LabelLabel", Pal.FLESH)
		"chapel":
			return UiBits.label(tr("UI_SACRIFICE_ROOM"), &"LabelLabel", Pal.FLESH)
	return UiBits.label(tr("UI_OPEN"), &"LabelLabel", Pal.FLESH)


func _action(acts: Array, id: StringName, key: String, value: String) -> Dictionary:
	for a: Dictionary in acts:
		if a["id"] == id and str(a["params"].get(key, "")) == value:
			return a
	return {}


func _on_room(id: StringName) -> void:
	var r: Dictionary = {}
	for x: Dictionary in _rooms():
		if StringName(str(x["id"])) == id:
			r = x
	var acts := GameAPI.available_actions()
	match str(r.get("state", "")):
		"locked":
			open_key_popup(String(id))
			return
		"buildable":
			var b := _action(acts, &"build_room", "room", String(id))
			if bool(b.get("enabled", false)):
				GameAPI.decide({"id": "build_room", "params": b["params"]})
			else:
				_show_toast(tr("WHY_%s" % str(b.get("why_disabled", "unknown")).to_upper()))
			return
	var o := _action(acts, &"open_room", "room", String(id))
	if bool(o.get("enabled", false)):
		GameAPI.decide({"id": "open_room", "params": o["params"]})
	else:
		var why := str(o.get("why_disabled", "unknown"))
		var txt := tr("WHY_%s" % why.to_upper())
		if why == "not_yet":
			txt = "%s · %s" % [tr(str(r.get("name_key", ""))), tr("UI_NOT_YET_MS_FMT").format(
				{"m": str((o.get("preview", {}) as Dictionary).get("milestone", ""))})]
		_show_toast(txt)


## Okno Klucza (D1) – `preselect` = pomieszczenie z kłódki albo "" (klik `KEYS n`).
func open_key_popup(preselect: String) -> void:
	close_key_popup()
	_popup = KeyChoicePopup.new()
	_popup.preselect = preselect
	_popup.position = POPUP_AT
	_popup.closed.connect(close_key_popup)
	add_child(_popup)


func close_key_popup() -> void:
	if _popup != null:
		_popup.queue_free()
		_popup = null


func has_popup() -> bool:
	return _popup != null


## Otwarcie kluczem: taśma `map_<room>_unlock` raz (hit 2), potem stan otwarty; „Ogranicz ruch” – od razu.
func _on_room_opened(p: Dictionary) -> void:
	var id := StringName(str(p.get("room", "")))
	var v: Dictionary = _views.get(id, {})
	if v.is_empty() or Settings.reduce_motion:
		return
	var un := StringName("map_%s_unlock" % id)
	if UiAssets.sprite_frames(un) != null:
		_unlocking[id] = true
		v["art"] = un
		UiAssets.show_art(v["rect"], v["anim"], un, SCALE, OBJ)
		(v["lock"] as Control).visible = false


func _show_toast(text: String) -> void:
	(_toast.get_child(0) as Label).text = text
	_toast.reset_size()
	_toast.position = Vector2(roundf((size.x - _toast.size.x) * 0.5), size.y - 100 - _toast.size.y)
	_toast.visible = true
	_toast_t = TOAST_S


## Pasek przejść (.rm-nav): ◂ BACKROOM (bieżący) · THE CHOIR · THE ALEMBIC · HOOKS & FURNACE · CHAPEL + ESC.
func _nav() -> Control:
	var row := UiBits.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	for n: Array in NAV:
		var b := RoomBits.small_button(tr(n[1]), n[0] == &"backroom")
		var id: StringName = n[0]
		if id != &"backroom":
			b.pressed.connect(_on_room.bind(id))
		row.add_child(b)
	row.add_child(UiBits.label(tr("UI_ESC"), &"LabelLabel", Pal.FLESH_DARK))
	return row
