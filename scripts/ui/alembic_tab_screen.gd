# AlembicTabScreen – ekran ALEMBIKU (zakładka prawego panelu). 21.12.2026: przebudowany wg makiety A2 (wybór autora) –
# malowane tło autora z JEDNĄ kolbą (`alembic_room_bg`), pod nią lada z trzema przegrodami = komory (AlembicSlot:
# drzwiczki z ceną / pusta / klatka z płomieniem i `m:ss` / gotowa), pod przegrodami kamienne przyciski OTWÓRZ, WŁÓŻ,
# ZBIERZ, w lewym górnym rogu sztandar ScreenBanner, w prawym górnym druk UNDEVIL INC. (AlembicList): szanse wyników,
# posiadane kryształy i czekający Ocaleni. Prawy panel zostaje; warstwa PanelTabs (bez własnej CanvasLayer).
# Kolejność przegród: kocioł 0 – środek, 1 – lewa, 2 – prawa. Czas płynie (D237).
#
# Dane (tylko odczyt): `Run.snapshot().alembic` – `chambers[]` + `candidates[]` (zapasowo `cauldrons[]` + akcje
# `survivor_alembic`); `GameAPI.available_actions()` – `alembic_insert` / `survivor_alembic`, `alembic_collect`,
# `alembic_buy_cauldron` (enabled, why_disabled, cost, preview). Akcje tylko `GameAPI.decide`. Nic nie liczy.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`); co LIVE_S sam postęp warzących się komór.
# Ruch: otwarcie komory (AlembicUnlock), rozbłysk po włożeniu / zebraniu, wylot łupu; „Ogranicz ruch” – bez nich.
# API (kontrakt zakładki PanelTabs): `setup(args)` (przed add_child), sygnały `close_requested` (WRÓĆ / Esc /
# `close()` – zwalnia host), `tab_requested`.
class_name AlembicTabScreen
extends Control

signal close_requested
@warning_ignore("unused_signal")
signal tab_requested(id: StringName, args: Dictionary)

const GEO_PATH := "res://assets/sprites/v3/alembic_room/alembic-room.json"
const CHAMBERS := 3
const ROMAN: Array[String] = ["I", "II", "III"]
## kocioł → indeks przegrody w alembic-room.json (slots: lewa, środek, prawa)
const SLOT_OF: Array[int] = [1, 0, 2]
const MARGIN := 24.0
const BACK_SIZE := Vector2(196, 81)
const LIVE_S := 0.25
const GAIN_S := 1.1
const GAIN_RISE := 90.0

var selected := ""  # klucz kandydata `survivor:id`

var _field: Control
var _stage: Control  # scena przesuwana przy wstrząsie
var _list: AlembicList
var _slots: Array[AlembicSlot] = []
var _geo: Dictionary = {}
var _al: Dictionary = {}
var _acts: Array = []
var _chambers: Array = []  # znormalizowane: {idx, state, occ, progress, eta_s, result, souls}
var _cands: Array = []  # znormalizowane: {key, kind, id, name, where, where_text, look, enabled, why, table, time_s}
var _live_t := 0.0
var _dirty := false
var _unlock: AlembicUnlock = null
var _shake := 0.0
var _shake_t := 0.0


func setup(args: Dictionary) -> void:
	selected = str(args.get("candidate", ""))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_geo = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
	_field = Control.new()
	_field.name = "Field"
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.clip_contents = true
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.offset_right = -float(SidePanelJ4.frame_width())
	add_child(_field)
	var under := ColorRect.new()  # pod tłem (aspect expand – pas poza grafiką)
	under.color = Pal.VOID
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(under)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_stage)
	var bg := UiAssets.sprite(&"alembic_room_bg")
	bg.name = "Background"
	_stage.add_child(bg)
	for i in CHAMBERS:
		var slot := AlembicSlot.new()
		slot.setup(i, (_geo["slots"] as Array)[SLOT_OF[i]])
		slot.pressed.connect(_on_chamber)
		_stage.add_child(slot)
		_slots.append(slot)
	_list = AlembicList.new()
	_list.picked.connect(_select)
	_field.add_child(_list)
	var back := SlimStoneButton.make_slim(tr("UI_BACK"), BACK_SIZE)
	back.name = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(MARGIN, AlembicSlot.BTN_Y)
	back.pressed.connect(close)
	_field.add_child(back)
	ScreenBanner.attach(_field, "SCREEN_TITLE_ALEMBIC")
	TabBits.watch(_on_event)
	refresh()


