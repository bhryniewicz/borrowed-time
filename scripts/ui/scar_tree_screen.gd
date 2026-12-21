# AKTA PRACOWNIKA (dawne Drzewo Blizn; decyzja autora 21.12.2026) – trwałe ulepszenia jako teczka firmy Undevil Inc.
# Nazwa ekranu w logice bez zmian: `scar_tree` (akcje `open_scar_tree`, `close_scar_tree`, `buy_perk`, `reset_tree`,
# `choose_perk_option`). Zakładki = gałęzie perków ze snapshotu (zbiegi = Aneksy, ostatnia klauzula razem z Paktami),
# w zakładce tabela wierszy (StaffFileRow). Zakup = JEDNO kliknięcie w wiersz, potwierdzone uderzeniem pieczątki;
# bez malowania pędzlem. Pomyłka nic nie kosztuje – RESET oddaje wszystko (okno KEEP / RESET ALL).
# Klawiatura / pad: góra–dół wiersz, lewo–prawo zakładka, zatwierdź = kup, anuluj = wróć.
# Lewa kolumna: sztandar, zdjęcie, tabliczka z pełnym opisem najechanego wiersza. UI nic nie liczy.
class_name ScarTreeScreen
extends Control

## Kolejność znanych gałęzi; nieznane gałęzie ze snapshotu dopisują się na końcu same.
const BRANCH_ORDER: Array[String] = ["hourglass", "machines", "draftsman", "victims", "helpers", "gamble", "junction",
	"pact"]
const GROUP := {"capstone": "pact"}  # gałąź bez własnej zakładki → zakładka
const MARGIN := 32.0
const SHEET := Rect2(366, 108, 1336, 920)
const PAGE := Rect2(446, 152, 1178, 806)  # pole druku na arkuszu
const HEAD_H := 88.0
const ROW_MAX := 150.0
const TAB_X := 1656.0
const TAB_Y := 160.0
const TAB_W := 232.0
const TAB_PAD := 38.0
const TAB_GAP := 8.0
const TAB_MAX := 92.0
const TABS_H := 820.0
const INFO_W := 326.0
const SHAKE_PX := 5.0
const BLINK_STEP := 0.12

var tab := ""
var hover := ""
var _tree: Dictionary = {}
var _nodes: Dictionary = {}  # id → węzeł snapshotu
var _buys: Dictionary = {}  # id → akcja buy_perk
var _options: Dictionary = {}  # id → akcje choose_perk_option
var _tabs: Dictionary = {}  # klucz → StaffFileTab
var _rows: Dictionary = {}  # id → StaffFileRow (otwarta zakładka)
var _stage: Control
var _page: Control
var _head: Label
var _info: StaffFileInfo
var _scars: Label
var _reset_btn: PlaqueButton
var _modal: Control
var _blink: Tween
var _shake_tw: Tween


func setup(_args: Dictionary) -> void:
	pass


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var under := ColorRect.new()
	under.color = Pal.INK
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	var desk := UiAssets.boxed(&"staff_file_desk", ScreenFit.DESIGN, false)
	add_child(desk)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = ScreenFit.DESIGN
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_load()
	_build_file()
	_build_hud()
	open_tab(_first_tab())
	EventBus.scars_changed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.perk_carved.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.tree_reset.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.perk_option_chosen.connect(func(_p: Dictionary) -> void: refresh())
	ScreenFit.attach(self)


# --- dane ---

func _load() -> void:
	_tree = GameAPI.snapshot().get("scar_tree", {})
	_nodes.clear()
	_buys.clear()
	_options.clear()
	for n: Dictionary in _tree.get("nodes", []):
		_nodes[str(n["perk"])] = n
	for a: Dictionary in GameAPI.available_actions():
		var perk := str((a.get("params", {}) as Dictionary).get("perk", ""))
		if a["id"] == &"buy_perk":
			_buys[perk] = a
		elif a["id"] == &"choose_perk_option":
			if not _options.has(perk):
				_options[perk] = []
			(_options[perk] as Array).append(a)
		elif a["id"] == &"reset_tree":
			_buys["__reset"] = a


