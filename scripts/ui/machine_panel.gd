# MachinePanel – PANEL STOJĄCEJ MASZYNY na całe pole gry (autor 27.12.2026: „tylko widok wejścia, jeżeli ją otwieramy
# faktycznie zbudowaną”). Otwiera go MachinesScreen: karteczka „stoi: n” w spisie albo podwójny klik Maszyny na
# posadzce Piwnicy. Osobny ekran, nie część spisu: powrót, Esc i rozbiórka prowadzą zawsze do Piwnicy.
# Dane bez stojącej sztuki (`inst` puste) – panel się nie pokazuje i prosi o powrót.
#
# Plan: tło – ilustracja `machine_backdrop_<id>`, od razu gotowa; z lewej duża Maszyna
# (MachinePanelStage), po jej bokach strzałki do sąsiednich stojących Maszyn (MachinePanelNav); z prawej druk KARTA
# MASZYNY (MachineSheet) z gniazdami kryształów i pozycją ROZBIÓRKA na dole. U góry sztandar z nazwą, powrót do Piwnicy
# w lewym dolnym rogu (to samo miejsce co w Ustawieniach).
#
# Kryształ: klik w oprawę wysuwa zasobnik (MachinePanelTray) → klik w kryształ = lot do oprawy, `insert_crystal`
# w chwili dotarcia, błysk, zasobnik sam się chowa. Klik poza zasobnikiem albo Esc chowa go bez zmian. Kryształ siedzi
# na stałe (logika nie zna wyjęcia ani zamiany) – klik w zajętą oprawę tylko to mówi.
# Klawisze (przed MachinesScreen): Esc przy otwartym zasobniku albo pytaniu o rozbiórkę, strzałki – sąsiednia stojąca.
#
# NAPRAW na druku (29.12.2026): `repair_machine`, potem odcisk na polu.
# Dane w słowniku od MachinesScreen (`panel_data`): def, sheet_no, inst, inserts, dismantle, move, repair, stock.
# `step_requested(n)` – o n miejsc w kolejce stojących (kolejność snapshotu).
# Wejście: tło i sztandar od razu, druk wsuwa się z prawej, Maszyna spada; wyjście – przejście zakładki do
# Piwnicy. Zmiana Maszyny: tło od razu, stary druk zjeżdża w dół, nowy wsuwa się z prawej.
# „Ogranicz ruch” – od razu stan końcowy, druk, zasobnik i kamień przenikają.
class_name MachinePanel
extends Control

signal back_requested
signal step_requested(dir: int)
signal move_requested(inst: int)

const DESIGN := Vector2(1548, 1080)  # ilustracja tła; pole gry jest węższe (1401 px przy 1920×1080)
const FALLBACK_BG := &"cellar_floor_v4"
const DIM := 0.26  # przygaszenie ilustracji pod treścią
const DIM_FALLBACK := 0.55
const BG_SHIFT := 130.0  # o tyle najwyżej tło jedzie w lewo – jego środek sceny (x 525) trafia za Maszynę
const STAGE_AT := Vector2(416, 764)  # podstawa Maszyny – środek pola na lewo od druku
const SHEET_RIGHT := 28.0
const TRAY_AT := Vector2(16, 846)
const NAV_DY := 186.0  # strzałki nad podstawą – środek bryły
const FLY_S := 0.42
const FLY_ARC := 150.0

var data: Dictionary = {}
var leaving := false

var _root: Control
var _bg: TextureRect
var _dim: ColorRect
var _stage: MachinePanelStage
var _nav: MachinePanelNav
var _catch: Control  # pod otwartym zasobnikiem: klik obok go chowa
var _tray: MachinePanelTray
var _sheets: Control
var _sheet: MachineSheet
var _banner: ScreenBanner
var _back: ArrowButton
var _pending: Dictionary = {}  # kryształ w locie: {gem, i, id, params}
var _fly: Tween


