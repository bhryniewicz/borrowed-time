# `PAUSED` na polu Piwnicy v3 J4 (pakiet J4-F; wzór `Screens/cellar-j4/paused`, `flow/15`): plakietka Silkscreen 32
# `bone`, tło `void-2`, krawędź `flesh` 3 w obrysie `ink` 4, cień 6 – zamiast pasków 45° na polu (klepsydra
# przygaszona w panelu – J4-P). Widoczna, gdy Hourglass.is_paused(). Środek x = środek pola (768), góra 430.
class_name J4PausedField
extends Control

const CENTER_X := 768.0
const TOP := 430.0

var _box: J4Box


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(ReelNearMiss.SECRET_GROUP)
	_box = J4Box.make([[Pal.INK, 4], [Pal.FLESH, 3]], Pal.VOID_2, 6, Vector4(20, 4, 20, 4))
	_box.add_child(J4Bits.label(tr("HUD_J4_PAUSED"), &"LabelPlaque", Pal.BONE))
	add_child(_box)
	EventBus.pause_changed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.life_started.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.screen_opened.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.menu_opened.connect(func(_p: Dictionary) -> void: refresh.call_deferred())
	EventBus.menu_closed.connect(func(_p: Dictionary) -> void: refresh.call_deferred())
	refresh()


func refresh() -> void:
	# Nad otwartym ekranem (Lada…) napis zasłaniałby jego treść – tylko na samym polu; przy menu pauzy
	# (papirus na środku) też schowany – wystawał zza papirusu.
	if not is_inside_tree():
		return
	visible = Run.is_alive and Hourglass.is_paused() and Run.screen() == &"" and not GameAPI.menu_open \
		and not ReelNearMiss.secret  # „prawie trafione”: pauza bonusu nie zdradza wyniku
	_box.reset_size()
	_box.position = Vector2(roundf(CENTER_X - _box.size.x * 0.5), TOP)
