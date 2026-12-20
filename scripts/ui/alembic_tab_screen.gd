# AlembicTabScreen – zakładka ALEMBIK prawego panelu (17.12.2026, prośba autora: „3 powinien być alembik… żeby były
# 3 komory”, „przerób go jak resztę apki”; Potępionych gracz NIE wkłada – tylko Ocaleni). Zastępuje zaślepkę
# WKRÓTCE (SoonScreen zostaje w repo nieużywany). Wzór układu i stylu: MachinesScreen (górny pasek, TabBackdrop,
# półki z przedmiotami pierwszego planu, wybrany na postumencie, karta-pergamin z podglądem i przyciskiem). Pole gry
# (x 0 … 1920 − SidePanelJ4.frame_width(); prawy panel zostaje) na warstwie PanelTabs (bez własnej CanvasLayer).
# Czas płynie (D237).
#
# Układ (px ekranu 1920×1080, pole ≈ 1507):
# - tło: TabBackdrop `alembic` (Piwnica w zbliżeniu, bordowy żar kotłów, gęsta mgła);
# - górny pasek TabTopBar 84 (`void-2`, krawędź `ink`): ‹ BACK, ALEMBIC, `n/3 BREWING · ABOUT m:ss`, Dusze,
#   4 kryształy, piasek;
# - lewa kolumna (x 24…824): tabliczka KOMORY + trzy alembiki (ilustracje `alembic_idle` / `alembic_work` /
#   `alembic_locked`) na wspólnej kamiennej półce, pod każdym szyld UI (pusta / warzy się: kto, pasek, `m:ss LEFT` /
#   gotowa: wynik + ZBIERZ / zamknięta: OTWÓRZ za Dusze); kod dokłada żar pod kotłem, bąble w bańce, opary
#   i ikonę wyniku nad gotową komorą (ruch skokowy 6 kl./s; „Ogranicz ruch” – stoi);
# - lewa kolumna niżej: tabliczka KOGO WŁOŻYĆ + Ocaleni (karta przy Maszynie / Próg) jak eksponaty na półkach;
# - prawa kolumna (x 852…): wybrany Ocalony ×5 na postumencie w plamie światła i karta-pergamin (`schem_parchment`):
#   nazwa, linia (rodzaj · gdzie · wycena · czas), CO WYJDZIE – tabela wyników z % liczbami (F9), przycisk
#   WŁÓŻ DO KOMORY n albo powód blokady.
#
# Dane (tylko odczyt): `Run.snapshot().alembic` – `chambers[]` + `candidates[]` (kontrakt Mechanika 17.12) albo
# `cauldrons[]` (+ kandydaci z akcji `survivor_alembic`); `GameAPI.available_actions()` – `alembic_insert` /
# `survivor_alembic`, `alembic_collect`, `alembic_buy_cauldron` (enabled, why_disabled, cost, preview). Akcje tylko
# `GameAPI.decide`. Nic nie liczy.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS` – Alembik, Ocaleni, waluty…); rzadki zegar LIVE_S tylko pasek
# i czas warzących się komór (czas płynie), bez przebudowy.
# API (kontrakt zakładki PanelTabs): `setup(args)` (przed add_child), sygnały `close_requested` (‹ BACK / Esc /
# `close()` – zwalnia host), `tab_requested`.
class_name AlembicTabScreen
extends Control

signal close_requested
@warning_ignore("unused_signal")
signal tab_requested(id: StringName, args: Dictionary)

const CHAMBERS := 3
const ROMAN: Array[String] = ["I", "II", "III"]
const TOP_H := TabTopBar.H
const MARGIN := 24
const LEFT := Rect2(24, 104, 800, 0)
const STILL := 250.0  # alembik na półce (plik 480 px)
const STILL_FILE := 480.0
const FEET_Y := 404  # stopy alembików
const COL_W := 266.0
const PLATE_Y := 450  # szyldy komór
const PLATE_H := 156
const PLATE_BTN := 212.0  # przycisk w szyldzie komory (wnętrze 250 − ramki − marginesy)
const WHO_Y := 626  # tabliczka KOGO WŁOŻYĆ
const CAND_FEET0 := 800
const CAND_ROW := 196
const CAND_COLS := 5
const CAND_W := 160.0
const PLINTH_H := 34
const DETAIL_X := 852
const STAGE_FEET_Y := 392
const STAGE_SCALE := 6
const CARD_Y := 432
const CARD_PAD := Vector4(44, 34, 44, 30)
const LIVE_S := 0.5
const FLASH_S := 2.5
const FX_FPS := 6.0
## Punkty ilustracji alembiku (px pliku 480×480): środek bańki, jej promień, palenisko, ujście chłodnicy.
const BULB := Vector2(182, 88)
const BULB_R := 56.0
const FIRE := Vector2(182, 345)
const SPOUT := Vector2(395, 330)

var selected := ""  # klucz kandydata `survivor:id`
var target := -1  # wskazana pusta komora

