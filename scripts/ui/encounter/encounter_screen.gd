# Spotkanie na trasie piętra (faza `encounter`; autor 30.12.2026): Paser, Dar, Zakład diabła,
# Przegrupowanie, a spod „?” także Dział umów i złe eventy. Ekran przystanku na pełnym ekranie
# (projekt STAGE, prawy panel schowany): tło, sztandar, pasek trasy u góry (RouteStop dokłada go PanelTabs).
# Treść rodzaju: VIEWS. Wyjście (autor 01.01.2027, zasady: `ui.auto_advance`, scripts/systems/play_wait.gd): po
# wyborze, który kończy ekran, gra idzie dalej sama – `delay_s` po pokazaniu wyniku, a klik albo Enter to
# przyspiesza (od `skip_after_s`, żeby stempel zdążył spaść). Gdzie wybór nie jest obowiązkowy – klik w świecący
# przystanek paska; gdzie jest, przystanek przed nim nie świeci. Jedno i drugie to ta sama akcja
# (route/go_next.gd). Esc – menu pauzy, bo spotkanie nie wraca. Tło i sztandar podaje widok (`bg`, `title`);
# postać na ilustracji stoi po lewej, druki po prawej.
# Otwiera i zamyka go PanelTabs. Tylko czyta `Run.phase.encounter` i woła GameAPI.decide.
class_name EncounterScreen
extends Control

const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const BAD := preload("res://scripts/ui/encounter/bad_view.gd")
const VIEWS := {
	"crystal": preload("res://scripts/ui/encounter/crystal_trade_view.gd"),
	"gift": preload("res://scripts/ui/encounter/gift_view.gd"),
	"wager": preload("res://scripts/ui/encounter/wager_view.gd"),
	"saboteur": BAD,
	"capsule_escape": BAD,
	"broken_drum": BAD,
	"clockmaker": BAD,
	"regroup": preload("res://scripts/ui/encounter/regroup_view.gd"),
	"contracts": preload("res://scripts/ui/encounter/contracts_view.gd"),
}
const FIELD := preload("res://scripts/ui/encounter/full_field.gd")  # tło, treść na środku, sztandar
const NAV: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]

var kind := ""
var view: Control
var _rest := 0.0  # s od pokazania wyniku


func _init() -> void:
	name = "EncounterScreen"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var met: Dictionary = Run.phase.encounter.to_json()
	kind = str(met["kind"])
	if not VIEWS.has(kind):
		return
	view = VIEWS[kind].new()
	var field := FIELD.new(view.bg(met), view.title(met), view.bg_zoom if &"bg_zoom" in view else 1.0)
	add_child(field)
	view.name = "View"
	view.size = FIELD.STAGE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.stage.add_child(view)
	view.build(self, met)


## Kontrakt PanelTabs: ekran bez prawego panelu.
func full_screen() -> bool:
	return true


## Druki na ekranie (StopShutter).
func stop_sheets() -> Array:
	return view.get_children() if view != null else []


## Akcje spotkania o tym id.
func actions(id: StringName) -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Decyzja gracza; {} = odrzucona.
func decide(id: StringName, params: Dictionary) -> Dictionary:
	var r := GameAPI.decide({"id": id, "params": params})
	if not bool(r.get("ok", false)):
		AudioHub.play("ui_error")
		return {}
	get_viewport().gui_release_focus()
	return r["result"]


func leave() -> void:
	GO_NEXT.go()


func _process(delta: float) -> void:
	if view == null:
		return
	var stop := get_node_or_null(^"RouteStop")
	if stop != null:
		stop.bar.gate.locked = view.busy() or Run.phase.play.must_choose()
	_rest = _rest + delta if _leaves_alone() else 0.0
	if _rest >= _auto_s("delay_s"):
		leave()


static func _auto_s(key: String) -> float:
	return float(DB.balance.get_value("ui.auto_advance." + key, 0.0))


## Wynik już stoi, a gracz nie ma tu nic więcej do zrobienia. Menu i wybór Rozporządzenia liczą czas od nowa.
func _leaves_alone() -> bool:
	return is_visible_in_tree() and not view.busy() and Run.is_alive and Run.phase.play.moves_on() and GO_NEXT.allowed()


## Klik albo Enter w czasie pokazywania wyniku; menu i pasek trasy mają własną reakcję.
func _hurries(e: InputEvent) -> bool:
	if _rest < _auto_s("skip_after_s") or not _leaves_alone():
		return false
	var b := e as InputEventMouseButton
	if b == null:
		return e.is_action_pressed(&"ui_accept") and get_viewport().gui_get_focus_owner() == null
	var over := get_viewport().gui_get_hovered_control()
	var stop := get_node_or_null(^"RouteStop")
	return b.pressed and b.button_index == MOUSE_BUTTON_LEFT \
		and (over == null or stop == null or not stop.is_ancestor_of(over))


func _input(e: InputEvent) -> void:
	if view != null and _hurries(e):
		get_viewport().set_input_as_handled()
		leave()
		return
	if view == null or not view.busy() or GameAPI.menu_open:
		return
	if e is InputEventKey or e is InputEventJoypadButton:
		if e.is_action_pressed(&"ui_accept"):
			view.skip()
		if not e.is_action(&"toggle_fullscreen"):
			get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if view == null or not is_visible_in_tree() or get_viewport().gui_get_focus_owner() != null:
		return
	if not NAV.any(func(a: StringName) -> bool: return e.is_action_pressed(a)):
		return
	for b: Control in view.buttons:
		if b.focus_mode != FOCUS_NONE:
			b.grab_focus()
			get_viewport().set_input_as_handled()
			return