## Czyta stan od nowa; wiersze same pokazują uderzenie pieczątki albo jej zniknięcie.
func refresh() -> void:
	_load()
	_sync(true)


func _tab_of(n: Dictionary) -> String:
	var b := str(n.get("branch", ""))
	return str(GROUP.get(b, b))


func tab_keys() -> Array[String]:
	var seen: Array[String] = []
	for id: String in _nodes:
		var k := _tab_of(_nodes[id])
		if not seen.has(k):
			seen.append(k)
	var out: Array[String] = []
	for k: String in BRANCH_ORDER:
		if seen.has(k):
			out.append(k)
	for k: String in seen:
		if not out.has(k):
			out.append(k)
	return out


## Perki zakładki: poziom, potem cena bazowa; ostatnia klauzula na końcu.
func ids_of(key: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in _nodes:
		if _tab_of(_nodes[id]) == key:
			out.append(id)
	out.sort_custom(func(x: String, y: String) -> bool:
		var a: Dictionary = _nodes[x]
		var b: Dictionary = _nodes[y]
		var ka := [int(GROUP.has(str(a["branch"]))), int(a["tier"]), int(a["base_cost"]), x]
		var kb := [int(GROUP.has(str(b["branch"]))), int(b["tier"]), int(b["base_cost"]), y]
		return ka < kb)
	return out


func _state(id: String) -> StringName:
	return StringName(str((_nodes[id] as Dictionary).get("state", "locked")))


func _can_buy(id: String) -> bool:
	return bool((_buys.get(id, {}) as Dictionary).get("enabled", false))


## Na start pierwsza zakładka, w której coś można kupić (samouczek wskazuje dostępny wiersz), inaczej pierwsza.
func _first_tab() -> String:
	var keys := tab_keys()
	for st: StringName in [&"open", &"poor"]:
		for k in keys:
			for id in ids_of(k):
				if _state(id) == st:
					return k
	return keys[0] if not keys.is_empty() else ""


# --- teczka ---

func _build_file() -> void:
	var keys := tab_keys()
	var h := minf(TAB_MAX, floorf(TABS_H / maxf(1.0, keys.size())) - TAB_GAP)
	for i in keys.size():
		var t := StaffFileTab.new(keys[i], Vector2(TAB_W, h), TAB_PAD)
		t.position = Vector2(TAB_X, TAB_Y + i * (h + TAB_GAP))
		t.picked.connect(open_tab)
		_stage.add_child(t)
		_tabs[keys[i]] = t
	var sheet := UiAssets.boxed(&"staff_file_sheet", SHEET.size, false)
	sheet.position = SHEET.position
	_stage.add_child(sheet)
	var photo := UiAssets.boxed(&"staff_file_photo", Vector2(192, 237))
	photo.position = Vector2(100, 140)
	_stage.add_child(photo)
	_info = StaffFileInfo.new(INFO_W)
	_info.position = Vector2(MARGIN, 396)
	_stage.add_child(_info)
	var form := StaffFileBits.silk(tr("UI_FILE_FORM"), 16, Pal.FLESH_DARK)
	form.position = PAGE.position
	form.size = Vector2(PAGE.size.x, 34)
	form.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage.add_child(form)
	_head = StaffFileBits.silk("", 32, Pal.SCAB)
	_head.position = PAGE.position
	_head.size = Vector2(PAGE.size.x, 38)
	_stage.add_child(_head)
	var right := PAGE.end.x
	var cell_x := right - StaffFileRow.CELL.x
	_col_head("UI_FILE_COL_PERK", PAGE.position.x + StaffFileRow.TEXT_X, 400, HORIZONTAL_ALIGNMENT_LEFT)
	_col_head("UI_FILE_COL_PRICE", cell_x - 16 - StaffFileRow.PRICE_W, StaffFileRow.PRICE_W, HORIZONTAL_ALIGNMENT_RIGHT)
	_col_head("UI_FILE_COL_STAMP", cell_x, StaffFileRow.CELL.x, HORIZONTAL_ALIGNMENT_CENTER)
	var line := ColorRect.new()
	line.color = Pal.SCAB
	line.position = Vector2(PAGE.position.x, PAGE.position.y + HEAD_H - 10)
	line.size = Vector2(PAGE.size.x, 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(line)
	_page = Control.new()
	_page.name = "Page"
	_page.position = PAGE.position + Vector2(0, HEAD_H)
	_page.size = PAGE.size - Vector2(0, HEAD_H)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_blank_lines)
	_stage.add_child(_page)
	TutorialHint.tag(_page, "perk_root")  # samouczek FIRST_SCAR_TREE: krok „od czego zacząć” = cała tabela


func _col_head(key: String, x: float, w: float, align: HorizontalAlignment) -> void:
	var l := StaffFileBits.silk(tr(key), 16, Pal.FLESH_DARK)
	l.position = Vector2(x, PAGE.position.y + 48)
	l.size = Vector2(w, 24)
	l.horizontal_alignment = align
	_stage.add_child(l)


func _row_h(count: int) -> float:
	return minf(ROW_MAX, floorf(_page.size.y / maxf(1.0, count)))


## Puste linie druku pod ostatnim wierszem.
func _draw_blank_lines() -> void:
	var h := _row_h(_rows.size())
	var y := h * _rows.size() + h
	while y <= _page.size.y:
		_page.draw_dashed_line(Vector2(0, y - 3), Vector2(_page.size.x, y - 3), Pal.FLESH, 2.0, 6.0)
		y += h


func open_tab(key: String) -> void:
	if key == tab or not _tabs.has(key):
		return
	tab = key
	hover = ""
	for id: String in _rows:
		var old: StaffFileRow = _rows[id]
		_page.remove_child(old)
		old.queue_free()
	_rows.clear()
	var ids := ids_of(key)
	var h := _row_h(ids.size())
	for i in ids.size():
		var r := StaffFileRow.new(ids[i], Vector2(_page.size.x, h), StringName(str(_nodes[ids[i]]["icon_id"])))
		r.position = Vector2(0, i * h)
		r.hovered.connect(_on_row_hover.bind(ids[i]))
		r.picked.connect(press)
		r.stamped.connect(_shake)
		TutorialHint.tag(r, "perk_%s" % ids[i])
		_page.add_child(r)
		_rows[ids[i]] = r
	_page.queue_redraw()
	_sync(false)


func _sync(animate: bool) -> void:
	_scars.text = str(int(_tree.get("scars", 0)))
	_reset_btn.disabled = not _can_buy("__reset")
	for k: String in _tabs:
		var ids := ids_of(k)
		var own := 0
		var buyable := false
		for id in ids:
			own += int(_state(id) == &"carved")
			buyable = buyable or _can_buy(id)
		(_tabs[k] as StaffFileTab).apply(own, ids.size(), buyable, k == tab)
	_head.text = StaffFileBits.branch_name(tab)
	for id: String in _rows:
		var r: StaffFileRow = _rows[id]
		r.apply(_nodes[id], _need(id), _short(id), _why(id), _option(id), animate)
		r.remove_from_group(&"hint_scar_perk_open")
		if r.state == &"open":
			TutorialHint.tag(r, "scar_perk_open")
	_show_info()


func _need(id: String) -> String:
	return StaffFileBits.requirement(_nodes[id], _nodes) if _state(id) == &"locked" else ""


func _short(id: String) -> int:
	return int((_nodes[id] as Dictionary)["price"]) - int(_tree.get("scars", 0))


## Powód blokady dostępnego perka spoza drzewa (np. `run_in_progress` – zawieszone życie); "" gdy można kupić.
func _why(id: String) -> String:
	if _state(id) != &"open" or _can_buy(id):
		return ""
	return str((_buys.get(id, {}) as Dictionary).get("why_disabled", "locked"))


func _option(id: String) -> String:
	return StaffFileBits.option_text(_options.get(id, [])) if _state(id) == &"carved" else ""


# --- wybór i zakup ---

func _on_row_hover(row_id: String, own_id: String) -> void:
	if row_id != "":
		AudioHub.play("ui_hover")
		set_hover(row_id)
	elif hover == own_id:
		set_hover("")


func set_hover(id: String) -> void:
	if hover == id:
		return
	hover = id
	_show_info()


## Jedno kliknięcie w wiersz: kupno; kupiony perk z wyborem – następna opcja; brak zgody – licznik mignie.
func press(id: String) -> void:
	if _modal != null:
		return
	if _can_buy(id):
		GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})
	elif _state(id) == &"carved":
		_next_option(id)
	elif _state(id) == &"poor":
		_blink_scars()