var _field: Control
var _bd: TabBackdrop
var _ui: Control
var _fx: _Fx
var _glow: _Glow
var _marks: _Marks
var _bar: TabTopBar
var _card: Control
var _card_body: VBoxContainer
var _al: Dictionary = {}
var _acts: Array = []
var _chambers: Array = []  # znormalizowane: {idx, state, occ, progress, eta_s, result, souls}
var _cands: Array = []  # znormalizowane: {key, kind, id, name, where, look, enabled, why, table, time_s}
var _hits: Dictionary = {}  # "ch:n" / "cand:key" → Rect2
var _live: Dictionary = {}  # idx → [ColorRect fill, Label]
var _sig := ""
var _live_t := 0.0
var _dirty := false
var _hover := ""
var _flash: Dictionary = {}  # idx → [tekst, czas]
var _t := 0.0


func setup(args: Dictionary) -> void:
	selected = str(args.get("candidate", ""))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field = Control.new()
	_field.name = "Field"
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.offset_right = -float(SidePanelJ4.frame_width())
	add_child(_field)
	_bd = TabBackdrop.make(&"alembic")
	_field.add_child(_bd)
	_fx = _Fx.new(self)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_fx)
	_ui = Control.new()
	_ui.name = "UI"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_ui)
	_marks = _Marks.new(self)
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_marks)
	_card = _make_card()
	_field.add_child(_card)
	_bar = TabTopBar.new()
	_bar.back_pressed.connect(close)
	_field.add_child(_bar)
	TabBits.watch(_on_event)
	refresh.call_deferred()


## Prośba o zamknięcie (‹ BACK / Esc) – zwalnia host (PanelTabs).
func close() -> void:
	close_requested.emit()


func _on_event(_p: Dictionary) -> void:
	_dirty = true


func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	_t += delta
	for k: Variant in _flash.keys():
		var f: Array = _flash[k]
		f[1] = float(f[1]) - delta
		if float(f[1]) <= 0.0:
			_flash.erase(k)
			_sig = ""
			_dirty = true
	if _dirty:
		_dirty = false
		refresh()
	_live_t -= delta
	if _live_t <= 0.0:
		_live_t = LIVE_S
		if _brewing() > 0:  # płynie czas warzenia – sam pasek i `m:ss LEFT` (zmiana stanu przychodzi zdarzeniem)
			_read_chambers_live()
			_tick_live()


## Postęp komór ze snapshotu (pasek warzenia) – bez akcji i kandydatów.
func _read_chambers_live() -> void:
	if not Run.is_alive:
		return
	_al = Run.snapshot().get("alembic", {})
	_read_chambers()


# --- dane -----------------------------------------------------------------------------------------------------------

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
	var c := {"key": "survivor:%s" % str(id), "kind": "survivor", "id": id, "where": where, "look": look}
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


## Docelowa komora: wskazana pusta, inaczej pierwsza pusta (-1 – brak).
func _target() -> int:
	for ch: Dictionary in _chambers:
		if ch["state"] == "empty" and int(ch["idx"]) == target:
			return target
	for ch: Dictionary in _chambers:
		if ch["state"] == "empty":
			return int(ch["idx"])
	return -1


func refresh() -> void:
	if not Run.is_alive or _bd == null:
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
	var sig := "%s|%d|%s|%s|%s|%s|%d|%s|%s|%s" % [selected, target,
		str(_chambers.map(func(c: Dictionary) -> String:
			return "%s:%s:%s" % [c["state"], str((c["occ"] as Dictionary).get("id", "")), c["result"]])),
		str(_cands.map(func(c: Dictionary) -> String: return "%s:%s:%s" % [c["key"], c["enabled"], c["why"]])),
		str(_buy_action().get("enabled", false)), str(_buy_action().get("cost", {})), Run.souls, str(Run.crystals),
		str(_flash.keys()), TranslationServer.get_locale()]
	if sig != _sig:
		_sig = sig
		_rebuild()
	_tick_live()
	_marks.queue_redraw()


func _rebuild() -> void:
	_fill_top()
	_fill_left()
	_fill_stage()
	_fill_card()


## Pasek i czas komór warzących się – bez przebudowy (co LIVE_S i po każdym odświeżeniu).
func _tick_live() -> void:
	for ch: Dictionary in _chambers:
		var l: Array = _live.get(int(ch["idx"]), [])
		if l.is_empty() or not is_instance_valid(l[0]):
			continue
		(l[0] as ColorRect).anchor_right = clampf(float(ch["progress"]), 0.0, 1.0)
		(l[1] as Label).text = tr("UI_ALEMBIC_TAB_LEFT_FMT").format({"t": SurvivorBits.mmss(float(ch["eta_s"]))})


# --- górny pasek (TabTopBar) ---------------------------------------------------------------------------------------

func _fill_top() -> void:
	_bar.begin()
	_bar.title(tr("UI_ALEMBIC_TAB_TITLE"))
	_bar.note(tr("UI_ALEMBIC_TAB_SUB_FMT").format({"n": _brewing(), "max": CHAMBERS,
		"t": SurvivorBits.mmss(float(_al.get("time_s", 0.0)))}))
	_bar.spacer()
	_bar.res(&"icon_soul", Run.souls)
	_bar.crystals(tr("UI_ALEMBIC_CRYSTALS_NOTE"))
	_bar.time_pill()


# --- lewa kolumna: komory i Ocaleni ---------------------------------------------------------------------------------

