# AlembicTabScreen – ekran ALEMBIKU (zakładka prawego panelu). 21.12.2026: przebudowany wg makiety A2 (wybór autora) –
# malowane tło autora z JEDNĄ kolbą (`alembic_room_bg`), pod nią lada z trzema przegrodami = komory (AlembicSlot: mały
# alembik – pod kłódką / pusty / z płynem rosnącym jak postęp / gotowy, świecący), w lewym górnym rogu sztandar
# ScreenBanner, w prawym górnym mały druk UNDEVIL INC. (AlembicList) z szansami wyników (22.12.2026). Prawy panel
# zostaje; warstwa PanelTabs (bez własnej CanvasLayer).
# Bez przycisków (autor 21.12.2026): klik w gotową przegrodę zbiera, w zamkniętą z ceną – otwiera, pusta i warząca nie
# reagują. Ocalonego wkłada się drukiem losu (SurvivorForms), nie tutaj. Wyjście: ikona zakładki w panelu albo Esc.
# Kolejność przegród: kocioł 0 – środek, 1 – lewa, 2 – prawa. Czas płynie (D237).
#
# Dane (tylko odczyt): `Run.snapshot().alembic` – `chambers[]` (zapasowo `cauldrons[]`), `tables`;
# `GameAPI.available_actions()` – `alembic_collect`, `alembic_buy_cauldron` (enabled, why_disabled, cost, preview).
# Akcje tylko `GameAPI.decide`. Nic nie liczy.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`); co LIVE_S sam postęp warzących się komór.
# Ruch: otwarcie komory (AlembicUnlock), rozbłysk po zebraniu, wylot łupu; „Ogranicz ruch” – bez nich.
# API (kontrakt zakładki PanelTabs): `setup(args)` (przed add_child), sygnały `close_requested` (Esc / `close()` –
# zwalnia host), `tab_requested`.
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
const LIST_M := 24.0  # druk szans: odstęp od prawego górnego rogu pola
const LIVE_S := 0.25
const GAIN_S := 2.0  # napis łupu nad komorą
const GAIN_FADE := 0.25  # końcówka, w której gaśnie (ułamek GAIN_S)
const GAIN_RISE := 56.0

var _field: Control
var _stage: Control  # scena przesuwana przy wstrząsie
var _list: AlembicList
var _slots: Array[AlembicSlot] = []
var _geo: Dictionary = {}
var _al: Dictionary = {}
var _acts: Array = []
var _chambers: Array = []  # znormalizowane: {idx, state, progress, eta_s}
var _live_t := 0.0
var _dirty := false
var _unlock: AlembicUnlock = null
var _shake := 0.0
var _shake_t := 0.0


func setup(_args: Dictionary) -> void:
	pass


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
	bg.position.x = float(_geo["bg_x"])  # ilustracja szersza od pola: lada na osi, nadmiar poza kadrem
	_stage.add_child(bg)
	for i in CHAMBERS:
		var slot := AlembicSlot.new()
		slot.setup(i, (_geo["slots"] as Array)[SLOT_OF[i]])
		slot.pressed.connect(_on_chamber)
		_stage.add_child(slot)
		_slots.append(slot)
	_list = AlembicList.new()
	_field.add_child(_list)
	ScreenBanner.attach(_field, "SCREEN_TITLE_ALEMBIC")
	TabBits.watch(_on_event)
	refresh()


## Prośba o zamknięcie (Esc) – zwalnia host (PanelTabs).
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
		# sam postęp i `m:ss` (zmiana stanu przychodzi zdarzeniem)
		if _chambers.any(func(ch: Dictionary) -> bool: return ch["state"] == "brewing"):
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

## Postęp komór ze snapshotu (licznik warzenia) – bez akcji.
func _read_chambers_live() -> void:
	if not Run.is_alive:
		return
	_al = Run.snapshot().get("alembic", {})
	_read_chambers()


func _read() -> void:
	_al = Run.snapshot().get("alembic", {}) if Run.is_alive else {}
	_acts = GameAPI.available_actions() if Run.is_alive else []
	_read_chambers()


## Komory: `alembic.chambers[]` (nowy kontrakt) albo `alembic.cauldrons[]`; brakujące do 3 – zamknięte.
func _read_chambers() -> void:
	_chambers.clear()
	var src: Array = _al.get("chambers", _al.get("cauldrons", []))
	for i in src.size():
		var c: Dictionary = src[i] if src[i] is Dictionary else {}
		var st := str(c.get("state", "empty"))
		if st == "working":
			st = "brewing"
		_chambers.append({"idx": int(c.get("idx", c.get("index", i))), "state": st,
			"progress": float(c.get("progress", 0.0)), "eta_s": float(c.get("eta_s", c.get("left_s", 0.0)))})
	while _chambers.size() < CHAMBERS:
		_chambers.append({"idx": _chambers.size(), "state": "locked", "progress": 0.0, "eta_s": 0.0})
	if _chambers.size() > CHAMBERS:
		_chambers.resize(CHAMBERS)


