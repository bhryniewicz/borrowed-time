# Zaplecze – mapa pomieszczeń (M4 §8; makieta ScreenBackroom, system designu v138 – D56; spec
# docs/grafika/ekrany/backroom.md). Nakładka na pole gry 1416×960, czas PŁYNIE (`open_backroom` bez pauzy):
# posadzka `map_floor`, obiekty 48×48 ×3 w `map_pos` × 3 (snapshot `run.backroom.rooms`) z plakietką stanu,
# kłódka na zamkniętych, `KEYS n` (klik → KeyChoicePopup), taca Trofeów (M7 – tylko obraz), `THE SAND STILL FALLS ·
# n WAITING`, pasek przejść na dole, Esc. Klik: zamknięte → okno Klucza; Złomowisko do zbudowania → `build_room`;
# otwarte z ekranem (Kaplica, Złomowisko) → `open_room`; Chór/Alembik/Hakownia/Piec → plakietka `NOT YET` (M6/M7).
# Grafiki wg stanu: locked → `art_locked` + kłódka, buildable → `art_idle`, open/built → `art_work` (taśma albo
# sprite); otwarcie kluczem → taśma `map_<room>_unlock` raz (hit 2), „Ogranicz ruch” → od razu stan końcowy.
# M6: Próg (THE THRESHOLD) w lewym górnym rogu – drzwi `map_door` ×3, czekający Ocaleni z opaską ×3 (do 4) z
# plakietką wyceny w Duszach, plakietka `THE THRESHOLD · n WAITING`; klik → okno Progu (ThresholdPanel w `PanelOffer`,
# 3 decyzje na Ocalonego). Chór i Alembik otwierają prawdziwe ekrany (`screen_milestone` M6).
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
const DOOR_AT := Vector2(84, 150)  # Próg: drzwi 36×60 ×3 na ścianie, lewy górny róg mapy
const THR_FIRST := Vector2(250, 336)  # stopy pierwszego czekającego (px pola)
const THR_STEP := 150
const THR_MAX := 4
const THR_LABEL_AT := Vector2(200, 360)
const THR_POPUP_Y := 260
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
var _thr_layer: Control
var _thr_popup: PanelContainer = null
var _thr_panel: ThresholdPanel = null
var _thr_key := ""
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
	# M7: taca → Hakownia (`open_room {room: hooks}`, gdy akcja włączona)
	RoomBits.clickable(tray, func() -> void:
		SurvivorBits.decide(SurvivorBits.find(GameAPI.available_actions(), ["open_room"], {"room": "hooks"})))
	_thr_layer = Control.new()
	_thr_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_thr_layer)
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
	var tray_l := RoomBits.map_label(tr("UI_TRAY"), _tray_line())
	_labels.add_child(tray_l)
	tray_l.reset_size()
	tray_l.position = Vector2(roundf(TRAY_AT.x + 72 - tray_l.size.x * 0.5), TRAY_AT.y + 144 + LABEL_GAP)
	var acts := GameAPI.available_actions()
	for r: Dictionary in _rooms():
		_sync_room(r, acts)
	_keys_label.text = tr("UI_KEYS_FMT").format({"n": Run.keys})
	RoomBits.set_badge_run(_badge)
	_sync_threshold()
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
			var ms := str(r.get("screen_milestone", ""))
			if ms in ["M4", "M6", "M7"] and UiAssets.has(StringName(str(r.get("art_work", "")))):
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
	if not (str(r.get("screen_milestone", "")) in ["M4", "M6", "M7"]) and str(r.get("kind", "")) == "start":
		return UiBits.label(tr("UI_NOT_YET"), &"LabelLabel", dim)
	var line := _room_line(str(r["id"]))
	if line != "":
		return UiBits.label(line, &"LabelLabel", Pal.FLESH)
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


## M6: stan Chóru i Alembiku ze snapshotu (`run.choir`, `run.alembic`); M7: Haki, Piec ("" = inne pomieszczenie).
func _room_line(id: String) -> String:
	match id:
		"hooks":
			return _hooks_line()
		"furnace":
			return _furnace_line()
		"choir":
			return _choir_line()
		"alembic":
			return _alembic_line()
	return ""


