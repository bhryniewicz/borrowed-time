# AlembicTabScreen – ekran ALEMBIKU (zakładka prawego panelu). 21.12.2026: przebudowany wg makiety A2 (wybór autora) –
# malowane tło autora z JEDNĄ kolbą (`alembic_room_bg`), pod nią lada z trzema przegrodami = komory (AlembicSlot: mały
# alembik – pod kłódką / pusty / z płynem rosnącym jak postęp / gotowy, świecący), w lewym górnym rogu sztandar
# ScreenBanner, w prawym górnym rząd tabliczek kryształów (AlembicStore). Prawy panel zostaje; warstwa PanelTabs (bez
# własnej CanvasLayer). Szans nie pokazuje nigdzie (autor 24.12.2026).
# Bez przycisków (autor 21.12.2026): klik w zamkniętą przegrodę z ceną otwiera, pusta i warząca nie reagują.
# Ocalonego wkłada się drukiem losu (SurvivorForms), nie tutaj. Wyjście: ikona zakładki w panelu albo Esc.
# Kolejność przegród: kocioł 0 – środek, 1 – lewa, 2 – prawa. Czas płynie (D237).
#
# Dane (tylko odczyt): `Run.snapshot().alembic` – `chambers[]` (zapasowo `cauldrons[]`), `tables`;
# `GameAPI.available_actions()` – `alembic_collect`, `alembic_distill`, `alembic_buy_cauldron` (enabled,
# why_disabled, cost, preview).
# Akcje tylko `GameAPI.decide`. Nic nie liczy.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`); co LIVE_S sam postęp warzących się komór.
# Klik w gotowe naczynie zamienia prawy panel w maszynę losującą (AlembicDistillFlow, autor 24.12.2026): przejście
# przez zieleń, kryształ, potem bierz albo destyluj dalej. W tym czasie widok naczynia stoi –
# inaczej zdradziłby wynik przed bębnem.
# Ruch: otwarcie komory (AlembicUnlock), wydobycie jak wygrana na automacie (AlembicWinFx – przy samym naczyniu, potem
# przelot do magazynu); „Ogranicz ruch” – bez nich.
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
const STORE_M := 24.0  # magazyn: odstęp od prawej krawędzi pola; górna krawędź na linii tkaniny sztandaru
const LIVE_S := 0.25
const SND_BUBBLE := "alembic_bubble_loop"  # bulgot w tle – cały czas na tym ekranie (głośność, wyciszenie: audio.json)

static var _cloth_top := -1.0

var _field: Control
var _stage: Control  # scena przesuwana przy wstrząsie
var _store: AlembicStore
var _banner: ScreenBanner
var _wins: Dictionary = {}  # kocioł → AlembicWinFx w toku
var _slots: Array[AlembicSlot] = []
var _geo: Dictionary = {}
var _al: Dictionary = {}
var _acts: Array = []
var _chambers: Array = []  # znormalizowane: {idx, state, progress, eta_s}
var _live_t := 0.0
var _dirty := false
var _unlock: AlembicUnlock = null
var _flow: AlembicDistillFlow = null
var _flow_idx := -1
var _tapes := ReelBonusFrames.new()  # taśmy przemiany panelu – wczytywane w tle, gdy naczynie jest gotowe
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
	_store = AlembicStore.new()
	_field.add_child(_store)
	_banner = ScreenBanner.attach(_field, "SCREEN_TITLE_ALEMBIC")
	TabBits.watch(_on_event)
	EventBus.menu_closed.connect(_on_menu_closed)  # menu gasi bulgot (audio.json → loop_triggers), powrót go włącza
	AudioHub.set_loop(SND_BUBBLE, true)
	refresh()


func _exit_tree() -> void:
	AudioHub.set_loop(SND_BUBBLE, false)


func _on_menu_closed(_p: Dictionary) -> void:
	if not is_queued_for_deletion():
		AudioHub.set_loop(SND_BUBBLE, true)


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
				if not _held(int(ch["idx"])):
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
			"result": str(c.get("result", "")),
			"progress": float(c.get("progress", 0.0)), "eta_s": float(c.get("eta_s", c.get("left_s", 0.0)))})
	while _chambers.size() < CHAMBERS:
		_chambers.append({"idx": _chambers.size(), "state": "locked", "result": "", "progress": 0.0, "eta_s": 0.0})
	if _chambers.size() > CHAMBERS:
		_chambers.resize(CHAMBERS)


func _collect_action(idx: int) -> Dictionary:
	for a: Dictionary in _acts:
		if a.get("id") == &"alembic_collect":
			var p: Dictionary = a.get("params", {})
			if int(p.get("chamber", p.get("cauldron", -1))) == idx:
				return a
	return {}


func _can_distill(idx: int) -> bool:
	return _acts.any(func(a: Dictionary) -> bool: return a.get("id") == &"alembic_distill" \
			and int((a.get("params", {}) as Dictionary).get("cauldron", -1)) == idx and bool(a.get("enabled", false)))