## Prośba o zamknięcie (WRÓĆ / Esc) – zwalnia host (PanelTabs).
func close() -> void:
	close_requested.emit()


func _on_event(_p: Dictionary) -> void:
	_dirty = true


func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if _dirty:
		_dirty = false
		refresh()
	_live_t -= delta
	if _live_t <= 0.0:
		_live_t = LIVE_S
		if _brewing() > 0:  # sam postęp i `m:ss` (zmiana stanu przychodzi zdarzeniem)
			_read_chambers_live()
			for ch: Dictionary in _chambers:
				_slots[int(ch["idx"])].live(ch)
	if _shake > 0.0:  # wstrząs: scena całymi pikselami, wygasa
		_shake_t += delta
		var a := _shake * exp(-_shake_t * 14.0)
		if a < 0.5:
			_shake = 0.0
			a = 0.0
		_stage.position = Vector2(roundf(sin(_shake_t * 91.0) * a), roundf(cos(_shake_t * 73.0) * a * 0.7))


func shake(px: float) -> void:
	if not Settings.reduce_motion:
		_shake = px
		_shake_t = 0.0


# --- dane -----------------------------------------------------------------------------------------------------------

## Postęp komór ze snapshotu (pasek warzenia) – bez akcji i kandydatów.
func _read_chambers_live() -> void:
	if not Run.is_alive:
		return
	_al = Run.snapshot().get("alembic", {})
	_read_chambers()


func _read() -> void:
	var snap := Run.snapshot() if Run.is_alive else {}
	_al = snap.get("alembic", {})
	_acts = GameAPI.available_actions() if Run.is_alive else []
	_read_chambers()
	_read_candidates(snap)


## Komory: `alembic.chambers[]` (nowy kontrakt) albo `alembic.cauldrons[]`; brakujące do 3 – zamknięte.
func _read_chambers() -> void:
	_chambers.clear()
	var src: Array = _al.get("chambers", _al.get("cauldrons", []))
	for i in src.size():
		var c: Dictionary = src[i] if src[i] is Dictionary else {}
		var st := str(c.get("state", "empty"))
		if st == "working":
			st = "brewing"
		var occ: Variant = c.get("occupant", c.get("survivor", {}))
		var yp: Variant = c.get("yield_preview", null)
		var res := str(c.get("result", ""))
		var souls := 0
		if yp is Dictionary:
			res = str((yp as Dictionary).get("result", res))
			if res.begins_with("souls"):
				souls = int((yp as Dictionary).get("souls_x3", (yp as Dictionary).get("souls", 0)))
		elif yp is String and st == "ready":
			res = str(yp)
		_chambers.append({"idx": int(c.get("idx", c.get("index", i))), "state": st,
			"occ": occ if occ is Dictionary else {}, "progress": float(c.get("progress", 0.0)),
			"eta_s": float(c.get("eta_s", c.get("left_s", 0.0))), "result": res, "souls": souls})
	while _chambers.size() < CHAMBERS:
		_chambers.append({"idx": _chambers.size(), "state": "locked", "occ": {}, "progress": 0.0, "eta_s": 0.0,
			"result": "", "souls": 0})
	if _chambers.size() > CHAMBERS:
		_chambers.resize(CHAMBERS)