func _collect_action(idx: int) -> Dictionary:
	for a: Dictionary in _acts:
		if a.get("id") == &"alembic_collect":
			var p: Dictionary = a.get("params", {})
			if int(p.get("chamber", p.get("cauldron", -1))) == idx:
				return a
	return {}


func _buy_action() -> Dictionary:
	return SurvivorBits.find(_acts, ["alembic_buy_cauldron"])


func refresh() -> void:
	if not Run.is_alive or _list == null:
		return
	_read()
	_list.fill((_al.get("tables", {}) as Dictionary).get("common", {}))
	_list.position = Vector2(_field.size.x - LIST_M - _list.size.x, LIST_M)
	for ch: Dictionary in _chambers:
		if _unlock == null:  # w trakcie otwierania przegrody widok zmienia dopiero koniec animacji
			_fill_slot(ch)


# --- widok ----------------------------------------------------------------------------------------------------------

## Przegroda: czy klik coś robi, dymek z ceną – wg stanu i akcji.
func _fill_slot(ch: Dictionary) -> void:
	var idx := int(ch["idx"])
	var act := {"on": false, "tip": ""}
	match str(ch["state"]):
		"locked":
			var buy := _buy_action()
			if int((buy.get("preview", {}) as Dictionary).get("next", 0)) - 1 != idx:
				act["tip"] = tr("UI_ALEMBIC_TAB_LOCKED_HINT")
			else:
				act["on"] = bool(buy.get("enabled", false))
				act["tip"] = tr("UI_ALEMBIC_TAB_UNLOCK") if act["on"] else SurvivorBits.why(buy)
				var souls := int((buy.get("cost", {}) as Dictionary).get("souls", 0))
				act["tip"] = "%d %s · %s" % [souls, tr(TextFmt.plural_key("UI_SOULS", souls)), act["tip"]]
		"ready":
			act["on"] = bool(_collect_action(idx).get("enabled", false))
			act["tip"] = tr("UI_ALEMBIC_TAB_COLLECT")
	_slots[idx].sync(ch, act)


# --- akcje ----------------------------------------------------------------------------------------------------------

## Klik w przegrodę – jedna akcja zależna od stanu.
func _on_chamber(idx: int) -> void:
	if _unlock != null:
		return
	for ch: Dictionary in _chambers:
		if int(ch["idx"]) == idx:
			match str(ch["state"]):
				"locked":
					_buy(idx)
				"ready":
					_collect(idx)
			return


func _buy(idx: int) -> void:
	var slot := _slots[idx]
	if not bool(SurvivorBits.decide(_buy_action()).get("ok", false)):
		return
	_unlock = AlembicUnlock.new()
	_unlock.setup(shake, slot, float(_geo["floor_y"]))
	_stage.add_child(_unlock)
	_unlock.finished.connect(func() -> void:
		_unlock.queue_free()
		_unlock = null
		refresh())
	_dirty = true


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
			var n := int(res.get("souls", 0))
			_gain(idx, "", "+%d %s" % [n, tr(TextFmt.plural_key("UI_SOULS", n))])
	refresh()


## Co dostaliśmy: ikona, ilość i nazwa wyskakują nad komorą całymi pikselami i gasną („Ogranicz ruch” – od razu na
## miejscu, znikają bez przejścia).
func _gain(idx: int, res: String, what: String) -> void:
	var box := UiBits.vbox(6)
	box.name = "Gain"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiAssets.boxed(result_icon(res), Vector2(96, 96))  # skala całkowita kryształów
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ic)
	var l := UiBits.label(what, &"LabelPlaque", Pal.BONE)
	l.uppercase = true
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	_stage.add_child(box)
	box.reset_size()
	var slot := _slots[idx]
	var calm := Settings.reduce_motion
	var to := (slot.position + Vector2((slot.size.x - box.size.x) * 0.5, -box.size.y - 16.0)).round()
	box.position = to
	var tw := box.create_tween()
	if calm:
		tw.tween_interval(GAIN_S)
	else:
		tw.tween_method(func(k: float) -> void:
			box.position.y = to.y + roundf(GAIN_RISE * pow(1.0 - minf(1.0, k * 4.0), 3.0))
			box.modulate.a = clampf((1.0 - k) / GAIN_FADE, 0.0, 1.0), 0.0, 1.0, GAIN_S)
	tw.tween_callback(box.queue_free)


## Ikona wyniku: kryształ `icon_crystal_<id>`, Dusze – `icon_soul`.
static func result_icon(res: String) -> StringName:
	if res == "" or res.begins_with("souls"):
		return &"icon_soul"
	return StringName("icon_crystal_%s" % res)
