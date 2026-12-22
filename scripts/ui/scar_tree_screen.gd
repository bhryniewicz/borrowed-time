# AKTA PRACOWNIKA (dawne Drzewo Blizn; iteracja autora 22.12.2026) – trwałe ulepszenia jako segregator Undevil Inc.
# Nazwa ekranu w logice bez zmian: `scar_tree` (akcje `open_scar_tree`, `close_scar_tree`, `buy_perk`, `reset_tree`,
# `choose_perk_option`). Jeden dział (gałąź perków; zbiegi = Aneksy, ostatnia klauzula razem z Paktami) = jedna
# kartka DRUK 6-n bez przewijania; działy wybiera się języczkami z samą ikoną (nazwa i opis w dymku), a kartki
# wertują się (StaffFileSheet). Zablokowane wpisy są utajnione: widać tylko najbliższe (cena i warunek zawsze jawne;
# StaffFileBits.plan, StaffFileVeil).
# Zakup = JEDNO kliknięcie w wiersz, potwierdzone uderzeniem pieczątki. Pomyłka nic nie kosztuje – mały RESET
# przy Udziałach oddaje wszystko (okno potwierdzenia). Klawiatura / pad: góra–dół wiersz, lewo–prawo (PageUp /
# PageDown) kartka, zatwierdź = kup, anuluj = wróć. UI nic nie liczy.
class_name ScarTreeScreen
extends Control

## Kolejność znanych gałęzi; nieznane gałęzie ze snapshotu dopisują się na końcu same.
const BRANCH_ORDER: Array[String] = ["hourglass", "machines", "draftsman", "victims", "helpers", "gamble", "junction",
	"pact"]
const GROUP := {"capstone": "pact"}  # gałąź bez własnej zakładki → zakładka
const MARGIN := 32.0
# siatka ekranu (px): góra zdjęcia = góra kartki, dół WRÓĆ = dół kartki, zdjęcie i kwit = kolumna 32…432
const PAPER := Rect2(487, 216, 1292, 814)  # widoczna kartka
const PAGE_AT := Vector2(484, 204)  # PAPER bez marginesu grafiki kartki (3, 12)
const FOLDER := Rect2(445, 174, 1377, 898)  # z marginesem 24 px na cień; okładka 469…1798 × 198…1048
const PHOTO := Vector2(400, 493)
const COL_GAP := 24.0
const TAB := Vector2(112, 84)
const TAB_X := 1776.0
const TABS := Vector2(8, 760)  # zakładki: odstęp od góry kartki, wysokość pasa (kończą się nad zagiętym rogiem)
const TAB_PITCH := 95.0
const TIP_W := 460.0
const RESET_TIP_W := 400.0
const SHAKE_PX := 5.0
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
var _account: StaffFileAccount
var _tip: Control
var _modal: StaffFileReset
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
	var first := _first_open()
	open_tab(_tab_of(_nodes[first]) if first != "" else tab_keys()[0], false)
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
	for k in tab_keys():
		for id in ids_of(k):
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
	var pitch := minf(TAB_PITCH, floorf(TABS.y / maxf(1.0, keys.size())))
	var top := PAPER.position.y + TABS.x
	for i in keys.size():
		var t := StaffFileTab.new(keys[i], Vector2(TAB.x, pitch - TAB_PITCH + TAB.y))
		t.position = Vector2(TAB_X, top + i * pitch)
		t.shape = i
		t.picked.connect(_on_tab)
		t.pointed.connect(_on_tab_point)
		_folder.add_child(t)
		_tabs[keys[i]] = t
	var back := UiAssets.boxed(&"staff_file_folder", FOLDER.size, false)
	back.position = FOLDER.position
	_folder.add_child(back)
	_page = StaffFileSheet.new()
	_page.position = PAGE_AT
	_page.turned.connect(_on_turned)
	_folder.add_child(_page)
	for i in keys.size():
		var list: Array[StaffFileRow] = []
		for id in ids_of(keys[i]):
			var r := StaffFileRow.new(id, StaffFilePage.ROWS.size.x, StringName(str(_nodes[id]["icon_id"])),
				StaffFileBits.action_word(keys[i]))
			r.hovered.connect(_on_row_hover.bind(id))
			r.picked.connect(press)
			r.stamped.connect(_shake)
			TutorialHint.tag(r, "perk_%s" % id)
			list.append(r)
			_rows[id] = r
		_page.add_page(StaffFilePage.new(keys[i], i + 1, list))
	TutorialHint.tag(_page, "perk_root")  # samouczek FIRST_SCAR_TREE: krok „od czego zacząć” = cała kartka
	_photo = UiAssets.boxed(&"staff_file_photo", PHOTO)
	_photo.name = "Photo"
	_photo.position = Vector2(MARGIN, PAPER.position.y)
	_photo.pivot_offset = PHOTO * 0.5
	_stage.add_child(_photo)


