# MachineFamilyTab – kamienna tabliczka kategorii Maszyn na ekranie MASZYNY (26.12.2026, wytyczne autora): duża ikona
# (WYROK czaszka, PRÓBA waga, POKUTA złożone dłonie w aureoli), pod nią nazwa i licznik schematów `1/4`. Ten sam kamień
# co tabliczki Alembiku (`mbuild_tab_<układ>`, art/v3/gen_machine_build_slots.py). Wybrana: pełne barwy, obwódka i pas
# w kolorze rodziny (bez pulsu); pozostałe przygaszone; romb = nieobejrzany schemat w tej kategorii. Nic nie liczy.
class_name MachineFamilyTab
extends Control

signal picked(family: StringName)

const ICON := 128.0
const SHADOW := Vector2(5, 5)
const BAR := 8.0
const LIT := 1.18  # rozjaśnienie kamienia (jak CharStoneRow)
const IDLE := 0.66  # niewybrana tabliczka
const HOVER := 0.9
## odstępy w pionie: ikona, linia nazwy, linia licznika
const ROWS := {&"a": Vector3(8, 157, 176), &"b": Vector3(52, 218, 242)}

var family: StringName
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var hot := false:
	set(v):
		hot = v
		queue_redraw()
var fresh := false:
	set(v):
		if v != fresh:
			fresh = v
			queue_redraw()
var count_text := "":
	set(v):
		if v != count_text:
			count_text = v
			queue_redraw()

var _layout: StringName


func _init(p_family: StringName, p_layout: StringName) -> void:
	family = p_family
	_layout = p_layout
	name = "Family_%s" % p_family
	size = Vector2(UiAssets.frame_size(_stone_id()))
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))


func _stone_id() -> StringName:
	return StringName("mbuild_tab_%s" % _layout)


func _set_hot(on: bool) -> void:
	hot = on
	if on and not selected:
		AudioHub.play("ui_hover")


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(family)


func _draw() -> void:
	var k := 1.0 if selected else (HOVER if hot else IDLE)
	var stone := Color.WHITE * (LIT if selected else k)
	stone.a = 1.0
	var tex := UiAssets.texture(_stone_id())
	draw_texture(tex, SHADOW, Pal.INK)  # twardy cień w kształcie kamienia
	draw_texture(tex, Vector2.ZERO, stone)
	var at: Vector3 = ROWS[_layout]
	var ink := Color(k, k, k)
	draw_texture_rect(UiAssets.texture(StringName("mbuild_family_%s" % family)),
		Rect2(roundf((size.x - ICON) * 0.5), at.x, ICON, ICON), false, ink)
	var f := get_theme_font(&"font", &"LabelTitle")
	MachineBuildSlot.text_mid(self, f, tr("UI_FAMILY_%s" % String(family).to_upper()), Vector2(size.x * 0.5, at.y), 24,
		Pal.BONE if selected else Pal.FLESH)
	MachineBuildSlot.text_mid(self, f, count_text, Vector2(size.x * 0.5, at.z), 16,
		Pal.BONE_SHADE if selected else Pal.FLESH_DARK)
	if selected:
		var col: Color = Pal.FAMILY_FRAME.get(family, Pal.BONE)
		MachineBuildSlot.stone_ring(self, Rect2(Vector2.ZERO, size), col, 4.0)
	elif hot:
		MachineBuildSlot.stone_ring(self, Rect2(Vector2.ZERO, size), Pal.FLESH_DARK, 2.0)
	if fresh:
		MachineBuildSlot.diamond(self, Vector2(size.x - 26, 26), 12, Pal.INK)
		MachineBuildSlot.diamond(self, Vector2(size.x - 26, 26), 9, Pal.BONE)
