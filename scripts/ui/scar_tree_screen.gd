# AKTA PRACOWNIKA (dawne Drzewo Blizn; decyzje autora 21.12.2026) – trwałe ulepszenia jako teczka firmy Undevil Inc.
# Nazwa ekranu w logice bez zmian: `scar_tree` (akcje `open_scar_tree`, `close_scar_tree`, `buy_perk`, `reset_tree`,
# `choose_perk_option`). Wszystkie wpisy na JEDNYM przewijanym arkuszu (StaffFileSheet), podzielone na działy = gałęzie
# perków ze snapshotu (zbiegi = Aneksy, ostatnia klauzula razem z Paktami). Zakładki po prawej to skróty: klik przewija
# do działu, podświetlona = dział na ekranie. Zakup = JEDNO kliknięcie w wiersz, potwierdzone uderzeniem pieczątki.
# Pomyłka nic nie kosztuje – RESET oddaje wszystko (okno KEEP / RESET ALL).
# Klawiatura / pad: góra–dół wiersz (arkusz jedzie za nim), lewo–prawo dział, PageUp/PageDown strona, zatwierdź = kup,
# anuluj = wróć. Lewa kolumna: sztandar, zdjęcie równo z górą papieru, pod nim licznik waluty. UI nic nie liczy.
class_name ScarTreeScreen
extends Control

## Kolejność znanych gałęzi; nieznane gałęzie ze snapshotu dopisują się na końcu same.
const BRANCH_ORDER: Array[String] = ["hourglass", "machines", "draftsman", "victims", "helpers", "gamble", "junction",
	"pact"]
const GROUP := {"capstone": "pact"}  # gałąź bez własnej zakładki → zakładka
const MARGIN := 32.0
const SHEET := Rect2(440, 108, 1262, 920)
const PAPER_Y := 150.0  # górna krawędź papieru – równo z nią zaczyna się zdjęcie
const PHOTO := Vector2(400, 493)
const PAGE := Rect2(524, 164, 1086, 790)  # pole druku na arkuszu
const HEAD_H := 52.0
const BAR_X := 1100.0
const TAB_X := 1656.0
const TAB_Y := 160.0
const TAB_W := 232.0
const TAB_PAD := 38.0
const TAB_GAP := 8.0
const TAB_MAX := 92.0
const TABS_H := 820.0
const SHAKE_PX := 5.0
const BLINK_STEP := 0.12
# wejście na ekran (ROBOCZE)
const IN_SHEET_S := 0.34
const IN_PHOTO_S := 0.16
const IN_TAB_STEP := 0.03
const IN_STAMP_STEP := 0.05

var tab := ""
var hover := ""
var _tree: Dictionary = {}
var _nodes: Dictionary = {}  # id → węzeł snapshotu
var _buys: Dictionary = {}  # id → akcja buy_perk
var _options: Dictionary = {}  # id → akcje choose_perk_option
var _tabs: Dictionary = {}  # klucz → StaffFileTab
var _rows: Dictionary = {}  # id → StaffFileRow
var _stage: Control
var _folder: Control  # zakładki + arkusz (wjeżdża razem)
var _photo: Control
var _page: StaffFileSheet
var _box: Control  # licznik waluty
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
	_sync(false)
	_page.arrange()
	_set_tab(_page.section_at())
	var first := _first_open()
	if first != "" and not _page.in_view(first):
		open_tab(_tab_of(_nodes[first]), false)
	_mark_view()
	EventBus.scars_changed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.perk_carved.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.tree_reset.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.perk_option_chosen.connect(func(_p: Dictionary) -> void: refresh())
	ScreenFit.attach(self)
	if not Settings.reduce_motion:
		_enter()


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


## Pierwszy wpis, który można kupić (samouczek go wskazuje) – ekran otwiera się tak, żeby był widoczny.
func _first_open() -> String:
	for id in _page.order():
		if _state(id) == &"open":
			return id
	return ""


# --- teczka ---

