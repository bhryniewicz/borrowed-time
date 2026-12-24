# MachinePanel – PANEL STOJĄCEJ MASZYNY na całe pole gry (autor 27.12.2026: „tylko widok wejścia, jeżeli ją otwieramy
# faktycznie zbudowaną”). Otwiera go MachinesScreen: klik stojącej Maszyny w spisie albo podwójny klik Maszyny na
# posadzce Piwnicy. Dane bez stojącej sztuki (`inst` puste) – panel się nie pokazuje i prosi o powrót.
#
# Plan: tło – ilustracja `machine_backdrop_<id>` malowana pędzlem (CharPaintStage); z lewej duża Maszyna
# (MachinePanelStage), pod nią ROZBIERZ i rząd miniatur stojących Maszyn (MachinePanelNav); z prawej druk KARTA
# MASZYNY (MachineSheet) z gniazdami kryształów. U góry sztandar z nazwą, pod nim powrót do spisu.
#
# Kryształ: klik w oprawę wysuwa zasobnik (MachinePanelTray) → klik w kryształ = lot do oprawy, `insert_crystal`
# w chwili dotarcia, błysk, zasobnik sam się chowa. Klik poza zasobnikiem albo Esc chowa go bez zmian. Kryształ siedzi
# na stałe (logika nie zna wyjęcia ani zamiany) – klik w zajętą oprawę tylko to mówi.
# Klawisze (przed MachinesScreen): Esc przy otwartym zasobniku, strzałki – sąsiednia stojąca Maszyna.
#
# Dane w słowniku od MachinesScreen (`panel_data`): def, sheet_no, inst, inserts, dismantle, stock; reszty nie czyta.
# `step_requested(n)` – o n miejsc w kolejce stojących (kolejność snapshotu).
# Wejście: gniazdo rośnie do całego pola, karta wsuwa się z prawej, Maszyna spada, oprawy wyskakują; wyjście –
# odwrotnie, krócej. „Ogranicz ruch” – od razu stan końcowy, zasobnik i kamień przenikają.
class_name MachinePanel
extends Control

signal back_requested
signal step_requested(dir: int)

const DESIGN := Vector2(1548, 1080)  # ilustracja tła; pole gry jest węższe (1401 px przy 1920×1080)
const FALLBACK_BG := &"cellar_floor_v4"
const DIM := 0.26  # przygaszenie ilustracji pod treścią
const DIM_FALLBACK := 0.55
const BG_SHIFT := 130.0  # o tyle najwyżej tło jedzie w lewo – jego środek sceny (x 525) trafia za Maszynę
const STAGE_AT := Vector2(416, 764)  # podstawa Maszyny – środek pola na lewo od druku
const SHEET_RIGHT := 28.0
const TRAY_AT := Vector2(16, 846)
const BACK_AT := Vector2(24, 136)
const NAV_AT := Vector2(14, 956)
const DISMANTLE_Y := 846.0
const FLY_S := 0.42
const FLY_ARC := 150.0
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
var _nav: MachinePanelNav
var _catch: Control  # pod otwartym zasobnikiem: klik obok go chowa
var _tray: MachinePanelTray
var _sheets: Control
var _sheet: MachineSheet
var _banner: ScreenBanner
var _dismantle: PlaqueButton
var _bg_id := &""
var _pending: Dictionary = {}  # kryształ w locie: {gem, i, id, params}
var _tw: Tween
var _fly: Tween


func _init() -> void:
	name = "MachinePanel"
	mouse_filter = Control.MOUSE_FILTER_STOP


