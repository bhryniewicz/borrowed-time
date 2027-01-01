# Gniazda w Piwnicy (27.12.2026): widok na posadzce (nest_view) i wskazywanie miejsca pod kupioną albo przenoszoną
# Maszynę (place_mode). Prośby przychodzą z zakładki MASZYNY przez PanelTabs (`place_requested`, `move_requested`),
# czyli dopiero po pieczątce; karta i spis się wtedy zamykają i widać salę.
# 01.01.2027 (autor: „klikamy tam, gdzie chcemy postawić maszynę, i nas przenosi do kupna maszyn”): druga droga – klik
# w puste gniazdo zaznacza je białą poświatą i otwiera MASZYNY z `{"slot": i}`; tam pieczątka od razu kupuje. Gniazda
# milczą, gdy kupno jest zamknięte (horda, inny ekran, automat bitewny zamiast zakładek) – `can_pick`.
extends Node

const VIEW := preload("res://scripts/ui/nests/nest_view.gd")
const MODE := preload("res://scripts/ui/nests/place_mode.gd")
const TAB := &"machines"
const POLL_S := 0.25  # tak często sprawdza gniazdo pod kursorem

var view := VIEW.new()
var mode := MODE.new()

var _ground: FloorView
var _tabs: PanelTabs
var _under := -1  # gniazdo pod kursorem
var _poll := 0.0


## Widok leży na posadzce pod znakami i Maszynami, wskazywanie – na `top` (cały ekran, więc klik w panel to rezygnacja).
func setup(world: Control, ground: FloorView, top: Control, tabs: PanelTabs) -> void:
	name = "Nests"
	_ground = ground
	_tabs = tabs
	ground.add_child(view)
	ground.move_child(view, ground.decal_layer().get_index())
	top.add_child(mode)
	top.move_child(mode, 0)
	mode.setup(view, world, ground)
	view.nest_pointed.connect(_on_pointed)
	view.nest_pressed.connect(pick)
	if tabs != null:
		tabs.place_requested.connect(mode.build)
		tabs.move_requested.connect(mode.move)
		tabs.tab_opened.connect(func(_id: StringName) -> void:
			view.picked = -1
			mode.cancel())
		tabs.tab_closed.connect(func(_id: StringName) -> void: view.picked = -1)


## Co klatkę z Piwnicy: snapshot `run`.
func sync(snap: Dictionary, delta: float) -> void:
	view.sync((snap.get("floor", {}) as Dictionary).get("cells", []), Run.phase != null and Run.phase.is_fighting(),
		delta)
	mode.sync(snap, delta)
	_poll -= delta
	if _under >= 0 and _poll <= 0.0:
		_poll = POLL_S
		view.set_hot(_under, can_pick(_under))


## Czy klik w gniazdo `i` otworzy teraz kupno: zakładki są dostępne, a logika przyjmuje to miejsce.
func can_pick(i: int) -> bool:
	if _tabs == null or not Run.is_alive or mode.active() or PanelTabs.is_open() or BattleReelSystem.active() \
			or PanelTabs.blocked() != "" or PanelTabs.stop_id() != &"":
		return false
	return GameAPI.available_actions().any(func(a: Dictionary) -> bool:
		return a["id"] == MODE.BUILD and (a["slots"] as Array).has(i) \
			and not str(a["why_disabled"]) in MODE.PHASE_WHY)


func _on_pointed(i: int, on: bool) -> void:
	if on:
		_under = i
		_poll = POLL_S
		view.set_hot(i, can_pick(i))
		if view.hot == i:
			AudioHub.play("ui_hover")
	elif _under == i:
		_under = -1
		view.set_hot(-1, false)


## Klik w puste gniazdo: zaznaczone, panel przechodzi na MASZYNY dla tego miejsca. Zamknięcie zakładki = rezygnacja.
func pick(i: int) -> void:
	if not can_pick(i):
		return
	AudioHub.play("stone_press")
	_tabs.open(TAB, {"slot": i, "site": site(i)})
	view.picked = i if _tabs.open_tab == TAB else -1


## Wycinek posadzki wokół gniazda dla ekranu kupna (site_card.gd), w układzie posadzki.
func site(i: int) -> Dictionary:
	var props: Array = []
	for n: Dictionary in view.pads():
		props.append(n)
	var inv := _ground.get_global_transform().affine_inverse()
	for m: Dictionary in Run.snapshot().get("machines", []):
		var v := _ground.view(int(m["id"]))
		if v == null:
			continue
		var art := v.art_node()
		props.append({"tex": art.texture, "filter": art.texture_filter, "front": true,
			"rect": inv * art.get_global_transform() * Rect2(Vector2.ZERO, art.size)})
	return {"tex": _ground.bg_texture(), "bg": _ground.bg_rect(), "base": view.base(i) - Vector2(0, VIEW.SINK),
		"props": props}