# --- działy i języczki ---

func _on_tab(key: String) -> void:
	if _modal == null:
		open_tab(key)


## Otwiera kartkę działu (wertowanie, gdy `smooth`).
func open_tab(key: String, smooth := true) -> void:
	if not _tabs.has(key) or key == tab:
		return
	tab = key
	set_hover("")
	_hide_tip()
	for k: String in _tabs:
		(_tabs[k] as StaffFileTab).set_active(k == key)
	if smooth:
		AudioHub.play("card_flip")
	_page.show_page(key, smooth)
	_mark_view()


## Kartka leży na wierzchu: odsłania wpisy odblokowane, gdy nie było jej widać.
func _on_turned(key: String) -> void:
	for id in ids_of(key):
		(_rows[id] as StaffFileRow).play_fresh(0.1)


## Dymek języczka: nazwa działu, opis i postęp. Dopóki coś jest utajnione, zamiast sumy stoi „?”.
func _on_tab_point(key: String, on: bool) -> void:
	_hide_tip()
	if not on or _modal != null:
		return
	var ids := ids_of(key)
	var own := ids.filter(func(id: String) -> bool: return _state(id) == &"carved").size()
	var secret := ids.any(func(id: String) -> bool: return _state(id) == &"locked")
	var tip := StaffFileBits.tip(StaffFileBits.branch_name(key), tr("UI_FILE_TIP_" + key.to_upper()),
		tr("UI_FILE_TIP_OWNED_FMT").format({"n": own, "max": "?" if secret else str(ids.size())}), TIP_W)
	_show_tip("TabTip", tip)
	_place_tip(Vector2(TAB_X + StaffFileTab.HIDDEN - 12.0 - tip.size.x, (_tabs[key] as Control).position.y))


## Dymek RESETU: ile Udziałów wróci (podgląd akcji) albo dlaczego nie można.
func _on_reset_point(on: bool) -> void:
	_hide_tip()
	if not on or _modal != null:
		return
	var a: Dictionary = _buys.get("__reset", {})
	var text := tr("UI_FILE_RESET_TIP_FMT").format({"n": int((a.get("preview", {}) as Dictionary).get("refund", 0))})
	if not bool(a.get("enabled", false)):
		text = tr("WHY_" + str(a.get("why_disabled", "no_perks")).to_upper())
	_show_tip("ResetTip", StaffFileBits.tip(tr("UI_FILE_RESET"), text, "", RESET_TIP_W))
	_place_tip(_account.position + _account.reset.position + Vector2(_account.reset.size.x + 12.0, 0))


func _show_tip(tip_name: String, tip: Control) -> void:
	_tip = tip
	_tip.name = tip_name
	_stage.add_child(_tip)
	_tip.reset_size()


func _place_tip(at: Vector2) -> void:
	_tip.position = Vector2(at.x, minf(at.y, ScreenFit.DESIGN.y - MARGIN - _tip.size.y)).round()


func _hide_tip() -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null


## Cel samouczka `scar_perk_open` = tylko dostępne wiersze otwartej kartki.
func _mark_view() -> void:
	for id: String in _rows:
		var r: StaffFileRow = _rows[id]
		r.remove_from_group(&"hint_scar_perk_open")
		if r.state == &"open" and _tab_of(_nodes[id]) == tab:
			TutorialHint.tag(r, "scar_perk_open")


func _sync(animate: bool) -> void:
	_account.show_value(int(_tree.get("scars", 0)), animate)
	_account.reset.disabled = not _can_buy("__reset")
	for k in tab_keys():
		var ids := ids_of(k)
		var plan := StaffFileBits.plan(ids, _nodes)
		var shown: Array[String] = []
		for id in ids:
			(_rows[id] as StaffFileRow).apply(_nodes[id], _need(id), _short(id), _why(id), _option(id), animate, k == tab)
			if _state(id) != &"locked" or (plan["veiled"] as Array).has(id):
				shown.append(id)
		for id in (_page.pages[k] as StaffFilePage).arrange(shown, bool(plan["more"])):
			if animate and k == tab and not Settings.reduce_motion:
				(_rows[id] as StaffFileRow).fade_in()
	_mark_view()