func _build_file() -> void:
	_folder = Control.new()
	_folder.name = "Folder"
	_folder.size = ScreenFit.DESIGN
	_folder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_folder)
	var keys := tab_keys()
	var h := minf(TAB_MAX, floorf(TABS_H / maxf(1.0, keys.size())) - TAB_GAP)
	for i in keys.size():
		var t := StaffFileTab.new(keys[i], Vector2(TAB_W, h), TAB_PAD)
		t.position = Vector2(TAB_X, TAB_Y + i * (h + TAB_GAP))
		t.picked.connect(_on_tab)
		_folder.add_child(t)
		_tabs[keys[i]] = t
	var sheet := UiAssets.boxed(&"staff_file_sheet", SHEET.size, false)
	sheet.position = SHEET.position
	_folder.add_child(sheet)
	_photo = UiAssets.boxed(&"staff_file_photo", PHOTO)
	_photo.name = "Photo"
	_photo.position = Vector2(MARGIN, PAPER_Y)
	_photo.pivot_offset = PHOTO * 0.5
	_stage.add_child(_photo)
	_head("UI_FILE_FORM", 24, Pal.VOID, 0, PAGE.size.x, HORIZONTAL_ALIGNMENT_LEFT)
	var cell_x := PAGE.size.x - StaffFileRow.CELL.x
	_head("UI_FILE_COL_PRICE", 16, Pal.FLESH_DARK, cell_x - 16 - StaffFileRow.PRICE_W, StaffFileRow.PRICE_W,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_head("UI_FILE_COL_STAMP", 16, Pal.FLESH_DARK, cell_x, StaffFileRow.CELL.x, HORIZONTAL_ALIGNMENT_CENTER)
	for y: float in [PAGE.position.y + HEAD_H - 12, PAGE.end.y]:
		var line := ColorRect.new()
		line.color = Pal.FLESH
		line.position = Vector2(PAGE.position.x, y)
		line.size = Vector2(PAGE.size.x, 2)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_folder.add_child(line)
	_page = StaffFileSheet.new(PAGE.size - Vector2(0, HEAD_H), BAR_X)
	_page.position = PAGE.position + Vector2(0, HEAD_H)
	_folder.add_child(_page)
	for k in keys:
		var list: Array[StaffFileRow] = []
		for id in ids_of(k):
			var n: Dictionary = _nodes[id]
			var r := StaffFileRow.new(id, PAGE.size.x, StringName(str(n["icon_id"])), StaffFileBits.action_word(k))
			r.hovered.connect(_on_row_hover.bind(id))
			r.picked.connect(press)
			r.stamped.connect(_shake)
			TutorialHint.tag(r, "perk_%s" % id)
			list.append(r)
			_rows[id] = r
		_page.add_section(k, StaffFileBits.silk("", 24, Pal.SCAB), list)
	_page.scrolled.connect(_mark_view)
	_page.moved_by_hand.connect(func() -> void: _set_tab(_page.section_at()))
	TutorialHint.tag(_page, "perk_root")  # samouczek FIRST_SCAR_TREE: krok „od czego zacząć” = cała tabela


func _head(key: String, px: int, col: Color, x: float, w: float, align: HorizontalAlignment) -> void:
	var l := StaffFileBits.silk(tr(key), px, col)
	l.position = PAGE.position + Vector2(x, 0)
	l.size = Vector2(w, HEAD_H - 14)
	l.horizontal_alignment = align
	_folder.add_child(l)


# --- działy i zakładki ---

func _on_tab(key: String) -> void:
	if _modal == null:
		AudioHub.play("ui_click")
		open_tab(key)


## Skrót: przewija arkusz do działu i podświetla jego zakładkę (także gdy dział nie sięga góry okna).
func open_tab(key: String, smooth := true) -> void:
	if _tabs.has(key):
		_page.to_section(key, smooth)
		_set_tab(key)


func _set_tab(key: String) -> void:
	if key != tab:
		tab = key
		_sync_tabs()


func _sync_tabs() -> void:
	for k: String in _tabs:
		var ids := ids_of(k)
		var own := 0
		var buyable := false
		for id in ids:
			own += int(_state(id) == &"carved")
			buyable = buyable or _can_buy(id)
		(_tabs[k] as StaffFileTab).apply(own, ids.size(), buyable, k == tab)
		_page.set_head(k, "%s %d/%d" % [StaffFileBits.branch_name(k), own, ids.size()])


## Cel samouczka `scar_perk_open` = tylko dostępne wiersze, które widać w całości.
func _mark_view() -> void:
	for id: String in _rows:
		var r: StaffFileRow = _rows[id]
		r.remove_from_group(&"hint_scar_perk_open")
		if r.state == &"open" and _page.in_view(id):
			TutorialHint.tag(r, "scar_perk_open")


func _sync(animate: bool) -> void:
	_scars.text = str(int(_tree.get("scars", 0)))
	_reset_btn.disabled = not _can_buy("__reset")
	_sync_tabs()
	for id: String in _rows:
		(_rows[id] as StaffFileRow).apply(_nodes[id], _need(id), _short(id), _why(id), _option(id), animate)
	_page.arrange()
	_mark_view()


# --- wejście na ekran ---

## Teczka wjeżdża na biurko, zakładki wysuwają się spod arkusza, spada zdjęcie, na koniec firma przybija widoczne
## odciski jeden po drugim.
func _enter() -> void:
	_folder.position.y = ScreenFit.DESIGN.y
	var tw := create_tween()
	tw.tween_property(_folder, "position:y", 0.0, IN_SHEET_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var i := 0
	for k: String in _tabs:
		var t: Control = _tabs[k]
		t.position.x = TAB_X - TAB_W
		var tt := t.create_tween()
		tt.tween_interval(IN_SHEET_S * 0.7 + i * IN_TAB_STEP)
		tt.tween_property(t, "position:x", TAB_X, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		i += 1
	var pt := create_tween()
	for c: Control in [_photo, _box]:
		c.modulate.a = 0.0
	_photo.scale = Vector2.ONE * 1.16
	pt.tween_interval(IN_SHEET_S * 0.8)
	pt.tween_property(_photo, "scale", Vector2.ONE, IN_PHOTO_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pt.parallel().tween_property(_photo, "modulate:a", 1.0, IN_PHOTO_S * 0.6)
	pt.tween_callback(_shake)
	pt.tween_property(_box, "modulate:a", 1.0, 0.1)
	var at := IN_SHEET_S + IN_PHOTO_S
	for id in _page.order():
		if _page.touches_view(id) and _state(id) == &"carved":
			(_rows[id] as StaffFileRow).stamp_in(at)
			at += IN_STAMP_STEP


func _need(id: String) -> Dictionary:
	return StaffFileBits.requirement(_nodes[id], _nodes) if _state(id) == &"locked" else {}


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
	for k: String in _rows:
		(_rows[k] as StaffFileRow).set_lit(k == id)


## Jedno kliknięcie w wiersz: kupno; kupiony perk z wyborem – następna opcja; brak zgody – licznik mignie.
func press(id: String) -> void:
	if _modal != null:
		return
	_page.reveal(id, false)  # wiersz przycięty krawędzią okna – cały na widok, zanim spadnie pieczątka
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
	elif e.is_action_pressed(&"ui_page_up"):
		_page.scroll_by(-_page.size.y * 0.8)
	elif e.is_action_pressed(&"ui_page_down"):
		_page.scroll_by(_page.size.y * 0.8)
	elif e.is_action_pressed(&"ui_up", true):
		_step_row(-1)
	elif e.is_action_pressed(&"ui_down", true):
		_step_row(1)
	elif e.is_action_pressed(&"ui_accept") and hover != "":
		press(hover)
	else:
		return
	get_viewport().set_input_as_handled()


func _step_tab(d: int) -> void:
	var keys := tab_keys()
	if not keys.is_empty():
		var key := keys[posmod(keys.find(tab) + d, keys.size())]
		set_hover(ids_of(key)[0])
		open_tab(key)


func _step_row(d: int) -> void:
	var ids := _page.order()
	if ids.is_empty():
		return
	var i := ids.find(hover)
	if i < 0:  # pierwszy krok – pierwszy wiersz otwartego działu
		i = ids.find(ids_of(tab)[0]) - d
	var id := ids[posmod(i + d, ids.size())]
	set_hover(id)
	_page.reveal(id)
	_set_tab(_tab_of(_nodes[id]))


func _close() -> void:
	GameAPI.decide({"id": "close_scar_tree"})


# --- HUD: sztandar, licznik, RESET, BACK ---

func _build_hud() -> void:
	ScreenBanner.attach(self, "UI_FILE_TITLE")
	_box = CharBits.box(Color(Pal.VOID, 0.86), Pal.INK, 3, 12)
	_box.name = "Scars"
	var sr := UiBits.hbox(12)
	sr.alignment = BoxContainer.ALIGNMENT_CENTER
	sr.add_child(UiAssets.boxed(&"icon_scar", Vector2(40, 36)))
	_scars = StaffFileBits.silk("", 32, Pal.BONE)
	sr.add_child(_scars)
	sr.add_child(StaffFileBits.silk(tr("HUD_SCARS"), 16, Pal.FLESH))
	_box.add_child(sr)
	_box.custom_minimum_size = Vector2(PHOTO.x, 64)
	_box.position = Vector2(MARGIN, PAPER_Y + PHOTO.y + 16)
	_stage.add_child(_box)
	TutorialHint.tag(_box, "scar_tree_scars")
	TutorialHint.tag(_box, "scars")
	_reset_btn = PlaqueButton.make(tr("UI_FILE_RESET"), Vector2(220, 64))
	_reset_btn.name = "Reset"
	_reset_btn.seal = false
	_reset_btn.focus_mode = Control.FOCUS_NONE
	_reset_btn.pressed.connect(_open_modal)
	TutorialHint.tag(_reset_btn, "scar_tree_reset")
	add_child(_reset_btn)
	CharBits.pin(_reset_btn, Vector2(1, 0), Vector2(-MARGIN, 24))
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
