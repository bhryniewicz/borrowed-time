# RouteStop – nakładka przystanku trasy na cały ekran (Sklep, spotkanie; autor 30.12.2026): pasek trasy (RouteBar) na
# środku ekranu, wózek podjeżdża z poprzedniego węzła; pod paskiem jak iść dalej, w prawym górnym rogu przycisk menu
# i rząd zasobów (stop_wallet.gd) zamiast schowanego panelu.
# Dokłada go PanelTabs; znika razem z ekranem. Tylko czyta `Run.phase`.
extends Control

const BAR := preload("res://scenes/ui/route/route_bar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const WALLET := preload("res://scripts/ui/route/stop_wallet.gd")
const Deal := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const TITLE_W := 250.0  # szyld z lewej; tyle samo wolnego z prawej, żeby środek się zgadzał
const HINT := Vector2(112, 30)  # y, wysokość
const HINT_PX := 20
const WALLET_TOP := 10.0
const WALLET_GAP := 24.0  # do przycisku menu i do paska

var bar: ROUTE = BAR.instantiate()
var wallet: WALLET
var hint: Label
var _t := 0.0


func _init() -> void:
	name = "RouteStop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bar)
	bar.pressed.connect(GO_NEXT.go)
	_add_hint()
	wallet = WALLET.new()
	add_child(wallet)
	add_child(HudMenuCorner.new())
	_process(0.0)
	if Run.phase != null and not Settings.reduce_motion:
		bar.arrive(Run.phase.to_json())


func _process(delta: float) -> void:
	bar.visible = ROUTE.allowed() and Run.is_alive and Run.phase != null
	hint.visible = bar.visible
	var right := HudMenuCorner.AT_RIGHT + WALLET_GAP
	wallet.sync(size.x - right, WALLET_TOP)
	if not bar.visible:
		return
	_t += delta
	bar.max_w = size.x - maxf(TITLE_W, right + wallet.size.x + WALLET_GAP) * 2.0
	bar.sync(Run.phase.to_json(), _t, delta)
	bar.center_in(size.x)


## Jak wyjść – tuż pod paskiem trasy.
func _add_hint() -> void:
	hint = Deal.typed(tr("ENCOUNTER_GO_ROUTE"), HINT_PX, Pal.BONE_SHADE, Rect2(0, HINT.x, size.x, HINT.y))
	hint.name = "Hint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override(&"font_shadow_color", Pal.INK)
	hint.add_theme_constant_override(&"shadow_offset_x", 2)
	hint.add_theme_constant_override(&"shadow_offset_y", 2)
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.offset_top = HINT.x
	hint.offset_bottom = HINT.x + HINT.y
