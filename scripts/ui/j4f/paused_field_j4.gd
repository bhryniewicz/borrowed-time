# Napis PAUZA na polu gry: sam tekst krojem sztandarów (Grenze Gotisch, `bone`, obrys i cień `ink`) jak pozycje menu
# głównego (23.12.2026, bez tabliczki). Widoczny, gdy Hourglass.is_paused(). Środek pola w poziomie, góra TOP.
class_name J4PausedField
extends Control

const TOP := 418.0
const PX := 72

var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = MenuBits.gothic(ScreenBanner.title_case(tr("HUD_J4_PAUSED")), PX, Pal.BONE)
	_label.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_label.add_theme_constant_override(&"shadow_offset_x", 3)
	_label.add_theme_constant_override(&"shadow_offset_y", 3)
	_label.add_theme_constant_override(&"shadow_outline_size", 8)
	add_child(_label)
	var field := get_parent_control()
	if field != null:
		field.resized.connect(refresh)
	EventBus.pause_changed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.life_started.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.screen_opened.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.menu_opened.connect(func(_p: Dictionary) -> void: refresh.call_deferred())
	EventBus.menu_closed.connect(func(_p: Dictionary) -> void: refresh.call_deferred())
	refresh()


func refresh() -> void:
	# Nad otwartym ekranem (Lada…) napis zasłaniałby jego treść – tylko na samym polu; przy menu pauzy
	# też schowany (ma własny sztandar).
	if not is_inside_tree():
		return
	visible = Run.is_alive and Hourglass.is_paused() and Run.screen() == &"" and not GameAPI.menu_open
	var field := get_parent_control()
	var mid := (field.size.x if field != null else ScreenFit.DESIGN.x) * 0.5
	_label.reset_size()
	_label.position = Vector2(roundf(mid - _label.size.x * 0.5), TOP)