func _fill_left() -> void:
	UiBits.clear(_bd.props())
	UiBits.clear(_ui)
	_hits.clear()
	_live.clear()
	_glow = _Glow.new(self)
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bd.props().add_child(_glow)
	_header(tr("UI_ALEMBIC_TAB_CHAMBERS"), tr("UI_ALEMBIC_TAB_CHAMBERS_SUB"),
		tr("UI_ALEMBIC_TAB_BREWING_FMT").format({"n": _brewing(), "max": CHAMBERS}), LEFT.position.y)
	_bd.add_prop(TabBits.StonePlinth.new(Vector2(LEFT.size.x, PLINTH_H)),
		Vector2(LEFT.get_center().x, FEET_Y - 6 + PLINTH_H),
		{"shadow": false, "pool": false, "drop": Vector2(0, 10)})
	for ch: Dictionary in _chambers:
		_chamber(ch)
	_header(tr("UI_ALEMBIC_TAB_WHO"), tr("UI_ALEMBIC_TAB_WHO_SUB"),
		tr("UI_ALEMBIC_TAB_WAITING_FMT").format({"n": _cands.size()}), WHO_Y)
	if _cands.is_empty():
		var l := UiBits.label(tr("UI_ALEMBIC_TAB_NOBODY"), &"LabelBody", Pal.FLESH)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(LEFT.size.x - 40, 0)
		l.position = Vector2(LEFT.position.x + 20, WHO_Y + 70)
		_ui.add_child(l)
	var rows := mini(2, ceili(float(_cands.size()) / CAND_COLS))
	for r in rows:
		_bd.add_prop(TabBits.StonePlinth.new(Vector2(LEFT.size.x, 24)),
			Vector2(LEFT.get_center().x, CAND_FEET0 + CAND_ROW * r + 18),
			{"shadow": false, "pool": false, "drop": Vector2(0, 8)})
	for i in mini(_cands.size(), CAND_COLS * 2):
		_candidate(_cands[i], i)
	if _cands.size() > CAND_COLS * 2:
		var more := SchemBits.box(Pal.VOID, 2, Vector4(8, 0, 8, 0), Pal.BONE_SHADE)
		more.add_child(UiBits.label(tr("UI_ALEMBIC_TAB_MORE_FMT").format({"n": _cands.size() - CAND_COLS * 2}),
			&"LabelLabel", Pal.BONE))
		more.position = Vector2(LEFT.end.x - 120, WHO_Y + 52)
		_ui.add_child(more)
	_glow.queue_redraw()


## Tabliczka nad półką (jak nagłówek rodziny w MASZYNACH): nazwa, podpis, licznik z prawej.
func _header(title: String, sub: String, right: String, y: float) -> void:
	var plate := J4Box.make([[Pal.INK, 3], [Pal.SCAB, 2]], Pal.VOID_2, 6, Vector4(14, 4, 14, 4))
	plate.position = Vector2(LEFT.position.x, y)
	plate.custom_minimum_size = Vector2(LEFT.size.x, 44)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var nl := UiBits.label(title, &"LabelTitle", Pal.BONE)
	nl.uppercase = true
	row.add_child(nl)
	row.add_child(UiBits.label(sub, &"LabelLabel", Pal.FLESH))
	row.add_child(TabBits.spacer())
	row.add_child(UiBits.label(right, &"LabelLabel", Pal.BONE_SHADE))
	plate.add_child(row)
	_ui.add_child(plate)


func chamber_cx(idx: int) -> float:
	return roundf(LEFT.position.x + COL_W * (float(idx) + 0.5))


## Punkt ilustracji alembiku (px pliku) → px pola dla komory `idx`.
func still_point(idx: int, p: Vector2) -> Vector2:
	var k := STILL / STILL_FILE
	return Vector2(chamber_cx(idx) - STILL * 0.5, FEET_Y - STILL) + p * k


func _chamber(ch: Dictionary) -> void:
	var idx := int(ch["idx"])
	var st := str(ch["state"])
	var art := &"alembic_idle"
	match st:
		"brewing":
			art = &"alembic_work"
		"locked":
			art = &"alembic_locked"
	var r := UiAssets.boxed(art, Vector2(STILL, STILL))
	_bd.add_prop(r, Vector2(chamber_cx(idx), FEET_Y), {"shadow_w": 0.75, "pool": st != "locked",
		"rim_alpha": 0.5 if st == "locked" else 0.85})
	var box := Rect2(chamber_cx(idx) - COL_W * 0.5 + 6, FEET_Y - STILL - 6, COL_W - 12, STILL + 6)
	_hits["ch:%d" % idx] = box
	var hit := Control.new()
	hit.name = "Chamber_%d" % idx
	hit.position = box.position
	hit.size = box.size
	hit.tooltip_text = "%s · %s" % [tr("UI_ALEMBIC_TAB_CHAMBER_FMT").format({"n": ROMAN[idx % 3]}),
		tr("UI_ALEMBIC_TAB_STATE_%s" % st.to_upper())]
	RoomBits.clickable(hit, _on_chamber.bind(idx))
	_hover_hook(hit, "ch:%d" % idx)
	_ui.add_child(hit)
	_ui.add_child(_plate(ch))


