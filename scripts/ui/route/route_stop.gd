# RouteStop – pasek trasy (RouteBar) na otwartym Sklepie, gdy Sklep jest przystankiem trasy: pełny ekran zakładki
# zasłania pasek Piwnicy, więc ten wisi dokładnie w jego miejscu (środek pola na lewo od panelu; autor 29.12.2026),
# a wózek podjeżdża z poprzedniego węzła.
# Dokłada go PanelTabs do ekranu Sklepu; znika razem z nim. Tylko czyta `Run.phase`.
extends Control

const BAR := preload("res://scenes/ui/route/route_bar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const TITLE_W := 250.0  # szyld Sklepu z lewej; tyle samo wolnego z prawej, żeby środek się zgadzał

var bar: ROUTE = BAR.instantiate()
var _t := 0.0


func _init() -> void:
	name = "RouteStop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bar)
	bar.pressed.connect(GO_NEXT.go)
	_process(0.0)
	if Run.phase != null and not Settings.reduce_motion:
		bar.arrive(Run.phase.to_json())


func _process(delta: float) -> void:
	bar.visible = ROUTE.allowed() and Run.is_alive and Run.phase != null
	if not bar.visible:
		return
	_t += delta
	var field := size.x - SidePanelJ4.frame_width()
	bar.max_w = field - TITLE_W * 2.0
	bar.sync(Run.phase.to_json(), _t, delta)
	bar.center_in(field)