## Naczynie w trakcie wydobycia albo destylacji – jego widok prowadzi pokaz.
func _held(idx: int) -> bool:
	return _wins.has(idx) or _flow_idx == idx


func _buy_action() -> Dictionary:
	return SurvivorBits.find(_acts, ["alembic_buy_cauldron"])


func refresh() -> void:
	if not Run.is_alive or _store == null:
		return
	_read()
	_fill_store()
	if _chambers.any(func(ch: Dictionary) -> bool: return ch["state"] == "ready"):
		_tapes.request(AlembicDistillPanel.TAPES)
	for ch: Dictionary in _chambers:
		# w trakcie otwierania przegrody widok zmienia dopiero koniec animacji; w trakcie wydobycia – samo wydobycie
		if _unlock == null and not _held(int(ch["idx"])):
			_fill_slot(ch)


# --- widok ----------------------------------------------------------------------------------------------------------

## Magazyn: wszystkie kryształy gry i ile gracz ma – najpierw w kolejności tabel Alembiku, potem reszta z danych.
func _fill_store() -> void:
	var results: Array[String] = []
	for table: Dictionary in (_al.get("tables", {}) as Dictionary).values():
		for res: Variant in table:
			_add_crystal(results, str(res))
	for d: Resource in DB.all(&"crystals"):
		_add_crystal(results, str(d.get(&"id")))
	var counts := {}
	for key in results:
		counts[key] = Run.crystal_count(StringName(key))
	_store.fill(results, counts)
	_store.position = Vector2(_field.size.x - STORE_M - _store.size.x, _banner.position.y + cloth_top()).round()


## Górna krawędź widocznej tkaniny sztandaru (px ekranu od jego pozycji; grafika ma nad nią przezroczysty zapas).
static func cloth_top() -> float:
	if _cloth_top < 0.0:
		_cloth_top = 0.0
		if UiAssets.has(ScreenBanner.ID_MID):
			var img := UiAssets.texture(ScreenBanner.ID_MID).get_image()
			if img != null and not img.is_empty():
				_cloth_top = roundf(img.get_used_rect().position.y * ScreenBanner.SCALE)
	return _cloth_top


func _add_crystal(to: Array[String], id: String) -> void:
	if DB.crystal(StringName(id)) != null and not to.has(id):
		to.append(id)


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
	if _unlock != null or _flow != null:
		return
	for ch: Dictionary in _chambers:
		if int(ch["idx"]) == idx:
			match str(ch["state"]):
				"locked":
					_buy(idx)
				"ready":
					if _can_distill(idx):
						_distill(idx)
					else:  # kryształ bez przejścia – nie ma w co grać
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


## Maszyna losująca (AlembicDistillFlow).
func _distill(idx: int) -> void:
	if _flow != null or _wins.has(idx):
		return
	_flow_idx = idx
	_flow = AlembicDistillFlow.new()
	_flow.setup(_slots[idx], _store, _store.keys(), _field.get_global_rect().end.x, _tapes)
	add_child(_flow)
	_flow.emptied.connect(func() -> void:
		_flow_idx = -1
		refresh())
	_flow.finished.connect(func(_result: String) -> void:
		_flow.queue_free()
		_flow = null
		_flow_idx = -1
		refresh())
	_flow.run()


## Wydobycie: pokaz przy naczyniu; decyzja pada w chwili trafienia (AlembicWinFx woła `_take`), żeby liczniki panelu
## nie zdradziły wyniku wcześniej. Zamknięcie ekranu w napięciu nic nie traci – naczynie zostaje gotowe.
func _collect(idx: int) -> void:
	if _wins.has(idx) or not bool(_collect_action(idx).get("enabled", false)):
		return
	var res := ""
	for ch: Dictionary in _chambers:
		if int(ch["idx"]) == idx:
			res = str(ch["result"])
	var fx := AlembicWinFx.new()
	fx.setup(_slots[idx], _store, res, _take.bind(idx))
	_wins[idx] = fx
	fx.finished.connect(func() -> void:
		fx.queue_free()
		_wins.erase(idx)
		refresh())
	_field.add_child(fx)


## Odbiór w kotle `idx`; zwraca ile dostał gracz (kryształów albo Dusz ze starego zapisu), -1 – nie udało się.
func _take(idx: int) -> int:
	var a := _collect_action(idx)
	if a.is_empty():
		return -1
	var r := GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
	if not bool(r.get("ok", false)):
		return -1
	_read()
	for ch: Dictionary in _chambers:
		if int(ch["idx"]) == idx:
			_fill_slot(ch)
	var res: Dictionary = r["result"] if r.get("result") is Dictionary else {}
	return int(res.get("amount", 1)) if str(res.get("crystal", "")) != "" else int(res.get("souls", 0))


## Ikona wyniku: kryształ `icon_crystal_<id>`, Dusze – `icon_soul`.
static func result_icon(res: String) -> StringName:
	if res == "" or res.begins_with("souls"):
		return &"icon_soul"
	return StringName("icon_crystal_%s" % res)