## Szyld komory (UI): nagłówek KOMORA n + stan; treść wg stanu.
func _plate(ch: Dictionary) -> Control:
	var idx := int(ch["idx"])
	var st := str(ch["state"])
	var ready := st == "ready"
	var plate := J4Box.make([[Pal.INK, 3], [Pal.BONE_SHADE if ready else Pal.PANEL, 2]], Pal.VOID_2, 6,
		Vector4(8, 6, 8, 8))
	plate.name = "Plate_%d" % idx
	plate.position = Vector2(chamber_cx(idx) - (COL_W - 16) * 0.5, PLATE_Y)
	plate.custom_minimum_size = Vector2(COL_W - 16, PLATE_H)
	plate.size = plate.custom_minimum_size
	plate.clip_contents = true
	var col := UiBits.vbox(6)
	plate.add_child(col)
	var head := UiBits.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	var hl := UiBits.label(tr("UI_ALEMBIC_TAB_CHAMBER_FMT").format({"n": ROMAN[idx % 3]}), &"LabelLabel",
		Pal.BONE_SHADE)
	hl.clip_text = true
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	var tag := SchemBits.box(Pal.SCAB if st == "brewing" or ready else Pal.VOID, 2, Vector4(6, 0, 6, 0), Pal.INK)
	tag.add_child(UiBits.label(tr("UI_ALEMBIC_TAB_STATE_%s" % st.to_upper()), &"LabelLabel",
		Pal.BONE if st != "locked" else Pal.FLESH_DARK))
	head.add_child(tag)
	col.add_child(head)
	match st:
		"empty":
			_plate_empty(col, idx)
		"brewing":
			var occ: Dictionary = ch["occ"]
			col.add_child(UiBits.label(_short(_occ_name(occ), 18), &"LabelTitle", Pal.BONE))
			var bar := SchemBits.box(Pal.VOID, 3, Vector4(3, 3, 3, 3), Pal.INK)
			bar.custom_minimum_size = Vector2(0, 22)
			var holder := Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var fill := ColorRect.new()
			fill.color = Pal.BLOOD
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fill.anchor_bottom = 1.0
			fill.anchor_right = clampf(float(ch["progress"]), 0.0, 1.0)
			holder.add_child(fill)
			bar.add_child(holder)
			col.add_child(bar)
			var left := UiBits.label(tr("UI_ALEMBIC_TAB_LEFT_FMT").format({"t": SurvivorBits.mmss(float(ch["eta_s"]))}),
				&"LabelTitle", Pal.BONE_SHADE)
			left.name = "Left"
			col.add_child(left)
			_live[idx] = [fill, left]
		"ready":
			var row := UiBits.hbox(8)
			row.alignment = BoxContainer.ALIGNMENT_BEGIN
			row.add_child(UiAssets.boxed(result_icon(str(ch["result"])), Vector2(24, 28)))
			var what := SurvivorBits.result_text(str(ch["result"])) if str(ch["result"]) != "" \
				else tr("UI_ALEMBIC_TAB_STATE_READY")
			if int(ch["souls"]) > 0:
				what = "+%d %s" % [int(ch["souls"]), tr("UI_SOULS")]
			row.add_child(UiBits.label(what, &"LabelTitle", Pal.BONE))
			col.add_child(row)
			var a := _collect_action(idx)
			var b := PlaqueButton.make_plain(tr("UI_ALEMBIC_TAB_COLLECT"), Vector2(PLATE_BTN, 64), true)
			b.name = "Collect_%d" % idx
			_fit_width(b, PLATE_BTN)
			b.focus_mode = Control.FOCUS_NONE
			b.disabled = not bool(a.get("enabled", false))
			b.pressed.connect(_collect.bind(idx))
			col.add_child(b)
		"locked":
			_plate_locked(col, idx)
	if _flash.has(idx) and str((_flash[idx] as Array)[0]) != "":
		col.add_child(UiBits.label(str((_flash[idx] as Array)[0]), &"LabelTitle", Pal.BONE))
	return plate


func _plate_empty(col: VBoxContainer, idx: int) -> void:
	var c := _cand()
	if c.is_empty():
		var l := UiBits.label(tr("UI_ALEMBIC_TAB_PICK_FIRST"), &"LabelBody", Pal.FLESH)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(COL_W - 44, 0)
		col.add_child(l)
		return
	var a := _insert_action(idx, c)
	col.add_child(UiBits.label(_short(str(c["name"]), 18), &"LabelLabel", Pal.FLESH))
	var ok := bool(a.get("enabled", false))
	var b := PlaqueButton.make_plain(tr("UI_ALEMBIC_TAB_PUT_IN") if ok or a.is_empty() else SurvivorBits.why(a),
		Vector2(PLATE_BTN, 64), ok and _target() == idx)
	b.name = "PutIn_%d" % idx
	_fit_width(b, PLATE_BTN)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	b.pressed.connect(_insert.bind(idx))
	col.add_child(b)


func _plate_locked(col: VBoxContainer, idx: int) -> void:
	var buy := _buy_action()
	var nxt := int((buy.get("preview", {}) as Dictionary).get("next", 0)) - 1
	if buy.is_empty() or nxt != idx:
		var l := UiBits.label(tr("UI_ALEMBIC_TAB_LOCKED_HINT"), &"LabelBody", Pal.FLESH_DARK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(COL_W - 44, 0)
		col.add_child(l)
		return
	var cost := int((buy.get("cost", {}) as Dictionary).get("souls", 0))
	var ok := bool(buy.get("enabled", false))
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiAssets.boxed(&"icon_soul", Vector2(24, 24)))
	row.add_child(UiBits.label(str(cost), &"LabelTitle", Pal.BONE if ok else Pal.ALARM))
	col.add_child(row)
	var b := PlaqueButton.make_plain(tr("UI_ALEMBIC_TAB_UNLOCK") if ok else SurvivorBits.why(buy),
		Vector2(PLATE_BTN, 64))
	b.name = "Unlock_%d" % idx
	_fit_width(b, PLATE_BTN)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	b.pressed.connect(func() -> void: _decide(buy))
	col.add_child(b)


