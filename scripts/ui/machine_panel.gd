# MachinePanel – PANEL MASZYNY na całe pole gry (23.12.2026, autor: „musimy otworzyć cały panel, na cały ekran ten lewy,
# ponieważ będziemy tam stawiać kryształy oraz różne rzeczy będą musiały być wypisane … w zależności jaka maszyna,
# to będziemy mieć różny rysunek z tyłu”). Otwiera go MachinesScreen: klik wnęki albo stojącej Maszyny w spisie,
# podwójny klik Maszyny na posadzce Piwnicy.
#
# Plan: tło – ilustracja `machine_backdrop_<id>` malowana pędzlem (CharPaintStage); przed nim duża Maszyna
# (MachinePanelStage), oprawy kryształów na ramieniu (MachinePanelSockets), zasobnik u dołu (MachinePanelTray),
# z prawej druk KARTA MASZYNY (MachineSheet – pole stempla buduje). Stojąca sztuka: ROZBIERZ pod oprawą.
# U góry sztandar z nazwą i przełącznik ‹ n / 12 › (strzałki klawiatury też), pod sztandarem powrót do spisu.
#
# Kryształ: klik w przegródkę → wolna oprawa świeci → klik w oprawę = `insert_crystal`. Wyjmowania logika nie ma.
# Dane dostaje w słowniku od MachinesScreen (`panel_data`): def, no, total, act, inst, known, inserts, dismantle, stock.
# Wejście: wnęka rośnie do całego pola, karta wsuwa się z prawej, Maszyna spada, oprawy wyskakują po kolei, zasobnik
# wysuwa się z dołu; wyjście – odwrotnie, krócej. „Ogranicz ruch” – od razu stan końcowy (tło przenika).
class_name MachinePanel
extends Control

signal back_requested
signal step_requested(dir: int)
signal build_requested(machine: StringName)

const DESIGN := Vector2(1548, 1080)  # ilustracja tła; pole gry jest węższe (1401 px przy 1920×1080)
const FALLBACK_BG := &"cellar_floor_v4"
const DIM := 0.26  # przygaszenie ilustracji pod treścią
const DIM_FALLBACK := 0.55
const BG_SHIFT := 130.0  # o tyle najwyżej tło jedzie w lewo – jego środek sceny (x 525) trafia za Maszynę
const STAGE_AT := Vector2(366, 782)  # podstawa Maszyny
const STAGE_SOLO_X := 384.0  # Maszyna bez oprawy – bliżej środka
const SOCKET_AT := Vector2(686, 470)  # środek pierwszej oprawy
const ARM_BITE := 48.0  # ramię wchodzi w bryłę co najmniej tyle poniżej jej góry
const ARM_DROP := 56.0
const SHEET_RIGHT := 28.0
const TRAY_AT := Vector2(16, 846)
const BACK_AT := Vector2(24, 136)
const NAV_AT := Vector2(612, 46)
const NAV_W := 200.0
const DISMANTLE_GAP := 16.0
const GROW_S := 0.3
const LEAVE_S := 0.2
const SWITCH_PAINT := 1.35  # przełączanie: tło maluje się trochę szybciej niż przy wejściu
const FRAME := 4.0

var data: Dictionary = {}
var leaving := false

var _win: Control  # rosnące okno; `_root` w nim stoi w miejscu
var _root: Control
var _frame: Control
var _paint: CharPaintStage
var _dim: ColorRect
var _stage: MachinePanelStage
var _sockets: MachinePanelSockets
var _tray: MachinePanelTray
var _sheets: Control
var _sheet: MachineSheet
var _banner: ScreenBanner
var _count: Label
var _dismantle: PlaqueButton
var _sheet_sig := ""
var _gem_sig := ""
var _bg_id := &""
var _tw: Tween


func _init() -> void:
	name = "MachinePanel"
	mouse_filter = Control.MOUSE_FILTER_STOP


