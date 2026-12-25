# GearFolder – skórzana aktówka w lewym dolnym rogu pola gry, obok paska perków: na tabliczce liczba przedmiotów
# (rodzajów). Najechana uchyla się i pokazuje dymek; klik otwiera druk „Wykaz wyposażenia” (GearSheet, na warstwie
# `host`). Bez przedmiotów – pusta, przygaszona i nieczynna: nie reaguje na najechanie ani klik. W trakcie wyboru w
# automacie albo innego ekranu (PanelTabs.blocked) klik odmawia dźwiękiem. Grafika: `gear_folder`
# (art/v3/gen_gear_list.py), klatki: spoczynek, najechana, pusta.
class_name GearFolder
extends Control

const ART := &"gear_folder"
const CELL := Vector2(56, 58)
const SIZE := CELL * 2.0
const PLATE := Rect2(36, 83, 40, 24)  # tabliczka na liczbę
const AT_LEFT := 24.0
const POLL_S := 0.25
const DIM := 0.55  # przygaszenie pustej
## Miejsce, które teczka zabiera z lewej strony pola: za nią odstęp szerszy niż kamień perka, dopiero potem pasek.
## Pełny pasek kończy się tyle samo przed prawą krawędzią pola, ile teczka stoi od lewej (AT_LEFT).
const KEEP := AT_LEFT + SIZE.x + 144.0
## Odstęp w ciasnym polu (przycisk fali, dużo perków) – zanim kamienie zaczną na siebie nachodzić.
const KEEP_MIN := AT_LEFT + SIZE.x + 80.0

var host: Control  # warstwa druku (TopLayer Piwnicy)
var sheet: GearSheet
var _count: Label
var _tip: PanelContainer
var _hover := false
var _n := -1
var _poll := 0.0


func _init() -> void:
	name = "GearFolder"
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(hover.bind(true))
	mouse_exited.connect(hover.bind(false))


func _ready() -> void:
	_count = LevelPaper.ink("", 24, Pal.VOID, PLATE, HORIZONTAL_ALIGNMENT_CENTER)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_count)
	_tip = UiTip.panel()
	_tip.name = "Tip"
	_tip.visible = false
	add_child(_tip)
	var p := get_parent() as Control
	if p != null:
		p.resized.connect(_place)
	_place()
	refresh()


## Dolna krawędź na linii kamieni perków.
func _place() -> void:
	var p := get_parent() as Control
	if p != null:
		position = Vector2(AT_LEFT, p.size.y - PerkStrip.BOTTOM_PAD - SIZE.y).round()


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		refresh()


func refresh() -> void:
	visible = Run.is_alive
	var n := GearItems.list().size()
	if n == _n:
		return
	_n = n
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if active() else Control.CURSOR_ARROW
	if not active():
		hover(false)
	_count.text = str(n) if n > 0 else ""
	queue_redraw()


## Są przedmioty – wykaz da się otworzyć.
func active() -> bool:
	return _n > 0


func hover(on: bool) -> void:
	on = on and active()
	_hover = on
	queue_redraw()
	_tip.visible = on
	if not on:
		return
	AudioHub.play("ui_hover")
	UiBits.clear(_tip)
	_tip.add_child(UiTip.text(tr("UI_GEAR_TITLE")))
	_tip.reset_size()
	_tip.position = Vector2(0, -_tip.get_combined_minimum_size().y - UiTip.GAP).round()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		open()


func open() -> void:
	refresh()
	if not active():
		return
	if is_instance_valid(sheet) and not sheet.is_queued_for_deletion():
		return
	if PanelTabs.blocked() != "" or host == null:
		AudioHub.play("ui_error")
		return
	hover(false)
	sheet = GearSheet.new()
	host.add_child(sheet)


func _draw() -> void:
	var f := 2 if not active() else (1 if _hover else 0)
	var tint := Color.WHITE if active() else Color.WHITE.lerp(Pal.VOID, DIM)
	var tex := UiAssets.texture(ART, Vector2i(CELL * Vector2(3, 1)))
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, SIZE), Rect2(Vector2(f * CELL.x, 0), CELL), tint)