## Pierwsze pokazanie w polu rozmiaru `field`; `from` – prostokąt (px lokalne), z którego rośnie (pusty: od razu całe).
func open(field: Vector2, d: Dictionary, from := Rect2()) -> void:
	size = field
	data = d
	if inst().is_empty():
		visible = false
		back_requested.emit.call_deferred()
		return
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
	_sheet.sockets.enter(t0 + 0.3)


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
	_stage = MachinePanelStage.new()
	_root.add_child(_stage)
	_nav = MachinePanelNav.new()
	_nav.chosen.connect(_on_step)
	_root.add_child(_nav)
	_sheets = _box(_root, "Sheets", size)
	_banner = ScreenBanner.attach(_root, "")
	_dismantle = PlaqueButton.make("", Vector2(0, 64))
	_dismantle.name = "Dismantle"
	_dismantle.focus_mode = Control.FOCUS_NONE
	_dismantle.seal = false
	_dismantle.pressed.connect(_on_dismantle)
	_dismantle.resized.connect(_place_dismantle)
	_root.add_child(_dismantle)
	_catch = _box(_root, "Catcher", size)
	_catch.gui_input.connect(_on_outside)
	_tray = MachinePanelTray.new()
	_tray.picked.connect(_on_crystal)
	_root.add_child(_tray)
	var back := ArrowButton.back("UI_MPANEL_BACK")
	back.focus_mode = Control.FOCUS_NONE
	back.position = BACK_AT
	back.pressed.connect(func() -> void: back_requested.emit())
	_root.add_child(back)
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


func _place() -> void:
	_stage.settle(STAGE_AT + Vector2(0, _dy()))
	_nav.position = NAV_AT + Vector2(0, _dy())
	_tray.place(TRAY_AT + Vector2(0, _dy()))


# --- treść ---------------------------------------------------------------------------------------------------------

func def() -> MachineDef:
	return data["def"] as MachineDef


func inst() -> Dictionary:
	return data["inst"]


func sheet() -> MachineSheet:
	return _sheet


## Sąsiednia stojąca Maszyna; znak `dir` – z której strony wjeżdża.
func switch_to(d: Dictionary, dir: int) -> void:
	_finish_flight()
	close_tray()
	data = d
	if inst().is_empty():
		back_requested.emit.call_deferred()
		return
	_place()
	_show_backdrop(true)
	_fill(dir)
	_stage.slide(dir)
	_sheet.sockets.enter(0.12)


## Nowe dane bez ruchu; w trakcie lotu i osadzania gniazda i zasobnik czekają na jego koniec.
func sync(d: Dictionary) -> void:
	if leaving or _sheet == null or (d["inst"] as Dictionary).is_empty():
		return
	data = d
	_sheet.update(inst())
	if not _busy():
		_tray.setup(def().family, data["stock"])
	_fill_nav()
	_fill_dismantle()


func _fill(dir: int) -> void:
	_banner.set_title(def().name_key)
	_stage.setup(def())
	_show_sheet(dir)
	_tray.setup(def().family, data["stock"])
	_fill_nav()
	_fill_dismantle()


func _show_sheet(dir: int) -> void:
	for old: Node in _sheets.get_children():
		if old == _sheet:
			(old as MachineSheet).retire()
		else:
			_sheets.remove_child(old)
			old.queue_free()
	_sheet = MachineSheet.new()
	_sheets.add_child(_sheet)
	_sheet.setup(def(), int(data["sheet_no"]), inst())
	_sheet.position = Vector2(size.x - SHEET_RIGHT - MachineSheet.SIZE.x,
		roundf((size.y - MachineSheet.SIZE.y) * 0.5) - 4)
	_sheet.sockets.pressed.connect(_on_socket)
	_sheet.sockets.settled.connect(_on_settled)
	if dir != 0:
		_sheet.enter()


func _fill_nav() -> void:
	_nav.setup(Run.snapshot().get("machines", []) if Run.is_alive else [], int(inst()["id"]))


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
	_dismantle.position = Vector2(roundf(STAGE_AT.x - _dismantle.size.x * 0.5), DISMANTLE_Y + _dy())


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

func _busy() -> bool:
	return not _pending.is_empty() or _sheet.sockets.busy


func tray_open() -> bool:
	return _tray != null and _tray.is_open


## Klik w oprawę: zasobnik dla pierwszej wolnej (kryształy wchodzą po kolei) albo informacja o zajętej.
func _on_socket(i: int) -> void:
	if leaving or _busy():
		return
	AudioHub.play("ui_click")
	var full := _sheet.sockets.occupied(i)
	_sheet.sockets.active = i if full else _sheet.sockets.next_free()
	_catch.mouse_filter = Control.MOUSE_FILTER_STOP
	_tray.open(full)