## Ocalony na półce: portret z opaską (Prop), nazwa, gdzie czeka; klik – wybór.
func _candidate(c: Dictionary, i: int) -> void:
	var cx := roundf(LEFT.position.x + CAND_W * (float(i % CAND_COLS) + 0.5))
	var feet := Vector2(cx, CAND_FEET0 + CAND_ROW * floori(float(i) / CAND_COLS))
	var view := _portrait(c, 3)
	if not bool(c["enabled"]):
		view.modulate = Pal.FLESH
	_bd.add_prop(view, feet + Vector2(0, 8), {"shadow_w": 0.9, "pool": c["key"] == selected, "rim_alpha": 0.8})
	var box := Rect2(cx - CAND_W * 0.5 + 6, feet.y - 124, CAND_W - 12, 124 + 76)
	_hits["cand:%s" % c["key"]] = box
	var col := UiBits.vbox(0)
	col.position = Vector2(cx - CAND_W * 0.5 + 4, feet.y + 26)
	col.custom_minimum_size = Vector2(CAND_W - 8, 0)
	for t: Array in [[str(c["name"]), Pal.BONE if c["key"] == selected else Pal.BONE_SHADE],
			[_where_text(str(c["where"])), Pal.FLESH if bool(c["enabled"]) else Pal.FLESH_DARK]]:
		var l := UiBits.label(str(t[0]), &"LabelLabel", t[1])
		l.uppercase = true
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.custom_minimum_size = Vector2(CAND_W - 8, 0)
		col.add_child(l)
	_ui.add_child(col)
	var hit := Control.new()
	hit.name = "Cand_%d" % i
	hit.position = box.position
	hit.size = box.size
	hit.tooltip_text = "%s · %s" % [c["name"], _where_text(str(c["where"]))]
	RoomBits.clickable(hit, _select.bind(str(c["key"])))
	_hover_hook(hit, "cand:%s" % c["key"])
	_ui.add_child(hit)


func _portrait(c: Dictionary, scale: int) -> Control:
	var d: Dictionary = (c.get("look", {}) as Dictionary).duplicate()
	if not d.has("weight"):
		d["weight"] = "light"
	return SurvivorBits.victim_view(d, scale, true)


func _hover_hook(hit: Control, key: String) -> void:
	hit.mouse_entered.connect(func() -> void:
		_hover = key
		_marks.queue_redraw())
	hit.mouse_exited.connect(func() -> void:
		if _hover == key:
			_hover = ""
			_marks.queue_redraw())


# --- prawa kolumna: wybrany Ocalony i karta -------------------------------------------------------------------------

func _fill_stage() -> void:
	var cx := detail_cx()
	_bd.add_prop(TabBits.StonePlinth.new(Vector2(380, 40)), Vector2(cx, STAGE_FEET_Y + 34),
		{"shadow": false, "pool": false, "drop": Vector2(0, 10)})
	var c := _cand()
	if c.is_empty():
		_bd.add_prop(UiAssets.boxed(&"alembic_idle", Vector2(300, 300)), Vector2(cx, STAGE_FEET_Y + 4),
			{"shadow_w": 0.65, "drop": Vector2(12, 12)})
		return
	_bd.add_prop(_portrait(c, STAGE_SCALE), Vector2(cx, STAGE_FEET_Y + 8), {"shadow_w": 0.8, "drop": Vector2(12, 12),
		"rim_alpha": 0.9})
	var tag := SchemBits.box(Pal.PANEL, 2, Vector4(8, 2, 8, 2), Pal.INK)
	tag.add_child(UiBits.label(tr("UI_ALEMBIC_TAB_KIND_SURVIVOR"), &"LabelLabel", Pal.BONE))
	tag.position = Vector2(DETAIL_X, TOP_H + 20)
	_ui.add_child(tag)
	var t := _target()
	if t >= 0:
		var own := SchemBits.box(Pal.VOID_2, 2, Vector4(10, 2, 10, 2), Pal.PANEL)
		own.add_child(UiBits.label(tr("UI_ALEMBIC_TAB_INTO_FMT").format({"n": ROMAN[t % 3]}), &"LabelLabel"))
		_ui.add_child(own)
		own.reset_size()
		own.position = Vector2(_field.size.x - MARGIN - own.get_combined_minimum_size().x, TOP_H + 20)


func detail_cx() -> float:
	return roundf((DETAIL_X + _field.size.x - MARGIN) * 0.5)


