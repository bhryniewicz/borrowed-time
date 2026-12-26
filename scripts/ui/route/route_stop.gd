# RouteStop – pasek trasy (RouteBar) na otwartym Sklepie, gdy Sklep jest przystankiem trasy: pełny ekran zakładki
# zasłania pasek Piwnicy, więc ten wisi obok szyldu Sklepu, z prawej, a wózek podjeżdża z poprzedniego węzła.
# Dokłada go PanelTabs do ekranu Sklepu; znika razem z nim. Tylko czyta `Run.phase`.
extends Control

const BAR := preload("res://scenes/ui/route/route_bar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const MARGIN := 16.0
const TITLE_W := 250.0  # szyld Sklepu z lewej

var bar: ROUTE = BAR.instantiate()
var _t := 0.0


func _init() -> void:
	name = "RouteStop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bar)
	_process(0.0)
	if Run.phase != null and not Settings.reduce_motion:
		bar.arrive(Run.phase.to_json())


func _process(delta: float) -> void:
	bar.visible = ROUTE.enabled() and Run.is_alive and Run.phase != null
	if not bar.visible:
		return
	_t += delta
	var field := size.x - SidePanelJ4.frame_width() - MARGIN
	bar.may_fold = true
	bar.max_w = field - TITLE_W
	bar.sync(Run.phase.to_json(), _t, delta)
	bar.position = Vector2(roundf(field - bar.size.x * bar.scale.x), PhaseHud.ROUTE_TOP)
