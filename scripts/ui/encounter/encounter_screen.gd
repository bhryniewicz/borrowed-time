# Spotkanie na trasie piętra (faza `encounter`; autor 30.12.2026): Kryształarz, Dar albo Zakład diabła. Ekran przystanku
# w układzie Sklepu: tło na polu gry, sztandar, pasek trasy u góry (RouteStop dokłada go PanelTabs), prawy panel zostaje
# widoczny. Treść rodzaju: VIEWS. Wyjście: klik w świecący przystanek paska albo strzałka przy zegarze
# (route/go_next.gd); Esc – menu pauzy, bo spotkanie nie wraca. Tła i postacie są ZASTĘPCZE (id w stałych BG widoków).
# Otwiera i zamyka go PanelTabs. Tylko czyta `Run.phase.encounter` i woła GameAPI.decide.
class_name EncounterScreen
extends Control

const Deal := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const VIEWS := {
	"crystal": preload("res://scripts/ui/encounter/crystal_trade_view.gd"),
	"gift": preload("res://scripts/ui/encounter/gift_view.gd"),
	"wager": preload("res://scripts/ui/encounter/wager_view.gd"),
}
const STAGE := Vector2(1401, 1080)  # pole gry w projekcie
const HINT := Rect2(200, 112, 1001, 30)
const NAV: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]

var kind := ""
var view: Control
var _field: Control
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
	_field.offset_right = -float(SidePanelJ4.frame_width())
	add_child(_field)
	var bg := LevelPaper.art(UiAssets.texture(view.BG, Vector2i(STAGE)), Rect2())
	bg.name = "Background"
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(bg)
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
	ScreenBanner.attach(_field, view.TITLE)
	_hint()
	_field.resized.connect(_center)
	_center()


## Pole szersze albo wyższe niż projekt: treść na środku.
func _center() -> void:
	_stage.position = ((_field.size - STAGE) * 0.5).max(Vector2.ZERO).round()


## Jak wyjść – tuż pod paskiem trasy.
func _hint() -> void:
	var l := Deal.typed(tr("ENCOUNTER_GO_ROUTE" if GO_NEXT.by_route() else "ENCOUNTER_GO_ARROW"), 20, Pal.BONE_SHADE, HINT)
	l.name = "Hint"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override(&"font_shadow_color", Pal.INK)
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	_field.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = HINT.position.y
	l.offset_bottom = HINT.end.y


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
	for b: PlaqueButton in view.buttons:
		if b.visible and not b.disabled:
			b.grab_focus()
			get_viewport().set_input_as_handled()
			return