func _init() -> void:
	name = "MachinePanel"
	mouse_filter = Control.MOUSE_FILTER_STOP


## Pierwsze pokazanie w polu rozmiaru `field` (`_from` – miejsce druku w spisie, od MachinesScreen; już nieużywane).
func open(field: Vector2, d: Dictionary, _from := Rect2()) -> void:
	size = field
	data = d
	if inst().is_empty():
		visible = false
		back_requested.emit.call_deferred()
		return
	_build()
	_show_backdrop()
	_fill(0)
	_sheet.enter_side()
	_stage.drop()


func _build() -> void:
	_root = _box(self, "Content", size)
	_root.clip_contents = true
	_root.add_child(LevelPaper.rect(Rect2(Vector2.ZERO, size), Pal.VOID_DEEP))
	_bg = LevelPaper.art(null, Rect2(Vector2(-clampf(DESIGN.x - size.x, 0.0, BG_SHIFT), 0),
		Vector2(maxf(DESIGN.x, size.x), maxf(DESIGN.y, size.y))))
	_bg.name = "Backdrop"
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_root.add_child(_bg)
	_dim = LevelPaper.rect(Rect2(Vector2.ZERO, size), Color(Pal.VOID_DEEP, DIM))
	_root.add_child(_dim)
	_stage = MachinePanelStage.new()
	_root.add_child(_stage)
	_sheets = _box(_root, "Sheets", size)
	_banner = ScreenBanner.attach(_root, "")
	_back = ArrowButton.back("UI_BACK_TO_CELLAR")
	_back.focus_mode = Control.FOCUS_NONE
	_back.pressed.connect(func() -> void: back_requested.emit())
	_root.add_child(_back)  # pod zasobnikiem – wysunięty go przykrywa
	_catch = _box(_root, "Catcher", size)
	_catch.gui_input.connect(_on_outside)
	_nav = MachinePanelNav.new()
	_nav.chosen.connect(_on_step)
	_root.add_child(_nav)
	_tray = MachinePanelTray.new()
	_tray.picked.connect(_on_crystal)
	_root.add_child(_tray)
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
	_nav.position = STAGE_AT + Vector2(0, _dy() - NAV_DY)
	_back.position = SettingsScreen.BACK_AT + Vector2(0, _dy())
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
	_show_backdrop()
	_fill(dir)
	_stage.slide(dir)


## Nowe dane bez ruchu; w trakcie lotu i osadzania gniazda i zasobnik czekają na jego koniec.
func sync(d: Dictionary) -> void:
	if leaving or _sheet == null or (d["inst"] as Dictionary).is_empty():
		return
	data = d
	_stage.sync(inst())
	_update_sheet()
	if not _busy():
		_tray.setup(def().family, data["stock"])
	_fill_nav()


func _fill(dir: int) -> void:
	_banner.set_title(def().name_key)
	_stage.setup(def(), inst())
	_show_sheet(dir)
	_tray.setup(def().family, data["stock"])
	_fill_nav()


func _show_sheet(dir: int) -> void:
	for old: Node in _sheets.get_children():
		if old == _sheet:
			(old as MachineSheet).swap_out()
		else:
			_sheets.remove_child(old)
			old.queue_free()
	_sheet = MachineSheet.new()
	_sheets.add_child(_sheet)
	_sheet.setup(def(), int(data["sheet_no"]), inst(), data["dismantle"], data.get("move", {}), data.get("repair", {}))
	_sheet.position = Vector2(size.x - SHEET_RIGHT - MachineSheet.SIZE.x,
		roundf((size.y - MachineSheet.SIZE.y) * 0.5) - 4)
	_sheet.sockets.pressed.connect(_on_socket)
	_sheet.sockets.settled.connect(_on_settled)
	_sheet.dismantle.asked.connect(_on_dismantle_asked)
	_sheet.dismantle.confirmed.connect(_on_dismantle)
	_sheet.move.asked.connect(_on_move)
	_sheet.repair.asked.connect(_on_repair)
	if dir != 0:
		_sheet.enter_side(MachineSheet.IN_AT_S)