## Kandydaci – tylko Ocaleni: `alembic.candidates[]` albo akcje `survivor_alembic`; portret z wpisu Ocalonego
## (`survivors.cards/threshold`).
func _read_candidates(snap: Dictionary) -> void:
	_cands.clear()
	var looks := {}
	var sv: Dictionary = snap.get("survivors", {})
	for s: Variant in (sv.get("cards", []) as Array) + (sv.get("threshold", []) as Array):
		if s is Dictionary:
			looks[str((s as Dictionary).get("id", ""))] = s
	if _al.has("candidates"):
		for c: Dictionary in _al.get("candidates", []):
			if str(c.get("kind", "survivor")) != "survivor":
				continue
			var id_s := str(c.get("id", ""))
			_add_cand(c.get("id", -1), str(c.get("name", "")), str(c.get("where", "")), looks.get(id_s, {}))
	else:
		for a: Dictionary in _acts:
			if a.get("id") != &"survivor_alembic":
				continue
			var pv: Dictionary = a.get("preview", {})
			var s: Dictionary = pv.get("survivor", {})
			_add_cand(s.get("id", -1), "", str(pv.get("where", s.get("state", ""))), s)


func _add_cand(id: Variant, name_s: String, where: String, look: Dictionary) -> void:
	var c := {"key": "survivor:%s" % str(id), "kind": "survivor", "id": id, "where": where,
		"where_text": _where_text(where), "look": look}
	c["name"] = tr(name_s) if name_s != "" else (SurvivorBits.kind_text(look) if not look.is_empty()
		else tr("UI_ALEMBIC_TAB_KIND_SURVIVOR"))
	var any := {}
	for ch: Dictionary in _chambers:
		if ch["state"] == "empty":
			var a := _insert_action(int(ch["idx"]), c)
			if not a.is_empty() and (any.is_empty() or (bool(a.get("enabled", false))
					and not bool(any.get("enabled", false)))):
				any = a
	if any.is_empty():
		any = _insert_action(-1, c)
	c["enabled"] = bool(any.get("enabled", false))
	c["why"] = SurvivorBits.why(any) if not any.is_empty() and not bool(any.get("enabled", false)) else ""
	var pv: Dictionary = any.get("preview", {})
	c["table"] = pv.get("table", (_al.get("tables", {}) as Dictionary).get(str(look.get("kind", "common")), {}))
	c["time_s"] = float(pv.get("time_s", _al.get("time_s", 0.0)))
	_cands.append(c)


## Akcja włożenia Ocalonego `c` do komory `ch` (-1 – dowolna): `alembic_insert` (z komorą w params albo bez),
## zapasowo `survivor_alembic` (komorę wybiera system – pierwsza wolna).
func _insert_action(ch: int, c: Dictionary) -> Dictionary:
	var loose := {}
	for a: Dictionary in _acts:
		if a.get("id") != &"alembic_insert":
			continue
		var p: Dictionary = a.get("params", {})
		if str(p.get("id", p.get("survivor", ""))) != str(c["id"]):
			continue
		var pc := int(p.get("chamber", p.get("cauldron", -2)))
		if pc == ch or (ch < 0 and loose.is_empty()):
			return a
		if pc == -2:
			loose = a
	if not loose.is_empty():
		return loose
	return SurvivorBits.find(_acts, ["survivor_alembic"], {"survivor": c["id"]})


func _collect_action(idx: int) -> Dictionary:
	for a: Dictionary in _acts:
		if a.get("id") == &"alembic_collect":
			var p: Dictionary = a.get("params", {})
			if int(p.get("chamber", p.get("cauldron", -1))) == idx:
				return a
	return {}


func _buy_action() -> Dictionary:
	return SurvivorBits.find(_acts, ["alembic_buy_cauldron"])


func _cand() -> Dictionary:
	for c: Dictionary in _cands:
		if c["key"] == selected:
			return c
	return {}


func _brewing() -> int:
	var n := 0
	for ch: Dictionary in _chambers:
		if ch["state"] == "brewing" or ch["state"] == "ready":
			n += 1
	return n