func _make_card() -> Control:
	var c := Control.new()
	c.name = "Card"
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	var sh := ColorRect.new()
	sh.name = "Shadow"
	sh.color = Pal.INK
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(sh)
	var paper := UiAssets.boxed(&"schem_parchment", Vector2.ONE, false)
	paper.name = "Paper"
	c.add_child(paper)
	var m := MarginContainer.new()
	m.name = "Margin"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override(&"margin_left", int(CARD_PAD.x))
	m.add_theme_constant_override(&"margin_top", int(CARD_PAD.y))
	m.add_theme_constant_override(&"margin_right", int(CARD_PAD.z))
	m.add_theme_constant_override(&"margin_bottom", int(CARD_PAD.w))
	c.add_child(m)
	_card_body = UiBits.vbox(10)
	m.add_child(_card_body)
	return c


func _layout_card() -> void:
	var w := _field.size.x - MARGIN - DETAIL_X
	var h := _field.size.y - MARGIN - CARD_Y  # do dolnej krawędzi pola (z układu)
	_card.position = Vector2(DETAIL_X, CARD_Y)
	_card.size = Vector2(w, h)
	var sh := _card.get_node("Shadow") as ColorRect
	sh.position = Vector2(8, 8)
	sh.size = Vector2(w, h)
	var paper := _card.get_node("Paper") as TextureRect
	paper.position = Vector2.ZERO
	paper.custom_minimum_size = Vector2(w, h)
	paper.size = Vector2(w, h)
	var m := _card.get_node("Margin") as MarginContainer
	m.position = Vector2.ZERO
	m.size = Vector2(w, h)


func _fill_card() -> void:
	_layout_card()
	UiBits.clear(_card_body)
	var c := _cand()
	var text_w := _card.size.x - CARD_PAD.x - CARD_PAD.z
	var name_l := UiBits.label(str(c["name"]) if not c.is_empty() else tr("UI_ALEMBIC_TAB_TITLE"), &"LabelPlaque",
		Pal.VOID)
	name_l.uppercase = true
	_card_body.add_child(name_l)
	var bits: Array[String] = []
	if not c.is_empty():
		bits.append(_where_text(str(c["where"])))
		var sv := SurvivorBits.souls_of(c["look"])
		if sv > 0:
			bits.append(tr("UI_ALEMBIC_TAB_WORTH_FMT").format({"n": sv}))
	bits.append(tr("UI_ALEMBIC_TAB_BREWS_FMT").format({"t": SurvivorBits.mmss(float(c.get("time_s",
		_al.get("time_s", 0.0))))}))
	var line := UiBits.label(" · ".join(bits), &"LabelLabel", Pal.SCAB_DARK)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size = Vector2(text_w, 0)
	_card_body.add_child(line)
	_card_body.add_child(_rule())
	_card_body.add_child(UiBits.label(tr("UI_ALEMBIC_TAB_OUT"), &"LabelLabel", Pal.SCAB_DARK))
	var table: Dictionary = c.get("table", (_al.get("tables", {}) as Dictionary).get("common", {}))
	for k: Variant in table:
		var pct := roundi(float(table[k]))
		if pct > 0:
			_card_body.add_child(_table_row(str(k), pct))
	var hint := UiBits.label(tr("UI_ALEMBIC_TAB_HINT") if not c.is_empty() else tr("UI_ALEMBIC_TAB_NOBODY"),
		&"LabelBody", Pal.INK)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint.custom_minimum_size = Vector2(text_w, 0)
	_card_body.add_child(hint)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_body.add_child(sp)
	if c.is_empty():
		return
	var t := _target()
	var a := _insert_action(t, c) if t >= 0 else {}
	var ok := t >= 0 and bool(a.get("enabled", false))
	var cap := tr("UI_ALEMBIC_TAB_PUT_INTO_FMT").format({"n": ROMAN[maxi(0, t) % 3]})
	if not ok:
		cap = tr("UI_ALEMBIC_TAB_NO_FREE") if t < 0 else (SurvivorBits.why(a) if not a.is_empty() else str(c["why"]))
	var b := PlaqueButton.make(cap, Vector2(0, 64), ok)
	_fit_width(b, text_w)  # dłuższe napisy PL (powody blokady) nie rozpychają karty poza pergamin
	b.name = "Insert"
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	b.pressed.connect(_insert.bind(t))
	_card_body.add_child(b)


## Tabliczka nie szersza niż `w`: najpierw bez lampki, potem napis Silkscreen 16 (PlaqueButton tylko poszerza).
static func _fit_width(b: PlaqueButton, w: float) -> void:
	if b.needed_width() > w:
		b.seal = false
	if b.needed_width() > w:
		b.text_style = &"LabelLabel"


## Wiersz tabeli: ikona wyniku, nazwa, pasek tuszem (szansa), `45%`.
func _table_row(res: String, pct: int) -> HBoxContainer:
	var row := UiBits.hbox(12)
	row.add_child(UiAssets.boxed(result_icon(res), Vector2(24, 28)))
	var n := UiBits.label(SurvivorBits.result_text(res), &"LabelTitle", Pal.VOID)
	n.custom_minimum_size = Vector2(170, 0)
	row.add_child(n)
	var bar := SchemBits.box(Pal.BONE_SHADE, 3, Vector4(3, 3, 3, 3), Pal.INK)
	bar.custom_minimum_size = Vector2(0, 18)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = Pal.SCAB
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(float(pct) / 100.0, 0.0, 1.0)
	holder.add_child(fill)
	bar.add_child(holder)
	row.add_child(bar)
	var p := UiBits.label("%d%%" % pct, &"LabelTitle", Pal.VOID)
	p.custom_minimum_size = Vector2(64, 0)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(p)
	return row


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Pal.SCAB_DARK
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# --- akcje ----------------------------------------------------------------------------------------------------------