## Pierwsze pokazanie w polu rozmiaru `field`; `from` – prostokąt (px lokalne), z którego rośnie (pusty: od razu całe).
func open(field: Vector2, d: Dictionary, from := Rect2()) -> void:
	size = field
	data = d
	_build()
	_show_backdrop(false)
	_fill(0)
	if Settings.reduce_motion:
		return
	var t0 := 0.0
	if from.has_area():
		_grow(from, Rect2(Vector2.ZERO, size), GROW_S)
		t0 = GROW_S * 0.5
	_sheet.enter_side(t0)
	_stage.drop(t0 + 0.1)
	_sockets.enter(t0 + 0.3)
	_tray.enter(t0 + 0.2)


func _build() -> void:
	_win = _box(self, "Window", size)
	_win.clip_contents = true
	_root = _box(_win, "Content", size)
	_root.add_child(LevelPaper.rect(Rect2(Vector2.ZERO, size), Pal.VOID_DEEP))
	_paint = CharPaintStage.new()
	_paint.position.x = -clampf(DESIGN.x - size.x, 0.0, BG_SHIFT)
	_paint.size = Vector2(maxf(DESIGN.x, size.x), maxf(DESIGN.y, size.y))
	_paint.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_root.add_child(_paint)
	_dim = LevelPaper.rect(Rect2(Vector2.ZERO, size), Color(Pal.VOID_DEEP, DIM))
	_root.add_child(_dim)
	_sockets = MachinePanelSockets.new()
	_sockets.socket_pressed.connect(_on_socket)
	_stage = MachinePanelStage.new()
	_tray = MachinePanelTray.new()
	_tray.picked.connect(_on_crystal)
	_sheets = _box(_root, "Sheets", size)
	_root.add_child(_sockets)  # ramię oprawy chowa się za bryłą
	_root.add_child(_stage)
	_root.add_child(_tray)
	_banner = ScreenBanner.attach(_root, "")
	_dismantle = PlaqueButton.make("", Vector2(0, 64))
	_dismantle.name = "Dismantle"
	_dismantle.focus_mode = Control.FOCUS_NONE
	_dismantle.seal = false
	_dismantle.pressed.connect(_on_dismantle)
	_dismantle.resized.connect(_place_dismantle)
	_root.add_child(_dismantle)
	var back := ArrowButton.back("UI_MPANEL_BACK")
	back.focus_mode = Control.FOCUS_NONE
	back.position = BACK_AT
	back.pressed.connect(func() -> void: back_requested.emit())
	_root.add_child(back)
	_build_nav()
	_frame = _box(self, "Frame", size)
	_frame.draw.connect(_draw_frame)
	_place()


static func _box(parent: Node, id: String, s: Vector2) -> Control:
	var c := Control.new()
	c.name = id
	c.size = s
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## Zapas wysokości pola ponad projekt (aspect expand) – dół układu trzyma się dolnej krawędzi.
func _dy() -> float:
	return maxf(0.0, size.y - DESIGN.y)


func _build_nav() -> void:
	var nav := _box(_root, "Nav", Vector2(NAV_W, 64))
	nav.position = NAV_AT
	for dir: int in [-1, 1]:
		var b := ArrowButton.step(dir > 0, "UI_MPANEL_NEXT" if dir > 0 else "UI_MPANEL_PREV")
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(NAV_W - b.size.x if dir > 0 else 0.0, 0)
		b.pressed.connect(func() -> void: step_requested.emit(dir))
		nav.add_child(b)
	_count = UiBits.label("", &"LabelLabel", Pal.BONE)
	_count.size = Vector2(NAV_W, 64)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	_count.add_theme_constant_override(&"outline_size", 8)
	nav.add_child(_count)


func _place() -> void:
	var x := STAGE_AT.x if _slots() > 0 else STAGE_SOLO_X
	_stage.settle(Vector2(x, STAGE_AT.y + _dy()))
	_tray.settle(TRAY_AT + Vector2(0, _dy()))
	_sockets.position = SOCKET_AT + Vector2(0, _dy())


