# Spotkanie na trasie piętra (faza `encounter`; autor 30.12.2026): Paser, Dar, Zakład diabła, a spod „?” także
# Dział umów i złe eventy. Ekran przystanku na pełnym ekranie (projekt STAGE, prawy panel schowany): tło, sztandar,
# pasek trasy u góry (RouteStop dokłada go PanelTabs).
# Treść rodzaju: VIEWS. Wyjście: klik w świecący przystanek paska
# (route/go_next.gd); Esc – menu pauzy, bo spotkanie nie wraca. Tło i sztandar podaje widok (`bg`, `title`);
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
	"contracts": preload("res://scripts/ui/encounter/contracts_view.gd"),
}
const STAGE := Vector2(1920, 1080)
const BG_FOCUS := Vector2(0.0, 0.5)  # pole węższe niż ilustracja: ucinany prawy brzeg, postać zostaje
const ZOOM_FOCUS := Vector2(1.0, 0.5)  # `bg_zoom` widoku: powiększone tło przesuwa się w lewo
const NAV: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]

var kind := ""
var view: Control
var _field: Control
var _bg: TextureRect
var _stage: Control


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
	_field = Control.new()
	_field.name = "Field"
	_field.clip_contents = true
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_field)
	_bg = LevelPaper.art(UiAssets.texture(view.bg(met), Vector2i(STAGE)), Rect2())
	_bg.name = "Background"
	_field.add_child(_bg)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = STAGE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.add_child(_stage)
	view.name = "View"
	view.size = STAGE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(view)
	view.build(self, met)
	ScreenBanner.attach(_field, view.title(met))
	_field.resized.connect(_center)
	_center()


## Kontrakt PanelTabs: ekran bez prawego panelu.
func full_screen() -> bool:
	return true


## Pole szersze albo wyższe niż projekt: treść na środku. Tło zawsze zakrywa całe pole; nadmiar ucinany wg BG_FOCUS.
func _center() -> void:
	var zoom: float = view.bg_zoom if &"bg_zoom" in view else 1.0
	UiBits.cover(_bg, _field.size * zoom, BG_FOCUS)
	_bg.position -= (_field.size * (zoom - 1.0) * ZOOM_FOCUS).round()
	_stage.position = ((_field.size - STAGE) * 0.5).max(Vector2.ZERO).round()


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


func _process(_delta: float) -> void:
	var stop := get_node_or_null(^"RouteStop")
	if stop != null and view != null:
		stop.bar.gate.locked = view.busy()


func _input(e: InputEvent) -> void:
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