## Chowa zasobnik bez zmian; false – nie był otwarty.
func close_tray() -> bool:
	if not tray_open():
		return false
	_catch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.close()
	if not _busy():
		_sheet.sockets.active = -1
	return true


## Nazwa z czasu „kryształu w ręku” – używa jej MachinesScreen (Esc); do usunięcia razem z tamtym wywołaniem.
func drop_crystal() -> bool:
	return close_tray()


func _on_outside(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and not _busy():
		close_tray()


## Klik w kryształ: kamień wylatuje z przegródki do oprawy.
func _on_crystal(id: StringName) -> void:
	if leaving or _busy() or not tray_open():
		return
	var a: Dictionary = (data["inserts"] as Dictionary).get(id, {})
	var i := _sheet.sockets.next_free()
	if a.is_empty() or i < 0 or _tray.locked:
		_tray.deny(id)
		return
	AudioHub.play("ui_click")
	var from := Rect2(_tray.gem_center(id) - MachinePanelTray.GEM * 0.5, MachinePanelTray.GEM)
	_pending = {"i": i, "id": id, "params": a.get("params", {})}
	if Settings.reduce_motion:
		_land()
		return
	_tray.take(id)
	var g := UiAssets.boxed(StringName("icon_crystal_%s" % id), from.size)
	g.name = "FlyingGem"
	_root.add_child(g)
	_pending["gem"] = g
	var to := _sheet.sockets.gem_rect(i)
	var base := _root.get_global_transform().affine_inverse()
	_fly = create_tween()
	_fly.tween_method(func(k: float) -> void:
		var mid := from.get_center().lerp(to.get_center(), k) - Vector2(0, sin(k * PI) * FLY_ARC)
		g.scale = Vector2.ONE * lerpf(1.0, to.size.x / from.size.x, k)
		g.position = (base * (mid - from.size * g.scale * 0.5)).round(), 0.0, 1.0, FLY_S) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fly.tween_callback(_land)


## Kamień dotarł: decyzja w grze (ona też gra dźwięk osadzenia), błysk w oprawie, zasobnik się chowa.
func _land() -> void:
	var p := _pending
	_pending = {}
	if p.has("gem"):
		(p["gem"] as Node).queue_free()
	var r := GameAPI.decide({"id": "insert_crystal", "params": p["params"]})
	if bool(r.get("ok", false)):
		_sheet.sockets.land(p["i"], p["id"], bool((r.get("result", {}) as Dictionary).get("brittle", false)))
	else:
		_sheet.sockets.deny(p["i"])
	close_tray()


## Lot przerwany wyjściem albo zmianą Maszyny – kryształ i tak trafia do oprawy.
func _finish_flight() -> void:
	if _pending.is_empty():
		return
	_fly.kill()
	_land()


func _on_settled() -> void:
	_sheet.update(inst())
	_tray.setup(def().family, data["stock"])


func _on_dismantle() -> void:
	if _busy():
		return
	GameAPI.decide({"id": "dismantle", "params": (data["dismantle"] as Dictionary).get("params", {})})


func _on_step(delta: int) -> void:
	if not leaving and not _busy():
		step_requested.emit(delta)


## Dziecko dostaje wejście przed MachinesScreen: Esc najpierw chowa zasobnik, strzałki chodzą tylko po stojących.
func _input(e: InputEvent) -> void:
	if leaving or _sheet == null or not is_visible_in_tree() or e.is_echo():
		return
	if e.is_action_pressed(&"ui_cancel") and tray_open():
		get_viewport().set_input_as_handled()
		if not _busy():
			close_tray()
	elif e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_right"):
		get_viewport().set_input_as_handled()
		if _nav.count() > 1:
			_on_step(1 if e.is_action_pressed(&"ui_right") else -1)


func _exit_tree() -> void:
	if not _pending.is_empty():  # ekran zniknął w pół lotu – gracz już wybrał
		GameAPI.decide({"id": "insert_crystal", "params": _pending["params"]})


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
	_finish_flight()
	leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _sheet == null or Settings.reduce_motion or not to.has_area():
		visible = false
		queue_free()
		return
	_sheet.leave_side(LEAVE_S)
	_grow(Rect2(Vector2.ZERO, size), to, LEAVE_S * 1.4)
	_tw.tween_callback(queue_free)
