# HudMenuCorner – przycisk menu w prawym górnym rogu prawego panelu, 54 px od prawej krawędzi panelu, 12 px od góry
# – obok prawej iglicy, nie zasłania czaszki ramy. 19.12.2026 (autor): zamiast klepsydry trzy kreski – pikselowa
# ikona 44×44 (`hud_menu_button`, taśma 3 klatek: spoczynek / najechanie / wciśnięty-otwarte, Nearest), najechanie
# + podpis `MENU · ESC` z lewej na płaskiej płytce. Klik = ta sama akcja co Esc w życiu (`open_menu` → pauza piasku
# `menu` → PauseMenuScreen na środku ekranu). Widoczny tylko, gdy `open_menu` jest na liście i aktywne (jak Esc
# w main.gd); przy otwartym menu chowa się – ikonę w stanie „otwarte” rysuje PauseMenuScreen nad przyciemnieniem.
# UI tylko czyta stan i woła GameAPI.decide.
class_name HudMenuCorner
extends Control

const ICON_ID := &"hud_menu_button"
const SIZE := Vector2(44, 44)
## odstęp od prawej krawędzi rodzica (panelu) i od góry
const AT_RIGHT := 54.0
const AT_TOP := 12.0
const POLL_S := 0.25
const GROUP := &"hud_menu_corner"

var _hover := false
var _down := false
var _poll := 0.0
var _tip: Label


func _init() -> void:
	name = "MenuCorner"
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_NONE
	add_to_group(GROUP)


func _ready() -> void:
	_tip = UiBits.label(tr("HUD_MENU_CORNER_TIP"), &"LabelLabel", Pal.BONE)
	_tip.name = "Tip"
	_tip.uppercase = true
	_tip.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_tip.add_theme_constant_override(&"shadow_offset_x", 0)
	_tip.add_theme_constant_override(&"shadow_offset_y", 2)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tip.visible = false
	add_child(_tip)
	mouse_entered.connect(func() -> void:
		_hover = true
		AudioHub.play("ui_hover")
		_sync_tip()
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		_down = false
		_sync_tip()
		queue_redraw())
	EventBus.menu_closed.connect(func(_p: Dictionary) -> void: _refresh.call_deferred())
	EventBus.menu_opened.connect(func(_p: Dictionary) -> void: _refresh.call_deferred())
	var p := get_parent() as Control
	if p != null:
		p.resized.connect(_place)
	_place()
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _tip != null:
		_tip.text = tr("HUD_MENU_CORNER_TIP")


func _place() -> void:
	var p := get_parent() as Control
	if p == null:
		return
	position = Vector2(p.size.x - AT_RIGHT, AT_TOP).round()


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		_refresh()


## Dostępność jak Esc w main.gd: życie trwa i `open_menu` jest na liście jako aktywne.
func _refresh() -> void:
	var ok := Run.is_alive and not GameAPI.menu_open and not GameAPI.main_menu_open and available()
	if visible != ok:
		visible = ok
		if not ok:
			_hover = false
			_sync_tip()


static func available() -> bool:
	var a := MenuBits.find(&"open_menu")
	return not a.is_empty() and bool(a.get("enabled", false))


func _sync_tip() -> void:
	if _tip == null:
		return
	_tip.visible = _hover and visible
	var w := _tip.get_minimum_size()
	_tip.size = w
	_tip.position = Vector2(-12.0 - w.x, (SIZE.y - w.y) * 0.5 + 2.0).round()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_down = mb.pressed
	queue_redraw()
	if mb.pressed:
		open()


## Ta sama akcja co Esc w życiu.
func open() -> void:
	if not (Run.is_alive and available()):
		return
	AudioHub.play("ui_click")
	GameAPI.decide({"id": "open_menu"})
	_refresh()


func _draw() -> void:
	if _hover and _tip != null and _tip.visible:
		# płaska płytka pod podpisem (czytelność na kamieniu ramy): void-deep, obrys 1 px void, cień ink
		var r := Rect2(_tip.position - Vector2(10, 6), _tip.size + Vector2(20, 10)).abs()
		r = Rect2(r.position.round(), r.size.round())
		draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Pal.INK)
		draw_rect(r, Pal.VOID_DEEP)
		draw_rect(r, Pal.VOID, false, 1.0)
	draw_icon(self, Rect2(Vector2.ZERO, SIZE), 2 if _down else (1 if _hover else 0))


## Ikona menu (3 kreski) w stanie: 0 – spoczynek, 1 – najechana, 2 – wciśnięta / menu otwarte (klatka taśmy).
## Wspólne z PauseMenuScreen (ikona nad przyciemnieniem). Pixel art – rysować na węźle z filtrem Nearest.
static func draw_icon(ci: CanvasItem, r: Rect2, state: int) -> void:
	var tex := UiAssets.texture(ICON_ID, Vector2i(int(SIZE.x) * 3, int(SIZE.y)))
	var fw := float(tex.get_width()) / 3.0
	var src := Rect2(fw * clampi(state, 0, 2), 0, fw, tex.get_height())
	ci.draw_texture_rect_region(tex, Rect2(r.position.round(), SIZE), src)


static var _soft: Dictionary = {}


## Miękka plama (gradient promienisty token → przezroczystość): &"alarm" (żar), &"ink" (cień).
static func soft(kind: StringName) -> Texture2D:
	if _soft.has(kind):
		return _soft[kind]
	var col: Color = Pal.ALARM if kind == &"alarm" else Pal.INK
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(col, 0.9), Color(col, 0.45), Color(col, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_soft[kind] = t
	return t