func _select(key: String) -> void:
	if selected == key:
		return
	selected = key
	AudioHub.play("ui_click")
	refresh()


func _on_chamber(idx: int) -> void:
	for ch: Dictionary in _chambers:
		if int(ch["idx"]) != idx:
			continue
		match str(ch["state"]):
			"empty":
				target = idx
				if not _cand().is_empty() and bool(_insert_action(idx, _cand()).get("enabled", false)):
					_insert(idx)
				else:
					AudioHub.play("ui_click")
					refresh()
			"ready":
				_collect(idx)


func _insert(idx: int) -> void:
	var c := _cand()
	if c.is_empty() or idx < 0:
		return
	var a := _insert_action(idx, c)
	if not bool(a.get("enabled", false)):
		return
	var p: Dictionary = (a.get("params", {}) as Dictionary).duplicate()
	if a.get("id") == &"alembic_insert" and not p.has("chamber") and not p.has("cauldron"):
		p["chamber"] = idx
	var r := GameAPI.decide({"id": a["id"], "params": p})
	if bool(r.get("ok", false)):
		AudioHub.play("ui_click")
		var at := idx
		var res: Variant = r.get("result", null)
		if res is Dictionary and (res as Dictionary).has("cauldron"):  # survivor_alembic – kocioł wybrał system
			at = int((res as Dictionary)["cauldron"])
		_flash[at] = [tr("UI_ALEMBIC_TAB_IN"), FLASH_S]
		_fx.burst(at)
		selected = ""
		target = -1
	_sig = ""
	refresh()


func _collect(idx: int) -> void:
	var a := _collect_action(idx)
	if not bool(a.get("enabled", false)):
		return
	var r := GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
	if bool(r.get("ok", false)):
		var res: Dictionary = r.get("result", {}) if r.get("result", null) is Dictionary else {}
		var txt := ""
		if int(res.get("souls", 0)) > 0:
			txt = "+%d %s" % [int(res["souls"]), tr("UI_SOULS")]
		elif str(res.get("crystal", "")) != "":
			txt = "+1 %s" % SurvivorBits.result_text(str(res["crystal"]))
		_flash[idx] = [txt, FLASH_S]
		_fx.burst(idx)
		AudioHub.play("ui_click")
	_sig = ""
	refresh()


func _decide(a: Dictionary) -> void:
	SurvivorBits.decide(a)
	_sig = ""
	refresh()


# --- teksty ---------------------------------------------------------------------------------------------------------

func _where_text(where: String) -> String:
	var key := "UI_ALEMBIC_TAB_WHERE_%s" % where.to_upper()
	var t := tr(key)
	return where.to_upper() if t == key else t


func _occ_name(occ: Dictionary) -> String:
	if occ.has("name"):
		return tr(str(occ["name"]))
	return SurvivorBits.kind_text(occ) if not occ.is_empty() else tr("UI_ALEMBIC_TAB_KIND_SURVIVOR")


static func _short(s: String, n: int) -> String:
	return s if s.length() <= n else s.substr(0, n - 1) + "…"


## Ikona wyniku: kryształ `icon_crystal_<id>`, Dusze – `icon_soul`.
static func result_icon(res: String) -> StringName:
	if res == "" or res.begins_with("souls"):
		return &"icon_soul"
	return StringName("icon_crystal_%s" % res)


# --- rysowane kodem -------------------------------------------------------------------------------------------------

## Żar i poświata komór (addytywnie, na warstwie przedmiotów pod alembikami): warzy się – `blood` pod kotłem,
## `scab` w bańce; gotowa – `bone-shade` wokół bańki; docelowa pusta – `flesh` u stóp; wybrany – plama.
class _Glow:
	extends Control

	var _s: AlembicTabScreen
	var _step := -1

	func _init(s: AlembicTabScreen) -> void:
		_s = s
		name = "Glow"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _process(_d: float) -> void:
		var st := 0 if Settings.reduce_motion else int(_s._t * FX_FPS)
		if st != _step:
			_step = st
			queue_redraw()

	func _draw() -> void:
		var disc := TabBackdrop.soft_disc()
		var fl := 1.0 if Settings.reduce_motion else 0.85 + 0.15 * absf(sin(float(_step) * 1.7))
		for ch: Dictionary in _s._chambers:
			var idx := int(ch["idx"])
			match str(ch["state"]):
				"brewing":
					_disc(disc, _s.still_point(idx, FIRE), 120.0 * fl, Pal.BLOOD, 0.7 * fl)
					_disc(disc, _s.still_point(idx, BULB), 95.0, Pal.SCAB, 0.55)
				"ready":
					_disc(disc, _s.still_point(idx, BULB), 140.0 * fl, Pal.BONE_SHADE, 0.35)
					_disc(disc, _s.still_point(idx, FIRE), 90.0, Pal.SCAB, 0.4)
				"empty":
					if idx == _s._target() and not _s._cand().is_empty():
						_disc(disc, Vector2(_s.chamber_cx(idx), FEET_Y - 40), 150.0 * fl, Pal.FLESH, 0.3)
		var sc := Pal.BONE_SHADE
		sc.a = 0.35
		var cx := _s.detail_cx()
		draw_texture_rect(disc, Rect2(Vector2(cx - 260, STAGE_FEET_Y - 300), Vector2(520, 380)), false, sc)
		var key := "cand:%s" % _s.selected
		if _s._hits.has(key):
			var r: Rect2 = _s._hits[key]
			_disc(disc, Vector2(r.get_center().x, r.position.y + 70), 110.0, Pal.FLESH, 0.4)

	func _disc(t: Texture2D, at: Vector2, r: float, c: Color, a: float) -> void:
		var cc := c
		cc.a = a
		draw_texture_rect(t, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, cc)