func _next_option(id: String) -> void:
	var opts: Array = _options.get(id, [])
	var i := -1
	for k in opts.size():
		if str(opts[k]["params"]["option"]) == str((opts[k]["preview"] as Dictionary).get("current", "")):
			i = k
	if not opts.is_empty():
		GameAPI.decide({"id": "choose_perk_option", "params": opts[(i + 1) % opts.size()]["params"]})


func _blink_scars() -> void:
	if _blink != null and _blink.is_valid():
		_blink.kill()
	_blink = create_tween()
	for k in 2:
		for c: Color in [Pal.ALARM, Pal.BONE]:
			_blink.tween_callback(_scars.add_theme_color_override.bind(&"font_color", c))
			_blink.tween_interval(BLINK_STEP)


func _shake() -> void:
	if Settings.reduce_motion:
		return
	if _shake_tw != null and _shake_tw.is_running():
		_shake_tw.custom_step(1.0)  # poprzednie drgnięcie do końca – pozycja spoczynkowa bez dryfu
	var at := _stage.position
	_shake_tw = _stage.create_tween()
	for v: Vector2 in [Vector2(0, 1), Vector2(-0.6, -0.4), Vector2(0.4, 0.2), Vector2.ZERO]:
		_shake_tw.tween_property(_stage, "position", at + (v * SHAKE_PX).round(), 0.035)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel"):
		if _modal != null:
			_close_modal()
		else:
			_close()
	elif _modal != null:
		return
	elif e.is_action_pressed(&"ui_left"):
		_step_tab(-1)
	elif e.is_action_pressed(&"ui_right"):
		_step_tab(1)
	elif e.is_action_pressed(&"ui_up"):
		_step_row(-1)
	elif e.is_action_pressed(&"ui_down"):
		_step_row(1)
	elif e.is_action_pressed(&"ui_accept") and hover != "":
		press(hover)
	else:
		return
	get_viewport().set_input_as_handled()