# --- wejście na ekran ---

## Segregator wjeżdża na biurko, języczki wysuwają się spod okładki, spada zdjęcie i kwit konta, na koniec firma
## przybija odciski na kartce jeden po drugim.
func _enter() -> void:
	_folder.position.y = ScreenFit.DESIGN.y
	var tw := create_tween()
	tw.tween_property(_folder, "position:y", 0.0, IN_SHEET_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var i := 0
	for k: String in _tabs:
		if k == tab:  # otwarty języczek leży na kartce – jedzie razem z nią
			continue
		var t: Control = _tabs[k]
		t.position.x = TAB_X - TAB.x
		var tt := t.create_tween()
		tt.tween_interval(IN_SHEET_S * 0.7 + i * IN_TAB_STEP)
		tt.tween_property(t, "position:x", TAB_X, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		i += 1
	var pt := create_tween()
	for c: Control in [_photo, _account]:
		c.modulate.a = 0.0
	_photo.scale = Vector2.ONE * 1.16
	pt.tween_interval(IN_SHEET_S * 0.8)
	pt.tween_property(_photo, "scale", Vector2.ONE, IN_PHOTO_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pt.parallel().tween_property(_photo, "modulate:a", 1.0, IN_PHOTO_S * 0.6)
	pt.tween_callback(_shake)
	pt.tween_property(_account, "modulate:a", 1.0, 0.1)
	var at := IN_SHEET_S + IN_PHOTO_S
	for id in _page.page().shown:
		if _state(id) == &"carved":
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
	if _can_buy(id):
		GameAPI.decide({"id": "buy_perk", "params": {"perk": id}})
	elif _state(id) == &"carved":
		_next_option(id)
	elif _state(id) == &"poor":
		_account.blink()


func _next_option(id: String) -> void:
	var opts: Array = _options.get(id, [])
	var i := -1
	for k in opts.size():
		if str(opts[k]["params"]["option"]) == str((opts[k]["preview"] as Dictionary).get("current", "")):
			i = k
	if not opts.is_empty():
		GameAPI.decide({"id": "choose_perk_option", "params": opts[(i + 1) % opts.size()]["params"]})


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
	elif e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_page_up"):
		_step_tab(-1)
	elif e.is_action_pressed(&"ui_right") or e.is_action_pressed(&"ui_page_down"):
		_step_tab(1)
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
		open_tab(keys[posmod(keys.find(tab) + d, keys.size())])
		_step_row(1)


func _step_row(d: int) -> void:
	var ids := _page.page().shown
	if ids.is_empty():
		return
	var i := ids.find(hover)
	set_hover(ids[posmod(i + d, ids.size()) if i >= 0 else 0])


func _close() -> void:
	GameAPI.decide({"id": "close_scar_tree"})


# --- HUD: sztandar, konto z RESETEM, strzałka wstecz ---

func _build_hud() -> void:
	ScreenBanner.attach(self, "UI_FILE_TITLE")
	_account = StaffFileAccount.new()
	_account.position = Vector2(MARGIN - 3.0, PAPER.position.y + PHOTO.y + COL_GAP - 12.0)  # margines grafiki kwitu
	_account.reset.pressed.connect(_open_modal)
	_account.reset.mouse_entered.connect(_on_reset_point.bind(true))
	_account.reset.mouse_exited.connect(_on_reset_point.bind(false))
	_stage.add_child(_account)
	TutorialHint.tag(_account, "scar_tree_scars")
	TutorialHint.tag(_account, "scars")
	TutorialHint.tag(_account.reset, "scar_tree_reset")
	var back := BackButton.create()
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_close)
	back.position = Vector2(MARGIN, PAPER.end.y - BackButton.FACE)
	_stage.add_child(back)


# --- okno resetu ---

func _open_modal() -> void:
	var a: Dictionary = _buys.get("__reset", {})
	if _modal != null or not bool(a.get("enabled", false)):
		return
	set_hover("")
	_hide_tip()
	_modal = StaffFileReset.new(a.get("preview", {}))
	_modal.cancelled.connect(_close_modal)
	_modal.confirmed.connect(func() -> void:
		_close_modal()
		GameAPI.decide({"id": "reset_tree"}))
	add_child(_modal)


func _close_modal() -> void:
	if _modal != null:
		_modal.queue_free()
		_modal = null