# --- treść ---------------------------------------------------------------------------------------------------------

func def() -> MachineDef:
	return data["def"] as MachineDef


func inst() -> Dictionary:
	return data["inst"]


func sheet() -> MachineSheet:
	return _sheet


func stamping() -> bool:
	return is_instance_valid(_sheet) and _sheet.stamping


## Następna Maszyna; `dir` – z której strony wjeżdża.
func switch_to(d: Dictionary, dir: int) -> void:
	data = d
	_place()
	_show_backdrop(true)
	_fill(dir)
	_stage.slide(dir)
	_sockets.enter(0.12)


## Odświeżenie danych bez ruchu – przebudowuje tylko to, co się zmieniło.
func sync(d: Dictionary) -> void:
	if leaving or stamping():
		return
	data = d
	if _sheet_key() != _sheet_sig:
		_show_sheet(0, true)
	if _gem_key() != _gem_sig:
		if _sockets.busy:  # kamień w locie – na razie sama liczba w zasobniku
			_fill_tray()
		else:
			_fill_gems()
	_fill_dismantle()


func _sheet_key() -> String:
	var a: Dictionary = data["act"]
	var i := inst()
	return str([def().id, i.get("id", -1), i.get("cycles", 0), i.get("last_loot", {}), i.get("crystal", ""),
		i.get("p_survive", 0.0), a.get("cost", {}), a.get("enabled", false), a.get("why_disabled", ""), data["known"]])


func _gem_key() -> String:
	return str([def().id, inst().get("id", -1), inst().get("crystal", ""), data["stock"],
		(data["inserts"] as Dictionary).keys()])


func _fill(dir: int) -> void:
	_banner.set_title(def().name_key if bool(data["known"]) else "???")
	_count.text = tr("UI_MPANEL_COUNT_FMT").format({"n": data["no"], "total": data["total"]})
	_stage.setup(def(), inst().is_empty() and (data["act"] as Dictionary).is_empty())
	_show_sheet(dir)
	_tray.selected = &""
	_fill_gems()
	_fill_dismantle()


func _show_sheet(dir: int, rebuild := false) -> void:
	_sheet_sig = _sheet_key()
	for old: Node in _sheets.get_children():
		if old == _sheet and not rebuild:
			(old as MachineSheet).retire()
		else:
			_sheets.remove_child(old)
			old.queue_free()
	_sheet = MachineSheet.new()
	_sheets.add_child(_sheet)
	_sheet.setup(def(), int(data["sheet_no"]), data["act"], inst(), bool(data["known"]))
	_sheet.position = Vector2(size.x - SHEET_RIGHT - MachineSheet.SIZE.x,
		roundf((size.y - MachineSheet.SIZE.y) * 0.5) - 4)
	_sheet.stamped.connect(func() -> void:
		_sheet.stamping = false
		build_requested.emit(def().id))
	if dir != 0:
		_sheet.enter(false)


func _slots() -> int:
	return int(inst().get("crystal_slots", def().crystal_slots))


func _fill_gems() -> void:
	_gem_sig = _gem_key()
	var i := inst()
	_sockets.arm_dy = clampf(STAGE_AT.y + _stage.top_y() + ARM_BITE - SOCKET_AT.y, 0.0, ARM_DROP)
	_sockets.setup(_slots(), StringName(str(i.get("crystal", ""))), not i.is_empty(), def().family)
	_fill_tray()
	_sockets.armed = _tray.selected != &""


func _fill_tray() -> void:
	_tray.setup(def().family, data["stock"], data["inserts"], _slots() > 0)


func _fill_dismantle() -> void:
	var a: Dictionary = data["dismantle"]
	_dismantle.visible = not a.is_empty()
	if a.is_empty():
		return
	var refund := int((a.get("preview", {}) as Dictionary).get("refund_scrap", 0))
	_dismantle.text = tr("UI_DISMANTLE_FMT").format({"n": refund}) if refund > 0 else tr("UI_MPANEL_DISMANTLE")
	_dismantle.disabled = not bool(a.get("enabled", false))
	_dismantle.tooltip_text = tr("WHY_%s" % str(a.get("why_disabled", "busy")).to_upper()) if _dismantle.disabled else ""
	_dismantle.reset_size()
	_place_dismantle()