func _step_tab(d: int) -> void:
	var keys := tab_keys()
	if not keys.is_empty():
		open_tab(keys[posmod(keys.find(tab) + d, keys.size())])
		_step_row(1)


func _step_row(d: int) -> void:
	var ids: Array = _rows.keys()
	if ids.is_empty():
		return
	var i := ids.find(hover)
	set_hover(ids[posmod(i + d, ids.size())] if i >= 0 else ids[0 if d > 0 else ids.size() - 1])


func _close() -> void:
	GameAPI.decide({"id": "close_scar_tree"})


# --- tabliczka z pełnym opisem ---

func _show_info() -> void:
	for id: String in _rows:
		(_rows[id] as StaffFileRow).set_lit(id == hover)
	if hover == "":
		_info.show_node({}, "", "")
		return
	var line := _need(hover)
	match _state(hover):
		&"carved":
			line = tr("UI_FILE_OWNED")
		&"open":
			line = tr("UI_FILE_CLICK") if _why(hover) == "" else tr("WHY_" + _why(hover).to_upper())
		&"poor":
			line = tr("UI_FILE_SHORT_FMT").format({"n": _short(hover)})
	_info.show_node(_nodes[hover], line, _option(hover))


# --- HUD: sztandar, licznik, RESET, BACK ---

