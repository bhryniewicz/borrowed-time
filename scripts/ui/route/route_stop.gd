# RouteStop – nakładka przystanku trasy na cały ekran (Sklep, spotkanie; autor 30.12.2026): pasek trasy (RouteBar) na
# środku ekranu, wózek podjeżdża z poprzedniego węzła; w prawym górnym rogu przycisk menu; zasobów nie widać (decyzja
# autora 30.12.2026). Napis pod paskiem, jak iść dalej (autor 31.12.2026): od razu tylko na pierwszych
# `ui.route_hint_times` takich przystankach w całej grze (Meta.full_stops), potem dopiero, gdy gracz może iść, a przez
# `ui.route_hint_idle_s` s niczego nie rusza – wtedy zostaje do wyjścia.
# Dokłada go PanelTabs, a na „Co dalej?” RoomChoiceScreen (tam idzie się drzwiami, więc bez napisu); znika razem
# z ekranem. Tylko czyta `Run.phase`.
extends Control

const BAR := "res://scenes/ui/route/route_bar.tscn"  # bez preload: pasek → PanelTabs → RouteStop to pętla
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const Deal := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const TITLE_W := 250.0  # szyld z lewej; tyle samo wolnego z prawej, żeby środek się zgadzał
const HINT := Vector2(112, 30)  # y, wysokość
const HINT_PX := 20

var bar: ROUTE = (load(BAR) as PackedScene).instantiate()
var hint: Label
var ride := true  # wózek podjeżdża z poprzedniego węzła
var _t := 0.0
var _taught := false  # gracz zna już przejście: napis tylko po bezczynności
var _idle := 0.0  # s bez ruchu, odkąd można iść dalej

static var _last := ""  # węzeł, do którego wózek już dojechał: drzwi i Sklep za nimi to to samo miejsce trasy


func _init() -> void:
	name = "RouteStop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.on_stop = true
	add_child(bar)
	bar.pressed.connect(GO_NEXT.go)
	_taught = Meta.full_stops >= int(DB.balance.get_value("ui.route_hint_times", 0))
	_add_hint()
	add_child(HudMenuCorner.new())
	_process(0.0)
	if Run.phase == null:
		return
	var here := spot_key()
	if ride and here != _last and not Settings.reduce_motion:
		bar.arrive(Run.phase.to_json())
	_last = here


## Miejsce na trasie w tym życiu (RoomChoiceScreen pyta o to samo).
static func spot_key() -> String:
	return "%d:%d:%d" % [Run.phase.get_instance_id(), Run.phase.depth, ROUTE.spot(Run.phase.route_nodes())]


func _process(delta: float) -> void:
	bar.visible = ROUTE.allowed() and Run.is_alive and Run.phase != null
	_sync_hint(delta)
	if not bar.visible:
		return
	_t += delta
	bar.max_w = size.x - TITLE_W * 2.0
	bar.sync(Run.phase.to_json(), _t, delta)
	bar.center_in(size.x)


## Tylko tam, gdzie dalej idzie się klikiem (`PlayWait.needs_click`): przed obowiązkowym wyborem i gdy gra zaraz
## przejdzie sama, napisu nie ma. Bez `GO_NEXT.allowed()` (umowa czeka na wybór Rozporządzenia, menu) i w trakcie
## animacji spotkania (`locked`) nie ma dokąd iść.
func _sync_hint(delta: float) -> void:
	var can := bar.visible and GO_NEXT.allowed() and Run.phase.play.needs_click()
	_idle = _idle + delta if can and not bar.gate.locked else 0.0
	if _idle >= float(DB.balance.get_value("ui.route_hint_idle_s", 0.0)):
		_taught = false
	hint.visible = can and not _taught


func _input(_e: InputEvent) -> void:
	_idle = 0.0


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