func refresh() -> void:
	if not Run.is_alive or _list == null:
		return
	_read()
	if _cand().is_empty():
		selected = ""
		for c: Dictionary in _cands:  # domyślnie pierwszy, którego da się włożyć
			if bool(c["enabled"]):
				selected = c["key"]
				break
		if selected == "" and not _cands.is_empty():
			selected = _cands[0]["key"]
	_fill_list()
	for ch: Dictionary in _chambers:
		if _unlock == null:  # w trakcie otwierania przegrody widok zmienia dopiero koniec animacji
			_fill_slot(ch)


# --- widok ----------------------------------------------------------------------------------------------------------

func _fill_list() -> void:
	var c := _cand()
	var table: Dictionary = c.get("table", (_al.get("tables", {}) as Dictionary).get("common", {}))
	_list.fill(table, _owned(table), _cands, selected,
		tr("UI_ALEMBIC_TAB_BREWS_FMT").format({"t": SurvivorBits.mmss(float(c.get("time_s", _al.get("time_s", 0.0))))}),
		tr("UI_ALEMBIC_TAB_BREWING_FMT").format({"n": _brewing(), "max": CHAMBERS}))
	_list.position = Vector2(_field.size.x - MARGIN - _list.size.x, MARGIN)


## Posiadane kryształy dla wyników tabeli (`Run.crystals`); Dusze są w prawym panelu.
func _owned(table: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in table:
		if not str(k).begins_with("souls"):
			out[str(k)] = int(Run.crystals.get(StringName(str(k)), Run.crystals.get(str(k), 0)))
	return out


## Przegroda: przycisk (OTWÓRZ / WŁÓŻ / ZBIERZ), cena i podpis wg stanu i akcji.
func _fill_slot(ch: Dictionary) -> void:
	var idx := int(ch["idx"])
	var button := {}
	var price := {}
	var under := ""
	match str(ch["state"]):
		"locked":
			var buy := _buy_action()
			var is_next := int((buy.get("preview", {}) as Dictionary).get("next", 0)) - 1 == idx
			var ok := is_next and bool(buy.get("enabled", false))
			button = {"name": "Unlock_%d" % idx, "enabled": ok, "tip": "" if is_next else tr("UI_ALEMBIC_TAB_LOCKED_HINT"),
				"text": tr("UI_ALEMBIC_TAB_UNLOCK") if ok else
				(SurvivorBits.why(buy) if is_next else tr("UI_ALEMBIC_TAB_STATE_LOCKED"))}
			if is_next:
				price = {"souls": int((buy.get("cost", {}) as Dictionary).get("souls", 0)), "ok": ok}
		"empty":
			var c := _cand()
			if not c.is_empty():
				var a := _insert_action(idx, c)
				var can := bool(a.get("enabled", false))
				button = {"name": "PutIn_%d" % idx, "enabled": can, "tip": str(c["name"]),
					"text": tr("UI_ALEMBIC_TAB_PUT_IN") if can else SurvivorBits.why(a)}
		"brewing":
			under = _occ_name(ch["occ"])
		"ready":
			button = {"name": "Collect_%d" % idx, "text": tr("UI_ALEMBIC_TAB_COLLECT"), "primary": true,
				"enabled": bool(_collect_action(idx).get("enabled", false)),
				"tip": SurvivorBits.result_text(str(ch["result"])) if str(ch["result"]) != "" else ""}
	_slots[idx].sync(ch, button, price, under)


# --- akcje ----------------------------------------------------------------------------------------------------------

func _select(key: String) -> void:
	if selected != key:
		selected = key
		AudioHub.play("ui_click")
		_dirty = true


## Przycisk pod przegrodą albo klik w samą przegrodę – jedna akcja zależna od stanu.
func _on_chamber(idx: int) -> void:
	if _unlock != null:
		return
	for ch: Dictionary in _chambers:
		if int(ch["idx"]) == idx:
			match str(ch["state"]):
				"locked":
					_buy(idx)
				"empty":
					_insert(idx)
				"ready":
					_collect(idx)
			return


func _buy(idx: int) -> void:
	var slot := _slots[idx]
	if not bool(SurvivorBits.decide(_buy_action()).get("ok", false)):
		return
	var geo: Dictionary = (_geo["slots"] as Array)[SLOT_OF[idx]]
	_unlock = AlembicUnlock.new()
	_unlock.setup(shake, geo, float(_geo["bg_scale"]), float(_geo["floor_y"]))
	_unlock.plaque = slot.take_price()
	_stage.add_child(_unlock)
	_unlock.finished.connect(func() -> void:
		_unlock.queue_free()
		_unlock = null
		refresh())
	_dirty = true


func _insert(idx: int) -> void:
	var c := _cand()
	if c.is_empty():
		return
	var a := _insert_action(idx, c)
	if not bool(a.get("enabled", false)):
		return
	var r := GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
	if bool(r.get("ok", false)):
		AudioHub.play("ui_click")
		var res: Variant = r.get("result", null)
		var at := idx
		if res is Dictionary and (res as Dictionary).has("cauldron"):  # survivor_alembic – kocioł wybrał system
			at = int((res as Dictionary)["cauldron"])
		_slots[at].burst()
	refresh()


func _collect(idx: int) -> void:
	var a := _collect_action(idx)
	if not bool(a.get("enabled", false)):
		return
	var r := GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
	if bool(r.get("ok", false)):
		AudioHub.play("ui_click")
		_slots[idx].burst()
		var res: Dictionary = r.get("result", {}) if r.get("result", null) is Dictionary else {}
		if str(res.get("crystal", "")) != "":
			_gain(idx, str(res["crystal"]), "+1 %s" % SurvivorBits.result_text(str(res["crystal"])))
		else:
			_gain(idx, "", "+%d %s" % [int(res.get("souls", 0)), tr("UI_SOULS")])
	refresh()


## Łup wylatuje z przegrody: ikona i liczba unoszą się całymi pikselami i gasną („Ogranicz ruch” – stoją i gasną).
func _gain(idx: int, res: String, what: String) -> void:
	var box := UiBits.vbox(4)
	box.name = "Gain"
	var ic := UiAssets.boxed(result_icon(res), Vector2(64, 64))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ic)
	var l := UiBits.label(what, &"LabelPlaque", Pal.BONE)
	l.uppercase = true
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	_stage.add_child(box)
	box.reset_size()
	var slot := _slots[idx]
	var at := (slot.position + Vector2((slot.size.x - box.size.x) * 0.5, -36.0)).round()
	box.position = at
	var tw := box.create_tween()
	tw.tween_method(func(k: float) -> void:
		if not Settings.reduce_motion:
			box.position.y = at.y - roundf(GAIN_RISE * (1.0 - pow(1.0 - k, 2.0)))
		box.modulate.a = clampf((1.0 - k) * 3.0, 0.0, 1.0), 0.0, 1.0, GAIN_S)
	tw.tween_callback(box.queue_free)


# --- teksty ---------------------------------------------------------------------------------------------------------

func _where_text(where: String) -> String:
	var key := "UI_ALEMBIC_TAB_WHERE_%s" % where.to_upper()
	var t := tr(key)
	return where.to_upper() if t == key else t


func _occ_name(occ: Dictionary) -> String:
	if occ.has("name"):
		return tr(str(occ["name"]))
	return SurvivorBits.kind_text(occ) if not occ.is_empty() else tr("UI_ALEMBIC_TAB_KIND_SURVIVOR")


## Ikona wyniku: kryształ `icon_crystal_<id>`, Dusze – `icon_soul`.
static func result_icon(res: String) -> StringName:
	if res == "" or res.begins_with("souls"):
		return &"icon_soul"
	return StringName("icon_crystal_%s" % res)