func _place_dismantle() -> void:
	_dismantle.position = Vector2(roundf(_sockets.position.x - _dismantle.size.x * 0.5),
		_sockets.position.y + _sockets.bottom() + DISMANTLE_GAP)


func _show_backdrop(over: bool) -> void:
	var id := StringName("machine_backdrop_%s" % def().id)
	var own := UiAssets.has_file(id)
	if not own:
		id = FALLBACK_BG
	_dim.color.a = DIM if own else DIM_FALLBACK
	if id == _bg_id:
		return
	_bg_id = id
	if over:
		_paint.speed = SWITCH_PAINT
		_paint.paint_over(id, Vector2i(DESIGN))
	else:
		_paint.paint_art(id, Vector2i(DESIGN))


# --- kryształy i rozbiórka --------------------------------------------------------------------------------------------

func _on_crystal(id: StringName) -> void:
	if _sockets.busy or stamping():
		return
	if not (data["inserts"] as Dictionary).has(id):
		_tray.deny(id)
		return
	AudioHub.play("ui_click")
	_tray.selected = &"" if _tray.selected == id else id
	_sockets.armed = _tray.selected != &""


func _on_socket(i: int) -> void:
	if _sockets.busy or stamping():
		return
	var id := _tray.selected
	if id == &"" or not _sockets.free_socket(i):
		_sockets.deny(i)
		return
	var a: Dictionary = (data["inserts"] as Dictionary).get(id, {})
	var from := _tray.gem_center(id)
	var r := GameAPI.decide({"id": "insert_crystal", "params": a.get("params", {})})
	if not bool(r.get("ok", false)):
		_sockets.deny(i)
		return
	_tray.selected = &""
	_sockets.fly_in(i, id, from, bool((r.get("result", {}) as Dictionary).get("brittle", false)))


## Ręka trzyma kryształ – Esc najpierw go odkłada.
func drop_crystal() -> bool:
	if _tray.selected == &"":
		return false
	_tray.selected = &""
	_sockets.armed = false
	return true


func _on_dismantle() -> void:
	if _sockets.busy or stamping():
		return
	GameAPI.decide({"id": "dismantle", "params": (data["dismantle"] as Dictionary).get("params", {})})


# --- wejście i wyjście ------------------------------------------------------------------------------------------------

func _set_window(r: Rect2) -> void:
	_win.position = r.position
	_win.size = r.size
	_root.position = -r.position
	_frame.position = r.position
	_frame.size = r.size
	_frame.queue_redraw()


func _draw_frame() -> void:
	if _frame.size.is_equal_approx(size):
		return
	var r := Rect2(Vector2.ZERO, _frame.size)
	_frame.draw_rect(r.grow(FRAME * 0.5), Pal.INK, false, FRAME * 2.0)
	_frame.draw_rect(r, Pal.BONE_SHADE, false, FRAME)


func _grow(from: Rect2, to: Rect2, s: float) -> void:
	if _tw != null:
		_tw.kill()
	_set_window(from)
	_tw = create_tween()
	_tw.tween_method(func(k: float) -> void:
		var a := from.position.lerp(to.position, k)
		_set_window(Rect2(a.round(), (from.end.lerp(to.end, k) - a).round())), 0.0, 1.0, s) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Zamknięcie: karta wysuwa się w prawo, okno kurczy się do `to`, potem węzeł znika.
func leave(to: Rect2) -> void:
	if leaving:
		return
	leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Settings.reduce_motion or not to.has_area():
		visible = false
		queue_free()
		return
	_sheet.leave_side(LEAVE_S)
	_grow(Rect2(Vector2.ZERO, size), to, LEAVE_S * 1.4)
	_tw.tween_callback(queue_free)