func _build_hud() -> void:
	ScreenBanner.attach(self, "UI_FILE_TITLE")
	var row := UiBits.hbox(20)
	add_child(row)
	var box := CharBits.box(Color(Pal.VOID, 0.86), Pal.INK, 3, 12)
	box.name = "Scars"
	var sr := UiBits.hbox(12)
	sr.add_child(UiAssets.boxed(&"icon_scar", Vector2(40, 36)))
	_scars = StaffFileBits.silk("", 32, Pal.BONE)
	sr.add_child(_scars)
	sr.add_child(StaffFileBits.silk(tr("HUD_SCARS"), 16, Pal.FLESH))
	box.add_child(sr)
	row.add_child(box)
	TutorialHint.tag(box, "scar_tree_scars")
	TutorialHint.tag(box, "scars")
	_reset_btn = PlaqueButton.make(tr("UI_FILE_RESET"), Vector2(220, 64))
	_reset_btn.name = "Reset"
	_reset_btn.seal = false
	_reset_btn.focus_mode = Control.FOCUS_NONE
	_reset_btn.pressed.connect(_open_modal)
	TutorialHint.tag(_reset_btn, "scar_tree_reset")
	row.add_child(_reset_btn)
	row.reset_size()
	CharBits.pin(row, Vector2(1, 0), Vector2(-MARGIN, 24))
	var back := PlaqueButton.make(tr("UI_BACK"), Vector2(240, 75))
	back.name = "Back"
	back.seal = false
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_close)
	add_child(back)
	CharBits.pin(back, Vector2(0, 1), Vector2(MARGIN, -MARGIN))


# --- okno resetu ---

func _open_modal() -> void:
	var a: Dictionary = _buys.get("__reset", {})
	if _modal != null or not bool(a.get("enabled", false)):
		return
	var pv: Dictionary = a.get("preview", {})
	set_hover("")
	_modal = Control.new()
	_modal.name = "ResetModal"
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.z_index = 30  # nad sztandarem (20)
	_modal.add_child(CharBits.dither(Rect2(Vector2.ZERO, size)))
	var box := UiBits.panel(&"PanelModalScab")
	box.custom_minimum_size = Vector2(720, 0)
	var col := UiBits.vbox(18)
	box.add_child(col)
	var h2 := StaffFileBits.silk(tr("UI_RESET_TITLE"), 32, Pal.ALARM)
	CharBits.text_shadow(h2, Pal.SCAB, 4)
	col.add_child(h2)
	col.add_child(StaffFileBits.body(tr("UI_RESET_BODY"), Pal.BONE, 648))
	var sum := UiBits.panel(&"PanelInset")
	var sr := UiBits.hbox(14)
	var sl := UiBits.label(tr("UI_REFUND_FMT").format({"n": int(pv.get("count", 0))}), &"LabelMuted")
	sl.uppercase = true
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sr.add_child(sl)
	sr.add_child(UiAssets.boxed(&"icon_scar", Vector2(40, 36)))
	sr.add_child(StaffFileBits.silk("+%d" % int(pv.get("refund", 0)), 32, Pal.BONE))
	sum.add_child(sr)
	col.add_child(sum)
	var row := UiBits.hbox(16)
	var keep := PlaqueButton.make(tr("UI_KEEP"), Vector2(240, 64))
	keep.name = "Keep"
	keep.pressed.connect(_close_modal)
	row.add_child(keep)
	var go := PlaqueButton.make(tr("UI_RESET_ALL"), Vector2(260, 64))
	go.name = "Go"
	go.pressed.connect(func() -> void:
		_close_modal()
		GameAPI.decide({"id": "reset_tree"}))
	row.add_child(go)
	col.add_child(row)
	_modal.add_child(box)
	add_child(_modal)
	box.reset_size()
	box.position = ((size - box.size) * 0.5).round()
	keep.grab_focus()


func _close_modal() -> void:
	if _modal != null:
		_modal.queue_free()
		_modal = null
