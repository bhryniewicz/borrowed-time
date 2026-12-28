# „Co dalej?” – przystanek `choice` na trasie piętra: 2–3 drzwi (RoomDoor) na tle sali tego piętra, na górze sztandar i
# pasek trasy. Nakładka `phase_choice`; dane: run.phase.choice, zegar trzyma logika. Wybór: drzwi stoją otworem, ekran
# gaśnie i dopiero wtedy idzie `choice_pick` (jak SideDealScreen – sala nie rusza pod spodem); pasek trasy w Piwnicy
# pokazuje potem wybrany pokój. Woła go PhaseOfferFlow: `sync(snap, zdjęcie piętra)` co klatkę. Klawiatura / pad:
# strzałki – fokus, Enter – wybór; Esc – menu pauzy. „Ogranicz ruch”: bez uchylania i przenikania.
extends Control

const Door := preload("res://scripts/ui/room_choice/room_door.gd")
const Hub := preload("res://scripts/ui/transitions/_hub.gd")
const ROUTE_BAR := preload("res://scenes/ui/route/route_bar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")

const DOORS_Y := 140.0
const DOOR_W: Array[float] = [860.0, 860.0, 590.0]  # przy 1, 2 i 3 drzwiach
const GAP: Array[float] = [0.0, 60.0, 36.0]
const BACK_LIGHT := Color(0.42, 0.42, 0.47)
const ROUTE_LEFT := 470.0  # za sztandarem
const ROUTE_TOP := 16.0
const EDGE := 16.0
const FADE_S := 0.2
const REST_S := 0.45  # otwarte drzwi, zanim ekran zgaśnie
const SOUND_DOOR := "trans_room_gate_open"

var doors: Array[Door] = []
var _stage: Control
var _route: ROUTE
var _sig := ""
var _t := 0.0
var _picked := -1
var _tween: Tween


func _init() -> void:
	name = "RoomChoiceScreen"
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)


func sync(snap: Dictionary, photo: StringName) -> void:
	if GameAPI.overlay() != Hourglass.PAUSE_PHASE_CHOICE:
		if visible or _sig != "":
			drop()
		return
	visible = not GameAPI.menu_open  # menu pauzy jest na niższej warstwie
	if not visible or _picked >= 0:
		return
	var phase: Dictionary = snap["phase"]
	var options: Array = phase["choice"]["options"]
	var sig := str([options, TranslationServer.get_locale()])
	if sig != _sig:
		_sig = sig
		_build(phase, options, photo)


## Koniec życia, wczytanie, sprzątanie.
func drop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_picked = -1
	_sig = ""
	_clear()
	visible = false
	modulate.a = 1.0
	set_process(false)


func locked() -> bool:
	return _picked >= 0


func _clear() -> void:
	doors = []
	_route = null
	if _stage != null:
		_stage.queue_free()
		_stage = null


func _build(phase: Dictionary, options: Array, photo: StringName) -> void:
	_clear()
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := LevelPaper.art(UiAssets.texture(StringName("room_floor_" + Hub.room_of(int(phase["depth"])))),
		Rect2(0, 0, 1920, 1080))
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.modulate = BACK_LIGHT
	_stage.add_child(back)
	_build_doors(options, photo)
	ScreenBanner.attach(_stage, "UI_ROUTE_CHOICE")
	_route = ROUTE_BAR.instantiate()
	_stage.add_child(_route)
	_sync_route(phase, 0.0)
	ScreenFit.mark(_route, &"end", &"start")
	ScreenFit.attach(_stage)
	set_process(true)
	AudioHub.play("papyrus_unroll")
	if _tween != null:
		_tween.kill()
	_stage.modulate.a = 1.0
	if not Settings.reduce_motion:
		_stage.modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(_stage, "modulate:a", 1.0, FADE_S)


## Drzwi w jednym rzędzie na środku; rząd trzyma się razem na szerszym ekranie.
func _build_doors(options: Array, photo: StringName) -> void:
	var n := options.size()
	var w := DOOR_W[n - 1]
	var step := w + GAP[n - 1]
	var row := Control.new()
	row.name = "Doors"
	row.position = Vector2(roundf((1920.0 - step * n + GAP[n - 1]) * 0.5), DOORS_Y)
	row.size = Vector2(step * n - GAP[n - 1], Door.HEIGHT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ScreenFit.mark(row, &"center", &"center")
	_stage.add_child(row)
	for i in n:
		var d := Door.new()
		d.setup(options[i], photo, w)
		d.position.x = step * i
		d.entered.connect(pick)
		row.add_child(d)
		doors.append(d)


## Wybór drzwi `index`; decyzja idzie po zgaszeniu ekranu.
func pick(index: int) -> void:
	if locked():
		return
	_picked = index
	get_viewport().gui_release_focus()
	for d in doors:
		d.lock(int(d.data["index"]) == index)
	AudioHub.play(SOUND_DOOR)
	if _tween != null:
		_tween.kill()
	_stage.modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_interval(REST_S)
	if not Settings.reduce_motion:
		_tween.tween_property(self, "modulate:a", 0.0, FADE_S)
	_tween.tween_callback(_decide)


## Drugi klik po wyborze – bez czekania.
func hurry() -> void:
	if locked():
		_decide()


func _decide() -> void:
	var index := _picked
	drop()
	var r := GameAPI.decide({"id": "choice_pick", "params": {"index": index}})
	if not bool(r.get("ok", false)):  # ekran wróci przy następnym `sync`
		push_warning("RoomChoiceScreen: odrzucone (%s)" % r)


func _process(delta: float) -> void:
	_t += delta
	if _route != null and Run.phase != null:
		_sync_route(Run.phase.to_json(), delta)


func _sync_route(phase: Dictionary, delta: float) -> void:
	_route.visible = ROUTE.enabled()
	if not _route.visible:
		return
	var w := ScreenFit.screen(self).x if is_inside_tree() else 1920.0
	_route.max_w = w - ROUTE_LEFT - EDGE
	_route.sync(phase, _t, delta)
	_route.position = Vector2(roundf(w - EDGE - _route.size.x * _route.scale.x), ROUTE_TOP)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		hurry()


func _unhandled_input(e: InputEvent) -> void:
	if not visible or doors.is_empty():
		return
	if locked():
		if e.is_action_pressed(&"ui_accept"):
			get_viewport().set_input_as_handled()
			hurry()
		return
	for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
		if e.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			_focus_first()
			return


## Pierwszy ruch strzałką bierze fokus na lewe drzwi; dalej w kółko.
func _focus_first() -> void:
	var n := doors.size()
	for i in n:
		var b := doors[i].button
		var before := doors[posmod(i - 1, n)].button.get_path()
		var after := doors[(i + 1) % n].button.get_path()
		b.focus_neighbor_left = before
		b.focus_neighbor_top = before
		b.focus_neighbor_right = after
		b.focus_neighbor_bottom = after
	doors[0].button.grab_focus()