## M7: linia tacy `3 / 4 !` (snapshot `run.trophies`, Q-135; `!` = nieobejrzane specjalne); brak stanu → NOT YET.
func _tray_line() -> Label:
	var st := TrophyBits.state()
	if st.is_empty():
		return UiBits.label(tr("UI_NOT_YET"), &"LabelLabel", Pal.FLESH_DARK)
	var t := "%d / %d" % [(st.get("tray", []) as Array).size(), int(st.get("tray_max", 0))]
	if int(st.get("unseen_special", 0)) > 0:
		t += " !"
	return UiBits.label(t, &"LabelLabel", Pal.FLESH)


## M7: `1 / 2 · +5%` – powieszone / kupione Haki i suma premii (snapshot `run.trophies`).
func _hooks_line() -> String:
	var st := TrophyBits.state()
	var hung := (st.get("hung", []) as Array).filter(func(x: Variant) -> bool: return x is Dictionary).size()
	return "%s · %s" % [tr("UI_HOOKS_COUNT_FMT").format({"n": hung, "max": int(st.get("hooks", 0))}),
		tr("UI_PCT_FMT").format({"pct": TextFmt.fmt(st.get("bonus", 0.0), "pct")})]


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
	return _popup != null or _thr_popup != null


## Esc w Piwnicy: najpierw okno Klucza / Progu.
func close_popup() -> void:
	close_key_popup()
	close_threshold()


## Próg na mapie: drzwi, czekający (do THR_MAX) z wyceną w Duszach, plakietka `THE THRESHOLD · n WAITING`.
func _sync_threshold() -> void:
	var list := SurvivorBits.threshold()
	var key := "%s|%s" % [JSON.stringify(list), TranslationServer.get_locale()]
	if _thr_panel != null:
		_thr_panel.refresh()
	if key == _thr_key:
		return
	_thr_key = key
	UiBits.clear(_thr_layer)
	var door := UiAssets.sprite(&"map_door", SCALE)
	door.position = DOOR_AT
	_thr_layer.add_child(door)
	RoomBits.clickable(door, open_threshold)
	for i in mini(list.size(), THR_MAX):
		var s: Dictionary = list[i]
		var v := SurvivorBits.victim_view(s)
		v.position = THR_FIRST + Vector2(i * THR_STEP - v.size.x * 0.5, -v.size.y)
		_thr_layer.add_child(v)
		RoomBits.clickable(v, open_threshold)
		v.tooltip_text = SurvivorBits.kind_text(s)
		var val := UiBits.panel(&"PanelTagMatch" if SurvivorBits.is_rare(s) else &"PanelMapLabel")  # makieta: INNOCENT · 60
		var vcol := UiBits.vbox(2)
		var nm := UiBits.label(SurvivorBits.kind_text(s))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vcol.add_child(nm)
		var row := UiBits.hbox(4)
		row.add_child(UiBits.currency_icon("souls"))
		row.add_child(UiBits.label(str(SurvivorBits.souls_of(s))))
		vcol.add_child(row)
		val.add_child(vcol)
		_thr_layer.add_child(val)
		val.reset_size()
		val.position = Vector2(roundf(v.position.x + (v.size.x - val.size.x) * 0.5), v.position.y - val.size.y - 6)
	var line := tr("UI_WAITING_FMT").format({"n": list.size()}) if not list.is_empty() else tr("UI_THRESHOLD_MAP_SUB")
	var lbl := RoomBits.map_label(tr("UI_THRESHOLD"), UiBits.label(line, &"LabelLabel",
		Pal.FLESH if not list.is_empty() else Pal.FLESH_DARK))
	_thr_layer.add_child(lbl)
	lbl.position = THR_LABEL_AT
	RoomBits.clickable(lbl, open_threshold)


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
	add_child(_thr_popup)
	_thr_popup.reset_size()
	_thr_popup.position = Vector2(roundf((size.x - _thr_popup.size.x) * 0.5), THR_POPUP_Y)


func close_threshold() -> void:
	if _thr_popup != null:
		_thr_popup.queue_free()
		_thr_popup = null
		_thr_panel = null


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


## Piec na mapie: `BURN A TROPHY · +0:15 · CAP` – piasek pierwszego Trofeum po limicie zabójstw (P-050 A, F9);
## nic do spalenia – liczba z danych.
func _furnace_line() -> String:
	var pv := TrophyBits.first_preview(TrophyBits.state())
	if TrophyBits.has_sand(pv):
		return tr("UI_FURNACE_SUB_FMT").format({"t": TrophyBits.sand_text(pv).trim_prefix("+")})
	return TextFmt.desc("UI_FURNACE_SUB_FMT", {"t": ["trophies.burn_sand_s", "mmss"]})