func _fill_nav() -> void:
	_nav.setup(Run.snapshot().get("machines", []) if Run.is_alive else [], int(inst()["id"]))


## Tło pojawia się od razu – ekrany w trakcie rozgrywki nie malują się pędzlem (autor 24.12.2026).
func _show_backdrop() -> void:
	var id := backdrop_of(def().id)
	_dim.color.a = DIM_FALLBACK if id == FALLBACK_BG else DIM
	_bg.texture = UiAssets.texture(id, Vector2i(DESIGN))


## Tło Maszyny: jej własna ilustracja `machine_backdrop_<id>`, a gdy jej nie ma (pułapki z 25.12.2026) – posadzka
## Piwnicy.
static func backdrop_of(id: StringName) -> StringName:
	var own := StringName("machine_backdrop_%s" % id)
	return own if UiAssets.has_file(own) else FALLBACK_BG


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
	_update_sheet()
	_tray.setup(def().family, data["stock"])


## Klik w ROZBIERZ: świeża akcja z gry (Maszyna mogła w tym czasie ruszyć) – pytanie albo powód odmowy.
func _on_dismantle_asked() -> void:
	if leaving or _busy():
		return
	close_tray()
	var id := int(inst()["id"])
	for a: Dictionary in GameAPI.available_actions():
		if StringName(str(a["id"])) == &"dismantle" and int(a["params"]["machine"]) == id:
			data["dismantle"] = a
	_update_sheet()
	_sheet.dismantle.ask(true)
	if not _sheet.dismantle.asking:
		LevelPaper.jolt(_sheet.dismantle)


func _on_dismantle() -> void:
	if leaving or _busy():
		return
	var r := GameAPI.decide({"id": "dismantle", "params": (data["dismantle"] as Dictionary).get("params", {})})
	if not bool(r.get("ok", false)):  # ruszyła między pytaniem a odpowiedzią
		_on_dismantle_asked()


## PRZENIEŚ: karta się zamyka, gniazdo wskazuje się w sali; szare pole tylko drga.
func _on_move() -> void:
	if leaving or _busy():
		return
	if _sheet.move.enabled():
		move_requested.emit(int(inst()["id"]))
	else:
		LevelPaper.jolt(_sheet.move)


## NAPRAW: płaci i naprawia od razu, pieczątka spada na pole; nowe życie przychodzi z `sync()`.
func _on_repair() -> void:
	if leaving or _busy():
		return
	var r := GameAPI.decide({"id": MachineHealth.ACTION_REPAIR, "params": _sheet.repair.params()})
	if bool(r.get("ok", false)):
		_sheet.repair.stamp()
		_stage.fx.repair()
	else:
		LevelPaper.jolt(_sheet.repair)


func _update_sheet() -> void:
	_sheet.update(inst(), data["dismantle"], data.get("move", {}), data.get("repair", {}))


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
	elif e.is_action_pressed(&"ui_cancel") and _sheet.dismantle.asking:
		get_viewport().set_input_as_handled()
		_sheet.dismantle.ask(false)
	elif e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_right"):
		get_viewport().set_input_as_handled()
		if _nav.count() > 1:
			_on_step(1 if e.is_action_pressed(&"ui_right") else -1)


func _exit_tree() -> void:
	if not _pending.is_empty():  # ekran zniknął w pół lotu – gracz już wybrał
		GameAPI.decide({"id": "insert_crystal", "params": _pending["params"]})


# --- wyjście ----------------------------------------------------------------------------------------------------------

## Zamknięcie: kryształ w locie trafia do oprawy, karta znika – przejście do Piwnicy gra host (PanelTabs).
func leave() -> void:
	if leaving:
		return
	_finish_flight()
	leaving = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	queue_free()