## Bąble w bańce, opary z chłodnicy, ikona wyniku nad gotową komorą, błysk po włożeniu / zebraniu. Ruch skokowy
## (FX_FPS); „Ogranicz ruch” – jedna stała klatka, bez błysku.
class _Fx:
	extends Control

	var _s: AlembicTabScreen
	var _step := -1
	var _burst: Dictionary = {}  # idx → czas startu

	func _init(s: AlembicTabScreen) -> void:
		_s = s
		name = "Fx"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	func burst(idx: int) -> void:
		if not Settings.reduce_motion:
			_burst[idx] = _s._t

	func _process(_d: float) -> void:
		var st := 0 if Settings.reduce_motion else int(_s._t * FX_FPS)
		if st != _step or not _burst.is_empty():
			_step = st
			queue_redraw()

	func _draw() -> void:
		var disc := TabBackdrop.soft_disc()
		var k := STILL / STILL_FILE
		for ch: Dictionary in _s._chambers:
			var idx := int(ch["idx"])
			var st := str(ch["state"])
			if st == "brewing" or st == "ready":
				_steam(disc, idx)
			if st == "brewing":
				var bc := _s.still_point(idx, BULB)
				for j in 7:
					var ph := float((_step * 2 + j * 5) % 16) / 16.0
					var x := bc.x + (float((j * 37) % 11) - 5.0) * 11.0 * k
					var y := bc.y + BULB_R * k * 0.8 - ph * BULB_R * k * 1.5
					draw_arc(Vector2(x, y), 2.0 + float(j % 3), 0.0, TAU, 10, Pal.BONE_SHADE, 1.5, false)
			if st == "ready":
				_result(disc, idx, str(ch["result"]))
			if _burst.has(idx):
				var age := _s._t - float(_burst[idx])
				if age > 0.6:
					_burst.erase(idx)
				else:
					var c2 := Pal.BONE
					c2.a = 0.6 * (1.0 - age / 0.6)
					var r2 := 60.0 + age * 260.0
					draw_texture_rect(disc, Rect2(_s.still_point(idx, BULB) - Vector2(r2, r2), Vector2(r2, r2) * 2.0),
						false, c2)

	## Opary z ujścia chłodnicy i znad bańki – kłęby `bone-shade` unoszą się skokowo.
	func _steam(disc: Texture2D, idx: int) -> void:
		for j in 4:
			var ph := float((_step + j * 3) % 12) / 12.0
			var base := _s.still_point(idx, Vector2(BULB.x, BULB.y - BULB_R) if j % 2 == 0 else SPOUT)
			var at := base + Vector2(sin(ph * 5.0 + j) * 10.0, -ph * 90.0)
			var r := 18.0 + ph * 34.0
			var c := Pal.BONE_SHADE
			c.a = 0.22 * (1.0 - ph)
			draw_texture_rect(disc, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

	## Ikona wyniku w bańce gotowej komory (podskok 2 px skokowo).
	func _result(disc: Texture2D, idx: int, res: String) -> void:
		var bob := 0.0 if Settings.reduce_motion else float([0, -2, -4, -2][_step % 4])
		var ic := UiAssets.texture(AlembicTabScreen.result_icon(res))
		var top := _s.still_point(idx, BULB) + Vector2(0, bob)  # w bańce (nad nią leży tabliczka KOMORY)
		var c := Pal.BONE
		c.a = 0.5
		draw_texture_rect(disc, Rect2(top - Vector2(46, 46), Vector2(92, 92)), false, c)
		if ic != null:
			var sz := Vector2(ic.get_size())
			var s := 56.0 / maxf(sz.x, sz.y)
			draw_texture_rect(ic, Rect2(top - sz * s * 0.5, sz * s), false)


## Narożniki zaznaczenia (UI): docelowa komora / wybrany Ocalony – `bone` 4 px, najechany – `flesh-dark` 3 px.
class _Marks:
	extends Control

	var _s: AlembicTabScreen

	func _init(s: AlembicTabScreen) -> void:
		_s = s
		name = "Marks"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var sel := "cand:%s" % _s.selected
		var tgt := "ch:%d" % _s._target() if not _s._cand().is_empty() else ""
		if _s._hover != "" and _s._hover != sel and _s._hover != tgt and _s._hits.has(_s._hover):
			TabBits.corners(self, _s._hits[_s._hover], Pal.FLESH_DARK, 3.0)
		for k: String in [sel, tgt]:
			if _s._hits.has(k):
				TabBits.corners(self, _s._hits[k], Pal.BONE, 4.0)
